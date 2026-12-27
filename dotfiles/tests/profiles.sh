#!/usr/bin/env bash
# Exercise the real mise resolver without installing packages or changing HOME.
# Requires mise on PATH. All profile transitions use temporary homes.
set -Eeuo pipefail

# Use only the fixture home and offline mise state. Keep the last log for failures.
run_profile() {
	env -i PATH="$PATH" HOME="$home" XDG_CONFIG_HOME="$config" \
		DOTFILES_BROWSER_SOCKET="$tmp/unused.sock" MISE_TRUSTED_CONFIG_PATHS="$tmp/dotfiles" MISE_OFFLINE=1 "$@" >"$tmp/log" 2>&1
}

# Check CLI defaults, invalid desktop combinations and side-effect-free previews.
test_server() {
	home=$tmp/server
	config=$home/.config
	mkdir "$home"
	if run_profile ./bootstrap.sh --role server --desktop omarchy; then
		exit 1
	fi
	if run_profile ./bootstrap.sh --role server --desktop noctalia; then
		exit 1
	fi
	run_profile ./bootstrap.sh --role workstation --desktop noctalia --dry-run --only dotfiles,final-hook
	grep -q bootstrap-fonts.sh "$tmp/log"
	[[ ! -e $config/dotfiles && ! -e $config/noctalia ]]
	run_profile ./bootstrap.sh --only dotfiles,final-hook
	[[ -L $config/git/config && ! -e $config/ghostty && ! -e $config/Code ]]
	[[ ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
	[[ ! -e $home/.local/bin/browser && ! -e $home/.local/bin/files && ! -e $home/.local/bin/terminal ]]
	grep -qx 'name = "catppuccin-mocha-teal"' "$config/atuin/config.toml"
	grep -qx 'color_theme = "catppuccin_mocha.theme"' "$config/btop/btop.conf"
	[[ -s $config/atuin/themes/catppuccin-mocha-teal.toml && -s $config/btop/themes/catppuccin_mocha.theme ]]
	grep -qx 'model_reasoning_effort = "xhigh"' "$home/.codex/deep-review.config.toml"
	grep -qx 'model_reasoning_effort = "low"' "$home/.codex/fast.config.toml"
	echo '# local profile override' >>"$home/.codex/fast.config.toml"
	run_profile ./bootstrap.sh --only dotfiles </dev/null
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
	printf '%s\n' '#!/bin/sh' 'exit 42' >"$tmp/failing-bin/mise"
	chmod +x "$tmp/failing-bin/mise"
	if PATH="$tmp/failing-bin:$PATH" run_profile ./bootstrap.sh --only dotfiles <<<y; then
		exit 1
	else
		[[ $? == 42 ]]
	fi
	grep -qx "# local settings" "$config/mise/config.toml"
	# Even with backup consent, an old mise must fail before moving local files.
	mkdir "$tmp/old-bin"
	printf '%s\n' '#!/bin/sh' 'main() { echo "mise bootstrap --force-dotfiles"; }' 'main "$@"' >"$tmp/old-bin/mise"
	chmod +x "$tmp/old-bin/mise"
	if PATH="$tmp/old-bin:$PATH" run_profile ./bootstrap.sh --role server --only dotfiles <<<y; then
		exit 1
	fi
	grep -Fq 'Unsupported mise' "$tmp/log"
	grep -qx "# local settings" "$config/mise/config.toml"
	if run_profile ./bootstrap.sh --role server --only dotfiles <<<n; then
		exit 1
	fi
	grep -qx "# local settings" "$config/mise/config.toml"
	echo stock >"$home/.bashrc"
	if run_profile ./bootstrap.sh --role server --only dotfiles <<<$'y\nn'; then exit 1; fi
	grep -qx "# local settings" "$config/mise/config.toml"
	grep -qx stock "$home/.bashrc"
	run_profile ./bootstrap.sh --role server --only dotfiles <<<$'y\ny'
	touch "$config/dotfiles/noctalia"
	run_profile mise config ls
	if grep -q config.noctalia.toml "$tmp/log"; then exit 1; fi
	run_profile bash tests/smoke.sh || true
	grep -q 'Checking installed profile: server' "$tmp/log"
	run_profile ./bootstrap.sh --only dotfiles </dev/null
	[[ $config/mise/config.toml -ef dots/mise/config.toml ]]
	backups=("$config"/mise.backup.*/config.toml)
	[[ ${#backups[@]} == 1 ]]
	grep -qx "# local settings" "${backups[0]}"
}

# Preserve stock files until an explicit profile change transfers ownership.
test_omarchy() {
	home=$tmp/omarchy
	config=$home/.config
	mkdir -p "$config"/{ghostty,btop}
	echo stock >"$config/ghostty/config.ghostty"
	echo stock >"$config/btop/btop.conf"
	echo stock >"$home/.bashrc"
	run_profile ./bootstrap.sh --role workstation --desktop omarchy --dry-run --only dotfiles
	[[ ! -e $config/dotfiles && ! -e $config/omarchy/themes ]]
	run_profile ./bootstrap.sh --role workstation --desktop omarchy --only dotfiles
	run_profile ./bootstrap.sh --only dotfiles
	run_profile mise config ls
	grep -q config.linux.toml "$tmp/log"
	[[ ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
	for stock in "$home/.bashrc" "$config/ghostty/config.ghostty" "$config/btop/btop.conf"; do
		grep -qx stock "$stock"
	done
	mv "$home/.bashrc" "$home/.bashrc.stock"
	# An explicit server preview must override the saved Omarchy marker.
	run_profile ./bootstrap.sh --role server --dry-run --only dotfiles
	grep -Fq "CLI config requires backup before apply: $config/btop/btop.conf" "$tmp/log"
	[[ -f $config/dotfiles/omarchy ]]
	grep -qx stock "$config/btop/btop.conf"
	mv "$config/ghostty/config.ghostty" "$home/ghostty.stock"
	mv "$config/btop/btop.conf" "$home/btop.stock"
	run_profile ./bootstrap.sh --role server --only dotfiles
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
	run_profile ./bootstrap.sh --role workstation --only dotfiles
	[[ $home/.claude/statusline-command.sh -ef dots/claude/statusline-command.sh ]]
	[[ $config/mimeapps.list -ef dots/xdg/mimeapps.list ]]
	[[ $config/xdg-terminals.list -ef dots/xdg/xdg-terminals.list ]]
	jq -e '.includeCoAuthoredBy == false and .statusLine.type == "command"' "$home/.claude/settings.json" >/dev/null
	[[ -f $config/ghostty/config.ghostty && -f $config/Code/User/settings.json ]]
	[[ ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
	if grep -qi noctalia "$config/ghostty/config.ghostty" "$config/Code/User/settings.json"; then
		exit 1
	fi
	run_profile mise config ls
	grep -q config.workstation.toml "$tmp/log"
	run_profile ./bootstrap.sh --role workstation --desktop noctalia --only dotfiles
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
	run_profile ./bootstrap.sh --only dotfiles,final-hook
	[[ -L $config/noctalia/config.toml && -L $config/umbriel/config.toml ]]
	[[ -L $home/Pictures/wallpapers/catppuccin-mocha.png && -L $home/.local/bin/files ]]
	grep -q "Catppuccin Mocha" "$config/ghostty/config.ghostty"
	grep -q "Catppuccin Mocha" "$config/Code/User/settings.json"
	[[ -s $config/noctalia/sync-wallpaper.sh ]]
	run_profile mise config ls
	grep -q config.nixos.toml "$tmp/log"
	run_profile ./bootstrap.sh --role server --only dotfiles
	[[ ! -L $config/mimeapps.list && ! -L $config/xdg-terminals.list ]]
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
	cp -R "$root" "$tmp/dotfiles"
	cd "$tmp/dotfiles"
	# Simulate both operating systems, even when run on a configured workstation.
	sed -i "s|/etc/NIXOS|$tmp/NIXOS|g; s|/etc/dotfiles|$tmp/etc/dotfiles|g" dots/mise/miserc.toml

	test_server
	test_conflicts
	test_omarchy
	test_desktop
	test_nixos
	echo "Dotfile profile tests passed"
}

main "$@"
