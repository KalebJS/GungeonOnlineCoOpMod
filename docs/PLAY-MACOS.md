# Play Enter The Gungeon online with friends — macOS guide

Online co-op for Enter The Gungeon on the **native macOS build**, using the macOS port of
[Hero88go's Online Co-Op Mod](https://github.com/Hero88go/GungeonOnlineCoOpMod). Everything below was
verified on macOS 27 (Apple Silicon) and in a real macOS ↔ Linux session.

Verified in testing: 2 players, same generated floor on both ends, enemy replication working, and 16
rounds of checksum checks with **0 mismatches**. Three to four players is supported by the mod but
experimental.

---

## 1. What you need

| Requirement | Notes |
|---|---|
| A Mac that already runs Enter The Gungeon | Apple Silicon runs the game under Rosetta 2 (macOS prompts to install it the first time; manual: `softwareupdate --install-rosetta --agree-to-license`) |
| Enter The Gungeon **owned on Steam** | The Mac build is a hidden Steam depot. If Steam won't offer *Install* on your Mac, run this in Terminal: `open steam://install/311690` |
| Steam running and logged in | The game must be started **through Steam** — Steam is what gives the mod its networking |
| The mod files (one download) | From the fork's releases: `gungeon-online-macos-1.2.20.zip` |
| Everyone on the **same mod version** | This build is mod version 1.2.20. A mismatch is refused at join time |
| No other mods, or exactly the same set | Mixed plugin sets cause refusals and desyncs |

You do **not** need: Wine/CrossOver, a Windows PC, a second controller, port forwarding, or Xcode.

---

## 2. Install on macOS (about 5 minutes)

**Step 1 — Download and unzip the release.**

Get `gungeon-online-macos-1.2.20.zip` from
<https://github.com/KalebJS/GungeonOnlineCoOpMod/releases/latest>, then in Terminal:

```bash
cd ~/Downloads
unzip gungeon-online-macos-1.2.20.zip
cd gungeon-online-macos-1.2.20
chmod +x tools/*.sh
```

**Step 2 — Run the installer.**

```bash
./tools/install-macos.sh
```

It finds your game under `~/Library/Application Support/Steam/steamapps/common/Enter the Gungeon`, unpacks
BepInEx into it, and copies `GungeonOnline.dll` into `BepInEx/plugins/GungeonOnline/`. If your game lives
somewhere else:

```bash
ETG_DIR="/path/to/Enter the Gungeon" ./tools/install-macos.sh
```

**Step 3 — Set the Steam launch option.**

Steam → right-click **Enter The Gungeon** → **Properties** → **Launch Options**:

```
./run_bepinex.sh %command%
```

Without this, Steam starts the game directly and BepInEx never loads — no menu entry, no mod.

**Step 4 — Check it worked.**

Start the game from Steam, press **Esc** to pause. You should see **PLAY ONLINE** in the pause menu. The
log `BepInEx/LogOutput.log` inside the game folder should contain `Pause menu: Play Online added`.

**Step 5 — Repeat on every friend's Mac.** Same zip, same steps. There is nothing per-person to configure.

> The macOS game bundle is unsigned, so no code-signing or security prompts are involved. The installer
> only adds files to your copy of the game; see §7 to undo it.

---

## 3. Host a game

1. Everyone starts the game from Steam and pauses.
2. **One player** presses **PLAY ONLINE** (or holds **Back + Start**, or presses **F8**) and picks **Host**.
   If the game offers a player count, set it now (2 by default; 3–4 is experimental).
3. The invite code is copied to your clipboard automatically. Send it to your friends in any chat app.
4. Each player picks a character in **their own** Breach — no more forced Cultist for player two.
5. When everyone is in, the host walks into the Gungeon. Online play always starts in the Breach: a run
   you began offline can't be shared.

---

## 4. Join a game

- **Invite code:** pause → **PLAY ONLINE** → **Join** → paste the code → connect.
- **Steam invite:** if both of you are Steam friends, the host can invite from the Steam friends list, or
  you can join from the mod's Steam tab.
- **By address:** host's screen shows an `ip:port` your friend can type directly. Best when both of you are
  on the same VPN (see §5).

Joining from a different platform works — a Linux or Windows player running the same mod version can join a
macOS host. Proven: macOS hosting, Linux-on-Proton joining, ~29 ms RTT, no desync.

---

## 5. When the code doesn't connect

The mod tries to open its own route first (UPnP, then hole punching, then Steam relay). If the host's
router blocks it, the host gets a **reply code** flow:

1. The joiner's game says *"Still trying to reach the host"* and copies their **reply code**.
2. They send that reply code to the host.
3. The host picks **Let in friend** and pastes it.

Still nothing? Use a VPN both of you are on — Tailscale, ZeroTier or Radmin VPN:

1. Install Tailscale on both Macs, sign in to the same tailnet.
2. On the host's Host screen, copy the `100.x` address it lists.
3. The joiner types `<100.x address>:<port>` into Join instead of a code.

This route is what the macOS ↔ Linux test used, and it's the most reliable one for a multi-player party.

---

## 6. Troubleshooting

| Symptom | Fix |
|---|---|
| No **PLAY ONLINE** in the pause menu | The launch option is missing or BepInEx didn't load. Check Steam → Properties → Launch Options, then read `BepInEx/LogOutput.log`. Still stuck: try [gib](https://github.com/toebeann/gib), which repairs the loader on macOS |
| Game won't start at all after install | Clear the launch option and run the game once to confirm it still works, then reinstall |
| *"You both need the same version"* | Someone has a different mod build. Everyone uses this release's `GungeonOnline.dll` (mod version 1.2.20) |
| *"Their game version is different"* | Same-platform players have different game builds — reinstall the game on the odd one out. macOS ↔ Windows/Linux differences are allowed by design |
| *"The game is full"* | The host's player count is too low — raise it on the Host screen |
| Update prompt in game | Ignore it. The mod's updater is Windows-only; updates here come from this fork's releases |
| Past-mode weirdness | Known gap: one coroutine patch doesn't exist in the macOS build. Only affects the Bullet-Past content, nothing in normal runs |
| Laggy but connected | Prefer the Tailscale/direct route over Steam relay; whoever has the better upload should host |

---

## 7. Updating and uninstalling

**Update:** download the newer release zip, run its `./tools/install-macos.sh` again (it overwrites the
DLL), and make sure everyone updates — mixed versions can't play together.

**Uninstall:**

```bash
cd ~/Library/Application\ Support/Steam/steamapps/common/Enter\ the\ Gungeon
rm -rf BepInEx libdoorstop.dylib run_bepinex.sh .doorstop_version changelog.txt
```

Then remove the launch option from Steam. Steam → Properties → Installed Files → *Verify integrity* also
restores anything the installer touched.

---

## 8. Known limits

- 3–4 players works but is marked experimental upstream; 5–8 exists behind a setting and is more so.
- Cross-platform sessions (macOS ↔ Windows / Linux-on-Proton) are supported by the fork's hash check and
  were verified once in a 2-player test; long mixed sessions are untested.
- The Mac build is the final 2.1.9 release from 2019 — identical game version to Windows, so no feature
  gaps apart from the mod's own.
- Bug reports about the mod itself belong upstream
  ([Hero88go/GungeonOnlineCoOpMod](https://github.com/Hero88go/GungeonOnlineCoOpMod)); macOS packaging
  issues belong on the fork.
