function paste --description 'Write the system clipboard contents to standard output'
    if type -q pbpaste
        pbpaste
    else if type -q wl-paste
        wl-paste --no-newline
    else if type -q xclip
        xclip -selection clipboard -o
    else if type -q xsel
        xsel --clipboard --output
    else
        echo 'paste: no clipboard command found' >&2
        return 1
    end
end
