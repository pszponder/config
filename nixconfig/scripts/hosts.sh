#!/usr/bin/env bash
set -eu
printf '%-24s %-16s %s\n' HOST PROFILE STATE
for template in hosts/*/default.nix; do
	[[ -f $template ]] || continue
	dir=${template%/*}
	# Report direct imports, including templates that cannot be evaluated yet.
	profile=$(sed -nE 's@^[^#]*[.][.]/[.][.]/profiles/(server|workstation)[.]nix.*@\1@p' "$template")
	state=template
	if [[ -f $dir/hardware-configuration.nix && -f $dir/disk.nix ]]; then state=configured; fi
	printf '%-24s %-16s %s\n' "${dir##*/}" "${profile:-unknown}" "$state"
done
