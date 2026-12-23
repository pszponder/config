function ask2 --description 'Ask Claude Code and Codex CLI the same question'
    echo '=== Claude ==='
    claude -p $argv
    echo
    echo '=== Codex ==='
    codex exec $argv
end
