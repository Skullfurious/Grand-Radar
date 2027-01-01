# Grand Radar

**A standalone, Diablo-style see-through vector overlay map for World of Warcraft Forever (`1.60.1 / 1.60.2`, Interface `16001`).**

Grand Radar draws crisp building walls, cliff & water edges, terrain and street contours, and soft unwalkable ground fills directly over the game view—kept centered on your character, click-through by default, and completely decoupled from pathfinding so it stays fast, modular, and lightweight.

---

## Highlights

- **Crisp Vector Terrain & Buildings** — Separate opacity and line-width controls for street-level walls (with doorway gaps), upper/lower-floor walls, impassable ground/water edges, terrain contours, street contours, soft unwalkable fills, and an optional high-contrast backdrop.
- **Trees, Tents & Objects** — Solid things in the open are drawn too: trunks and barrels as dots, tents, rocks and carts as outlines. Bushes and anything you can walk through are left out.
- **Roads** — The edges of roads and dirt trails, in an earthy color in every theme.
- **On-Demand Continent Data Packs** — Atlas vectors and smooth 256×256 fill textures load per continent only when needed:
  - `GrandRadar_Data_EK` — Eastern Kingdoms
  - `GrandRadar_Data_KA` — Kalimdor
  - `GrandRadar_Data_ZI` — Zephras Isle
- **Icon-First Loading** — Quest and service marks load and display before terrain background cells build, with prioritized QuestieDB NPC scanning and fast off-continent skipping so icons appear immediately on login, reload, and zone changes.
- **Smooth Hardware-Scaled Zoom & Pan** — Cells lay out once at a fixed world scale; zooming magnifies smoothly without rebuilding geometry, while off-screen cell culling, wall merging, detail levels, and a configurable texture budget keep framerates steady.
- **Grand Compass HUD–Aligned Options & Presets** — Three-column Blizzard Options canvas (`Esc > Options > AddOns > Grand Radar`) plus a movable live-preview popout (`/gradar config`) with click-to-type numeric boxes and 5 built-in presets (`Default`, `Balanced`, `Minimal`, `High Contrast`, `City Detail`) alongside custom saved presets.
- **Themes, Overlay Scanlines & Corner Ornaments** — Shares all 24 built-in themes and custom themes from **Grand Creator Kit** with **Match All Grand Addons**. Supports theme-driven scanlines on the live radar overlay map (independent toggle on Creator Kit's Radar tab, layered above terrain and below routes, player arrow, and icons, respecting Overall Opacity and soft-edge fade) plus scanlines and corner ornaments on settings panels, the popout, setup wizard, dialogs, and dropdowns.
- **Shared Hub, Spotlight & Weather Exemption** — Registers with the shared **Grand Minimap Button** hub, exposes live boolean toggles for **Grand Spotlight** `[Setting]` search, and is explicitly exempt from **Grand Dynamic Interface Events** snowbanks so the overlay remains unobstructed.
- **Setup Tour & 9 Languages** — Opens on first run to pick a preset, theme, hotkey, map marks, and route addon (`/gradar install`). Supports English, German (`deDE`), Spanish (`esES` / `esMX`), French (`frFR`), Korean (`koKR`), Brazilian Portuguese (`ptBR` / `ptPT`), Russian (`ruRU`), Simplified Chinese (`zhCN`), and Traditional Chinese (`zhTW`), switching live without a reload.
- **Optional Companion Integrations (Zero Hard Dependencies)** — All seven Grand addons work standalone and connect automatically:
  - **Grand Navigator** — Automatically draws active walking routes (matching your chosen line style) and the active beacon target via `GrandNavigatorAPI`.
  - **Grand Creator Kit** — Custom themes, overlay map scanlines toggle, and live preview.
  - **Grand Spotlight** — Searches and toggles live Grand Radar `[Setting]` switches from `Ctrl+Space`.
  - **Grand Dynamic Interface Events** — Optional snow, rain, ashes and cinders over the interface, by zone and by the weather in the game.
  - **Grand Compass HUD & Grand Notifier** — Share the same 24 themes, **Match All Grand Addons**, and **Grand Minimap Button** hub.
  - **Shortest Path Forever, PathLab, Polestar** — Draws their routes as alternatives; choose your route provider in `/gradar` when more than one is installed.
  - **QuestieDB** — Optionally displays available quest givers (`!`), turn-ins (`?`), quest objective diamonds, and nearby service NPCs (vendors, repair, inns, flight masters, banks, trainers) directly from `LibQuestieDB` without duplicating databases.

---

## Installation

1. Copy `GrandRadar` and the continent data packs you want into `World of Warcraft\_forever_\Interface\AddOns\`:
   - `GrandRadar` *(required)*
   - `GrandRadar_Data_EK` *(Eastern Kingdoms)*
   - `GrandRadar_Data_KA` *(Kalimdor)*
   - `GrandRadar_Data_ZI` *(Zephras Isle)*
2. Fully restart World of Warcraft and verify **Grand Radar** and its data packs are enabled on the character select screen.
3. Open settings with `/gradar` (or `/grandradar`, `/grad`), via the shared **Grand Minimap Button**, or press the default radar hotkey (`` ` ``).

---

## Controls & Key Bindings

Change the toggle key with the Hotkey button in `/gradar`, or under `Esc > Key Bindings > AddOns > Grand Radar` (`` ` `` is bound by default when free):

| Action | Gesture |
|---|---|
| Toggle radar on / off | Tap the **Radar key** (default `` ` ``) |
| Zoom in / out | Hold **Radar key** + **Mouse Wheel** |
| Pan the map | Hold **Radar key** + **Left-Click Drag** *(auto-recenters after idle delay)* |
| Reposition radar frame | `/gradar unlock`, drag to position, then `/gradar lock` |

The radar automatically hides while the World Map is open, inside instances, and on flight paths, with an optional shatter or fade-out transition.

---

## Slash Commands

Use `/gradar`, `/grandradar`, or `/grad`:

| Command | Action |
|---|---|
| `/gradar` or `/gradar options` | Open the Blizzard Options page |
| `/gradar config` | Toggle the movable live-preview settings popout |
| `/gradar install` | Run the setup tour again (resets settings, keeps saved presets) |
| `/gradar toggle \| on \| off` | Toggle, show, or hide the radar |
| `/gradar unlock \| lock` | Unlock to reposition on screen, or re-lock click-through |
| `/gradar recenter` | Snap a panned view back to your character immediately |
| `/gradar reset` | Center the radar and restore default settings |
| `/gradar detail [full\|balanced\|light]` | Set faint-layer geometry density |
| `/gradar style [classic\|minimap]` | Choose your player arrow graphic |
| `/gradar fade \| drag \| cull \| merge \| shatter [on\|off]` | Toggle edge fade, drag-panning, off-screen culling, wall merging, or shatter animation |
| `/gradar givers \| objectives \| services \| names [on\|off]` | Toggle QuestieDB map marks and labels |
| `/gradar <setting> <value>` | Set any numeric option (`scale`, `size`, `alpha`, `walls`, `fill`, `floors`, `props`, `roads`, `contours`, `streets`, `route`, `cone`, `budget`, etc.) |
| `/gradar rebuild` | Rebuild all radar cells from scratch without `/reload` |
| `/gradar diag` | Open a copyable diagnostic report (also `/gdebug radar`) |
| `/gradar help` | Print command summary in chat |
| `/gdebug` | Print a concise status summary for every installed Grand addon |

---

## Built-in Presets

Switch presets from the top bar of **Options** or `/gradar config`, or save your own custom presets:

| Preset | Profile |
|---|---|
| **Default** | Walls, roads, trees and objects, and faint height lines, with a small line budget |
| **Balanced** | Larger view with faint terrain, street and other-floor lines |
| **Minimal** | Clean walls, route line, and icons with minimal terrain clutter |
| **High Contrast** | Stronger backdrop, fills, walls, and route visibility |
| **City Detail** | Zoomed in with full detail and multi-floor walls enabled |

---

## License

GNU General Public License v3.0 or later.
