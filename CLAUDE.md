# CLAUDE.md: Grand Radar

The one guide for this repository: rules, layout, release steps and open work. Read it first.

## Where you are, and where builds go

| What | Where |
|---|---|
| Source (edit and commit here) | This folder: `GrandRadar/` (main addon) and `GrandRadar_Data_EK/`, `_KA/`, `_ZI/` |
| Deploy script | `..\deploy.ps1`, one folder above this one. It is not part of this repository |
| Game folder (build output) | The `-AddOns` default inside `..\deploy.ps1` |
| Zip builds | Written next to `..\deploy.ps1` |

Do not read, write or run git in the game's `Interface\AddOns` folder; deploying with the script is the only contact with it. It holds deployed copies, which the next deploy overwrites. `Interface\AddOns\...` paths inside Lua and TOC files are the game client's runtime paths; keep them.

When you give the user a command to run, start the block with `cd` to the full path of the folder it runs in (here `cd D:\dev\mods\wowf\GrandRadar`), so it can be pasted from anywhere.

Run from this folder, in PowerShell, when the user asks for a deploy or an in-game test:

```powershell
# cd: go to the folder the script path is relative to
cd D:\dev\mods\wowf\GrandRadar
# -ExecutionPolicy Bypass: lets this unsigned script run, for this one process only
# -File: the script to run; what follows goes to the script
# -DryRun: list what would be copied and removed, and change nothing
powershell -ExecutionPolicy Bypass -File ..\deploy.ps1 GrandRadar -DryRun
# no switch: copy into the game, then write a timestamped zip
powershell -ExecutionPolicy Bypass -File ..\deploy.ps1 GrandRadar
```

- `-Clean` deletes this addon's game folders and copies everything fresh, discarding edits made there. Use it only when the user asks.
- `-ZipOnly` packages without touching the game folder. `-NoZip` deploys without packaging.
- If the script reports newer files in the game folder, stop and show the user. `-Force` overwrites them.
- A Lua change needs `/reload`. A new file or a TOC change needs a full client restart.

## What this project is

Grand Radar is a standalone, see-through vector overlay map addon for World of Warcraft Forever (client `1.60.1 / 1.60.2`, Interface `16001`). It draws building walls, ground edges, terrain and street contours, unwalkable ground fills, quest and service marks, and optional walking routes directly over the game view.

Single author (`skullfurious`). Aimed at a polished public release.

## Full deploy

`full-deploy.ps1` (double-click `full-deploy.cmd`) pushes `main` when everything is committed, deploys into the game, writes a new zip beside `..\deploy.ps1` and deletes this addon's older zips there. It takes `-DryRun` and `-Clean`. Because it pushes, run it only when the user asks for a full deploy.

## Fixed rules

1. **Saved user presets are lossless between updates.** Never delete, rename, reorder or rewrite `GrandRadarDB.presets` in any update, migration or reset path. Only the user's explicit Delete action removes a saved preset.
2. **Only change addons the author wrote.** Other addons are read, never modified.
3. **Generated atlas data is never edited by hand.** `GrandRadar/AtlasRegions.lua` and `GrandRadar_Data_*` (`Block*.lua`, `Props.lua`, `Roads.lua` and `fill/*.tga`) are generated offline. Change the generator, regenerate, and keep the build number and recipe hash in the headers.
4. **No hard dependencies.** `GrandNavigator` and `QuestieDB` are optional dependencies read only through their public APIs (`GrandNavigatorAPI` and `LibQuestieDB`). `GrandCompassHUD` is optional too; `ThemeKit.lua` reads its `GrandCompassHUDDB` saved variable and never writes it. Everything in Grand Radar must work cleanly when either or both are absent.
5. **Do not push, tag or publish a release unless the user asks.**
6. **Never register `COMBAT_LOG_EVENT_UNFILTERED`.** Forever blocks addons that register it.
7. **Never call the game's own UI functions in a way that taints secure frames**, and never assign to client globals. Read client globals through `GR.Global(name)`; test overrides go in `GR.fakes`.

## Code standards

- Lua 5.1 only: no `goto`, no integer division, no bit operators, no yielding inside `pcall`.
- Public globals are limited to `GrandThemeLink` (made by `ThemeKit.lua`, shared by all Grand addons), `GrandRadar`, `GrandRadarDB`, `GrandRadar_Binding`, `BINDING_NAME_GRANDRADAR_*`, `SLASH_GRANDRADAR1/2` and `SlashCmdList["GRANDRADAR"]`. Everything else is local.
- Every function has a comment saying what it does. Delete stale comments.
- No dead code, unused locals or unread settings.
- Text a player reads goes through `GR.L["English text"]`, `GR.LocText` or a helper listed in `..\locale-kit\projects\GrandRadar.json`; stored names and codes stay English. After changing text run `python locales.py check GrandRadar` in `..\locale-kit`.
- Wrap fallible client calls in `pcall`. Check numbers from client APIs with `GR.Finite` / `GR.GoodNumber` / `GR.GoodXY` to stay safe against secret values (`issecretvalue`).
- Guard every event handler, script callback and slash command with `GR.Guard` / `GR.Timed` / `GR.On`.
- Keep per-frame work cheap. Background cell layout and atlas decoding run inside `GR.Run` and yield via `GR.Slice()` within `GR.FrameBudget` (2.5 ms ceiling).
- Syntax-check every Lua file after editing. Lua edits need `/reload`; new files or TOC changes need a full client restart.

## Writing standards

- Public text (`README.md`, `CHANGELOG.txt`, `RELEASE_NOTES.md`, CurseForge page) is plain and factual. No emojis, no marketing tone, no filler.
- Avoid the "not X, but Y" sentence pattern.
- `RELEASE_NOTES.md` lists changes only: a short summary, **New**, **Fixed**. No install section.

## Release checklist

1. Bump `## Version` in `GrandRadar/GrandRadar.toc` and all three `GrandRadar_Data_*/GrandRadar_Data_*.toc` files, plus `GR.version` in `GrandRadar/Core.lua`.
2. Update `CHANGELOG.txt`, `RELEASE_NOTES.md`, `README.md` and `NOTICE.md`.
3. Syntax-check every Lua file and verify every file listed in every TOC exists.
4. Confirm `GrandRadarDB.presets` survives reset and update paths.
5. Push, tag (`vX.Y.Z`) and let `.github/workflows/release.yml` build the addon-manager zip and `release.json` only when the user asks.


## Reference

- Slash commands: `/gradar` and `/gr`. `/gradar help` lists them; `/gradar install` reruns the setup tour.
- Key bindings: `GRANDRADAR_TOGGLE` (`` ` `` by default when free; tap toggles, hold + wheel zooms, hold + left-drag pans), `GRANDRADAR_ZOOMIN`, `GRANDRADAR_ZOOMOUT`.
- Saved variables: `GrandRadarDB` (`opts`, `presets`, `radarDiag`, `migrated`). `radar*` keys are imported once from `GrandNavigatorDB.opts`.
- Built-in presets: Default, Balanced, Minimal, High Contrast, City Detail.
- Route providers, through their public APIs: Grand Navigator, Shortest Path Forever, PathLab, Polestar. All optional.

## File layout

Load order is `GrandRadar/GrandRadar.toc`, plus `Bindings.xml` and `media/`.

| File | Role |
|---|---|
| `Locales/Setup.lua`, `Locales/Locale.lua`, `Locales/<code>.lua` | Languages: where the choice is saved (`GrandRadarDB.opts.language`), the shared runtime (master copy in `..\locale-kit`; never edit this copy), one translation file per language |
| `Core.lua` | Saved variables, secret-value guards, `GR.Global` / `GR.fakes`, player position, frame-budget scheduler, events, diagnostics popup |
| `Atlas.lua`, `AtlasRegions.lua` | Format 5 tile decoder and caches, props (trees, tents, rocks) and roads decoder, data addon loader; generated tile index |
| `QuestieBridge.lua`, `Places.lua` | Quest givers, turn-ins, objectives and services read from `LibQuestieDB` |
| `Radar.lua` | Overlay renderer; gets its data through `Radar.SetSource` |
| `RadarSource.lua` | Atlas geometry, wall merging, detail levels, route providers |
| `RadarMarks.lua` | Icons, labels, destination beacon |
| `Themes.lua` | Color themes, including Grand Compass HUD's |
| `Keys.lua`, `Settings.lua`, `Install.lua`, `Commands.lua` | Bindings, options page and popout, setup tour, slash commands |

## Packaging

A pushed tag runs `.github/workflows/release.yml` (BigWigs packager). `.pkgmeta` `move-folders` turns the four folders into siblings in the zip, and `ignore` drops the repository documents. The release body is `RELEASE_NOTES.md`; the full history is `CHANGELOG.txt`. CurseForge upload needs `## X-Curse-Project-ID` in `GrandRadar.toc` and the `CF_API_TOKEN` Actions secret.

## Testing

Offline: syntax-check the Lua, check every TOC entry exists, and run the maintainer's local smoke test if available. Drawing, clicks, key bindings and live client behavior are verified only in game, by the author. Say what was and was not verified.

## Status and open work (2026-12-21)

- Released: `v1.0.0`. TOC files, `GR.version` and the documents read 1.0.1, which is not tagged yet.
- In 1.0.1, to test in game before tagging: faster layout and routes, Overall Opacity over the whole radar, setup tour, route provider choice, lighter defaults, Compass HUD themes, hotkey button, per-character backtick binding, popout staying open with the settings window closed.
- Verify that the `v1.0.0` release workflow produced a working zip.
- Create the CurseForge page.
- Languages: check in game that translated labels fit and that every font shows Russian, Korean and Chinese letters.

## Working with the author

Be direct, with no flattery. Explain why each step of multi-step work is taken and what command flags do. Group questions as a bulleted list at the end. When the author is away, do the work that needs no input, say which reading of the request was taken and list what to check.

## Localization (standing rule)

Every text a player sees is translated. Do this for each new or changed feature without being asked; a feature is not finished until it is done.

1. Never put plain English in the UI, chat replies, tooltips, alerts, menus, setup tour or key binding names. Use `L["English text"]`, `LocText` for text set once on a widget, and `LocKey("English text")` for text kept in a table.
2. Use whole sentences with `%s`/`%d` in one key. Never join translated pieces. Text kept in tables at load time is translated when it is shown.
3. Set fonts through `LocFont`/`LocaleFont`, never a bare `SetFont`, so Chinese, Korean and Russian letters appear.
4. In the same change, write the translation in every file in `GrandRadar\Locales\`, matching the terms already used there. When an English text changes, its key changes in every language. When a text goes away, remove its key.
5. Changing the language must update the new text without a reload, and long translations must fit the control.
6. Check from the folder above this one: `python locale-kit\locales.py check GrandRadar --strict`. It must report no problems. Rules, fixed terms and steps for new languages are in `..\locale-kit` (`README.md`, `GLOSSARY.md`, `TRANSLATE.md`), which is not part of this repository. A new helper that translates its own arguments goes into `..\locale-kit\projects\GrandRadar.json`.
7. Errors, logs and debug output meant for the author stay in English.
