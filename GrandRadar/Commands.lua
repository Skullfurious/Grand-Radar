-- Grand Radar slash commands: /gradar, /grandradar, /grad.

local GR = GrandRadar
local P = GR.Print
local L = GR.L

-- The word shown for a switch.
local function onOff(v) return v and L["on"] or L["off"] end

local function handle(args)
  local R = GR.Radar
  if not R then return P(L["radar not loaded"]) end
  local v, rest = (args or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  if v == "" or v == "options" or v == "settings" then
    if GR.Settings and GR.Settings.Open then GR.Settings.Open(); return end
  elseif v == "config" or v == "panel" then
    if GR.Settings and GR.Settings.ToggleFloat then GR.Settings.ToggleFloat(); return end
  elseif v == "install" or v == "setup" then
    if GR.Install and GR.Install.Rerun then GR.Install.Rerun(); return end
  elseif v == "toggle" then
    R.SetOn(not R.On())
    return P(R.On() and L["radar: on"] or L["radar: off"])
  elseif v == "on" then
    R.SetOn(true); return P(L["radar: on"])
  elseif v == "off" then
    R.SetOn(false); return P(L["radar: off"])
  elseif R.NUMBERS[v] then
    if rest ~= "" then
      local val, why = R.Set(v, rest)
      if not val then local s = R.NUMBERS[v]; return P(L["radar %s: %s (%g to %g)"], v, L[tostring(why)], s[2], s[3]) end
    end
    local s = R.NUMBERS[v]
    return P(L["radar %s: %g (%g to %g)"], v, R.Get(v), s[2], s[3])
  elseif v == "detail" then
    if rest ~= "" then
      local now, why = R.SetDetail(rest)
      if not now then return P(L["radar detail: %s (%s)"], L[tostring(why)], table.concat(R.DETAILS, "|")) end
    end
    return P(L["radar detail: %s (%s)"], R.Detail(), table.concat(R.DETAILS, "|"))
  elseif v == "style" then
    if rest ~= "" then
      local now, why = R.SetArrowStyle(rest)
      if not now then return P(L["radar style: %s (%s)"], L[tostring(why)], table.concat(R.ARROW_NAMES, "|")) end
    end
    return P(L["radar arrow style: %s"], R.ArrowStyle())
  elseif v == "fade" then
    if rest == "on" or rest == "off" then R.SetFade(rest == "on") end
    return P(L["radar fade: %s"], onOff(R.FadeOn()))
  elseif v == "drag" then
    if rest == "on" or rest == "off" then R.SetDrag(rest == "on") end
    return P(L["radar drag: %s"], onOff(R.DragOn()))
  elseif v == "cull" then
    if rest == "on" or rest == "off" then R.SetCull(rest == "on") end
    return P(L["radar cull: %s"], onOff(R.CullOn()))
  elseif v == "merge" then
    if rest == "on" or rest == "off" then R.SetMerge(rest == "on") end
    return P(L["radar merge: %s"], onOff(R.MergeOn()))
  elseif v == "seam" then
    if rest == "on" or rest == "off" then R.SetSeam(rest == "on") end
    return P(L["radar seam: %s"], onOff(R.SeamOn()))
  elseif v == "wait" then
    if rest == "on" or rest == "off" then R.SetWait(rest == "on") end
    return P(L["radar wait: %s"], onOff(R.WaitOn()))
  elseif v == "shatter" then
    if rest == "on" or rest == "off" then R.SetShatter(rest == "on") end
    return P(L["radar shatter: %s (decay %gs)"], onOff(R.ShatterOn()), R.Decay())
  elseif v == "mark" then
    if rest == "pirate" or rest == "classic" then R.SetMarkStyle(rest) end
    return P(L["radar target mark: %s"], R.MarkStyle())
  elseif v == "record" then
    if rest == "on" or rest == "off" then R.SetRecord(rest == "on") end
    return P(L["radar record: %s"], onOff(R.Recording()))
  elseif v == "diag" then
    GR.ShowText(L["Grand Radar Diagnostics (Ctrl+A, Ctrl+C to copy)"], R.Diagnose())
    return
  elseif v == "rebuild" then
    R.Rebuild(); return P(L["radar rebuilt"])
  elseif v == "recenter" then
    R.Recenter(); return P(L["radar recentered"])
  elseif v == "unlock" then
    R.Unlock(true); return P(L["radar unlocked: drag to move, then /gradar lock"])
  elseif v == "lock" then
    R.Unlock(false); return P(L["radar locked"])
  elseif v == "reset" then
    R.Reset(); R.Defaults(); return P(L["radar centered and reset to defaults"])
  elseif GR.Places and (v == "givers" or v == "objectives" or v == "services" or v == "names") then
    if rest == "on" or rest == "off" then GR.Places.Set(v, rest == "on") end
    return P(L["radar %s: %s"], v, onOff(GR.Places.On(v)))
  elseif v == "help" then
    return P("/gradar [options | config | install | toggle | on | off | unlock | lock | reset | rebuild | diag | <setting> N | detail | style | fade | drag | cull | merge | givers | objectives | services | names]")
  end
  local _, _, _, cellsReady = R.Drawn()
  P(R.On() and L["radar is on (%d cells, size %d, zoom %s). /gradar options | config | help"]
    or L["radar is off (%d cells, size %d, zoom %s). /gradar options | config | help"], cellsReady, R.Size(), R.Scale())
end

GR.Cmd = handle
SLASH_GRANDRADAR1, SLASH_GRANDRADAR2, SLASH_GRANDRADAR3 = "/gradar", "/grandradar", "/grad"
SlashCmdList["GRANDRADAR"] = GR.Guard("cmd", handle)

GR.On("PLAYER_LOGIN", function()
  if GR.Radar and GR.Radar.Start then GR.Radar.Start() end
end)
