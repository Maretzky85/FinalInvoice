#!/usr/bin/env bash
# Copies the game to a Steam Deck over ssh.   tools/to_deck.sh deck@ADDRESS
# Once on the Deck (desktop mode, Konsole):  passwd   then   sudo systemctl enable --now sshd
# After the first copy: Steam > Add a Non-Steam Game > Browse > /home/deck/FinalInvoice/FinalInvoice.x86_64
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
to="${1:?usage: tools/to_deck.sh deck@ADDRESS}"
bin=build/game/FinalInvoice.x86_64
[ -s "$bin" ] || { echo "No build yet: run ./build.sh first" >&2; exit 1; }
if [ -n "$(find . -path ./build -prune -o -path ./.git -prune -o -path ./.godot -prune -o -path ./tools -prune -o -type f -newer "$bin" -not -name '*.md' -print -quit)" ]; then
	echo "Note: the game changed since this build; ./build.sh makes a new one." >&2
fi
ssh "$to" 'mkdir -p ~/FinalInvoice'
# Copy next to the old one, then swap, so a broken copy never replaces a working game.
scp "$bin" "$to:FinalInvoice/new.x86_64"
ssh "$to" 'chmod +x ~/FinalInvoice/new.x86_64 && mv ~/FinalInvoice/new.x86_64 ~/FinalInvoice/FinalInvoice.x86_64'
echo "Done: ~/FinalInvoice/FinalInvoice.x86_64 on $to"
