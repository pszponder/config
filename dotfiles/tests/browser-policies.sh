#!/usr/bin/env bash
# Test the merger without writing system files or installing extensions.
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
shared=nixconfig/modules/browsers
render() {
	local browser=$1
	shift
	jq -es --arg browser "$browser" --slurpfile shared "$shared/firefox-policies.json" \
		--slurpfile engines "$shared/search-engines.json" -f dotfiles/scripts/browser-policies.jq "$@"
}
cat >"$tmp/package" <<'JSON'
{"policies":{"DisableAppUpdate":true,"DefaultSerialGuardSetting":3,"SearchEngines":{"Add":[{"Name":"Package","Alias":"pkg"}]}}}
JSON
cat >"$tmp/local" <<'JSON'
{"policies":{"Preferences":{"custom.pref":{"Value":true}},"SearchEngines":{"Add":[
  {"Name":"Local","Alias":"local","URLTemplate":"https://example.org/?q={searchTerms}"},
  {"Name":"GitHub","Alias":"gh","URLTemplate":"https://old.example.org/"}
]}}}
JSON
for browser in firefox zen; do
	render "$browser" "$tmp/package" "$tmp/local" >"$tmp/result"
	render "$browser" "$tmp/package" "$tmp/result" | cmp - "$tmp/result"
	jq -e --arg browser "$browser" --slurpfile engines "$shared/search-engines.json" '
		.policies | .DefaultSerialGuardSetting == 3 and .DisableAppUpdate and
		.Preferences["custom.pref"].Value and
		.Preferences["media.ffmpeg.vaapi.enabled"].Value and
		(.Preferences | has("media.hardware-video-decoding.force-enabled") | not) and
		((.Preferences | has("sidebar.verticalTabs")) == ($browser == "firefox")) and
		.ExtensionSettings["pywalfox@frewacom.org"].installation_mode == "force_installed" and
		(.SearchEngines.Add | length) == (($engines[0] | length) + 2) and
		any(.SearchEngines.Add[]; .Alias == "local")
	' "$tmp/result" >/dev/null
done
if echo '{"policies":false}' | render firefox 2>/dev/null; then exit 1; fi
echo "Browser policy tests passed"
