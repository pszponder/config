# Pick a file with fzf and open it in Neovim.
function fedit
    set -l file (fzf --no-multi); or return
    nvim -- "$file"
end
