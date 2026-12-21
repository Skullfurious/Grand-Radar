Initial standalone release of Grand Radar for World of Warcraft Forever (`1.60.1 / 1.60.2`, Interface `16001`).

**New**

- Standalone see-through vector overlay map split from Grand Navigator, drawing street-level walls with doorway gaps, upper/lower floor walls, impassable ground and water edges, terrain and street contours, and unwalkable ground fills.
- On-demand continent atlas data packs (`GrandRadar_Data_EK`, `GrandRadar_Data_KA`, `GrandRadar_Data_ZI`) covering 1,537 tiles and 4,644 fill textures.
- Hardware-scaled zoom and drag-panning with auto-recenter, off-screen cell culling, wall merging, detail levels (`full`, `balanced`, `light`), and configurable texture budget.
- Three-column Blizzard Options panel (`Grand Radar`), movable live-preview popout (`/gradar config`), five built-in presets (`Default`, `Minimal`, `High Contrast`, `City Detail`, `Performance`), and custom user presets.
- One-time silent migration of existing `radar*` settings from `GrandNavigatorDB.opts` into `GrandRadarDB`.
- Optional integrations with `GrandNavigator` (active walking routes and beacon target via `GrandNavigatorAPI`) and `QuestieDB` (quest givers, turn-ins, objectives, and service NPCs via `LibQuestieDB`).
- Addon-manager packaging (`.pkgmeta`, BigWigs packager GitHub release workflow) producing all four addon folders at the archive root.
