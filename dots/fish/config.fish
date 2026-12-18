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

status is-interactive; or return
set -g fish_greeting
fish_vi_key_bindings

if type -q mise
    mise activate fish | source
end

source "$config_home/shell/aliases"
if type -q eza
    source "$config_home/shell/aliases-eza"
end
if type -q bat
    source "$config_home/shell/aliases-bat"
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
