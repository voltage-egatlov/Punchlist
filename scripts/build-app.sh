#!/bin/zsh
# Builds Punchlist.app from source, installs it to ~/Applications, and (re)launches it.
set -euo pipefail
cd "${0:A:h}/.."

./scripts/package.sh

mkdir -p ~/Applications
pkill -x Punchlist 2>/dev/null || true
rm -rf ~/Applications/Punchlist.app
cp -R build/Punchlist.app ~/Applications/
open ~/Applications/Punchlist.app
echo "Installed ~/Applications/Punchlist.app"
