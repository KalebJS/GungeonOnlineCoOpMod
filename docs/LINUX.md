# Linux

Short version: **a Linux player can join a macOS host, but only by running the Windows build under
Proton.** The native Linux build does not work with this mod.

## Why the native build is out

Tested on Pop!_OS 24.04 (x86_64), native Linux depot `311693`, build `3829397`, same game as macOS and
Windows:

| BepInEx pack | Result |
|---|---|
| `BepInEx_linux_x64_5.4.23.5` (Doorstop 4) | `Could not load symbol mono_jit_init_version: …/libmono.so: undefined symbol: mono_debug_enabled`, then SIGABRT before the preloader |
| `BepInEx_unix_5.4.22.0` (Doorstop 3) | Doorstop injects (`Got image`, `Managed dir` logged), then the Mono runtime hits an unhandled NULL exception (SIGABRT) before `BepInEx.Preloader` starts — no `LogOutput.log` is produced |
| `BepInEx-Unity.Mono-linux-x64-6.0.0-pre.2` | The game keeps running (no crash), but Doorstop's hooking layer fails repeatedly — `Failed to hook dlsym … no such function: dlsym`, `Failed to hook dup2` — so BepInEx never loads |

The Linux build ships a stripped 2019-era Unity 2017.4.27f1 `libmono.so`. It does not export what the
doorstops look for (`mono_debug_enabled` is absent; the symbol is reported as undefined on load), and
doorstop's symbol interposition cannot resolve `dlsym`/`dup2` against it. The macOS build works because
Unity's macOS Mono is a bundle that dyld interposing can hook — the Linux one is not.

This is why the upstream README documents Linux via Proton and only ships the Windows BepInEx pack.

### Could it be fixed natively?

Yes in principle, but it is loader surgery rather than mod work, and none of it is small:

1. **Patch/build Doorstop** so its hooking works against this Mono. That means C-level work on a stripped
   `libmono.so` with no symbols, then maintaining a fork of the loader. Days, uncertain.
2. **Skip native hooking entirely** and inject through the managed side, the way the old Mod the Gungeon
   did: patch `Assembly-CSharp.dll` (Mono.Cecil) so an early static constructor starts
   `BepInEx.Preloader`. Feasible in a day or two, but BepInEx 5 expects to run before the game's
   assemblies load, Steam "verify integrity" reverts the patch, and any failure mode is silent.
3. **Run the Windows build under Proton.** Minutes, and the path upstream supports.

Until (1) or (2) is actually done, (3) is the answer for a Linux player who wants to join a macOS host.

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
