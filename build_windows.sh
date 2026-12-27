#!/usr/bin/env bash
# Builds build/windows/FinalInvoice.exe. Needs windows_release_x86_64.exe among Godot's export templates.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build/windows
touch build/.gdignore
NEW="$PWD/build/windows/new.exe"; OUT="$PWD/build/windows/FinalInvoice.exe"
rm -f "$NEW"
timeout 120 godot --headless --path . --import
timeout 300 godot --headless --path . --export-release "Windows" "$NEW"
[ -s "$NEW" ] || { echo "Export failed: no exe" >&2; exit 1; }
mv -f "$NEW" "$OUT"
echo "$OUT"
