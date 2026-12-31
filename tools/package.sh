#!/usr/bin/env bash
# Builds what goes on sikoramarek.com: build/release/final-invoice-<version>-{windows.exe,linux.AppImage,mac.zip} + SHA256SUMS.
# The version comes from project.godot. TeamCity publishes a release from its tag (release-X.Y): pushing the tag is going live. This script is for a build to try first.
# Needs no screen and asks nothing. build/release only changes when everything has worked.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
die() { echo "package.sh: $*" >&2; exit 1; }
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[[ "$version" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || die "config/version in project.godot must be two or three numbers like 0.47, is \"$version\""
[ -s server.json ] || die "no server.json here (it is not in git): players could not send anything. Copy it from the other machine."
command -v mksquashfs > /dev/null || die "mksquashfs is missing (package squashfs-tools)"

out=build/release new=build/release.new name=final-invoice-$version tmp=$(mktemp -d)
trap 'rm -rf "$tmp" "$new"' EXIT
./build.sh; ./build_windows.sh; ./build_mac.sh

rm -rf "$new"; mkdir -p "$new" "$tmp/app/game"
cp build/windows/FinalInvoice.exe "$new/$name-windows.exe"
cp build/mac/FinalInvoice.zip "$new/$name-mac.zip"
install -m 755 tools/launcher.sh "$tmp/app/AppRun"                    # it wants the game in game/
install -m 755 build/game/FinalInvoice.x86_64 "$tmp/app/game/"
tools/appimage.sh "$tmp/app" "$new/$name-linux.AppImage"

# Is server.json really in the game? Says only yes or no, never what is in it.
python3 - server.json build/game/FinalInvoice.x86_64 "$new/$name-windows.exe" "$new/$name-mac.zip" <<'PY' || die "server.json did not get into every build"
import sys, zipfile
want = open(sys.argv[1], "rb").read()
def has(p):
    if not p.endswith(".zip"): return want in open(p, "rb").read()
    with zipfile.ZipFile(p) as z: return any(want in z.read(n) for n in z.namelist() if n.endswith(".pck"))
sys.exit(not all(has(p) for p in sys.argv[2:]))
PY

for f in "$new/$name"-{windows.exe,linux.AppImage,mac.zip}; do
  size=$(stat -c %s "$f")
  [ "$size" -ge 20000000 ] || die "$(basename "$f") is far too small, something is missing in it"
  [ "$size" -lt 1000000000 ] || die "$(basename "$f") is over 1 GB, the homepage does not take it"
done
(cd "$new" && sha256sum "$name"-* > SHA256SUMS)
rm -rf "$out"; mv "$new" "$out"
cat "$out/SHA256SUMS"
