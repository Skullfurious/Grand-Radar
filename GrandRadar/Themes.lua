-- Grand Radar themes. The themes themselves are in ThemeKit.lua, which every Grand addon shares; new ones are made in Grand
-- Creator Kit. This file picks one and puts its colours on the radar.

local GR = GrandRadar
local L, LocKey, Kit = GR.L, GR.LocKey, GR.ThemeKit
local Radar = GR.Radar
local T = {}
GR.Themes = T

T.DEFAULT = "Default" -- the faction theme, used until another theme is picked
T.ORIGINAL = LocKey("Radar") -- the radar's own colours

-- The radar's saved options.
local function opts() return GR.DB().opts end

-- The picked theme. (radarThemeMatch: "match Compass HUD" in versions before all Grand addons could match.)
function T.Current() return opts().radarThemeMatch and Kit.LIVE or opts().radarTheme or T.DEFAULT end

-- The name shown for a list entry.
function T.Label(name)
  if name == T.ORIGINAL then return L[name] end
  return Kit.Label(name)
end

-- The colours for a theme name, or nil for the radar's own and for a theme that is gone.
function T.PaletteFor(name)
  if name == Kit.LIVE then return Kit.Palette(name) end
  local theme = Kit.Theme(name)
  return theme and Kit.Flat(theme)
end

-- Every theme that can be picked: the built-ins, the radar's own colours (no other addon has them, so they are not
-- offered while all Grand addons match), then the saved themes.
function T.AllNames()
  local out = {}
  for _, n in ipairs(Kit.BUILTIN) do out[#out + 1] = n end
  if not Kit.Linked() then out[#out + 1] = T.ORIGINAL end
  for _, n in ipairs(Kit.SavedNames()) do out[#out + 1] = Kit.SavedId(n) end
  return out
end

-- The theme in effect, or nil for the radar's own colours. A saved theme is kept in the options too, so it
-- stays when Grand Creator Kit is switched off.
function T.Palette()
  if Kit.Previewing() then return Kit.Flat(Kit.Previewing()) end
  if T.Current() == Kit.LIVE then return Kit.Palette(Kit.LIVE, opts()) end
  local theme = Kit.Theme(T.Current(), opts())
  return theme and Kit.Flat(theme)
end

-- Flat palette for scanlines and corner ornaments (falls back to Default when using the radar's own map colours).
function T.DecorPalette()
  return T.Palette() or Kit.Palette(T.DEFAULT)
end

-- Radar colours from a flat theme.
T.Colors = Kit.RadarColors

local original      -- the radar's own colours, copied before the first change
local applied       -- signature of the map colours currently on screen
local appliedDecor  -- signature of scanlines and corner ornaments currently applied
local decorFrames = {} -- { frame = f, scan = opts, corner = opts, fallbackH = n }

-- Applies scanlines and corner ornaments from palette `p` onto one registered UI frame entry.
local function applyDecorEntry(entry, p)
  local f = entry.frame
  if type(f) ~= "table" then return end
  if entry.scan ~= false then
    local so = entry.scan
    if entry.fallbackH then
      local fh = f.GetHeight and select(2, pcall(f.GetHeight, f)) or 0
      so.height = (type(fh) == "number" and fh > 0) and nil or entry.fallbackH
    end
    Kit.ApplyScanlines(f, p, so)
  end
  if entry.corner ~= false then
    Kit.ApplyCornerOrnaments(f, p, entry.corner)
  end
end

-- Registers a themed UI frame so its scanlines and corner ornaments follow the active theme live.
function T.RegisterDecor(f, scanOpts, cornerOpts, fallbackH)
  if type(f) ~= "table" then return end
  local so = scanOpts == false and false or (scanOpts or {})
  local co = cornerOpts == false and false or (cornerOpts or {})
  local entry
  for i = 1, #decorFrames do
    if decorFrames[i].frame == f then entry = decorFrames[i]; break end
  end
  if entry then
    entry.scan, entry.corner, entry.fallbackH = so, co, fallbackH
  else
    entry = { frame = f, scan = so, corner = co, fallbackH = fallbackH }
    decorFrames[#decorFrames + 1] = entry
  end
  applyDecorEntry(entry, T.DecorPalette())
end

-- Refreshes scanlines and corner ornaments on one registered frame (when given) or on the live radar overlay and all UI frames.
function T.ApplyDecor(targetFrame)
  local p = T.DecorPalette()
  if targetFrame then
    for i = 1, #decorFrames do
      if decorFrames[i].frame == targetFrame then
        applyDecorEntry(decorFrames[i], p)
        return
      end
    end
    return
  end
  if Radar and Radar.ApplyDecor then Radar.ApplyDecor(p) end
  for i = 1, #decorFrames do applyDecorEntry(decorFrames[i], p) end
end

-- The renderer's color tables, by role.
local function targets()
  local M = Radar.Marks
  return {
    wall = Radar.WALL_COLOR, contour = Radar.CONTOUR_COLOR, road = Radar.ROAD_COLOR, route = Radar.ROUTE_COLOR, backdrop = Radar.BACKDROP_COLOR,
    fill = Radar.FILL_COLOR, quest = M.QUEST_COLOR, service = M.SERVICE_COLOR, objective = M.OBJECTIVE_COLOR,
  }
end

-- A string that changes whenever the map colors do.
local function signature(c)
  if not c then return T.ORIGINAL end
  local out = {}
  for _, k in ipairs({ "wall", "contour", "road", "route", "backdrop", "fill", "quest", "service", "arrow", "cone" }) do
    out[#out + 1] = string.format("%.3f,%.3f,%.3f", c[k][1], c[k][2], c[k][3])
  end
  return table.concat(out, ";")
end

-- A string that changes whenever scanline or corner ornament settings change (updated without bouncing terrain cells).
local function decorSignature(p)
  if not p then return "" end
  local sc = p.scanlineColor or { 0, 0, 0 }
  local ac = p.accent or p.edge or { 1, 0.82, 0 }
  return string.format("%s|%s|%s|%.3f|%.1f|%s|%.2f|%.3f,%.3f,%.3f|%.3f,%.3f,%.3f",
    tostring(p.scanlines), tostring(p.radarScanlines), tostring(p.cornerOrnaments),
    tonumber(p.scanlineAlpha) or 0, tonumber(p.scanlineSpacing) or 0,
    tostring(p.scanlineScroll), tonumber(p.scanlineSpeed) or 0,
    sc[1] or 0, sc[2] or 0, sc[3] or 0, ac[1] or 0, ac[2] or 0, ac[3] or 0)
end

-- Puts the current theme on the radar and UI frames. Only bounces terrain cells when map colours actually change.
function T.Apply()
  local p = T.Palette()
  local c = p and T.Colors(p)
  local sig = signature(c)
  local dp = p or Kit.Palette(T.DEFAULT)
  local dSig = decorSignature(dp)
  local colorChanged = sig ~= (applied or T.ORIGINAL)
  local decorChanged = dSig ~= appliedDecor
  if not colorChanged and not decorChanged then return false end
  if colorChanged then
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
  end
  appliedDecor = dSig
  T.ApplyDecor()
  return true
end

-- Applies the theme and updates the settings windows.
local function changed()
  T.Apply()
  if GR.Settings then GR.Settings.Refresh() end
end

-- Picks a theme. Returns false when there is no such theme.
function T.Select(name)
  if name ~= T.ORIGINAL and not T.PaletteFor(name) then
    local kept = opts().themeCache
    if not (kept and kept.id == name) then return false end
  end
  opts().radarTheme = name ~= T.DEFAULT and name or nil
  opts().radarThemeMatch = nil
  changed()
  if name ~= T.ORIGINAL then Kit.Picked(name) end
  return true
end

Kit.Connect({
  id = "GrandRadar", title = "Grand Radar",
  Get = function()
    local name = T.Current()
    if name == T.ORIGINAL then return nil end
    return name
  end,
  Set = T.Select,
  Store = opts,
  Refresh = changed,
})

Kit.RegisterHub("radar", {
  title = "Grand Radar",
  order = 30,
  open = function() if GR.Settings then GR.Settings.Open() end end,
  store = opts,
  refresh = changed,
})

-- Concise status summary for the shared /gdebug command.
local function DebugStatus()
  local R = GR.Radar
  local cellsReady = 0
  if R and R.Drawn then
    local _, _, _, ready = R.Drawn()
    cellsReady = ready or 0
  end
  local prov = GR.RadarSource and GR.RadarSource.ActiveLabel and GR.RadarSource.ActiveLabel() or "none"
  return {
    string.format("v%s | radar=%s | cells=%d size=%s zoom=%s | theme=%s",
      tostring(GR.version), R and R.On and R.On() and "on" or "off", cellsReady,
      tostring(R and R.Size and R.Size() or "?"), tostring(R and R.Scale and R.Scale() or "?"), tostring(T.Current())),
    string.format("routes=%s | matchAll=%s | errors=%d",
      tostring(prov), Kit.Linked() and "on" or "off", GR.errorCount or 0),
  }
end

Kit.RegisterDebug("radar", {
  title = "Grand Radar",
  order = 40,
  aliases = { "rad", "gradar", "grad" },
  status = DebugStatus,
  detail = function()
    if GR.Radar and GR.Radar.Diagnose and GR.ShowText then
      GR.ShowText(GR.L["Grand Radar Diagnostics (Ctrl+A, Ctrl+C to copy)"], GR.Radar.Diagnose())
    end
  end,
})

-- Refreshes the settings panel and popout window if built.
local function refreshSettings()
  if GR.Settings and GR.Settings.Refresh then GR.Settings.Refresh() end
end

-- Publishes Grand Radar's key boolean toggles into the shared GrandThemeLink.settings registry (idempotent on locale change).
local function registerSettings()
  if not Kit.RegisterSettings then return end
  Kit.RegisterSettings("GrandRadar", {
    {
      id = "radar.show",
      label = L["Show Radar"],
      get = function() return GR.Radar ~= nil and GR.Radar.On() or false end,
      set = function(v) if GR.Radar then GR.Radar.SetOn(v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar map overlay show hide toggle",
    },
    {
      id = "radar.unlock",
      label = L["Unlock To Move"],
      get = function() return GR.Radar ~= nil and GR.Radar.Unlocked() or false end,
      set = function(v) if GR.Radar then GR.Radar.Unlock(v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar unlock lock move drag position",
    },
    {
      id = "radar.fade",
      label = L["Fade Edges"],
      get = function() return GR.Radar ~= nil and GR.Radar.FadeOn() or false end,
      set = function(v) if GR.Radar then GR.Radar.SetFade(v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar fade edges circle alpha",
    },
    {
      id = "radar.shatter",
      label = L["Shatter On Hide"],
      get = function() return GR.Radar ~= nil and GR.Radar.ShatterOn() or false end,
      set = function(v) if GR.Radar then GR.Radar.SetShatter(v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar shatter hide animation effect",
    },
    {
      id = "radar.givers",
      label = L["Quest Givers / Turn-ins"],
      get = function() return GR.Places ~= nil and GR.Places.On("givers") or false end,
      set = function(v) if GR.Places then GR.Places.Set("givers", v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar quest givers turn-ins marks icons",
    },
    {
      id = "radar.objectives",
      label = L["Quest Objectives"],
      get = function() return GR.Places ~= nil and GR.Places.On("objectives") or false end,
      set = function(v) if GR.Places then GR.Places.Set("objectives", v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar quest objectives marks icons",
    },
    {
      id = "radar.services",
      label = L["Vendors & Services"],
      get = function() return GR.Places ~= nil and GR.Places.On("services") or false end,
      set = function(v) if GR.Places then GR.Places.Set("services", v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar vendors services repair inn flight marks icons",
    },
    {
      id = "radar.names",
      label = L["Names Beside Icons"],
      get = function() return GR.Places ~= nil and GR.Places.On("names") or false end,
      set = function(v) if GR.Places then GR.Places.Set("names", v and true or false) end; refreshSettings() end,
      combatSafe = true,
      keywords = "radar names labels icons marks",
    },
    {
      id = "radar.matchAll",
      label = L["Match All Grand Addons"],
      get = Kit.Linked,
      set = function(v) Kit.SetLinked(v and true or false); refreshSettings() end,
      combatSafe = true,
      keywords = "radar theme match all grand addons link sync",
    },
    {
      id = "radar.hub",
      label = L["Grand Minimap Button"],
      get = Kit.HubShown,
      set = function(v) Kit.SetHubShown(v and true or false); refreshSettings() end,
      combatSafe = true,
      keywords = "radar minimap button hub icon",
    },
  })
end
if GR.OnLocaleChange then GR.OnLocaleChange(registerSettings) end
registerSettings()

GR.On("PLAYER_LOGIN", function()
  T.Apply()
  if not CreateFrame then return end
  local since, watcher = 0, CreateFrame("Frame")
  -- Compass HUD has no change event, so look once a second while following a look of its own that is no theme
  watcher:SetScript("OnUpdate", GR.Guard("theme match", function(_, dt)
    since = since + dt
    if since < 1 then return end
    since = 0
    if T.Current() == Kit.LIVE and T.Apply() and GR.Settings then GR.Settings.Refresh() end
  end))
end)
