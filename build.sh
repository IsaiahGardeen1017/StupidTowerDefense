#!/bin/sh
set -eu
sh install-odin.sh
obj=$(mktemp --suffix=.o)
trap 'rm -f "$obj"' EXIT
"${ODIN_DIR:-/workspace/odin-dev-2026-12}/odin" build engine -build-mode:obj -use-single-module -out:"$obj"
gcc "$obj" -o match -lm -lpthread -no-pie
