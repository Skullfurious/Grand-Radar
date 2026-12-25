# Notice: inputs, sources and terms

Grand Radar is licensed under the GNU General Public License v3.0 or later (`LICENSE`). This file lists what its data and code were made from.

## Generated data

The `GrandRadar_Data_*` addons and `GrandRadar/AtlasRegions.lua` are generated offline by the author's tooling. Each tile file records the client build number and the recipe hash it was made for.

| Data | What it is |
|---|---|
| `GrandRadar_Data_EK` | Eastern Kingdoms (map `0`) atlas vectors (643 tiles in 6 files, format 5) and 1,900 fill textures (`256x256` TGA, 1 pixel per yard). Build `1.60.1.71542`, recipe `acae7bb814879293a65569d9107ad1a10c39b3b5d0c700533374bdba49ec67e1`. |
| `GrandRadar_Data_KA` | Kalimdor (map `1`) atlas vectors (861 tiles in 8 files, format 5) and 2,585 fill textures. Build `1.60.1.71542`, recipe `acae7bb814879293a65569d9107ad1a10c39b3b5d0c700533374bdba49ec67e1`. |
| `GrandRadar_Data_ZI` | Zephras Isle (map `2991`) atlas vectors (33 tiles in 1 file, format 5) and 159 fill textures. Build `1.60.1.71542`, recipe `4d70e670d78c44c2888d51a1721234bb6c445e1f0f45260c6bcda3159cca0ecd`. |
| `GrandRadar_Data_*/Props.lua` | Outlines of solid things that are not buildings (trees, tents, rocks): about 87,000 in Eastern Kingdoms, 86,000 in Kalimdor and 2,000 in Zephras Isle. Build and recipe are in each file. |
| `GrandRadar_Data_*/Roads.lua` | Edges of the roads and dirt trails painted on the ground. The list of road textures is the reviewed one from Shortest Path Forever and Polestar. Build and recipe are in each file. |
| `GrandRadar/AtlasRegions.lua` | Tile index mapping each continent map ID to its data addon name, build, recipe hash and available tile coordinates. |
| `GrandRadar/media/*.tga` | Addon list icon (`icon.tga`), player arrow (`marker_classic.tga`), target marker (`mark_x.tga`), vision cone (`radar_cone.tga`), line strip (`radar_line.tga`), dot (`radar_dot.tga`) and edge-fade mask (`radar_mask.tga`). |

## Third-party code and data

| Source | Used for | Terms |
|---|---|---|
| Grand Navigator | Original radar engine, atlas format, frame-guarded scheduler, and data generation pipeline | GPL-3.0-or-later |
| Shortest Path Forever | Underlying terrain/walkable-geometry extraction recipe, list of road textures | GPL-3.0-or-later |
| Polestar | List of road textures | GPL-3.0-or-later |

Because GPL-licensed sources feed the code and generation recipe, Grand Radar and its data packs are released under the GPL-3.0-or-later. Each source's copyright stays with its authors.

## Optional integrations

- **Grand Navigator** (`GrandNavigator`): optional dependency. When present, Grand Radar reads `GrandNavigatorAPI.OverlayRoutes`, `OverlayLook` and `BeaconTarget` at run time to draw active walking routes and the destination beacon. No Grand Navigator code is included here.
- **Grand Compass HUD** (`GrandCompassHUD`): optional dependency by the same author. Grand Radar's theme palettes are copied from it, and its saved settings are read at run time to follow its colors.
- **QuestieDB** (`QuestieDB`): optional dependency. When present, Grand Radar reads its public `LibQuestieDB` library (contract 2) at run time for quest givers, turn-ins, objectives and service NPCs. No QuestieDB code or data is included here.
