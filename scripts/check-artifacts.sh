#!/usr/bin/env bash
# Check what `deft test` cannot: the linked application, the compile-time
# expansion, and the calls that must not compile. Run it with
# `make check`, which builds first.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "check-artifacts: $*" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# 1. The real binary prints exactly the 25 greetings.
seq 25 -1 1 > "$work/positions"
sed 's/.*/Merry Christmas Bill &!/' "$work/positions" > "$work/expected"
./_build/bin/merry-fxmas-app > "$work/actual" || fail "merry-fxmas-app failed"
diff -u "$work/expected" "$work/actual" || fail "unexpected application output"
echo "ok: the application prints the exact countdown"

# 2. Compile a client that misuses the library. The same build writes the
#    compiler's intermediate code for the library, used in step 3.
# Every line marked REJECT must be a compile error; the ACCEPT line must not,
# which shows that the errors are not caused by a broken client.
cat > "$work/client.dylan" <<'EOF'
Module: client

repeat-greeting(*standard-output*, 2 5);  // ACCEPT
repeat-greeting(*standard-output*, 25);   // REJECT: not split into digits
repeat-greeting(*standard-output*, 2 x);  // REJECT: not a digit
repeat-greeting(*standard-output*, );     // REJECT: no numeral
greet(*standard-output*, 0);              // REJECT: greet is private
EOF

./scripts/compile-client.sh "$work" && fail "the misuse client compiled"

while IFS=: read -r line text; do
  if grep -Eq "client\.dylan:$line\.[^ ]*: Serious warning" "$work/log"; then
    verdict=REJECT
  else
    verdict=ACCEPT
  fi
  case "$text" in
    *"// $verdict"*) echo "ok: $verdict ${text%%;*}" ;;
    *) cat "$work/log"; fail "compiler said $verdict for: $text" ;;
  esac
done < <(grep -n '// [AR]' "$work/client.dylan")

# 3. write-greetings compiled to 25 straight-line calls on literal positions,
#    in order, and nothing else. Calls to anything but greet are kept as they
#    are, so a loop or arithmetic left for run time shows up in the diff.
dfm="$work/root/build/merry-fxmas/merry-fxmas.dfm"
[ -f "$dfm" ] || { cat "$work/log"; fail "$dfm was not produced"; }
sed -n '/^METHOD write-greetings /,/^END/p' "$dfm" > "$work/dfm"
sed -n '/CALL/{s/.*{<&method> greet .*, ^\([0-9]*\))\].*/\1/;p;}' \
  "$work/dfm" > "$work/calls"
diff -u "$work/positions" "$work/calls" ||
  fail "write-greetings is not 25 constant calls"
echo "ok: write-greetings is 25 straight-line calls on constants"
