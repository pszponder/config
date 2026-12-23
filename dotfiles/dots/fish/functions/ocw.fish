function ocw --description 'Create a Git worktree and start OpenCode in it'
    set -l name $argv[1]
    test -n "$name"; or return 1
    git worktree add "../$name" -b "$name"; or return
    cd "../$name"; or return
    opencode
end
