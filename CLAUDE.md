# CLAUDE.md: Grand Radar

Guide for anyone changing this repository. Read this first. Companion overview and handover notes live in `GrandRadar_OVERVIEW.md` and `GrandRadar_HANDOVER.md`.

## What this project is

Grand Radar is a standalone, see-through vector overlay map addon for World of Warcraft Forever (client `1.60.1 / 1.60.2`, Interface `16001`). It draws building walls, ground edges, terrain and street contours, unwalkable ground fills, quest and service marks, and optional walking routes directly over the game view.

Single author (`skullfurious`). Aimed at a polished public release.

## Fixed rules

1. **Saved user presets are lossless between updates.** Never delete, rename, reorder or rewrite `GrandRadarDB.presets` in any update, migration or reset path. Only the user's explicit Delete action removes a saved preset.
2. **Only change addons the author wrote.** Other addons are read, never modified.
3. **Generated atlas data is never edited by hand.** `GrandRadar/AtlasRegions.lua` and `GrandRadar_Data_*` (`Block*.lua` and `fill/*.tga`) are generated offline. Change the generator, regenerate, and keep the build number and recipe hash in the headers.
4. **No hard dependencies.** `GrandNavigator` and `QuestieDB` are optional dependencies read only through their public APIs (`GrandNavigatorAPI` and `LibQuestieDB`). `GrandCompassHUD` is optional too; `Themes.lua` reads its `GrandCompassHUDDB` saved variable and never writes it. Everything in Grand Radar must work cleanly when either or both are absent.
5. **Do not push, tag or publish a release unless the user asks.**
6. **Never register `COMBAT_LOG_EVENT_UNFILTERED`.** Forever blocks addons that register it.
7. **Never call the game's own UI functions in a way that taints secure frames**, and never assign to client globals. Read client globals through `GR.Global(name)`; test overrides go in `GR.fakes`.

## Code standards

- Lua 5.1 only: no `goto`, no integer division, no bit operators, no yielding inside `pcall`.
- Public globals are limited to `GrandRadar`, `GrandRadarDB`, `GrandRadar_Binding`, `BINDING_NAME_GRANDRADAR_*`, `SLASH_GRANDRADAR1/2` and `SlashCmdList["GRANDRADAR"]`. Everything else is local.
- Every function has a comment saying what it does. Delete stale comments.
- No dead code, unused locals or unread settings.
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

## Deploying to the game

Edit and commit here, in the development folder. The copy inside the game's `Interface\AddOns` folder is build output; never edit it. `..\deploy.ps1` is the only way files get there. Run it when the user asks for a deploy or an in-game test.

```powershell
# -ExecutionPolicy Bypass lets this unsigned script run, for this one process only.
# -File names the script; what follows it goes to the script.
# -DryRun lists what would be copied and removed, and changes nothing.
powershell -ExecutionPolicy Bypass -File ..\deploy.ps1 GrandRadar -DryRun
# Without a switch: deploy, then write a timestamped zip next to the script.
powershell -ExecutionPolicy Bypass -File ..\deploy.ps1 GrandRadar
```

- `-ZipOnly` packages without touching the game folder; `-NoZip` deploys without packaging.
- If the script reports files that are newer in the game folder, stop and show the user. `-Force` overwrites them.
- After a deploy, a Lua change needs `/reload`; a new file or a TOC change needs a full client restart.
