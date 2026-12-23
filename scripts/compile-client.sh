#!/usr/bin/env bash
# Compile a small program that uses the merry-fxmas library, away from _build.
#
# Usage: scripts/compile-client.sh DIR
#
# DIR must hold client.dylan, in module `client`. The results are DIR/log and
# DIR/root, the build root; the exit status is the compiler's. The -dfm flag
# also writes the compiler's intermediate code (DFM) under DIR/root/build.
#
# Clients are not kept in src/, because deft would find their .lid files and
# build them with everything else.
set -euo pipefail
dir=$(cd "$1" && pwd)
cd "$(dirname "$0")/.."

cat > "$dir/client.lid" <<'EOF'
Library: client
Files: library.dylan
       client.dylan
Target-Type: executable
EOF
cat > "$dir/library.dylan" <<'EOF'
Module: dylan-user

define library client
  use common-dylan;
  use io;
  use merry-fxmas;
end library;

define module client
  use common-dylan;
  use format-out;
  use standard-io;
  use streams;
  use merry-fxmas;
end module;
EOF

# A separate root, so this never relinks the library underneath the binaries in
# _build/bin. Copying _build saves recompiling the Dylan runtime libraries;
# dropping our own library's products makes the compiler write fresh DFM.
mkdir "$dir/root"
cp -Rp _build/build _build/databases _build/lib "$dir/root/"
rm -rf "$dir/root/build/merry-fxmas" "$dir"/root/databases/merry-fxmas.*
OPEN_DYLAN_USER_ROOT="$dir/root" OPEN_DYLAN_USER_REGISTRIES="$PWD/registry" \
  dylan-compiler -dfm -build "$dir/client.lid" > "$dir/log" 2>&1
