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
  they open the release page instead of launching anything, and never throw.
- `Dev/FreezeProbe.cs`: the dev-only probe now returns early unless `Platform.IsWindows` (its
  `kernel32.dll`/`mono.dll` P/Invokes are Windows-only).
- `Dev/NoMouseGrab.cs`: the test-harness-only cursor helper referenced the Windows-only
  `GameCursorController.ToggleClip` (absent from the macOS `Assembly-CSharp`); it now resolves the method
  name at runtime instead of compile time.
- `tools/build-macos.sh` (new): builds the plugin against the game's Managed DLLs and a BepInEx pack.
- `tools/install-macos.sh` (new): installs BepInEx and the plugin into the game folder, and ad-hoc
  re-signs `EtG_OSX.app`.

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
(override with `ETG_DIR`), copies BepInEx's files into the game folder, drops `GungeonOnline.dll` into
`BepInEx/plugins/`, `chmod +x`es `run_bepinex.sh`, and ad-hoc re-signs `EtG_OSX.app`. Then set the Steam
launch option:

```
./run_bepinex.sh %command%
```

Re-signing is needed on **every** install: macOS verifies the signature, and BepInEx's Mono preloader
needs the JIT and unsigned-executable-memory entitlements to run, plus `disable-library-validation` so its
unsigned `libdoorstop.dylib` loads. The install script does this with
`codesign --force --deep --sign -` and the entitlements. It is reversible — delete BepInEx's files and let
Steam verify the game to drop the ad-hoc signature.

## Notes

- **Architecture:** BepInEx is x64 (the 5.4.23.5+ macOS package is universal), so it runs under Rosetta 2
  beside the x64 game build.
- **Same build:** the macOS game is the 2019 v2.1.9 build, the same version as the current Windows build,
  so the game hash matches.

## Known issues

- macOS needs the ad-hoc re-sign on every install (see above).
- BepInEx's preloader can crash on macOS 26+ Mono (`DetourHelper.GetIdentifiable()` →
  `NullReferenceException`); [`toebeann/gib`](https://github.com/toebeann/gib) automates the known
  workarounds.
- Nothing here has been launched or tested in a real session yet.

## Verification status

- **Verified:** the plugin builds from a clean clone with 0 errors against the game's Managed DLLs and the
  BepInEx macOS pack; the fork and commits are published.
- **Unverified:** actually running the game, loading the mod, joining a session, and Steam P2P on macOS
  have **not** been tested — the game has not been launched.
