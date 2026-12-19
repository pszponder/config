function copy --description 'Copy standard input to the system clipboard'
    if type -q pbcopy
        pbcopy
    else if type -q wl-copy
        wl-copy
    else if type -q xclip
        xclip -selection clipboard
    else if type -q xsel
        xsel --clipboard --input
    else
        echo 'copy: no clipboard command found' >&2
        return 1
    end
end
