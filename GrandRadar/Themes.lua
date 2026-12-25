-- Grand Radar themes: colour palettes matching Grand Compass HUD's built-in themes, plus an option to follow
-- whatever Compass HUD is showing. Compass HUD's saved settings are only read, never written.

local GR = GrandRadar
local Radar = GR.Radar
local T = {}
GR.Themes = T

T.DEFAULT = "Default" -- the faction theme, used until another theme is picked
T.ORIGINAL = "Radar" -- the radar's own colours
T.MATCH = "match" -- list entry that follows Compass HUD

-- A color from a six-digit hex string.
local function hex(h) return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 } end
-- Blends two colors: f = 0 gives a, f = 1 gives b.
local function mix(a, b, f) return { a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f } end
-- One palette.
local function P(bg, accent, text, north, extra)
  local p = { bg = bg, accent = accent, text = text, north = north }
  for k, v in pairs(extra or {}) do p[k] = v end
  return p
end

local WARM = { 1.00, 0.96, 0.85 }
local FACTION = {
  Alliance = P({ 0.05, 0.09, 0.18 }, { 0.96, 0.78, 0.30 }, { 0.92, 0.94, 0.98 }, WARM),
  Horde = P({ 0.16, 0.05, 0.05 }, { 0.95, 0.72, 0.25 }, { 0.96, 0.91, 0.88 }, WARM, { marker = { 0.90, 0.25, 0.18 } }),
  Neutral = P({ 0.08, 0.08, 0.10 }, { 1.00, 0.82, 0.00 }, { 0.95, 0.95, 0.95 }, WARM),
}

-- Same names and order as Compass HUD's Themes.lua.
T.BUILTIN_ORDER = { "Default", "Dark", "High Contrast", "Assassins", "Alliance", "Horde", "UNSC", "Nordic", "Azeroth", "Pink",
  "Tactical", "Tactical Minimal", "Frost", "Frost Minimal", "Ember", "Ember Minimal",
  "Catppuccin", "Tokyo Night", "Rose Pine", "Gruvbox", "Dracula", "Kanagawa", "Everforest", "Synthwave" }

local PALETTES = {
  Dark = P({ 0.05, 0.05, 0.05 }, { 0.92, 0.92, 0.92 }, { 0.80, 0.80, 0.80 }, { 0.95, 0.42, 0.42 }),
  ["High Contrast"] = P({ 0, 0, 0 }, { 1.00, 0.90, 0.00 }, { 1, 1, 1 }, { 1.00, 0.30, 0.25 }),
  Assassins = P({ 0.95, 0.94, 0.89 }, { 0.10, 0.20, 0.45 }, { 0.12, 0.12, 0.16 }, { 0.62, 0.03, 0.05 }, { mk = { 0.769, 0.035, 0.122 } }),
  Alliance = P({ 0.04, 0.10, 0.25 }, { 1.00, 0.82, 0.20 }, { 0.90, 0.93, 1.00 }, { 1, 1, 1 }),
  Horde = P({ 0.25, 0.04, 0.04 }, { 0.96, 0.32, 0.24 }, { 0.95, 0.85, 0.80 }, { 1.00, 0.75, 0.20 }),
  UNSC = P({ 0.08, 0.10, 0.07 }, { 1.00, 0.72, 0.15 }, { 0.78, 0.85, 0.70 }, { 1.00, 0.40, 0.15 }),
  Nordic = P({ 0.12, 0.15, 0.18 }, { 0.55, 0.70, 0.78 }, { 0.82, 0.87, 0.90 }, { 0.90, 0.52, 0.47 }),
  Azeroth = P({ 0.28, 0.20, 0.10 }, { 1.00, 0.82, 0.00 }, { 0.95, 0.88, 0.70 }, { 1.00, 0.45, 0.30 }),
  Pink = P({ 0.35, 0.10, 0.25 }, { 1.00, 0.50, 0.75 }, { 1.00, 0.90, 0.95 }, { 1, 1, 1 }),
  Tactical = P({ 0.04, 0.12, 0.05 }, { 0.30, 1.00, 0.30 }, { 0.70, 1.00, 0.70 }, { 1.00, 0.40, 0.35 }),
  Frost = P({ 0.05, 0.12, 0.20 }, { 0.45, 0.80, 1.00 }, { 0.85, 0.95, 1.00 }, { 1, 1, 1 }),
  Ember = P({ 0.18, 0.06, 0.02 }, { 1.00, 0.55, 0.15 }, { 1.00, 0.90, 0.80 }, { 1.00, 0.38, 0.25 }),
  Catppuccin = P({ 0.118, 0.118, 0.180 }, { 0.796, 0.651, 0.969 }, { 0.804, 0.839, 0.957 }, { 0.953, 0.545, 0.659 }),
  ["Tokyo Night"] = P({ 0.102, 0.106, 0.149 }, { 0.478, 0.635, 0.969 }, { 0.753, 0.792, 0.961 }, { 0.969, 0.463, 0.557 }),
  ["Rose Pine"] = P(hex("191724"), hex("f6c177"), hex("e0def4"), hex("eb6f92")),
  Gruvbox = P(hex("282828"), hex("fe8019"), hex("ebdbb2"), hex("fb4934")),
  Dracula = P(hex("282a36"), hex("bd93f9"), hex("f8f8f2"), hex("ff5555")),
  Kanagawa = P(hex("1f1f28"), hex("e6c384"), hex("dcd7ba"), hex("e46876")),
  Everforest = P(hex("2d353b"), hex("a7c080"), hex("d3c6aa"), hex("e67e80")),
  Synthwave = P(hex("140a2a"), hex("ff2e97"), hex("c8f4ff"), hex("ffe14d"), { marker = hex("00e5ff") }),
}
-- Compass HUD's Minimal themes differ from their base only in layout, so they share its colours.
PALETTES["Tactical Minimal"] = PALETTES.Tactical
PALETTES["Frost Minimal"] = PALETTES.Frost
PALETTES["Ember Minimal"] = PALETTES.Ember

-- The radar's saved options.
local function opts() return GR.DB().opts end

-- The Default theme's palette for this character's faction.
local function factionPalette()
  local fn = GR.Global("UnitFactionGroup")
  local ok, faction
  if fn then ok, faction = pcall(fn, "player") end
  return (ok and FACTION[faction]) or FACTION.Neutral
end

-- A copy of a saved color, or nil if it is not one.
local function rgb(c)
  if type(c) == "table" and GR.GoodNumber(c[1]) and GR.GoodNumber(c[2]) and GR.GoodNumber(c[3]) then return { c[1], c[2], c[3] } end
end

-- Compass HUD's saved settings, or nil when it is not loaded.
local function hudDB()
  local db = GR.Global("GrandCompassHUDDB")
  if type(db) == "table" then return db end
end

-- A palette read from a Compass HUD settings table (its live settings, or one of its saved themes).
local function fromHud(src)
  if type(src) ~= "table" then return nil end
  local base = factionPalette()
  local bg = rgb(src.bgMode == "solid" and src.bgSolid or src.bgCenter) or rgb(src.bgSolid)
  return P(bg or base.bg, rgb(src.cardinalColor) or base.accent, rgb(src.textColor) or base.text, rgb(src.northColor) or base.north,
    { marker = rgb(src.markerColor), mk = rgb(src.mk_color) })
end

-- True when Compass HUD's settings are available.
function T.HudLoaded() return hudDB() ~= nil end

-- Names of the themes saved in Compass HUD.
function T.HudSaved()
  local out, db = {}, hudDB()
  for name in pairs(db and type(db.themes) == "table" and db.themes or {}) do
    if type(name) == "string" then out[#out + 1] = name end
  end
  table.sort(out)
  return out
end

-- The picked theme's name.
function T.Selected() return opts().radarTheme or T.DEFAULT end
function T.Matching() return opts().radarThemeMatch == true end

-- The list entry in effect: T.MATCH while following a loaded Compass HUD, else the picked theme.
function T.Current()
  if T.Matching() and hudDB() then return T.MATCH end
  return T.Selected()
end

-- The name shown for a list entry.
function T.Label(name)
  if name == T.MATCH then return "Match Grand Compass" end
  local saved = name:match("^hud:(.*)$")
  return saved and (saved .. " (saved)") or name
end

-- The palette for a theme name, or nil for the radar's own colors.
local function paletteFor(name)
  if name == T.DEFAULT then return factionPalette() end
  if name == T.MATCH then return fromHud(hudDB()) end
  if PALETTES[name] then return PALETTES[name] end
  local saved = type(name) == "string" and name:match("^hud:(.*)$")
  local db = saved and hudDB()
  if db and type(db.themes) == "table" then return fromHud(db.themes[saved]) end
end
T.PaletteFor = paletteFor

-- Ordered list of all selectable theme values: Compass HUD matching (when it is loaded), the built-ins,
-- the radar's own colours, then Compass HUD saved themes.
function T.AllNames()
  local out = {}
  if hudDB() then out[1] = T.MATCH end
  for _, n in ipairs(T.BUILTIN_ORDER) do out[#out + 1] = n end
  out[#out + 1] = T.ORIGINAL
  for _, n in ipairs(T.HudSaved()) do out[#out + 1] = "hud:" .. n end
  return out
end

-- The palette in effect, or nil for the radar's own colours.
function T.Palette()
  if T.Matching() then
    local live = fromHud(hudDB())
    if live then return live end
  end
  return paletteFor(T.Selected())
end

local EARTH = { 0.76, 0.58, 0.36 } -- roads lean toward this in every theme, so they read as ground
-- Radar colours from a palette.
function T.Colors(p)
  local bg, accent, text = p.bg, p.accent, p.text
  local marker, mk = p.marker or accent, p.mk or accent
  -- the route takes the marker colour, or the North colour when the marker would look the same as the walls
  local same = math.abs(marker[1] - accent[1]) + math.abs(marker[2] - accent[2]) + math.abs(marker[3] - accent[3]) < 0.15
  if 0.299 * bg[1] + 0.587 * bg[2] + 0.114 * bg[3] > 0.5 then
    -- light themes: dark lines vanish over the game world, so light lines go on a dark backdrop
    return { wall = bg, contour = mix(bg, accent, 0.3), road = mix(bg, EARTH, 0.7), route = mk, backdrop = accent, fill = mix(accent, bg, 0.2),
      quest = mk, service = bg, arrow = mk, cone = bg }
  end
  return { wall = accent, contour = mix(text, bg, 0.35), road = mix(text, EARTH, 0.85), route = same and p.north or marker, backdrop = bg,
    fill = mix(bg, accent, 0.22), quest = mk, service = text, arrow = marker, cone = accent }
end

local original -- the radar's own colours, copied before the first change
local applied  -- signature of what is on screen

-- The renderer's color tables, by role.
local function targets()
  local M = Radar.Marks
  return {
    wall = Radar.WALL_COLOR, contour = Radar.CONTOUR_COLOR, road = Radar.ROAD_COLOR, route = Radar.ROUTE_COLOR, backdrop = Radar.BACKDROP_COLOR,
    fill = Radar.FILL_COLOR, quest = M.QUEST_COLOR, service = M.SERVICE_COLOR, objective = M.OBJECTIVE_COLOR,
  }
end

-- A string that changes whenever the colors do.
local function signature(c)
  if not c then return T.ORIGINAL end
  local out = {}
  for _, k in ipairs({ "wall", "contour", "road", "route", "backdrop", "fill", "quest", "service", "arrow", "cone" }) do
    out[#out + 1] = string.format("%.3f,%.3f,%.3f", c[k][1], c[k][2], c[k][3])
  end
  return table.concat(out, ";")
end

-- Puts the current theme on the radar. Does nothing when the colours are already right.
function T.Apply()
  local p = T.Palette()
  local c = p and T.Colors(p)
  local sig = signature(c)
  if sig == (applied or T.ORIGINAL) then return false end
  if not original then
    original = {}
    for k, t in pairs(targets()) do original[k] = { t[1], t[2], t[3] } end
  end
  for k, t in pairs(targets()) do -- changed in place: the renderer holds references to these tables
    local v = c and (k == "objective" and c.quest or c[k]) or original[k]
    t[1], t[2], t[3] = v[1], v[2], v[3]
  end
  Radar.SetColors(c and c.arrow, c and c.cone)
  applied = sig
  return true
end

-- Applies the theme and updates the settings windows.
local function changed()
  T.Apply()
  if GR.Settings then GR.Settings.Refresh() end
end

-- Picks a list entry. T.MATCH turns Compass HUD matching on; any other theme turns it off.
function T.Select(name)
  if name == T.MATCH then
    if not hudDB() then return false end
    T.SetMatch(true)
    return true
  end
  if name ~= T.ORIGINAL and not paletteFor(name) then return false end
  opts().radarTheme = name ~= T.DEFAULT and name or nil
  opts().radarThemeMatch = nil
  changed()
  return true
end

-- Turns following Compass HUD on or off.
function T.SetMatch(on)
  opts().radarThemeMatch = on and true or nil
  changed()
end

GR.On("PLAYER_LOGIN", function()
  T.Apply()
  if not CreateFrame then return end
  local since, watcher = 0, CreateFrame("Frame")
  -- Compass HUD has no change event, so look once a second while matching
  watcher:SetScript("OnUpdate", GR.Guard("theme match", function(_, dt)
    since = since + dt
    if since < 1 then return end
    since = 0
    if T.Matching() and T.Apply() and GR.Settings then GR.Settings.Refresh() end
  end))
end)
