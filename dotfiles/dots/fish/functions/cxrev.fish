function cxrev --description 'Review staged changes with Codex CLI'
    git diff --staged | codex exec 'Review this diff for bugs and style issues'
end
