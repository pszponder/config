# Generated from the current palette. git/config includes this file for delta's colours.
# Adapted from catppuccin/delta (MIT) with the palette of the current theme.
[delta]
	features = dotfiles
[delta "dotfiles"]
	{{ mode }} = true
	blame-palette = "{{ background }} {{ dark_background }} {{ darker_background }} {{ lighter_background }} {{ selection }}"
	commit-decoration-style = "{{ dark_foreground }}" bold box ul
	file-decoration-style = "{{ dark_foreground }}"
	file-style = "{{ foreground }}"
	hunk-header-decoration-style = "{{ dark_foreground }}" box ul
	hunk-header-file-style = bold
	hunk-header-line-number-style = bold "{{ light_foreground }}"
	hunk-header-style = file line-number syntax
	line-numbers-left-style = "{{ color8 }}"
	line-numbers-minus-style = bold "{{ red }}"
	line-numbers-plus-style = bold "{{ green }}"
	line-numbers-right-style = "{{ color8 }}"
	line-numbers-zero-style = "{{ color8 }}"
	minus-emph-style = bold syntax "{{ mix background red 35% }}"
	minus-style = syntax "{{ mix background red 20% }}"
	plus-emph-style = bold syntax "{{ mix background green 35% }}"
	plus-style = syntax "{{ mix background green 20% }}"
	map-styles = \
		bold purple => syntax "{{ mix background magenta 35% }}", \
		bold blue => syntax "{{ mix background blue 35% }}", \
		bold cyan => syntax "{{ mix background cyan 35% }}", \
		bold yellow => syntax "{{ mix background yellow 35% }}"
	# bat builds this theme into its cache from the current theme's bat.tmTheme.
	syntax-theme = dotfiles
