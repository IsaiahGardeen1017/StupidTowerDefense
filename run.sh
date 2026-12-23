#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ ! -d node_modules/ws ]; then npm ci; fi
sh build.sh
echo 'Open http://localhost:3000 in your browser'
exec node server.mjs
