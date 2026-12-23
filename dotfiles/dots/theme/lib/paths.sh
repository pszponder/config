# Shared locations for the theme helpers. Source after setting DOTFILES_THEME_PATH.
# shellcheck shell=bash disable=SC2034

# The current theme always lives under ~/.local/state/theme: app configs such as
# git/config and the Neovim plugin spec name this fixed path.
THEME_STATE_PATH="$HOME/.local/state/theme"
CURRENT_THEME_PATH="$THEME_STATE_PATH/current/theme"
CURRENT_THEME_NAME_PATH="$THEME_STATE_PATH/current/theme.name"
NEXT_THEME_PATH="$THEME_STATE_PATH/current/next-theme"
CURRENT_BACKGROUND_LINK="$THEME_STATE_PATH/current/background"
THEME_BACKGROUND_STATE_PATH="$THEME_STATE_PATH/theme-backgrounds"
THEME_SET_LOCK="$THEME_STATE_PATH/theme-set.lock"

# Themes, templates and hooks the user adds outside this checkout.
THEME_CONFIG_PATH="${XDG_CONFIG_HOME:-$HOME/.config}/theme"
USER_THEMES_PATH="$THEME_CONFIG_PATH/themes"
USER_TEMPLATES_PATH="$THEME_CONFIG_PATH/themed"
USER_BACKGROUNDS_PATH="$THEME_CONFIG_PATH/backgrounds"

# Themes and templates that ship with the dotfiles.
BUILTIN_THEMES_PATH="$DOTFILES_THEME_PATH/themes"
BUILTIN_TEMPLATES_PATH="$DOTFILES_THEME_PATH/themed"

# Helpers call each other by name.
case ":$PATH:" in
*":$DOTFILES_THEME_PATH/bin:"*) ;;
*) PATH="$DOTFILES_THEME_PATH/bin:$PATH" ;;
esac
export DOTFILES_THEME_PATH PATH
