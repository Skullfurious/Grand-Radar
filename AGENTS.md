# Grand Radar

A standalone, see-through vector overlay map for World of Warcraft Forever (client 1.60.1 / 1.60.2, Interface 16001). It draws building walls, ground edges, terrain and street contours, unwalkable ground, quest and service marks, and optional walking routes over the game view. Rules shared by every Grand addon are in `..\AGENTS.md` (the maintainer's working folder, not part of this repository). Read it first unless it is already in context.

## Status

- Released: `v1.0.4` is tagged and published (GitHub Release + CurseForge `1892865`). An `Unreleased` section is open in `CHANGELOG.txt`.
- Latest: eliminated overlay map scanline flicker and subpixel stairstepping by syncing `ThemeKit.lua` with physical-pixel snapping and a unified 2 px/s default scroll speed, disabling redundant `OnSizeChanged` layout on `frame.scanFrame`, wiring `onLayout = maskScanlines` for automatic vignette masking on resize/scale changes, and tracking `scanlineScroll`/`scanlineSpeed` in `decorSignature`.
- **Next:** split `Radar.lua` (1,932 lines) along its existing parts with no change in behavior (see `NEXT_STEPS.md`).
- Backlog: `NEXT_STEPS.md`.

## Facts

- Commands: `/gradar`, `/grandradar`, `/grad` (`help`, `install` for the setup tour; plus shared `/gdebug` / `/gdebug radar`). Saved variables: `GrandRadarDB` (`opts`, `presets`, `radarDiag`, `migrated`); `radar*` keys are imported once from `GrandNavigatorDB.opts`.
- Bindings: `GRANDRADAR_TOGGLE` (backtick by default when free; tap toggles, hold + wheel zooms, hold + left-drag pans), `GRANDRADAR_ZOOMIN`, `GRANDRADAR_ZOOMOUT`.
- Built-in presets: Default, Balanced, Minimal, High Contrast, City Detail.
- Route providers, through their public APIs, all optional: Grand Navigator, Shortest Path Forever, PathLab, Polestar.
- Smoke test, run once after any change, besides the shared checks:

```powershell
cd D:\dev\mods\wowf
# -u skull: Linux user.  bash -c: run the quoted line there
wsl -u skull bash -c '$HOME/gn_atlas_venv/bin/python ./grand-tools/harness/radar_smoke.py'
```

## Where things live

Load order is `GrandRadar/GrandRadar.toc`. Data addons: `GrandRadar_Data_EK/`, `_KA/`, `_ZI/`.

| File in `GrandRadar/` | Role |
|---|---|
| `Core.lua` | Saved variables, secret-value guards, `GR.Global` / `GR.fakes`, player position, frame-budget scheduler, events, diagnostics popup |
| `Atlas.lua`, `AtlasRegions.lua` | Format 5 tile decoder and caches, props and roads decoder, data addon loader; generated tile index |
| `QuestieBridge.lua`, `Places.lua` | Quest givers, turn-ins, objectives and services from `LibQuestieDB` |
| `Radar.lua` | Overlay renderer; gets its data through `Radar.SetSource` |
| `RadarSource.lua` | Atlas geometry, wall merging, detail levels, route providers |
| `RadarMarks.lua` | Icons, labels, destination beacon |
| `Themes.lua` | Color themes. `ThemeKit.lua` and `Locales/Locale.lua` are copies; change only the masters |
| `Keys.lua`, `Settings.lua`, `Install.lua`, `Commands.lua` | Bindings, options page and popout, setup tour, slash commands |
| `Locales/Setup.lua` | Where the language choice is saved (`GrandRadarDB.opts.language`) |

## Fixed rules

1. **Saved presets are lossless.** Never delete, rename, reorder or rewrite `GrandRadarDB.presets` in any update, migration or reset. Only the user's Delete action removes one.
2. **Generated atlas data is never edited by hand:** `AtlasRegions.lua` and `GrandRadar_Data_*` (`Block*.lua`, `Props.lua`, `Roads.lua`, `fill/*.tga`). Change the generator, regenerate, keep the build number and recipe hash in the headers.
3. **No hard dependencies.** `GrandNavigatorAPI` and `LibQuestieDB` are read only through their public APIs. `ThemeKit.lua` reads `GrandCompassHUDDB` and never writes it. Everything works when they are absent.

## Code

- Allowed globals: `GrandThemeLink`, `GrandRadar`, `GrandRadarDB`, `GrandRadar_Binding`, `BINDING_NAME_GRANDRADAR_*`, `SLASH_GRANDRADAR1/2/3`, `SLASH_GRANDDEBUG1`, `SlashCmdList["GRANDRADAR"]`, `SlashCmdList["GRANDDEBUG"]`.
- Read client globals through `GR.Global(name)`; test overrides go in `GR.fakes`. Check client numbers with `GR.Finite` / `GR.GoodNumber` / `GR.GoodXY`.
- Guard every event handler, script callback and slash command with `GR.Guard` / `GR.Timed` / `GR.On`.
- Layout and decoding run inside `GR.Run` and yield through `GR.Slice()` within `GR.FrameBudget` (2.5 ms at most).
- Text goes through `GR.L["..."]`, `GR.LocText` or a helper listed in `..\locale-kit\projects\GrandRadar.json`; stored names and codes stay English.

## Release checklist

1. Update `CHANGELOG.txt`, `README.md` and `NOTICE.md`.
2. Run the full check and the smoke test. Confirm `GrandRadarDB.presets` survives reset and update.
3. When asked: run `..\publish.ps1 GrandRadar <Version>` (bumps all four TOCs and `GR.version`, promotes `CHANGELOG.txt`, generates `RELEASE_NOTES.md`, commits, tags `vX.Y.Z`, pushes, and triggers `.github/workflows/release.yml` for GitHub Release + CurseForge once `CF_API_TOKEN` is set via `..\publish.ps1 -SetCurseToken`).
