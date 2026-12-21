# Set shared editor, pager, prompt, and PATH defaults for Bash and Zsh.
# Source before loading interactive aliases and tool integrations.

export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/starship/starship.toml"
export NVIM_APPNAME=nvim-lazyvim
export EDITOR=nvim VISUAL=nvim SUDO_EDITOR=nvim PAGER=less
export FZF_DEFAULT_OPTS_FILE="${FZF_DEFAULT_OPTS_FILE:-${XDG_CONFIG_HOME:-$HOME/.config}/shell/fzf.opts}"
case ":$PATH:" in
*":$HOME/.local/bin:"*) ;;
*) export PATH="$HOME/.local/bin:$PATH" ;;
esac
