#!/usr/bin/env bash
set -euo pipefail

here=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")
shared="$here/../../nixconfig/modules/browsers"
omarchy pkg add helium-browser-bin

# Helium and Chromium share policies. Leave Omarchy's color.json and
# omarchy.json alone so theme changes continue to apply.
target=/etc/chromium/policies/managed/dotfiles.json
tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
# Use Helium's Web Store proxy. Its downloader strips query parameters,
# and Google returns "noupdate" without a Chromium version.
jq -en --slurpfile engines "$shared/search-engines.json" \
	--slurpfile extensions "$shared/chromium-extensions.json" '
	{
		SiteSearchSettings: $engines[0],
		ExtensionSettings: ($extensions[0] | map({
			key: ., value: {
				installation_mode: "normal_installed",
				update_url: "https://services.helium.imput.net/ext/"
			}
		}) | from_entries)
	}' >"$tmp"
if ! cmp -s "$tmp" "$target"; then
	elevate=sudo
	[[ -t 0 ]] || elevate=pkexec
	"$elevate" /usr/bin/install -D -b -m 0644 "$tmp" "$target"
fi

# Match Omarchy's browser setter while keeping its desktop link routing.
env -u BROWSER XDG_CURRENT_DESKTOP= xdg-settings set default-web-browser helium.desktop

# Helium writes Preferences on exit. Only update the default profile while idle.
profile="${XDG_CONFIG_HOME:-$HOME/.config}/net.imput.helium"
prefs="$profile/Default/Preferences"
# Reuse the policy staging file now that installation is complete.
settings=$tmp
jq --slurpfile ids "$shared/chromium-extensions.json" '
	.extensions.pinned_extensions = [$ids[0]["Dark Reader"], $ids[0].Bitwarden]
' "$here/helium-preferences.json" >"$settings"
if [[ -L $profile/SingletonLock ]]; then
	echo "Helium is running. To refresh preferences, quit it and rerun just dots helium."
	exit 0
fi
if [[ -L $prefs ]]; then
	echo "Skipping symlinked Helium preferences: $prefs" >&2
	exit 0
fi
umask 077
mkdir -p "$profile/Default"
if [[ ! -e $prefs ]]; then
	install -m 0600 "$settings" "$prefs"
else
	# Seed Vertical only when there is no saved layout.
	effective_settings=$(jq -ce --slurpfile settings "$settings" '
		(.helium.browser // {} | has("layout")) as $has_layout
		| $settings[0]
		| if $has_layout then del(.helium.browser.layout) else . end
	' "$prefs")
	if jq -e --argjson settings "$effective_settings" 'contains($settings)' "$prefs" >/dev/null; then
		exit 0
	fi
	staged=$(mktemp "$prefs.XXXXXX")
	trap 'rm -f -- "$tmp" "$staged"' EXIT
	jq -ces --argjson settings "$effective_settings" '
		def keep_pins($existing): ($existing // []) as $pins | $pins + (. - $pins);
		if length == 1 and (.[0] | type == "object")
		then .[0] as $old | $old * $settings
			| .extensions.pinned_extensions |= keep_pins($old.extensions.pinned_extensions)
			| .toolbar.pinned_actions |= keep_pins($old.toolbar.pinned_actions)
		else error("Invalid Helium preferences") end
	' "$prefs" >"$staged"
	if [[ ! -L $profile/SingletonLock ]]; then
		mv -- "$staged" "$prefs"
	fi
fi
