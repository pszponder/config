function occm --description 'Write a conventional commit message for staged changes with OpenCode'
    git diff --staged | opencode run 'Write a concise conventional commit message for this diff'
end
