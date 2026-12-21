function ffont --description 'Pick an installed font and print its fontconfig entry'
    fc-list | fzf $argv
end
