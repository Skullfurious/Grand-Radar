# Grand Radar: handover

What has been built and what is open, as of **2026-12-21**. Read `GrandRadar_OVERVIEW.md` first for where the project lives and the fixed rules.

## State right now

TOC version **1.0.0** across `GrandRadar`, `GrandRadar_Data_EK`, `GrandRadar_Data_KA` and `GrandRadar_Data_ZI` (matching `GR.version = "1.0.0"` in `Core.lua`).

The unified repository (`C:\Users\Devou\.gemini\antigravity\scratch\Grand-Radar`) has been committed, pushed to `https://github.com/Skullfurious/Grand-Radar` on `main`, and tagged `v1.0.0` (triggering `.github/workflows/release.yml` for the GitHub Release zip + `release.json`). CurseForge will be uploaded manually once the project page exists.

On the PC, the four live folders in `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\` (`GrandRadar`, `GrandRadar_Data_EK`, `GrandRadar_Data_KA`, `GrandRadar_Data_ZI`) remain separate local git repos with no remote, matching the files pushed to GitHub (their `## Version` fields were aligned to `1.0.0`).

## History, shortest form

- **2026-12-19 (`e36eebf`)** — Initial standalone split of Grand Radar from Grand Navigator, with standalone `Core.lua`, `QuestieBridge.lua`, `GrandRadar_Data_EK/KA/ZI` migrated from `GrandNavigator_Data_Atlas_*`, and a Grand Compass HUD-aligned 3-column `Settings.lua`.
- **2026-12-19 (`24a0826`)** — Fixed `PlayerWorld` X/Y coordinate order in `Core.lua`.
- **2026-12-19 (`b4708dd`)** — Polished `README.md`.
- **2026-12-21 (this session)** — Assembled the unified four-folder repository, added addon-manager / modloader packaging (`.pkgmeta`, `.github/workflows/release.yml`, `.gitattributes`, `RELEASE_NOTES.md`, `CHANGELOG.txt`, `LICENSE`, `NOTICE.md`, `CLAUDE.md`), aligned data pack TOC versions from `1.0.1` to `1.0.0`, wrote hand-off docs (`GrandRadar_OVERVIEW.md`, `GrandRadar_HANDOVER.md`), and published `main` to `https://github.com/Skullfurious/Grand-Radar`.

## What has been built in 1.0.0

### Standalone core and migration

- `Core.lua` provides `GrandRadarDB` (`opts`, `presets`, `radarDiag`, `migrated`) with a one-time silent import of 39 `radar*` keys from `GrandNavigatorDB.opts` so existing Grand Navigator users keep their settings.
- Includes secret-value guards (`Finite`, `GoodNumber`, `GoodXY`), `GR.Global`/`GR.fakes`, `GR.PlayerWorld`/`GR.World`/`GR.Facing`, `GR.LoadAddon`, a frame-guarded coroutine scheduler (`GR.Run`/`GR.Slice`, 2.5 ms budget with hitch backoff), event bus (`GR.On`), copyable diagnostics popup (`GR.ShowText`), and continent atlas preload on `PLAYER_ENTERING_WORLD`.

### Atlas decoder and continent data packs

- `Atlas.lua` decodes format-5 Base64 + zlib-compressed tiles into 64-yard blocks (street-level walls, other-floor walls, terrain contours, street contours, impassable edges, and unwalkable fill flags) with LRU caches (`maxBlocks = 150`, `maxTiles = 3`).
- `AtlasRegions.lua` indexes all three LoadOnDemand data packs:
  - `GrandRadar_Data_EK`: 643 tiles (6 `Block*.lua` files), 1,900 fill `.tga` images (~60.5 MB)
  - `GrandRadar_Data_KA`: 861 tiles (8 `Block*.lua` files), 2,585 fill `.tga` images (~81.0 MB)
  - `GrandRadar_Data_ZI`: 33 tiles (1 `Block1.lua` file), 159 fill `.tga` images (~3.3 MB)

### Radar rendering engine and source separation

- `Radar.lua` is decoupled from navigation via `Radar.SetSource`. Cells (64 yards) lay out once at `LAYOUT_SCALE = 4` pixels/yard and scale in hardware on zoom, with off-screen culling, edge fade (`media/radar_mask.tga`), shatter decay on hide, drag-panning with exponential auto-recenter, player arrow (`classic` / `minimap`), and vision cone.
- `RadarSource.lua` feeds `Atlas` geometry into `Radar.lua`, merges collinear wall segments (`Source.Merge`), applies detail thinning (`full`, `balanced`, `light`), hides the radar in instances / on flight paths / with World Map open, and pulls active routes from `GrandNavigatorAPI.OverlayRoutes(map)` when Grand Navigator is installed.

### QuestieDB marks and standalone bridge

- `QuestieBridge.lua` reads `LibQuestieDB` (contract 2) live with zero duplicated data, resolving area IDs to `uiMapID`, NPC/object spawns, quest log state, and objective/turn-in points.
- `Places.lua` indexes continent NPCs into a 128-yard spatial grid over sliced frames and evaluates quest availability (`Places.Available`) for nearby givers, turn-ins, objectives, and faction services.
- `RadarMarks.lua` renders icons, objective diamonds, collision-avoiding labels, and the active destination beacon from `GrandNavigatorAPI.BeaconTarget()` (clamped to the radar ring when outside view radius).

### Key bindings, settings UI and presets

- `Keys.lua` and `Bindings.xml` bind `` ` `` on first login if free (taking over `GRANDNAVIGATOR_RADAR` if present): tap toggles, hold + mouse wheel zooms, hold + left-drag pans.
- `Settings.lua` builds a Grand Compass HUD-aligned 3-column Blizzard Options canvas (`Grand Radar`) and a movable live-preview popout (`/gradar config`) with click-to-type numeric boxes, hover tooltips, 5 built-in presets (`Default`, `Minimal`, `High Contrast`, `City Detail`, `Performance`), and custom user presets in `GrandRadarDB.presets`.
- `Commands.lua` handles `/gradar` and `/gr` and starts the radar on `PLAYER_LOGIN`.

### Addon-manager / modloader packaging (this session)

- `.pkgmeta` uses `package-as: GrandRadar`, `manual-changelog: RELEASE_NOTES.md`, and `move-folders:` to promote `GrandRadar_Data_EK`, `GrandRadar_Data_KA`, `GrandRadar_Data_ZI`, and `GrandRadar` into four sibling folders at the root of the release zip (with `LICENSE` copied into each data pack and repo-only docs excluded via `ignore:`).
- `.github/workflows/release.yml` runs `BigWigsMods/packager@v2` on tag pushes to publish the zip and `release.json` to GitHub Releases (and to CurseForge once `CF_API_TOKEN` and `X-Curse-Project-ID` are configured).
- Added `.gitattributes`, `.gitignore`, `LICENSE` (GPL-3.0-or-later), `NOTICE.md`, `CHANGELOG.txt`, `RELEASE_NOTES.md`, and `CLAUDE.md`.
- Aligned `GrandRadar_Data_EK.toc`, `GrandRadar_Data_KA.toc`, and `GrandRadar_Data_ZI.toc` from `1.0.1` to `1.0.0` in both the repo and the live PC folders.

## Verification status

Verified offline:
- Every `.lua` file listed in `GrandRadar.toc` (11 files) and in `GrandRadar_Data_EK/KA/ZI.toc` (15 block files) exists on disk.
- Fill `.tga` counts verified across all three data packs (1,900 EK, 2,585 KA, 159 ZI).
- `.pkgmeta` `move-folders` order and directory-overwrite rules checked directly against `BigWigsMods/packager` `release.sh`.

- Verified in game by the author (2026-12-21): confirmed working in client.
- Tag `v1.0.0` pushed to trigger `.github/workflows/release.yml` (verify the GitHub Actions run and generated zip + `release.json` in your addon manager).

Not verified:
- Lua 5.1 syntax check was **not** run offline because neither `lua`/`luac` nor Python `lupa` is installed on this PC (and rules prohibit installing packages without asking).

## Open items

- **Unreleased changes on `main` after v1.0.0 (2026-12-21), need in-game testing:** per-binding-set default for the `` ` `` key (`GrandRadarDB.opts.radarKeySets`), Hotkey button, live popout no longer in `UISpecialFrames` (Esc no longer closes it), `Themes.lua` with Compass HUD themes and matching (new file, needs a full client restart). Checked offline only: Lua 5.1 syntax and a simulated client. Next release would be 1.0.1.
- **Verify the `v1.0.0` GitHub Actions release** (`.github/workflows/release.yml`) finished cleanly and installs all four folders in CurseBreaker / WoWUp.
- **CurseForge listing:** create the CurseForge project page and upload `v1.0.0` manually; later add `## X-Curse-Project-ID: <id>` to `GrandRadar/GrandRadar.toc` and `CF_API_TOKEN` to the repo's Actions secrets for automated uploads.
- **No localization layer yet:** unlike Grand Compass HUD 1.0.6, all UI strings in `Settings.lua` and `Commands.lua` are English literals.
- **No offline test suite yet:** `Core.lua` carries the `GR.fakes` seam, ready for an offline suite if needed later.
- **Keep PC folders and repo in sync:** because the four live PC folders sit inside `Interface\AddOns\` as separate local git repos while the unified repo lives at `C:\Users\Devou\.gemini\antigravity\scratch\Grand-Radar`, sync changes between them before tagging or pushing.
