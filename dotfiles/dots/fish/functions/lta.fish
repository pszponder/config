function lta --description 'List the directory tree including hidden files, with Git status to the given depth (default 2)'
    set -l level 2
    test -n "$argv[1]"; and set level $argv[1]
    eza --tree --level=$level --long --no-user --no-permissions --no-filesize --icons=always --git --all
end
