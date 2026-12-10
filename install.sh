#!/bin/sh
# Installs Punchlist: curl -fsSL https://raw.githubusercontent.com/voltage-egatlov/Punchlist/master/install.sh | sh
set -eu

REPO="voltage-egatlov/Punchlist"
ZIP_URL="https://github.com/$REPO/releases/latest/download/Punchlist.zip"
RULES_URL="https://raw.githubusercontent.com/$REPO/master/claude/punchlist-rules.md"
DEST="$HOME/Applications"

if [ "$(uname)" != "Darwin" ]; then echo "Punchlist only runs on macOS."; exit 1; fi
MAJOR=$(sw_vers -productVersion | cut -d. -f1)
if [ "$MAJOR" -lt 14 ]; then echo "Punchlist needs macOS 14 or later."; exit 1; fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "Downloading Punchlist…"
curl -fsSL "$ZIP_URL" -o "$TMP/Punchlist.zip"
ditto -x -k "$TMP/Punchlist.zip" "$TMP"

pkill -x Punchlist 2>/dev/null || true
mkdir -p "$DEST"
rm -rf "$DEST/Punchlist.app"
mv "$TMP/Punchlist.app" "$DEST/"
# The app isn't notarized by Apple; this stops macOS from refusing to open it.
xattr -cr "$DEST/Punchlist.app"
open "$DEST/Punchlist.app"
echo "Installed $DEST/Punchlist.app. Look for the checklist icon in your menu bar, or press Control-Option-P."

# Optional: teach Claude Code about the list.
CLAUDE_MD="$HOME/.claude/CLAUDE.md"
if [ -r /dev/tty ]; then
  if [ -f "$CLAUDE_MD" ] && grep -q "## Punchlist" "$CLAUDE_MD"; then
    echo "Claude Code already knows about Punchlist."
  else
    printf "Let every Claude Code session add and tick off tasks on your list? [y/N] "
    read -r ANSWER < /dev/tty || ANSWER=""
    case "$ANSWER" in
      [yY]*)
        mkdir -p "$HOME/.claude"
        [ -s "$CLAUDE_MD" ] && printf "\n" >> "$CLAUDE_MD"
        curl -fsSL "$RULES_URL" >> "$CLAUDE_MD"
        echo "Added the Punchlist rules to $CLAUDE_MD. New Claude Code sessions will use them."
        ;;
      *) echo "Skipped. You can add them later; see the README." ;;
    esac
  fi
fi
