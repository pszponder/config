function fopen --description 'Pick a file with fzf and open it with the default desktop app'
    set -l file (fzf --no-multi); or return
    if not string match -q '/*' -- "$file"
        set file "./$file"
    end
    xdg-open "$file"
end
