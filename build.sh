#!/usr/bin/env bash
set -euo pipefail

GAME_NAME="Sauver_Drakah"
GAME_TITLE="Sauver Drakah"
LOVE_VERSION="11.5"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="$PROJECT_DIR/dist"
CACHE_DIR="${LOVE_BUILD_CACHE:-$HOME/.cache/love-build}"
WORK_DIR="$(mktemp -d)"

LOVE_APPIMAGE="$CACHE_DIR/love-$LOVE_VERSION-x86_64.AppImage"
LOVE_WIN_ZIP="$CACHE_DIR/love-$LOVE_VERSION-win64.zip"
APPIMAGETOOL="$CACHE_DIR/appimagetool-x86_64.AppImage"

LOVE_URL="https://github.com/love2d/love/releases/download/$LOVE_VERSION"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"

RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"
RESET="\033[0m"

info() { echo -e "${GREEN}==>${RESET} $*"; }
warn() { echo -e "${YELLOW}[attention]${RESET} $*"; }
fail() { echo -e "${RED}[erreur]${RESET} $*" >&2; exit 1; }

cleanup() { rm -rf "$WORK_DIR"; }
trap cleanup EXIT
trap 'fail "le build a échoué à la ligne $LINENO (commande : $BASH_COMMAND)"' ERR

check_command() {
    command -v "$1" > /dev/null 2>&1 || fail "la commande '$1' est introuvable. Installe-la avec : sudo apt install $2"
}

download() {
    local url="$1" output="$2"
    if [ -s "$output" ]; then
        return
    fi
    info "Téléchargement de $(basename "$output")..."
    if command -v curl > /dev/null 2>&1; then
        curl -fsSL --retry 3 -o "$output.part" "$url" || fail "téléchargement impossible : $url (vérifie ta connexion internet)"
    elif command -v wget > /dev/null 2>&1; then
        wget -q --tries=3 -O "$output.part" "$url" || fail "téléchargement impossible : $url (vérifie ta connexion internet)"
    else
        fail "ni curl ni wget n'est installé. Installe-en un avec : sudo apt install curl"
    fi
    mv "$output.part" "$output"
}

info "Vérifications"
[ "$(uname -s)" = "Linux" ] || fail "ce script doit être lancé sous Linux"
[ "$(uname -m)" = "x86_64" ] || warn "machine non x86_64 : l'AppImage risque de ne pas se construire"
check_command zip zip
check_command unzip unzip
[ -f "$PROJECT_DIR/main.lua" ] || fail "main.lua introuvable dans $PROJECT_DIR. Le script doit être à la racine du projet."
[ -d "$PROJECT_DIR/assets" ] || warn "pas de dossier assets/ : le jeu risque de planter au lancement"

if command -v luac > /dev/null 2>&1 || command -v luac5.1 > /dev/null 2>&1 || command -v luajit > /dev/null 2>&1; then
    info "Vérification de la syntaxe Lua"
    for file in "$PROJECT_DIR"/*.lua; do
        if command -v luajit > /dev/null 2>&1; then
            luajit -bl "$file" > /dev/null 2>&1 || fail "erreur de syntaxe dans $(basename "$file") : lance 'luajit -bl $file' pour la voir"
        elif command -v luac5.1 > /dev/null 2>&1; then
            luac5.1 -p "$file" || fail "erreur de syntaxe dans $(basename "$file")"
        else
            luac -p "$file" || fail "erreur de syntaxe dans $(basename "$file")"
        fi
    done
else
    warn "pas de luac/luajit installé : la syntaxe Lua n'est pas vérifiée (sudo apt install luajit pour l'activer)"
fi

info "Préparation des outils (dans $CACHE_DIR)"
mkdir -p "$CACHE_DIR"
download "$LOVE_URL/love-$LOVE_VERSION-x86_64.AppImage" "$LOVE_APPIMAGE"
download "$LOVE_URL/love-$LOVE_VERSION-win64.zip" "$LOVE_WIN_ZIP"
download "$APPIMAGETOOL_URL" "$APPIMAGETOOL"
chmod +x "$LOVE_APPIMAGE" "$APPIMAGETOOL"

mkdir -p "$DIST_DIR"

info "Création de $GAME_NAME.love"
LOVE_FILE="$DIST_DIR/$GAME_NAME.love"
rm -f "$LOVE_FILE"
(
    cd "$PROJECT_DIR"
    zip -9 -q -r "$LOVE_FILE" . \
        -x ".git/*" "dist/*" "makelove-build/*" "makelove.toml" "build.sh" ".*" "*/.*" "*.love" "*.AppImage" "*.zip"
)
unzip -l "$LOVE_FILE" | grep -q " main.lua$" || fail "main.lua n'est pas à la racine du .love"

info "Création de la version Windows"
unzip -q -o "$LOVE_WIN_ZIP" -d "$WORK_DIR/win" || fail "le zip de LÖVE pour Windows est corrompu : supprime $LOVE_WIN_ZIP et relance"
WIN_LOVE_DIR="$(find "$WORK_DIR/win" -maxdepth 2 -name love.exe -printf '%h\n' | head -n 1)"
[ -n "$WIN_LOVE_DIR" ] || fail "love.exe introuvable dans le zip de LÖVE pour Windows"
WIN_OUT="$WORK_DIR/$GAME_NAME"
mkdir -p "$WIN_OUT"
cat "$WIN_LOVE_DIR/love.exe" "$LOVE_FILE" > "$WIN_OUT/$GAME_NAME.exe"
cp "$WIN_LOVE_DIR"/*.dll "$WIN_LOVE_DIR/license.txt" "$WIN_OUT/"
rm -f "$DIST_DIR/${GAME_NAME}_windows.zip"
(cd "$WORK_DIR" && zip -9 -q -r "$DIST_DIR/${GAME_NAME}_windows.zip" "$GAME_NAME")

info "Création de l'AppImage Linux"
(cd "$WORK_DIR" && "$LOVE_APPIMAGE" --appimage-extract > /dev/null 2>&1) \
    || (cd "$WORK_DIR" && APPIMAGE_EXTRACT_AND_RUN=1 "$LOVE_APPIMAGE" --appimage-extract > /dev/null) \
    || fail "impossible d'extraire l'AppImage de LÖVE : supprime $LOVE_APPIMAGE et relance"
APPDIR="$WORK_DIR/squashfs-root"
[ -f "$APPDIR/AppRun" ] || fail "AppRun introuvable dans l'AppImage de LÖVE"
cp "$LOVE_FILE" "$APPDIR/$GAME_NAME.love"
sed -i "s|^#FUSE_PATH=\"\$APPDIR/my_game.love\"|FUSE_PATH=\"\$APPDIR/$GAME_NAME.love\"|" "$APPDIR/AppRun"
grep -q "^FUSE_PATH=" "$APPDIR/AppRun" || fail "impossible de configurer AppRun (le format de l'AppImage de LÖVE a peut-être changé)"
DESKTOP_FILE="$(find "$APPDIR" -maxdepth 1 -name '*.desktop' | head -n 1)"
if [ -n "$DESKTOP_FILE" ]; then
    sed -i "s/^Name=.*/Name=$GAME_TITLE/; /^NoDisplay/d; /^MimeType/d" "$DESKTOP_FILE"
fi
rm -f "$DIST_DIR/$GAME_NAME.AppImage"
if ! ARCH=x86_64 "$APPIMAGETOOL" "$APPDIR" "$DIST_DIR/$GAME_NAME.AppImage" > "$WORK_DIR/appimagetool.log" 2>&1; then
    warn "appimagetool a échoué (souvent : libfuse2 manquant), nouvel essai sans FUSE"
    ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGETOOL" "$APPDIR" "$DIST_DIR/$GAME_NAME.AppImage" > "$WORK_DIR/appimagetool.log" 2>&1 \
        || { cat "$WORK_DIR/appimagetool.log" >&2; fail "création de l'AppImage impossible. Essaie : sudo apt install libfuse2t64"; }
fi
chmod +x "$DIST_DIR/$GAME_NAME.AppImage"

info "Terminé ! Fichiers dans $DIST_DIR :"
ls -lh "$DIST_DIR/$GAME_NAME.love" "$DIST_DIR/${GAME_NAME}_windows.zip" "$DIST_DIR/$GAME_NAME.AppImage"
echo
echo "  Linux   : ./dist/$GAME_NAME.AppImage"
echo "  Windows : décompresser dist/${GAME_NAME}_windows.zip puis lancer $GAME_NAME.exe"
echo "  LÖVE    : love dist/$GAME_NAME.love"
