function askall --description 'Ask Claude Code, Codex CLI, OpenCode and Pi the same question'
    echo '=== Claude ==='
    claude -p $argv
    echo
    echo '=== Codex ==='
    codex exec $argv
    echo
    echo '=== OpenCode ==='
    opencode run $argv
    echo
    echo '=== Pi ==='
    pi -p $argv
end
