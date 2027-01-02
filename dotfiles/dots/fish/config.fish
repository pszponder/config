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
set -l cargo_home "$HOME/.cargo"
test -n "$CARGO_HOME"; and set cargo_home "$CARGO_HOME"
test -r "$cargo_home/env.fish"; and source "$cargo_home/env.fish"
# fzf takes its colours from the current theme once `theme set` has written them.
if test -f "$config_home/dotfiles/omarchy"
    set -gx FZF_DEFAULT_OPTS_FILE "$HOME/.local/state/omarchy/current/theme/fzf.opts"
else if test -r "$HOME/.local/state/theme/current/theme/fzf.opts"
    set -gx FZF_DEFAULT_OPTS_FILE "$HOME/.local/state/theme/current/theme/fzf.opts"
end
contains -- "$HOME/.local/bin" $PATH; or set -gx PATH "$HOME/.local/bin" $PATH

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

if type -q hunk
    abbr --add -- gd 'hunk diff'
else if type -q diffbandit
    abbr --add -- gd diffbandit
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

# Load the file picker without overriding history or directory navigation.
if type -q fzf
    set -lx FZF_CTRL_R_COMMAND ""
    set -lx FZF_ALT_C_COMMAND ""
    fzf --fish 2>/dev/null | source
end

# Bind Ctrl-x Ctrl-f to fedit in Fish's vi mode.
bind -M insert \cx\cf 'fedit; commandline -f repaint'
bind -M default \cx\cf 'fedit; commandline -f repaint'
