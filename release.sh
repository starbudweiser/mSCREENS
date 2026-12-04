#!/bin/bash
# Publie la version de Resources/Info.plist : tests, compilation, notarisation, release GitHub vX.Y.Z (zip + sha256).
# Notes : DEV/_TOOLS/changelogs/mSCREENS_<version>.txt (4 langues). L'appli installée se met à jour depuis cette release.
set -euo pipefail
cd "$(dirname "$0")"
TOOLS="/Volumes/OWC 6To/TAF/DEV/_TOOLS"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
TAG="v$VERSION"
[ -z "$(git status --porcelain)" ] || { echo "Modifications non commitées : commitez d'abord." >&2; exit 1; }
! git rev-parse "$TAG" >/dev/null 2>&1 || { echo "$TAG existe déjà : changez la version dans Resources/Info.plist." >&2; exit 1; }

swift test
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
INSTALL_DIR="$WORK/build" ./build.sh
DIST="$WORK/notarized" "$TOOLS/notarize_app.sh" "$WORK/build/mSCREENS.app"
ZIP="$WORK/mSCREENS-$VERSION.zip"
/usr/bin/ditto -c -k --keepParent "$WORK/notarized/mSCREENS.app" "$ZIP"
(cd "$WORK" && shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")
python3 "$TOOLS/release_notes.py" mSCREENS "$VERSION" --sha "$ZIP.sha256" -o "$WORK/notes.md"
git push origin main
gh release create "$TAG" "$ZIP" "$ZIP.sha256" --title "mSCREENS $VERSION" --notes-file "$WORK/notes.md"
echo "Release publiée : $TAG"
