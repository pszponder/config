#!/usr/bin/env bash
# Render only validated hex values. Theme files are data, never shell code.
set -euo pipefail
palette=$1
out=$2
mode=$3
declare -A c
pattern='^[[:space:]]*([a-z0-9_]+)[[:space:]]*=[[:space:]]*"(#[a-fA-F0-9]{6})"[[:space:]]*(#.*)?$'
while IFS= read -r line || [[ -n $line ]]; do
	if [[ $line =~ $pattern ]]; then c[${BASH_REMATCH[1]}]=${BASH_REMATCH[2]}; fi
done <"$palette"
# Current Omarchy uses named ANSI roles. Older themes use color0..color15.
if [[ -n ${c[bright_foreground]:-} ]]; then
	roles=(background red green yellow blue magenta cyan foreground muted bright_red bright_green bright_yellow bright_blue bright_magenta bright_cyan bright_foreground)
	for i in "${!roles[@]}"; do
		c[color$i]=${c[color$i]:-${c[${roles[$i]}]:-}}
	done
	c[cursor]=${c[cursor]:-${c[bright_foreground]}}
fi
for key in background foreground accent color{0..15}; do
	[[ -n ${c[$key]:-} ]] || {
		echo "Missing or invalid $key in $palette" >&2
		exit 1
	}
done
bg=${c[background]}
fg=${c[foreground]}
surface=${c[surface]:-${c[lighter_background]:-${c[color0]}}}
accent=${c[accent]}
red=${c[color1]}
green=${c[color2]}
purple=${c[color5]}
cyan=${c[color6]}
muted=${c[color8]}
cat >"$out/fzf.opts" <<END
--color=bg+:$surface,bg:$bg,spinner:$cyan,hl:$red
--color=fg:$fg,header:$red,info:$purple,pointer:$accent
--color=marker:$accent,fg+:$fg,prompt:$purple,hl+:$red
--color=selected-bg:${c[selection]:-${c[color0]}},border:$muted,label:$fg
END

# GNU ls, fd and eza share SGR escape parameters.
sgr() {
	printf '38;2;%d;%d;%d' "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}"
}
{
	printf 'di=01;%s:ln=%s:ex=%s:or=%s' "$(sgr "$accent")" "$(sgr "$cyan")" "$(sgr "$green")" "$(sgr "$red")"
	for ext in zip gz tar xz zst bz2 7z; do printf ':*.%s=%s' "$ext" "$(sgr "$red")"; done
	for ext in png jpg jpeg gif webp svg mp4; do printf ':*.%s=%s' "$ext" "$(sgr "$purple")"; done
	for ext in sh py rs go js ts lua nix; do printf ':*.%s=%s' "$ext" "$(sgr "$green")"; done
	for ext in toml yaml yml json conf; do printf ':*.%s=%s' "$ext" "$(sgr "$cyan")"; done
	printf '\n'
} >"$out/ls-colors"
printf '%s %s %s %s %s %s %s\n' "$accent" "$green" "$red" "$purple" "$cyan" "$muted" "$fg" >"$out/syntax"
cat >"$out/glow.json" <<END
{
  "document":{"block_prefix":"\\n","block_suffix":"\\n","margin":2,"color":"$fg"},
  "heading":{"block_suffix":"\\n","bold":true,"color":"$accent"},
  "h1":{"prefix":"# "},"h2":{"prefix":"## "},"h3":{"prefix":"### "},
  "strong":{"bold":true},"emph":{"italic":true},
  "list":{"level_indent":2},"item":{"block_prefix":"• "},"enumeration":{"block_suffix":". "},
  "block_quote":{"indent":1,"indent_token":"│ ","color":"$purple"},
  "link":{"color":"$cyan","underline":true},"link_text":{"color":"$accent","bold":true},
  "code":{"color":"$green","background_color":"$surface"},
  "code_block":{"margin":1,"color":"$green","theme":"catppuccin-$([[ $mode == dark ]] && echo mocha || echo latte)"}
}
END
printf '{"name":"Dotfiles","base":"%s","overrides":{"claude":"%s","error":"%s","success":"%s"}}\n' "$mode" "$accent" "$red" "$green" >"$out/claude.json"

if [[ ${4:-} == custom ]]; then
	# Generate both variants for Noctalia. Mode changes select another preset.
	terminal_group() {
		local i=$1 name
		for name in black red green yellow blue magenta cyan white; do
			[[ $name == black ]] || printf ','
			printf '"%s":"%s"' "$name" "${c[color$i]}"
			((i += 1))
		done
	}
	variant=$(
		cat <<END
{"primary":"$accent","on_primary":"$bg","secondary":"$cyan","on_secondary":"$bg",
"tertiary":"$purple","on_tertiary":"$bg","error":"$red","on_error":"$bg",
"surface":"$bg","on_surface":"$fg","surface_container":"$surface","on_surface_variant":"$fg",
"outline_variant":"$muted","hover":"$surface","on_hover":"$fg",
"terminal":{"background":"$bg","foreground":"$fg","cursor":"${c[cursor]:-$fg}","cursor_text":"$bg",
"selection_bg":"$accent","selection_fg":"$bg","normal":{$(terminal_group 0)},"bright":{$(terminal_group 8)}}}
END
	)
	printf '{"version":2,"base":"Dotfiles","dark":%s,"light":%s}\n' "$variant" "$variant" >"$out/noctalia.json"
fi

# shellcheck disable=SC1091 # Loaded relative to this script.
source "$(dirname "$0")/apps.sh"
