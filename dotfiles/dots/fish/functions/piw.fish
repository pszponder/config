function piw --description 'Create a Git worktree and start Pi in it'
    set -l name $argv[1]
    test -n "$name"; or return 1
    git worktree add "../$name" -b "$name"; or return
    cd "../$name"; or return
    pi
end
