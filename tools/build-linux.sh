#!/usr/bin/env bash
# Builds GungeonOnline.dll against the native Linux Enter the Gungeon build and a BepInEx 5 pack.
#
# Usage:
#   tools/build-linux.sh                          # auto-resolve the game + download BepInEx into ~/.cache/
#   tools/build-linux.sh <path/to/BepInEx-pack>   # use an already-extracted BepInEx pack directory
#
# The game's Managed DLLs are read only, as build references. Set ETG_DIR to override the game folder.
# To build once and hand the DLL to Linux friends, only this machine needs the .NET SDK.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ETG_DIR="${ETG_DIR:-$HOME/.steam/steam/steamapps/common/Enter the Gungeon}"
MANAGED="$ETG_DIR/EtG_Data/Managed"

BEPINEX_VERSION="5.4.23.5"
BEPINEX_ZIP="BepInEx_linux_x64_${BEPINEX_VERSION}.zip"
CACHE="$HOME/.cache/$BEPINEX_ZIP"

if [ "$#" -ge 1 ]; then
    BEPINEX_DIR="$1"
else
    if [ ! -f "$CACHE" ]; then
        mkdir -p "$HOME/.cache"
        echo "Downloading BepInEx ${BEPINEX_VERSION} Linux pack..." >&2
        curl -fL -o "$CACHE" "https://github.com/BepInEx/BepInEx/releases/download/v${BEPINEX_VERSION}/${BEPINEX_ZIP}"
    fi
    BEPINEX_DIR="$HOME/.cache/bepinex-linux-${BEPINEX_VERSION}"
    if [ ! -d "$BEPINEX_DIR/BepInEx/core" ]; then
        mkdir -p "$BEPINEX_DIR"
        unzip -o -q "$CACHE" -d "$BEPINEX_DIR"
    fi
fi

if [ ! -f "$MANAGED/Assembly-CSharp.dll" ]; then
    echo "Game Managed folder not found: $MANAGED" >&2
    echo "Set ETG_DIR to the Enter the Gungeon install folder." >&2
    exit 1
fi
if [ ! -f "$BEPINEX_DIR/BepInEx/core/BepInEx.dll" ]; then
    echo "BepInEx core not found in $BEPINEX_DIR (looked for BepInEx/core/BepInEx.dll)" >&2
    exit 1
fi

if ! command -v dotnet >/dev/null 2>&1; then
    echo "dotnet SDK not found on PATH (need one that can build net35, e.g. 7.x)." >&2
    exit 1
fi

OUT="$ROOT/src/GungeonOnline/bin/Release/GungeonOnline.dll"

dotnet build "$ROOT/src/GungeonOnline/GungeonOnline.csproj" -c Release \
    -p:Managed="$MANAGED" -p:BepInExDir="$BEPINEX_DIR/BepInEx/core"

if [ ! -f "$OUT" ]; then
    echo "Build finished but $OUT is missing." >&2
    exit 1
fi

echo "Built: $OUT"
echo "Install it with tools/install-linux.sh"
