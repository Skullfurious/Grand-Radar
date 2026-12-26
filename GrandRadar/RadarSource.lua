-- Grand Radar source: the one radar file that knows about navigation. It tells the radar (Radar.lua) where the player is, which lines to draw (the walls of
-- buildings, the edge of the ground that cannot be walked and the contour lines, all from the atlas) and which routes to draw, from the overlay's route layers. Radar.lua draws what this gives it and reads nothing else of the navigation code, so the two can change apart; the contract
-- is at the top of Radar.lua.

local GN = GrandRadar
local L = GN.L
local Atlas = GN.Atlas
local floor = math.floor

local Source = {}
GN.RadarSource = Source

-- Whether the radar should draw nothing now: inside an instance (the client hides positions there), with the world map open (it would cover it), or on a flight
-- path.
function Source.Hidden()
  local restricted, why = GN.Restricted()
  if restricted and why == "instance" then return true end
  if GN.Env.onTaxi() then return true end
  return WorldMapFrame ~= nil and WorldMapFrame.IsShown ~= nil and WorldMapFrame:IsShown() and true or false
end

-- The player's place: map, x, y; nil when there is none. Nothing the radar draws depends on the height.
function Source.Player()
  local map, x, y = GN.PlayerWorld()
  if not map then return nil end
  return map, x, y
end

function Source.Facing() return GN.Facing() end

-- Merges wall pieces that lie on one line and touch or overlap: `list` is a list of segments { x1, y1, x2, y2 } in world yards. Of the pieces, longest first, each takes in the pieces after it
-- whose two ends lie within `tol` yards (default Source.MERGE_OFFSET) of its line and whose extent along the line comes within `gap` yards (default Source.MERGE_GAP) of its own, and grows to
-- cover them; the line itself never moves, so no end of an original piece is more than `tol` yards from the piece that replaces it. Pieces that do not merge are kept as they are. Entries
-- that are not four finite numbers, and pieces of no length, are dropped. Returns a new list. Yields through GN.Slice inside a job.
Source.MERGE_OFFSET, Source.MERGE_GAP = 0.25, 0.5
-- Whether a value is a real number a wall can have. The walls come from the atlas, so this leaves out the client's secret-value check of GN.Finite.
local function real(v) return type(v) == "number" and v > -1e9 and v < 1e9 end
local GRID = 4   -- yards a side of the cells that find the pieces near one another
function Source.Merge(list, tol, gap)
  local out = {}
  if type(list) ~= "table" then return out end
  if not (GN.Finite(tol) and tol >= 0) then tol = Source.MERGE_OFFSET end
  if not (GN.Finite(gap) and gap >= 0) then gap = Source.MERGE_GAP end
  local segs, order = {}, {}
  for _, e in ipairs(list) do
    if type(e) == "table" and real(e[1]) and real(e[2]) and real(e[3]) and real(e[4]) then
      local dx, dy = e[3] - e[1], e[4] - e[2]
      local len = math.sqrt(dx * dx + dy * dy)
      if len > 1e-6 then
        local k = #segs + 1
        segs[k] = { e[1], e[2], e[3], e[4], len = len, ux = dx / len, uy = dy / len }
        order[k] = k
      end
    end
  end
  local n = #segs
  table.sort(order, function(a, b) if segs[a].len ~= segs[b].len then return segs[a].len > segs[b].len end return a < b end)
  local grid = {}
  local function key(ix, iy) return ix * 100003 + iy end
  for i = 1, n do
    local e = segs[i]
    for ix = floor((math.min(e[1], e[3]) - gap) / GRID), floor((math.max(e[1], e[3]) + gap) / GRID) do
      for iy = floor((math.min(e[2], e[4]) - gap) / GRID), floor((math.max(e[2], e[4]) + gap) / GRID) do
        local k = key(ix, iy)
        local bucket = grid[k]
        if not bucket then bucket = {}; grid[k] = bucket end
        bucket[#bucket + 1] = i
      end
    end
  end
  local dead, done = {}, {}
  for at, a in ipairs(order) do
    if not dead[a] then
      done[a] = true
      local e = segs[a]
      local ox, oy, ux, uy = e[1], e[2], e.ux, e.uy
      local t0, t1, merged, grew = 0, e.len, false, true
      while grew do
        grew = false
        local ax, ay, bx, by = ox + ux * t0, oy + uy * t0, ox + ux * t1, oy + uy * t1
        for ix = floor((math.min(ax, bx) - gap) / GRID), floor((math.max(ax, bx) + gap) / GRID) do
          for iy = floor((math.min(ay, by) - gap) / GRID), floor((math.max(ay, by) + gap) / GRID) do
            local bucket = grid[key(ix, iy)]
            for _, j in ipairs(bucket or {}) do
              if not dead[j] and not done[j] then
                local f = segs[j]
                local d1 = (f[1] - ox) * -uy + (f[2] - oy) * ux
                local d2 = (f[3] - ox) * -uy + (f[4] - oy) * ux
                if d1 <= tol and d1 >= -tol and d2 <= tol and d2 >= -tol then
                  local p1 = (f[1] - ox) * ux + (f[2] - oy) * uy
                  local p2 = (f[3] - ox) * ux + (f[4] - oy) * uy
                  local lo, hi = math.min(p1, p2), math.max(p1, p2)
                  if lo <= t1 + gap and hi >= t0 - gap then
                    dead[j], merged, grew = true, true, true
                    if lo < t0 then t0 = lo end
                    if hi > t1 then t1 = hi end
                  end
                end
              end
            end
          end
        end
      end
      if merged then out[#out + 1] = { ox + ux * t0, oy + uy * t0, ox + ux * t1, oy + uy * t1 } else out[#out + 1] = { e[1], e[2], e[3], e[4] } end
      if at % 64 == 0 then GN.Slice() end
    end
  end
  return out
end

-- The lines of the square of `size` yards round (cx, cy), which is a block of the atlas (the radar's cell): { walls, floors, edges, contours, index, streets, sindex, fill }, each but
-- `fill` a list of segments { x1, y1, x2, y2 } in world yards: `walls` the walls on the main walkable level, `floors` the walls
-- of the other floors, `edges` the edge of the ground that cannot be walked, `contours` the terrain's contour lines and `index` every fifth of them, `streets` the contour lines of
-- the street surface and `sindex` every fifth of them, `fill` the picture of the unwalkable ground: { file, left, right, top, bottom } (a texture and the part of it
-- that is this square), or nil when there is none. Empty lists where the atlas has no block. `detail` thins what is drawn faintly (never the walls on the main level or the edges of the ground, nor the index
-- lines): "full" gives everything; "balanced" leaves out the odd levels of the plain contour and street lines and the walls of other floors under FLOOR_MIN.balanced yards;
-- "light" leaves out all plain contour and street lines and the walls of other floors under FLOOR_MIN.light yards. Anything else is "full". With `merge` the walls and the walls of other floors
-- go through Source.Merge first (before the short ones are left out). `props` are the outlines of trees, tents, rocks and other solid things and `dots` the small ones, { x, y, radius }; `roads` are the edges of the roads.
-- `want` ({ walls, floors, contours, streets, props, roads = true or false }) leaves the lists of a layer that is not wanted empty
-- (`walls` covers the edges too), so layers that are off cost nothing; nil gives every layer. Yields through GN.Slice inside a job.
Source.FLOOR_MIN = { balanced = 2, light = 4 }
function Source.Lines(map, cx, cy, size, detail, merge, want)
  local out = { walls = {}, floors = {}, edges = {}, contours = {}, index = {}, streets = {}, sindex = {}, props = {}, dots = {}, roads = {} }
  if not (GN.GoodNumber(map) and GN.GoodXY(cx, cy) and size == Atlas.BLOCK) then return out end
  local b = Atlas.Block(map, floor(cx / size), floor(cy / size))
  if not want or want.props then
    local p = Atlas.Props(map, floor(cx / size), floor(cy / size))
    if p then out.props, out.dots = p.lines, p.dots end
  end
  if not want or want.roads then
    local p = Atlas.Roads(map, floor(cx / size), floor(cy / size))
    if p then out.roads = p.lines end
  end
  if not b then return out end
  -- the walls of a packed list (four numbers each) as a list of segments, merged when asked, without those shorter than `shortest` yards (all are kept when that is nil)
  local function flat(src, n, shortest)
    local list = {}
    for i = 1, n do
      local k = i * 4
      list[i] = { src[k - 3], src[k - 2], src[k - 1], src[k] }
      if i % 512 == 0 then GN.Slice() end
    end
    if merge then list = Source.Merge(list) end
    if not shortest then return list end
    local kept, least = {}, shortest ^ 2
    for _, w in ipairs(list) do
      local dx, dy = w[3] - w[1], w[4] - w[2]
      if dx * dx + dy * dy >= least then kept[#kept + 1] = w end
    end
    return kept
  end
  if not want or want.walls then out.walls = flat(b.w, b.nw) end
  if not want or want.floors then out.floors = flat(b.w2, b.nw2, Source.FLOOR_MIN[detail]) end
  if b.fill == 1 then
    local file, l, r, t, bt = Atlas.FillImage(map, floor(cx / size), floor(cy / size))
    if file then out.fill = { file = file, l, r, t, bt } end
  end
  local function chains(lines, plain, marked)
    local n, m = #plain, marked and #marked or 0
    for _, line in ipairs(lines) do
      local list, at = plain, n
      local drawn = true
      if marked then
        if line.level % Atlas.INDEX_EVERY == 0 then list, at = marked, m
        elseif detail == "light" or (detail == "balanced" and line.level % 2 ~= 0) then drawn = false end
      end
      if drawn then
        for k = 1, line.n - 1 do at = at + 1; list[at] = { line[2 * k - 1], line[2 * k], line[2 * k + 1], line[2 * k + 2] } end
        if list == plain then n = at else m = at end
      end
    end
    GN.Slice()
  end
  if not want or want.walls then chains(b.edges, out.edges) end
  if not want or want.contours then chains(Atlas.Levels(b, "contours"), out.contours, out.index) end
  if not want or want.streets then chains(Atlas.Levels(b, "streets"), out.streets, out.sindex) end
  return out
end

-- Route providers -------------------------------------------------------------------------------------------------------------
-- Supported route addons in priority order (Grand Navigator by default). Each entry has:
--   id: saved option key, addon: folder name, label: display name, url: CurseForge path,
--   get(): returns the loaded API table or nil, routes(api, map): appends { points = ..., color = ... } into out.
local function getSPF()
  local core = GN.Global("ForeverCore")
  local kit = type(core) == "table" and core.APIKit
  if kit and kit.Addons then
    local ok, list = pcall(kit.Addons)
    if ok and type(list) == "table" then
      for _, e in ipairs(list) do
        if e.name == "ShortestPathForever" and type(e.api) == "table" then return e.api end
      end
    end
  end
  local spf = GN.Global("ShortestPathForever")
  if type(spf) == "table" and type(spf.API) == "table" then return spf.API end
  return nil
end

local function routesGN(api, map, out)
  if type(api.OverlayRoutes) ~= "function" then return end
  local ok, list = pcall(api.OverlayRoutes, map)
  if ok and type(list) == "table" then
    for i = 1, #list do out[#out + 1] = list[i] end
  end
end

local function routesSPF(api, map, out)
  if type(api.Guidance) == "function" then
    local ok, g = pcall(api.Guidance)
    if ok and type(g) == "table" and type(g.waypoints) == "table" and #g.waypoints >= 1 then
      local pts = {}
      local idx = type(g.index) == "number" and g.index >= 1 and g.index or 1
      local startAt = idx > 1 and (idx - 1) or 1
      if idx == 1 then
        local pm, px, py = GN.PlayerWorld()
        if pm == map and GN.GoodXY(px, py) then pts[#pts + 1] = { x = px, y = py } end
      end
      for i = startAt, #g.waypoints do
        local w = g.waypoints[i]
        if type(w) == "table" and w.map and w.x and w.y then
          local c, wx, wy = GN.World(w.map, w.x, w.y)
          if c == map and GN.GoodXY(wx, wy) then pts[#pts + 1] = { x = wx, y = wy } end
        end
      end
      if #pts >= 2 then
        out[#out + 1] = { points = pts }
        return
      end
    end
  end
  if type(api.Journey) == "function" then
    local ok, j = pcall(api.Journey)
    if ok and type(j) == "table" and type(j.legs) == "table" then
      for _, leg in ipairs(j.legs) do
        local f, t = leg.from, leg.to
        if type(f) == "table" and type(t) == "table" then
          local c1, x1, y1 = GN.World(f.map, f.x, f.y)
          local c2, x2, y2 = GN.World(t.map, t.x, t.y)
          if c1 == map and c2 == map and GN.GoodXY(x1, y1) and GN.GoodXY(x2, y2) then
            out[#out + 1] = { points = { { x = x1, y = y1 }, { x = x2, y = y2 } } }
          end
        end
      end
    end
  end
end

local function routesPathlab(api, map, out)
  if type(api.GetRoute) ~= "function" then return end
  local ok, legs = pcall(api.GetRoute)
  if not (ok and type(legs) == "table") then return end
  for _, leg in ipairs(legs) do
    if type(leg) == "table" and leg.map == map and type(leg.points) == "table" and #leg.points >= 2 then
      out[#out + 1] = { points = leg.points }
    end
  end
end

local function routesPolestar(nav, map, out)
  if type(nav.GetRouteGeometry) ~= "function" then return end
  local ok, geom = pcall(nav.GetRouteGeometry)
  if not (ok and type(geom) == "table" and type(geom.legs) == "table") then return end
  for _, leg in ipairs(geom.legs) do
    if type(leg) == "table" and type(leg.pts) == "table" and #leg.pts >= 2 then
      local pts = {}
      for _, p in ipairs(leg.pts) do
        if type(p) == "table" and p[1] == map and GN.GoodXY(p[2], p[3]) then
          pts[#pts + 1] = { x = p[2], y = p[3] }
        end
      end
      if #pts >= 2 then out[#out + 1] = { points = pts } end
    end
  end
end

Source.PROVIDERS = {
  { id = "gn", addon = "GrandNavigator", label = "Grand Navigator", url = "curseforge.com/wow/addons/grand-navigator",
    get = function() local a = GN.Global("GrandNavigatorAPI"); return type(a) == "table" and type(a.OverlayRoutes) == "function" and a or nil end,
    routes = routesGN },
  { id = "spf", addon = "ShortestPathForever", label = "Shortest Path Forever", url = "curseforge.com/wow/addons/shortest-path-forever",
    get = getSPF,
    routes = routesSPF },
  { id = "pathlab", addon = "Pathlab", label = "PathLab", url = "curseforge.com/wow/addons/pathlab-precision-pathfinding",
    get = function() local a = GN.Global("PathlabAPI"); return type(a) == "table" and type(a.GetRoute) == "function" and a or nil end,
    routes = routesPathlab },
  { id = "polestar", addon = "Polestar", label = "Polestar", url = "curseforge.com/wow/addons/polestar",
    get = function() local p = GN.Global("Polestar"); return type(p) == "table" and type(p.Nav) == "table" and type(p.Nav.GetRouteGeometry) == "function" and p.Nav or nil end,
    routes = routesPolestar },
}

local function addonEnabled(name)
  local ca = GN.Global("C_AddOns")
  local un = GN.Global("UnitName")
  if not (ca and ca.GetAddOnEnableState) then return false end
  local who = un and select(2, pcall(un, "player")) or nil
  local ok, st = pcall(ca.GetAddOnEnableState, name, who)
  return ok and type(st) == "number" and st > 0
end

-- Providers whose API is loaded right now, in priority order.
function Source.Available()
  local out = {}
  for _, p in ipairs(Source.PROVIDERS) do
    if p.get() then out[#out + 1] = p end
  end
  return out
end

-- Saved route provider preference: "auto" (Grand Navigator first), a provider id, or "off".
function Source.Choice()
  local c = GN.DB().opts.radarRouteSource
  if c == "off" then return "off" end
  for _, p in ipairs(Source.PROVIDERS) do if p.id == c then return c end end
  return "auto"
end

function Source.SetChoice(id)
  if id == "off" then
    GN.DB().opts.radarRouteSource = "off"
  else
    local valid = false
    for _, p in ipairs(Source.PROVIDERS) do if p.id == id then valid = true; break end end
    GN.DB().opts.radarRouteSource = valid and id or nil
  end
  if GN.Radar and GN.Radar.RefreshRoute then GN.Radar.RefreshRoute() end
  return Source.Choice()
end

-- Active provider table, or nil when off or none is available.
function Source.Active()
  local choice = Source.Choice()
  if choice == "off" then return nil end
  if choice ~= "auto" then
    for _, p in ipairs(Source.PROVIDERS) do if p.id == choice and p.get() then return p end end
  end
  for _, p in ipairs(Source.PROVIDERS) do if p.get() then return p end end
end

function Source.ActiveLabel()
  local choice = Source.Choice()
  if choice == "off" then return L["Off"] end
  local act = Source.Active()
  if choice == "auto" then
    return act and string.format(L["Auto (%s)"], act.label) or L["Auto (None)"]
  end
  return act and act.label or string.format(L["%s (off)"], choice)
end

function Source.WarnOn() return GN.DB().opts.radarRouteWarn ~= false end
function Source.SetWarn(on)
  if on == false then GN.DB().opts.radarRouteWarn = false else GN.DB().opts.radarRouteWarn = nil end
  return Source.WarnOn()
end

-- Routes to draw: reads the active route provider (Grand Navigator by default, or Shortest Path Forever, PathLab, Polestar),
-- plus any test layers on Source.extraRoutes.
function Source.Routes(map)
  local out = {}
  local prov = Source.Active()
  if prov then
    local api = prov.get()
    if api then pcall(prov.routes, api, map, out) end
  end
  if type(Source.extraRoutes) == "table" then
    for _, layer in pairs(Source.extraRoutes) do
      if type(layer.points) == "table" and (layer.map == nil or layer.map == map) then
        out[#out + 1] = { points = layer.points, color = layer.color }
      end
    end
  end
  return out
end

-- One-line chat warning at login when more than one route provider addon is enabled/loaded.
local function warnMultiple()
  if not Source.WarnOn() then return end
  local seen, names = {}, {}
  for _, p in ipairs(Source.PROVIDERS) do
    if p.get() or addonEnabled(p.addon) then
      if not seen[p.id] then seen[p.id] = true; names[#names + 1] = p.label end
    end
  end
  if #names < 2 then return end
  local act = Source.Active()
  local list = table.concat(names, ", ")
  if act then
    GN.Print(L["|cffffb84dMultiple route addons detected (%s).|r Using %s on the radar. Change it in /gradar or disable extras."], list, act.label)
  else
    GN.Print(L["|cffffb84dMultiple route addons detected (%s).|r Using none on the radar. Change it in /gradar or disable extras."], list)
  end
end

GN.On("PLAYER_LOGIN", function()
  local ct = GN.Global("C_Timer")
  if ct and ct.After then ct.After(6, warnMultiple) end
end)

local ok, why = GN.Radar.SetSource(Source)
if not ok then GN.Fail("radar source", "the radar lacks " .. tostring(why)) end
