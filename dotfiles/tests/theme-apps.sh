#!/usr/bin/env bash
# Exercise real application files with temporary desktop and CLI settings.
set -euo pipefail
cd "$(dirname "$0")/../dots"
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
export HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state XDG_CACHE_HOME=$home/cache
export CLAUDE_CONFIG_DIR=$home/.claude CODEX_HOME=$home/.codex BAT_CONFIG_DIR=$home/config/bat
unset SSH_CONNECTION DISPLAY WAYLAND_DISPLAY BAT_THEME BAT_CONFIG_PATH BAT_CACHE_PATH
# shellcheck disable=SC2329 # Exported for the child scripts.
code() { return 1; }
export -f code
config=$XDG_CONFIG_HOME
vault="$home/Example Vault"
chrome=$config/mozilla/firefox/test/chrome
code=$config/Code/User/settings.json
mkdir -p "$config"/{Code/User,obsidian,ghostty,atuin,btop,bat,git} "$vault/.obsidian" "$chrome" "$CODEX_HOME"
touch "$chrome/../prefs.js"
jq -n --arg path "$vault" '{vaults:{test:{open:true,path:$path}}}' >"$config/obsidian/obsidian.json"
echo '{"enabledCssSnippets":["existing"],"cssTheme":"Catppuccin"}' >"$vault/.obsidian/appearance.json"
printf '{\n  // retain this\n  "workbench.colorTheme": "Catppuccin Mocha",\n  "editor.fontSize": 12\n}\n' >"$code"
echo 'theme = light:Catppuccin Latte,dark:Catppuccin Mocha' >"$config/ghostty/config.ghostty"
echo 'color_theme = "catppuccin_mocha.theme"' >"$config/btop/btop.conf"
echo 'name = "catppuccin-mocha-teal"' >"$config/atuin/config.toml"
printf '[tui]\ntheme = "catppuccin-mocha"\n[other]\ntheme = "untouched"\n' >"$CODEX_HOME/config.toml"
cp bat/config "$config/bat/config"
cp git/config "$config/git/config"
for id in tokyo-night gruvbox gruvbox-light; do
	bin/theme set "$id"
	# Desktop integration runs separately so the test cannot contact a real shell.
	mode=dark
	if [[ $id == gruvbox-light ]]; then mode=light; fi
	bash theme/apply.sh "$id" "$mode" custom yes
	accent=$(jq -r .accent "$config/theme/current/palette.json")
	for file in "$code" "$vault/.obsidian/snippets/dotfiles-palette.css" "$chrome/dotfiles-palette.css" "$config/atuin/themes/dotfiles.toml" "$config/btop/themes/dotfiles.theme" "$CODEX_HOME/themes/dotfiles-$id.tmTheme"; do
		grep -q "$accent" "$file"
	done
	grep -qx "theme = \"dotfiles-$id\"" "$CODEX_HOME/config.toml"
	grep -qx 'theme = "untouched"' "$CODEX_HOME/config.toml"
	grep -q 'theme/current/ghostty.conf' "$config/ghostty/config.ghostty"
	grep -q 'retain this' "$code"
	[[ $(grep -c 'BEGIN dotfiles' "$code") == 1 ]]
	sed '/^ *\/\//d' "$code" | jq -e '."editor.fontSize" == 12' >/dev/null
	syntax_theme=$(<"$config/theme/current/syntax-theme")
	[[ $(git config --global --includes --get delta.syntax-theme) == "$syntax_theme" ]]
	grep -Fxq -- "--theme=\"$syntax_theme\"" "$config/bat/config"
	jq -e '.enabledCssSnippets == ["existing","dotfiles-palette"]' "$vault/.obsidian/appearance.json" >/dev/null
	if command -v bat >/dev/null; then
		bat --list-themes | grep -Fx "$syntax_theme" >/dev/null
		echo 'if true; then echo test; fi' | bat --color=always --paging=never --style=plain -l bash >/dev/null
	fi
	if command -v nvim >/dev/null; then
		nvim -u NONE -i NONE --headless -c 'lua dofile("nvim-lazyvim/lua/plugins/colorscheme.lua")[2].opts.colorscheme(); print(vim.g.colors_name)' -c qa 2>&1 | grep -F "dotfiles-$id"
	fi
done
# Running Obsidian owns the settings file. Sync via the CLI using the
# registered vault ID and confirm the computed background, not just the file.
mkdir "$home/bin"
cat >"$home/bin/obsidian" <<'STUB'
#!/usr/bin/env bash
[[ $1 == vault=test ]] || exit 1
echo "$2" >>"$HOME/events"
case $2 in
snippets:enabled) echo existing ;;
snippet:enable) echo 'Enabled: dotfiles-palette' ;;
eval)
	if [[ $3 == *classList* ]]; then echo '=> true'
	else echo "=> $(jq -r .bg "$XDG_CONFIG_HOME/theme/current/palette.json")"; fi ;;
command) [[ $3 == id=theme:toggle-light-dark ]] ;;
*) exit 1 ;;
esac
STUB
chmod +x "$home/bin/obsidian"
ln -s example "$config/obsidian/SingletonLock"
sed -i '1s/^{/{"cli":true,/' "$config/obsidian/obsidian.json"
cp "$vault/.obsidian/appearance.json" "$home/before"
PATH="$home/bin:$PATH" bash theme/apply.sh gruvbox-light light custom yes
grep -qx snippet:enable "$home/events"
grep -qx command "$home/events"
cmp "$home/before" "$vault/.obsidian/appearance.json"
unlink "$config/obsidian/SingletonLock"
echo '{"addons":[{"id":"pywalfox@frewacom.org","active":true}]}' >"$chrome/../extensions.json"
bash theme/apply.sh gruvbox-light light custom yes
[[ ! -s $chrome/dotfiles-palette.css ]]
rm "$chrome/../extensions.json"
mkdir -p "$config/noctalia"
cp noctalia/config.toml "$config/noctalia/"
echo 'old static override' >"$chrome/dotfiles-palette.css"
bin/theme dark
bash theme/apply.sh catppuccin-mocha dark builtin yes
[[ ! -s $chrome/dotfiles-palette.css ]]
grep -q 'Catppuccin Mocha' "$code"
if grep -q 'BEGIN dotfiles' "$code"; then exit 1; fi
grep -q 'theme = "catppuccin-mocha"' "$CODEX_HOME/config.toml"
code() { [[ $1 == --list-extensions ]] && echo enkia.tokyo-night; }
bin/theme set tokyo-night
bash theme/apply.sh tokyo-night dark custom yes
grep -q '"workbench.colorTheme": "Tokyo Night"' "$code"
if grep -q "BEGIN dotfiles" "$code"; then exit 1; fi
echo 'Application theme tests passed'
