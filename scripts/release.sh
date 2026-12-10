#!/bin/zsh
# Builds the app and publishes it as a GitHub release, which install.sh downloads.
# Usage: scripts/release.sh 1.1
set -euo pipefail
cd "${0:A:h}/.."
VERSION="${1:?Usage: scripts/release.sh <version>}"

./scripts/package.sh "$VERSION"
ZIP=build/Punchlist.zip
rm -f "$ZIP"
ditto -c -k --keepParent build/Punchlist.app "$ZIP"
gh release create "v$VERSION" "$ZIP" --title "Punchlist $VERSION" --generate-notes
