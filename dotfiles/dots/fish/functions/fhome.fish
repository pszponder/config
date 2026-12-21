function fhome --description 'Search files under the home directory and print the selected path'
    find "$HOME" -type f -print 2>/dev/null | fzf --no-multi
end
