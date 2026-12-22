# Initialize Fish and import the portable alias definitions.
# Keep exported defaults aligned with shell/env.sh for Bash and Zsh.
set -l config_home "$HOME/.config"
test -n "$XDG_CONFIG_HOME"; and set config_home "$XDG_CONFIG_HOME"
set -gx STARSHIP_CONFIG "$config_home/starship/starship.toml"
set -gx NVIM_APPNAME nvim-lazyvim
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx SUDO_EDITOR nvim
set -gx PAGER less
if test -z "$FZF_DEFAULT_OPTS_FILE"
    set -gx FZF_DEFAULT_OPTS_FILE "$config_home/shell/fzf.opts"
end
contains -- "$HOME/.local/bin" $PATH; or set -gx PATH "$HOME/.local/bin" $PATH
function _dotfiles_colors --on-event fish_prompt
    set -l dir "$__fish_config_dir/../theme/current"
    test -r "$dir/syntax"; or return 0
    read -l selected <"$dir/name"; or return 0
    test "$selected" != "$_dotfiles_preset"; or return 0
    set -g _dotfiles_preset "$selected"
    read -gx LS_COLORS <"$dir/ls-colors"
    if string match -q '*/shell/fzf.opts' -- "$FZF_DEFAULT_OPTS_FILE"
        set -gx FZF_DEFAULT_OPTS_FILE "$dir/fzf.opts"
    end
    read -l accent green red purple cyan muted fg <"$dir/syntax"
    set -g fish_color_command (string sub -s 2 "$accent")
    set -g fish_color_quote (string sub -s 2 "$green")
    set -g fish_color_error (string sub -s 2 "$red")
    set -g fish_color_operator (string sub -s 2 "$purple")
    set -g fish_color_option (string sub -s 2 "$cyan")
    set -g fish_color_autosuggestion (string sub -s 2 "$muted")
    set -g fish_color_param (string sub -s 2 "$fg")
end
_dotfiles_colors

status is-interactive; or return
set -g fish_greeting
fish_vi_key_bindings

function reload --description 'Reload the Fish configuration'
    set -l config "$__fish_config_dir/config.fish"
    printf 'Reloading Fish configuration from %s\n' "$config"
    source "$config"
end

function gwt --description 'Pick a Git worktree with fzf and switch to it'
    set -l directory (git wts); or return
    test -n "$directory"; or return 1
    cd -- "$directory"
end

if type -q mise
    mise activate fish | source
end

# Read the single-quoted alias declarations shared with Bash and Zsh.
set -l alias_files "$config_home/shell/aliases"
if type -q eza
    set -a alias_files "$config_home/shell/aliases-eza"
end
if type -q bat
    set -a alias_files "$config_home/shell/aliases-bat"
end

for alias_file in $alias_files
    while read -l line
        string match -qr "^alias (?<shortcut>[^=[:space:]]+)='(?<expansion>[^']*)'[[:space:]]*(#.*)?\$" -- "$line"
        or continue

        switch $shortcut
            case ls cat less
                alias "$shortcut" "$expansion"
            case '*'
                abbr --add -- "$shortcut" "$expansion"
        end
    end <"$alias_file"
end

if type -q opencode2
    abbr --add -- oc opencode2
end

if type -q starship
    starship init fish | source
end
if type -q atuin
    atuin init fish | source
end
if type -q zoxide
    zoxide init fish | source
end
if type -q devenv; and not functions -q _devenv_hook
    devenv hook fish | source
end

# Bind Ctrl-x Ctrl-f to fedit in Fish's vi mode.
bind -M insert \cx\cf 'fedit; commandline -f repaint'
bind -M default \cx\cf 'fedit; commandline -f repaint'
