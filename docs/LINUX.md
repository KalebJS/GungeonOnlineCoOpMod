# Linux

Short version: **a Linux player can join a macOS host, but only by running the Windows build under
Proton.** The native Linux build does not work with this mod.

## Why the native build is out

Tested on Pop!_OS 24.04 (x86_64), native Linux depot `311693`, build `3829397`, same game as macOS and
Windows:

| BepInEx pack | Result |
|---|---|
| `BepInEx_linux_x64_5.4.23.5` (Doorstop 4) | `Could not load symbol mono_jit_init_version: …/libmono.so: undefined symbol: mono_debug_enabled`, then SIGABRT |
| `BepInEx_unix_5.4.22.0` (Doorstop 3) | Doorstop injects (`Got image`, `Managed dir` logged), then the Mono runtime aborts with SIGABRT in `libmono.so` before `BepInEx.Preloader` starts — no `LogOutput.log` is produced |

The Linux build ships a 2019-era Unity 2017.4.27f1 Mono that neither doorstop generation can hook. This is
why the upstream README documents Linux via Proton and only ships the Windows BepInEx pack.

`tools/build-linux.sh` and `tools/install-linux.sh` exist for the native build and are **experimental and
currently blocked** by the above. They are kept so the setup can be retried if a future doorstop release
handles this Mono.

## The path that should work: Proton

1. Steam → Enter the Gungeon → Properties → **Compatibility** → force a Proton version. Steam then
   installs the Windows depot instead of the Linux one.
2. Install the **Windows** BepInEx pack (`BepInEx_win_x64_5.4.23.5.zip`) into the same game folder, which
   is what the upstream install instructions and the r2modman zip expect.
3. Drop the same `GungeonOnline.dll` (mod version **1.2.20**) into `BepInEx/plugins/GungeonOnline/`.
4. Set the Steam launch option:

```
WINEDLLOVERRIDES="winhttp=n,b" %command%
```

Under Proton the mod reports its game hash as `win:…`, so the platform-aware join check treats that player
exactly like a Windows player and a macOS host accepts it. Everyone still needs mod version 1.2.20 and game
build 2.1.9, which Proton gives them.

Not tested yet: a real macOS ↔ Proton session. The replication layer is platform-neutral and the two builds
share the same game version, but a mixed session is where a desync would show up first.

## Reverting the native attempt

The native installer only adds files to your copy of the game. To undo it, delete `BepInEx/`,
`libdoorstop.so`, `doorstop_libs/`, `run_bepinex.sh` and `changelog.txt` from the game folder.
