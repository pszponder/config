# Write the theme colour into the Chromium-family managed policy folders.
# Usage: theme-browser-policy <rrggbb>
# Adapted from Omarchy's omarchy-theme-set-browser-policy (MIT, Copyright
# David Heinemeier Hansson). The dotfiles' theme command runs it through the
# passwordless sudo rule in theme-policy.nix, which allows exactly one
# six-digit argument. The caller chooses a colour, never a path.

# Fixed policy roots. Only browsers that are installed have one; this never
# creates a folder, which would hand a browser a policy root it lacks.
policy_dirs=(
	/etc/chromium/policies/managed
	/etc/opt/chrome/policies/managed
	/etc/brave/policies/managed
)

if (($# != 1)) || [[ ! $1 =~ ^[0-9a-f]{6}$ ]]; then
	echo "Usage: theme-browser-policy <rrggbb> (six lowercase hex digits)" >&2
	exit 1
fi
if ((EUID != 0)); then
	echo "theme-browser-policy must run as root (through sudo)." >&2
	exit 1
fi

color=$1
failed=0
staged=""
cleanup() {
	if [[ -n $staged ]]; then
		rm -f "$staged"
	fi
}
trap cleanup EXIT

for dir in "${policy_dirs[@]}"; do
	[[ -d $dir && ! -L $dir ]] || continue
	dest=$dir/dotfiles-theme.json
	staged=$(mktemp)
	printf '{"BrowserThemeColor": "#%s"}\n' "$color" >"$staged"
	# A link or folder in its place is replaced, never followed.
	if [[ -L $dest || -d $dest ]]; then
		rm -rf -- "$dest"
	fi
	if ! install -m 0644 -o root -g root -T "$staged" "$dest"; then
		echo "theme-browser-policy: cannot write $dest" >&2
		failed=1
	fi
	rm -f "$staged"
	staged=""
done

exit "$failed"
