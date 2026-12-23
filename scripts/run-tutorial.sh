#!/usr/bin/env bash
# Compile and run docs/tutorial.md. Run it with `make tutorial`, which builds
# the library first.
#
# The fences in the tutorial decide what happens to each block:
#   ```dylan          compiled, in order, as one program
#   ```dylan reject   must be a compile error
#   ```text           the program's expected output, in order
#   ```               illustration only, not checked
set -euo pipefail
cd "$(dirname "$0")/.."
tutorial=docs/tutorial.md

fail() { echo "tutorial: $*" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/accept" "$work/reject"

# Print the blocks whose fence matches $1. With $2 = lines, every other line
# becomes blank, so compiler messages carry the tutorial's own line numbers.
blocks() {
  awk -v want="^\`\`\`($1)\$" -v keep="${2:-}" '
    /^```/ { inside = !inside && $0 ~ want; fence = 1 }
    inside && !fence { print }
    (!inside || fence) && keep == "lines" { print "" }
    { fence = 0 }' "$tutorial"
}

# Line 1 is the title, which leaves room for the header Dylan requires.
client() {
  blocks "$1" lines | sed '1s/.*/Module: client/'
  echo 'force-output(*standard-output*);'
}
client 'dylan' > "$work/accept/client.dylan"
client 'dylan( reject)?' > "$work/reject/client.dylan"

# The two builds are independent, so run them side by side.
./scripts/compile-client.sh "$work/reject" &
reject_build=$!
if ! ./scripts/compile-client.sh "$work/accept"; then
  wait "$reject_build" || true
  grep -A 6 'Serious warning' "$work/accept/log" |
    sed "s|$work/accept/client.dylan|$tutorial|" ||
    fail "the compiler crashed; does a macro expand forever?"
  fail "the examples do not compile"
fi
wait "$reject_build" && fail "every block marked reject compiled"

blocks 'text' > "$work/expected"
"$work/accept/root/bin/client" > "$work/actual" || fail "the program failed"
diff -u "$work/expected" "$work/actual" || fail "output differs from the text blocks"
echo "ok: the examples print what the tutorial says"

# Each reject block is one line long, so its error must be on that line.
while IFS=: read -r line code; do
  grep -Eq "client\.dylan:$line\.[^ ]*: Serious warning" "$work/reject/log" ||
    fail "$tutorial:$line should not compile: $code"
  echo "ok: rejected $code"
done < <(blocks 'dylan reject' lines | grep -n .)
