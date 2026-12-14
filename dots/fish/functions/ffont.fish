# Pick an installed font and print its fontconfig entry.
function ffont
    fc-list | fzf $argv
end
