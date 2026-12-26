-- Grand Radar key bindings: tap radar key to toggle, hold + wheel to zoom, hold + left-drag to pan.

local GR = GrandRadar
local Keys = {}
GR.Keys = Keys

local L = GR.L

-- Names the bindings for the game's key binding window, in the language in use.
local function nameBindings()
  BINDING_NAME_GRANDRADAR_TOGGLE = L["Grand Radar: show or hide (hold: wheel zooms, left-drag pans)"]
  BINDING_NAME_GRANDRADAR_ZOOMIN = L["Grand Radar: zoom in"]
  BINDING_NAME_GRANDRADAR_ZOOMOUT = L["Grand Radar: zoom out"]
end
nameBindings()
GR.OnLocaleChange(nameBindings)

local held, wheeled, wheelFrame, drag

local function cursor()
  local get = GR.Global("GetCursorPosition")
  if not (get and UIParent) then return nil end
  local ok, x, y = pcall(get)
  local scale = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
  if ok and GR.GoodXY(x, y) and GR.GoodNumber(scale) and scale > 0 then return x / scale, y / scale end
end

local function release()
  held = false
  drag = nil
  if wheelFrame then wheelFrame:Hide(); wheelFrame:SetScript("OnUpdate", nil) end
end

local function keyNow()
  local keys, isDown = GR.Global("GetBindingKey"), GR.Global("IsKeyDown")
  if not (keys and isDown) then return nil end
  local ok, a, b = pcall(keys, "GRANDRADAR_TOGGLE")
  if not ok then return nil end
  local known = false
  for _, k in ipairs({ a or false, b or false }) do
    if k then
      known = true
      local bare = k:gsub("^ALT%-", ""):gsub("^CTRL%-", ""):gsub("^SHIFT%-", "")
      local ok2, down = pcall(isDown, bare)
      if ok2 and down then return "down" end
    end
  end
  return known and "up" or nil
end

function Keys.Wheel(delta)
  if not held or type(delta) ~= "number" or not GR.Finite(delta) or delta == 0 then return false end
  wheeled = true
  if GR.Radar then GR.Radar.Zoom(delta, "wheel") end
  return true
end

function Keys.DragStart(cx, cy)
  if not (held and GR.Radar and GR.Radar.On() and GR.Radar.DragOn() and GR.GoodXY(cx, cy)) then return false end
  local e, n = GR.Radar.GetPan()
  drag, wheeled = { cx, cy, e, n }, true
  return true
end

function Keys.DragMove(cx, cy)
  if not (drag and GR.GoodXY(cx, cy)) then return false end
  local scale = GR.Radar.Scale()
  return GR.Radar.Pan(drag[3] - (cx - drag[1]) / scale, drag[4] - (cy - drag[2]) / scale) and true or false
end

function Keys.DragStop() drag = nil end
function Keys.WheelShown() return held == true end

function Keys.ToggleKey(state)
  if state == "down" then
    held, wheeled = true, false
    if not wheelFrame and CreateFrame then
      wheelFrame = CreateFrame("Frame", nil, UIParent)
      wheelFrame:SetAllPoints(UIParent)
      wheelFrame:SetFrameStrata("BACKGROUND")
      wheelFrame:EnableMouse(true)
      wheelFrame:EnableMouseWheel(true)
      wheelFrame:SetScript("OnMouseWheel", GR.Guard("radar wheel", function(_, delta) Keys.Wheel(delta) end))
      wheelFrame:SetScript("OnMouseDown", GR.Guard("radar drag", function(_, button)
        if button == "LeftButton" then Keys.DragStart(cursor()) end
      end))
      wheelFrame:SetScript("OnMouseUp", GR.Guard("radar drag", function() Keys.DragStop() end))
      wheelFrame:Hide()
    end
    if wheelFrame then
      wheelFrame:Show()
      local since, seen = 0, false
      wheelFrame:SetScript("OnUpdate", GR.Timed("radar key", function(_, dt)
        if drag then Keys.DragMove(cursor()) end
        since = since + dt
        if since >= 0.1 then
          since = 0
          local now = keyNow()
          if now == "down" then seen = true
          elseif now == "up" and seen then wheeled = true; release() end
        end
      end))
    end
  elseif state == "up" then
    if held then
      local w = wheeled
      release()
      if not w and GR.Radar then GR.Radar.SetOn(not GR.Radar.On()) end
    end
  elseif GR.Radar then
    GR.Radar.SetOn(not GR.Radar.On())
  end
end

function GrandRadar_Binding(word, state)
  if word == "toggle" then
    Keys.ToggleKey(state)
  elseif word == "zoomin" or word == "zoomout" then
    if GR.Radar and GR.Radar.On() then GR.Radar.Zoom(word == "zoomin" and 1 or -1, "key " .. word) end
  end
end

-- Hotkey storage. WoW keeps one account-wide binding set plus an optional set per character, so every write
-- goes to whichever set is active and the first-login default is tracked once for each set.
local ACTION = "GRANDRADAR_TOGGLE"

-- True while the client forbids binding changes.
local function inCombat()
  local fn = GR.Global("InCombatLockdown")
  if not fn then return false end
  local ok, v = pcall(fn)
  return ok and v == true
end

-- 1 for account-wide bindings, 2 for this character's own, nil if unknown.
local function bindingSet()
  local get = GR.Global("GetCurrentBindingSet")
  if not get then return nil end
  local ok, set = pcall(get)
  if ok and (set == 1 or set == 2) then return set end
end

-- The saved-variable key for a binding set.
local function setName(set)
  if set == 1 then return "account" end
  local unit, realm = GR.Global("UnitName"), GR.Global("GetRealmName")
  if not (set == 2 and unit and realm) then return nil end
  local ok, name = pcall(unit, "player")
  local ok2, where = pcall(realm)
  if ok and ok2 and type(name) == "string" and type(where) == "string" then return name .. "-" .. where end
end

-- Records that the active set has had its default handled.
local function markSet()
  local name = setName(bindingSet())
  if not name then return end
  local opts = GR.DB().opts
  if type(opts.radarKeySets) ~= "table" then opts.radarKeySets = {} end
  opts.radarKeySets[name] = true
end

-- Saves bindings to whichever set is active.
local function saveSet()
  local save, set = GR.Global("SaveBindings"), bindingSet()
  if save and set then pcall(save, set) end
end

-- The first key bound to the radar toggle, or nil.
function Keys.Current()
  local get = GR.Global("GetBindingKey")
  if not get then return nil end
  local ok, key = pcall(get, ACTION)
  if ok then return key end
end

-- The other action a key is bound to, or nil when it is free or already the radar's.
function Keys.Owner(key)
  local get = GR.Global("GetBindingAction")
  if not get then return nil end
  local ok, act = pcall(get, key)
  if ok and act and act ~= "" and act ~= ACTION then return act end
end

-- Builds a binding name such as "CTRL-SHIFT-R" from a pressed key. Modifier keys on their own give nil.
function Keys.Chord(key)
  if type(key) ~= "string" or key == "UNKNOWN" or key:match("^[LR]SHIFT$") or key:match("^[LR]CTRL$") or key:match("^[LR]ALT$") then return nil end
  local prefix = ""
  for _, mod in ipairs({ { "IsAltKeyDown", "ALT-" }, { "IsControlKeyDown", "CTRL-" }, { "IsShiftKeyDown", "SHIFT-" } }) do
    local fn = GR.Global(mod[1])
    if fn then
      local ok, down = pcall(fn)
      if ok and down then prefix = prefix .. mod[2] end
    end
  end
  return prefix .. key
end

-- Makes `key` the only radar toggle key (nil clears it). Returns true, or false with the reason.
function Keys.SetKey(key)
  if inCombat() then return false, "combat" end
  local get, set = GR.Global("GetBindingKey"), GR.Global("SetBinding")
  if not (get and set) then return false, "unavailable" end
  local ok, a, b = pcall(get, ACTION)
  if not ok then return false, "unavailable" end
  if key then
    local ok2, bound = pcall(set, key, ACTION)
    if not (ok2 and bound) then return false, "refused" end
  end
  for _, old in ipairs({ a or false, b or false }) do
    if old and old ~= key then pcall(set, old) end
  end
  saveSet()
  markSet() -- an explicit choice, so the default is never re-applied over it
  return true
end

-- Gives the radar the backtick key, once for each binding set, when that key is free.
local waiting = false
function Keys.ClaimDefault()
  if inCombat() then waiting = true; return end
  waiting = false
  local name = setName(bindingSet())
  if not (name and GR.Global("GetBindingKey") and GR.Global("GetBindingAction") and GR.Global("SetBinding")) then return end
  local done = GR.DB().opts.radarKeySets
  if type(done) == "table" and done[name] then return end
  if Keys.Current() then markSet(); return end
  local owner = Keys.Owner("`")
  if owner and owner ~= "GRANDNAVIGATOR_RADAR" then markSet(); return end
  local ok, bound = pcall(GR.Global("SetBinding"), "`", ACTION)
  if ok and bound then
    saveSet()
    markSet()
    GR.Print(L["the ` key shows or hides the radar (change it in /gradar)"])
  end
end

GR.On("PLAYER_LOGIN", function() Keys.ClaimDefault() end)
GR.On("PLAYER_REGEN_ENABLED", function() if waiting then Keys.ClaimDefault() end end)
