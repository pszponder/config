function ccrev --description 'Review staged changes with Claude Code'
    git diff --staged | claude -p 'Review this diff for bugs, edge cases, and style issues'
end
