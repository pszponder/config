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

# Read generated data without evaluating imported theme files.
# Zsh plugins consume their style variables at runtime.
# shellcheck disable=SC2034
_dotfiles_colors() {
	local dir="${XDG_CONFIG_HOME:-$HOME/.config}/theme/current" selected
	[ -r "$dir/syntax" ] || return 0
	IFS= read -r selected <"$dir/name" || return 0
	[ "$selected" != "${_dotfiles_preset:-}" ] || return 0
	_dotfiles_preset=$selected
	IFS= read -r LS_COLORS <"$dir/ls-colors"
	export LS_COLORS
	case "$FZF_DEFAULT_OPTS_FILE" in
	*/shell/fzf.opts) export FZF_DEFAULT_OPTS_FILE="$dir/fzf.opts" ;;
	esac
	if [ -n "${ZSH_VERSION:-}" ]; then
		local accent green red purple cyan muted fg
		read -r accent green red purple cyan muted fg <"$dir/syntax"
		typeset -g ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=$muted"
		typeset -gA ZSH_HIGHLIGHT_STYLES
		ZSH_HIGHLIGHT_STYLES[command]="fg=$accent"
		ZSH_HIGHLIGHT_STYLES[builtin]="fg=$accent"
		local key
		key=unknown-token
		ZSH_HIGHLIGHT_STYLES[$key]="fg=$red"
		for key in single-quoted-argument double-quoted-argument; do
			ZSH_HIGHLIGHT_STYLES[$key]="fg=$green"
		done
		key=reserved-word
		ZSH_HIGHLIGHT_STYLES[$key]="fg=$purple"
		key=single-hyphen-option
		ZSH_HIGHLIGHT_STYLES[$key]="fg=$cyan"
		ZSH_HIGHLIGHT_STYLES[default]="fg=$fg"
	fi
}
_dotfiles_colors
