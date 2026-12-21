function fedit --description 'Pick a file with fzf and open it in Neovim'
    set -l file (fzf --no-multi); or return
    nvim -- "$file"
end
