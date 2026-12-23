#!/bin/sh
set -eu
dir=${ODIN_DIR:-/workspace/odin-dev-2026-12}
if [ ! -x "$dir/odin" ]; then
  file=$(mktemp)
  trap 'rm -f "$file"' EXIT
  curl -fsSL https://github.com/odin-lang/Odin/releases/download/dev-2026-12/odin-linux-amd64-dev-2026-12.tar.gz -o "$file"
  echo "ba6a84b22abf05827792352b859a573ddca5c25c7fd1743ca9194609b11fec01  $file" | sha256sum -c -
  mkdir -p "$dir"
  tar -xzf "$file" --strip-components=1 -C "$dir"
fi
"$dir/odin" version
