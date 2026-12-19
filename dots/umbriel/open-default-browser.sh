#!/bin/sh
set -ef

browser=$(xdg-settings get default-web-browser)
if [ -z "$browser" ]; then
	printf '%s\n' 'No default web browser is configured.' >&2
	exit 1
fi

IFS=:
for data_dir in "${XDG_DATA_HOME:-$HOME/.local/share}" ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
	desktop_file=$data_dir/applications/$browser
	if [ -f "$desktop_file" ]; then
		exec gio launch "$desktop_file"
	fi
done

printf 'Could not find the desktop entry for %s.\n' "$browser" >&2
exit 1
