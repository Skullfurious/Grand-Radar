-- Grand Radar: standalone LibQuestieDB bridge (QuestieDB contract 2) for quest givers, turn-ins, objectives, and service NPCs.
-- Reads QuestieDB live with zero copied entity data; returns nil cleanly when QuestieDB is absent or still loading.

local GR = GrandRadar
local QDB = {}
GR.QDB = QDB

QDB.CONTRACT = 2
QDB.MAX_POINTS = 400

local function tableFrom(source)
  if type(source) == "table" then return source end
  local chunk = type(source) == "string" and loadstring(source)
  if not chunk then return nil end
  if setfenv then setfenv(chunk, {}) end
  local ok, value = pcall(chunk)
  return ok and type(value) == "table" and value or nil
end

local fit
function QDB.Forget() fit = nil end

function QDB.Fit()
  if fit then return fit end
  local lib = GR.Global("LibQuestieDB")
  if lib == nil then return nil, "missing" end
  if type(lib) ~= "table" or type(lib.RequireContract) ~= "function" then return nil, "failed" end
  local Q = GR.Global("Questie")
  if type(Q) == "table" and type(Q.API) == "table" and Q.API.isReady == false then return nil, "waiting" end
  local ok, fits = pcall(lib.RequireContract, QDB.CONTRACT)
  if not (ok and fits) then return nil, "failed" end
  local support = lib.Support
  local zoneDB
  if type(support) == "table" and type(support.Get) == "function" then
    local ok2, got = pcall(support.Get, "ZoneDB")
    zoneDB = ok2 and got or nil
  end
  local private = type(zoneDB) == "table" and zoneDB.private
  if type(private) ~= "table" then return nil, "failed" end
  local area, parent = tableFrom(private.areaIdToUiMapId), tableFrom(private.subZoneToParentZone)
  local flags = type(lib.Enum) == "table" and lib.Enum.npcFlags
  if not (area and parent and type(flags) == "table") then return nil, "failed" end
  for _, name in ipairs({ "Quest", "Npc", "Object", "Item" }) do
    if type(lib[name]) ~= "table" then return nil, "failed" end
  end
  if type(lib.Npc.GetAllIds) ~= "function" or type(lib.Npc.spawns) ~= "function" then return nil, "failed" end
  fit = {
    lib = lib, flags = flags, area = area, parent = parent,
    areaOver = tableFrom(private.areaIdToUiMapIdOverride) or {}, parentOver = tableFrom(private.subZoneToParentZoneOverride) or {},
  }
  return fit
end

function QDB.UiMap(area)
  local f = QDB.Fit()
  if not (f and type(area) == "number") then return nil end
  local id = area
  for _ = 1, 3 do
    local ui = f.areaOver[id]
    if ui == nil then ui = f.area[id] end
    if type(ui) == "number" then return ui > 0 and ui or nil end
    id = f.parentOver[id] or f.parent[id]
    if type(id) ~= "number" then return nil end
  end
end

function QDB.Points(spawns, out)
  if type(out) ~= "table" then out = {} end
  if type(spawns) ~= "table" then return out end
  local n = #out
  for area, list in pairs(spawns) do
    local ui = QDB.UiMap(area)
    if ui and type(list) == "table" then
      for _, c in ipairs(list) do
        if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and c[1] >= 0 and c[1] <= 100 and c[2] >= 0 and c[2] <= 100 then
          local map, x, y = GR.World(ui, c[1] / 100, c[2] / 100)
          if map and GR.GoodXY(x, y) then
            out[#out + 1] = { map = map, x = x, y = y }
            n = n + 1
            if n >= QDB.MAX_POINTS then return out end
          end
        end
      end
    end
  end
  return out
end

local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok then return v end
end

function QDB.NpcPoints(id, out)
  local f = QDB.Fit()
  if not f then return type(out) == "table" and out or {} end
  return QDB.Points(call(f.lib.Npc.spawns, id), out)
end

function QDB.ObjectPoints(id, out)
  local f = QDB.Fit()
  if not f then return type(out) == "table" and out or {} end
  return QDB.Points(call(f.lib.Object.spawns, id), out)
end

-- Quest objective / turn-in points from QuestieDB (used by Places.lua so GrandRadar works standalone without GrandNavigator).
function QDB.QuestState(questID)
  local ql = GR.Global("C_QuestLog")
  if not (ql and ql.GetQuestObjectives and type(questID) == "number") then return "" end
  local objs = call(ql.GetQuestObjectives, questID)
  if type(objs) ~= "table" then return "" end
  local parts = {}
  for i = 1, #objs do parts[i] = objs[i].finished and "1" or "0" end
  return table.concat(parts)
end

function QDB.QuestTitle(questID)
  local ql = GR.Global("C_QuestLog")
  local t = ql and ql.GetTitleForQuestID and call(ql.GetTitleForQuestID, questID)
  if type(t) == "string" and t ~= "" then return t end
  local f = QDB.Fit()
  return f and call(f.lib.Quest.name, questID) or nil
end

function QDB.QuestPoints(questID, complete)
  local f = QDB.Fit()
  if not (f and type(questID) == "number") then return nil end
  local lib = f.lib
  local out = {}
  if complete then
    local fin = call(lib.Quest.finishedBy, questID)
    if type(fin) == "table" then
      for _, id in ipairs(fin[1] or {}) do QDB.NpcPoints(id, out) end
      for _, id in ipairs(fin[2] or {}) do QDB.ObjectPoints(id, out) end
      local firstNpc = fin[1] and fin[1][1]
      local name = firstNpc and call(lib.Npc.name, firstNpc) or nil
      return out, name
    end
    return out
  end
  local objs = call(lib.Quest.objectives, questID)
  if type(objs) == "table" then
    for _, e in ipairs(objs[1] or {}) do
      local id = type(e) == "table" and e[1] or e
      if type(id) == "number" then QDB.NpcPoints(id, out) end
    end
    for _, e in ipairs(objs[2] or {}) do
      local id = type(e) == "table" and e[1] or e
      if type(id) == "number" then QDB.ObjectPoints(id, out) end
    end
    for _, e in ipairs(objs[3] or {}) do
      local itemId = type(e) == "table" and e[1] or e
      if type(itemId) == "number" then
        for _, id in ipairs(call(lib.Item.npcDrops, itemId) or {}) do QDB.NpcPoints(id, out) end
        for _, id in ipairs(call(lib.Item.objectDrops, itemId) or {}) do QDB.ObjectPoints(id, out) end
      end
    end
  end
  return out
end
