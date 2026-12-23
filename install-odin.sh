#!/bin/sh
set -eu
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    dir=${ODIN_DIR:-"$HOME/.local/odin-dev-2026-12"}
    if [ ! -f "$dir/odin.exe" ]; then
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT
      curl -fsSL https://github.com/odin-lang/Odin/releases/download/dev-2026-12/odin-windows-amd64-dev-2026-12.zip -o "$tmp/odin.zip"
      echo "d2eb99e47200927217e45a7be8de807178bf635111ff43041795290fa2ddaea8  $tmp/odin.zip" | sha256sum -c -
      unzip -q "$tmp/odin.zip" -d "$tmp"
      mkdir -p "$dir"
      cp -R "$tmp/dist/." "$dir/"
    fi
    "$dir/odin.exe" version
    exit 0
    ;;
esac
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
