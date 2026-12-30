-- Grand Radar places: what the radar marks around you. Four sorts, each with its own switch (`radarGivers`, `radarObjectives`, `radarServices`, `radarNames`):
--   give      a quest you can take now stands here (a quest giver whose quests pass the checks of Places.Available)
--   turnin    a quest in your log that is complete is handed in here
--   objective a place for something still to do in a quest in your log
--   a service kind (repair, inn, flight, bank, auction, stable, battle, vendor, trainer, spirit): a service NPC of your faction
-- Everything is read from QuestieDB (QuestieBridge.lua) while the game runs and kept in memory only. The NPCs of the player's continent are read once, in
-- slices over some frames, into a grid of 128 yard cells; what is near the player is then looked up in a few cells, so asking again and again costs little.
-- Which quests count as available is worked out for the NPCs near the player only, and again when the quest log or the level changes.

local GN = GrandRadar
local QDB = GN.QDB
local SERVICE_KINDS = {
  repair = "REPAIR", inn = "INNKEEPER", flight = "FLIGHT_MASTER", bank = "BANKER", auction = "AUCTIONEER",
  stable = "STABLEMASTER", battle = "BATTLEMASTER", vendor = "VENDOR", trainer = "TRAINER", spirit = "SPIRIT_HEALER",
}
local SERVICE_ORDER = { "repair", "inn", "flight", "bank", "auction", "stable", "battle", "vendor", "trainer", "spirit" }
local sqrt, floor, lower, min = math.sqrt, math.floor, string.lower, math.min

local Places = {}
GN.Places = Places

Places.CELL = 128        -- yards: the side of a grid cell
Places.MAX_SPAWNS = 8    -- spawn points kept per NPC
Places.MAX_MARKS = 90    -- marks given back at once: the nearest ones
Places.MAX_OBJECTIVES = 50  -- of them, at most this many objective places
Places.TRIVIAL = 8       -- a quest this many levels below you is not offered
Places.SLICE = 40        -- NPCs read between two checks of the frame budget
Places.PRIORITY = { turnin = 1, give = 2, objective = 4 } -- lower wins when two marks lie on one spot; a service is 3

-- The switches ---------------------------------------------------------------------------------------------------------------------------
local KEYS = { givers = "radarGivers", objectives = "radarObjectives", services = "radarServices", names = "radarNames" }
Places.SWITCHES = { "givers", "objectives", "services", "names" }
local version = 0         -- changes when the answer of Near may have changed (a switch, the quest log, the level)
function Places.Version() return version end
-- Whether a sort of mark is drawn: all are on until switched off. A name that is not a switch is off.
function Places.On(kind)
  local key = KEYS[kind]
  return key ~= nil and GN.DB().opts[key] ~= false
end
-- Switches a sort on or off; a default (on) is not saved. Returns what is now in force, or false and a reason for a name that is not a switch.
function Places.Set(kind, on)
  local key = KEYS[kind]
  if not key then return false, "no such switch" end
  if on then GN.DB().opts[key] = nil else GN.DB().opts[key] = false end
  version = version + 1
  return Places.On(kind)
end

-- The player -----------------------------------------------------------------------------------------------------------------------------
local function playerFaction()
  local fg = GN.Global("UnitFactionGroup")
  local f = fg and fg("player")
  if f == "Alliance" then return "A" elseif f == "Horde" then return "H" end
end
local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok then return v end
end
-- A mask holds a one-bit mask: the bit is set.
local function holds(mask, bit)
  if type(mask) ~= "number" or type(bit) ~= "number" or not GN.Finite(mask) or not GN.Finite(bit) or bit <= 0 then return false end
  return floor(mask / bit) % 2 == 1
end

-- What decides whether a quest is for the player: level, race and class bit. nil fields are unknown and do not rule a quest out.
local function who()
  local level, race, class
  local ul = GN.Global("UnitLevel")
  level = ul and call(ul, "player")
  local ur = GN.Global("UnitRace")
  if ur then local ok, _, _, id = pcall(ur, "player"); race = ok and id or nil end
  local uc = GN.Global("UnitClass")
  if uc then local ok, _, token = pcall(uc, "player"); class = ok and token or nil end
  return type(level) == "number" and level or nil, race, class
end

-- The log and the quests done ----------------------------------------------------------------------------------------------------------------
local logSet, logList      -- quest id -> true; list of { id, complete } in log order; both rebuilt when the log changes
local function readLog()
  if logList then return end
  logSet, logList = {}, {}
  local ql = GN.Global("C_QuestLog")
  local count = ql and call(ql.GetNumQuestLogEntries)
  local info = ql and ql.GetInfo
  if type(count) ~= "number" or not info then return end
  for i = 1, min(count, 100) do
    local q = call(info, i)
    local id = type(q) == "table" and not q.isHeader and q.questID
    if type(id) == "number" and GN.Finite(id) and id > 0 then
      logSet[id] = true
      local complete = ql.IsComplete and call(ql.IsComplete, id) == true
      logList[#logList + 1] = { id = id, complete = complete }
    end
  end
end
local function flagged(id)
  local ql = GN.Global("C_QuestLog")
  return ql and call(ql.IsQuestFlaggedCompleted, id) == true
end

-- Whether a quest is offered to the player now: not in the log, not done, the level, race and class right, a quest before it done (any one of the single ones, all of
-- the group), and none of the quests it excludes done or in the log. Returns true, or false and the first rule that failed.
function Places.Available(id)
  local f = QDB.Fit()
  if not f then return false, "no data" end
  readLog()
  if logSet[id] then return false, "in the log" end
  if flagged(id) then return false, "done" end
  local lib = f.lib
  local level, race, class = who()
  if level then
    local need = call(lib.Quest.requiredLevel, id)
    if type(need) == "number" and need > level then return false, "level" end
    local most = call(lib.Quest.requiredMaxLevel, id)
    if type(most) == "number" and most > 0 and level > most then return false, "too high a level" end
    local ql = call(lib.Quest.questLevel, id)
    if type(ql) == "number" and ql > 0 and level - ql > Places.TRIVIAL then return false, "trivial" end
  end
  local enum = f.lib.Enum
  local races = call(lib.Quest.requiredRaces, id)
  if type(races) == "number" and races > 0 and race and type(enum) == "table" and type(enum.raceMaskById) == "table" then
    local bit = enum.raceMaskById[race]
    if bit and not holds(races, bit) then return false, "race" end
  end
  local classes = call(lib.Quest.requiredClasses, id)
  if type(classes) == "number" and classes > 0 and class and type(enum) == "table" and type(enum.classKeys) == "table" then
    local bit = enum.classKeys[class]
    if bit and not holds(classes, bit) then return false, "class" end
  end
  local single = call(lib.Quest.preQuestSingle, id)
  if type(single) == "table" and #single > 0 then
    local any = false
    for _, q in ipairs(single) do if flagged(q) then any = true break end end
    if not any then return false, "a quest before it" end
  end
  local group = call(lib.Quest.preQuestGroup, id)
  if type(group) == "table" then
    for _, q in ipairs(group) do if not flagged(q) then return false, "quests before it" end end
  end
  local excl = call(lib.Quest.exclusiveTo, id)
  if type(excl) == "table" then
    for _, q in ipairs(excl) do if flagged(q) or logSet[q] then return false, "excluded" end end
  end
  return true
end

-- The NPC grid ------------------------------------------------------------------------------------------------------------------------------
local grid, gridMap, building       -- [cell key] = list of { e = npc entry, x, y }; the map it is for; the job reading it
local uiCont = {}                   -- uiMapID -> continent map ID, to skip off-continent spawns in O(1)
local function key(cx, cy) return (cx + 600) * 2048 + (cy + 600) end
local function cellOf(v) return floor(v / Places.CELL) end

-- Whether an NPC starts a quest. QuestieDB lacks the quest giver flag of several hundred NPCs that do (most of what Forever added), so the list of quests is asked too.
local function startsQuests(lib, id, flags, giver)
  if giver and holds(flags, giver) then return true end
  local list = call(lib.Npc.questStarts, id)
  return type(list) == "table" and #list > 0
end

-- Reads every NPC with a service or a quest to give that is friendly to the player's faction and stands on `map`.
-- Populates `cells` incrementally so nearby icons appear while scanning, and skips off-continent uiMapIDs via `uiCont`. Run inside GN.Run.
local function build(map, cells)
  local f, why = QDB.Fit()
  if not f then return nil, why end
  local lib, flagOf = f.lib, f.flags
  local masks = {}
  for kind, flag in pairs(SERVICE_KINDS) do
    if type(flagOf[flag]) == "number" and flagOf[flag] > 0 then masks[kind] = flagOf[flag] end
  end
  local giver = type(flagOf.QUEST_GIVER) == "number" and flagOf.QUEST_GIVER or nil
  local ids = call(lib.Npc.GetAllIds)
  if type(ids) ~= "table" then return nil, "failed" end
  local mine = playerFaction()
  local dirty = false
  for i = 1, #ids do
    local id = ids[i]
    local flags = call(lib.Npc.npcFlags, id)
    if type(flags) == "number" then
      local kind
      for _, k in ipairs(SERVICE_ORDER) do
        if masks[k] and holds(flags, masks[k]) then kind = k break end
      end
      local gives = startsQuests(lib, id, flags, giver)
      if kind or gives then
        local fac = call(lib.Npc.friendlyToFaction, id)
        if not (mine and type(fac) == "string" and fac ~= "AH" and fac ~= mine) then
          local spawns = call(lib.Npc.spawns, id)
          if type(spawns) == "table" then
            local e, added = nil, 0
            for area, list in pairs(spawns) do
              local ui = QDB.UiMap(area)
              if ui and type(list) == "table" then
                local known = uiCont[ui]
                if known == nil or known == map then
                  for _, c in ipairs(list) do
                    if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and c[1] >= 0 and c[1] <= 100 and c[2] >= 0 and c[2] <= 100 then
                      local pm, px, py = GN.World(ui, c[1] / 100, c[2] / 100)
                      if type(pm) == "number" then
                        if known == nil then known = pm; uiCont[ui] = pm end
                        if pm ~= map then break end
                        if GN.GoodXY(px, py) then
                          if not e then
                            local name, sub = call(lib.Npc.name, id), call(lib.Npc.subName, id)
                            e = { id = id, kind = kind, gives = gives, name = type(name) == "string" and name or ("npc " .. id), sub = type(sub) == "string" and sub or nil }
                          end
                          local k = key(cellOf(px), cellOf(py))
                          local clist = cells[k]
                          if not clist then clist = {}; cells[k] = clist end
                          clist[#clist + 1] = { e = e, x = px, y = py }
                          added = added + 1
                          dirty = true
                          if added >= Places.MAX_SPAWNS then break end
                        end
                      end
                    end
                  end
                  if added >= Places.MAX_SPAWNS then break end
                end
              end
            end
          end
        end
      end
    end
    if i % Places.SLICE == 0 then
      if dirty then dirty = false; version = version + 1 end
      GN.Slice()
    end
  end
  return cells
end

-- Whether the NPC grid for `map` (or any map when omitted) is currently being built.
function Places.Building(map)
  return building ~= nil and (map == nil or building.map == map)
end

-- Starts reading the NPCs of `map` with high priority when they are not read or being read.
-- Returns true once a live grid (complete or streaming) is available for `map`.
function Places.Ensure(map)
  if type(map) ~= "number" then return false end
  if grid and gridMap == map and not building then return true end
  if building and building.map == map then return grid ~= nil and gridMap == map end
  if not QDB.Fit() then return false end
  if building then GN.Cancel(building.job); building = nil end
  local cells = {}
  grid, gridMap = cells, map
  local rec = { map = map, cells = cells }
  rec.job = GN.Run(function() return build(map, cells) end, function(ok, res)
    if building == rec then building = nil end
    if rec.job and rec.job.cancelled then
      if grid == cells then grid, gridMap = nil, nil end
      return
    end
    if ok and type(res) == "table" then
      grid, gridMap = res, map
      version = version + 1
    elseif grid == cells then
      grid, gridMap = nil, nil
    end
  end, true)
  building = rec
  return true
end
-- Drops what was read (the player's faction or QuestieDB changed).
function Places.Forget()
  grid, gridMap = nil, nil
  uiCont = {}
  if building then GN.Cancel(building.job); building = nil end
  logSet, logList = nil, nil
  version = version + 1
end

-- Quest and level changes: what is available and what is to do must be worked out again. The log fires its event at every step of an objective, so that
-- event only counts when the quests in the log, or which of them are complete, differ from the last time.
local objectiveCache = {}   -- quest id -> { state, complete, points, name, title }
local logSig
local seenLevel             -- the player's level the last time Near looked
local recheckAt             -- when to work the offered quests out once more after a quest event
Places.RECHECK = 1.5        -- seconds after a quest event: the client can say for a moment that a quest just handed in is not done
local function changed()
  logSet, logList, logSig = nil, nil, nil
  objectiveCache = {}
  version = version + 1
end
Places.Changed = changed
-- A quest was taken, dropped or handed in. The places of the other quests are the same as before, so they are kept (working out every quest again takes thousands of
-- map lookups in one frame); only entries that came back without places or a title are asked for again.
local function questsChanged()
  logSet, logList, logSig = nil, nil, nil
  for id, c in pairs(objectiveCache) do
    if not (c.title and c.points and #c.points > 0) then objectiveCache[id] = nil end
  end
  version = version + 1
  recheckAt = GetTime() + Places.RECHECK
end
-- Drops the remembered answers of `offers` when they may be out of date without an event to say so: the level is another (UnitLevel can still give the old one during
-- PLAYER_LEVEL_UP, and an answer worked out then would hide a quest until the next quest event), or the second look after a quest event is due.
local function refreshOffers()
  local ul = GN.Global("UnitLevel")
  local level = ul and call(ul, "player")
  if type(level) == "number" and GN.Finite(level) and level ~= seenLevel then
    if seenLevel then version = version + 1 end
    seenLevel = level
  end
  if recheckAt and GetTime() >= recheckAt then recheckAt = nil; version = version + 1 end
end
local function logChanged()
  logSet, logList = nil, nil
  readLog()
  local parts = {}
  for _, q in ipairs(logList) do parts[#parts + 1] = q.id .. (q.complete and "c" or "i") end
  local sig = table.concat(parts, ",")
  if sig ~= logSig then logSig = sig; version = version + 1 end
end
GN.On("QUEST_LOG_UPDATE", logChanged)
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do GN.On(ev, questsChanged) end
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do GN.On(ev, changed) end

-- Near ------------------------------------------------------------------------------------------------------------------------------------------
local starts = {}   -- npc id -> { epoch, title } : the first quest of the NPC that is available, or false
local startsAt = -1
-- The title of the first quest the NPC offers that passes Places.Available, or nil.
local function offers(e, f)
  if startsAt ~= version then starts, startsAt = {}, version end
  local c = starts[e.id]
  if c == nil then
    c = false
    local list = call(f.lib.Npc.questStarts, e.id)
    for _, q in ipairs(type(list) == "table" and list or {}) do
      if Places.Available(q) then c = call(f.lib.Quest.name, q) or "quest"; break end
    end
    starts[e.id] = c
  end
  return c or nil
end

-- Points of a logged quest still to do or to hand in, cached until the quest changes.
local function questPoints(q)
  local state = QDB.QuestState(q.id)
  local c = objectiveCache[q.id]
  if not c or c.state ~= state or c.complete ~= q.complete then
    local points, name = QDB.QuestPoints(q.id, q.complete)
    c = { state = state, complete = q.complete, points = points, name = name, title = QDB.QuestTitle(q.id) }
    objectiveCache[q.id] = c
  end
  return c
end

local out, spot, want = {}, {}, {}
-- The marks within `radius` yards of (x, y) on `map`, nearest first, at most MAX_MARKS: { kind, x, y, name, sub, d }. One mark to a spot (a quest beats a service).
-- The table is reused: copy what is kept. Streams NPCs of the map immediately via Places.Ensure while returning active quest log marks right away.
function Places.Near(map, x, y, radius)
  for i = #out, 1, -1 do out[i] = nil end
  for k in pairs(spot) do spot[k] = nil end
  if type(map) ~= "number" or not GN.GoodXY(x, y) or type(radius) ~= "number" or not (radius > 0) then return out end
  want.givers = Places.On("givers")
  want.objectives = Places.On("objectives")
  want.services = Places.On("services")
  if not (want.givers or want.objectives or want.services) then return out end
  local f = QDB.Fit()
  if not f then return out end
  refreshOffers()
  local function add(kind, px, py, name, sub, d)
    local pri = Places.PRIORITY[kind] or 3
    local sk = floor(px / 6) * 100003 + floor(py / 6)
    local old = spot[sk]
    if old then
      if pri >= old.pri then return end
      old.kind, old.pri, old.x, old.y, old.name, old.sub, old.d = kind, pri, px, py, name, sub, d
      return
    end
    local m = { kind = kind, pri = pri, x = px, y = py, name = name, sub = sub, d = d }
    spot[sk] = m
    out[#out + 1] = m
  end
  if want.givers or want.services then
    if Places.Ensure(map) then
      local r2 = radius * radius
      local c0x, c1x, c0y, c1y = cellOf(x - radius), cellOf(x + radius), cellOf(y - radius), cellOf(y + radius)
      for cx = c0x, c1x do
        for cy = c0y, c1y do
          local list = grid[key(cx, cy)]
          for i = 1, list and #list or 0 do
            local p = list[i]
            local d2 = (p.x - x) ^ 2 + (p.y - y) ^ 2
            if d2 <= r2 then
              local e, d = p.e, sqrt(d2)
              local title = want.givers and e.gives and offers(e, f)
              if title then add("give", p.x, p.y, e.name, title, d)
              elseif want.services and e.kind then add(e.kind, p.x, p.y, e.name, e.sub, d) end
            end
          end
        end
      end
    end
  end
  if want.givers or want.objectives then
    readLog()
    local objectives = 0
    for _, q in ipairs(logList) do
      local isTurnin = q.complete
      if (isTurnin and want.givers) or (not isTurnin and want.objectives) then
        local c = questPoints(q)
        for _, p in ipairs(c.points) do
          if p.map == map then
            local dx, dy = p.x - x, p.y - y
            if dx <= radius and dx >= -radius and dy <= radius and dy >= -radius and dx * dx + dy * dy <= radius * radius then
              local d = sqrt(dx * dx + dy * dy)
              if isTurnin then add("turnin", p.x, p.y, c.title, nil, d)
              elseif objectives < Places.MAX_OBJECTIVES then objectives = objectives + 1; add("objective", p.x, p.y, c.title, nil, d) end
            end
          end
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.x < b.x end)
  for i = #out, Places.MAX_MARKS + 1, -1 do out[i] = nil end
  return out
end
