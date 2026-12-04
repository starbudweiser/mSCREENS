#!/bin/bash
# Compile mSCREENS, signe (certificat local stable) et installe dans ~/Applications/Applications Personnelles.
#   ./build.sh           version locale (INSTALL_DIR pour un autre dossier)
#   ./build.sh dev       version de développement (identifiant ….dev, données séparées) dans build/
set -euo pipefail
cd "$(dirname "$0")"

TOOLS="/Volumes/SKYRIM/TOOLS"
ID="com.starbudweiser.mSCREENS"
NAME="mSCREENS"
DEV=0
if [ "${1:-}" = "dev" ]; then DEV=1; ID="$ID.dev"; NAME="mSCREENS-dev"; fi

# Socle vit hors de l'arborescence parcourue par sync_apps.sh : copie reprise à chaque build.
[ -f "$TOOLS/DESIGN/Socle/swift/Socle.swift" ] && cp "$TOOLS/DESIGN/Socle/swift/Socle.swift" Sources/mSCREENS/Socle.swift
python3 tools/gen_strings.py

if [ ! -f assets/mSCREENS.icns ]; then
    TMP="$(mktemp -d)"
    swift assets/make_icon.swift assets/icon.png
    mkdir "$TMP/icon.iconset"
    for s in 16 32 128 256 512; do
        sips -z $s $s assets/icon.png --out "$TMP/icon.iconset/icon_${s}x${s}.png" >/dev/null
        sips -z $((s * 2)) $((s * 2)) assets/icon.png --out "$TMP/icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
    done
    iconutil -c icns "$TMP/icon.iconset" -o assets/mSCREENS.icns
    rm -rf "$TMP"
fi

swift build -c release
BIN="$(swift build -c release --show-bin-path)/mSCREENS"

APP="build/$NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Library/LaunchAgents"
cp "$BIN" "$APP/Contents/MacOS/mSCREENS"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp assets/mSCREENS.icns "$APP/Contents/Resources/"
AGENTS="$APP/Contents/Library/LaunchAgents"
sed "s/com\.starbudweiser\.mSCREENS/$ID/g" Resources/agent.plist > "$AGENTS/$ID.agent.plist"
# Variante sans relance après un arrêt sur erreur.
cp "$AGENTS/$ID.agent.plist" "$AGENTS/$ID.login.plist"
plutil -replace Label -string "$ID.login" "$AGENTS/$ID.login.plist"
plutil -remove KeepAlive "$AGENTS/$ID.login.plist"
plutil -replace CFBundleIdentifier -string "$ID" "$APP/Contents/Info.plist"

"/Volumes/OWC 6To/TAF/DEV/_TOOLS/sign_app.sh" "$APP"

if [ "$DEV" = 1 ]; then echo "Dev : $PWD/$APP"; exit 0; fi
DEST="${INSTALL_DIR:-$HOME/Applications/Applications Personnelles}"
mkdir -p "$DEST"
pgrep -x mSCREENS >/dev/null && echo "ATTENTION : mSCREENS tourne, relancez-le pour utiliser la nouvelle version." >&2
rm -rf "$DEST/mSCREENS.app"
mv "$APP" "$DEST/mSCREENS.app"
echo "Installé : $DEST/mSCREENS.app"
