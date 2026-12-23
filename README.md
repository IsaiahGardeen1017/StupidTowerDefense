# Stupid Tower Defense

Portrait browser prototype against a scripted opponent. A native Odin process runs each match at 20 ticks per second. Node serves the page and forwards WebSocket commands to that process. The browser draws snapshots on Canvas.

## Windows x64 with Git Bash

Install Node.js LTS for Windows and Visual Studio 2022 Build Tools with the **Desktop development with C++** workload (MSVC and Windows SDK). Restart Git Bash after installing.

```bash
cd /c/StupidTowerDefense
bash run.sh
```

Open http://localhost:3000 and press Ctrl+C in Git Bash to stop. The launcher installs missing Node dependencies, verifies and extracts the pinned Windows Odin compiler into ~/.local/odin-dev-2026-12, builds match.exe and starts Node. Set ODIN_DIR to an existing Odin folder in Git Bash syntax to use your own installation. For a build and simulation tests without launching the server, run `bash build.sh && node test.mjs`.

## Run on Linux x86-64

Requires Node 20+, npm, curl, tar, sha256sum and GCC. The build installs a checksum-pinned Odin release in /workspace/odin-dev-2026-12. Outside Cloud, export ODIN_DIR="$HOME/.local/odin-dev-2026-12" first.

```sh
npm ci
sh build.sh
node test.mjs
node server.mjs
```

Open http://localhost:3000 on the server machine. Each connection starts a fresh match. Refresh or press ↻ to restart. The server is intended for development and starts a native process per socket.

Choose a card and tap grass to build before or during combat. Try Flame near bends. Beacons earn coins and boost nearby attackers. Start battle, then tap a tower to inspect or upgrade it. Tap a card to return to building and sending troops. Tap Bot to scout. Protect your 15 HP while sending packs to overwhelm the other side.

The test drives the same executable without wall-clock delays, checking illegal placements, wave startup, a loss without defense and a win with upgraded towers.

See [the design handoff](docs/game-design.md) for the broader game. The prototype uses a single fixed route per half, one spawn, hitscan attacks and sample balance values. Research is deferred.
