function fcd --description 'Pick a directory under the current directory and switch to it'
    set -l directory (find . -type d -print 2>/dev/null | fzf --no-multi); or return
    cd -- "$directory"
end
