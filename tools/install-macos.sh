#!/usr/bin/env bash
# Installs BepInEx 5 and the Gungeon Online plugin into the native macOS Enter the Gungeon build.
#
# Run this yourself. It modifies YOUR copy of the game (BepInEx files + an ad-hoc re-sign of EtG_OSX.app)
# and is fully reversible: delete BepInEx/, libdoorstop.dylib, run_bepinex.sh, .doorstop_version and
# changelog.txt from the game folder, and let Steam verify the files to restore the original signature.
# It never launches the game.
#
# Usage:
#   tools/install-macos.sh                                  # use the freshly built Release DLL
#   tools/install-macos.sh <path/to/GungeonOnline.dll>      # use a specific DLL
#
# Set ETG_DIR to override the game folder (default: the Steam install under ~/Library/Application Support).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ETG_DIR="${ETG_DIR:-$HOME/Library/Application Support/Steam/steamapps/common/Enter the Gungeon}"
APP="$ETG_DIR/EtG_OSX.app"
DLL="${1:-$ROOT/src/GungeonOnline/bin/Release/GungeonOnline.dll}"

BEPINEX_VERSION="5.4.23.5"
BEPINEX_ZIP="BepInEx_macos_universal_${BEPINEX_VERSION}.zip"
CACHE="$HOME/.cache/$BEPINEX_ZIP"

if [ ! -d "$APP" ]; then
    echo "Game not found: $APP" >&2
    echo "Set ETG_DIR to the Enter the Gungeon install folder." >&2
    exit 1
fi
if [ ! -f "$DLL" ]; then
    echo "GungeonOnline.dll not found: $DLL" >&2
    echo "Build it first with tools/build-macos.sh, or pass the DLL path as the first argument." >&2
    exit 1
fi

# BepInEx (downloaded once into ~/.cache/).
if [ ! -f "$CACHE" ]; then
    mkdir -p "$HOME/.cache"
    echo "Downloading BepInEx ${BEPINEX_VERSION} macOS pack..." >&2
    curl -fL -o "$CACHE" "https://github.com/BepInEx/BepInEx/releases/download/v${BEPINEX_VERSION}/${BEPINEX_ZIP}"
fi

# BepInEx's files go straight into the game folder (BepInEx/, libdoorstop.dylib, run_bepinex.sh,
# .doorstop_version, changelog.txt).
echo "Installing BepInEx into the game folder..." >&2
unzip -o -q "$CACHE" -d "$ETG_DIR"

# The plugin DLL.
mkdir -p "$ETG_DIR/BepInEx/plugins/GungeonOnline"
cp "$DLL" "$ETG_DIR/BepInEx/plugins/GungeonOnline/GungeonOnline.dll"

# The launcher script must be executable.
chmod +x "$ETG_DIR/run_bepinex.sh"

# Ad-hoc re-sign the app with the entitlements BepInEx's Mono preloader needs (JIT + executable memory)
# and to allow its unsigned dylib to load. This is the user's own copy; the ad-hoc signature is dropped
# when Steam verifies or updates the game files.
ENTITLEMENTS="$(mktemp)"
trap 'rm -f "$ENTITLEMENTS"' EXIT
cat > "$ENTITLEMENTS" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.cs.allow-jit</key><true/>
    <key>com.apple.security.cs.allow-unsigned-executable-memory</key><true/>
    <key>com.apple.security.cs.disable-library-validation</key><true/>
</dict>
</plist>
EOF
codesign --force --deep --sign - --entitlements "$ENTITLEMENTS" "$APP"

echo
echo "Installed. In Steam, open Enter the Gungeon -> Properties -> Launch Options and set:"
echo "  ./run_bepinex.sh %command%"
echo
echo "Plugin: $ETG_DIR/BepInEx/plugins/GungeonOnline/GungeonOnline.dll"
