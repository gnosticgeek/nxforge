# Changelog

NXForge releases are tagged `vX.Y.Z` on `main` ([UPSTREAM.md](UPSTREAM.md#versions) has the rules). Each entry lists what NXForge adds on top of [nxnative](https://github.com/seedds/nxnative); upstream's own changes come in through the merges it names.

## 0.66.1 (2026-12-07)

- Ocarina of Time on a screen taller than 16:9 (a MacBook's 16:10): the 3D view no longer jumps in zoom when the camera zooms, and the Threads of Time and Key Items menus are shaded to the screen's edges. A follow-up keeps the widening correct when the game updates its cameras on several threads at once. Upstream nxnative PRs #3769 (7c00eae) and #3827 (4c65dde), carried as patch 0046 until the next engine move. Rebuild Ocarina of Time to get it.

## 0.66.0 (2026-12-03)

- **The engine moves to the newest nxnative** (upstream `c2350dae`, 795 commits past the last pin `2d0773f4`). For Ocarina of Time: more of the HUD and menus fit taller screens (16:10 and Auto on a MacBook), upstream's own screen-shape stubs (#3037) now that they landed, a steadier frame step after a step down, and thousands more prewarm rows from players' runs. For Mario Kart World: more prewarm seeds. Also: HDR output and frame generation (below), Rumble strength up to 16, and many replay and shader speed-ups.
- **HDR highlights now drive upstream's HDR output.** Upstream added HDR output (`DM_HDR`: BT.2446 for every game, or Game's HDR where the game renders HDR itself). The sidebar's HDR highlights switch turns on its BT.2446 tone map (`DM_HDR=1`), and Brightness boost scales how much of the screen's headroom it reaches. The present filters, anti-aliasing and pixel art keep working with it; pixel art keeps the SDR layer. The old HDR patch for Ocarina (upstream PR #3009) is dropped: pick Game's HDR (`DM_HDR=2`) for Ocarina's own HDR.
- **120 fps frame interpolation sits beside upstream's frame generation.** Upstream's frame generation (`DM_FRAMEGEN`) makes 60 pictures from a 30 fps game; NXForge's interpolation still makes 120 from 60. Each runs only where the other does not.
- **Picture size without Fill**: upstream removed Picture Fill (`DM_PICTURE_FIT`), so NXForge's picture size (Fit, Stretch, Pixel-perfect) now sizes the picture in the present pass itself.
- 45 layer patches (was 46): the Ocarina HDR patch is dropped; the rest are carried onto the new engine, the one-off-frame grace (#2091) and Mario Kart World's no-lag-kart fixes ported onto upstream's reworked frame step and texture tables.
- Games need a full rebuild for the new engine.

## 0.64.2 (2026-11-28)

- **Builds with a cleanup setting no longer crash at the very end.** Since 0.61.0 upstream's `main()` hands its exit stack to `_main()` under the name `cleanup`, which hid NXForge's own `cleanup()` there: every build with CLEANUP / `--cleanup` set to unused, shaders or all made the app and then stopped with "TypeError: 'ExitStack' object is not callable" before tidying the build folder (NEOGEO POCKET COLOR SELECTION Vol.1, 28 Nov). NXForge's function is now `cleanup_build()`, and `test_nsp_cleanup.py` checks that `_main()` calls no module function its own parameters hide. Apps those builds made are fine; a build folder they left untidied is cleaned by the next build. No game needs a rebuild.

## 0.64.1 (2026-11-28)

- **Fix all no longer stops on "tree/ has uncommitted changes"** (Converter 0.31.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)). When the engine tree has edits or commits that are not in the layer (Tom's had a `dmsh_chain.h` regenerated on 23 Nov), the Toolchain page says so ("Edits in tree/") and Fix all runs the new `layer.py assemble --set-aside`: it saves those changes as patches in tree/'s git dir under `nxforge-set-aside/<time>/` (`uncommitted.diff`, one `.patch` per unexported commit), then rebuilds tree/. `layer.py assemble --force` now also gets past a stopped `git am`, as its message always said. No engine change, no game needs a rebuild.

## 0.64.0 (2026-11-27)

- **Theatre's picker: a system, then its look** (Converter 0.31.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): + on Theatre opens a shutter of tall panels, one per system (Switch 2, Switch, Wii, GameCube, Game Boy Advance) and All games; the one in focus fans open with the real room inside it, the others are slivers with their names up the side. Up and down step the system's looks, A keeps it, B puts back what was there. The dice (Surprise me) and the gear (Settings) sit in every theme's top bar, What Should I Play? leaves the menu for the dice, and the TV options move to a TV section in Settings. App only, no engine change.

## 0.63.2 (2026-11-27)

Wii and GameCube follow-ups from Tom's first look (Converter 0.30.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md); [wii/README.md](wii/README.md)). No game needs a rebuild.

- **Play just plays a Wii or GameCube game.** There is no Convert step to sit through: Play makes the game's small app on the way (the Wii player, Dolphin and the box art, a few seconds, no trial run) and opens it. These games read Ready before their first play.
- **GameCube is its own platform**, with its own folder in Settings (a `gamecube`, `gc` or `ngc` folder beside the games folder is found by itself); the Wii folder no longer takes GameCube discs in.
- **Zipped discs.** A `.zip` holding one disc image is listed by the disc's header and unpacked once, into the game's own folder, the first time it plays (Elebits, 3 GB from a share: 30 s).
- **WiiWare games have their real IDs** (the title ID and publisher code from the WAD's TMD), so they get GameTDB's art instead of a Switch game's of the same name.

## 0.63.1 (2026-11-27)

- **Theatre's Wii theme** (Converter 0.30.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Wii and GameCube games as a light blue game library to Tom's mock-up, a list of pill buttons beside a big card with the game's screenshot, the controller it takes, its facts from GameTDB, your stars and its logo. App only, no engine change.

## 0.63.0 (2026-11-27)

Wii and GameCube games, played with Dolphin ([wii/README.md](wii/README.md); Converter 0.30.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md); Sidebar 0.12.0, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)). No Switch or Game Boy Advance game needs a rebuild.

- **A Mac app for a Wii or GameCube disc.** `scripts/wii_build.py` reads the disc's header (ISO, GCM, RVZ, WIA, WBFS, GCZ and CISO; WiiWare WADs; DOL and ELF homebrew), packages NXForge's Wii player with Dolphin and its data into a 22 MB app that plays the disc where it lies, takes the box art from GameTDB for its icon, and runs the game for 25 seconds with no window to check it starts. Steps: Read disc, Prepare engine, Package, Trial run.
- **Dolphin as a library.** `wii/ENGINE` pins Dolphin `1ab733dd`; `scripts/wii_engine.py` builds it once (15 to 30 minutes, outside the repository) with NXForge's bridge `wii/bridge/nxdolphin.mm`, which started from RetroReplay's Dolphin bridge and adds save states to a file, live picture settings, screenshots, the save folder, a frame count of the game's own frames and the Wii Remote held sideways. Dolphin and these files are GPL-2.0-or-later; NOTICE says which.
- **The Wii player** (`wii/host/mac/wii_front_mac.m`): Dolphin's Metal picture in the window, keyboard, mouse pointer and two controllers, ⌘1 to ⌘3 save states kept between sessions, saves in the game's usual `save/` folder (the NAND in `save/Wii`, memory cards in `save/GC`) so save backups and snapshots cover them, and NXForge's sidebar.
- Tests: `tests/test_wii_build.py` (every image format's header, title IDs, names); the app's `WiiGames` suite. Checked with no window on Punch-Out!!, Zack & Wiki and Kirby's Epic Yarn (each reaches its menus at 60 fps; a save state saved); not yet played by hand.
## 0.62.0 (2026-11-27)

- **The engine moves to the newest nxnative** (upstream `2d0773f4`, 164 commits past the last pin `1e06abd9`). For Ocarina of Time: 7,058 more prewarm rows from players' runs and further prewarm seeds and pipelines, so fewer shaders compile mid-play, and the frame step and dynamic resolution on version 1.0.0 too (#3319). For Mario Kart World: more prewarm seeds. Also: Switch 2 controllers on iPhone and iPad, controller player lights on the Mac, the Pro Controller's resting gyro drift learned and removed (#3364), MetalFX for NDSR's same-encoding variants (#3399), launcher defaults resolved the same way with or without a window, the Mac app's prewarm pipelines made inside `pso_offline.py`, and about 25 new game profiles.
- **Three layer patches dropped or reshaped because upstream now has them** (46 left): pro-gyro-zero (upstream #3364 learns the resting gyro bias itself) and cra-damaged-members (upstream 715a9403 checks member sizes before decoding) are dropped; played-pipelines now hands the player's pipelines to `pso_offline.py --manifest`, since upstream folded the Mac prebake step into it.
- **Game apps send nothing to upstream's prewarm inbox**: upstream's apps now upload the player's `pso_user.tsv` to its inbox by default, with the off switch in the settings window that NXForge's apps do not have, so NXForge packs no upload URL unless `DM_PREWARM_UPLOAD_URL` names one.
- Games need a full rebuild for the new engine.

## 0.61.0 (2026-11-25)

- **The engine moves to the newest nxnative** (upstream `1e06abd9`, 138 commits past the last pin `7d38c8e0`). For Mario Kart World: the end-of-race freezes of up to a minute are fixed (stalled acquire threads are retired, upstream #3285). Also: Metal 4 mesh pipelines with bases and a prebuild (built whole, which avoids the GPU hangs seen in Ocarina's Kakariko Graveyard and Jabu-Jabu), MetalFX scalers retired at their fence so old ones stop piling up, a "Texture filtering" setting from upstream (2x to 16x, beside NXForge's own sidebar floor), and Picture › Fill on the Mac. Games need a full rebuild to pick the engine up; the shader chain is now `6cc2d4225993`.
- **One layer patch dropped because upstream now has it** (48 left): pool-stats-lock (0.58.2's Ocarina crash fix); upstream #3330 reads the pool tables under the same lock.

## 0.60.2 (2026-11-23)

- **The Convert page shows a NUP's real icon, and drops a false warning** (Converter 0.29.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): `scripts/source_info.py` saves the icon packed in a NUP (`NXF_ICON_DIR`) so the page has it before any build, and it no longer warns "no base game in this NUP" when the update carries its own code and RomFS, which is the whole game as packers write it (Mario Kart World 1.8.0's 23.5 GB update). The build log still prints that line. App and helper script only, no engine change.

## 0.60.1 (2026-11-23)

- **A rebuild always uses the newest engine** (Converter 0.29.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Build and Rebuild now check GitHub first and, when a newer NXForge release is out, move the engine to it before the build starts. Before, the engine only moved when Updates was pressed (or at launch with Update automatically on), so a game rebuilt after 0.60.0 came out, with NXForge open since before it, was built on 0.58.2 again. App only, no engine change.

## 0.60.0 (2026-11-23)

- **The engine moves to the newest nxnative** (upstream `7d38c8e0`, 215 commits past the last pin `c43a1f7a`). For Ocarina of Time: at a 30 fps cap the dynamic resolution no longer drops to its lowest size whenever a frame would not fit 60 fps (#1954); a 40 fps cap on 120 Hz screens such as a MacBook Pro's (the frame step in ticks of 1/120 s); the taller 16:10 picture's cameras updated in place (Vert+); upstream's own Render scale (0.5 to 1.0). For Mario Kart World: 1.8.0 registered with its shader coverage. Also: pauses and window switches no longer step the frame hold up or play back at double speed (#3174), Switch Pro Controllers' HD rumble and a passive stick fallback, 8BitDo Ultimate 2 rumble, USB Xbox One controllers, the task-payload spill for shaders past Metal's 16 KB, memory trimming under pressure, and several replay speed-ups. Games need a full rebuild to pick the engine up.
- **Six layer patches dropped because upstream now has them** (49 left): fstep-stall (upstream #3174), nup-update-icon, upstream-pr-2621 (Mario Kart World 1.8.0), upstream-pr-3081 (Switch Sports' shader map), upstream-f7ae8a3a (Ocarina's Chamber of Sages white screen) and upstream-pr-2532 (Ocarina's Render scale; upstream's own takes 0.5 to 1.0, so the scales above 1.0 and the 3840x2160 output that came with #2532 are gone until upstream #2631 lands). fstep-settle keeps only the pause warm (upstream has its own settle), and upstream-pr-3037 keeps only NXForge's glue (16:10 through the Aspect ratio row; Picture shape now also needs the build's screen-shape stubs). The others were carried over by hand where upstream overlapped: the Metal backend's dispatch split (upstream #2920) with the NDVE movie path, the shader cache and zstd reads, the SDK cuts (upstream dropped its own; Mina the Hollower's row stays), DM_DRS_HEADROOM on upstream's new dynamic-resolution stub, and #2091 beside upstream's settle. host-video drops its Mario Kart World late "free" workaround: upstream's own fix for the same post-race 3604 abort (registered decoder buffers wait for a picture, #3173) replaces it. Four switches got their env_switches.tsv meanings (DM_CHEATS_POINTER_GUARD, DM_FX_MIN_SCALE, DM_PSO_BASE_JOBS, DM_PSO_SCRATCH).

## 0.59.1 (2026-11-23)

- **Hide a system's games** (Converter 0.29.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Settings › Library › Systems switches Switch 2, Switch and Game Boy Advance on or off. A system switched off is not shown on Home, in Discover, on Theatre (the Museum wall loses its shelf) or on the Converter's pages; its games, builds and saves are kept. App only, no engine change.

## 0.59.0 (2026-11-22)

- **Museum wall, a sixth Theatre theme** (Converter 0.29.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): your collection in a walnut cabinet, a shelf for each console (Switch 2, Switch, Game Boy Advance), the console on a plinth at the end of its shelf with a brass plaque of its games and hours, brass picture lights that come on shelf by shelf, the game in focus lifted and glowing over a brass card, and five lights for the room. Built to Tom's mock-up; the idea of a museum wall comes from Boxshelf (GPL-3.0, ideas only, none of its code).
## 0.58.2 (2026-11-22)

- **Ocarina of Time no longer crashes now and then mid-play** (layer patch pool-stats-lock): the once-every-five-seconds performance line read the size of the game's texture tables on the present thread while the replay thread was swapping those tables, and once in a while it asked a table that had just been freed for its size. Tom's crash in the Hall of Fallen Foes, 79 minutes in, was exactly that (`objc_msgSend` from `mtl_pool_stats`, exit 139). The line now reads the tables under the same lock the replay holds, and skips the count instead of waiting when the replay has it. Any game could hit it; Ocarina, with its 33,000-entry tables swapped many times a frame, the most. Games get it when they are updated (Update or Convert again; the shader chain is unchanged, so no shader rebuild).
## 0.58.1 (2026-11-22)

- **Cleaner Game Boy Advance music with Enhanced audio** (gba/patches/0003, gba/host): games on Nintendo's MP2K ("Sappy") sound engine already had their music mixed again from its notes in floating point; that mixer now reads each instrument sample through a 16-tap Kaiser-windowed sinc instead of a straight line between samples, stretched for notes pitched up past the mixing rate. The instruments keep their real top end and lose the mirror-image fizz above it. Measured on 60-second headless runs against the previous mixer: 2-8 kHz detail up 0.7 to 2.6 dB on Kirby and Kururin, 8-12 kHz images down 0.4 to 2.3 dB; Minish Cap's instruments sit low enough that it barely changes. It costs under 1% of one core on an M4 Pro (6,000-frame runs of the translated games: Minish Cap 0.7%, Kirby 0.4%, Kururin 0.4%), with the same pictures and the same switch-over times as before. `nxgba-run --json` now reports how much of a run the re-mixed music played (`hle_frames`, `hle_first`, `hle_switches`): Kururin from 2 s in, Kirby 3 s, Minish Cap 8 s, never dropping back. A game gets it when it is converted again (the engine and player rebuild themselves first).
## 0.58.0 (2026-11-22)

mGBA-style extras for Game Boy Advance games (Sidebar 0.11.0, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md); [gba/README.md](gba/README.md)). Games pick them up when their player is rebuilt: Convert again, or Update. No Switch game needs a rebuild.

- **Rewind**: hold R, or the controller's left trigger, and the game steps back through the last 30 seconds at twice the speed of play (Quick settings › General › Play: off, 10 s, 30 s or a minute). A snapshot every four frames costs about 0.1 ms; 30 seconds take 26 to 34 MB (Minish Cap, Kururin, Advance Wars). Each snapshot is the CPU and bus with the memories stored as a difference from a key snapshot, unchanged runs left out (gba/host/src/rewind.rs). `nxgba-run --rewind-check` steps back 30 snapshots and checks that the run from there ends on the same picture; it passes on all three.
- **Fast forward at a speed you choose**: 2×, 3×, 4× (as before), 8× or as fast as it goes, held or pressed to switch on and off. The sound plays faster with it, like a tape, instead of dropping out, and what queued up is dropped when you let go so the sound does not lag. The controller's right trigger does it too (the triggers are no longer a second L and R; the shoulders are).
- **Slow motion**: hold F, or the controller's left face button, for 25%, 50% or 75% speed, the sound slowed with it.
- **Handheld colours: GBA or GBA SP**: the original GBA's darker, softer screen as before, or the brighter backlit GBA SP.
- **Frame blending**: each frame half blended with the one before, as the handheld's slow screen did, so games that flicker sprites for see-through shadows and water look solid.
- **Screen filter: Off, CRT or LCD grid**: the LCD grid (dark lines between the pixels and faint colour stripes) joins CRT, with its strength.
- **Pixel art › Smooth edges is MMPX** in GBA games too: the Switch player's own shader, twice, so 240 × 160 becomes 960 × 640 with smooth diagonals and no blur.
- **Ambient edges**: the slim bars a 3:2 picture leaves on a 16:10 screen glow with the game's own colours at each edge, blurred along it and fading out, in place of black. On by default (Around the picture › Glow); Black brings the bars back.

## 0.57.0 (2026-11-22)

Mario Kart World fixes from [No Lag Kart](https://github.com/kingbumi31/no-lag-kart) (MIT, a Mario Kart World 1.8.0 fork of nxnative by Bumi), layer patch mkw-no-lag-kart. Only what nxnative does not already have: its frame-step fixes, the 1.8.0 frame step, the written-pages commit walk and the cube-map filter speed-ups are already in the engine in nxnative's own form. Mario Kart World needs an Update build to get them; its shader chain is unchanged, so no shader rebuild.

- **No freeze once per stretch of track**: a memory pool's Finalize now costs what the pool holds. The game finalizes 8 to 53 pools in a row as it leaves a stretch of track behind, and each walked all 131,000 texture IDs and sorted the pool index anew; the pools' IDs are now listed by pool, the index is put right instead of sorted, and the view cache is walked only for a pool that has views. In No Lag Kart's runs the 50 to 70 ms freeze went from 14 of 17 runs to 1 of 12.
- **The sky's cube map draws in one pass a view instead of six**: a sparse texture now counts as sharing storage only with the pools its pool has mapped pages of, not with every texture.
- **Shorter scene cuts**: texture upload sources are copied into a 128 MB resident ring (profile key `up_copy`, `DM_NVN_UP_COPY`) instead of a buffer made resident for each upload; the cut to the starting grid does half the residency work, its frame 20 to 28 ms shorter.
- **Mario Kart World's tested settings**: the encode thread on, and a submission goes to the GPU in segments of 8 draws (new profile key `nvn_cut`; `DM_NVN_CUT` still overrides) so the GPU starts sooner, which in No Lag Kart's split-screen runs took the frames off their step to none.
- Left out on purpose: the streamed submission and the GPU clock keeper (split-screen gains, with lock-order and power costs here), the host PGO profile, the shader-chain change of PR #1230 and the merged warm-up list.

## 0.56.3 (2026-11-22)

- **The Game Boy Advance engine builds once after an update, not before every conversion** (scripts/gba_engine.py): when the host or player changed but gba-recomp's recompiler did not, cargo left the recompiler with its old time and every conversion went on rebuilding the engine (a few seconds and an extra step each time). The build now marks its tools as current.

## 0.56.2 (2026-11-22)

- **Game Boy Advance apps about half the size** (scripts/gba_build.py, gba/host): Kirby - Nightmare in Dream Land goes from 24 MB to 13 MB, at the same speed (trial run 1,231 fps against 1,201; 6,000-frame A/B runs within 1%). The cartridge goes in packed with Apple's LZFSE (`game.gba.lzfse`, 8.0 to 4.7 MB, unpacked in a few milliseconds at start and checked to unpack to itself before it is shipped); the player is dead-stripped and stripped (6.3 to 2.0 MB); the translated code exports only `rcg_blocks` and `rcg_block_count`, so the 18,000 block names go (6.7 to 5.8 MB, same machine code); the trial-run and title pictures are written compressed (1.9 MB to 127 KB, the same pixels). Apps converted before 0.56.2 keep working and get smaller when converted again (the Link step runs again; compiled units are kept).

## 0.56.1 (2026-11-22)

- **Games start straight in, with no settings window of their own** (layer patch no-settings-window, Converter 0.28.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a built game app no longer opens its General / Graphics / Advanced window before the game, from NXForge.app, Finder or the Dock. Its settings are NXForge.app's Play options (and Quick settings while it runs), which keep the same saved choices the window kept, so nothing chosen is lost. The cloud save check still runs before the game and only asks when both saves changed or iCloud is slow. The window's microphone input picker is now a Play options row under Microphone. A game built before 0.56.1 keeps its window until it is updated (NXForge.app's Play already skipped it).

## 0.56.0 (2026-11-22)

Game Boy Advance games (Converter 0.28.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md); Sidebar 0.10.0, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)). [gba/README.md](gba/README.md) has the whole of it. No Switch game needs a rebuild.

- **A Game Boy Advance game becomes a Mac app** (`scripts/gba_build.py`, `gba/`): the game's own code is translated ahead of time to C by [gba-recomp](https://github.com/JRickey/gba-recomp) (MIT, JRickey; pinned in `gba/ENGINE` at de4edf59 with two small patches, assembled into the git-ignored `gba/tree` by `scripts/gba_engine.py`), compiled, and packaged with NXForge's own player. A `.gba` or a `.zip` holding one is read; no BIOS is needed and the start-up logo is skipped. Nine steps (Read ROM, Check profile, Capture RAM code, Find code, Write C, Compile, Link, Trial run, Package), each kept, so a conversion that was stopped carries on at the step, and in Compile at the unit, it had reached. The trial run plays the converted game for a minute with no window, pressing buttons as a player does through menus; code it reaches that the first pass missed goes into a second pass. What is still missed is run by gba-recomp's interpreter, so the game works either way. Checked on two games with no window: Kurukuru Kururin and The Minish Cap each convert in under a minute on an M4 Pro, with all of the code their trial runs meet translated.
- **The player** (`gba/host`): a Metal window for the 240 x 160 picture with NXForge's Quick settings sidebar, the same file the Switch games use. Sharp pixels, CRT and LCD filters, fit / stretch / whole-number scaling, the glow border, Handheld colours. Cartridge saves in the place every NXForge game keeps its save, so save snapshots and cloud saves work. Save states at once on ⌘1 to ⌘3 (⌥⌘1 to ⌥⌘3 to go back). Enhanced audio: the game's sampled sound at 48 kHz with smooth interpolation, with Bass lift and Wider stereo, and a switch back to the original sound. GameShark / Action Replay / CodeBreaker cheats from `cheats/<CODE>.txt`. Keyboard and controller, fast forward on Space. `nxgba-run` runs a game with no window for checks, and `NXGBA_SNAPSHOT` takes the player's own picture off screen.
- **In the app** (Converter 0.28.0): the Game Boy Advance folder's games in the Library and on Home, Convert builds them, the game page shows what the conversion did, and Theatre shows them beside the Switch games. A build, of any kind, can now be paused and resumed by hand.
- `scripts/gba.py` would have been shadowed by the `gba/` folder for the type check, so the engine script is `scripts/gba_engine.py`. Tests: `tests/test_gba_build.py` (header, title ID, names, `--info`).
## 0.55.0 (2026-11-22)

Six sidebar improvements (Sidebar 0.9.0, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)) and the app side of one (Converter 0.27.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)). They need each game app's host rebuilt ("Update" on the game does it).

- **Back to Theatre**: a game started from Theatre has a Theatre button in its sidebar's footer instead of Library, and NXForge comes back to Theatre with the focus on that game (Continue picks it up when Library keeps the game is on).
- **Search every setting**: a search field beside the page's name (/ or ⌘F) finds any row on any page by its name or what it does ("scanlines", "HDR", "120"), cheats and mods by name too, with each one's value; Return goes to it on its page.
- **Slot pictures**: each quick-save slot shows the game as it was when the slot was saved.
- **A status line** under the game's name: how long the game has been open, the time, and the battery.
- **Hold to compare**: hold the Graphics page's Compare button, C, or a controller's left face button to see the game full size with the default graphics; let go for yours.
- **The FPS counter stays in sight**: in a right-hand corner it moves beside the open sidebar instead of under it. Space and the arrow keys now type in the sidebar's search fields (the cheats' search too) instead of moving the selection.

## 0.54.0 (2026-11-21)

Backend streamlining and speed-ups. The engine stays on nxnative c43a1f7a. A game gets the pipelines and the Ocarina changes below at its next build (Ocarina of Time: an Update build is enough, its shader chain is unchanged); nothing else needs a rebuild.

- **A merged release tags itself**: the `release` workflow now also runs when a commit lands on `main`. For each changelog that commit changed (this one, the Converter's, the Sidebar's), the newest entry without a tag is checked, tagged on the commit and published as a GitHub release (`scripts/release_check.py newest`). Nothing has to be pushed from the Mac any more; a tag pushed by hand still works as before.
- **Upstream work NXForge carries, at a glance**: `scripts/layer.py carried` lists the patches that carry nxnative work (an `upstream-pr-N` patch, `seedds/nxnative#N` or an `Origin: seedds/nxnative commit` line) with where it stands now: the PR open, merged or closed, or the commit already on nxnative's `main`, marked "drop at the next update". The nightly upstream check's summary includes it. `layer.py export` keeps a patch's file name while its place and subject stay.
- **Rebuilt apps bring the pipelines you played** (layer patch `played-pipelines`): the build's prewarm step (`--prebake`) also makes the pipelines this Mac's player compiled in the middle of play (the R and M rows of `~/Library/Application Support/nxnative/<id>/pso_user.tsv`), so after an engine update they are in the app instead of compiled at a draw again. Ocarina of Time gains 5,475 of them over its profile's list, Mario Kart World 8,127 (it had none). The prewarm step takes longer for it. `NXFORGE_PLAYED_PIPELINES=off` builds the profile's list alone.
- **Ocarina of Time: Resolution headroom** (layer patch `drs-headroom`): with Dynamic resolution on, Settings › Resolution headroom (None, Some 5 %, More 10 %, Most 20 %; `DM_DRS_HEADROOM`) lowers the load the resolution climb allows, so it settles a level or two lower and a heavier moment no longer drops the game to 30 fps. Off by default. On an M4 Pro the game sat at 16.4 ms of 16.7.
- **Ocarina of Time: the Chamber of Sages no longer goes white** (layer patch `upstream-f7ae8a3a`, from nxnative's `main` after the pinned commit): the game's 8 GiB memory alias region is reserved as on the console ([seedds/nxnative#3103](https://github.com/seedds/nxnative/issues/3103)).
- **Ocarina of Time: 16:10 is drawn by the game** (layer patch `upstream-pr-3037`, from [seedds/nxnative#3037](https://github.com/seedds/nxnative/pull/3037)): with Aspect ratio 16:10 or Auto on the MacBook's screen, the game renders the taller picture itself, showing more above and below with the HUD at the screen's edges, and the title screen's movie stays 16:9 with bars. The Picture shape row stays for the games that have it (Breath of the Wild, Animal Crossing).
- **No 30 fps second after a load** (layer patch `upstream-pr-2091`, from [seedds/nxnative#2091](https://github.com/seedds/nxnative/pull/2091) by cocoman93): one slow frame after a run of frames on time (a load, a door) is shown once without stepping the frame hold down to 30 fps. Real stalls keep NXForge's stall grace as before.
- **Ocarina of Time: real HDR on an HDR screen** (layer patch `upstream-pr-3009`, from [seedds/nxnative#3009](https://github.com/seedds/nxnative/pull/3009) by Vitalii Apostolyuk): when the screen can show HDR (the MacBook's XDR screen), the game is told so and draws its own HDR10 picture, shown through an extended-range layer. Settings › Game › HDR (`DM_HDR`) turns it off; other games keep NXForge's EDR highlights. Frame interpolation, pixel art, anti-aliasing and filters are skipped while an HDR picture is shown.
- **The nightly fuzz job passes again** (layer patch `cra-damaged-members`): a damaged LZ4 or zstd member in a Camelot archive was an uncaught error in the shader split, and an LZ4 member's declared size was allocated before any check. Both are now the archive's own error, and an impossible LZ4 size is refused first, as the SHN! reader does. Both of the 20 and 21 November findings are fixed.
- **Faster CI**: the build job's "every gfx test compiled" step (about 24 of its 28 minutes) compiles each shared source once, through ccache, instead of once per test: `scripts/ci_clang.py` stands in for `clang` there. Its cache is kept between runs. On the Mac, four tests rebuilt in 0.5 s from a warm cache against 8.6 s without.
- **Long-session memory is the game's own** (BACKLOG): Mario Kart World's growth from about 8 to 13 GB over 7 minutes is its own memory pools (4.3 to 9.0 GB, then flat), not memory the host keeps; host textures stay small. Nothing to change on the host.
- **Sent upstream**: three fixes NXForge carries, rebased onto nxnative 806fabe1 and checked on the Mac: shader tables that keep their bytes ([seedds/nxnative#3172](https://github.com/seedds/nxnative/pull/3172)), the Mario Kart World post-race VP9 abort ([#3173](https://github.com/seedds/nxnative/pull/3173)), and a pause or window switch that no longer steps the frame hold up or gets paid back ([#3174](https://github.com/seedds/nxnative/pull/3174)).

## 0.53.0 (2026-11-21)

Builds that look after the Mac's disk, and a cleanup that keeps what it said it would (Converter 0.27.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md); layer patch disk-room).

- **A build makes room instead of stopping** (app): when a disk a build writes to drops under 12 GB free, the converter clears what it can make again without a build (temporary files of other games' stopped builds, the pipeline copies kept on the Mac for games on other drives, older app copies, logs over 30 days old, Metal's idle archive folders) and says so in the log. If a disk still drops under 3 GB the build is paused where it stands, every process of it, instead of stopped (the step in progress was lost: up to an hour of shaders), with a notification; it carries on by itself once 6 GB is free, and Stop still works. A Build selected queue waits rather than giving up its other games.
- **The startup disk keeps its room during a build** (layer patch disk-room): a build whose game drive is not APFS keeps its compilers' temporary files on the startup disk only while that has 25 GB or more free (`SCRATCH_MIN_GB`), else they stay on the game drive. The shared Metal cache (12 GB, `DMSH_MTLCACHE_GB`) gives back what the startup disk is short of 30 GB free when a build trims it, down to 4 GB.
- **Cleanup keeps work inside a worktree** (`nxforge clean --worktree`): a checkout inside the worktree (the engine `tree/`, a clone made there) with changes or commits on no remote branch now keeps the worktree, with the reason; an engine tree exactly as `layer.py assemble` left it does not count. The dry run and the real run use the same check. On 2026-11-21 a worktree whose `tree/` held unpushed commits was removed although the dry run had called it kept.
- **Removed worktrees and build caches are held a day** (`nxforge clean`): they are moved into a holding folder on their own volume (`~/Library/Caches/NXForge/held`, `.nxforge-held` at the top of another drive), a rename that costs no time or space, and deleted by the first cleanup a day later (`NXFORGE_HELD_HOURS`). `nxforge held` lists them, `nxforge restore <name>` puts one back (a worktree is repaired), `clean --empty-held` frees them now. The safe hourly categories still delete at once.
- **Storage finds forgotten files** (app): a Forgotten filter lists game packages and unfinished downloads of 256 MB or more in Downloads, hidden folders included (a 23 GB update NSP sat in `~/Downloads/.switch-staging` on 2026-11-21), what the cleanup is holding, and a stopped build's temporary files. One that is safe to lose (an unfinished download, a copy of a file in the games folder with the same name and size, a held item) can be deleted there; a package found only in Downloads is shown with where it is and left to you.

## 0.52.0 (2026-11-21)

- **Theatre: tilt, collector touches and the card wallet** (Converter 0.26.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the case in your hand leans as you lean the controller. Cases show their history: a sticker with the hours you have played, wear on the ones you play most, and a COMPLETED stamp you bring down with R. Wallet is a fifth Theatre theme: your games as game cards in a zip-up wallet, twenty-four to a page. No game rebuild needed.

## 0.51.0 (2026-11-21)

- **Theatre: a booklet for every game, and the shelf** (Converter 0.25.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): X with a case in your hand opens its booklet on Theatre, two pages at a time, each leaf turning over the spine with a paper sound and a tap in the controller. A game with a manual (a PDF) has that as its booklet. Every other game gets one NXForge makes: the store's words about the game, its screenshots, what Quick settings does while you play, the game's facts and your own time with it. Showcase has a third layout, Shelf: your games standing spine out along a shelf, the one in focus drawn out and turned to face you. No game rebuild needed.

## 0.50.0 (2026-11-21)

- **Theatre: the case in your hand, and the card into the console** (Converter 0.24.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Y lifts the game in focus out of the theme as its case, the right stick turns it, A opens it (the game card in its clip, the booklet in the lid when the game has a manual) and A again takes the card to a console under the screen, which starts the game. Starting a game from any theme now plays the same thing by itself: the case opens, the card drops into the console with a click and its light fills the room (Settings › Theatre › When a game starts keeps Lights down as the other choice). The controller gives a small knock as a case snaps open and a card clicks home, with sounds to match. Theatre's wordmark is now that console, with the card of the game played last in its slot, and the Theatre menu's first row continues it. Y's old job, Details, is Y again with the case in the hand. No game rebuild needed.

## 0.49.0 (2026-11-21)

Ten things for the player, in the app (Converter 0.23.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)) and in the game (Sidebar 0.8.0, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)). The in-game ones need each game app's host rebuilt (a full rebuild is not needed; "Update" on the game does it).

- **Code mods load** (app): Enhancements › Add Code Mod takes a `.pchtxt` or `.ips` file from a mod's exefs folder (the usual form of 60 fps, resolution and graphics patches) and makes an enhancement with a switch from each of its parts, for the build it names. The patches run as the stores into the game's program the engine already makes for Atmosphère codes, which are refused where the rewriter changed the code. An enhancement file may carry a ```` ```pchtxt ```` block as written.
- **A controller's Home button opens Theatre** (app): with NXForge open behind other apps, Home brings it forward into Theatre, unless a game is in front (there Home is the game's). Settings › Theatre has the switch and Open NXForge at login.
- **Instant replay** (game): the sidebar's Capture page can keep the last 30 seconds ready, in memory. ⇧⌘L, the Capture menu or a controller's Capture button held saves them to the game's Recordings, where the game page's Media row shows them. A press of the Capture button takes a screenshot, as on the Switch.
- **Newly playable** (app): when an engine update or a newer verified list makes a game in your games folder buildable, Home says so, with Build Tonight and Build Now.
- **Players** (game): the sidebar's Controls page lists who is player 1 to 4 by controller name, and Make player 1 trades two players' controllers without unplugging anything.
- **Around the picture** (game): where the picture does not fill the window or the screen (a 16:9 game on a 16:10 laptop, a 4:3 one on a TV), the bars can be a soft, dimmed glow of the picture itself or the game's own art instead of black (Graphics › Around the picture; `DM_PRESENT_BORDER`, layer patch border-fill).
- **Laptop-safe play** (game): before the Mac or its screens sleep, and at 4 % battery, the game pauses with the sidebar up and its save is copied to a snapshot ("Before the Mac slept"); at 10 % a message asks for the charger (`DM_SLEEP_SAFE=0` turns it off, layer patch sleep-safe).
- **A check after every session** (app): when a game ran slower than its own usual, the session recap and the game page say why in a line and offer the one change that should help.
- **Save battery** (game): unplugged, a game nobody is playing pauses: while another app is in front, and after ten minutes without a button. The sidebar's General page has the switch and says how long the battery lasts (`DM_BATTERY_SAVER=0`, layer patch battery-saver). It does not change the frame rate of a game being played; a 40 fps mode and skipping repeated frames were left out, as they change frame pacing and need measuring per game.
- **Links for Shortcuts and Siri, games in Spotlight** (app): `nxforge://play/<game>`, `nxforge://game/<game>` and `nxforge://theatre` open from Shortcuts' Open URL action (and so from Siri, the menu bar or a Stream Deck), and built games are in Spotlight by name. Native Siri phrases without a shortcut are not there yet.

## 0.48.13 (2026-11-21)

- **Nintendo Switch Sports builds again** (layer patch `0040-upstream-pr-3081`, upstream nxnative 9b03dee5 taken early): the build stopped at the shader split with "the split shader tables differ from game profile 04008E001F098000's". The engine at c43a1f7a reads shader archives differently from when the game's profile was made (PR #2943 drops two stray BAHS entries in agl's `agl_technique_pfx.sharcb`, and duplicate shaders in `main` take their first copy's label), but the profile's `shader_map.tsv` was not refreshed. Upstream refreshed it today; its data rows match a v65536 split on the Mac byte for byte. The patch drops out at the next engine update. Switch Sports is on the upstream watch list.
- **A failed build keeps its reason after a restart** (Converter 0.22.13, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the game shows "Build failed", why and what to do, until a build succeeds; the profile shader-list mismatch has a diagnosis of its own that points to Updates. No game rebuild needed (Switch Sports needs its first build).

## 0.48.12 (2026-11-21)

- **A native top bar** (Converter 0.22.12, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the window's top bar is now a real macOS toolbar on the same row as the window's buttons, with the window title, a segmented Home / Discover / Saves / Converter switch, one Liquid Glass group for Theatre, Refresh and Settings, and the system search field. No game rebuild needed.

## 0.48.11 (2026-11-21)

- **Theatre's genre filter shows only that genre's games** (Converter 0.22.11, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): L and R listed every genre in your games folder, but Showcase, Cinema and Shutter show only built games, so a genre with no built game (Puzzles, Shooters, Retro collections...) fell back to showing every built game under its name. Now the stops are the genres of the games the theme shows (built games; every game on Trailer), and a filter chosen on Trailer that has no built game is All games on the other themes. No game rebuild needed.

## 0.48.10 (2026-11-21)

- **Theatre's Shutter theme** (Converter 0.22.10, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the games' wide art as slanted panels side by side, the game in focus wide in the middle with a pink accent bar under it and its neighbours narrow with their names in italics, on a deep plum room. Below: the name, big, a line of what the game is (console, genre, players, built, time played) and the buttons. ZL and ZR now step through Showcase, Cinema, Shutter and Trailer. No game rebuild needed.

## 0.48.9 (2026-11-21)

- **Theatre's Carousel and Fan become one theme, Showcase** (Converter 0.22.9, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the same boxes as a turning carousel or a fan, switched with up and down on a controller, left and right on the Theatre menu's Showcase row, or Settings › Theatre › Showcase layout. ZL and ZR step through Showcase, Cinema and Trailer. A saved Carousel or Fan theme opens Showcase on that layout. No game rebuild needed.

## 0.48.8 (2026-11-20)

- **Rebuilds keep their shader work** (Converter 0.22.8, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md); layer patch build-speed): a new clean-up choice, `--cleanup shaders` ("Keep shader work only" in Settings › Building, and what the Convert page's "Clean up build files" switch now turns on), deletes the build's copies of the game files as "Remove build cache" does but keeps `shader.noindex/` and `pso/` in the build folder: the per-shader cache, the libraries and the pipeline archive's batches. The next build extracts the game again and skips the shader and archive steps while they are unchanged; after an engine update that changes the shader tools only the changed shaders are redone. Measured on Mario Strikers (3,230 shaders, M4 Pro): a rebuild after the clean-up took 55 s against 237 s from nothing, and the kept work is about 1 GB beside a 3.2 GB app. "Remove build cache" still deletes everything.
- **Compiler scratch files leave a slow game drive** (layer patch build-speed): when the build folder is not on an APFS volume (an exFAT game drive), the shader compiles' temporary files and the pipeline compiler's library copies go to `~/Library/Caches/NXForge/scratch/<title ID>`, removed when the build ends (`NXFORGE_SCRATCH=off` keeps them in the build folder, `NXFORGE_SCRATCH=<folder>` names another place). An exFAT drive creates and removes a small file about ten times slower than the startup disk. Mario Strikers on an exFAT NVMe drive: Mac shaders 1:47 to 1:27, Pipeline archive 1:01 to 0:51 (one run each). Caches and outputs stay in the build folder.
- **Archive batches several at a time, off by default** (`pso_offline.py --base-jobs N`, `DM_PSO_BASE_JOBS`): measured and not turned on, because one `metal-tt` already fills an M4 Pro's cores (two at a time: 0:52 against 0:46 to 0:51 for one).

## 0.48.7 (2026-11-20)

- **A smoother app, from a SwiftUI review** (Converter 0.22.7, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a long build's log no longer gets slower as it grows, game icons are no longer read from disk on every redraw, dragging the cover-size or volume slider no longer writes the settings file at every step, and moving the Library's focus redraws only the tiles that changed. VoiceOver gets names for seven icon-only buttons and an action on the Home tiles. No game rebuild needed.

## 0.48.5 (2026-11-20)

- **No more whoosh in Theatre** (Converter 0.22.5, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): turning the Carousel or the Fan, and switching theme, now makes only a quiet tick like a step; the breeze sound is gone. No game rebuild needed.

## 0.48.4 (2026-11-20)

- **Theatre's Fan, gentler sounds and a music folder** (Converter 0.22.4, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Gallery theme is gone and a new Fan theme takes its place: the boxes fanned out like a hand of cards, the one in front upright, lifted and lit, the rest leaning away into shadow, scrolling sideways as you move. The Carousel's whoosh is now a soft breeze and the clicks are soft wooden ticks. The right stick no longer changes the volume (it fought with turning the box). Settings › Theatre › Music folder points Theatre at a folder of MP3 or Opus files (M4A, FLAC and WAV too), played shuffled in the background on every theme but Trailer. No game rebuild needed.

## 0.48.3 (2026-11-20)

- **One Settings panel, wider and in sections** (Converter 0.22.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Settings is a wide panel with its sections down the left (General, Playing, Library, Artwork, Theatre, Saves, Building, Updates, Storage) instead of one narrow scrolling column, and the converter's options, which had a Settings window of their own, are in it, so ⌘, and the top bar's button open the same place. It also gains what was only reachable elsewhere (cloud saves, snapshots and the Git backup, updates, storage, the games folder's path, Theatre's volume) and one new choice, how often NXForge looks for new games. No game rebuild needed.

## 0.48.2 (2026-11-20)

- **Refresh in the top bar, every 10 minutes, and new games fetch their own art** (Converter 0.22.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a round Refresh button sits beside Full Screen on every page; NXForge looks at the games folder every 10 minutes whether or not it is in front (and when it comes to the front); a game that appears gets its covers, wide art and store details (description, screenshots, trailers, genres) straight away, with a banner naming it. No game rebuild needed.
- **Beat 'em up and Run and gun pick up new games** (Converter 0.22.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): genre files for the 18 games added since 0.47.3 (Streets of Rage 4, Scott Pilgrim EX, Marvel Cosmic Invasion, Rita's Rewind, Asterix & Obelix Slap Them All, Double Dragon Gaiden, Fight'N Rage, The Ninja Warriors Once Again, Iron Meat, Neon Inferno, Enchanted Portals and more), and a game without a file now also gets the sub-genres its store description names ("beat 'em up", "run and gun", "shoot 'em up", "Metroidvania"...), since Nintendo's store has no category for them. No game rebuild needed.

## 0.48.1 (2026-11-20)

- **Refresh the library** (Converter 0.22.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a Refresh button on Discover's title row (and View › Refresh Library, ⌥⌘R) scans the games folder again, and NXForge now notices new or removed games there by itself, when it comes to the front and once a minute while it is in front, so a game filed by a download watcher shows up without a restart. No game rebuild needed.

## 0.48.0 (2026-11-20)

- **The engine moves to the newest nxnative** (upstream `c43a1f7a`, 240 commits past the last pin `3ce43e2a`): upstream's fixes since 16 Nov come in, among them Ocarina of Time's refreshed shader map (#3010) and its microphone through upstream's own Mac capture (#1822, with `DM_MIC`, `DM_MIC_DEVICE` and `DM_MIC_GAIN`), Mario Kart World's refreshed v0 shader map, frames held by display-link ticks (#1045) and the late latch, Xbox-style triggers that count above 25% (#2504), DualShock 4 motion over Bluetooth (#2087), Polish and Thai (#1508), VideoToolbox sessions that recover when macOS invalidates them (#2877), vibration devices valid before a controller connects (#2859), saved Mac app inputs reused safely (#2820), prewarm pipelines in the bundle, compute loop containment, many shader translation fixes, and new or refreshed game profiles (Resident Evil, SNES Classics, Metro 2033 Redux, Cozy Land, Pikmin 4, FINAL FANTASY XII and more). Every game needs a full rebuild: the shader chain is now `01af75714169`.
- **NXForge's microphone patch is dropped** (layer patch upstream-pr-1662): upstream's own capture replaces it under the same setting, so the Microphone switch keeps working. The remaining 38 layer patches are carried over unchanged in purpose; the ones upstream overlapped were merged by hand (Metal backend, frame interpolation on upstream's new display-link hold, the Pro Controller gyro zero on upstream's model table, the button map with upstream's trigger threshold).

## 0.47.4 (2026-11-20)

- **Theatre's small delights** (Converter 0.22.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the lights go down when a game starts (the room dims, the box flies forward and opens, and its light fills the screen as the game comes up); soft clicks and whooshes as the games turn and a thunk on launch; the focused game's own music, quietly looped, when its media folder has a `music.m4a` or `music.mp3`; a welcome back on the game you played last ("Day 3 in Ocarina of Time, 8 h played"); light that follows the time of day; confetti when a game finishes building and a spotlight on a game Theatre has not shown before; and "What should I play?" (L3, or the Theatre menu), which whirls through your games and lands on one. No game rebuild needed.

## 0.47.3 (2026-11-20)

- **Run and gun, Beat 'em up, and sub-genres on Discover** (Converter 0.21.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): NXForge has its own genre list now, with sub-genres under some genres (Sports › Football, Golf, Baseball; Platformer › 2D, 3D, Metroidvania; Shooter › Shoot 'em up, First-person shooter; Racing › Kart, Arcade; and more). Discover lists the genres, and choosing one with sub-genres opens them under it. Each game's genres come from its own Markdown file in the game library, `library/<title ID>/game.md` (bundled in the app), else from Nintendo's store as before; 83 games have one so far. No game rebuild needed.

## 0.47.2 (2026-11-20)

- **Saves in the top bar, with Cloud saves for every game** (Converter 0.21.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Saves page moves out of the converter's pages to the top bar, beside Home and Discover. One switch at its top syncs every game's save through one folder (iCloud Drive › NXForge Saves unless you choose another), using the engine's own Cloud saves; each game's row says where it syncs, what the cloud copy is and how many quick-save slots it has. No game rebuild needed for this.

## 0.47.1 (2026-11-20)

- **Theatre's themes refined, the Carousel most** (Converter 0.21.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Carousel shows two boxes either side of the one in front, turned towards you and lit by how near the front they are, with a pool of light under the front box and its name clear of the reflection; Cinema's cards keep their gaps and round corners; a long filter list reads "3 of 17" instead of a row of dots. No game rebuild needed.

## 0.47.0 (2026-11-19)

- **Enhancements, apart from cheats** (Converter 0.21.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a game's own improvements (a steadier frame rate, a 60 fps patch, a fix, a mod set up for it) each as one Markdown file in the game's `enhancements/` folder, with a switch on the game's page and in Play options' new Enhancements tab. Settings, Atmosphère codes and mods are all possible, applied the moment a switch changes and taken back when it goes off. No game rebuild needed.
- **A game library in the repository** (`library/<title ID>/`, [library/README.md](library/README.md)): enhancements and cheats as Markdown, one folder per game, that the app's Get from Library reads from GitHub. `scripts/library.py collect <games folder>` brings a game folder's own files in (switched off) for a commit; `scripts/library.py check` checks them, and the scripts job runs it.

## 0.46.4 (2026-11-18)

- **Horizon Chase 2 boots and draws its roads** (a profile of its own, `dm/games/0100001019F6E000`): it crashed 0.8 s after starting, because its online service (Epic Online Services) is never loaded and Unreal's fallback names a service the game does not ship; one cut points the fallback at Unreal's Switch service, which plays offline. Its roads, bushes and signs were magenta: Unreal fills those textures from the CPU after the game first draws them, so the profile turns on `tex_dirty_upload`, which uploads them again once written. Menus, car select and a race render at the game's 30 fps on the Mac; not played through yet. A Horizon Chase 2 app built before needs a rebuild to get this.
- A survey test from 0.46.2 fed fake NROs without an NRO header, which the new check skipped; it now builds real headers and checks that an AppleDouble file adds nothing.

## 0.46.3 (2026-11-18)

- **Buttons never wrap, and a sweep of small UI refinements** (Converter 0.20.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Resume no longer breaks into "Resu / me" beside Play options, Quit game and Details; every large button keeps its label on one line, and a row too narrow for all of them turns the secondary ones into round icon buttons. Plus seven small fixes across Home, Play options, the launch screen, Theatre, Health and Updates. No game rebuild needed for this.

## 0.46.2 (2026-11-18)

- **Games on an exFAT or SMB drive no longer fail the survey with "no MOD0"** (engine patch 0039): macOS writes a hidden `._name.nro` file beside every file it copies to such a drive, and the survey read Horizon Chase 2's `._EOSSDK-Switch-Shipping.nro` as a code module. It now skips any file in the game's NRO folder that is not an NRO, as the rest of the survey already did. No game rebuild needed for games that built before.

## 0.46.1 (2026-11-18)

- **Ready to build shows the target drive's free space** (Converter 0.20.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): saving the app to an external drive, the footer said how much was free on the Mac rather than on that drive. It now reads the drive the app goes to; every drive the build writes to is still checked. No game rebuild needed for this.

## 0.46.0 (2026-11-18)

- **Theatre: ten improvements for the sofa** (Converter 0.20.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): L and R filter the games (All, Favourites, Recently played, each genre) and ZL and ZR switch the theme; the trailer's volume and mute are on the right stick; A says Continue for a game played before, with favourites and recent games first; every theme shows its controller buttons at the foot; a change of game fades art, trailer and sound together; a game's genre, players, size and build status appear once the focus rests on it; a screensaver after 5 minutes alone; Theatre reopens on the theme, filter and game it was left on (and Settings › Open on can start in it); the game's colour tints every theme; and TV Edges insets the picture for a TV that crops it. No game rebuild needed for this.

## 0.45.8 (2026-11-18)

- **Theatre's Trailer theme, Browse and Watch** (Converter 0.19.7, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the trailer plays across the top with the game and a strip of every game on a dark panel under it; left alone for 6 seconds (or ↓) the panel fades and the trailer fills the screen. Sound is low while browsing and full while watching, S mutes it. No game rebuild needed for this.

## 0.45.7 (2026-11-18)

- **Theatre: a Trailer test theme** (Converter 0.19.6, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Cinema's layout with the game in focus's trailer playing full screen behind it, from 5 seconds in, with sound. An experiment to see how video feels on Theatre. No game rebuild needed for this.

## 0.45.6 (2026-11-18)

- **Game page polish** (Converter 0.19.5, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Media row fades at an edge with more beyond it and shows arrows on hover, the pitch and More details line up, no repeated "Drive offline" under the title, one separator in the store line, a smaller Trailer label, a fainter glow behind the box, a glass tab switch and the hint bar's line on the page's edges. No game rebuild needed for this.

## 0.45.5 (2026-11-18)

- **Game page: swipe through Media, header art down to the line** (Converter 0.19.4, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a two-finger swipe moves along every trailer and screenshot in the Media row, and the game's wide art at the top of the page now reaches the line above Media. No game rebuild needed for this.

## 0.45.4 (2026-11-17)

- **A frame rate you set for a game stays as you set it on battery** (Converter 0.19.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): with Settings › Launching › Battery preset on battery (on by default), a Play while the Mac is unplugged took the Battery preset for that run, and that lowered every one of its rows, a frame rate saved for the game included. Ocarina of Time played at 30 fps and 75 % render scale today for that reason. The preset now leaves alone any option saved for the game and only lowers the ones left on the game's default, and the note while the game starts names what it changed for the run. No game rebuild needed for this.

## 0.45.3 (2026-11-17)

- **A cheat can no longer crash a game by writing into the wrong object** (engine patch 0038, [docs/cheats.md](docs/cheats.md#pointer-guard)): a pointer-chain cheat that runs before the game has set up what it looks for (at boot, on a title screen, while a save or a quick-save slot loads) could land its store on a pointer the game then follows. Blazing Chrome's "P1 Lives unlimited" did that when a quick-save slot restarted the game: it wrote the high half of 5.0 over a heap pointer and the game crashed with signal 11. The engine now refuses a write that would turn a pointer into something that is not one, logs the pointer it kept, and retries the cheat every pass, so it takes effect as soon as the game is ready. `DM_CHEATS_POINTER_GUARD=0` turns the check off. Games need a rebuild for this.
## 0.45.2 (2026-11-17)

- **Cheats in each game's folder as Markdown** (Converter 0.19.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): every cheat NXForge loads or downloads is kept in `cheats/<build ID>.md` beside the game's `media` folder, with the on/off switches, and a hand-edited file is read back. The engine's own copy is kept in step. No game rebuild needed for this.

## 0.45.1 (2026-11-17)

- **Theatre's Shelf theme becomes Gallery** (Converter 0.19.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): three covers on a quiet ivory wall beside the game's name, a fine bronze outline on the one in focus, icon cards for games with no cover, and the main button and hints saying Play or the step a game needs (Build, Choose Keys…). No game rebuild needed for this.

## 0.45.0 (2026-11-17)

- **Theatre, a full-screen front end for a TV** (Converter 0.19.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): replaces Couch Mode with three themes, Carousel (a 3D ring of your game cases), Cinema (hero art with rows by genre) and Shelf (cases on a sunlit shelf whose wall takes each game's colour), moves to the TV and goes full screen, offers itself when a TV is plugged in with a controller connected, and is driven by the controller. No game rebuild needed for this.

## 0.44.1 (2026-11-17)

- **Discover shows only your games and replaces the Library** (Converter 0.18.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): All games and each genre list only the games in your games folder (genres from their store pages, Other for the rest); the Library page is removed, with its Owned and Built, filters, status under each cover and search now in Discover. No game rebuild needed for this.

## 0.44.0 (2026-11-16)

- **Full screen keeps a ProMotion screen at 120 Hz** (layer patch screen-vrr): going full screen while a game runs switched the MacBook's built-in screen to a fixed 60 Hz (upstream's rule for its display link, which NXForge does not use in full screen), and there a frame a moment late waits a whole 16.7 ms refresh. Mario Kart World on an M4 Pro, the same race with full screen entered after launch: 79 % and 73 % of frames on time at the fixed 60 Hz against 98.9 % and 99.1 % at the screen's own 120 Hz, with the GPU at 9.2 ms a frame instead of 11.7. Tom's own sessions on 16 Nov (Mario Kart World 60-75 %, Ocarina of Time 73 %) had all switched. `DM_SCREEN_MATCH=1` switches as upstream does; a 144 Hz screen still goes to 120 Hz as before.
- **MetalFX only where it really enlarges the picture** (layer patch fx-min-scale): the spatial scaler runs where the picture is shown at least 1.4 times larger than the game renders it (`DM_FX_MIN_SCALE`), and a smaller enlargement takes the bilinear pass. Mario Kart World in full screen (2560x1440 → 3024x1701, 1.18x): the present's GPU time 0.81 → 0.24 ms; Ocarina of Time (1.32x) saves 0.8-1.2 ms. Games rendering 720p or 1080p keep MetalFX.
- **`nxforge perf`: how smoothly a game's last session ran** (`scripts/perf_check.py`, the MCP tool `nxforge_perf`, [docs/performance.md](docs/performance.md#a-sessions-check)): the share of frames on time from the game's log, GPU time, full screen and the screen's refresh mode, upscaler and footprint, the causes of lost frames the log shows, and with `--record` a history per game with a verdict (smooth, as usual, uneven, slower) against its last five sessions. Today's Mario Kart World drop would have read "full screen switched the screen to 60 Hz" at once.
- Games pick up the first two at their next build (an update rebuild is enough; the shader chain is unchanged). Tonight's Mario Kart World app already has the new player, and Ocarina of Time and Cuphead have `DM_SCREEN_MATCH=0` in their env.txt until they are rebuilt.

## 0.43.0 (2026-11-16)

- **Save manager** (Converter 0.18.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a Saves page for every game's save, a checked snapshot after every session that changed the save, a snapshot folder of your choice (another drive, a NAS, iCloud Drive) with a checked move of the existing ones, Undo Restore, and the Mac each snapshot came from. No game rebuild needed for this.

## 0.42.0 (2026-11-16)

- **Discover and square covers** (Converter 0.17.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a Discover tab browses Nintendo's European store by genre with Platform, Players, Library and Sort filters, a search, In library badges, a Wishlist kept on this Mac and a bar with Wishlist and View game; Home and the Library can show square shop art instead of boxes (Settings › Artwork › Square covers), with every game's square art fetched from the store. No game rebuild needed for this.

## 0.41.0 (2026-11-16)

- **Convert, Game Files and Builds to the mock-ups** (Converter 0.16.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Home / Library / Converter switch centred with the converter's pages as underlined tabs; Convert as one card with the game, where the app goes, Build options in one line and Ready to build with space and time beside one button; Game Files as a sortable table with a bar for the game in focus; Builds as a list with a large detail panel. No game rebuild needed for this.

## 0.40.0 (2026-11-16)

- **Build strip, Owned and Built, and a status under every cover** (Converter 0.15.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a running build shows along the foot of every page with its step, files, time left, percent, View Build and Stop; the Library has Owned and Built collections with counts; each cover says Ready on Mac, Building, Not built yet or Older engine. No game rebuild needed for this.

## 0.39.4 (2026-11-16)

- **Settings scrolls** (Converter 0.14.5, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the front end's Settings panel was taller than the window and could not scroll, so its later sections were out of reach. It now fits the window, with its title, a Find a setting field, section jumps and Done pinned at the top and the folder buttons pinned at the foot. No game rebuild needed for this.

## 0.39.3 (2026-11-16)

- **Game page to the Blaster Master Zero 2 mock-up** (Converter 0.14.4, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the store's facts under the game's name, Media across the page with Official media and Your captures beside its title, the store's pitch with More details opening About, a larger box and clickable hints. No game rebuild needed for this.

## 0.39.2 (2026-11-16)

- **Nintendo Life art** (Converter 0.14.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): wide art comes from each game's Nintendo Life page first (Nintendo's store is the fallback) and is kept at one size, 2560 × 1280, for Home's full-window background and the game page's narrower banner; download-only games get an eShop box made from their square art on Nintendo Life in place of GameTDB's red stand-in. No game rebuild needed for this.

## 0.39.1 (2026-11-16)

- **Efficiency sweep** (Converter 0.14.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the app no longer reads and decodes its build records, play times and every built app's Info.plist again on each redraw of Home, the Library and Builds; build records are written in one piece. CI leaves out the engine's six macOS jobs for a change that cannot reach them (the converter, NXForge's own scripts, docs, changelogs; `scripts/ci_changes.py`), and NXForge's script tests run on Linux every time. `nxforge clean` and `nxforge disk` list worktrees once and size each build folder once; `layer.py` loses two duplicated checks. No game rebuild needed for this.
## 0.39.0 (2026-11-16)

- **The engine moves to the newest nxnative** (upstream `3ce43e2a`, 97 commits past the last pin `bee218d9`): upstream's fixes since 15 Nov come in, among them Ocarina of Time's movie player taking two pictures a frame (upstream #2456, so NXForge's early copy of it is dropped), held submissions that commit together while the GPU is busy (#2645), every command buffer naming the residency sets (#2715), MSL 3.2 for every shader, jump tables proved by dataflow (#2562), original Joy-Cons read wholly from their HID reports on the Mac (#2594), lazy clears taken by every pass (#2780), occlusion-query and sparse stand-in fixes, frame-step tuning (#2611), and new game profiles (DOOM 3, Burnout Paradise Remastered, Mega Man Legacy Collection, FINAL FANTASY V and VI, Overcooked, Xenoblade Chronicles X). NXForge's layer patches are rebased onto it: the thread patch keeps only a comment now that upstream signals wakes after the lock (#1466), and upstream's direct MetalFX screen write stays off so anti-aliasing, pixel art, filters and HDR highlights still follow the upscaler. The early upstream patches still open there (#2344 read marks, #2497, #2538 wide screen, #2532 render scale, #2621 Mario Kart World 1.8.0, #1662 microphone) are carried as before. Games need a full rebuild to pick up the new engine.
- **Pause warm names its residency** (layer patch fstep-settle): the 64-byte fill that keeps the GPU powered through a pause takes its command buffer from `cl_cb`, as upstream's residency check (#2715) now requires of every command buffer.

## 0.38.2 (2026-11-15)

- **Cheats easy to find** (Converter 0.14.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a game's page in the front end has a Cheats tile, and its ⋯ menu and the Library's game menu have Cheats…, opening Get Cheats and the cheat switches. A game not built yet finds its build from the version its files hold, so cheats can be fetched before the first build. No game rebuild needed for this.

## 0.38.1 (2026-11-15)

- **Sidebar graphics changes show while the game is paused** (Sidebar 0.7.1, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): CRT, HDR highlights, MetalFX, anti-aliasing, pixel art, picture size, frame interpolation and the presets changed in the paused sidebar now show at once: the game draws its paused picture again with each change, its sound and clock still stopped. A game gets the new sidebar when it is built again.

## 0.38.0 (2026-11-15)

- **Ideas from RetroReplay** (Converter 0.14.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): games that cannot play say why (Not built yet, Keys needed, Drive offline, Files missing) and Play becomes the fix; a Health page lists what needs a look with one repair each; NXForge's own data (time played, favourites, settings, build records, own covers) is backed up and checked once a day with Restore; button hints show the connected controller's own symbols, and a button held over from a game does nothing; the launch screen says when a start is taking longer and, when a game closes before its first picture, why (from its log) with Try Again; Home shows Your Week and a Random Pick; searches fold accents and rank better. `docs/ux.md` records the app's UX rules. No game rebuild needed for this.

## 0.37.4 (2026-11-15)

- **Each built game's media and details in its folder** (Converter 0.13.4, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a `media` folder beside the app holds the covers, wide art, icon, store screenshots, trailer pictures and an added manual, with `media/game.md` (YAML front matter plus a readable page) listing the game's title ID, versions, build, play settings, store details and trailer links. Kept in step with the artwork, and read back on a Mac that has none. Settings › Artwork turns it off. No game rebuild needed for this.

## 0.37.3 (2026-11-15)

- **"Remove build cache" removes the build folders** (Converter 0.13.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): after a build, the game folder kept `<id>_build` (its logs and a provisional profile), `<id>_survey` and the app's `.app.key`. Now only the game files and the app stay; the build logs move to `~/Library/Logs/NXForge/<title ID>`. No game rebuild needed for this.

## 0.37.2 (2026-11-15)

- **Cleared builds no longer show as ready** (Converter 0.13.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Home said "3 ready" with every build deleted, from app paths the saved library list still held. No game rebuild needed for this.

## 0.37.1 (2026-11-15)

- **The engine checkout follows main again after a release branch is done** (Converter 0.13.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a checkout left on `release-0.31.0` said "Up to date" at 0.30.2+2 with 0.37.0 released, and games were built with that engine. No game rebuild needed for this.

## 0.37.0 (2026-11-15)

- **The engine moves to the newest nxnative** (upstream `bee218d9`, 110 commits past the last pin `ce38664`): upstream's own fixes since 11 Nov come in, among them data bundles for game files, a faster per-object host build, render targets that other passes have drawn over released after 3 s, Switch 2 stick deadzones and MetalFX writing the screen directly. NXForge's layer patches are rebased onto it; #2622 and #2625, which NXForge carried early, are upstream now and their patches are gone. **The shader chain changes (`6aafe4305c7e`), so every game needs one full rebuild.** Measured on Super Mario Odyssey 1.4.1 (M4 Pro, 120 s with the same save, against the 0.27-era app installed before): memory footprint 3,251 MB against 3,837 MB, GPU memory 2,162 MB against 2,652 MB, and 60 fps held to the end of the run, where the old app fell to 26 to 34 ms frames in its last 40 s. Lower input lag (0.36.1) and the Mac's heat and Low Power Mode (0.36.3) are carried onto the new pin (layer patch 0036 and layer files).
- **Memory setting** (layer patch 0027): Automatic, or 8 to 32 GB, says how much of the Mac a game plans for (its residency budget, the eviction point and the texture caches); lower it when other apps need memory while you play (`DM_MEMORY_GB`). From EmmanueleC's swordboiMacNative fork (MIT).
- **Lossy render targets, off by default** (layer patch 0028): Metal's lossy compression for standalone render targets on Apple8 and later GPUs, for measuring (`DM_NVN_RT_LOSSY=1`). From swordboiMacNative.
- **Game Mode app form, opt-in** (layer patch 0029): packing with `DM_APP_GAME_MODE=1` makes an app that asks macOS for Game Mode and hands its process to the game. Off by default, because upstream found Game Mode lowers the GPU clock (#349). From swordboiMacNative.
- **Microphone** (layer patch 0030, upstream PR #1662 by lukpierri): Settings › General › Microphone lets a game hear the Mac's microphone; in Ocarina of Time you can play the ocarina into it. macOS asks first. Off by default (`DM_MIC`).
- **Ocarina of Time detail switches for a slower GPU** (layer patches 0031, 0032): Grass and ground cover (off saves about 3.5 ms of GPU a frame and about 85 MB), Model detail (Lower or Lowest: simpler models nearer the camera, 1 to 3 ms in the busiest scenes) and Shadow range (2 or 1 cascades) in Settings › Graphics › Detail. All at full quality by default. By Brad Norman, from the TVPort fork (MIT).
- **Mouse camera** (layer patch 0033): Settings › General › Mouse camera; hold the right mouse button over the game and move the mouse to turn the camera, with a speed setting. Off by default (`DM_MOUSE_CAMERA`).
- **Library keeps the game** (Sidebar 0.7.0, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): the sidebar's Library button pauses the game and keeps it while NXForge's library is in front, so Resume picks up where you left off; a switch on the General page turns it back into a quit. The idea is from nx-hub.
- Not taken, and why: the render-target memory release (upstream has its own now), TVPort's resolution-scale memory budget and memory relief (they sit on TVPort's own engine-wide resolution scale and render-target ledger, which upstream does not have), and the nxbridge streaming host (a separate program, not an engine change).

## 0.36.5 (2026-11-15)

- **Box art from a link** (Converter 0.12.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a game's menu has **Change Box Art**, with the front or back cover from a picture file or from a picture's web address, and a shop's picture of a whole case is cut down to its printed cover (the see-through margin and the plastic rim go). No game rebuild needed.

## 0.36.4 (2026-11-15)

- **A game's page laid out like Tom's mock-up** (Converter 0.12.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a smaller box with View box under it, the key art as a banner to the right of the title, Media (the store's trailer and screenshots or your own captures) and About (the store's pitch and facts) side by side, and Save, Playtime and Build at the foot. No game rebuild needed.

## 0.36.3 (2026-11-15)

- **The Mac's heat, Low Power Mode and power source reach the game** (engine layer, `dm/host/nxforge/front_mac_power.inc`): the host asked the front end for the thermal state and Low Power Mode, and on the Mac nothing answered, so every log said `thermal -1` and the frame step tried 60 fps again in Low Power Mode, where macOS holds the clocks down and the try can only fail. The Mac front end now answers both, logs every change with its time, and says at the start whether the Mac runs on its battery (`front end: thermal state 0, Low Power Mode off, running on mains`), so a slow session can be told from a slow build. The 30 fps cap at a serious thermal state was measured on iPhones only and stays off on the Mac (`DM_THERMAL_CAP=1` turns it on). Checked on Nintendo Switch Sports Resort (M4 Pro, macOS 27.2). A game has it after its next rebuild.
- **Frame times of a release from the installed games** (`scripts/perf_release.py run --app`, [docs/performance.md](docs/performance.md)): the per-release frame-time table needed a game's build folder, which a build cleans up, so no release since 0.8.0 was measured. `--app <Game>.app` measures an installed game as Play starts it, with `--host` the release's own host on the app's files; an app built with another shader chain is skipped with a line that says so, and the player's save is never touched. First row: [docs/perf/0.36.3.tsv](docs/perf/0.36.3.tsv).
- Measured and left alone ([BACKLOG.md](BACKLOG.md)): the long frames at a scene or save load are the kernel wiring the new textures' memory, about 0.5 ms per MB, behind a fade; and the small per-frame costs noted in the 0.13.0 review do not show in a profile of Ocarina of Time (no host function over 0.8% of a core).

## 0.36.2 (2026-11-15)

- **A game's box, pictures, trailers and manual, full screen, in the Mac app** (Converter 0.12.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a box viewer to turn the 3D case any way and zoom in; the case now has a real Switch case's measurements (105 × 170 × 10.5 mm) with the cover inside see-through plastic, clear for Switch and red for Switch 2; screenshots open in an in-app gallery (arrows, swipe, zoom) instead of Preview; the game's trailer comes first in the gallery and plays in the app (YouTube's embedded player with its ad requests blocked); and a PDF manual beside the game, or added to it, opens in a full-screen reader. No game rebuild needed.

## 0.36.1 (2026-11-14)

- **Lower input lag on the Mac** (engine layer, `dm/gfx/nvn/nxforge/low_lag.h`; on by default, **Lower input lag** in the settings window's Advanced tab, `DM_LOW_LAG=0`): a frame was on screen 60 ms (fullscreen) to 80 ms (window) after the game presented it, though the game held 60. Two queues were in the way: the display link's lead of about 50 ms in a window, and a queue of drawables that stays full once the game has run a frame ahead of the screen. While a game has frame time to spare (GPU and CPU each under 0.55 of a frame, 180 frames in a row on time), presents now skip the display link in a window as they already did in fullscreen, and a full queue is emptied by dropping one present. A game at the edge of its frame keeps the display link, whose queue is what keeps its frames even; three late frames send a game back to it. Measured on an M4 Pro (120 Hz screen, macOS 27.2) in Nintendo Switch Sports Resort's title scene: fullscreen 57 to 61 ms → 30 to 36 ms, window 80 ms → 42 to 52 ms, every frame still 16.7 ms apart. Not yet tried on a game with a frame step and "Hold frames when late" on (Ocarina of Time, Mario Kart World: their apps are on an older shader chain), nor on an external screen. Vulkan and OpenGL games are unchanged. A game gets it when it is next built or repacked. Details: `docs/reference/frame-rate.md` in the engine tree, "A frame is on screen 60 to 80 ms after the game presents it".

## 0.36.0 (2026-11-14)

- **Cheats and mods from the Mac app, and five things around a play session** (Converter 0.12.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a game's page gains a Cheats card (a switch per cheat, and Get Cheats, which fetches the codes for this game and build from two public collections when you ask) and a Mods card (drop a folder or an archive, a switch and a load order per mod, a warning when two mods replace the same file, and a GameBanana browser that downloads, checks and installs). The app rests behind a running game so the game has the memory, shows a recap with playtime and peak memory when the game quits, and Settings has a controller test and a list of what NXForge keeps on the Mac. The ideas come from a survey of nxnative forks and front ends on 2026-11-14 (README, Acknowledgements). No game rebuild needed for these.

- **Stick deadzones** (layer patch 0027): Left and Right stick deadzone in a game's settings (General › Controls) and in Play options, for a stick that drifts: off, or 5 to 30 percent of the travel, with the rest rescaled so a full push still reads full (`DM_STICK_DEADZONE_L`, `DM_STICK_DEADZONE_R`). By v0lumehi, from widmonstertony's fork; forwarded upstream as nxnative PR #2101. A game has it after its next rebuild.
- **A Pro Controller's gyro no longer drifts** (layer patch 0028): the raw gyro learns its zero from a second at rest, so a game that aims by motion keeps still (Ocarina of Time's camera turning slowly left). By EmmanueleC, from the swordboiMacNative fork. A game has it after its next rebuild.

## 0.35.7 (2026-11-14)

- **A game on an external drive starts sooner and uses less memory** (Converter 0.11.7, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Metal maps a pipeline archive that is on the Mac's internal disk, and reads one on any other volume into the game's memory, whole, for the whole run. Measured on an M4 Pro (macOS 27.2): Mario Kart World's 496 MB archive adds 512 MB to the footprint from the Games drive and 16 MB from the internal disk; Ocarina of Time's 4.4 GB archive adds 4.4 GB and took 7.6 and 10.8 s to open at its last two starts. A disk image in APFS on the external drive is read whole too, so the drive's format is not the cause. Play in the Mac app now copies the game's archive folder to `~/Library/Caches/NXForge/pso` once per build of the game and starts the game with `DM_PSO_BUNDLE` on the copy. A setting, on (Settings › Launching › Keep shaders on this Mac); not done when it would leave under 10 GB free. A game opened from the Finder starts as before. No game rebuild needed.

## 0.35.6 (2026-11-14)

- **Store details and screenshots on a game's page in the Mac app** (Converter 0.11.6, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): an About section with the publisher's description and the store's facts, and a "From the store" row of the official screenshots, from the game's Nintendo UK store page, kept on the Mac; Settings › Artwork turns it off. No game rebuild needed.

## 0.35.5 (2026-11-14)

- **Wide game art from Nintendo's store in the Mac app** (Converter 0.11.5, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): each game's banner from its Nintendo UK store page fills the top of its page and of Home, found by title ID and kept on the Mac; Settings › Artwork turns it off. No game rebuild needed.

## 0.35.4 (2026-11-14)

- **Covers no longer hold up a scroll in the Mac app** (Converter 0.11.4, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the shelf and the grid draw a smaller copy of each cover, read off the main thread, and a cover's colour is kept between starts. Measured on an M4 Pro: a cover cost about 4 ms of the main thread at its first draw (a new grid row of seven about 30 ms, several refreshes at 120 Hz) and now costs none; 40 covers hold 72 MB instead of 167 MB. No game rebuild needed.

## 0.35.3 (2026-11-14)

- **Choose your prod.keys once, in Settings** (Converter 0.11.3, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Mac app saves one keys file and every build, rebuild and `nxforge build` uses it, with its status shown in Settings and a prod.keys found in the usual places offered. A build asks only when none is saved or it is missing. No game rebuild needed.

## 0.35.2 (2026-11-14)

- **A new look for Home in the Mac app** (Converter 0.11.2, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the focused game's key art fills the top of Home behind a cleaner headline, and the shelf is a "Your games" row with names under the covers. No game rebuild needed.

## 0.35.1 (2026-11-14)

- **A new look for a game's page in the Mac app** (Converter 0.11.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the game's newest screenshot (or its blurred cover) fills the top of the page behind the box and a larger title, the preset it starts with sits under Play, screenshots are a row of three large shots, and Save, Playtime and Build are three columns under a divider. No game rebuild needed.

## 0.35.0 (2026-11-14)

- **NXForge Sidebar 0.6.0: four improvements to the in-game sidebar** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): it glows in the game's own colour with the game's icon and name at the top, like the app's 0.33.0 design; hold P, a controller's top face button or the eye button to peek at the game at full size; the app's Battery, Balanced and Quality presets on the Graphics page; and "Put it all back" on the General page undoes this session's changes.
- **Restart game takes the saved launch choices again** (`dm/mac/launcher.c`): a frame rate or render scale changed since the game started (a sidebar preset, or the app's Play options) now applies after Restart game, as after quitting and opening the game. What the launch environment or an env file set stays.
- Games pick up the new sidebar when they are rebuilt (or their player swapped in).
## 0.34.1 (2026-11-14)

- **Quick-save slots** (Sidebar 0.5.1, [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): three slots per game on the sidebar's General page and in a new **Save Slots** menu. **⌘1–⌘3** save the game's save into a slot in a moment, even while the game is writing; **⌥⌘1–⌥⌘3** (pressed twice) load one: the game restarts from that save, and the save it replaces is kept as a save snapshot ("Before a restore") that the Builds page can put back. A slot holds the game's own save as the game last saved it, not the exact moment on screen. Needs a game rebuild (new launcher and player).

## 0.34.0 (2026-11-14)

- **Ten improvements to the Mac app** (Converter 0.11.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Favourites, marks on covers when a game needs a look, screenshots on a game's page, What's New from the app's own notes, controller repeat and Settings from a pad, Reduce Motion and Reduce Transparency, and a lighter stage on big displays.
- **Sidebar 0.5.0** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): **Quit to Library** from the in-game sidebar; the game window **shows with its first frame**, so NXForge's launch screen leads straight into the game; and **Play from NXForge checks the cloud save** without the settings window (new layer patch `front-end-save-check`).
- The sidebar and player changes reach a game when it is rebuilt. The app changes need no rebuild.

## 0.33.0 (2026-11-14)

- **A design pass over the Mac app** (Converter 0.10.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the stage is lit by the art of the game in focus, covers look like cases and lean towards the pointer, Home's shelf and the 3D case reflect in the floor, covers drawn for games without box art use the icon as artwork, the top bar and the panels are real glass, and starting a game shows its case turning in its own light. The converter's pages take the same look. App only: no game rebuild.

## 0.32.1 (2026-11-14)

- **One look for the whole Mac app** (Converter 0.9.1, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)). The converter's pages now sit on the library's stage under the same top bar: no sidebar, no separate header or toolbar, the same titles, buttons and cards. The converter's Library page is named Game Files, and the app is always dark.
- Fixed: the app could quit when Game Files opened on the game it showed last time.
- No game rebuild needed.

## 0.32.0 (2026-11-14)

- **The Mac app is now NXForge, with a library front end** (Converter 0.9.0, [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)). It opens on your games as box covers (front and back art from GameTDB, a 3D case you can turn on each game's page) and **Play goes straight into the game**: the game's own settings window stays closed, and its options are now per-game **Play options** in NXForge, with Battery, Balanced and Quality presets and "Play once". Works from a controller; a button takes it full screen. The converter is the Converter tab, unchanged. `NXForge Converter.app` is replaced by `NXForge.app` on update. App only: no game rebuild.

## 0.31.1 (2026-11-14)

- **NXForge Converter 0.8.0: a rebuild from scratch, a preview of every step, and what a rebuild costs on the Older engine badge** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)). A normal rebuild keeps reusing every step whose inputs are unchanged; Rebuild from Scratch empties the game's build folder first.
- **`--plan` says more** (`scripts/build_ipa_from_nsp.py`, the converter's Preview build): the Mac app is listed as redone whenever a step before it is (it was among the maybes, so the time was a range), a shader step that runs again says whether the translation chain changed, and with `--progress json` the plan is also a `plan` event of rows.
- No game rebuild needed.

## 0.31.0 (2026-11-14)

- **NXForge Converter 0.7.0: ten changes to its look and feel** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the build's progress and time left on the sidebar, Storage as a sortable table with a card for every drive plugged in, Storage deletes that can be undone for 20 seconds, delete buttons that name the size, VoiceOver names for icon buttons and covers, a cover size slider and console sections in the Library, banners instead of alerts for background work, recent games on Convert, a Dock menu with recently played games, and the window opening where it was. Converter only: no game rebuild.

## 0.30.2 (2026-11-14)

- **NXForge Converter 0.6.2: the Delete button shows on delete questions again** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)). In dark mode the converter's red Delete, Move to Trash and Stop buttons could vanish (only Cancel showed); they are now normal buttons and the question carries the caution icon. No game rebuilds needed.

## 0.30.1 (2026-11-14)

- **Aspect ratio in the settings window: 16:9, 16:10 or Auto** (Graphics › Resolution › Aspect ratio), for the games whose build can render another shape: Ocarina of Time (`DM_SCREEN_WIDE`), Breath of the Wild and Animal Crossing: New Horizons (`DM_SCREEN_ASPECT`). **Auto**, the default, matches the main screen below a MacBook's notch, so a MacBook's 16:10 screen is filled in full screen instead of showing bars above and below; a 16:9 monitor keeps 16:9 and an ultrawide one still gets the wide picture. Ocarina at 16:10 renders 2304x1440 with a little less at the sides (upstream #2538 only took screens wider than 16:9); Breath of the Wild and Animal Crossing render 1920x1200 with more above and below. The game's window opens in the picture's shape. Other games keep 16:9: their builds have no screen-shape patches.
- **A Switch 2 game built from a NUP with its base game and an update gets its icon** (Ocarina of Time). The NUP keeps the icon on the base game, and only the update is packed, so the app came out with a blank icon; an update-only NUP (Mario Kart World) was not affected. The update now takes the base game's icon when it carries none. Takes a rebuild of the game app (no shader rebuild; the unpacked game files are reused).
- **Three more open upstream pull requests taken early** (each a patch, dropped once nxnative lands it):
  - [#2622](https://github.com/seedds/nxnative/pull/2622): a 60-picture movie holds the frame step at 60, so a 30 fps cap no longer plays Ocarina of Time's movies at half speed.
  - [#2625](https://github.com/seedds/nxnative/pull/2625): a run that ends during its pipeline prewarm keeps what it compiled. The prewarm writes its archive every minute (doubling up to 16 minutes, `DM_PSO_ARCH_WARM_FLUSH_MS`), and quitting gives the archive's write up to 8 s more (`DM_EXIT_ARCH_MS`), so Ocarina's next run takes those pipelines from the archive instead of compiling them again.
  - [#2621](https://github.com/seedds/nxnative/pull/2621): Mario Kart World 1.8.0's build row is registered, and an update packed with its own shader tables is no longer reported red.
- Takes a rebuild of the game app for Ocarina (no shader rebuild).

## 0.30.0 (2026-11-13)

- **Up to nxnative `ce38664`** (59 commits past 0.28's engine `637f3fa`). For Ocarina of Time: streamed area transitions no longer thrash the finalized-texture table (frames of 100-490 ms, GitHub issue #2213); compute dispatches run in parallel between the game's own barriers instead of one at a time (PR #2250); residency changes are queued, so the submit thread no longer waits on another thread's 10-25 ms commit (PR #2379); large depth textures are zeroed by copies, which ended about half the save loads on an M3 Pro (PR #2306); pipeline prediction runs once per submission's first new miss (issue #2438); the visibility ring covers every submission in flight; a flush period's archive write no longer overlaps the pipeline compiles, which Metal crashed on; a staged shader's files stay until their batch has committed. Also: tessellation without a Metal tessellator, cube maps read by handle, M1/M2 compute kernels above 384 threads, the prewarm lists built into Mac apps (PR #2353), cloud-save fixes, Mario Golf: Super Rush and Trails in the Sky 2nd Chapter on the Mac. Shader chain `ad5985867476`: **every game's shaders rebuild once.**
- **NXForge's GPU memory guard is ported onto upstream's queued residency changes**: at Metal's working set a commit's removals still go through and its additions wait in the queue.
- **Open upstream pull requests taken early for Ocarina of Time** (each a patch, dropped once nxnative lands it):
  - [#2344](https://github.com/seedds/nxnative/pull/2344), revised: read marks are aged only once they cover a quarter of Metal's working set (the first form slowed a Kokiri walk on a 16 GB Mac); it replaces 0.28.2's copy and is ported onto upstream's typed read marks.
  - [#2497](https://github.com/seedds/nxnative/pull/2497): a full model heap no longer crashes the model rebuild (`DM_HEAP_RETRY`, on by default).
  - [#2456](https://github.com/seedds/nxnative/pull/2456): the movie player takes up to two pictures a frame, so movies no longer fall behind their sound.
  - [#2538](https://github.com/seedds/nxnative/pull/2538): **Wide screen** fills a Mac screen wider than 16:9 (the settings window's Game › Wide screen, Match screen by default; `DM_SCREEN_WIDE`). 2D UI art is stretched on very wide screens.
  - [#2532](https://github.com/seedds/nxnative/pull/2532): **Render scale** above the Switch 2's resolution: 1.333 draws the 3D views at 2560x1440 docked, 2.0 at a native 3840x2160 output.
- Takes a full rebuild of each game app, shaders included.

## 0.29.1 (2026-11-12)

- **Frame interpolation no longer slows a game down in full screen.** On a variable-refresh screen in full screen, macOS showed each present one refresh late and the display link then skipped a tick. With an in-between picture on every refresh, the link called back about 80 times a second instead of 120, so Donkey Kong Country Returns HD was paced at 40 fps and ran in slow motion (it was smooth at 60 in a window). Interpolation now counts the link's callbacks. After a second at 30 to 100 a second, it turns itself off at that window size and the game's frames go up every other refresh, which holds 60 there. A new window size tries again. Takes a rebuild of the game app (no shader rebuild).

## 0.29.0 (2026-11-12)

- **Pixel art: crisp, even pixels for 2D games** (`DM_PIXEL_ART`; the settings window's **Graphics › Pixel art** and the sidebar's **Graphics › Pixel art**, per game). Auto (the default) turns it on by itself once a game's picture shows a steady pixel grid for about a second; Off, **Sharp pixels** and **Smooth edges** choose it by hand.
  - While it is on, the picture is scaled with sharp bilinear (every pixel the same size, only the seams blended) instead of the plain stretch, and MetalFX, FXAA, frame interpolation and HDR highlights wait (each keeps its setting and comes back when pixel art is off): they blur outlines, wobble flat sprites or shift the palette.
  - **The art's own pixel grid.** 2D games draw their art small (320x180, 400x240) and enlarge it into their 720p or 1080p picture themselves, sometimes unevenly (400 into 1280 is blocks of 3 and 4). The player now finds that grid from where the colour changes in the picture (scales of 2 to 16, uneven ones and art with a border included) and takes the art back to it before scaling, so every art pixel comes out the same size. Pixel-perfect picture size then counts the art's pixels (a 180-row game fills 1800 rows of a 1898-row MacBook screen at 10x, instead of 1440 at 2x of 720p), and the CRT filter's auto line size is one art row. A scene with no grid (a menu drawn at full resolution) is drawn as it is, sharply scaled. `DM_PIXEL_GRID=<width>x<height>` fixes the size for a game the finder misses, `off` turns the finder off.
  - **Smooth edges** enlarges the art with MMPX (McGuire and Gagiu, 2021; MIT licence) at 2x, and 4x where an art pixel spans 6 screen pixels or more, before the sharp scaling: diagonals and curves get stepped corners in the art's own colours instead of square blocks.
  - New test `t_pixel_art` (the grid finder on made-up counts, text in a narrow band and two misaligned layers among them; on the GPU: a 6x and a 3.2x enlargement found and shown even at exactly 2x, MMPX keeping the art's colours, auto turning on).
- **MetalFX no longer runs on a Pixel-perfect picture size**, which it rescaled after the whole-number enlargement and rounded the pixels' corners.
- The offscreen present (screenshots, recordings) had room for 24 floats of constants but wrote 28 (EDR's); its buffer is now 44, as the window's.
- **A change to NXForge's own player files alone now rebuilds the game's player.** The converter reused the last Mac host when only files in `dm/host/nxforge` or `dm/gfx/nvn/nxforge` had changed (its list of the host's source folders was nxnative's), and the host Makefiles did not watch the headers there; both now include them.
- **NXForge Sidebar 0.4.0** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): the Pixel art row.
- Takes a rebuild of the game app (no shader rebuild: the shader chain is unchanged).

## 0.28.3 (2026-11-12)

- **Frame interpolation no longer crashes a game as it goes full screen.** Donkey Kong Country Returns HD with interpolation on crashed in Metal's driver (or hung the GPU) a few seconds after start, as its window went full screen. Two things went wrong there. The display link fell silent during the switch, and its rescue (the player drawing frames itself for 3 s) ended on the frame it started, because interpolation's 120 Hz link counted as a new mode. And macOS ran display-link callbacks for the window change from another thread, which then drew in-between pictures. The rescue now holds, in-between pictures are drawn only on the display link's own thread, and they pause for a second after the window changes size (the game's own frames are shown meanwhile). New test `t_frame_interp`. Takes a rebuild of the game app (no shader rebuild).

## 0.28.2 (2026-11-12)

- **Ocarina of Time no longer slows to about 10 fps after a while in Hyrule Field.** Once the game's GPU memory reaches about half of Metal's working set (about 9 GB on a 24 GB M4 Pro), macOS's GPU driver frees memory at every command buffer and the frame rate collapses; other apps' memory does not matter. The GPU memory guard now lets go of what has idled from 80% of that level (`DM_NVN_GUARD_SOFT_MB`, `DM_NVN_RES_BALLAST`; [docs/reference/memory.md](docs/reference/memory.md)), and the player names a slow game from 92%.
- **Upstream PR [#2344](https://github.com/seedds/nxnative/pull/2344) taken early** (patch 0014): a texture's read mark no longer outlives its area, so area loads late in a session no longer freeze in runs of 200-670 ms frames. Dropped once nxnative lands it.
- **NXForge Sidebar 0.3.3** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): a warning when GPU memory is nearly full and the game is slow.
- Takes a rebuild of the game app (no shader rebuild: the shader chain is unchanged).

## 0.28.1 (2026-11-12)

- **A new settings window for every Mac game.** A header shows the game's icon, name and version over its artwork (the app's `Resources/dm/banner.jpg` or `.png` when it has one, otherwise its icon, enlarged and blurred). Under it are three tabs, with the settings in boxes side by side: **General** (Game, Controls with rumble strength and cutoff, Cloud saves), **Graphics** (Resolution, Frame rate, HDR) and **Advanced** (Pipelines and Display, with Reset to tested defaults). Notes under the settings are shorter, the window remembers its tab, and "Show this window at launch" is now a "Show at launch" checkbox beside Quit and Play. **Play** still checks the cloud save first, as in 0.28.0. The settings themselves and their saved choices are unchanged. Takes a rebuild of the game app.

## 0.28.0 (2026-11-12)

- **Up to nxnative `637f3fa`** (63 commits past 0.27's engine `f75ac06`). Among them: Mario Kart World no longer drops to about 40 fps on a fast Mac (the frame step raises its hold only when the frames also miss it on average, and never past the game's own largest step), and 1.8.0 gets the host's frame step; movies decode on a thread of their own and AV1 with 4 dav1d threads, so Ocarina of Time's title movie no longer repeats pictures at 60 fps; a texture written while it is drawn re-reads only the images written (Ocarina's castle town); the Mac shader build finishes shaders in worker processes, using every core; conditional rendering is evaluated for every game; cloud saves ask which save to keep when both changed; Nintendo Switch Sports Resort, Diablo II: Resurrected, Diablo III and PRAGMATA ported. Shader chain `75e7e527f49c`: every game's shaders are translated again once.
- **Upstream moved its texture tables into `nvn_owner.m`**, so NXForge's GPU memory guard (idle sharing entries, spare textures, the by-kind memory line) and the `texstat` diagnostic now read them through the owner's calls; the unretained `tex_mtl` return is dropped in favour of upstream's.
- **Upstream now decodes movies on a thread of its own and runs dav1d with frame threads**, so NXForge's own dav1d threading is gone. Carried over onto the new decoder: the AV1 movie clock (late pictures skipped when the game runs slower than the movie), Mario Kart World's late "free" signal after a race, and the refused-packet count.
- The Mac launcher moves the save into the game folder before its settings window, so upstream's new cloud-save check compares the save the game will use.
- Kept over upstream: NXForge's batch-by-batch pipeline archive (`pso_offline.py`), now also carrying the pipelines metal-tt cannot compile over to the device; the M1 shader switches; Mario Kart World's `fps_hold off`.

## 0.27.4 (2026-11-12)

- **120 fps frame interpolation, for every Switch game on the Mac** (`DM_PRESENT_INTERP`, experimental, off by default). On a 120 Hz screen each 60 fps frame gets an in-between picture made from the game's last two frames (a block motion search on a quarter-size picture, about 4 ms of GPU time on an M4 Pro at 1440p), and the real frame follows on the next refresh, about 8 ms later. Off, On or Auto (on only where the screen runs at 120 Hz or more), per game. Measured on Super Mario Odyssey: 120 pictures a second with the game at 59.5 fps; fast edges and the HUD can wobble.
- **The game's settings window has the sidebar's picture options.** HDR highlights and its brightness boost, 120 fps frame interpolation (Basic settings) and anti-aliasing (Advanced settings) can now be chosen before a game starts, in every Mac game built with this release, and on the converter's game page. The window and the sidebar keep one choice: a change in either shows in the other and in `NXForge settings.txt`. Only `env.txt` or the launch environment fixes these settings now; the window's own choices no longer grey out the sidebar, and Restart game keeps a change made in the sidebar (upscaling too, which before went back to the window's choice).
- **NXForge Sidebar 0.3.2** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)).

## 0.27.3 (2026-11-11)

- **Full screen hides the title bar.** macOS's full screen shows the menu bar and the window's title bar again whenever the pointer is at the top of the screen, and the green button that enters it is up there, so after a click the title bar stayed over the game (Ocarina of Time on a MacBook Pro). The game window now asks macOS to hide the menu bar and the Dock in full screen, so the title bar no longer comes back; ⌃⌘F, the sidebar's Full screen row and ⌘Q leave or quit as before. `DM_FULLSCREEN_MENU_BAR=1` keeps macOS's own behaviour. Takes a rebuild of the game app.
- **No more dip to 20 or 30 fps after a pause or a window switch.** After every pause (the sidebar, the window losing focus), full screen switch or covered window, the frame step took the few late frames that follow for the scene's cost and held 3 vsyncs: about a second at 20 and then 30 fps in a scene that held 60 before and after (Ocarina of Time on an M4 Pro: 12 pauses and 4 full screen switches in a 15-minute session). A frame shown for 133 ms or more is now a stall, and the player also names a return to focus or a change of the window's size itself; that frame and the 30 after it no longer count toward a longer hold. A scene that really is heavier still steps down, half a second later. Takes a rebuild of the game app. Headed upstream.
- **No fast-forward after a pause.** The quarter second the game "fell behind" during a pause was paid back at double speed on the first frames after it. The time of a pause or a window change is now dropped. Hitches in play (a load) are paid back as before.
- **The GPU is kept awake through a pause** (`DM_NVN_PAUSE_WARM`, Mac, `0` turns it off): while the game shows no frames, a 64-byte fill twice a second for up to 2 minutes. After pauses of 2 s or more the first frame back blocked for 126 to 178 ms and took two to four times its GPU time, which looks like the GPU powering down; whether this removes it is not measured yet (a headless run does not show the block).
- **NXForge Sidebar 0.3.1** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)).

## 0.27.2 (2026-11-11)

- **A sensible time left while the pipeline archive builds.** `pso_offline.py` counts its base batches (1000 render pipelines, about a minute each) and its compute groups (16 compute pipelines, several at a time) as one list, and the build's ETA took a minute for every entry: Ocarina of Time's 34 batches and 258 compute groups showed "About 4 h 35 min left" for a step of about an hour. The two are now separate steps, "compiling the batches" and "compiling the compute pipelines", each with its own count and ETA.
- **Mac shaders' time is recorded again.** A stage whose summary counted reused pieces ("Metal libraries: 9,807 reused, 33,041 compiled") was taken for a reused stage, so `stage_times.json` never held the Mac shader stage's time; only a stage reused as a whole is left out now. "check v131072 files" is recorded as "check files", like the other stages without their version.
- **NXForge Converter 0.6.1** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the step tiles tick a Switch 2 game's steps, and the time left counts the Mac shader stage of earlier builds.

## 0.27.1 (2026-11-11)

- **Up to nxnative `f75ac06`** (3 commits past 0.26's engine `084f5aa`): a game's Mac shaders are compiled for the Mac host's minimum macOS, so one chain version gives the same result on every Mac; a storage takeover finds its candidates by pool cell instead of walking the whole sharing table (faster in scenes that share tens of thousands of textures); The Binding of Isaac: Rebirth ported. Shader chain `af80d3d704f4`: every game's shaders are translated again on its next build.
- NXForge's idle eviction of sharing entries now goes through upstream's `alias_del`, so the new per-cell index stays in step.

## 0.27.0 (2026-11-11)

- **DLC in a `DLC` subfolder is built in.** A game folder's subfolder named `DLC` or `DLCs`, in any letter case, is now read for the game's DLC (`.nsp`, `.xci`, `.nsz`, `.xcz`), so a library that keeps DLC apart (`Cadence of Hyrule/DLC/…`) no longer has to move it beside the base game. Only DLC is taken from that folder: a base game or update there is named in the log and left out. A Switch 2 dump's `dlc/` folder is now found in any letter case on a case-sensitive drive too.
- **NXForge Converter 0.6.0** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the Convert page's file check, the Library and the build history count a `DLC` subfolder's files as the game's DLC.

## 0.26.0 (2026-11-11)

- **Up to nxnative `084f5aa`** (40 commits past 0.25's engine `c4ffb9d`). Among them: Switch 2 games draw their full docked picture (graphics scale tier 0 in both modes; Ocarina of Time 2560x1440 docked); Metroid Prime 4: Beyond, Ori and the Blind Forest and Ori and the Will of the Wisps play on the Mac; textures that dynamic resolution resizes reuse recycled heaps (Mario Kart World); unused border corrections are compiled out of pipelines (Ocarina of Time GPU about 0.4 ms lower); an argument block whose only change is its uniform slots is patched instead of encoded again; GPU writes into storage-uploaded textures stay on the GPU (no CPU readbacks); a pipeline base the archives lack is remembered for the run; Switch 2 controllers join with a button press; short sleeps poll. Shader chain `3e887b940f3a`: every game's shaders are translated again on its next build.
- **Upstream now patches uniform-only argument blocks itself** (nxnative adaff735), so NXForge's own uniform-only table copy (`DM_NVN_CB_FAST`, `DM_NVN_CB_CHECK`) is gone. Upstream's graphics-scale change (tier 0 docked) replaces NXForge's copy of it.
- Carried over by hand: compute pipelines built at program creation are still taken at a dispatch's first use (now under upstream's border-correction keys); the DLSS size log; the pool heap; `obj_is_tex`. Upstream PR #1615 (the GPU memory guard measures the residency set) is still carried as a patch until nxnative merges it.

## 0.25.0 (2026-11-10)

- **Up to nxnative `c4ffb9d`** (47 commits past 0.22's engine `d9cd9de`). Among them: the Mac host builds at -O2 (Donkey Kong Bananza's heaviest close-ups 55.6 to 58.6 fps); fullscreen on a ProMotion screen holds 60 fps; Red Dead Redemption plays on the Mac, at 60 fps; TUNIC at 60 fps; Hades II renders up to 3840x2160 and registers its update 1.0.141667; Ocarina of Time's terrain tiles, castle town wall and cliff no longer vanish or show the wrong surface, its prewarm list has more task and mesh pipelines, and its title movie's network runs as the host's own Metal kernels; Star Fox's sRGB picture and its 7-10 s frames at scene changes fixed; Drag x Drive no longer crashes as a Joy-Con 2 joins; building no longer needs .NET (the shader translator is a native executable). Shader chain `758c28e99807`: every game's shaders are translated again on its next build.
- **Upstream now drains retired pool buffers between submissions itself** (nxnative #1392), so NXForge's own version of that fix (the guard timer's drain) is gone.
- **Fullscreen still runs without the display link** (NXForge's ProMotion fix): upstream's own fix for the same problem (#1967: switch the screen to a fixed 60 Hz mode, or a 120 Hz link) applies only with `DM_PRESENT_LATENCY` set, to compare.
- Fixed in the carry-over: NXForge's quick skip for draws that sample no attachment now still records a depth write, so upstream's new depth-feedback rule (end the pass before a later draw samples that depth) works.
- The packing, Metal, shader-tool, player, games and docs patches were carried over by hand; upstream PR #1615 (the GPU memory guard measures the residency set) is still carried as a patch until nxnative merges it.

## 0.24.1 (2026-11-09)

- **`nxforge build --rebuild <app>` with a relative path puts the new app where the old one was.** The path was handed to the build as it was typed, and the build runs in the engine's `tree/`, so `--rebuild "SUPER MARIO ODYSSEY.app"` from the game folder backed the old app up and then wrote the new one into `tree/`. `--rebuild`, `--out` and `--keys` are now taken from the folder the command runs in.

## 0.24.0 (2026-11-09)

- **HDR highlights on HDR and XDR screens, for every game.** A new Graphics row in the sidebar, **HDR highlights** (off by default), with a **Brightness boost** slider (50 % by default). The window then presents in extended linear sRGB (16-bit float), and an inverse tone map lifts the brightest parts of the picture (above about 60 % linear: sun, sky, lava, specular glints, explosions) toward the screen's EDR headroom, capped at 4x SDR white; everything below stays as the game drew it (white HUD text is lifted with the highlights). Every present filter keeps working; captures and recordings stay SDR. `DM_PRESENT_EDR=on|off` and `DM_PRESENT_EDR_STRENGTH=0..100` set it from the environment, and the settings file takes `hdr_highlights` and `hdr_strength`. It is a highlight boost, not true HDR: the games render SDR, so the extra range comes from the tone map. Works without a rebuild of the game data; the host comes with the game's next build.
- **NXForge Sidebar 0.3.0** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): the HDR highlights rows.
- Super Mario Odyssey 1.4.1 (build B424BE150A8E7D78) has tested higher-resolution cheats: 1440p (2560x1440 internal, 60 fps, GPU about 5 ms a frame on an M4 Pro) and full-screen 16:10 at 2304x1440 (59.7 fps). 1800p and 4K hang before the first frame, even with the game's graphics heaps raised. The codes are kept with the game's other cheats, not in this repository.

## 0.23.2 (2026-11-09)

- **Mario Kart World no longer drops to 30 fps for seconds after a few slow frames.** Its profile now sets `fps_hold off`. With the hold on, three frames a little over budget (19 to 21 ms) raised the hold to 2 or 3 vsyncs (30 or 20 fps), and the tries back to 60 failed for seconds: a 27-minute session on an M4 Pro played at 30 or 20 fps for about 40 s in 16 stretches, once 11 s on end. With the hold off, a 66-minute session had no 5-second stretch under 47 fps apart from moments the window was covered; a slow frame is now a single hitch, and the game keeps its speed. Takes effect on the game's next build; until then, **Hold frames when late** off in the launcher's Performance section does the same.
- Not the drive: a game played from a fast external exFAT drive reads its RomFS at 0.2 ms a 64 KB read and 2.3 GB/s for large reads (Mario Kart World on a USB4 NVMe drive), and nothing in the logs waits on it. The hitches left are the submit thread blocked for 30 to 80 ms, more as the session goes on and the Mac swaps: close large apps (local AI models, virtual machines) before a long session.

## 0.23.1 (2026-11-09)

- **Ocarina of Time is no longer stopped by a false "GPU memory is nearly full".** The memory guard measured the larger of the residency set and Metal's `currentAllocatedSize`, and the device's figure counts every no-copy buffer whole, even where several (large-pool lookup chunks, pool-table segments, sparse-run buffers) lie over the same game pages. Eleven minutes into a session on a 24 GB M4 Pro it read 17,582 of 18,186 MB and stopped the game, while the residency set held 6,734 MB and the game's footprint was about 11.5 GB. The guard now measures the residency set after its next commit, with pending removals taken off, as upstream does in its open pull request [#1615](https://github.com/seedds/nxnative/pull/1615) (new patch `0011-upstream-pr-1615`, dropped once nxnative lands it). `DM_NVN_GUARD_DEVICE=1` in `env.txt` brings the old measure back. Takes effect on a game's next build.

## 0.23.0 (2026-11-09)

- **A game on an exFAT (or FAT, HFS+) drive keeps its save on the Mac again.** Since 0.14 the save goes beside the app (`Saves/save`), but the host's save transaction clones the save folder and swaps it in on commit, which only APFS can do. On Mario Kart World built to an exFAT USB drive the save mounted read-only, the game's save manager spun on a full core, and the game never got past its first screen, so the controller looked dead. The launcher now asks the game folder's drive whether it can clone and swap folders; when it can't, the save stays in `~/Library/Application Support/nxnative/<title ID>/save` (screenshots and recordings still go beside the game), and a save an older build left beside the app is copied back once, without the `._` files macOS writes on such drives. Takes effect on a game's next build.
- **NXForge Converter 0.5.2** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): save snapshots look for the save where the launcher now puts it.

## 0.22.0 (2026-11-09)

- **Up to nxnative `d9cd9de`** (51 commits past 0.20's engine `028a263`). Among them: Switch 2 controllers over Bluetooth on the Mac (Joy-Con 2 and Pro Controller 2, off by default: `DM_SW2=1` or the settings window), with rumble and the Joy-Con 2 mouse sensor; Ocarina of Time's mist no longer flickers, its foliage, shadows and enemies keep their pipelines in the archive, the mesh-shader fix for its models' lighting, dynamic resolution that climbs to full size, and a pipeline archive with an index per file and compaction by size tier; OCTOPATH TRAVELER and Hyrule Warriors: Age of Calamity at 60 fps; Super Mario Odyssey's sampler cache; Sparking! ZERO's first load; exclusive accesses get ordering; `--icon` for the NSP script; folders with brackets in their names no longer hide files from the tools; a program's DLC are numbered from the application's title ID (Metal Gear Solid Peace Walker). Shader chain `9109b4de8f3e`: every game's shaders are translated again on its next build.
- **NXForge's pipeline archive overrides are gone:** nxnative's own compaction (by size tier, at 8 files) and flushing replace NXForge's 24-file limit, 5-minute flush spacing and flush at exit.
- **The pool-mirroring heap (`DM_NVN_POOL_HEAP`) is off by default.** nxnative now places render targets in heaps of their own and recycles them (`rh_texture`), and found that a heap mirroring the whole pool corrupts the picture under dynamic resolution. `DM_NVN_POOL_HEAP=1` turns it back on.
- **NXForge Converter 0.5.1** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a Switch 2 dump folder is read in seconds instead of minutes (Mario Kart World's on an exFAT drive: over five minutes before), with its size measured in the background; when Get Upstream Now can't switch, the Updates page names every clashing patch, not only the last one.
- **A dump folder on an exFAT drive packs in minutes, not an hour** (new patch `0010-fast-listings`). There a stat or an open by name costs 5-12 ms in a large folder, and Mario Kart World's dump (411,696 files, 107,232 of them in `romfs/Tex`) was walked four times a stat per file before its RomFS image was written: over 10 minutes a walk. `romfs_image` now lists each folder with its files' metadata in one call (`getattrlistbulk` on macOS: 17 s a walk; the identities match `os.stat`, so existing images are still reused), `build_ipa_from_nsp.py`'s `tree_size` uses the same listing, and packing reads small files ahead on 16 threads (12 ms a file one at a time, 2.3 ms on 16 threads). Packing Mario Kart World's 24 GB now takes 3.5 min. Packing also leaves out the `._<name>` files macOS writes beside every file on an exFAT, FAT or SMB drive (140,640 in that dump, which the image's format check refused) and `.DS_Store`.
- **`scripts/source_info.py` sizes a dump in one walk**, with `getattrlistbulk` on macOS (each folder's sizes come with its listing, no `stat` per file), and `NXF_SOURCE_SIZES=0` leaves the sizes out (-1) for a quick read.
- **`scripts/layer.py export` no longer writes a patch twice.** A commit that touched only NXForge's own files was exported again as a copy of the newest patch touching the same paths.

## 0.21.0 (2026-11-09)

- **NXForge Converter 0.5.0** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): Get Upstream Now on the Updates page takes upstream nxnative's newest commits on your Mac before NXForge releases them, when every NXForge patch still applies, and runs the host unit tests on them; Back to the release undoes it.
- **`scripts/layer.py local [REF]` and `local --off`**, which the button runs: `tree/` is assembled on a newer nxnative commit without changing `layer/` (kept in `.git/nxforge-local-engine`), or nothing changes and the clashing patches are named. `export` refuses while it is on, and a new pin ends it.

## 0.20.1 (2026-11-08)

- **NXForge Converter 0.4.1** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): no more false "0.0 GB free" for a game on a network share or an output folder on an exFAT drive, and each drive a build writes to is checked for its own share.
- **Games on a network share build again.** The Converter builds them in a folder on a local drive, since Gatekeeper kills tools compiled on an SMB share; with `--work-dir`, `build_ipa_from_nsp.py` now puts a game's `<title ID>_survey/` beside the build folder too, so nothing is written to the game folder.

## 0.20.0 (2026-11-08)

- **Up to nxnative `028a263`** (4 commits past 0.19's engine `c78d737`): cloud saves can ask which copy to keep when both changed (nxnative #1785, `DM_SAVE_SYNC_CHOICE`), Minecraft Dungeons II runs at 60 or 120 fps, Luigi's Mansion 3 holds 60 fps, and a README pointer to nxnative's Discussions. Only the packing patch needed a hand (a test file both sides added to). No shader chain change, so no game's shaders are translated again.
- **`scripts/layer.py continue [--skip]`:** after fixing a patch that stopped an update, this finishes it and applies the patches after it. Before, `git -C tree am --continue` finished only the stopped patch, and `layer.py export` then dropped the rest; export now refuses until they are applied.

## 0.19.0 (2026-11-08)

The engine-and-layer release: nxnative's engine is no longer merged into NXForge commit by commit. NXForge pins an untouched nxnative commit and keeps its own changes as a layer on top ([UPSTREAM.md](UPSTREAM.md#engine-and-layer-from-0190)).

- **The engine is pinned, not merged.** `layer/ENGINE` names the nxnative commit (now `c78d737`, nxnative's `main` of 2026-11-08). NXForge's changes to nxnative's files are nine patches by theme in `layer/patches/` (player, host threads, video, Metal, shader tools, packing, dev tools, game profiles, docs), and the files NXForge adds are in `layer/files/`. `python3 scripts/layer.py assemble` puts them together in `tree/`, where builds run; the Converter and the `nxforge` command line do it for you before a build.
- **Taking nxnative's changes is one step:** `scripts/layer.py update` moves the pin to nxnative's newest `main` and carries the patches over; `scripts/layer.py try` first shows which patches would need a hand.
- **Up to nxnative `c78d737`** (14 commits past 0.18's engine), with nxnative's own versions of two things NXForge carried copies of: the mesh-shader prewarm fix (nxnative #1368) and the pipeline archive compaction (NXForge keeps its higher file limit, 24, its 5-minute flush spacing and the flush at exit). Shader chain `98747cde2289`: every game's shaders are translated again on its next build.
- **NXForge Converter 0.4.0** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): works with the new layout.
- The repository's root is now NXForge's own: the Converter (`app/`), its scripts and tests, its docs and changelogs. nxnative's README, docs and tools are in `tree/` once assembled, and on [nxnative's GitHub](https://github.com/seedds/nxnative).

## 0.18.1 (2026-11-08)

- **NXForge Converter 0.3.1:** the sidebar's pages can be clicked again (0.3.0 left the list unable to select any page).

## 0.18.0 (2026-11-08)

- **NXForge Converter 0.3.0: one updater.** An Updates page for the engine, the converter and the in-game sidebar, each with its own Update button; the engine now updates to the newest release tag (and fetches before it updates, so it no longer says "Updated" while a newer release exists); a sheet at launch when something is newer, with an Update automatically switch; upstream nxnative commits not merged yet are shown for information; games on an older sidebar can be rebuilt in one go. [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md) has the details.

## 0.17.1 (2026-11-08)

- **NXForge Converter 0.2.1** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): the converter no longer hangs for 20 seconds or more at launch (the menu bar build progress is now a plain status item, shown only while a build runs).

## 0.17.0 (2026-11-08)

- **NXForge Sidebar 0.2.0** ([SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md)): pause while the sidebar is open, a save backup button, Full screen and Picture size (Fit, Stretch, Pixel-perfect), control swaps, mod load order, mute, recent captures, a frame-time graph, defaults for every game, cheat sections and search, and each game's settings in a plain text file (`NXForge settings.txt` in the game folder).
- **NXForge Converter 0.2.0** ([CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md)): a page per game (launch settings, playtime, whether a rebuild is worth it, the profile's notes, save import, export and Git backup, frame-rate history), the Library as covers with Continue Playing, keyboard and controller navigation and a couch mode, Go to Anything (⌘K), Build selected later (tonight, at a time or on power), Undo for tidying, offline-drive handling, menu bar progress, notification actions, an iPhone and iPad IPA build, and What's New with self-update.

## 0.16.0 (2026-11-07)

- **The sidebar has its own version.** The in-game Quick settings sidebar is now versioned and released on its own, starting at **NXForge Sidebar 0.1.0** (tag `sidebar-v0.1.0`), with its own [SIDEBAR_CHANGELOG.md](SIDEBAR_CHANGELOG.md). The sidebar shows its version under the button legend. NXForge's releases keep their `vX.Y.Z` tags; `scripts/release_check.py` and the `release` workflow handle both kinds (UPSTREAM.md, Versions).
- **The Converter has its own version.** The NXForge Converter app is versioned the same way, starting at **NXForge Converter 0.1.0** (tag `converter-v0.1.0`), with its own [CONVERTER_CHANGELOG.md](CONVERTER_CHANGELOG.md). It shows its version under the NXForge name in the sidebar, in About NXForge Converter (with the engine's release) and in Copy diagnostics and error summaries. The engine row and the app's build number still come from the `v*` tags only.

## 0.15.0 (2026-11-07)

The thin-fork release: NXForge is now the Converter plus a Mac player layer on nxnative's engine ([UPSTREAM.md](UPSTREAM.md#engine-and-layer-from-0190)). Merges nxnative's `main` up to `bd979ce` (19 commits since `d777f0a` and the picks). The shader chain changes (`4f4abb1e5355`), so every NVN game's shaders rebuild once.

**From upstream `main`**
- Pikmin 4 and DRAGON BALL Sparking! ZERO play at 60 fps, and up to 120 on the Mac (Unreal's fixed frame rate). DRAGON BALL's encrypted IoStore containers split their shaders.
- The controller applet's player prompt: a game that asks for more players than have joined waits for them behind a prompt (on the keyboard, Return or J is done and Escape or K closes it).
- Every package's title ID and version come from its content metas, not its file name.
- WaitSynchronization keeps the objects it waits on, Ori and the Will of the Wisps finds copied programs' keys, Ocarina of Time's foliage no longer flashes, and counter reports take their time from Metal's paired CPU sample.
- Landed versions of pull requests NXForge carried early replace NXForge's copies: the shared pixel-shader body (#1520) and the shader-code pools left out of the residency set (#1484, `mtl_addr_known`).

**Thin fork**
- The in-game sidebar's glue, its controller navigation, control remapping and the present filters live in NXForge's own files (`dm/host/nxforge/`, `dm/gfx/nvn/nxforge/`), which nxnative's files include at one line each. `front_mac.m` differs from nxnative's by 159 lines instead of 468.
- NXForge's own red lines have a table of their own (`NXF_RED_ONCE`), so upstream's `RED_ONCE` keys keep their numbers and no merge renumbers them again.
- Kept until upstream lands them: the open upstream pull requests NXForge already carries, and NXForge's fixes headed upstream. Four of those are ready as single commits on nxnative's `main` (`contrib/vp9-late-free`, `contrib/gpu-watchdog`, `contrib/dirty-page-pool-bounds`, `contrib/c1-tables-stable-bytes`).
- Kept on top of upstream's content-meta scan: a cartridge with several applications (Belmont's Curse and its Art Gallery) still packs the largest program.
- README and UPSTREAM.md describe NXForge as the Converter plus a Mac player, and UPSTREAM.md has the thin-fork merge rules.

## 0.14.0 (2026-11-07)

Merges nxnative's `main` up to `5636e7a7` (20 commits since `04df08d`), mostly Ocarina of Time fixes. The shader chain changes, so every NVN game's shaders rebuild once.

**From upstream `main`**
- Ocarina of Time: the ground no longer opens in holes after walking (#1604: an uncompressed texture is taken from its storage unless the GPU wrote that storage, not its pool; this replaces NXForge's range tracking from #1390), the dotted rows across fog and light are gone (an HMMA outside a chain no longer overwrites a chain's accumulator, #1537), and the game no longer crashes at the first note of the ocarina (#1527).
- Translator fixes: I2F / F2F directed rounding (#1411), half-pair swizzles and HSETP2 .FTZ (#1410), Ampere IADD3 / PLOP3 / POPC / FLO / LEA (#1329), ATOMS.INC / DEC / CAS (#1413), large-turn MUFU.SIN / COS (#1234). The LDSM subgroup barriers are upstream's landed version (#1376), which replaces NXForge's.
- Landed versions of pull requests 0.13.0 carried: the pool table notes (#1489) and bound render targets kept across submissions (#1502). A GPU whose access macOS revoked stops the game (#1332); NXForge keeps its own alert, which quits as ⌘Q does.
- A damaged `.zs` file in a NUP or dump stops the build (#1530), Sonic Superstars plays on the Mac, and a jump table's bound is the compare its branch acts on (#1515).

Then merges `main` up to `d777f0a` (35 more commits). The shader chain changes again (`34c912566064`).

**From upstream `main`, second merge**
- Ocarina of Time: the foliage mesh pipelines build again (mesh shaders get the outputs their pixel shaders read, #1590, #1628), Kokiri Forest loses its white blotches (#1575), command allocators no longer grow to 36-80 MB each (#1556), the dynamic-resolution depth buffer no longer keeps 15-16 sizes alive (#1557), terrain tile maps the CPU rewrites are read again (#1558), and a prewarm seed list for a first start (#1493, #1488; replaces the open pull request copy 0.13.0 carried).
- Compute pipelines in the pipeline archives as upstream landed them (#1307), in place of #1522. NXForge's compute prefetch at program creation and its incremental archive batches stay.
- Shared-memory byte stores are one Metal store (#1503 as landed). A texture ID with no texture drops its cached view (GPU page faults, #1607). GPU copies into write-protected pool pages are kept (#1591).
- Controllers: press a button to join (`DM_PAD_PRESS_TO_JOIN`, #1596), identical pads each get a player (#1595), HID pads wait for GameController (#859). NXForge's button remap stays.
- Tetris 99, Pokémon Friends, Trails in the Sky, Splatoon Raiders, Super Smash Bros. Ultimate, Super Mario 3D All-Stars and Hyrule Warriors: Age of Calamity fixes; a packer update keeps an intact NUP image (#1630).

**Mario Kart World** (open upstream pull requests)
- Free roam stays near 4 GB: `MapPhysicalMemory` past the 9 GB pool fails as on Horizon, so the game frees its own blocks (#1594, `mem_map_limit on`).
- Dynamic resolution works: timestamp reports take their segment's GPU time (#1229, `gpu_timestamps segment`), as on Donkey Kong Bananza.
- Indirect-count multi-draws are copied before the pass opens, so the scene passes are no longer split: GPU p50 13.65-14.1 to 13.0 ms on an M4 Pro (#1179).
- Texture samples overlap better on the GPU (#1230, `shader_border_emu 0`, `shader_nan_coord fmax`), measured on an M1 Pro.
- Not taken: #1350 (segment times without the GPU's idle gaps: written before upstream's in-buffer segment boundaries, and with them two reports in one command buffer read the same time), #1251 (cube-map prefilter split by output; written before the one-file shader libraries, its MSL copy does not fit them), #1292 (1.8.0 image slots; this Mac has the base game), the LAN and iOS work in progress (#1321, #1383).

**Converter: Library**
- A **Library** page lists every game under a games folder you choose (Library or Settings; for example a share at `/Volumes/Gaming/roms/switch`): folders of NSP / XCI / NSZ / XCZ files, Switch 2 `.nup` files and dump folders, in every folder below it. Each row has the game's name, console, base / update / DLC, title ID, size and whether it is built, and **Convert** makes it the game on Convert. Games whose files share a folder are listed one by one and moved into a folder of their own (a rename) before they build, since the build takes one game per folder. Folders with only an update or DLC, and DLC in a subfolder the build does not read, get a note.
- Made for slow network shares: names come from file names (nothing is opened), one listing per folder with a 20-second limit, a folder that does not answer is skipped, three in a row stop the scan (keeping what it found), and the list is kept between starts in `library.json`. `NXForgeConverter --library <folder> [<prod.keys>]` prints the same scan.
- Each game's own name, icon, publisher and version, read from its Control NCA with `prod.keys` (a few hundred KB per game: 31 games on a network share in about 3 s), kept between scans.
- Badges for games NXForge lists as playing, booting or broken, or has a profile for, and for built games (on the current or an older engine; apps are matched by title ID wherever they were built), with a filter: not built, plays, has a profile, built on an older engine, newer update than the build, needs attention.
- **Build selected**: tick games and they build one after another, after a free-space estimate per drive; a failed game is noted and the next starts, a stop or low disk ends the run, and a summary (and notification) follows.
- A folder holding a newer update than the one the app was built with says so. Update and DLC files in a subfolder move beside the game in one click, and the same game in two folders gets a note on each.
- The games folder is scanned again when its drive or share mounts, and when the Library opens on a list over a day old.

**Converter: Apple Human Interface Guidelines pass**
- Settings is its own window from the app menu (⌘,), laid out as a grouped form; a signing failure links to it.
- Mac-sized type: the window title names the page (the game on Convert), page titles and oversized buttons are gone, sidebar rows use the system size.
- Builds is a real list: arrow keys select, ⌘⌫ moves the app to the Trash, double-click opens it; the detail scrolls beside it in a resizable split.
- Page actions (Rebuild All, Scan Again, Run Checks, Measure Again, console filter, sort) and search live in the window toolbar; search is the standard field.
- Confirmations are sheets on the window; Trash, Stop, Quit and Clear buttons are red; a notice has just OK.
- One blue button per view, on Return (Build Mac app; Open app or Rebuild on Builds); Library's row Convert buttons are plain.
- Native empty states on Builds and Library; the window goes down to 820×580 and Convert's cards stack when narrow.
- View menu switches pages with ⌘1 to ⌘5; Help › NXForge Converter Help opens the README.
- Convert restyled after Tom's mockup: navy theme in Dark Mode, the app's name over the sidebar, a drawn dusk banner behind the page heading, numbered Source files and Mac app cards with a drop zone (Choose Game… / Choose Keys…), seven numbered step tiles in Build activity, and the log always below with All / Warnings / Errors tabs.
- Toolchain restyled the same way: a peaks banner, a green Liquid Glass Ready to build bar, the tool table grouped with icons and an ⓘ per tool, and an Engine card with glass Change location / Check for updates, the environment details, Advanced configuration, Copy environment and Copy diagnostics.
- Storage restyled too: a disk card with a used/free bar, Reclaimable space with Clean Up…, glass filter chips by type with counts, search and sort, and a selectable table with coloured type icons and badges, folder and … buttons, and Delete Selected….
- Convert has a Remove build folder after building switch (the same choice as Settings › After a build: Remove build cache).

**Small fixes and tweaks**
- `c1_full.tsv` and `cb_extent.tsv` keep their bytes when a full shader build finds the same rows, and a new one carries no clock time, so a rebuild that changes no shader changes no packed table (from devinhurry's fork, f6c3b82b).
- `nxforge status`: a running build shows from its script (`build_ipa_from_nsp.py --mac base.nsp ...`) instead of the Python framework's path, once instead of twice (the converter's `caffeinate` wrapper), and recorded builds whose app was deleted are counted on one line.
- `nxforge doctor [game folder]` also checks the optional tools the converter's Toolchain page lists (glslang, nsz, zbic) with the command that installs each; given a game folder, the ones that game needs count as required (as the converter decides it), and doctor exits 1 when a required tool is missing. The MCP tool takes `game_dir` too. `nxforge build` refuses up front, with the install command, when the game needs one that is missing, as the converter does, instead of stopping partway.
- CI: the tests and both lint workflows also run on pushes to a `release-*` branch (a newer push cancels the older run there), so a break on the day's release branch shows before its release pull request opens.
- Verified on NXForge (`docs/nxforge-games.tsv`, the converter's Builds page): Mario Kart World and The Legend of Zelda: Ocarina of Time, as played on this Mac on 2026-11-06 and 2026-11-07.
- The C lint ratchet is green again after the upstream merges: a texture without a pool no longer dereferences a null pool in the first-use log line (#1604), and two tests stop cleanly when a Metal lookup returns nothing.
- After the second upstream merge of the day: `t_present_rescue`'s 30 fps checks (#1555) run with `DM_PRESENT_LATENCY` set, the one case where NXForge keeps the display link in fullscreen, and the device-shared range table grows through a temporary pointer (C lint).
- `uepak.py` unpacks its cached image before `find_key`, so the Python lint passes with upstream #1646.

**From upstream `main`, 13:30 check (picked, not merged)**
- Ocarina of Time no longer faults on the GPU 15-45 minutes into play (#1644): a retired texture stays resident while any serial entry still draws with it. NXForge's shared-texture release (`alias_let_go`) follows the same rule.
- The NSP script's fallback tool folders come after the caller's `PATH` (#1475).
- Not taken yet: upstream's landed #1520 (readable-tile split, a new shader chain) and #1484 (pool residency for shader keys). NXForge already carries both as pull-request heads; the landed versions come with the next full merge.

**From upstream `main`, 13:45 check (picked)**
- A texture copy into an uncompressed alias of a compressed texture writes the compressed texture (#1617, Monster Jam Steel Titans 2's arena floor). Its red-line key is 159 here (156 is taken). `DM_NVN_BC_ALIAS=0` turns it off.
- The shader split reads legacy Unreal paks with encrypted indexes (#1646), and `--progress json` sends a game event before the shader stages (#1627).
- Not taken yet: the NSP script's title IDs from content metas (5c4dc18f) and its ShaderWatch test follow-up (0caa6f93), which conflict with NXForge's build script; they come with the next full merge.

**From upstream `main`, 15:45 check**
- Picked: the graphics and sanitizer test targets run from a checkout path with a space (12ddb1fb).
- Mario Kart World's blob shadows draw again (32335650, #1648, merged by hand): an image slot takes a view of the Metal type its shader declares, alongside NXForge's sRGB image views in `img_fit`. Its red-line key is 160 here (157 is taken).
- Left for the next full merge: the controller applet waits for players (24fe1e5a; meets NXForge's `front_mac.m`).

**From upstream pull requests (not yet on `main`)**
- Ocarina of Time's foliage no longer draws as flat white, blue and cream shapes for its first seconds (#1368): a task / mesh pipeline missing at its first draw is built there instead of the draw being left out until a background build finished (3.5 to 7 s each on an M4 Pro), and it is recorded in the prewarm list, so later starts build it during the prepare screen.

## 0.13.0 (2026-11-06)

A performance release. Merges nxnative's `main` up to `04df08d` (11 commits since `88c7e03`) and upstream pull requests that are still open, picked for build and run-time speed. The shader chain changes, so every NVN game's shaders rebuild once.

**From upstream `main`**
- Raw global memory lookups start from the entry they chose last (#1464): about 2 ms less GPU a frame in Ocarina of Time's Kokiri Forest.
- The HMMA title-movie network keeps its matrices in SIMD-group registers (#1456): 26.7 to 18.9 ms of compute a frame on an M4.
- A storage takeover asks the live texture objects in one lookup (#1439): Ocarina of Time's long frames in Kokiri Forest fall from 332 to 212.
- A shader build keeps finished shaders in `cas.db` and writes the image from there, so a build folder holds a few hundred files instead of tens of thousands. It needs more free disk at its peak, though: `cas.db` and the image it writes sit side by side, so a first Ocarina of Time build peaks at about 52 GB (24 GB extracted game, 13 GB `cas.db`, 11 GB image, about 4 GB pipeline archive). Leave that much free before a game's first 0.13.0 build.
- Minecraft Dungeons II and ŌKAMI HD play on the Mac.

**Build speed** (open upstream pull requests)
- Faster cold Metal shader builds (#1520): `metal` and `metallib` are launched directly, a fragment shader's body is compiled once instead of once per integer entry, and the fetch variant comes out of the same compile.
- Compute pipelines go into the bundled pipeline archive and load from it in about 0.3 ms instead of compiling at their first dispatch (#1522).
- The shader folder is `shader.noindex` (#1438), so Spotlight no longer indexes a shader build. An existing `shader/` folder is moved there on the next build, and the Mac app is packed again once.
- The shader split decompresses zstd in-process (#1463) and no longer hangs at 88 % on Ocarina of Time.

**Run-time speed** (open upstream pull requests)
- Ocarina of Time has a pipeline prewarm list (#1493), so a first start prepares its pipelines instead of showing a black title for minutes.
- Memory: pools that hold shader code are no longer made resident (#1484, 334 MB in Ocarina of Time); a pool's render targets share one placement heap (#1453); a pool table is rebuilt only where a change reaches it (#1489).
- Shared-memory byte stores use atomic AND and OR instead of a compare-and-swap loop (#1503).
- Submit thread: guest thread wakes after the lock is released (#1466), a cached texture class check (#1467), fewer feedback-snapshot lookups (#1469), argument tables copied when only uniform buffers changed (#1472), no retain per texture lookup (#1473).
- A long render pass starts on the GPU while it is still translated (#1468, `DM_NVN_PASS_SPLIT`, default 256 draws, `0` turns it off).
- Bound render targets stay alive across command submissions (#1502, a crash fix).
- NXForge: dirty-page tracking rejects an address outside every memory pool before it walks them (each file read and write fault walked up to about 5,000 pools in Mario Kart World), and an OpenGL partial clear reuses its depth / stencil state instead of making one each time.

**Fixes**
- `vk_shaders.py` closes its children's standard input, so a Vulkan game's shader build can no longer hang on a `spirv-cross` waiting for input (from xinerqu/ns2ios-shell).
- Mario Kart World no longer aborts after a race (0x1c286f): the VP9 player's first "free" signal, when its worker takes it after Start, now reads as a picture instead of an error.

**Kept in NXForge**
- The LDSM subgroup barriers stay, and now also fence the compute form of LDSM that upstream's HMMA rework lowers in `TensorPass`.
- NXForge's shared Metal library cache, its `posix_spawn` launches and its smaller translator runs stay. NXForge's own finish scheduler (0.11.0) gives way to upstream's batch pipeline, which translates the next batch while it finishes this one.

## 0.12.0 (2026-11-06)

Merges nxnative's `main` up to `88c7e03` (25 commits since `865cc35`, 2026-11-04 to 2026-11-06), resolved on the Ocarina of Time branch (`claude/project-thread-27ja4m`). That branch built and passed its tests on the Mac, then ran a 10-minute Kokiri Forest check. The notes below are what changes for NXForge.

**From upstream**
- **The Legend of Zelda: Ocarina of Time (Switch 2) is on upstream's `main`.** Upstream closed the bring-up pull requests NXForge had merged ahead of it (#1299, #1300, #1312, #1343, #1345, #1353, #1354, #1359, #1360, #1373, #1428, #1430, #1434) and landed its own versions. NXForge now takes those versions whole, translator, host and tests together, instead of keeping the pull-request copies. #1394, #1393 (`pool_skip_retired`) and #1368's mesh prewarm are dropped too, because upstream's new versions replace them. Measured against the 0.11.0-based app on the same save and route: median frame 22.0 ms (was 26.1), p95 23.8 ms (was 28.2), peak resident memory 10.1 GB (was 14.2), no crashes and no red lines.
- **Kirby Air Riders (Switch 2)** plays at 60 fps, and Mario Strikers: Battle League gets past its black screen after the loading text.
- A failed command buffer now names its game shaders (upstream's version of the hang names NXForge carried from an open pull request). Each audio renderer plays from its own PCM blocks. The Mac's alias region is the Switch's 64 GB. A 5:4 cutscene crop fills a 16:9 screen again (Galaxy 2).

**Kept in NXForge**
- NXForge keeps its own `dm/tools/romfs_image.py` (#1354 as NXForge merged it, which also accepts stamps written before the change). Upstream's landed version differs only in that check. The packer's bytes are part of the image stamp, so keeping NXForge's copy means no game's RomFS image is packed again; Ocarina of Time's is 26 GB.
- Upstream pull requests that are still open stay merged: #1414 (ATOMG.CAS), the LDSM barrier and the rest that `.github/upstream-watch.tsv` does not skip. NXForge's own GPU watchdog (`DM_NVN_GPU_WATCHDOG`) and the stop when macOS revokes GPU access are kept as well.
- The FXAA warnings move to `RED_ONCE` slots 156 and 157, because upstream took 153 and 154.
- The shader chain is now `053e94e1fda9`, so every NVN game's shaders rebuild once.

**Fixes**
- `shader_split.py`: a damaged NARC or NDSR pack is a red line, not a crash (found by the nightly fuzz job).

## 0.11.0 (2026-11-05)

Merges nxnative's `main` up to `975bb4c` (260 commits since `2716f78`, 2026-10-31 to 2026-11-04). The notes below are what changes for NXForge.

**From upstream**
- **Switch 2 games**: Donkey Kong Bananza, Splatoon Raiders, Fire Emblem Fortune's Weave, Pokémon Pokopia, Hyrule Warriors: Age of Imprisonment, Mario Kart World and Mario Tennis Fever play on the Mac. They are built from one `.nup` file or a dump folder, not from NSPs, and need no `prod.keys` (README › Switch 2 games). Switch 2 (Ampere) shaders translate natively, and textures untile in the Switch 2's order.
- **New game profiles** include Mario & Luigi: Brothership, Super Mario 3D All-Stars (one app of several programs), DAVE THE DIVER, Princess Peach: Showtime!, Skyward Sword HD, Super Mario RPG, SUPER ROBOT WARS Y, Castlevania: Belmont's Curse, TRIANGLE STRATEGY, Hollow Knight and DRAGON QUEST I & II HD-2D Remake.
- AV1 movies through dav1d where VideoToolbox has none; the Shift + arrow keys are the right stick; game file extensions in any letter case; merged packages (base game, update and DLC in one file); `LSSupportsGameMode` off, since macOS's Game Mode held the GPU at its lowest clock.
- Frame latency 2 now only on variable-refresh screens in fullscreen, and `DM_PRESENT_LATENCY` is clamped to 1 or 2 (all the display link takes).
- The tested Metal compiler is Xcode 27.2's (32023.922.4).
- Mario Kart World's sky panels are gone: task and mesh draws read their storage buffers from the right table (c0 0x670 / 0x770) instead of a dummy buffer.
- 120 fps for a profile with `fps_max 120` (Fire Emblem Fortune's Weave first).

**Games** (NXForge, ahead of upstream)
- **The Legend of Zelda: Ocarina of Time (Switch 2, `0400486024DEC000`) builds from its .nup and plays.** Upstream's open bring-up pull requests are merged ahead of upstream: #1299 (profile, title screen, Kokiri Forest), #1300, #1312, #1331, #1343, #1345, #1353, #1359 (the washed-out glow), #1360 (the GPU hang about 10 minutes in, combined by hand with #1299's pool table hints), #1368, #1376, #1377, #1379, and the Mac-side fixes #1304, #1305, #1308, #1320, #1332, #1354, #1355, #1356, #1373 and #1382. The alias region is 8 GB (an abort 5-15 minutes outdoors, from upstream f3ac5ead). 7 of its 42,854 shaders still do not translate (Ampere 0x3a9 ATOMG.CAS and 0x481).

**Automation**
- **`scripts/nxforge.py`, a command line for the converter's functions, and `scripts/nxforge_mcp.py`, the same as an MCP server** ([docs/automation.md](docs/automation.md)): status, builds and rebuilds (with `--plan`), background build jobs, engine updates, a tool check, a disk report, and a cleanup by category. `clean --safe` is the set an hourly job can run: idle Metal build folders, build folders' temporary files, the shared Metal cache trimmed to 12 GB, older app backups (the newest per game stays) and logs over 30 days old; it never touches game files, keys, apps outside `app-backups/` or saves, and waits while a build runs.
- **Watched games.** The nightly `upstream-check` workflow also lists upstream pull requests about the games in `.github/upstream-watch.tsv` (Ocarina of Time for now) that no NXForge branch holds yet, looking at their changes, since upstream lands pull requests as new commits. With issues turned off for the repository, the report is the run's summary; both jobs had failed every night on that.

**Kept in NXForge**
- Fullscreen still goes without the display link (the 30 fps fix); `DM_PRESENT_LATENCY=1|2` keeps the link there to compare.
- A controller's Home button still opens Quick settings. nxnative's new hold-Home-to-quit prompt is off unless `DM_HOME_QUIT=1`.
- A cartridge with several applications (Belmont's Curse and its Art Gallery) still packs the largest program, now by passing it to nx_extract's new `--app` (the old `--title <id>` option is gone).
- The FXAA warnings moved to `RED_ONCE` slots 153 and 154. The shader chain is now `907b404e076d`, so every NVN game's shaders rebuild once.

**Building**
- **Rebuilds redo only what changed.** After a shader fix, the pipeline archive compiles only the bases whose shaders changed, in a new group beside the groups it keeps, instead of every group a changed shader sits in. Ocarina of Time's 31 groups (30,515 bases) took 26 minutes after each translator fix; a fix that touches a few hundred shaders now takes one group.
- **The shared Metal cache holds a large game.** Its limit is now 12 GB (`DMSH_MTLCACHE_GB`, was 4), and a build never removes a library it used itself. Ocarina of Time's 7 GB of libraries pruned themselves at 4 GB, so the next translator change compiled 12,000 of them again.
- **`--plan`** (`--platform mac-app`) says which stages a build would reuse and which it would redo, with how long each took last time, and builds nothing. `pso_offline.py --check` and `pack_app.py --check` answer the same for the pipeline archive and the app.
- **Signing reads the game data once.** The Mac app's RomFS image, shader libraries and pipeline archive now sit in a signed resource bundle of their own (`Contents/PlugIns/GameData.bundle`, with links in `Contents/Resources` where they were). The build keeps it in `<id>_build/app/data` and clones it into each new app while its inputs are unchanged, so a rebuild signs a few MB instead of hashing the whole game. Measured on Ocarina of Time (35 GB, M4 Pro): signing the app went from 157 s to under a tenth of a second once the data bundle is signed, which costs the 150 s once, when the game data changes. A game of several programs keeps the old layout.
- **The shader step's end is shorter.** The translator runs in more, smaller groups that the workers take from one queue. Paired vertex shaders start as soon as their own pixel shaders are done, instead of waiting for every other shader, and the shaders to compile go before cache hits. The change is to `dmsh_build.py`, so the shader chain is now `d4f0ef1fcb82` and each NVN game's next build translates its shaders again (the Metal libraries come from the cache).
- **The converter keeps a build at full speed in the background.** The build runs at user-initiated priority (performance cores first), and the converter holds off App Nap and idle sleep until it ends.
- The build folder is excluded from Time Machine (`tmutil addexclusion`), since every build rewrites it from the game files.

**Converter**
- **Switch 2 games build from the app.** Choose a game's `.nup` file (or a folder holding one, or a dump folder) on Convert: no keys are asked for, and the converter lists the container's base game, updates and DLC, says whether NXForge has a profile for the game, and stops before the build when the game's code needs `zbic` and it is not installed. The disk check allows for a Switch 2 build's size (about twice the game plus 20 GB), and **Preview build** runs `--plan` on an engine that has it. The converter's own Python now installs `zbic`. The command line takes `--convert <game>.nup` without keys.
- **Failed builds say what went wrong and what to do next.** The Convert page names the cause (not enough disk space, a 32-bit game version, keys, game files, the Metal toolchain, Xcode, .NET, Python modules, a missing tool, memory, file access, the rewriter, shaders, signing) with the next step, a button to the page that fixes it, and **Copy error summary**: the diagnosis, the failed step, the Mac, Xcode and engine versions and the log's red lines, with key values, the keys file's path and the home folder taken out. `--convert` and `--rebuild` print the same line. After LumaNX's `Worker/diagnostics.py`.
- **Save snapshots** on the Builds page: a copy of the game's save (and its device save) checked file by file with SHA-256, kept beside it in `save-snapshots/`. Restore checks the snapshot again, keeps the current save as a snapshot, and swaps each save folder in with one rename (`renamex_np` `RENAME_SWAP`), so a save is never half restored; it refuses while the game is running. A rebuild and Restore this version make a snapshot first; the newest 10 automatic ones stay. After LumaNX's `Worker/recovery.py`.
- The failure explanations and save snapshots are two ideas from [LumaNX](https://github.com/Xc1Ym/LumaNX) (MIT), another nxnative front end, reimplemented in the converter.
- **One progress bar with the time left.** The build shows as a timeline: a piece per step, sized by how long it takes, with "About 23 min left" and when it should be done. The estimate comes from this game's last build (`<id>_build/logs/stage_times.json`), or other games' builds scaled by size, and the script's own rate for the step it is in. The Dock badge shows the minutes left. Every step and the log are behind Show details.
- **The pipeline archive shows its batches** (12 of 31) instead of one quiet 26 minute step, and any step that has been quiet for a minute says it is still working.
- **Disk space is watched during the build.** Below 12 GB free on a volume the build writes to, the window warns; below 3 GB it stops the build cleanly, so building again carries on from the steps that finished. The estimate before a build now counts a rebuild's second copy of the app and the shared Metal cache.
- **Long builds are harder to lose.** Quitting asks first, Stop says what is kept, closing the window lets the build carry on, and the Mac does not idle-sleep during a build.
- **Tools a game needs are required for that game**: zbic for Switch 2 games and code built with system 22 or later, nsz for compressed files, glslang for OpenGL games, each with an Install button on Convert. The converter's own Python now includes zbic.
- **Fix all** on Toolchain runs every fix in one Terminal window, and the checks run again when you come back. **Copy environment** gives the PATH, DOTNET_ROOT and command to run the build by hand.
- **Build reports**: each build keeps its step times and log (`<id>_build/logs/converter-<time>.log`), shown in Builds with the build's timeline.
- **Storage page**: every game's build cache, older app copies, apps and the shared shader cache, with sizes, free space per disk and Delete for what can be made again.
- **Log viewer**: All, Warnings and Errors filters, search, follow the newest line, and Open log file.
- A new app says that its first launch prepares shaders and is slow, until it has been opened once.

**Quick settings (in the game)**
- **Pages instead of fold-out sections.** Quick settings has six pages in tabs (Graphics, FPS, Capture, Mods, Cheats, Controls). L and R on a controller, or Tab and Shift-Tab on the keyboard, turn the page, and the last page shown is remembered per game.
- **A quick bar on every page**: Screenshot, Record, the FPS counter and the volume. The Sound section is gone; its slider lives here.
- **A button legend** at the bottom says what works on the selected item ("A Change · ◀▶ Adjust · B Close · L R Page"), in the controller's own button glyphs, or as keys while the keyboard drives it. Opened from a controller, the sidebar starts with the page's first item selected.
- **One "needs a restart" signal.** Anisotropic filtering, Record frame times and mods carry a Next launch tag, orange while the choice differs from the running game. The footer counts those changes and offers **Restart game** (pressed twice), which quits and starts the game again through the app's launcher.
- **Simpler Graphics page.** The filter is now just a CRT switch, with Strength and Line size shown only while it is on; the page is split into Look and Image quality. Sharpen, Pixel-perfect, CRT-Lottes and LCD Grid left Quick settings and the Graphics menu (a saved choice of one starts as off); `DM_PRESENT_FILTER` still reaches them. A dot marks each setting changed from its default, and Graphics and FPS have a Reset button. Record frame times moved under FPS › Advanced.

**From Mario Kart World's logs** (NXForge)
- **Starts no longer wait for the shader archive's compaction.** Every play session left 40-120 small pipeline archive files, so every start compacted the archive again, recompiling each base before the first frame: Mario Kart World waited 16-25 s at "Preparing shaders". The prepare step now takes the bases from the archive (0.5-0.9 s on an M4 Pro, measured), and the compaction's recapture runs after the first frame in parallel at utility QoS. While playing, the archive is written at most every 300 s instead of 10 s after every new pipeline, with a last write at exit, and it compacts past 24 files instead of 8 (`DM_PSO_ARCH_COMPACT=<n>`).
- **Long frames say where the time went.** Each `[longframe]` line adds the upload sub-steps (texture making, write protection, GPU deswizzle encoding, CPU route), submit wall / CPU / kernel / off-CPU time, residency commits, write-protection faults and `mprotect`, the present and drawable wait, the game's own fence waits and the acquire wait. Mario Kart World's first race frame (about 500 ms) is mostly residency commits of its 131 MB of new textures (100-210 ms), deswizzle encoding (80-150 ms) and the game waiting for the GPU (100-130 ms).
- **GPU memory by kind**: next to each memory line, the GPU allocation split into the game's pool buffers (its own pages, no copy), packaged textures, other host textures and the rest.
- **A full movie decoder queue is not an error.** `nn::codec` answers a packet with "not now" (3603) when 12 pictures wait for a buffer and the player sends it again, so it is logged once per decoder and counted at end of stream instead of as a red line. Mario Kart World's menu movie loses no packet (its streams end after exactly 300, 600, … pictures).
- The CPU texture uploads (storage not in a pool buffer) name their first few textures.

## 0.10.0 (2026-10-31)

Five ideas from [NX2Apple](https://github.com/LNPANDY/NX2Apple) (MIT), another nxnative front end; no upstream merge.

**Building**
- **A newer Metal compiler of the tested generation builds.** Xcode updates its Metal compiler on its own (27.1's 32023.921 to 27.2's 32023.922), and the exact match against `dmsh_chain.lock` stopped every NVN game's build at the shader step. A newer compiler of the same generation now builds with a note in the log; an older one, another generation or an unreadable version still stops unless `--allow-other-metal` is given. NX2Apple's patch 0034, by LNPANDY.

**In the game**
- **The pointer hides over the game** after 3 seconds without movement, in a window and in fullscreen, and comes back on the next movement, click or scroll. It stays while Quick settings is open or the pointer is outside the game. `DM_CURSOR_HIDE=<seconds>` changes the wait, `0` keeps the pointer. NX2Apple's patch 0032, by v0lumehi (upstream PR seedds/nxnative#755).
- **Record frame times** in Quick settings › Performance: from the next launch, each launch writes the host's per-frame timing rows to a new file in the game folder's `Frame times` (else `~/Library/Application Support/nxnative/<title ID>/frame-times`). `DM_FRAME_TIMES=1` or `0` does the same for one run.

**Converter**
- **Builds are "older" only when something they use changed.** A new engine commit marked every build older and queued it for Rebuild all, even when only notes or the converter changed. Now a build is older when a file its build reads changed since its commit: the host, graphics, tools, app shells, third-party code, the NSP script, the profile code or that game's own profile. A build on an older commit with nothing changed says "nothing it uses changed" instead.
- **Frame times on the Builds page**: a build's newest recording summed up (frames per second, median and 99th-percentile frame time, hitches over 50 ms, frames never shown), counted as `scripts/bench.py` counts.
- **Drop files on Convert**: a game folder, NSP / XCI / NSZ / XCZ files or `prod.keys`, in any mix, fill the Source files card.

## 0.9.0 (2026-10-31)

Merges nxnative's `main` up to `2716f78` (34 commits since `6d880d2`, 2026-10-30 and 2026-10-31). The notes below are what changes for NXForge.

**From upstream**
- **Cheats**: nxnative's cheat engine (`hle_cheats.c`) replaces NXForge's. It runs Atmosphère `.txt` cheat files with Atmosphère 1.12.1's opcodes, never writes over the rewriter's changes, keeps the switches beside the file (`<build ID>.enabled`), and starts every cheat off after a run that ended without a clean exit. The Mac window gets a Cheats menu and a Cheats panel (⇧⌘C) with sections, search, values and imports. `scripts/cheat_anchor.py` carries a cheat file across game updates.
- **New game profiles**: Metroid Prime Remastered, Hyrule Warriors: Definitive Edition, DRAGON QUEST III HD-2D Remake and Atelier Ryza.
- Rendering and host fixes: NVN attachment capacity and combined depth/stencil pairing, buffer offsets that guest ring allocators write, cube textures bound as 2D, Echoes of Wisdom's archive depth (and seven other profiles'), lock acquires made `ldaxr` by the rewriter (BotW ran a job twice), `hid::IsVibrationDeviceMounted`, `nv::GetGraphicsMemoryInfo` on SDK 10 and older, and AudioOut on the big host stack.
- Faster rewriter scans (in parallel), Unreal engine-region and console-variable rules in place of per-game rows, and the host's own Metal shaders compiled during the build instead of at run time.
- The NSP script takes `--work-dir` for the build folder.
- CI: clang-tidy for C and Objective-C, and coverage of the host, texture and tool tests, both as ratchets.

**Kept from NXForge on top**
- The Quick settings sidebar's Cheats section now lists the engine's rows, the same ones as the Cheats menu, with a switch each, Refresh, Open cheats folder and Restore saved cheats in safe mode. Cheats no longer save their switches in the app's preferences.
- The cheats folder is unchanged: `~/Library/Application Support/nxnative/<title ID>/cheats/`.
- NXForge's Markdown cheat files (`<build ID>.md`) are no longer read. `python3 dm/tools/cheats_md.py txt <file.md>` converts one into the `.txt` beside it ([docs/cheats.md](docs/cheats.md)). `DM_CHEATS_ON` now takes names separated by commas, as upstream's does; `all` is gone.
- The present filters, FXAA and Sharpen moved into upstream's `dm/gfx/msl/present.metal`, so they are compiled during the build like the rest of the host's shaders.
- `IsVibrationPermitted` still answers from the rumble setting before a controller connects.
- This changes the translation chain version, so each game's next build translates its shaders again.

**Sent upstream**
- Four fixes as their own pull requests: the China-region profanity check ([#789](https://github.com/seedds/nxnative/pull/789)), the free-space check before metal-tt ([#790](https://github.com/seedds/nxnative/pull/790)), Unity 6000.3 shader layouts ([#791](https://github.com/seedds/nxnative/pull/791)) and bench.py's offline pipeline archive ([#792](https://github.com/seedds/nxnative/pull/792)).

## 0.8.0 (2026-10-31)

Quality and consistency: checks that catch problems before a release, one place for each kind of fact, and the converter's last old names; no upstream merge.

**Converter**
- **NXForge names throughout**: the Toolchain page's engine row is "NXForge engine" ("No NXForge engine checkout found" when it is missing), the executable is `NXForgeConverter`, and a game folder's build lock is `.nxforge-converter.lock`. Settings, build records and the converter's own Python move to `~/Library/Application Support/NXForge Converter` on the first start, with a link left at the old `NxNative Converter` name so saved paths still work. A new clone of the engine goes to its `nxforge` folder; an existing `nxnative` one is still found.
- **On NXForge** in a build's details on the Builds page: the last time that game was played on NXForge, with the release, version, Mac and result, from the engine's `docs/nxforge-games.tsv`.
- Unit tests (`swift test --package-path app`), and CI now builds, tests and bundles the converter and starts its `--check`.

**In the game**
- Turning MetalFX on in Quick settings no longer stores it as a choice. It is the Mac default, and the settings window stores only choices that differ from the default, so a later build's default reaches the game again.

**Project**
- **Played on NXForge**: a table in README.md of the games played on a Mac with an NXForge release (version, release, Mac, date, result), written from `docs/nxforge-games.tsv` by `dm/tools/nxforge_games.py`.
- **Releases from tags**: pushing a `vX.Y.Z` tag publishes the GitHub release with its CHANGELOG entry (`.github/workflows/release.yml`), after `scripts/release_check.py` checks the entry and that BACKLOG.md was updated; CHANGELOG headings are linted on every PR. UPSTREAM.md's Versions section lists the steps.
- **Nightly upstream check**: `.github/workflows/upstream-check.yml` test-merges nxnative's `main` every night and keeps one issue labelled `upstream` current with how far behind `main` is and which files would conflict.
- **Mac smoke test**: `scripts/smoke_mac.sh` runs the host and GPU tests, the converter's tests and a minute of each game build given, then prints the hands-on list in `docs/release-checklist.md`. `scripts/bench.py --idle <seconds>` runs a game without a route, and bench.py now opens the build's offline pipeline archive as the Mac app does (Super Mario Bros. Wonder spent its whole run building pipelines without it). The first run on an M4 Pro passed for Super Mario Bros. Wonder, Bloodstained: Curse of the Moon and Cyber Shadow.
- **Frame times per release**: `scripts/perf_release.py` stores each release's measurements in `docs/perf/<release>.tsv` and compares two releases ([docs/performance.md](docs/performance.md)); 0.8.0's are the first (the three games above, about 60 fps each on an M4 Pro).
- **Mac host warnings**: CI fails on a new Mac host compiler warning (`dm/tools/host_warnings.py`, a ratchet like the Python lint's).
- **Settings in one table**: docs/settings.md's new "Quick settings on the Mac" lists every Mac setting, where it is changed and the preference it is kept in; a test keeps it in step with the code.
- BACKLOG.md is up to date again, and each release PR updates it.

## 0.7.1 (2026-10-30)

Merges nxnative's `main` up to `6d880d2` (102 commits since `beea17c`, 2026-10-29 and 2026-10-30). The notes below are what changes for NXForge.

**From upstream**
- **Mac pipeline archives for this Mac's macOS**: the offline pipeline archive was stamped with the SDK's major version, and Metal 4 opens an archive only on the major version it was made for, so a Mac on macOS 26 building with Xcode 27's SDK made an archive it could not open and compiled every pipeline while playing (shader stutter). The Mac host's minimum macOS is now 26.6 on its compile lines (NXForge's Quick settings object too), so the app opens on macOS 26.
- **Cloud saves**: a game's Mac and iPhone apps can share one save through an iCloud Drive folder (the settings window's Cloud saves, `DM_SAVE_SYNC`). It syncs whichever save folder the game uses, the game folder's `Saves` included.
- **Nintendo controllers by their labels**: a Switch Pro Controller or Joy-Con maps A, B, X and Y by what is printed on them, other pads by position. In NXForge this holds while the face buttons are not remapped in Quick settings' Controls; a remap applies to every pad as before.
- **New game profiles**: Pokémon Violet, Super Monkey Ball Banana Rumble, Mario Party Superstars, Portal 2, Bastion, Batman: Arkham Knight, Team Sonic Racing, Need for Speed: Hot Pursuit Remastered, EA SPORTS FC 27, Streets of Rage 4, Baba Is You, Subnautica and Below Zero, the SteamWorld games and Well Dweller.
- Rendering and host fixes: sampler LOD bias, border colours Metal lacks, NVN logic operations and alpha test, same-pass feedback without per-game lists, render passes into storage-backed textures, DrawTexture, H.264 end of stream, movies held at 30 fps under the frame step, and SDK-wide address-space rules in place of most per-build SDK cuts.
- The NSP script removes the shader libraries of older chain versions after a successful build, reads the title ID of an untagged NSP without a ticket from its meta NCA, and stops on a 32-bit program with upstream's check (NXForge's own `need_aarch64` is gone). `DM_REC` records the player's input as `DM_KEYS` steps.

**Kept from NXForge on top**
- Cartridge (`.xci`) title IDs still come from the cartridge's NCA headers first, so a cartridge with several applications still builds the game; upstream's meta NCA reader is the fallback for other packages without a ticket or tag.
- FXAA's two red-line slots moved to 140 and 141, since upstream took 122 and 123. Anisotropic filtering keeps its floor next to upstream's LOD bias.
- Mina the Hollower keeps its SDK cut row until a build checks that the SDK-wide rules give the same.
- This changes the translation chain version, so each game's next build translates its shaders again.

**Converter**
- Check for updates works after a release branch has merged. The engine checkout could stay on a release branch (such as `release-0.7.0`) whose upstream it could not resolve, and the check failed. While that branch has work `main` lacks, updates follow it; once it is merged they follow `main`, and Update engine switches the checkout to `main`.

**Super Mario Bros. Wonder**
- The game's bundled prewarm list (`pso_manifest.tsv`) was empty, so a fresh build compiled and loaded every pipeline and shader library during play, with 100 ms hitches in the first minutes. It now holds a 30-minute Mac session's list (1,459 shaders, 1,444 render and 18 compute pipelines), prepared in about 0.11 s before the first frame.

## 0.7.0 (2026-10-30)

**Picture quality on the Mac**
- MetalFX upscaling is now on by default in Mac apps and has a live switch in Quick settings (Graphics & shaders), saved together with the settings window's Upscaling choice. Sharpen now works together with MetalFX, sharpening the scaled picture. A new Anti-aliasing row (Off, FXAA; `DM_PRESENT_AA`) smooths jagged edges in games without their own anti-aliasing. Anisotropic filtering defaults to 16x on the Mac until a game's choice is saved ("Game default" keeps the game's own).

**Converter**
- `app/install.sh` builds the converter into `~/Applications` and opens it, so it opens from Spotlight, Launchpad or the Dock; run it again to update.
- The game folder picker (and File > Choose Game Folder…) also takes a game file: pick an `.xci` or `.nsp` and its folder becomes the game folder.

**Faster shader builds**
- The Metal shader step runs its tools (spirv-cross, the Metal compiler) with `posix_spawn` instead of forking the build process: each fork held Python's lock for about 6 ms, so only about half of the compile workers ran at once. Kirby's Return to Dream Land Deluxe (47,099 shaders, M4 Pro): 25:31 → 14:20, with byte-identical libraries.
- Compiled Metal libraries go to one cache for every game, `~/Library/Caches/NXForge/metallib` (`DMSH_MTLCACHE`), kept under 4 GB by dropping the least recently used (`DMSH_MTLCACHE_GB`). It survives a Mac app's cleanup, so rebuilding a game after an NXForge update compiles only the shaders whose Metal source changed: Kirby's rebuild took 5:21. A game's own cache from earlier builds (`shader/cache/cas/metallib`) moves into it on its next build. Two workers compiling the same source now compile it once, and the fetch variants go through the cache too.
- This changes the translation chain version, so each game's next build translates its shaders again (the Metal compiles come from its moved cache).

**Fixes**
- Cartridge dumps (`.xci`) named without a `[title ID]` tag (`Game.xci`) build: the script read the title ID only from a ticket or the file name, and a cartridge has no ticket, so a lone untagged XCI stopped with "no NSP with a readable title ID". It now reads the title ID from the XCI's own NCA headers with prod.keys' `header_key`. Game file extensions match in any case (`Game.XCI`).
- A cartridge with its update on it (1G+1U) shows as the base game in the converter's file check, not as an update with "no base game in the folder".
- Cruis'n Blast no longer stops after a race: its name entry's China-region profanity check (`nn::ngc::CheckProfanityWordsInTextForPlatformRegionChina`, and the matching mask) went to the `ngct:u` service, which the host does not serve; the host now answers both itself (no profanity, nothing masked).
- The Mac pipeline archive step checks free disk space before metal-tt starts and names a full disk when metal-tt fails, instead of only "applegpu-nt command failed" (Cruis'n Blast's 33,858 bases failed with 366 MB free). A failed run's temporary files are cleared from `pso/mac-work`.
- A cartridge holding several applications builds the game, not the first title ID: Castlevania: Belmont's Curse's Midnight Edition holds the game (0100BA4026E94000) and its Digital Sound & Art Gallery (01005F4027E94000), and the gallery was built. The script now takes the application with the largest program and tells `nx_extract` which one (`--title`).
- Unity 6000.3 games whose player files carry no type trees and whose bundles hold no `Shader` (Castlevania: Belmont's Curse) split their shaders: the split stopped with "no bundle has a Shader type tree of the same hash to borrow". `unityfs.py` now has 6000.3's `Shader` layout (version 4 adds the object's local identifier) and `ComputeShader` layout (a resource type per resource), checked against AssetRipper's release dumps.

## 0.6.0 (2026-10-28)

Merges nxnative's `main` up to `beea17c` (245 commits since `9a56ecf`). Most of what this brings is upstream's own work; the notes below are what changes for NXForge.

**From upstream**
- **A settings window before the game** in Mac apps (`dm/mac/Launcher.swift`): frame rate, render scale, docked or handheld, game language, display mode, MetalFX upscaling and the rumble cutoff, saved per game. `DM_LAUNCHER=0` or `--no-launcher` starts the game without it.
- **About 30 new game profiles** (Kirby and the Forgotten Land, Xenoblade Chronicles 2, 3 and Definitive Edition, Pokémon Legends: Arceus, Scarlet and Shield, Super Mario Party Jamboree, Paper Mario: The Origami King, Mario + Rabbids Kingdom Battle and Sparks of Hope, Donkey Kong Country Returns HD and Tropical Freeze, Sea of Stars and others), NSZ executables, RomFS images instead of loose files, an offline pipeline archive in Mac apps, controller motion (gyro), DualShock 4 rumble, and many host, shader and frame-pacing fixes.
- Upstream fixed three things NXForge had fixed its own way, and its versions replace ours: rumble on controllers without advanced haptic players (NXForge's 8BitDo SN30 Pro fallback), the rewriter's copy-before-check search (NXForge's 128-instruction window for Curse of the Moon's GLSLC), and HAL's `.cmp` shader containers (NXForge's Kirby's Return to Dream Land Deluxe reader). The blocking wait in `oe::PopNotificationMessage` (Mina the Hollower) also uses upstream's native HLE wait now.

**Kept from NXForge on top**
- Quick settings, filters, anisotropic filtering, cheats, captures, controls, mods and game-folder saves work as before, alongside upstream's settings window.
- Rumble permission is still given before a controller connects (Bloodstained: Curse of the Moon asks only once at startup); upstream ties it to a connected controller.
- In fullscreen the display link stays off, as in NXForge's 60 fps fix, rather than upstream's frame latency 2 (which settled at about 42 fps on Mario vs. Donkey Kong here). `DM_PRESENT_LATENCY=<n>` keeps the link at that latency, to compare.
- MetalFX upscaling applies only while the present filter is off, since the filters work on the game's own pixels.

**Fixes**
- **Quit game** no longer stays armed after the sidebar is closed and opened again: the first press after reopening arms it again.
- The iPhone build compiles again: the cheats engine used `mach_vm.h`, which the iPhone SDK does not have (upstream's new CI caught it).

## 0.5.0 (2026-10-28)

Ideas from other nxnative front ends (NX Play, the NxNative Launcher and NX2Apple, all MIT), reimplemented for NXForge; no upstream merge.

**Converter**
- **Keep this build** (after NX Play): an app that plays well can be kept as it is. It shows a lock instead of the "older" badge, Rebuild all and its count pass it by, and Rebuild asks before replacing it. A switch in the build's detail panel, or the right-click menu on Builds.

**In the game**
- **Quit game** in Quick settings (after the NxNative Launcher's couch exit): Home opens the sidebar, and Quit game, pressed twice, ends the game as ⌘Q does.
- **Mods as downloaded**: a mod folder holding Atmosphere's layout (`atmosphere/contents/<title ID>/romfs`, or `contents/<title ID>/romfs`, or `<title ID>/romfs`) overlays that `romfs` folder, so a mod unzipped as it comes works without moving its files.

**Project**
- Issue forms for a game problem and a converter or build problem (after NX2Apple's), each asking for the log or Copy diagnostics and confirming nothing attached holds keys or game files.

## 0.4.0 (2026-10-27)

Build-cache cleanup in the converter and a clear stop on 32-bit game versions; no upstream merge.

**Converter**
- `--cleanup unused|all` (and *After a build* in the converter's settings) tidies `<id>_build/` after a successful build. `unused` deletes other versions' extracted files and rewritten modules (an update replaced by a newer one), half-written folders and the survey; `all` deletes the whole build cache but its logs and profile. The NSPs, `prod.keys`, the app and the save are never touched.
- A 32-bit (AArch32) game version stops the build with a message that names the versions the game's profile registers, instead of crashing in the symbol reader (`KeyError: 6`). Apple Silicon runs only 64-bit Arm code; Mario Kart 8 Deluxe 3.0.1 is one such version.

**Games**
- Mario Kart 8 Deluxe (`0100152000022000`): 4.0.1 packs from a profile derived from 4.0.0's and runs at 60 fps on the Mac; only 3.0.1 is ruled out.

## 0.3.0 (2026-10-27)

Mina the Hollower, the first Yacht Club Games title, and Kirby's Return to Dream Land Deluxe; no upstream merge.

**New games**
- Mina the Hollower (`0100DCD01F306000`, 1.0.5, SDK 21.4.3) converts and boots on the Mac: the intro and the menus, with input. Its profile cuts the 24 GB of address space it reserves at boot (malloc and two engine heaps) to fit the 5 GB block. In bring-up: gameplay is not tested yet.
- Kirby's Return to Dream Land Deluxe (`01006B601380E000`, base game without updates, SDK 13.3.5) converts from a provisional profile and plays on the Mac at 60 fps: the 3D intro, the title and gameplay, with its movies. The first minute of a first launch hitches while Metal builds pipelines. No hand-checked profile yet.

**Engine**
- The shader split reads Yacht Club Games' YCD paks (`.yc`): the shaders of `shaders.pak.yc`.
- A guest thread blocked in the host (the blocking `oe::PopNotificationMessage`) no longer counts as running on its core, so lower-priority threads on that core are no longer held after waking it. Mina the Hollower stayed on a black screen because of it.
- The node-area cut for the SDK 21.4.3 `sdk` build.
- The shader split reads HAL Laboratory's `.cmp` files (a u32 size, then a zstd or LZ4 frame), recognised by their content: Kirby's models, effects and layouts hold 47,099 shaders, where 133 were found before, and without them its title screen and intro were black.
- The survey names files packed that way instead of listing them as unknown, and the shader split prints a `[RED]` line for RomFS files that open with an LZ4 frame or a zlib stream it does not unpack, so a build with shaders missing that way no longer goes quietly to a black screen.

## 0.2.0 (2026-10-26)

The NXForge Converter release: everything since 0.1.0 is in the converter app (`app/`); the engine and the game profiles are as in 0.1.0, and there is no upstream merge.

**Engine versions you can read**
- Engines and builds show as releases: `0.2.0` at a release tag, `0.2.0+3` three commits after it, `pre-0.1.0` for anything built before the first release. The commit is in the tooltip.
- Build records from before release tags get their version from the engine's history, also when the checkout they were built from has moved (nxnative-src → NXForge).
- The converter checks the engine's branch for updates when it opens, and shows the newest release's first change from this changelog.
- The converter's own version is the engine's release tag.

**Rebuilding**
- Rebuild is the large blue button whenever an app was built on an older engine, on Convert and on Builds.
- Builds marks those apps with an "older" badge, and **Rebuild all** rebuilds them one after another; a failure stops the rest and says which game.
- A right-click on an app in Builds opens it, shows it in Finder, rebuilds it, removes it from the list or moves it to the Trash.

**Converting**
- A finished build clears the Convert page (folder, keys, file check, activity) and opens Builds on the new app; a failed build stays on Convert with its stages and log.
- Drop a game folder, or a file in it, on the window or the Dock icon to convert it.
- Convert shows the free disk space and what the build needs (a first build: about twice the game files plus 10 GB), in orange when it is short.
- The build's progress shows on the Dock icon, with the step number as a badge.
- An update NSP tagged with the base game's ID and only a version above v0 (Cyber Shadow) counts as an update.

**Setup and everyday use**
- **Set up** on Toolchain makes the converter's own Python (a venv in Application Support with lz4, capstone, fontTools, zstd and nsz), so it depends on no other copy of Python.
- A Build menu: Build Mac App (⌘B), Rebuild (⌘R), Rebuild All on Older Engines, Stop Build (⌘.), and ⌘O to choose a game folder.
- An app icon.

## 0.1.0 (2026-10-26)

The baseline release: nxnative's main branch as merged on 2026-10-25, plus:

- **Quick settings sidebar** on the Mac (Esc, ⇧⌘G or the Graphics menu; Liquid Glass on macOS 26 and later), with controller and keyboard navigation and remappable keys and buttons per game.
- **Picture filters:** Sharpen, Pixel-perfect, CRT, CRT-Lottes, LCD Grid and scanlines, saved per game.
- **Anisotropic filtering floor** for every game's samplers (`DM_ANISO`), with a per-game row in the sidebar.
- **Cheats:** Atmosphere dmnt cheat codes from Markdown files, one per game build ([docs/cheats.md](docs/cheats.md)).
- **Mods:** RomFS replacement folders per game.
- **Capture:** screenshots (⇧⌘S) and recordings with sound (⇧⌘R).
- **Game folder:** saves, screenshots and recordings beside the game's app.
- **Volume** control in the sidebar.
- **Rumble:** controller vibration handles opened before the controller connects, and a plain Core Haptics player for controllers that refuse the advanced one (8BitDo SN30 Pro).
- **Full screen at 60 fps** on 120 Hz ProMotion displays (no display link while full screen; also sent upstream as seedds/nxnative#194).
- **NXForge Converter:** a SwiftUI Mac app that checks the tools and game files, builds and rebuilds game apps, and shows which engine version each was built on.
- **NXForge name:** bundle IDs `org.nxforge.<title ID>` (Quick settings carried over from the old ID), NOTICE, and the upstream policy.
