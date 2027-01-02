#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")

bash "$scripts/../../setup.sh" dots --role workstation --desktop omarchy

omarchy pkg add visual-studio-code-bin zed omazed firefox zen-browser-bin ghostty
omarchy pkg add dropbox dropbox-cli libappindicator python-gpgme tailscale
systemctl --user enable --now dropbox.service
sudo systemctl enable --now tailscaled.service
sudo tailscale set --operator="$(id -un)"

# Let Omarchy confirm Docker group access and defer its reboot until after setup.
if command -v omarchy-setup-security-sudoless-docker >/dev/null; then
	OMARCHY_DEFER_REBOOT=1 omarchy-setup-security-sudoless-docker
fi
if [[ $(omarchy default terminal) != ghostty ]]; then
	omarchy default terminal ghostty
fi
omazed setup

# Firefox and Zen share Mozilla’s user native-messaging directory.
export PATH="$HOME/.local/bin:$PATH"
mise install uv
if ! command -v pywalfox >/dev/null; then
	mise exec uv -- uv tool install pywalfox
fi
pywalfox install --executable "$(command -v pywalfox)"
bash "$scripts/helium.sh"
