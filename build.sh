#!/usr/bin/env bash
# Builds the single-file Linux / Steam Deck binary. build/FinalInvoice.x86_64 is always the newest one.
# If the game is running, the new file waits as FinalInvoice.next until it is closed: the game reads its own file while it runs.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build
touch build/.gdignore
OUT="$PWD/build/FinalInvoice.x86_64"; NEW="$PWD/build/FinalInvoice.next"
rm -f "$NEW"
timeout 120 godot --headless --path . --import
timeout 300 godot --headless --path . --export-release "Linux" "$NEW"
[ -s "$NEW" ] || { echo "Export failed: no binary" >&2; exit 1; }
chmod +x "$NEW"
while pgrep -f 'build/FinalInvoice\.x86_64' > /dev/null; do sleep 2; done
mv -f "$NEW" "$OUT"
echo "$OUT"
