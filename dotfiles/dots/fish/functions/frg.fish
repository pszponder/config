function frg --description 'Search file contents and open a match in Neovim'
    set -l config_home "$HOME/.config"
    test -n "$XDG_CONFIG_HOME"; and set config_home "$XDG_CONFIG_HOME"
    sh "$config_home/shell/frg.sh" $argv
end
