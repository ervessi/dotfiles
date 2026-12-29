#!/bin/bash
#
# macos.sh: Mac preferences for people who write code.
#   WARNING: this script doesn't back up your own previous settings.
#
#   bash macos.sh         show the changes, then ask
#   bash macos.sh undo    put these settings back to the macOS defaults.
#
# Finder and the Dock restart at the end. Log out and back in for the keyboard
# settings to apply everywhere. Delete any line below that you don't want.

set -euo pipefail

# domain | key | type | value | what it does
SETTINGS='
NSGlobalDomain|KeyRepeat|int|2|faster key repeat
NSGlobalDomain|InitialKeyRepeat|int|15|shorter delay before a key repeats
NSGlobalDomain|ApplePressAndHoldEnabled|bool|false|holding a key repeats it (turns off the accent menu)
NSGlobalDomain|NSAutomaticQuoteSubstitutionEnabled|bool|false|no curly quotes, which break code
NSGlobalDomain|NSAutomaticDashSubstitutionEnabled|bool|false|no long dashes in place of --
NSGlobalDomain|AppleShowAllExtensions|bool|true|show all file extensions
com.apple.finder|AppleShowAllFiles|bool|true|show hidden files in Finder
com.apple.finder|ShowPathbar|bool|true|show the folder path at the bottom of Finder
com.apple.finder|_FXSortFoldersFirst|bool|true|list folders before files
com.apple.finder|FXDefaultSearchScope|string|SCcf|Finder searches the current folder first
com.apple.dock|show-recents|bool|false|no recent apps in the Dock
com.apple.dock|mru-spaces|bool|false|keep desktops in a fixed order
com.apple.desktopservices|DSDontWriteNetworkStores|bool|true|no .DS_Store files on network drives
'

[ "$(uname -s)" = Darwin ] || { echo "This script is for macOS." >&2; exit 1; }

action="${1:-apply}"
case "$action" in
  apply) echo "This will change:" ;;
  undo)  echo "This will put these back to the macOS defaults:" ;;
  *)     echo "Usage: bash macos.sh [undo]" >&2; exit 1 ;;
esac
while IFS='|' read -r domain key type value about; do
  if [ -n "$domain" ]; then echo "  - $about"; fi
done <<< "$SETTINGS"

read -r -p "Continue? [y/N] " answer
case "$answer" in [yY]|[yY][eE][sS]) ;; *) echo "Nothing changed."; exit 0 ;; esac

while IFS='|' read -r domain key type value about; do
  [ -n "$domain" ] || continue
  if [ "$action" = apply ]; then
    defaults write "$domain" "$key" "-$type" "$value"
  else
    defaults delete "$domain" "$key" 2>/dev/null || true
  fi
done <<< "$SETTINGS"

killall Finder Dock 2>/dev/null || true
echo "Done. Log out and back in for the keyboard settings to apply everywhere."
