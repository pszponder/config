#!/usr/bin/env bash
# Exercise bootstrap in a temporary home without installing system files.
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config"
export PATH="$tmp/bin:$PATH"
mkdir -p "$tmp/bin" "$tmp/dotfiles/scripts"
ln -s "$PWD/nixconfig" "$tmp/nixconfig"
cp dotfiles/scripts/helium-preferences.json "$tmp/dotfiles/scripts/"
script="$tmp/dotfiles/scripts/helium.sh"
sed "s|^target=/etc/|target=$tmp/etc/|" dotfiles/scripts/helium.sh >"$script"
cat >"$tmp/bin/omarchy" <<'SH'
#!/bin/bash
[[ $* == 'pkg add helium-browser-bin' ]]
SH
cat >"$tmp/bin/xdg-settings" <<'SH'
#!/bin/bash
[[ $* == 'set default-web-browser helium.desktop' && ! -v BROWSER && -z $XDG_CURRENT_DESKTOP ]] || exit 1
touch "$XDG_CONFIG_HOME/default-set"
SH
cat >"$tmp/bin/pkexec" <<'SH'
#!/bin/bash
[[ ${!#} == "${XDG_CONFIG_HOME%/*}"/etc/* ]] || exit 1
exec "$@"
SH
chmod +x "$tmp/bin/"*
ln -s pkexec "$tmp/bin/sudo"

profile="$XDG_CONFIG_HOME/net.imput.helium"
prefs="$profile/Default/Preferences"
policy="$tmp/etc/chromium/policies/managed/dotfiles.json"
mkdir -p "$profile"
ln -s running "$profile/SingletonLock"
bash "$script" </dev/null
[[ ! -e $prefs && -e $XDG_CONFIG_HOME/default-set ]]
unlink "$profile/SingletonLock"
bash "$script" </dev/null
jq -e ' .session.restore_on_startup == 1 and (.helium.browser | .layout == 2 and .zen_mode and .mru_tab_cycling)' "$prefs" >/dev/null
jq 'del(.helium.browser.layout)' "$prefs" >"$tmp/without-layout"
mv "$tmp/without-layout" "$prefs"
bash "$script" </dev/null
jq -e '.helium.browser.layout == 2' "$prefs" >/dev/null
shared=nixconfig/modules/browsers
jq -e --slurpfile ids "$shared/chromium-extensions.json" '
	.toolbar.pinned_actions == ["kActionDevTools", "kActionTabSearch"] and
	.extensions.pinned_extensions == [$ids[0]["Dark Reader"], $ids[0].Bitwarden]
' "$prefs" >/dev/null
jq -e --slurpfile engines "$shared/search-engines.json" --slurpfile ids "$shared/chromium-extensions.json" '
	.SiteSearchSettings == $engines[0] and
	(.ExtensionSettings | keys) == ($ids[0] | map(.) | sort) and
	all(.ExtensionSettings[]; .installation_mode == "normal_installed" and
		.update_url == "https://services.helium.imput.net/ext/") and
	(has("BrowserThemeColor") | not)
' "$policy" >/dev/null
echo '{"toolbar":{"pinned_actions":["other","kActionDevTools"]},"extensions":{"pinned_extensions":["other"]},"helium":{"browser":{"layout":1,"zen_mode":false}},"user":true}' >"$prefs"
bash "$script" </dev/null
jq -e --slurpfile ids "$shared/chromium-extensions.json" '
	.extensions.pinned_extensions == ["other", $ids[0]["Dark Reader"], $ids[0].Bitwarden] and
	.toolbar.pinned_actions == ["other", "kActionDevTools", "kActionTabSearch"] and
	.user and .session.restore_on_startup == 1 and
	(.helium.browser | .layout == 1 and .zen_mode and .mru_tab_cycling)' "$prefs" >/dev/null
[[ ! -e $policy~ ]]
cp "$prefs" "$tmp/expected"
bash "$script" </dev/null
cmp "$tmp/expected" "$prefs"
echo "Helium bootstrap tests passed"
