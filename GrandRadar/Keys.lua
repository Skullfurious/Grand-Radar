-- Grand Radar key bindings: tap radar key to toggle, hold + wheel to zoom, hold + left-drag to pan.

local GR = GrandRadar
local Keys = {}
GR.Keys = Keys

BINDING_NAME_GRANDRADAR_TOGGLE = "Grand Radar: show or hide (hold: wheel zooms, left-drag pans)"
BINDING_NAME_GRANDRADAR_ZOOMIN = "Grand Radar: zoom in"
BINDING_NAME_GRANDRADAR_ZOOMOUT = "Grand Radar: zoom out"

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
      local ok2, down = pcall(isDown, k)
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

-- Default backtick (`) binding on first login when free.
GR.On("PLAYER_LOGIN", function()
  local opts = GR.DB().opts
  if opts.radarKeyNotice then return end
  local getKey, getAction, setBind, saveBind = GR.Global("GetBindingKey"), GR.Global("GetBindingAction"), GR.Global("SetBinding"), GR.Global("SaveBindings")
  if not (getKey and getAction and setBind) then return end
  local ok, existing = pcall(getKey, "GRANDRADAR_TOGGLE")
  if ok and existing then opts.radarKeyNotice = true; return end
  local ok2, act = pcall(getAction, "`")
  if ok2 and act and act ~= "" and act ~= "GRANDNAVIGATOR_RADAR" then
    opts.radarKeyNotice = true
    return
  end
  local ok3, bound = pcall(setBind, "`", "GRANDRADAR_TOGGLE")
  if ok3 and bound then
    if saveBind then pcall(saveBind, 2) end
    opts.radarKeyNotice = true
    GR.Print("the ` key shows or hides the radar (change it in Key Bindings > AddOns > Grand Radar)")
  end
end)
