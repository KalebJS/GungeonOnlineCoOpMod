# macOS port

This fork adds support for running Enter The Gungeon Online Co-Op Mod on the **native macOS build** of
Enter the Gungeon, alongside the existing Windows (and Proton/Linux) install.

> This is a portability + packaging fork. No gameplay, netcode, replication, session, input or camera code
> was rewritten. The game's macOS build ships the full managed Steamworks API in
> `Assembly-CSharp-firstpass.dll`, so `Session/SteamTransport.cs` needed no changes — Steam P2P works
> through the game's own CSteamworks.

## What changed

- `GungeonOnline.csproj`: the `Managed` and `BepInExDir` build paths are now overridable
  (`-p:Managed=...`, `-p:BepInExDir=...`) with forward-slash defaults, so MSBuild works on macOS. The
  Windows defaults resolve to the same places as before.
- `Platform.cs` (new): `IsWindows`, `IsMacOS`, `IsLinux` and `RevealInFileManager(path)` (Explorer on
  Windows, `open` on macOS, `xdg-open` on Linux, silent on failure).
- `Session/Reports.cs`: *Open reports folder* now uses `Platform.RevealInFileManager` instead of a
  hardcoded `explorer.exe` call.
- `Session/UpdateCheck.cs`: the Windows `.exe`/PowerShell updater paths are Windows-only. On macOS/Linux
  they open the release page (`Application.OpenURL`) instead of launching anything, and never throw.
- `Dev/FreezeProbe.cs`: the dev-only probe now returns early unless `Platform.IsWindows` (its
  `kernel32.dll`/`mono.dll` P/Invokes are Windows-only).
- `Dev/NoMouseGrab.cs`: the test-harness-only cursor helper referenced the Windows-only
  `GameCursorController.ToggleClip` (absent from the macOS `Assembly-CSharp`); it now resolves the method
  name at runtime instead of compile time. Behaviour on Windows is unchanged.
- `tools/build-macos.sh` (new): builds the plugin against the game's Managed DLLs and a BepInEx pack.
- `tools/install-macos.sh` (new): installs BepInEx and the plugin into the game folder and prepares the
  launcher script.

## Build

```
tools/build-macos.sh
```

It resolves the game's Managed folder (override with `ETG_DIR`), downloads
`BepInEx_macos_universal_5.4.23.5.zip` into `~/.cache/` if no BepInEx pack directory is passed, and runs:

```
dotnet build src/GungeonOnline/GungeonOnline.csproj -c Release \
  -p:Managed="<game>/EtG_OSX.app/Contents/Resources/Data/Managed" \
  -p:BepInExDir="<BepInEx pack>/BepInEx/core"
```

The output DLL is `src/GungeonOnline/bin/Release/GungeonOnline.dll`.

## Install

```
tools/install-macos.sh
```

It finds the game under `~/Library/Application Support/Steam/steamapps/common/Enter the Gungeon`
(override with `ETG_DIR`), unpacks BepInEx into the game folder, drops `GungeonOnline.dll` into
`BepInEx/plugins/`, `chmod +x`es `run_bepinex.sh` and sets `executable_name="EtG_OSX.app"` in it. Then set
the Steam launch option:

```
./run_bepinex.sh %command%
```

The game must be started through Steam with that launch option, otherwise BepInEx is never injected.

### Signing

**No re-signing is needed.** The Steam-delivered `EtG_OSX.app` is completely unsigned
(`codesign -dv` → `code object is not signed at all`), so it has no hardened runtime and no library
validation, and doorstop's `DYLD_INSERT_LIBRARIES` injection works as-is.

The installer still handles the signed case defensively, but it is deliberately best-effort: `codesign`
**cannot** seal this bundle anyway. On a copy of the bundle, both `codesign --force --deep --sign -` and a
plain binary sign fail with `unsealed contents present in the bundle root` — Unity left `.meta` files
inside the nested `.bundle` directories (`CSteamworks.bundle/Contents/MacOS/CSteamworks.meta`,
`libsteam_api.dylib.meta`, …). If your bundle is ever signed, the script attempts an ad-hoc signature with
the JIT / unsigned-executable-memory / disable-library-validation entitlements and only warns if it fails.
It never aborts the install over signing.

Removing the mod is reversible: delete `BepInEx/`, `libdoorstop.dylib`, `run_bepinex.sh`,
`.doorstop_version` and `changelog.txt` from the game folder (and clear the Steam launch option).

## Notes

- **Architecture:** the BepInEx macOS package is universal, but the game itself is x86_64, so the process
  runs under Rosetta 2 either way.
- **Same build:** the macOS game is the 2019 v2.1.9 build — depot `311692`, build id `3829397`, the same
  build as the Windows depot. The assemblies are compiled per platform, so this is build-id parity, not a
  byte-identical hash.
- **Version:** the mod version stays **1.2.20**. No netcode or wire format changed, and the join check is a
  string equality test (`NetSession.cs`), so a 1.2.20 macOS build can join unmodified 1.2.20 Windows
  builds. Bumping the version would cut the fork off from upstream players.
- **Updates:** the mod's self-updater is Windows-only (it stages files and relaunches `EtG.exe`). On macOS
  the update prompt points you at the release page instead; update by pulling the fork and re-running
  `tools/build-macos.sh` + `tools/install-macos.sh`.

## Known issues

- BepInEx's preloader can crash on macOS 26+ Mono (`DetourHelper.GetIdentifiable()` →
  `NullReferenceException`); [`toebeann/gib`](https://github.com/toebeann/gib) automates the known
  workarounds and is worth trying if BepInEx does not hook.
- The macOS game cannot relaunch itself from the mod, so "Update now → Restart game" is not available here.
- Nothing here has been launched or tested in a real session yet.

## Verification status

- **Verified:** the plugin builds from a clean clone of this fork with 0 errors (6 pre-existing upstream
  warnings) against the game's Managed DLLs and the BepInEx 5.4.23.5 macOS pack, via
  `tools/build-macos.sh`.
- **Verified:** the game bundle is unsigned and `codesign` cannot seal it (`unsealed contents present in
  the bundle root`), which is why signing is best-effort and unnecessary here.
- **Unverified:** launching the game, loading the mod, opening a lobby, joining a session, and Steam P2P on
  macOS. The game has not been launched with the mod installed.
