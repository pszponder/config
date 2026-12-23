function picm --description 'Write a conventional commit message for staged changes with Pi'
    git diff --staged | pi -p 'Write a concise conventional commit message for this diff'
end
