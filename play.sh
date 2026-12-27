#!/bin/sh
# Starts the built game on the strong graphics card. A laptop with two cards gives a game the weak one unless asked.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
# a build that was finished while the game was running
if [ -x build/FinalInvoice.next ] && ! pgrep -x FinalInvoice.x8 > /dev/null; then mv -f build/FinalInvoice.next build/FinalInvoice.x86_64; fi
export DRI_PRIME="${DRI_PRIME:-1}"
exec build/FinalInvoice.x86_64 "$@"
