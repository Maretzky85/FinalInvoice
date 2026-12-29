#!/bin/sh
# build/FinalInvoice.x86_64 is this file; the game itself is in build/game. In the AppImage it is AppRun.
# Which graphics card: 1. DRI_PRIME in front of the command, 2. what was chosen in OPTIONS, PICTURE (core/gpu.gd), 3. the one that is not in use:
# a laptop with two cards gives a game the weak one otherwise.
me="$(readlink -f "$0")"; here="$(dirname "$me")"
new="$here/FinalInvoice.next"; game="$here/game/FinalInvoice.x86_64"
if [ -x "$new" ] && ! pgrep -x FinalInvoice.x8 > /dev/null; then mv -f "$new" "$game"; fi      # built while the game was running
card=
choice="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/Final Invoice/gpu"
if [ -z "$DRI_PRIME" ] && [ -r "$choice" ]; then read -r card < "$choice"; fi
case "$card" in
  pci-*[!0-9a-f_]*) ;;                                                 # not from us
  pci-*) DRI_PRIME=$card ;;                                            # a card that is gone: the driver takes its usual one
  nvidia) if [ -e /proc/driver/nvidia/version ]; then export __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia; fi ;;
esac
export DRI_PRIME="${DRI_PRIME:-1}"
if [ -n "$APPIMAGE" ] && [ "$here" = "$(readlink -f "$APPDIR")" ]; then me=$APPIMAGE; fi
export FINAL_INVOICE_START="$me"          # for a restart
exec "$game" "$@"
