# Pick a directory under the current directory and switch to it.
function fcd
    set -l directory (find . -type d -print 2>/dev/null | fzf --no-multi); or return
    cd -- "$directory"
end
