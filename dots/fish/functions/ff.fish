function ff --description 'Fuzzy-find a file with a bat preview, using the arguments as the initial query'
    set -l query (string join " " -- $argv)
    fzf --query="$query" --preview 'bat --style=numbers --color=always {}'
end
