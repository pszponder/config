#!/usr/bin/env bash
# Exercise the real mise resolver without installing packages or changing HOME.
# Requires mise on PATH. All profile transitions use temporary homes.
set -Eeuo pipefail

# Use only the fixture home and offline mise state. Keep the last log for failures.
run_profile() {
	env -i PATH="$tmp/stub-bin:$PATH" HOME="$home" XDG_CONFIG_HOME="$config" \
		DOTFILES_THEME_STANDALONE="${standalone:-1}" OMARCHY_PATH="$tmp/omarchy-share" THEME_BROWSER_POLICY_HELPER="$tmp/no-policy-helper" \
		DOTFILES_BROWSER_SOCKET="$tmp/unused.sock" MISE_TRUSTED_CONFIG_PATHS="$tmp/dotfiles" MISE_OFFLINE=1 "$@" >"$tmp/log" 2>&1
}

# Check CLI defaults, invalid desktop combinations and side-effect-free previews.
test_server() {
	home=$tmp/server
	config=$home/.config
	mkdir "$home"
	if bash -s -- install <../setup.sh >"$tmp/log" 2>&1; then exit 1; fi
	grep -Fq 'reviewed Git checkout' "$tmp/log"
	if run_profile env -u MISE_TRUSTED_CONFIG_PATHS bash ../setup.sh dots --dry-run </dev/null; then
		exit 1
	fi
	grep -Fq 'mise -C dotfiles trust' "$tmp/log"
	if run_profile bash ../setup.sh dots --role server --desktop omarchy; then
		exit 1
	fi
	if run_profile bash ../setup.sh dots --role server --desktop noctalia; then
		exit 1
	fi
	run_profile bash ../setup.sh dots --role workstation --desktop noctalia --dry-run --only dotfiles,final-hook
	grep -q fonts.sh "$tmp/log"
	grep -q devenv.sh "$tmp/log"
	if grep -Eq 'omarchy\.sh|kanata\.sh|ssh\.sh|setup-git-hooks\.sh|remote-ssh\.sh' "$tmp/log"; then
		exit 1
	fi
	[[ ! -e $config/dotfiles && ! -e $config/noctalia ]]
	[[ ! -e $home/bootstrap-devenv-ran ]]
	run_profile bash ../setup.sh dots --only dotfiles,final-hook
	[[ -e $home/bootstrap-devenv-ran ]]
	[[ -L $config/git/config && ! -e $config/ghostty && ! -e $config/Code ]]
	[[ ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
	[[ ! -e $home/.local/bin/browser && ! -e $home/.local/bin/files && ! -e $home/.local/bin/terminal ]]
	grep -qx 'name = "dotfiles"' "$config/atuin/config.toml"
	grep -qx 'color_theme = "dotfiles"' "$config/btop/btop.conf"
	# The dotfiles hook applies the default theme on a machine without one.
	[[ $(<"$home/.local/state/theme/current/theme.name") == catppuccin ]]
	[[ -s $config/atuin/themes/dotfiles.toml && -s $config/btop/themes/dotfiles.theme ]]
	grep -qx 'model_reasoning_effort = "xhigh"' "$home/.codex/deep-review.config.toml"
	grep -qx 'model_reasoning_effort = "low"' "$home/.codex/fast.config.toml"
	echo '# local profile override' >>"$home/.codex/fast.config.toml"
	rm "$home/bootstrap-devenv-ran"
	run_profile bash ../setup.sh dots --only dotfiles </dev/null
	[[ ! -e $home/bootstrap-devenv-ran ]]
	grep -qx '# local profile override' "$home/.codex/fast.config.toml"
	run_profile mise config ls
	grep -q config.linux.toml "$tmp/log"
}

# Verify backup consent and repeatability, including an incompatible mise binary.
test_conflicts() {
	# Declining a backup must leave the original intact. Accepting it once
	# must preserve its contents even after a second apply.
	home=$tmp/conflict
	config=$home/.config
	mkdir -p "$config/mise"
	echo "# local settings" >"$config/mise/config.toml"
	# A failed first apply should restore files that have no replacement.
	mkdir "$tmp/failing-bin"
	cat >"$tmp/failing-bin/mise" <<'EOF'
#!/bin/sh
if [ "$3" = trust ]; then
	echo "$2: trusted"
	exit 0
fi
exit 42
EOF
	chmod +x "$tmp/failing-bin/mise"
	if PATH="$tmp/failing-bin:$PATH" run_profile bash ../setup.sh dots --only dotfiles <<<y; then
		exit 1
	else
		[[ $? == 42 ]]
	fi
	grep -qx "# local settings" "$config/mise/config.toml"
	# Even with backup consent, an old mise must fail before moving local files.
	mkdir "$tmp/old-bin"
	printf '%s\n' '#!/bin/sh' 'main() { echo "mise bootstrap --force-dotfiles"; }' 'main "$@"' >"$tmp/old-bin/mise"
	chmod +x "$tmp/old-bin/mise"
	if PATH="$tmp/old-bin:$PATH" run_profile bash ../setup.sh dots --role server --only dotfiles <<<y; then
		exit 1
	fi
	grep -Fq 'Unsupported mise' "$tmp/log"
	grep -qx "# local settings" "$config/mise/config.toml"
	if run_profile bash ../setup.sh dots --role server --only dotfiles <<<n; then
		exit 1
	fi
	grep -qx "# local settings" "$config/mise/config.toml"
	echo stock >"$home/.bashrc"
	if run_profile bash ../setup.sh dots --role server --only dotfiles <<<$'y\nn'; then exit 1; fi
	grep -qx "# local settings" "$config/mise/config.toml"
	grep -qx stock "$home/.bashrc"
	run_profile bash ../setup.sh dots --role server --only dotfiles <<<$'y\ny'
	touch "$config/dotfiles/noctalia"
	run_profile mise config ls
	if grep -q config.noctalia.toml "$tmp/log"; then exit 1; fi
	run_profile bash tests/smoke.sh || true
	grep -q 'Checking installed profile: server' "$tmp/log"
	run_profile bash ../setup.sh dots --only dotfiles </dev/null
	[[ $config/mise/config.toml -ef dots/mise/config.toml ]]
	backups=("$config"/mise.backup.*/config.toml)
	[[ ${#backups[@]} == 1 ]]
	grep -qx "# local settings" "${backups[0]}"
}

# Take over Omarchy's app configs with consent, but leave its desktop defaults alone.
test_omarchy() {
	home=$tmp/omarchy
	config=$home/.config
	mkdir -p "$config"/{ghostty,btop}
	printf 'font-family = "JetBrainsMono Nerd Font"\nfont-size = 15\n' >"$config/ghostty/config"
	echo stock >"$config/btop/btop.conf"
	echo stock >"$home/.bashrc"
	echo stock >"$config/mimeapps.list"
	echo stock >"$config/xdg-terminals.list"
	mkdir -p "$config/opencode"
	echo stock >"$config/opencode/cli.json"
	mkdir -p "$config"/{git,herdr,tmux}
	echo stock >"$config/git/config"
	echo stock >"$config/herdr/config.toml"
	echo stock >"$config/tmux/tmux.conf"
	printf 'ID=omarchy\n' >"$tmp/os-release"
	run_profile bash ../setup.sh dots --dry-run --only dotfiles,final-hook
	grep -q omarchy.sh "$tmp/log"
	run_profile bash ../setup.sh dots --role server --dry-run --only dotfiles,final-hook
	if grep -q omarchy.sh "$tmp/log"; then exit 1; fi
	rm "$tmp/os-release"
	run_profile bash ../setup.sh dots --role workstation --desktop omarchy --dry-run --only dotfiles,final-hook
	grep -q omarchy.sh "$tmp/log"
	for script in devenv kanata ssh remote-ssh; do
		grep -Fq "scripts/$script.sh" "$tmp/log"
	done
	[[ ! -e $config/dotfiles && ! -e $config/omarchy/themes ]]
	grep -Fq "CLI config requires backup before apply: $config/btop/btop.conf" "$tmp/log"
	grep -Fq "CLI config requires backup before apply: $config/opencode/cli.json" "$tmp/log"
	grep -qx 'font-size = 15' "$config/ghostty/config"
	for file in git/config herdr/config.toml tmux/tmux.conf; do
		# Mise prints a literal tilde in the preview.
		# shellcheck disable=SC2088
		grep -Fq "~/.config/$file would be moved" "$tmp/log"
		grep -qx stock "$config/$file"
	done
	# Declining keeps every stock file and saves no profile.
	if run_profile bash ../setup.sh dots --role workstation --desktop omarchy --only dotfiles </dev/null; then
		exit 1
	fi
	[[ ! -e $config/dotfiles/omarchy ]]
	grep -qx stock "$config/btop/btop.conf"
	# Migrate an existing VS Code installation without losing JSONC or synced data.
	mkdir -p "$home/.local/state/omarchy/current/theme"
	echo '{"name":"Catppuccin Mocha"}' >"$home/.local/state/omarchy/current/theme/vscode.json"
	mkdir -p "$config/Code/User" "$home/.vscode"
	ln -s "$PWD/dots/Code/User/keybindings.json" "$config/Code/User/keybindings.json"
	cat >"$config/Code/User/settings.json" <<'JSON'
{
  // "update.mode": "comment"
  "remote": {"update.mode": "nested", "url": "https://host/path,}"},
  "settingsSync.ignoredSettings": [/* custom */ "editor.fontSize",],
  "update.mode": "default",
}
JSON
	printf '%s\n' '{"crash-reporter-id":"fixture","enable-crash-reporter":true,}' >"$home/.vscode/argv.json"
	run_profile bash ../setup.sh dots --role workstation --desktop omarchy --only dotfiles < <(yes)
	[[ -f $config/dotfiles/omarchy && $home/.bashrc -ef dots/bash/bashrc ]]
	grep -Fq '"update.mode": "none"' "$config/Code/User/settings.json"
	grep -Fq '"password-store": "gnome-libsecret"' "$home/.vscode/argv.json"
	grep -Fq '"crash-reporter-id":"fixture"' "$home/.vscode/argv.json"
	grep -Fq '// "update.mode": "comment"' "$config/Code/User/settings.json"
	grep -Fq '"update.mode": "nested"' "$config/Code/User/settings.json"
	grep -Fq '"workbench.colorTheme", /* custom */ "editor.fontSize"' "$config/Code/User/settings.json"
	grep -Fq '"workbench.colorTheme": "Catppuccin Mocha"' "$config/Code/User/settings.json"
	[[ ! -L $config/Code/User/keybindings.json ]]
	cmp "$config/Code/User/keybindings.json" dots/Code/User/keybindings.json
	echo '[{"key":"ctrl+k","command":"sync.test"}]' >"$config/Code/User/keybindings.json"
	cp "$config/Code/User/settings.json" "$tmp/synced-settings"
	cp "$home/.vscode/argv.json" "$tmp/local-argv"
	grep -Fq /usr/share/omarchy/default/bash/env-bootstrap "$home/.bashrc"
	grep -qx 'color_theme = "current"' "$config/btop/btop.conf"
	grep -Fq '.local/state/omarchy/current/theme/ghostty.conf' "$config/ghostty/config.ghostty"
	[[ $config/omarchy/themed/atuin.toml.tpl -ef dots/omarchy/themed/atuin.toml.tpl ]]
	[[ -f $config/ghostty/config && -f $config/ghostty/config.ghostty && -f $config/Code/User/settings.json ]]
	grep -qx 'font-size = 15' "$config/ghostty/config"
	if grep -q '^font-\(family\|size\)' "$config/ghostty/config.ghostty"; then exit 1; fi
	for stock in "$home"/.shell-config.backup.*/.bashrc "$config"/btop/.dotfiles-backup.*/btop.conf \
		"$config"/opencode/.dotfiles-backup.*/cli.json \
		"$config/mimeapps.list" "$config/xdg-terminals.list"; do
		grep -qx stock "$stock"
	done
	[[ ! -e $config/environment.d && ! -e $home/.local/bin/browser && ! -e $home/.local/bin/terminal ]]
	[[ $config/omarchy/hooks/theme-set.d/50-dotfiles -ef dots/omarchy/hooks/theme-set.d/50-dotfiles ]]
	[[ $config/omarchy/hooks/post-update.d/50-dotfiles -ef dots/omarchy/hooks/post-update.d/50-dotfiles ]]
	[[ $config/opencode/cli.json -ef dots/opencode/cli.json ]]
	for file in git/config herdr/config.toml tmux/tmux.conf; do
		[[ $config/$file -ef dots/$file ]]
		grep -qx stock "$home"/.local/state/mise/dotfiles-backups/*/"${config#/}/$file"
	done
	[[ ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
	# Native refresh must work even without the standalone CLI or its state.
	local standalone=0
	printf '%s\n' '#!/bin/sh' 'exit 1' >"$tmp/stub-bin/omarchy-theme-set"
	# shellcheck disable=SC2016
	printf '%s\n' '#!/bin/sh' 'touch "$HOME/native-refresh"' >"$tmp/stub-bin/omarchy-theme-refresh"
	chmod +x "$tmp/stub-bin"/omarchy-theme-{set,refresh}
	mv dots/theme "$tmp/standalone-renderer"
	# A later run follows the saved marker without asking again.
	run_profile bash ../setup.sh dots --only dotfiles </dev/null
	grep -qx 'font-size = 15' "$config/ghostty/config"
	if grep -q '^font-\(family\|size\)' "$config/ghostty/config.ghostty"; then exit 1; fi
	[[ -f $home/native-refresh ]]
	cmp "$tmp/synced-settings" "$config/Code/User/settings.json"
	cmp "$tmp/local-argv" "$home/.vscode/argv.json"
	grep -q sync.test "$config/Code/User/keybindings.json"
	mv "$tmp/standalone-renderer" dots/theme
	standalone=1
	rm "$tmp/stub-bin"/omarchy-theme-{set,refresh}
	# Omarchy may regenerate its config with the theme already included.
	echo 'config-file = ?"~/.local/state/omarchy/current/theme/ghostty.conf"' >>"$config/ghostty/config"
	run_profile bash ../setup.sh dots --only dotfiles </dev/null
	if grep -q 'ghostty.conf' "$config/ghostty/config.ghostty"; then exit 1; fi
	# Seed a writable config on machines where previous bootstrap removed it.
	rm "$config/ghostty/config"
	run_profile bash ../setup.sh dots --only dotfiles </dev/null
	[[ -f $config/ghostty/config && ! -L $config/ghostty/config ]]
	grep -qx 'font-size = 12' "$config/ghostty/config"
	run_profile mise config ls
	grep -q config.workstation.toml "$tmp/log"
	grep -q config.omarchy.toml "$tmp/log"
	if grep -q config.noctalia.toml "$tmp/log"; then
		exit 1
	fi
	# Preserve templates that the user replaced with their own.
	ln -nsf "$home/local.tpl" "$config/omarchy/themed/fzf.opts.tpl"
	# An explicit server selection overrides the saved Omarchy marker.
	run_profile bash ../setup.sh dots --role server --only dotfiles </dev/null
	[[ -f $config/dotfiles/server ]]
	grep -q sync.test "$config/Code/User/keybindings.json"
	[[ ! -e $config/omarchy/hooks/theme-set.d/50-dotfiles ]]
	[[ ! -L $config/omarchy/themed/atuin.toml.tpl ]]
	[[ $(readlink "$config/omarchy/themed/fzf.opts.tpl") == "$home/local.tpl" ]]
	[[ ! -e $config/omarchy/hooks/post-update.d/50-dotfiles ]]
	grep -qx stock "$config/mimeapps.list"
}

# Exercise link migration and JSON merging before adding the Noctalia layer.
test_desktop() {
	home=$tmp/desktop
	config=$home/.config
	mkdir -p "$config" "$home/.claude"
	ln -s "$PWD/dots/.claude/statusline-command.sh" "$home/.claude/statusline-command.sh"
	ln -s "$PWD/dots/mimeapps.list" "$config/mimeapps.list"
	ln -s "$PWD/dots/xdg-terminals.list" "$config/xdg-terminals.list"
	printf '%s\n' '{"includeCoAuthoredBy":false}' >"$home/.claude/settings.json"
	run_profile bash ../setup.sh dots --role workstation --only dotfiles
	[[ $home/.claude/statusline-command.sh -ef dots/claude/statusline-command.sh ]]
	[[ $config/mimeapps.list -ef dots/xdg/mimeapps.list ]]
	[[ $config/xdg-terminals.list -ef dots/xdg/xdg-terminals.list ]]
	jq -e '.includeCoAuthoredBy == false and .statusLine.type == "command"' "$home/.claude/settings.json" >/dev/null
	[[ -f $config/ghostty/config.ghostty && -f $config/Code/User/settings.json ]]
	grep -Fxq 'font-family = "CaskaydiaCove Nerd Font"' "$config/ghostty/config.ghostty"
	grep -Fxq 'font-family = "JetBrainsMono Nerd Font"' "$config/ghostty/config.ghostty"
	grep -Fxq 'font-size = 12' "$config/ghostty/config.ghostty"
	[[ ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
	if grep -qi noctalia "$config/ghostty/config.ghostty" "$config/Code/User/settings.json"; then
		exit 1
	fi
	run_profile mise config ls
	grep -q config.workstation.toml "$tmp/log"
	run_profile bash ../setup.sh dots --role workstation --desktop noctalia --only dotfiles
	[[ -s $config/gtk-3.0/bookmarks && ! -e $config/luciole/bookmarks.tera && ! -L $config/luciole/bookmarks.tera ]]
	run_profile mise config ls
	grep -q config.noctalia.toml "$tmp/log"
}

# Simulate system desktop defaults and verify that a local server marker wins.
test_nixos() {
	home=$tmp/nixos
	config=$home/.config
	mkdir -p "$home" "$tmp/etc/dotfiles"
	touch "$tmp/NIXOS" "$tmp/etc/dotfiles/workstation" "$tmp/etc/dotfiles/noctalia"
	# Links from before wallpapers moved into the themes.
	mkdir -p "$home/Pictures/wallpapers" "$config/noctalia"
	ln -s "$PWD/dots/wallpapers/catppuccin-mocha.png" "$home/Pictures/wallpapers/catppuccin-mocha.png"
	ln -s "$PWD/dots/noctalia/sync-wallpaper.sh" "$config/noctalia/sync-wallpaper.sh"
	run_profile bash ../setup.sh dots --only dotfiles,final-hook
	[[ ! -e $home/bootstrap-devenv-ran ]]
	[[ -L $config/noctalia/config.toml && -L $config/umbriel/config.toml && -L $home/.local/bin/files ]]
	grep -Fq 'spawn ~/.local/bin/theme toggle' "$config/umbriel/config.toml"
	[[ $(readlink "$home/.local/state/theme/current/background") == */current/theme/backgrounds/catppuccin-mocha.png ]]
	grep -Fqx 'config-file = ?"~/.local/state/theme/current/theme/ghostty.conf"' "$config/ghostty/config.ghostty"
	[[ -s $home/.local/state/theme/current/theme/ghostty.conf ]]
	grep -q '"workbench.colorTheme": "Catppuccin Mocha"' "$config/Code/User/settings.json"
	# Re-applying dotfiles keeps the theme the theme command chose, without
	# reporting the setter's edit as local drift.
	run_profile "$home/.local/bin/theme" set catppuccin-latte
	grep -q '"workbench.colorTheme": "Catppuccin Latte"' "$config/Code/User/settings.json"
	run_profile bash ../setup.sh dots --only dotfiles </dev/null
	grep -q '"workbench.colorTheme": "Catppuccin Latte"' "$config/Code/User/settings.json"
	if grep -q 'edited since mise last wrote it' "$tmp/log"; then
		exit 1
	fi
	run_profile mise config ls
	grep -q config.nixos.toml "$tmp/log"
	run_profile bash ../setup.sh dots --role server --only dotfiles
	[[ ! -L $config/mimeapps.list && ! -L $config/xdg-terminals.list ]]
	[[ ! -L $home/Pictures/wallpapers/catppuccin-mocha.png && ! -L $config/noctalia/sync-wallpaper.sh ]]
	run_profile mise config ls
	if grep -Eq 'config\.(workstation|noctalia)\.toml' "$tmp/log"; then
		exit 1
	fi
}

# Copy the checkout once and give each scenario a separate home under the test root.
main() {
	# Never enter bootstrap’s interactive installer from a test.
	for tool in mise jq; do
		command -v "$tool" >/dev/null || {
			echo "Missing $tool on PATH. See docs/testing.md." >&2
			exit 1
		}
	done
	# Check the actual CLI because an older shell package can shadow a working host mise.
	if ! mise bootstrap --help | grep -F -- "--prune-dotfiles" >/dev/null; then
		printf "Unsupported mise at %s (%s). Need bootstrap --prune-dotfiles.\n" "$(command -v mise)" "$(mise --version)" >&2
		echo "Use mise 2026.11.6 or another compatible release, then re-enter devenv shell." >&2
		exit 1
	fi
	root=$(cd "$(dirname "$0")/.." && pwd)
	tmp=$(mktemp -d)
	trap 'rm -rf -- "$tmp"' EXIT
	trap 'tail -20 "$tmp/log"' ERR
	# The theme hook must not reach the host's editors (WSL can expose Windows
	# VS Code), a running desktop or terminal, or sudo.
	mkdir "$tmp/stub-bin"
	for tool in code code-insiders codium cursor noctalia pkill pywalfox sudo; do
		printf '%s\n' '#!/bin/sh' 'exit 0' >"$tmp/stub-bin/$tool"
		chmod +x "$tmp/stub-bin/$tool"
	done
	cp "$root/../setup.sh" "$tmp/"
	cp -R "$root" "$tmp/dotfiles"
	cd "$tmp/dotfiles"
	# Record the final hook without contacting Nix or modifying Git hooks.
	cat >scripts/devenv.sh <<'EOF'
touch "$HOME/bootstrap-devenv-ran"
EOF
	# Simulate both operating systems, even when run on a configured workstation.
	sed -i "s|/etc/NIXOS|$tmp/NIXOS|g; s|/etc/dotfiles|$tmp/etc/dotfiles|g; s|/etc/os-release|$tmp/os-release|g" dots/mise/miserc.toml scripts/profile.sh

	test_server
	test_conflicts
	test_omarchy
	test_desktop
	test_nixos
	echo "Dotfile profile tests passed"
}

main "$@"
