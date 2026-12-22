#!/usr/bin/env bash
# shellcheck disable=SC2154
# Sourced by render.sh after palette validation. Only hex colors enter templates.
yellow=${c[color3]}
blue=${c[color4]}
selection=${c[selection]:-$surface}
# The ANSI "bright black" used for borders can be too faint for text.
comment=${c[dark_foreground]:-$muted}
if [[ $selection == "$bg" ]]; then selection=$accent; fi

{
	printf 'background = %s\nforeground = %s\ncursor-color = %s\n' "$bg" "$fg" "${c[cursor]:-$accent}"
	printf 'selection-background = %s\nselection-foreground = %s\n' "$accent" "$bg"
	for i in {0..15}; do printf 'palette = %s=%s\n' "$i" "${c[color$i]}"; done
} >"$out/ghostty.conf"

cat >"$out/atuin.toml" <<END
[theme]
name = "dotfiles"

[colors]
AlertInfo = "$green"
AlertWarn = "$yellow"
AlertError = "$red"
Annotation = "$cyan"
Base = "$fg"
Guidance = "$comment"
Important = "$red"
Title = "$accent"
END
{
	for pair in main_bg:$bg main_fg:$fg title:$fg hi_fg:$accent selected_bg:$accent selected_fg:$bg inactive_fg:$comment graph_text:$fg meter_bg:$surface proc_misc:$cyan cpu_box:$purple mem_box:$green net_box:$red proc_box:$accent div_line:$muted; do
		printf 'theme[%s]="%s"\n' "${pair%:*}" "${pair#*:}"
	done
	for group in temp cpu free cached available used download upload process; do
		printf 'theme[%s_start]="%s"\ntheme[%s_mid]="%s"\ntheme[%s_end]="%s"\n' "$group" "$green" "$group" "$accent" "$group" "$red"
	done
} >"$out/btop.theme"

cat >"$out/palette.json" <<END
{"bg":"$bg","fg":"$fg","surface":"$surface","accent":"$accent","muted":"$comment","red":"$red","green":"$green","blue":"$blue","cyan":"$cyan","purple":"$purple","yellow":"$yellow","mode":"$mode"}
END
cat >"$out/obsidian.css" <<END
body.theme-light, body.theme-dark {
  color-scheme: $mode;
  --background-primary: $bg;
  --background-primary-alt: $surface;
  --background-secondary: $surface;
  --background-secondary-alt: $bg;
  --background-modifier-border: $muted;
  --background-modifier-hover: ${accent}24;
  --text-normal: $fg;
  --text-muted: $comment;
  --text-accent: $accent;
  --interactive-accent: $accent;
  --text-on-accent: $bg;
  --link-color: $accent;
  --link-external-color: $cyan;
  --code-normal: $green;
  --code-background: $surface;
  --titlebar-background: $surface;
  --titlebar-background-focused: $surface;
  --tab-background-active: $bg;
  --text-selection: ${accent}44;
}
END
cat >"$out/firefox.css" <<END
:root, :root[lwtheme] {
  --lwt-accent-color: $bg !important;
  --lwt-text-color: $fg !important;
  --toolbar-bgcolor: $surface !important;
  --toolbar-color: $fg !important;
  --toolbar-field-background-color: $bg !important;
  --toolbar-field-color: $fg !important;
  --toolbar-field-focus-background-color: $bg !important;
  --toolbar-field-focus-color: $fg !important;
  --lwt-tab-line-color: $accent !important;
  --tab-selected-bgcolor: $surface !important;
  --tab-selected-textcolor: $accent !important;
  --focus-outline-color: $accent !important;
}
#navigator-toolbox, #TabsToolbar { background: $bg !important; color: $fg !important; }
#nav-bar, #PersonalToolbar { background: $surface !important; color: $fg !important; }
.tab-background[selected] { background: $surface !important; box-shadow: inset 0 2px $accent !important; }
END

# Generated overrides are confined to a marked section of VS Code's JSONC.
cat >"$out/vscode.jsonc" <<END
  // BEGIN dotfiles palette
  "workbench.colorCustomizations": {
    "editor.background":"$bg", "editor.foreground":"$fg", "editorCursor.foreground":"$accent",
    "editor.selectionBackground":"${accent}44", "editor.lineHighlightBackground":"$surface",
    "activityBar.background":"$bg", "activityBar.foreground":"$accent", "focusBorder":"$accent",
    "sideBar.background":"$surface", "sideBar.foreground":"$fg", "panel.background":"$bg",
    "statusBar.background":"$accent", "statusBar.foreground":"$bg", "list.activeSelectionBackground":"$selection",
    "titleBar.activeBackground":"$surface", "titleBar.activeForeground":"$fg",
    "tab.activeBackground":"$bg", "tab.activeForeground":"$accent", "tab.inactiveBackground":"$surface",
    "terminal.background":"$bg", "terminal.foreground":"$fg"
  },
  "editor.tokenColorCustomizations": {
    "comments":"$comment", "functions":"$blue", "keywords":"$purple", "numbers":"$yellow",
    "strings":"$green", "types":"$cyan", "variables":"$fg"
  },
  // END dotfiles palette
END

# Shared TextMate grammar colors for bat, delta and Codex CLI.
scope() {
	printf '<dict><key>scope</key><string>%s</string><key>settings</key><dict><key>foreground</key><string>%s</string></dict></dict>\n' "$1" "$2"
}
{
	cat <<END
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>name</key><string>dotfiles-${5:-custom}</string>
<key>settings</key><array><dict><key>settings</key><dict>
<key>background</key><string>$bg</string><key>foreground</key><string>$fg</string>
<key>caret</key><string>$accent</string><key>selection</key><string>$selection</string>
</dict></dict>
END
	scope 'comment, punctuation.definition.comment' "$comment"
	scope 'string, markup.inserted' "$green"
	scope 'keyword, storage, entity.name.tag' "$purple"
	scope 'constant, constant.numeric, variable.language' "$yellow"
	scope 'support.function, entity.name.function, markup.heading' "$blue"
	scope 'entity.name.type, support.type, storage.type, keyword.operator' "$cyan"
	scope 'invalid, markup.deleted' "$red"
	scope 'variable.parameter, entity.other.attribute-name' "$accent"
	echo '</array></dict></plist>'
} >"$out/syntax.tmTheme"
