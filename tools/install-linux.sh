#!/usr/bin/env bash
# Installer for the NATIVE Linux build. EXPERIMENTAL AND CURRENTLY BLOCKED: the native Linux build's Mono
# aborts when doorstop injects, with both BepInEx 5.4.23.5 (Doorstop 4) and 5.4.22 (Doorstop 3). See
# docs/LINUX.md. Linux players should run the Windows build under Proton instead.
#
# Installs BepInEx 5 and the Gungeon Online plugin into the native Linux Enter the Gungeon build.
#
# Run this yourself. It only adds files to your copy of the game and is fully reversible: delete BepInEx/,
# libdoorstop.so, run_bepinex.sh, .doorstop_version and changelog.txt from the game folder, and clear the
# Steam launch option. It never launches the game.
#
# Usage:
#   tools/install-linux.sh                                  # use the freshly built Release DLL
#   tools/install-linux.sh <path/to/GungeonOnline.dll>      # use a specific DLL
#
# Set ETG_DIR to override the game folder (default: ~/.steam/steam/steamapps/common/Enter the Gungeon).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ETG_DIR="${ETG_DIR:-$HOME/.steam/steam/steamapps/common/Enter the Gungeon}"
DLL="${1:-$ROOT/src/GungeonOnline/bin/Release/GungeonOnline.dll}"

BEPINEX_VERSION="5.4.23.5"
BEPINEX_ZIP="BepInEx_linux_x64_${BEPINEX_VERSION}.zip"
CACHE="$HOME/.cache/$BEPINEX_ZIP"

if [ "$(uname -s)" != "Linux" ]; then
    echo "This installer is for Linux. On macOS use tools/install-macos.sh." >&2
    exit 1
fi
if [ ! -f "$ETG_DIR/EtG_Data/Managed/Assembly-CSharp.dll" ]; then
    echo "Game not found: $ETG_DIR" >&2
    echo "Set ETG_DIR to the Enter the Gungeon install folder." >&2
    exit 1
fi
if [ ! -f "$DLL" ]; then
    echo "GungeonOnline.dll not found: $DLL" >&2
    echo "Build it first with tools/build-linux.sh (or copy the DLL from the machine that built it)." >&2
    exit 1
fi

if [ ! -f "$CACHE" ]; then
    mkdir -p "$HOME/.cache"
    echo "Downloading BepInEx ${BEPINEX_VERSION} Linux pack..." >&2
    curl -fL -o "$CACHE" "https://github.com/BepInEx/BepInEx/releases/download/v${BEPINEX_VERSION}/${BEPINEX_ZIP}"
fi

echo "Installing BepInEx into the game folder..." >&2
unzip -o -q "$CACHE" -d "$ETG_DIR"

if [ ! -f "$ETG_DIR/BepInEx/core/BepInEx.dll" ]; then
    echo "BepInEx did not unpack correctly: $ETG_DIR/BepInEx/core/BepInEx.dll is missing" >&2
    exit 1
fi

mkdir -p "$ETG_DIR/BepInEx/plugins/GungeonOnline"
cp "$DLL" "$ETG_DIR/BepInEx/plugins/GungeonOnline/GungeonOnline.dll"

chmod +x "$ETG_DIR/run_bepinex.sh"
if grep -q '^executable_name=""' "$ETG_DIR/run_bepinex.sh"; then
    sed -i 's|^executable_name=""|executable_name="EtG.x86_64"|' "$ETG_DIR/run_bepinex.sh"
fi

echo
echo "Installed. To play through Steam, set the launch option:"
echo "  ./run_bepinex.sh %command%"
echo
echo "Or run it directly (Steam must be running):"
echo "  cd \"$ETG_DIR\" && ./run_bepinex.sh"
echo "Plugin: $ETG_DIR/BepInEx/plugins/GungeonOnline/GungeonOnline.dll"
