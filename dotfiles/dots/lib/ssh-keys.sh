# Shared by bootstrap and interactive key creation. Requires OpenSSH and a TTY.
# Callers must hold the directory lock across both the check and generation.

# A dangling link still reserves the name, including the public half.
key_path_taken() {
	[[ -e $1 || -L $1 || -e $1.pub || -L $1.pub ]]
}

# Write a pair for the supplied path, comment and type while the caller holds the lock.
write_key_pair() {
	local path=$1 comment=$2 type=$3
	local -a options=(-t "$type")
	if [[ $type == rsa ]]; then
		options+=(-b 4096)
	fi
	# Bootstrap may consume stdin for other prompts.
	ssh-keygen "${options[@]}" -f "$path" -C "$comment" </dev/tty
}
