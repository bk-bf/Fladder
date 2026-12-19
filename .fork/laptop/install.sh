#!/usr/bin/env bash
# https://github.com/bk-bf/Fladder/issues/2
set -euo pipefail

here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
repo=$(cd "$here/../.." && pwd)
host=${1:-laptop}

home=$(ssh "$host" 'printf %s "$HOME"')
root=$home/.local/share/fladder-fork
icon=$home/.local/share/icons/hicolor/scalable/apps/fladder-fork.svg

ssh "$host" 'mkdir -p ~/.local/bin ~/.config/systemd/user ~/.local/share/applications ~/.local/share/icons/hicolor/scalable/apps'
rsync -a "$here/fladder-update" "$host:.local/bin/fladder-update"
rsync -a "$here/fladder-update.service" "$here/fladder-update.timer" "$host:.config/systemd/user/"
rsync -a "$repo/icons/fladder_icon.svg" "$host:$icon"
sed -e "s|@ROOT@|$root|" -e "s|@ICON@|$icon|" "$here/fladder.desktop.in" |
  ssh "$host" 'cat > ~/.local/share/applications/fladder.desktop'
ssh "$host" 'systemctl --user daemon-reload && systemctl --user enable --now fladder-update.timer && (update-desktop-database ~/.local/share/applications 2>/dev/null || true)'
echo "installed on $host; first build: ssh $host systemctl --user start fladder-update.service"
