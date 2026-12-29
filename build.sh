#!/usr/bin/env bash
# Builds the single-file Linux / Steam Deck binary. build/FinalInvoice.x86_64 is always the newest one.
# build.sh NAME makes build/NAME.x86_64 instead: a test build next to the real one.
# If the game is running, the new file waits as FinalInvoice.next until it is closed: the game reads its own file while it runs.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build/game
touch build/.gdignore
OUT="$PWD/build/${1:-game/FinalInvoice}.x86_64"; NEW="$PWD/build/FinalInvoice.next"
rm -f "$NEW"
timeout 120 godot --headless --path . --import
timeout 300 godot --headless --path . --export-release "Linux" "$NEW"
[ -s "$NEW" ] || { echo "Export failed: no binary" >&2; exit 1; }
chmod +x "$NEW"
while pgrep -x 'FinalInvoice.x8' > /dev/null; do sleep 2; done      # the process name, cut to 15 letters; -f would also find shells that only mention the file
mv -f "$NEW" "$OUT"
[ -n "${1:-}" ] || { cp tools/launcher.sh build/.start && chmod +x build/.start && mv -f build/.start build/FinalInvoice.x86_64; }      # what Maro starts: asks for the strong card
echo "$OUT"
[ -s server.json ] || printf '\nWARNING: no server.json here (it is not in git). This build cannot send feedback or recordings: notes stay on the computer.\nCopy it from the other machine and build again.\n' >&2
