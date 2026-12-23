function cccm --description 'Write a conventional commit message for staged changes with Claude Code'
    git diff --staged | claude -p 'Write a concise conventional commit message for this diff'
end
