-- Grand Radar slash commands: /gradar (and /gr).

local GR = GrandRadar
local P = GR.Print

local function handle(args)
  local R = GR.Radar
  if not R then return P("radar not loaded") end
  local v, rest = (args or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  if v == "" or v == "options" or v == "settings" then
    if GR.Settings and GR.Settings.Open then GR.Settings.Open(); return end
  elseif v == "config" or v == "panel" then
    if GR.Settings and GR.Settings.ToggleFloat then GR.Settings.ToggleFloat(); return end
  elseif v == "install" or v == "setup" then
    if GR.Install and GR.Install.Rerun then GR.Install.Rerun(); return end
  elseif v == "toggle" then
    R.SetOn(not R.On())
    return P("radar: %s", R.On() and "on" or "off")
  elseif v == "on" then
    R.SetOn(true); return P("radar: on")
  elseif v == "off" then
    R.SetOn(false); return P("radar: off")
  elseif R.NUMBERS[v] then
    if rest ~= "" then
      local val, why = R.Set(v, rest)
      if not val then local s = R.NUMBERS[v]; return P("radar %s: %s (%g to %g)", v, tostring(why), s[2], s[3]) end
    end
    local s = R.NUMBERS[v]
    return P("radar %s: %g (%g to %g)", v, R.Get(v), s[2], s[3])
  elseif v == "detail" then
    if rest ~= "" then
      local now, why = R.SetDetail(rest)
      if not now then return P("radar detail: %s (%s)", tostring(why), table.concat(R.DETAILS, "|")) end
    end
    return P("radar detail: %s (%s)", R.Detail(), table.concat(R.DETAILS, "|"))
  elseif v == "style" then
    if rest ~= "" then
      local now, why = R.SetArrowStyle(rest)
      if not now then return P("radar style: %s (%s)", tostring(why), table.concat(R.ARROW_NAMES, "|")) end
    end
    return P("radar arrow style: %s", R.ArrowStyle())
  elseif v == "fade" then
    if rest == "on" or rest == "off" then R.SetFade(rest == "on") end
    return P("radar fade: %s", R.FadeOn() and "on" or "off")
  elseif v == "drag" then
    if rest == "on" or rest == "off" then R.SetDrag(rest == "on") end
    return P("radar drag: %s", R.DragOn() and "on" or "off")
  elseif v == "cull" then
    if rest == "on" or rest == "off" then R.SetCull(rest == "on") end
    return P("radar cull: %s", R.CullOn() and "on" or "off")
  elseif v == "merge" then
    if rest == "on" or rest == "off" then R.SetMerge(rest == "on") end
    return P("radar merge: %s", R.MergeOn() and "on" or "off")
  elseif v == "seam" then
    if rest == "on" or rest == "off" then R.SetSeam(rest == "on") end
    return P("radar seam: %s", R.SeamOn() and "on" or "off")
  elseif v == "wait" then
    if rest == "on" or rest == "off" then R.SetWait(rest == "on") end
    return P("radar wait: %s", R.WaitOn() and "on" or "off")
  elseif v == "shatter" then
    if rest == "on" or rest == "off" then R.SetShatter(rest == "on") end
    return P("radar shatter: %s (decay %gs)", R.ShatterOn() and "on" or "off", R.Decay())
  elseif v == "mark" then
    if rest == "pirate" or rest == "classic" then R.SetMarkStyle(rest) end
    return P("radar target mark: %s", R.MarkStyle())
  elseif v == "record" then
    if rest == "on" or rest == "off" then R.SetRecord(rest == "on") end
    return P("radar record: %s", R.Recording() and "on" or "off")
  elseif v == "diag" then
    GR.ShowText("Grand Radar Diagnostics (Ctrl+A, Ctrl+C to copy)", R.Diagnose())
    return
  elseif v == "rebuild" then
    R.Rebuild(); return P("radar rebuilt")
  elseif v == "recenter" then
    R.Recenter(); return P("radar recentered")
  elseif v == "unlock" then
    R.Unlock(true); return P("radar unlocked: drag to move, then /gradar lock")
  elseif v == "lock" then
    R.Unlock(false); return P("radar locked")
  elseif v == "reset" then
    R.Reset(); R.Defaults(); return P("radar centered and reset to defaults")
  elseif GR.Places and (v == "givers" or v == "objectives" or v == "services" or v == "names") then
    if rest == "on" or rest == "off" then GR.Places.Set(v, rest == "on") end
    return P("radar %s: %s", v, GR.Places.On(v) and "on" or "off")
  elseif v == "help" then
    return P("/gradar [options | config | install | toggle | on | off | unlock | lock | reset | rebuild | diag | <setting> N | detail | style | fade | drag | cull | merge | givers | objectives | services | names]")
  end
  local _, _, _, cellsReady = R.Drawn()
  P("radar is %s (%d cells, size %d, zoom %s). /gradar options | config | help", R.On() and "on" or "off", cellsReady, R.Size(), R.Scale())
end

GR.Cmd = handle
SLASH_GRANDRADAR1, SLASH_GRANDRADAR2 = "/gradar", "/gr"
SlashCmdList["GRANDRADAR"] = GR.Guard("cmd", handle)

GR.On("PLAYER_LOGIN", function()
  if GR.Radar and GR.Radar.Start then GR.Radar.Start() end
end)
