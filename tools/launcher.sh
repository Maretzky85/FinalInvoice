#!/bin/sh
# build/FinalInvoice.x86_64 is this file; the game itself is in build/game. It asks for the strong graphics card:
# a laptop with two cards gives a game the weak one otherwise. DRI_PRIME=0 in front of the command = the weak card, for a long battery.
here="$(dirname "$(readlink -f "$0")")"
new="$here/FinalInvoice.next"; game="$here/game/FinalInvoice.x86_64"
if [ -x "$new" ] && ! pgrep -x FinalInvoice.x8 > /dev/null; then mv -f "$new" "$game"; fi      # built while the game was running
export DRI_PRIME="${DRI_PRIME:-1}"
exec "$game" "$@"
