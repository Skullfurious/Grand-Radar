# Grand Radar

A standalone, Diablo-style see-through vector map overlay for World of Warcraft Forever (`1.60.1 / 1.60.2`, Interface `16001`). Draws building walls with doorways, roads, trees and solid objects, cliffs, water edges, and terrain contours right over your view, centered on your character and click-through by default.

![Map overlay in motion](docs/GrandRadar.gif)

## What It Shows

- **Walls and terrain:** Separate opacity and line-width controls for street-level walls (with doorway openings), upper and lower floors, cliff and water edges, terrain and street contours, soft unwalkable fills, and an optional backdrop.
- **Roads and solid objects:** Draws road and dirt trail edges, plus solid obstacles in the open (tree trunks and barrels as dots; rocks, tents, and carts as outlines), skipping bushes and anything you can walk through.
- **Fast loading and smooth zoom:** Continent data packs load on demand only for where you are. Quest and service icons appear right away before background cells finish building, and zooming scales smoothly without rebuilding the map.
- **Presets and live popout:** Includes 5 presets (**Default**, **Balanced**, **Minimal**, **High Contrast**, **City Detail**) plus custom saved presets, a Blizzard Options panel, and a movable live-preview popout (`/gradar config`).
- **Themes and weather:** Shares the 24 Grand themes, custom Grand Creator Kit themes (with an independent Overlay Map Scanlines toggle), Match All Grand Addons, and the Grand Minimap Button. Grand Radar is left clear by Grand Dynamic Interface Events so snow never covers the map.
- **Optional integrations:** Works on its own with zero required dependencies. Automatically draws active routes and beacons from Grand Navigator (and supports Shortest Path Forever, PathLab, or Polestar as alternatives), and shows quest givers (`!`), turn-ins (`?`), objective diamonds, and nearby service NPCs when QuestieDB is installed.

## Installation

1. Copy `GrandRadar` and the continent packs you want into `World of Warcraft\_forever_\Interface\AddOns\`:
   - `GrandRadar` (required)
   - `GrandRadar_Data_EK` (Eastern Kingdoms)
   - `GrandRadar_Data_KA` (Kalimdor)
   - `GrandRadar_Data_ZI` (Zephras Isle)
2. Restart the game client and enable **Grand Radar** and its data packs on the character select screen.
3. Open settings with `/gradar`, `/grandradar`, or `/grad`, click the shared **Grand Minimap Button**, or press the default radar hotkey (`` ` ``).

## Controls

Change the toggle key in `/gradar` or under `Esc > Key Bindings > AddOns > Grand Radar`. The radar automatically hides on the World Map, inside instances, and on flight paths.

| Action | How |
|---|---|
| Toggle radar on / off | Tap the **Radar key** (default `` ` ``) |
| Zoom in / out | Hold **Radar key** + **Mouse Wheel** |
| Pan the map | Hold **Radar key** + **Left-Click Drag** (recenters after a short pause) |
| Move the radar frame | `/gradar unlock`, drag to position, then `/gradar lock` |

## Slash Commands

Use `/gradar`, `/grandradar`, or `/grad`:

| Command | What it does |
|---|---|
| `/gradar` or `/gradar options` | Open the options page |
| `/gradar config` | Toggle the movable live-preview settings popout |
| `/gradar install` | Run the setup tour again (keeps saved presets) |
| `/gradar toggle \| on \| off` | Toggle, show, or hide the radar |
| `/gradar unlock \| lock` | Unlock to move on screen, or lock click-through again |
| `/gradar recenter` | Snap a panned view back to your character |
| `/gradar reset` | Center the radar and restore default settings |
| `/gradar detail [full\|balanced\|light]` | Set faint-layer detail density |
| `/gradar style [classic\|minimap]` | Switch player arrow style |
| `/gradar fade \| drag \| cull \| merge \| shatter [on\|off]` | Toggle edge fade, drag-panning, culling, wall merging, or shatter animation |
| `/gradar givers \| objectives \| services \| names [on\|off]` | Toggle QuestieDB marks and labels |
| `/gradar <setting> <value>` | Set a numeric option (`scale`, `size`, `alpha`, `walls`, `fill`, `floors`, `props`, `roads`, `contours`, `streets`, `route`, `cone`, `budget`, etc.) |
| `/gradar rebuild` | Rebuild radar cells without `/reload` |
| `/gradar diag` | Open a copyable diagnostic report (also `/gdebug radar`) |
| `/gradar help` | Print command summary in chat |

## Presets

| Preset | Look |
|---|---|
| **Default** | Walls, roads, solid objects, and faint height lines with a small line budget |
| **Balanced** | Larger view with faint terrain, street, and other-floor lines |
| **Minimal** | Clean walls, route line, and icons with minimal terrain lines |
| **High Contrast** | Stronger backdrop, fills, walls, and route visibility |
| **City Detail** | Zoomed in with full detail and multi-floor walls enabled |

## Languages and Other Grand Addons

Supports 9 languages (English, German, Spanish, French, Korean, Brazilian Portuguese, Russian, Simplified Chinese, and Traditional Chinese), switching live without a `/reload`.

Other Grand addons (each works standalone):

- [Grand Compass HUD](https://github.com/Skullfurious/Grand-Compass-HUD): rotating compass bar, XP fill, party portrait arrows, and world markers.
- [Grand Creator Kit](https://github.com/Skullfurious/Grand-Creator-Kit): theme editor with live preview.
- [Grand Navigator](https://github.com/Skullfurious/Grand-Navigator): walkable navmesh routing and multi-leg trip planning.
- [Grand Notifier](https://github.com/Skullfurious/GrandNotifier): combat, whisper, auction, mail, and group alerts with a swipeable tray.
- [Grand Spotlight](https://github.com/Skullfurious/Grand-Spotlight): `Ctrl+Space` quick search for commands, settings, CVars, NPCs, and quests.
- [Grand Dynamic Interface Events](https://github.com/Skullfurious/Grand-Dynamic-Interface-Events): snow, rain, and ashes over your interface.

## License

GNU General Public License v3.0 or later. See `LICENSE` and `NOTICE.md`.

Creator:

![Skullfurious](docs/Skullfurious-Idle.gif)
