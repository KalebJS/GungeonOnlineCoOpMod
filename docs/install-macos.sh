#!/usr/bin/env bash
# Installs BepInEx 5 and the Gungeon Online plugin into the native macOS Enter the Gungeon build.
#
# Run this yourself. It modifies YOUR copy of the game and is fully reversible: delete BepInEx/,
# libdoorstop.dylib, run_bepinex.sh, .doorstop_version and changelog.txt from the game folder, and clear
# the Steam launch option. It never launches the game.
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
# A release zip keeps the DLL next to the tools folder instead of under src/.
[ -f "$DLL" ] || DLL="$ROOT/GungeonOnline.dll"

BEPINEX_VERSION="5.4.23.5"
BEPINEX_ZIP="BepInEx_macos_universal_${BEPINEX_VERSION}.zip"
CACHE="$HOME/.cache/$BEPINEX_ZIP"

if [ "$(uname -s)" != "Darwin" ]; then
    echo "This installer is for macOS. On Windows use the Setup.exe, on Linux/Steam Deck use Proton." >&2
    exit 1
fi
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
# .doorstop_version, changelog.txt) — next to EtG_OSX.app, not inside it.
echo "Installing BepInEx into the game folder..." >&2
unzip -o -q "$CACHE" -d "$ETG_DIR"

if [ ! -f "$ETG_DIR/BepInEx/core/BepInEx.dll" ]; then
    echo "BepInEx did not unpack correctly: $ETG_DIR/BepInEx/core/BepInEx.dll is missing" >&2
    exit 1
fi

# The plugin DLL.
mkdir -p "$ETG_DIR/BepInEx/plugins/GungeonOnline"
cp "$DLL" "$ETG_DIR/BepInEx/plugins/GungeonOnline/GungeonOnline.dll"

# The launcher script must be executable, and must know which .app to start when it is run without
# arguments. Steam's launch option passes %command%, so this only matters for a manual run.
chmod +x "$ETG_DIR/run_bepinex.sh"
if grep -q '^executable_name=""' "$ETG_DIR/run_bepinex.sh"; then
    sed -i '' 's|^executable_name=""|executable_name="EtG_OSX.app"|' "$ETG_DIR/run_bepinex.sh"
fi

# Signing is deliberately best-effort and usually a no-op.
#
# The Steam-delivered bundle is unsigned ("code object is not signed at all"), so it has no hardened
# runtime and no library validation: doorstop's DYLD_INSERT_LIBRARIES works without any signature. On top
# of that, codesign cannot seal this bundle at all — Unity left .meta files inside the nested .bundle
# directories, and signing fails with "unsealed contents present in the bundle root". So if the bundle is
# unsigned we skip signing, and if it is signed we try once and only warn on failure. Never fatal.
# Signed or not? Capture the output first: `codesign ... | grep -q` under `set -o pipefail` fails,
# because grep closes the pipe and codesign dies of SIGPIPE.
SIG_STATUS="$(codesign -dv "$APP" 2>&1 || true)"
case "$SIG_STATUS" in
*"not signed at all"*)
    echo "Game bundle is unsigned: no re-sign needed (doorstop injects without one)." >&2
    ;;
*)
    echo "Game bundle is signed: trying an ad-hoc signature with the BepInEx entitlements..." >&2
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
    if ! codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP" 2>/dev/null &&
       ! codesign --force --deep --sign - --entitlements "$ENTITLEMENTS" "$APP" 2>/dev/null; then
        echo "Could not re-sign the bundle (macOS refuses to seal this layout)." >&2
        echo "That is usually fine for an unsigned game; if BepInEx does not load, see docs/MACOS.md." >&2
    fi
    ;;
esac

echo
echo "Installed. In Steam, open Enter the Gungeon -> Properties -> Launch Options and set:"
echo "  ./run_bepinex.sh %command%"
echo
echo "Then start the game from Steam and press pause: PLAY ONLINE should be in the pause menu."
echo "Plugin: $ETG_DIR/BepInEx/plugins/GungeonOnline/GungeonOnline.dll"
