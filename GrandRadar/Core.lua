-- Grand Radar core: saved settings (GrandRadarDB, with one-time import from GrandNavigatorDB), safe client helpers,
-- secret-value guards, frame-guarded coroutine scheduler, event bus, atlas preload, and copyable text popup.

GrandRadar = GrandRadar or {}
local GR = GrandRadar

GR.version = "1.0.5"
GR.budget = 2.5           -- ms per frame ceiling for background radar layout work
GR.guardShare = 0.4       -- share of base frame time the scheduler may use
GR.hitchSlack = 8
GR.hitchMin = 0.5
GR.hitchRecover = 0.02
GR.strainedFrame = 33
GR.errors = {}
GR.errorCount = 0
GR.fakes = {}             -- test seam: offline tests override client lookups here, never by assigning to _G

local huge, max, min = math.huge, math.max, math.min

local function clock()
  if debugprofilestop then return debugprofilestop() end
  return os.clock and os.clock() * 1000 or 0
end
GR.clock = clock

-- Safe number & secret-value checks (WoW 1.60.2 / 12.1.7 parity).
local function isSecret(v)
  local fn = GR.fakes.issecretvalue -- GR.Global written out: this runs for every number checked
  if fn == nil then fn = issecretvalue end
  if type(fn) ~= "function" then return false end
  local ok, res = pcall(fn, v)
  return ok and res == true
end
function GR.Finite(v) return type(v) == "number" and not isSecret(v) and v == v and v ~= huge and v ~= -huge end
function GR.GoodNumber(v) return GR.Finite(v) end
function GR.GoodXY(x, y) return GR.Finite(x) and GR.Finite(y) and x > -50000 and x < 50000 and y > -50000 and y < 50000 end

function GR.Global(name)
  local fk = GR.fakes[name]
  if fk ~= nil then return fk ~= false and fk or nil end
  local v = _G[name]
  if v == nil then return nil end
  return v
end

function GR.Print(fmt, ...)
  local ok, msg = pcall(string.format, tostring(fmt), ...)
  local text = "|cff66ccffGR:|r " .. (ok and msg or tostring(fmt))
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(text) else print(text) end
end

function GR.Fail(where, err)
  GR.errorCount = GR.errorCount + 1
  GR.errors[#GR.errors + 1] = { at = date and date("%H:%M:%S") or "", where = tostring(where), err = tostring(err) }
  while #GR.errors > 40 do table.remove(GR.errors, 1) end
end

function GR.Guard(name, fn)
  return function(...)
    local ok, a, b, c = pcall(fn, ...)
    if not ok then GR.Fail(name, a); return nil end
    return a, b, c
  end
end

function GR.Timed(name, fn) return GR.Guard(name, fn) end
function GR.Trace() end -- quiet hook (kept for diagnostics parity)

-- Saved data: GrandRadarDB = { opts = {}, presets = {}, radarDiag = {}, migrated = bool }.
local MIGRATE_KEYS = {
  "radar", "radarScale", "radarAlpha", "radarSize", "radarRoute", "radarRouteSize", "radarBackdrop",
  "radarFill", "radarWalls", "radarFloors", "radarContours", "radarStreets", "radarWallWidth",
  "radarLineWidth", "radarIcons", "radarLabels", "radarPlayer", "radarArrow", "radarCone",
  "radarConeSize", "radarDecay", "radarBudget", "radarRecenter", "radarDrag", "radarFade",
  "radarShatter", "radarMark", "radarAt", "radarWait", "radarMerge", "radarSeam", "radarCull",
  "radarStyle", "radarDetail", "radarRecord", "radarGivers", "radarObjectives", "radarServices",
  "radarNames", "radarKeyNotice",
}
function GR.DB()
  if type(GrandRadarDB) ~= "table" then GrandRadarDB = {} end
  local db = GrandRadarDB
  if type(db.opts) ~= "table" then db.opts = {} end
  if type(db.presets) ~= "table" then db.presets = {} end
  -- One-time silent migration from GrandNavigatorDB.opts so existing users keep their tuned radar settings.
  if not db.migrated then
    db.migrated = true
    local old = type(GrandNavigatorDB) == "table" and type(GrandNavigatorDB.opts) == "table" and GrandNavigatorDB.opts
    if old then
      for _, k in ipairs(MIGRATE_KEYS) do
        if db.opts[k] == nil and old[k] ~= nil then db.opts[k] = old[k] end
      end
    end
  end
  return db
end

-- World coordinates and player state ---------------------------------------------------------------------------------------------
-- WoW world offsets (dx = north, dy = west) -> screen (east, north) in yards.
function GR.Vec(dx, dy) return -dy, dx end

function GR.World(uiMapID, u, v)
  local cm = GR.Global("C_Map")
  local cv = GR.Global("CreateVector2D")
  if not (cm and cm.GetWorldPosFromMapPos and GR.GoodNumber(uiMapID) and GR.GoodNumber(u) and GR.GoodNumber(v)) then return nil end
  local vec = cv and cv(u, v) or { x = u, y = v, GetXY = function(s) return s.x, s.y end }
  local ok, map, pos = pcall(cm.GetWorldPosFromMapPos, uiMapID, vec)
  if not (ok and type(map) == "number" and pos and pos.GetXY) then return nil end
  local ok2, x, y = pcall(pos.GetXY, pos)
  if ok2 and GR.GoodXY(x, y) then return map, x, y end
end

function GR.PlayerWorld()
  local cm = GR.Global("C_Map")
  if cm and cm.GetBestMapForUnit and cm.GetPlayerMapPosition then
    local ok, ui = pcall(cm.GetBestMapForUnit, "player")
    if ok and type(ui) == "number" then
      local ok2, pos = pcall(cm.GetPlayerMapPosition, ui, "player")
      if ok2 and pos and pos.GetXY then
        local ok3, u, v = pcall(pos.GetXY, pos)
        if ok3 and GR.GoodNumber(u) and GR.GoodNumber(v) and not (u == 0 and v == 0) then
          local map, x, y = GR.World(ui, u, v)
          if map then return map, x, y end
        end
      end
    end
  end
  local up = GR.Global("UnitPosition")
  if up then
    local ok, px, py, _, map = pcall(up, "player")
    if ok and type(map) == "number" and GR.GoodXY(px, py) then return map, px, py end
  end
end

function GR.Facing()
  local gf = GR.Global("GetPlayerFacing")
  if not gf then return nil end
  local ok, f = pcall(gf)
  if ok and GR.GoodNumber(f) then return f end
end

function GR.Restricted()
  local ii = GR.Global("IsInInstance")
  if ii then
    local ok, inInst = pcall(ii)
    if ok and inInst == true then return true, "instance" end
  end
  return false
end

GR.Env = {
  onTaxi = function()
    local ut = GR.Global("UnitOnTaxi")
    if not ut then return false end
    local ok, v = pcall(ut, "player")
    return ok and v == true
  end,
}

-- LoadOnDemand addon loader
function GR.LoadAddon(name)
  local ca = GR.Global("C_AddOns")
  if ca and ca.LoadAddOn then
    local ok, loaded = pcall(ca.LoadAddOn, name)
    return ok and loaded == true
  end
  local la = GR.Global("LoadAddOn")
  if la then
    local ok, loaded = pcall(la, name)
    return ok and loaded == true
  end
  return false
end

-- Frame-guarded coroutine scheduler ----------------------------------------------------------------------------------------------
local hitchScale, hitches, frameBase, lastJobMs = 1, 0, 16, 0
local sliceStart, sliceBudget, current = 0, GR.budget, nil
local jobs, runner, rr = {}, nil, 1

function GR.GuardOn() return GR.DB().opts.guard ~= false end
function GR.FrameBudget(base)
  local b = GR.budget
  if GR.GuardOn() then
    b = min(GR.budget, max(0.5, (base or frameBase) * GR.guardShare)) * hitchScale
  end
  return max(0.5, b)
end
function GR.Strained() return GR.GuardOn() and (hitchScale < 0.75 or frameBase > GR.strainedFrame) end
function GR.GuardInfo() return hitchScale, hitches, frameBase, GR.FrameBudget(frameBase) end
function GR.InJob() return current ~= nil end
function GR.JobShare() return GR.guardShare end
function GR.JobInfo() return #jobs, lastJobMs end

function GR.Slice()
  if not current then return end
  if clock() - sliceStart >= sliceBudget then coroutine.yield() end
end

function GR.Cancel(job)
  if type(job) == "table" then job.cancelled = true end
end

local function step()
  sliceStart = clock()
  local tried, n = 0, #jobs
  while tried < n and #jobs > 0 do
    -- High-priority jobs (e.g. Places icon grid) always preempt normal-priority jobs (e.g. background terrain cells).
    local highIdx
    for i = 1, #jobs do
      local j = jobs[i]
      if not j.cancelled and (j.pri or 0) > 0 then highIdx = i; break end
    end
    local idx
    if highIdx then
      idx = highIdx
    else
      if rr > #jobs then rr = 1 end
      idx = rr
    end
    local job = jobs[idx]
    if job.cancelled then
      table.remove(jobs, idx)
    else
      current = job
      sliceBudget = GR.FrameBudget(frameBase)
      local t0 = clock()
      local ok, a, b = coroutine.resume(job.co)
      local used = clock() - t0
      lastJobMs = lastJobMs + used
      current = nil
      if not ok then
        table.remove(jobs, idx)
        GR.Fail("job", a)
        if job.done then pcall(job.done, false, a) end
      elseif coroutine.status(job.co) == "dead" then
        table.remove(jobs, idx)
        if job.done then pcall(job.done, true, a, b) end
      elseif not highIdx then
        rr = idx + 1
      end
    end
    tried = tried + 1
    if clock() - sliceStart > sliceBudget * 1.5 then break end
  end
  sliceBudget = GR.budget
end

-- Schedules a coroutine job within the frame budget; highPriority=true runs strictly ahead of normal jobs.
function GR.Run(fn, done, highPriority)
  local job = { co = coroutine.create(fn), done = done, pri = highPriority and 1 or 0 }
  jobs[#jobs + 1] = job
  if CreateFrame and not runner then
    runner = CreateFrame("Frame")
    local ranLast = false
    runner:SetScript("OnUpdate", function(_, dt)
      if dt and dt > 0 and dt < 5 then
        local ms = dt * 1000
        local own = max(1, ms - (ranLast and lastJobMs or 0))
        if own < 1000 then
          if ranLast and lastJobMs >= 0.5 and GR.GuardOn() and ms > (frameBase + lastJobMs) * 1.5 and ms - (frameBase + lastJobMs) > GR.hitchSlack then
            hitchScale = max(GR.hitchMin, hitchScale * 0.5)
            hitches = hitches + 1
            if own > frameBase * 2 then own = frameBase * 2 end
          elseif hitchScale < 1 then
            hitchScale = min(1, hitchScale + GR.hitchRecover)
          end
          frameBase = own > frameBase and own or (frameBase * 0.9 + own * 0.1)
        end
      end
      lastJobMs = 0
      ranLast = #jobs > 0
      if ranLast then step() end
    end)
  end
  return job
end

-- Event bus ----------------------------------------------------------------------------------------------------------------------
local listeners, evFrame = {}, nil
function GR.On(event, fn)
  if not listeners[event] then
    listeners[event] = {}
    if CreateFrame then
      if not evFrame then
        evFrame = CreateFrame("Frame")
        evFrame:SetScript("OnEvent", function(_, ev, ...)
          local list = listeners[ev]
          if not list then return end
          for i = 1, #list do
            local ok, err = pcall(list[i], ...)
            if not ok then GR.Fail("event " .. tostring(ev), err) end
          end
        end)
      end
      pcall(evFrame.RegisterEvent, evFrame, event)
    end
  end
  local list = listeners[event]
  list[#list + 1] = fn
end

-- First on this event, so the language is in use before any other handler shows text.
GR.On("PLAYER_LOGIN", GR.ApplyLocale)

-- Copyable diagnostics text popup ------------------------------------------------------------------------------------------------
local popup
function GR.ShowText(title, text)
  if not CreateFrame then return end
  if not popup then
    local f = CreateFrame("Frame", "GrandRadarText", UIParent)
    f:SetSize(740, 480); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
    f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetClampedToScreen(true)
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local edge = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1); edge:SetColorTexture(0.6, 0.5, 0.3, 1)
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.06, 0.07, 0.97)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 14, -10)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 2, 2)
    local sf = CreateFrame("ScrollFrame", "GrandRadarTextScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -36); sf:SetPoint("BOTTOMRIGHT", -32, 12)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true); eb:SetFontObject("ChatFontNormal"); eb:SetWidth(680); eb:SetHeight(400); eb:SetAutoFocus(false)
    pcall(eb.SetMaxLetters, eb, 2000000)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    eb:SetScript("OnTextChanged", function() if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end end)
    sf:SetScrollChild(eb)
    f.edit = eb
    if UISpecialFrames then table.insert(UISpecialFrames, "GrandRadarText") end
    popup = f
    if GR.Themes and GR.Themes.RegisterDecor then
      GR.Themes.RegisterDecor(f, { inset = 1, layer = "BACKGROUND", sublevel = 1 }, { size = 12, thickness = 1.5, inset = 4 })
    end
  end
  if GR.Themes and GR.Themes.ApplyDecor then GR.Themes.ApplyDecor(popup) end
  popup.title:SetText(title)
  popup.edit:SetText(text)
  popup.edit:HighlightText()
  popup:Show()
  popup.edit:SetFocus()
end

-- Preload icon places first on entering the world so icons appear before the radar background; preload atlas when places are not building.
GR.On("PLAYER_ENTERING_WORLD", function()
  if not (GR.Radar and GR.Radar.On()) then return end
  local map = GR.PlayerWorld()
  if not map then return end
  if GR.Places and GR.Places.Ensure then GR.Places.Ensure(map) end
  if GR.Atlas and not (GR.Places and GR.Places.Building and GR.Places.Building(map)) then
    GR.Atlas.LoadMap(map)
  end
end)
