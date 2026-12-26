function ocrev --description 'Review staged changes with OpenCode'
    git diff --staged | opencode run 'Review this diff for bugs, edge cases, and style issues'
end
