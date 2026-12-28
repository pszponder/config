#!/usr/bin/env bash
set -euo pipefail

# Install and validate the shared keymap before changing the running service.
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
keymap=$repo_dir/../nixconfig/modules/kanata/kanata.kbd
unit=dotfiles-kanata.service

if ((EUID == 0)); then
	echo "Run Kanata setup as your regular Omarchy user." >&2
	exit 1
fi

if [[ ! -x /usr/bin/kanata ]]; then
	omarchy pkg aur add kanata-bin
fi
/usr/bin/kanata --cfg "$keymap" --check

# Keep the system service's files root-owned and available before login.
sudo install -D -m 0644 -- "$keymap" /etc/dotfiles-kanata/kanata.kbd
sudo install -D -m 0644 -- "$repo_dir/dots/kanata/$unit" "/etc/systemd/system/$unit"
sudo systemctl daemon-reload
sudo systemctl enable "$unit"
sudo systemctl restart "$unit"
