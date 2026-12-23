#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh install-odin.sh
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    exec "${ODIN_DIR:-$HOME/.local/odin-dev-2026-12}/odin.exe" build engine -out:match.exe -linker:lld
    ;;
esac
obj=$(mktemp --suffix=.o)
trap 'rm -f "$obj"' EXIT
"${ODIN_DIR:-/workspace/odin-dev-2026-12}/odin" build engine -build-mode:obj -use-single-module -out:"$obj"
gcc "$obj" -o match -lm -lpthread -no-pie
