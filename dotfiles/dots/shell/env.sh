# Set shared editor, pager, prompt, and PATH defaults for Bash and Zsh.
# Source before loading interactive aliases and tool integrations.

export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/starship/starship.toml"
export NVIM_APPNAME=nvim-lazyvim
export EDITOR=nvim VISUAL=nvim SUDO_EDITOR=nvim PAGER=less
if [ -r "${CARGO_HOME:-$HOME/.cargo}/env" ]; then
	# shellcheck source=/dev/null
	. "${CARGO_HOME:-$HOME/.cargo}/env"
fi
# fzf takes its colours from the current theme once `theme set` has written them.
if [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/omarchy" ]; then
	export FZF_DEFAULT_OPTS_FILE="$HOME/.local/state/omarchy/current/theme/fzf.opts"
elif [ -r "$HOME/.local/state/theme/current/theme/fzf.opts" ]; then
	export FZF_DEFAULT_OPTS_FILE="$HOME/.local/state/theme/current/theme/fzf.opts"
fi
case ":$PATH:" in
*":$HOME/.local/bin:"*) ;;
*) export PATH="$HOME/.local/bin:$PATH" ;;
esac
