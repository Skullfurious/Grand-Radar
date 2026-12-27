# Grand Radar

A standalone, see-through vector overlay map for World of Warcraft Forever (client 1.60.1 / 1.60.2, Interface 16001). It draws building walls, ground edges, terrain and street contours, unwalkable ground, quest and service marks, and optional walking routes over the game view. Rules shared by every Grand addon are in `..\AGENTS.md` (the maintainer's working folder, not part of this repository). Read it first unless it is already in context.

## Status

- Released: 1.0.0 (the workflow built and attached its zip). TOC files, `GR.version` and documents say 1.0.1, which is not tagged. Themes and languages are "Unreleased" on top of it.
- **Next:** remove what nothing uses, after confirming each: `Atlas.Has`, `Atlas.Clear`, `Keys.WheelShown`, `Places.Ready`, `Radar.NumberName`, and `pLeft`, `pRight`, `tLeft`, `tRight` in `Install.lua` (keep the buttons, drop the names). Keep `Radar.TargetsShown` and `S.FloatFrame` (the smoke test uses them), `GrandRadar_Binding`, and `Atlas.RegisterProps` / `RegisterRoads` (called by the data addons).
- Backlog: `NEXT_STEPS.md`.

## Facts

- Commands: `/gradar`, `/gr` (`help`, `install` for the setup tour). Saved variables: `GrandRadarDB` (`opts`, `presets`, `radarDiag`, `migrated`); `radar*` keys are imported once from `GrandNavigatorDB.opts`.
- Bindings: `GRANDRADAR_TOGGLE` (backtick by default when free; tap toggles, hold + wheel zooms, hold + left-drag pans), `GRANDRADAR_ZOOMIN`, `GRANDRADAR_ZOOMOUT`.
- Built-in presets: Default, Balanced, Minimal, High Contrast, City Detail.
- Route providers, through their public APIs, all optional: Grand Navigator, Shortest Path Forever, PathLab, Polestar.
- Smoke test, run once after any change, besides the shared checks:

```powershell
cd D:\dev\mods\wowf
# -u skull: Linux user.  bash -c: run the quoted line there
wsl -u skull bash -c '$HOME/gn_atlas_venv/bin/python ./gn-tools/harness/radar_smoke.py'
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

- Allowed globals: `GrandThemeLink`, `GrandRadar`, `GrandRadarDB`, `GrandRadar_Binding`, `BINDING_NAME_GRANDRADAR_*`, `SLASH_GRANDRADAR1/2`, `SlashCmdList["GRANDRADAR"]`.
- Read client globals through `GR.Global(name)`; test overrides go in `GR.fakes`. Check client numbers with `GR.Finite` / `GR.GoodNumber` / `GR.GoodXY`.
- Guard every event handler, script callback and slash command with `GR.Guard` / `GR.Timed` / `GR.On`.
- Layout and decoding run inside `GR.Run` and yield through `GR.Slice()` within `GR.FrameBudget` (2.5 ms at most).
- Text goes through `GR.L["..."]`, `GR.LocText` or a helper listed in `..\locale-kit\projects\GrandRadar.json`; stored names and codes stay English.

## Release checklist

1. Bump `## Version` in all four TOC files and `GR.version` in `Core.lua`.
2. Update `CHANGELOG.txt`, `RELEASE_NOTES.md` (the release body: short summary, **New**, **Fixed**; no install section), `README.md` and `NOTICE.md`.
3. Run the full check and the smoke test. Confirm `GrandRadarDB.presets` survives reset and update.
4. When asked: push and tag `vX.Y.Z`. The tag runs `.github/workflows/release.yml`; `.pkgmeta` `move-folders` makes the four folders siblings and `ignore` drops documents. The CurseForge upload also needs `## X-Curse-Project-ID` in `GrandRadar.toc` and the `CF_API_TOKEN` secret.
