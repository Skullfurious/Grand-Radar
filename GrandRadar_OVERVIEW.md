# Grand Radar: project overview

Hand this to a new context before touching the project. It covers what the addon is, where it lives, how it ships and the rules that are not negotiable. The companion file `GrandRadar_HANDOVER.md` covers what has been built and what is open.

## What it is

A standalone, Diablo-style see-through vector overlay map addon for **World of Warcraft Forever** (private server client `1.60.1 / 1.60.2`, Interface `16001`). It draws building walls (with doorway gaps), upper and lower floor walls, impassable ground and water edges, terrain and street contour lines, soft unwalkable ground fills, quest and service marks, and optional walking routes directly over the game view, kept centered on the player and click-through by default.

Single author (**skullfurious**). Aimed at a polished public release. Split out of **Grand Navigator** so the radar can evolve and ship independently without pathfinding.

- Main addon folder and TOC name: `GrandRadar`
- On-demand continent data packs: `GrandRadar_Data_EK` (Eastern Kingdoms), `GrandRadar_Data_KA` (Kalimdor), `GrandRadar_Data_ZI` (Zephras Isle)
- Slash commands: `/gradar` and `/gr` (`options`, `config`, `toggle`, `on`, `off`, `unlock`, `lock`, `recenter`, `reset`, `rebuild`, `diag`, `detail`, `style`, `fade`, `drag`, `cull`, `merge`, `seam`, `wait`, `shatter`, `mark`, `record`, `givers`, `objectives`, `services`, `names`, `<setting> <value>`, `help`)
- Key bindings: `GRANDRADAR_TOGGLE` (default `` ` `` on first login if unbound; tap toggles, hold + wheel zooms, hold + left-drag pans), `GRANDRADAR_ZOOMIN`, `GRANDRADAR_ZOOMOUT`
- Saved variables: `GrandRadarDB` (`opts`, `presets`, `radarDiag`, `migrated`), with a one-time silent import of `radar*` keys from `GrandNavigatorDB.opts`

## Where it lives

| | |
|---|---|
| Live PC addon folders (authoritative in-game copy) | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\GrandRadar`, `GrandRadar_Data_EK`, `GrandRadar_Data_KA`, `GrandRadar_Data_ZI` |
| Unified publish repo (local) | `C:\Users\Devou\.gemini\antigravity\scratch\Grand-Radar` |
| Public repo | `https://github.com/Skullfurious/Grand-Radar` |
| CurseForge | Not listed yet (`X-Curse-Project-ID` to be added to `GrandRadar.toc` once created) |

**Important gotcha:** WoW requires all four folders (`GrandRadar` and the three `GrandRadar_Data_*` packs) to sit as siblings directly inside `Interface\AddOns\`. On the PC, each of those four folders has its own local `.git` with no remote, while `Interface\AddOns\.git` belongs to Grand Navigator. The unified GitHub repository (`Grand-Radar`) holds all four folders side by side at the repo root alongside `.pkgmeta` and `.github/workflows/release.yml`. Read files from the live PC folders before editing, and sync changes between the PC folders and the unified repo before committing and pushing.

## How it ships (addon managers)

Releases are tag-triggered. Pushing a version tag (e.g. `v1.0.0`) runs `.github/workflows/release.yml`, which:

1. Builds the zip with the **BigWigs packager** (`BigWigsMods/packager@v2`), using `.pkgmeta`:
   - `package-as: GrandRadar`
   - `move-folders:` promotes `GrandRadar_Data_EK`, `GrandRadar_Data_KA`, `GrandRadar_Data_ZI`, and `GrandRadar` to four sibling folders at the root of the release zip (and copies `LICENSE` into each data pack).
   - `ignore:` excludes `README.md`, `CLAUDE.md`, `CHANGELOG.txt`, `RELEASE_NOTES.md`, `GrandRadar_OVERVIEW.md`, and `GrandRadar_HANDOVER.md`.
2. Attaches the zip plus `release.json` to a GitHub release using `RELEASE_NOTES.md` as the changelog body.
3. Uploads to CurseForge with `CF_API_TOKEN` once `X-Curse-Project-ID` is added to `GrandRadar/GrandRadar.toc`.

That combination provides addon-manager support: **CurseBreaker**, **WoWUp**, and anything else reading GitHub releases (`release.json`) or the CurseForge API install and update all four folders cleanly into `Interface\AddOns\`. `RELEASE_NOTES.md` is the per-version release body (rewritten each release); `CHANGELOG.txt` keeps the full history. `.gitattributes` marks repo-only files `export-ignore` so `git archive` produces the same clean tree.

Manual installs extract `GrandRadar/`, `GrandRadar_Data_EK/`, `GrandRadar_Data_KA/`, and `GrandRadar_Data_ZI/` into `Interface\AddOns\`. A new file, data pack, or TOC change needs a **full client restart**, rather than `/reload`.

## Data that ships with it

Generated offline by the author's tooling; never hand-edited. Each tile block file and `AtlasRegions.lua` records the client build number and recipe hash.

- `GrandRadar_Data_EK` — Eastern Kingdoms (map `0`): 643 tiles across 6 `Block*.lua` files and 1,900 fill `.tga` textures (`256x256`, 1 pixel per yard, 4×4 blocks per image), ~60.5 MB. Build `1.60.1.71542`, recipe `acae7bb814879293a65569d9107ad1a10c39b3b5d0c700533374bdba49ec67e1`, format `5`.
- `GrandRadar_Data_KA` — Kalimdor (map `1`): 861 tiles across 8 `Block*.lua` files and 2,585 fill `.tga` textures, ~81.0 MB. Build `1.60.1.71542`, recipe `acae7bb814879293a65569d9107ad1a10c39b3b5d0c700533374bdba49ec67e1`, format `5`.
- `GrandRadar_Data_ZI` — Zephras Isle (map `2991`): 33 tiles in 1 `Block1.lua` file and 159 fill `.tga` textures, ~3.3 MB. Build `1.60.1.71542`, recipe `4d70e670d78c44c2888d51a1721234bb6c445e1f0f45260c6bcda3159cca0ecd`, format `5`.
- `GrandRadar/AtlasRegions.lua` — tile index mapping each continent map ID to its LoadOnDemand data addon and available `r_c` tiles.

Licensing: **GPL-3.0-or-later** (`LICENSE`). Every data source and optional integration is listed in `NOTICE.md`.

## Other addons

Used through their public APIs only, as optional dependencies (`OptionalDeps: GrandNavigator, QuestieDB, GrandCompassHUD`). Everything works without them.

- **Grand Navigator** — when installed, `RadarSource.lua` reads `GrandNavigatorAPI.OverlayRoutes(map)` for active walking routes, `Radar.lua` reads `OverlayLook` for matching line styling, and `RadarMarks.lua` reads `GrandNavigatorAPI.BeaconTarget()` to draw the active destination beacon (clamped to the radar edge when beyond view radius).
- **QuestieDB** — when installed, `QuestieBridge.lua` reads `LibQuestieDB` (contract 2) live with zero duplicated databases to feed `Places.lua` (quest givers, turn-ins, objectives, and service NPCs).

## File layout

Load order is `GrandRadar/GrandRadar.toc`: `Core.lua`, `Atlas.lua`, `AtlasRegions.lua`, `QuestieBridge.lua`, `Places.lua`, `Radar.lua`, `RadarSource.lua`, `RadarMarks.lua`, `Themes.lua`, `Keys.lua`, `Settings.lua`, `Commands.lua` (plus `Bindings.xml` and `media/*.tga`).

- `Core.lua` — `GrandRadarDB` and one-time migration from `GrandNavigatorDB.opts`, secret-value guards (`Finite`, `GoodNumber`, `GoodXY`), `GR.Global`/`GR.fakes`, `GR.PlayerWorld`/`GR.World`/`GR.Facing`, `GR.LoadAddon`, frame-guarded coroutine scheduler (`GR.Run`/`GR.Slice`, 2.5 ms budget), event bus (`GR.On`), copyable diagnostics popup (`GR.ShowText`), continent atlas preload
- `Atlas.lua` — format-5 tile Base64/zlib decoder, 64-yard block LRU cache (`maxBlocks = 150`, `maxTiles = 3`), LoadOnDemand data pack loader, fill image UV lookup
- `AtlasRegions.lua` — generated map-to-tile index for EK, KA and ZI
- `QuestieBridge.lua` — standalone `LibQuestieDB` contract-2 bridge (area-to-uiMap resolution, NPC/object spawn points, quest log state and objective points)
- `Places.lua` — 128-yard spatial grid of nearby quest givers, turn-ins, objectives and faction service NPCs, sliced over frames
- `Radar.lua` — core overlay renderer (hardware-scaled 64-yard cells at `LAYOUT_SCALE = 4`, layer opacities, edge fade mask, shatter decay, pan/auto-recenter, player arrow and vision cone, diagnostics recorder); decoupled from navigation via `Radar.SetSource`
- `RadarSource.lua` — bridges `Atlas` and `GrandNavigatorAPI.OverlayRoutes` into `Radar.lua`, plus collinear wall segment merging (`Source.Merge`) and detail thinning (`full`/`balanced`/`light`)
- `RadarMarks.lua` — overlay icons, objective diamonds, collision-avoiding labels, and clamped active beacon
- `Themes.lua` — color themes matching Grand Compass HUD; reads `GrandCompassHUDDB` for saved themes and the match option
- `Keys.lua`, `Bindings.xml` — tap-to-toggle, hold + wheel zoom, hold + left-drag pan, first-login `` ` `` binding
- `Settings.lua` — Grand Compass HUD-aligned 3-column Blizzard Options canvas, movable live-preview popout (`/gradar config`), click-to-type numeric boxes, 5 built-in presets (`Default`, `Minimal`, `High Contrast`, `City Detail`, `Performance`) and custom saved presets
- `Commands.lua` — `/gradar` and `/gr` slash command dispatcher and `PLAYER_LOGIN` radar startup

## Rules that are not negotiable

Full text is in `CLAUDE.md` in the repo. The ones that bite hardest:

1. **Saved presets are lossless between updates.** Never delete, rename, reorder or rewrite `GrandRadarDB.presets` in any update, migration or reset path. Only the user's explicit Delete action removes one.
2. **Only change addons the author wrote.** Other addons are read, never modified.
3. **Never hand-edit generated atlas data.** `AtlasRegions.lua` and `GrandRadar_Data_*` come from offline tooling; keep build and recipe headers intact.
4. **No hard dependencies.** `GrandNavigator` and `QuestieDB` remain optional; everything must work when either or both are absent.
5. **Never push, tag or release without being asked.**
6. **Never register `COMBAT_LOG_EVENT_UNFILTERED`**, never taint Blizzard UI frames, and never assign to client globals (read through `GR.Global`, override tests through `GR.fakes`).
7. Lua 5.1 only; wrap fallible client calls in `pcall`; guard against secret values (`issecretvalue`); keep per-frame work cheap and yield long loops with `GR.Slice()`.

## Verifying work

There is **no standalone offline test runner for Grand Radar yet** (though `Core.lua` includes the `GR.fakes` seam used by Grand Navigator's offline tests). What can be done offline:

- Syntax-check every Lua file under Lua 5.1 (if `lua`/`luac` or Python `lupa` is available on the machine)
- Check no unexpected globals are written at load
- Confirm every file named in `GrandRadar.toc` and all three `GrandRadar_Data_*.toc` files exists
- Verify `.pkgmeta` `move-folders` and `ignore` rules against the repo layout

Offline checks cannot judge drawing, click-through, key bindings, pan/zoom feel or live client API behaviour. Say plainly what was and was not verified, and ask the author to test the rest in game. **The author tests in game and reports back.**

## Working style the author expects

Direct and realistic, no flattery, no yes-man answers. Public text (README, changelog, release notes, project page) is plain and factual: no emojis, no marketing tone, and avoid the "not X, but Y" sentence pattern. Explain why each step of multi-step work is taken, and what command-line flags do. Group questions as a bulleted list at the end of a message. The author is often away, so do the work that needs no input, say which reading of the request was taken, and list what to check on return.
