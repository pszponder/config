function pirev --description 'Review staged changes with Pi'
    git diff --staged | pi -p 'Review this diff for bugs, edge cases, and style issues'
end
