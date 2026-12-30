-- Grand Radar settings: Blizzard Options canvas ("Grand Radar") and movable live popout ("/gradar config"),
-- built in the exact visual style and 3-column layout of Grand Compass HUD's Settings.lua:
-- gold-bronze borders & rules, dark value boxes that accept typed numbers on click, Preset selector bar (<, dropdown, >, Save, Delete),
-- 3 columns (Map & Zoom; Display & Marks; Layers & Player/Icons), hover tooltips on every control, and a bottom action/reset bar.

local GR = GrandRadar
local Radar = GR.Radar
local format, floor = string.format, math.floor
local L, LocKey, LocText = GR.L, GR.LocKey, GR.LocText

local S = {}
GR.Settings = S
S.NAME = "Grand Radar"

local BORDER = { 0.6, 0.5, 0.3, 1 }
local RULE   = { 0.55, 0.42, 0.24, 0.8 }
local GOLD   = { 1, 0.82, 0, 1 }

-- Built-in radar presets (matched and saved just like Grand Compass HUD's Theme selector).
local PRESET_KEYS = {
  "scale", "size", "alpha", "route", "routeSize", "backdrop", "fill", "walls", "floors",
  "props", "roads", "contours", "streets", "wallWidth", "lineWidth", "icons", "labels", "player", "arrow",
  "cone", "coneSize", "decay", "budget", "recenter",
}
local BUILTIN_ORDER = { LocKey("Default"), LocKey("Balanced"), LocKey("Minimal"), LocKey("High Contrast"), LocKey("City Detail") }
local BUILTINS = {
  Default = {
    scale = 3.11, size = 550, alpha = 0.95, route = 0.65, routeSize = 0.7, backdrop = 0.15, fill = 0.4,
    walls = 0.55, floors = 0, props = 0.45, roads = 0.8, contours = 0.25, streets = 0, wallWidth = 2, lineWidth = 1,
    icons = 0.75, labels = 0.5, player = 0.55, arrow = 18, cone = 0, coneSize = 200,
    decay = 0.5, budget = 8000, recenter = 5, detail = "balanced", fade = true, cull = true, merge = true,
  },
  Balanced = {
    scale = 3.11, size = 650, alpha = 1, route = 0.6, routeSize = 0.7, backdrop = 0.2, fill = 0.5,
    walls = 0.5, floors = 0.1, props = 0.45, roads = 0.7, contours = 0.15, streets = 0.25, wallWidth = 2, lineWidth = 2,
    icons = 0.8, labels = 0.55, player = 0.5, arrow = 18, cone = 0.25, coneSize = 240,
    decay = 0.5, budget = 12000, recenter = 5, detail = "balanced", fade = true, cull = true, merge = true,
  },
  Minimal = {
    scale = 3.11, size = 600, alpha = 0.9, route = 0.8, routeSize = 0.75, backdrop = 0, fill = 0.25,
    walls = 0.65, floors = 0, props = 0, roads = 0.6, contours = 0, streets = 0, wallWidth = 2, lineWidth = 1,
    icons = 0.75, labels = 0, player = 0.65, arrow = 18, cone = 0.15, coneSize = 200,
    decay = 0.5, budget = 8000, recenter = 5, detail = "light", fade = true, cull = true, merge = true,
  },
  ["High Contrast"] = {
    scale = 3.5, size = 700, alpha = 1, route = 0.95, routeSize = 0.9, backdrop = 0.45, fill = 0.75,
    walls = 0.85, floors = 0.2, props = 0.7, roads = 0.9, contours = 0.2, streets = 0.3, wallWidth = 3, lineWidth = 2,
    icons = 0.95, labels = 0.8, player = 0.85, arrow = 22, cone = 0.3, coneSize = 260,
    decay = 0.5, budget = 14000, recenter = 5, detail = "balanced", fade = true, cull = true, merge = true,
  },
  ["City Detail"] = {
    scale = 4.5, size = 700, alpha = 1, route = 0.75, routeSize = 0.75, backdrop = 0.25, fill = 0.55,
    walls = 0.65, floors = 0.3, props = 0.5, roads = 0.7, contours = 0.1, streets = 0.35, wallWidth = 2, lineWidth = 2,
    icons = 0.85, labels = 0.65, player = 0.6, arrow = 20, cone = 0.25, coneSize = 240,
    decay = 0.5, budget = 16000, recenter = 5, detail = "full", fade = true, cull = true, merge = true,
  },
}
S.BUILTIN_ORDER = BUILTIN_ORDER

local function snapshotPreset()
  local p = { detail = Radar.Detail(), fade = Radar.FadeOn(), cull = Radar.CullOn(), merge = Radar.MergeOn() }
  for _, k in ipairs(PRESET_KEYS) do p[k] = Radar.Get(k) end
  return p
end

local function matchesPreset(p)
  if type(p) ~= "table" then return false end
  if p.detail ~= nil and Radar.Detail() ~= p.detail then return false end
  if p.fade ~= nil and Radar.FadeOn() ~= p.fade then return false end
  if p.cull ~= nil and Radar.CullOn() ~= p.cull then return false end
  if p.merge ~= nil and Radar.MergeOn() ~= p.merge then return false end
  for _, k in ipairs(PRESET_KEYS) do
    local v = p[k]
    if v ~= nil and math.abs((Radar.Get(k) or 0) - v) > 0.011 then return false end
  end
  return true
end

function S.UserPresetNames()
  local out = {}
  for k in pairs(GR.DB().presets) do out[#out + 1] = k end
  table.sort(out)
  return out
end

function S.IsBuiltin(name) return BUILTINS[name] ~= nil end

-- The name shown for a preset: a built-in one is translated, a saved one is shown as typed.
function S.PresetLabel(name)
  if S.IsBuiltin(name) and not GR.DB().presets[name] then return L[name] end
  return name
end

function S.MatchPreset()
  for _, name in ipairs(S.UserPresetNames()) do
    if matchesPreset(GR.DB().presets[name]) then return name end
  end
  for _, name in ipairs(BUILTIN_ORDER) do
    if matchesPreset(BUILTINS[name]) then return name end
  end
  return nil
end

function S.ApplyPreset(name)
  local p = GR.DB().presets[name] or BUILTINS[name]
  if not p then return false end
  S.busy = true
  for _, k in ipairs(PRESET_KEYS) do
    if p[k] ~= nil then pcall(Radar.Set, k, p[k]) end
  end
  if p.detail then pcall(Radar.SetDetail, p.detail) end
  if p.fade ~= nil then pcall(Radar.SetFade, p.fade) end
  if p.cull ~= nil then pcall(Radar.SetCull, p.cull) end
  if p.merge ~= nil then pcall(Radar.SetMerge, p.merge) end
  S.busy = false
  S.Refresh()
  return true
end

function S.SavePreset(name)
  if type(name) ~= "string" or name == "" or S.IsBuiltin(name) then return false end
  GR.DB().presets[name] = snapshotPreset()
  S.Refresh()
  return true
end

function S.DeletePreset(name)
  if type(name) ~= "string" or S.IsBuiltin(name) then return false end
  GR.DB().presets[name] = nil
  S.Refresh()
  return true
end

-- Resets only layer opacities and line widths (preserves size, zoom, position, and toggles).
function S.ResetLayers()
  S.busy = true
  for _, k in ipairs({ "backdrop", "fill", "walls", "floors", "props", "roads", "contours", "streets", "wallWidth", "lineWidth", "player", "arrow", "cone", "coneSize", "icons", "labels" }) do
    local spec = Radar.NUMBERS[k]
    if spec then pcall(Radar.Set, k, spec[4]) end
  end
  S.busy = false
  S.Refresh()
end

-- Refresh registry across both Blizzard Options canvas and optional floating popout.
local refreshers = {}
function S.Refresh()
  for _, fn in ipairs(refreshers) do
    local ok, err = pcall(fn)
    if not ok then GR.Fail("settings refresh", err) end
  end
end
GR.OnLocaleChange(function() S.Refresh() end)

-- Shrinks a translated text that is wider than `room` pixels. The layout was made for English, which keeps its size.
local function FitText(fs, room)
  if not (fs and fs.SetTextScale) then return end
  fs:SetTextScale(1)
  if GR.CurrentLocale() == "enUS" then return end
  local w = (fs.GetUnboundedStringWidth or fs.GetStringWidth)(fs)
  if GR.GoodNumber(w) and w > room then fs:SetTextScale(math.max(0.7, room / w)) end
end

-- Fits a text that never changes by itself, now and after every language change.
local function KeepFit(fs, room)
  FitText(fs, room)
  GR.OnLocaleChange(function() FitText(fs, room) end)
end

-- Grand Compass HUD widget primitives --------------------------------------------------------------------------------------------
-- The texts given to these are English keys: they translate them, and again when the language changes.
local PREV, NEXT = "<", ">" -- step button faces, the same in every language

local function Label(parent, text, x, y, template, room)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
  fs:SetPoint("TOPLEFT", x, y); LocText(fs, text); fs:SetJustifyH("LEFT")
  if room then KeepFit(fs, room) end
  return fs
end

local function Header(parent, text, x, y, w)
  Label(parent, text, x, y, "GameFontNormalLarge", w)
  local line = parent:CreateTexture(nil, "ARTWORK")
  line:SetPoint("TOPLEFT", x, y - 22); line:SetSize(w, 1); line:SetColorTexture(unpack(RULE))
end

local function HoverTip(w, title, body, anchor)
  w:SetScript("OnEnter", GR.Guard("settings tip", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
    GameTooltip:SetText(L[title], 1, 1, 1)
    if body then GameTooltip:AddLine(L[body], 0.8, 0.8, 0.8, true) end
    GameTooltip:Show()
  end))
  w:SetScript("OnLeave", GR.Guard("settings tip", function() if GameTooltip then GameTooltip:Hide() end end))
end

local function Check(parent, text, x, y, get, set, tipTitle, tipBody, hit, room)
  local b = CreateFrame("CheckButton", nil, parent)
  b:SetSize(18, 18); b:SetPoint("TOPLEFT", x + 2, y - 2)
  local border = b:CreateTexture(nil, "BACKGROUND", nil, -1)
  border:SetPoint("TOPLEFT", -1, 1); border:SetPoint("BOTTOMRIGHT", 1, -1); border:SetColorTexture(unpack(BORDER))
  local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.08, 0.08, 0.08, 1)
  b:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  b:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs:SetPoint("LEFT", b, "RIGHT", 6, 0); LocText(fs, text)
  b.label = fs
  -- the label counts as part of the box, so the clickable area follows its width
  local function fit()
    if room then FitText(fs, room) end
    b:SetHitRectInsets(0, -(hit or ((fs.GetStringWidth and fs:GetStringWidth() or 120) + 6)), 0, 0)
  end
  fit()
  GR.OnLocaleChange(fit)
  b:SetScript("OnClick", GR.Guard("settings", function(self) set(self:GetChecked() and true or false); S.Refresh() end))
  refreshers[#refreshers + 1] = function() b:SetChecked(get() and true or false) end
  if tipTitle then HoverTip(b, tipTitle, tipBody, "ANCHOR_RIGHT") end
  return b
end

local function Button(parent, text, x, y, w, fn, tipTitle, tipBody, anchor)
  local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  btn:SetSize(w, 24); btn:SetPoint("TOPLEFT", x, y); LocText(btn, text)
  -- Fits the button's text again; call it after changing the text.
  function btn.Fit() FitText(btn:GetFontString(), w - 12) end
  btn.Fit()
  GR.OnLocaleChange(btn.Fit)
  btn:SetScript("OnClick", GR.Guard("settings", function(self) fn(self); S.Refresh() end))
  if tipTitle then HoverTip(btn, tipTitle, tipBody, anchor or "ANCHOR_RIGHT") end
  return btn
end

-- Editable Compass-style slider (either tall title-above layout for Column A, or compact inline row for Column C).
local function Slider(parent, text, x, y, width, minv, maxv, step, get, set, fmt, scale, default, tipBody, compact, labelW)
  scale = scale or 1
  local s = CreateFrame("Slider", nil, parent)
  s:SetOrientation("HORIZONTAL"); s:SetSize(width, 14)
  if compact then
    local lbl = Label(parent, text, x, y - 3, "GameFontHighlightSmall")
    lbl:SetWidth(labelW or 106); lbl:SetWordWrap(false)
    KeepFit(lbl, labelW or 106)
    s:SetPoint("TOPLEFT", x + (labelW or 106) + 4, y - 3)
  else
    Label(parent, text, x, y, "GameFontNormal", width + 56)
    s:SetPoint("TOPLEFT", x, y - 20)
  end
  local track = s:CreateTexture(nil, "BACKGROUND")
  track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(4); track:SetColorTexture(0.25, 0.25, 0.25, 1)
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  local thumb = s.GetThumbTexture and s:GetThumbTexture()
  if thumb then thumb:SetSize(14, 22) end
  s:SetMinMaxValues(minv, maxv); s:SetValueStep(step); s:SetObeyStepOnDrag(true)

  local box = CreateFrame("Button", nil, parent)
  box:SetSize(compact and 44 or 50, 20); box:SetPoint("LEFT", s, "RIGHT", 6, 0)
  local border = box:CreateTexture(nil, "BACKGROUND", nil, -1)
  border:SetPoint("TOPLEFT", -1, 1); border:SetPoint("BOTTOMRIGHT", 1, -1)
  local fill = box:CreateTexture(nil, "BACKGROUND"); fill:SetAllPoints(); fill:SetColorTexture(0.08, 0.08, 0.08, 1)
  local function setBorder(c) border:SetColorTexture(c[1], c[2], c[3], c[4]) end
  setBorder(BORDER)
  local val = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  val:SetPoint("CENTER")

  local edit = CreateFrame("EditBox", nil, box)
  edit:SetAllPoints(box); edit:SetAutoFocus(false); edit:SetFontObject("GameFontHighlightSmall")
  edit:SetJustifyH("CENTER"); edit:SetMaxLetters(8); edit:Hide()
  local ef = edit:CreateTexture(nil, "BACKGROUND"); ef:SetAllPoints(); ef:SetColorTexture(0.12, 0.12, 0.12, 1)

  box:SetScript("OnEnter", GR.Guard("settings tip", function(self)
    setBorder(GOLD)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Click To Type A Value"], 1, 1, 1)
    if default ~= nil then GameTooltip:AddLine(format(L["Default: %s"], fmt(default)), 0.7, 0.7, 0.7) end
    GameTooltip:Show()
  end))
  box:SetScript("OnLeave", GR.Guard("settings tip", function()
    if not edit:IsShown() then setBorder(BORDER) end
    if GameTooltip then GameTooltip:Hide() end
  end))

  local function show() val:SetText(fmt(get())) end
  local refreshing = false
  s:SetScript("OnValueChanged", GR.Guard("settings", function(_, v)
    val:SetText(fmt(v))
    if refreshing then return end
    S.busy = true
    set(v)
    S.busy = false
  end))

  box:SetScript("OnClick", GR.Guard("settings", function()
    val:Hide()
    local cur = get()
    edit:SetText(scale == 100 and format("%d", floor(cur * 100 + 0.5)) or format("%g", cur))
    edit:Show(); edit:SetFocus(); edit:HighlightText()
    setBorder(GOLD)
  end))
  edit:SetScript("OnEnterPressed", GR.Guard("settings", function(self)
    local n = tonumber((self:GetText() or ""):match("[%d%.]+"))
    if n then
      n = n / scale
      n = math.max(minv, math.min(maxv, floor(n / step + 0.5) * step))
      s:SetValue(n)
    end
    self:ClearFocus()
  end))
  edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  edit:SetScript("OnEditFocusLost", function(self) self:Hide(); val:Show(); show(); setBorder(BORDER) end)

  if tipBody then HoverTip(s, text, tipBody, "ANCHOR_RIGHT") end
  show()
  refreshers[#refreshers + 1] = function()
    refreshing = true
    s:SetValue(get()); show()
    refreshing = false
  end
  return s
end

-- Modal dialog for naming/confirming presets (exact twin of GrandCompassHUD's GCHDialog).
local dialog
local function GetDialog()
  if dialog then return dialog end
  local f = CreateFrame("Frame", "GRDialog", UIParent)
  f:SetSize(320, 140); f:SetPoint("CENTER", 0, 80)
  f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true); f:EnableMouse(true); f:Hide()
  local b = f:CreateTexture(nil, "BACKGROUND", nil, -1)
  b:SetPoint("TOPLEFT", -1, 1); b:SetPoint("BOTTOMRIGHT", 1, -1); b:SetColorTexture(unpack(BORDER))
  local g = f:CreateTexture(nil, "BACKGROUND"); g:SetAllPoints(); g:SetColorTexture(0.06, 0.06, 0.07, 0.98)
  if UISpecialFrames then table.insert(UISpecialFrames, "GRDialog") end
  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.text:SetPoint("TOP", 0, -14); f.text:SetWidth(290)
  local e = CreateFrame("EditBox", nil, f)
  e:SetSize(280, 22); e:SetPoint("TOP", f.text, "BOTTOM", 0, -10)
  e:SetAutoFocus(false); e:SetFontObject("GameFontHighlight"); e:SetMaxLetters(24)
  if e.SetTextInsets then e:SetTextInsets(6, 6, 0, 0) end
  local eb = e:CreateTexture(nil, "BACKGROUND", nil, -1)
  eb:SetPoint("TOPLEFT", -1, 1); eb:SetPoint("BOTTOMRIGHT", 1, -1); eb:SetColorTexture(unpack(BORDER))
  local ef = e:CreateTexture(nil, "BACKGROUND"); ef:SetAllPoints(); ef:SetColorTexture(0.08, 0.08, 0.08, 1)
  f.edit = e
  f.err = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.err:SetPoint("TOP", e, "BOTTOM", 0, -6); f.err:SetWidth(290); f.err:SetTextColor(1, 0.35, 0.3)
  local function accept()
    local msg = f.onYes and f.onYes(e:GetText() or "")
    if msg then f.err:SetText(msg) else f:Hide() end
  end
  f.yes = Button(f, "OK", 0, 0, 100, accept)
  f.yes:ClearAllPoints(); f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 14)
  f.no = Button(f, "Cancel", 0, 0, 100, function() f:Hide() end)
  f.no:ClearAllPoints(); f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 14)
  e:SetScript("OnEnterPressed", accept)
  e:SetScript("OnEscapePressed", function() f:Hide() end)
  local c = CreateFrame("Frame", nil, UIParent)
  c:SetAllPoints(UIParent); c:SetFrameStrata("FULLSCREEN"); c:EnableMouse(true); c:Hide()
  f:SetScript("OnShow", function() c:Show() end)
  f:SetScript("OnHide", function() c:Hide() end)
  if GR.Themes and GR.Themes.RegisterDecor then
    GR.Themes.RegisterDecor(f, { inset = 1, layer = "BACKGROUND", sublevel = 1 }, { size = 10, thickness = 1.5, inset = 4 })
  end
  dialog = f
  return f
end

local function ShowDialog(opts)
  local f = GetDialog()
  f.text:SetText(opts.text)
  f.onYes = opts.onYes
  f.pendingOverwrite = nil
  f.err:SetText("")
  f.yes:SetText(opts.yes or L["OK"]); f.yes.Fit()
  local h = 14 + (f.text.GetStringHeight and f.text:GetStringHeight() or 18) + 10 + 16 + 24 + 14
  if opts.edit then f.edit:Show(); f.edit:SetText(opts.default or ""); h = h + 42 else f.edit:Hide() end
  f:SetHeight(h)
  if GR.Themes and GR.Themes.ApplyDecor then GR.Themes.ApplyDecor(f) end
  f:Show()
  if opts.edit then f.edit:SetFocus(); f.edit:HighlightText() end
end

-- Scrolling dropdown (exact twin of GrandCompassHUD's ListDropdown).
local function ListDropdown(parent, x, y, width, getLabel, getItems, onPick, popupName, popupWidth)
  local pw = popupWidth or width
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(width, 24); btn:SetPoint("TOPLEFT", x, y)
  local border = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
  border:SetPoint("TOPLEFT", -1, 1); border:SetPoint("BOTTOMRIGHT", 1, -1); border:SetColorTexture(unpack(BORDER))
  local bg = btn:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.08, 0.08, 0.08, 1)
  btn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  local arrow = btn:CreateTexture(nil, "ARTWORK")
  arrow:SetSize(18, 18); arrow:SetPoint("RIGHT", -3, 0)
  arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
  local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("LEFT", 8, 0); text:SetPoint("RIGHT", arrow, "LEFT", -2, 0); text:SetJustifyH("LEFT"); text:SetWordWrap(false)

  local ROW = 22
  local popup = CreateFrame("Frame", popupName, UIParent)
  popup:SetSize(pw, 160); popup:SetFrameStrata("FULLSCREEN_DIALOG"); popup:SetToplevel(true); popup:EnableMouse(true); popup:SetClampedToScreen(true); popup:Hide()
  local pb = popup:CreateTexture(nil, "BACKGROUND", nil, -1)
  pb:SetPoint("TOPLEFT", -1, 1); pb:SetPoint("BOTTOMRIGHT", 1, -1); pb:SetColorTexture(unpack(BORDER))
  local pbg = popup:CreateTexture(nil, "BACKGROUND"); pbg:SetAllPoints(); pbg:SetColorTexture(0.06, 0.06, 0.07, 0.98)
  local catcher = CreateFrame("Frame", nil, UIParent)
  catcher:SetAllPoints(UIParent); catcher:SetFrameStrata("FULLSCREEN"); catcher:EnableMouse(true); catcher:Hide()
  catcher:SetScript("OnMouseDown", function() popup:Hide() end)
  popup:SetScript("OnShow", function() catcher:Show() end)
  popup:SetScript("OnHide", function() catcher:Hide() end)
  if GR.Themes and GR.Themes.RegisterDecor then
    GR.Themes.RegisterDecor(popup, { inset = 1, layer = "BACKGROUND", sublevel = 1 }, { size = 8, thickness = 1.5, inset = 3 })
  end

  local rows = {}
  local function Populate()
    local list = getItems()
    -- long lists wrap into columns so they stay on screen
    local cols = math.max(1, math.ceil(#list / 14))
    local perCol = math.ceil(#list / cols)
    for i, item in ipairs(list) do
      local r = rows[i]
      if not r then
        r = CreateFrame("Button", nil, popup)
        r:SetSize(pw - 8, ROW)
        r:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        r.sel = r:CreateTexture(nil, "BACKGROUND"); r.sel:SetAllPoints(); r.sel:SetColorTexture(1, 0.82, 0, 0.15)
        r.fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.fs:SetPoint("LEFT", 6, 0); r.fs:SetPoint("RIGHT", -6, 0); r.fs:SetJustifyH("LEFT"); r.fs:SetWordWrap(false)
        r:SetScript("OnClick", GR.Guard("settings", function(self)
          if self.isHeader then return end
          onPick(self.val); popup:Hide(); S.Refresh()
        end))
        rows[i] = r
      end
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", 4 + math.floor((i - 1) / perCol) * pw, -4 - ((i - 1) % perCol) * ROW)
      r.val, r.isHeader = item.value, item.header
      r.fs:SetText(item.text)
      if item.header then
        r.fs:SetTextColor(1, 0.82, 0)
        r.sel:Hide(); r:EnableMouse(false)
      else
        r.fs:SetTextColor(1, 1, 1)
        r.sel:SetShown(item.selected == true); r:EnableMouse(true)
      end
      r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    popup:SetSize(pw * cols, math.max(32, perCol * ROW + 8))
    if GR.Themes and GR.Themes.ApplyDecor then GR.Themes.ApplyDecor(popup) end
  end

  btn:SetScript("OnClick", GR.Guard("settings", function()
    if popup:IsShown() then popup:Hide() return end
    Populate()
    popup:ClearAllPoints(); popup:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
    popup:Show()
  end))
  local function update() text:SetText(getLabel()) end
  refreshers[#refreshers + 1] = update
  return btn, popup, update
end

-- The language list, used by the settings windows and the setup tour. Picking one changes open windows at once.
local function LanguageDropdown(parent, x, y, w, popupName, anchor)
  local btn, popup = ListDropdown(parent, x, y, w, GR.LanguageLabel,
    function()
      local now, items = GR.DB().opts.language or "auto", GR.LanguageList()
      for _, item in ipairs(items) do item.selected = item.value == now end
      return items
    end,
    GR.SetLanguage, popupName, 210)
  HoverTip(btn, "Language", "The language of Grand Radar's own labels, tooltips, and messages. Automatic follows your game client. Presets you saved keep the names you typed.", anchor)
  return btn, popup
end

-- Value formatters matching Grand Compass HUD.
local function Plain(v) return format("%d", floor(v + 0.5)) end
local function Dec1(v) return format("%.1f", v) end
local function Dec2(v) return format("%.2f", v) end
local function Pct(v) return format("%d%%", floor(v * 100 + 0.5)) end
local function Px(v) return format("%d px", floor(v + 0.5)) end

local TIPS = {
  scale = LocKey("Pixels per yard. Larger zooms in. Mouse wheel while holding the radar key zooms too."),
  size = LocKey("Width and height of the radar in pixels. Applied briefly after dragging stops."),
  alpha = LocKey("Overall opacity of the whole radar: terrain, route, icons, labels, arrow, cone, and backdrop. Multiplies each of their own sliders."),
  route = LocKey("Opacity of the active route line and destination X."),
  routeSize = LocKey("Thickness multiplier for the route line and dots."),
  budget = LocKey("Maximum line pieces laid out at once (client limit is ~16,000)."),
  recenter = LocKey("Seconds before a dragged view glides back onto you (0 = never)."),
  decay = LocKey("Seconds the shatter/fade animation lasts when hiding (0 = instant)."),
  backdrop = LocKey("Dark blue contrast plate behind the map (0% = off)."),
  fill = LocKey("Soft fill over unwalkable terrain and buildings (0% = off)."),
  walls = LocKey("Main-level building walls and cliff/water edges (0% = off)."),
  floors = LocKey("Upper-floor, cellar, and rooftop walls (0% = off)."),
  props = LocKey("Trees, tents, rocks, and other solid objects you cannot walk through (0% = off)."),
  roads = LocKey("Edges of roads and paths painted on the ground (0% = off)."),
  contours = LocKey("Terrain elevation contour lines every 4 yards (0% = off)."),
  streets = LocKey("Street contour lines every 2 yards (0% = off)."),
  wallWidth = LocKey("Width of wall lines in pixels at base scale."),
  lineWidth = LocKey("Width of contour lines in pixels at base scale."),
  player = LocKey("Opacity of your player arrow."),
  arrow = LocKey("Size of your player arrow in pixels."),
  cone = LocKey("Opacity of the forward vision cone (0% = off)."),
  coneSize = LocKey("Reach of the forward vision cone in pixels."),
  icons = LocKey("Opacity of quest and service icons (0% = off)."),
  labels = LocKey("Opacity of names beside icons (0% = off)."),
}

-- Hotkey button: click, then press the new key. Right-click clears the binding.
local hotkeyStops = {}

-- The game's short name for a key.
local function keyLabel(key)
  local fn = GR.Global("GetBindingText")
  if fn then
    local ok, text = pcall(fn, key)
    if ok and type(text) == "string" and text ~= "" then return text end
  end
  return key
end

-- Builds the button that shows and rebinds the radar key.
local function HotkeyButton(parent, x, y, w)
  local capturing = false
  local btn = Button(parent, "", x, y, w, function() end, "Radar Hotkey",
    "Click, then press a key, key combination, middle or side mouse button. Esc cancels. Right-click clears. Applies to the key binding set this character uses.", "ANCHOR_TOP")

  local function show()
    if capturing then btn:SetText(L["Press a key (Esc cancels)"]); btn.Fit(); return end
    local key = GR.Keys.Current()
    btn:SetText(key and format(L["Hotkey: %s"], keyLabel(key)) or L["Hotkey: not set"])
    btn.Fit()
  end

  local function stop()
    if not capturing then return end
    capturing = false
    btn:EnableKeyboard(false)
    show()
  end

  local function apply(key)
    local ok, why = GR.Keys.SetKey(key)
    if not ok then GR.Print(why == "combat" and L["the hotkey cannot be changed in combat"] or L["the game refused that key"]) end
    S.Refresh()
  end

  local function choose(key)
    stop()
    local owner = GR.Keys.Owner(key)
    if not owner then apply(key); return end
    ShowDialog({
      text = format(L["%s is used by %s. Use it for the radar instead?"], keyLabel(key), tostring(GR.Global("BINDING_NAME_" .. owner) or owner)),
      yes = L["Replace"],
      onYes = function() apply(key) end,
    })
  end

  btn:RegisterForClicks("AnyUp")
  btn:SetScript("OnClick", GR.Guard("settings hotkey", function(_, button)
    if capturing then
      local n = button == "MiddleButton" and "3" or (button or ""):match("^Button(%d+)$")
      if n then choose(GR.Keys.Chord("BUTTON" .. n)) else stop() end
      return
    end
    local combat = GR.Global("InCombatLockdown")
    if combat and combat() then GR.Print(L["the hotkey cannot be changed in combat"]); return end
    if button == "RightButton" then apply(nil); return end
    capturing = true
    btn:EnableKeyboard(true)
    show()
  end))
  btn:SetScript("OnKeyDown", GR.Guard("settings hotkey", function(_, key)
    if not capturing then return end
    if key == "ESCAPE" then stop(); return end
    local chord = GR.Keys.Chord(key)
    if chord then choose(chord) end
  end))
  btn:EnableKeyboard(false) -- setting OnKeyDown can switch keyboard input on, so turn it off until capture starts
  btn:SetScript("OnHide", stop)
  hotkeyStops[#hotkeyStops + 1] = stop
  refreshers[#refreshers + 1] = show
  return btn
end

-- Release the keyboard when combat starts, so a pending capture cannot swallow movement keys.
GR.On("PLAYER_REGEN_DISABLED", function() for _, stop in ipairs(hotkeyStops) do stop() end end)
GR.On("UPDATE_BINDINGS", function() S.Refresh() end)

-- Shared UI helpers for Install.lua.
S.UI = {
  BORDER = BORDER, RULE = RULE, GOLD = GOLD,
  Label = Label, Check = Check, Button = Button,
  Dropdown = ListDropdown, Tip = HoverTip, HotkeyButton = HotkeyButton,
  LanguageDropdown = LanguageDropdown, FitText = FitText, KeepFit = KeepFit, PREV = PREV, NEXT = NEXT,
}

-- Shared body builder: renders the exact 3-column Compass-style settings layout into `panel` (Canvas or Floating Popout).
local function buildBody(panel, isFloat)
  local ROW = 24
  Label(panel, S.NAME, 16, -14, "GameFontNormalHuge")
  local link = Check(panel, "Match All Grand Addons", 16, -42,
    function() return GR.ThemeKit.Linked() end, function(v) GR.ThemeKit.SetLinked(v) end, nil, nil, nil, 192)
  link:SetScript("OnEnter", GR.Guard("settings tip", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Match All Grand Addons"], 1, 1, 1)
    GameTooltip:AddLine(GR.ThemeKit.LinkHelp(), 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end))
  link:SetScript("OnLeave", GR.Guard("settings tip", function() if GameTooltip then GameTooltip:Hide() end end))
  -- Between the title and the Preset bar
  local _, langPopup = LanguageDropdown(panel, 154, -12, 130, isFloat and "GRLanguagePopupFloat" or "GRLanguagePopup", "ANCHOR_BOTTOM")

  -- Top-right Preset selector bar: < (290), dropdown (316, w=150), > (468), Save (498), Delete (558)
  local presetBtn, presetPopup, presetUpdate
  presetBtn, presetPopup, presetUpdate = ListDropdown(panel, 316, -12, 150,
    function() local name = S.MatchPreset(); return name and S.PresetLabel(name) or L["Custom (Unsaved)"] end,
    function()
      local match = S.MatchPreset()
      local items = {}
      local user = S.UserPresetNames()
      if #user > 0 then
        items[#items + 1] = { text = L["Saved"], header = true }
        for _, n in ipairs(user) do items[#items + 1] = { text = n, value = n, selected = (n == match) } end
      end
      items[#items + 1] = { text = L["Built-In"], header = true }
      for _, n in ipairs(BUILTIN_ORDER) do items[#items + 1] = { text = L[n], value = n, selected = (n == match) } end
      return items
    end,
    function(name) S.ApplyPreset(name) end,
    isFloat and "GRPresetPopupFloat" or "GRPresetPopup", 190)
  HoverTip(presetBtn, "Preset", "A preset sets zoom, size, opacities, line widths, and detail level together. Saved presets come first, then built-in presets.", "ANCHOR_BOTTOM")

  local function StepPreset(dir)
    local all = {}
    for _, n in ipairs(S.UserPresetNames()) do all[#all + 1] = n end
    for _, n in ipairs(BUILTIN_ORDER) do all[#all + 1] = n end
    local cur, idx = S.MatchPreset(), 0
    for i, n in ipairs(all) do if n == cur then idx = i end end
    if idx == 0 then idx = (dir > 0) and 0 or 1 end
    S.ApplyPreset(all[(idx - 1 + dir) % #all + 1])
  end
  Button(panel, PREV, 290, -12, 24, function() StepPreset(-1) end, "Previous Preset", "Applies the previous radar preset.", "ANCHOR_BOTTOM")
  Button(panel, NEXT, 468, -12, 24, function() StepPreset(1) end, "Next Preset", "Applies the next radar preset.", "ANCHOR_BOTTOM")

  local saveBtn = Button(panel, "Save", 498, -12, 56, function()
    if S.MatchPreset() then return end
    ShowDialog({
      text = L["Name your new radar preset:"], edit = true, default = "", yes = L["Save"],
      onYes = function(name)
        name = (name or ""):match("^%s*(.-)%s*$")
        if name == "" then return L["Enter a name."] end
        if S.IsBuiltin(name) then return L["That name belongs to a built-in preset."] end
        local f = GetDialog()
        if GR.DB().presets[name] and f.pendingOverwrite ~= name then
          f.pendingOverwrite = name
          return L["A preset with that name exists. Press Save again to overwrite it."]
        end
        S.SavePreset(name)
      end,
    })
  end, "Save Preset", "Saves your current radar settings as a reusable preset.", "ANCHOR_BOTTOM")

  local delBtn = Button(panel, "Delete", 558, -12, 60, function()
    local name = S.MatchPreset()
    if not name or S.IsBuiltin(name) then return end
    ShowDialog({
      text = format(L['Delete preset "%s"?'], name), yes = L["Delete"],
      onYes = function() S.DeletePreset(name) end,
    })
  end, "Delete Preset", "Deletes the selected saved preset. Built-in presets cannot be deleted.", "ANCHOR_BOTTOM")

  -- Second row: Theme selector bar matching Preset bar width and < / > buttons (290, 316 w=150, 468)
  Label(panel, "Theme", 242, -45, "GameFontNormal", 46)
  local themeBtn, themePopup = ListDropdown(panel, 316, -40, 150,
    function()
      return GR.Themes.Label(GR.Themes.Current())
    end,
    function()
      local now = GR.Themes.Current()
      local items = {}
      for _, n in ipairs(GR.Themes.AllNames()) do
        items[#items + 1] = { text = GR.Themes.Label(n), value = n, selected = n == now }
      end
      return items
    end,
    function(name) GR.Themes.Select(name) end,
    isFloat and "GRThemePopupFloat" or "GRThemePopup", 160)
  HoverTip(themeBtn, "Theme", "Color palette for radar walls, contours, routes, backdrop, and icons.", "ANCHOR_BOTTOM")

  local function StepTheme(dir)
    local all = GR.Themes.AllNames()
    local cur = GR.Themes.Current()
    local idx = 1
    for i, n in ipairs(all) do if n == cur then idx = i; break end end
    GR.Themes.Select(all[(idx - 1 + dir) % #all + 1])
  end
  Button(panel, PREV, 290, -40, 24, function() StepTheme(-1) end, "Previous Theme", "Applies the previous color theme.", "ANCHOR_BOTTOM")
  Button(panel, NEXT, 468, -40, 24, function() StepTheme(1) end, "Next Theme", "Applies the next color theme.", "ANCHOR_BOTTOM")

  local create = Button(panel, "Create", 498, -40, isFloat and 120 or 56, function()
    GR.ThemeKit.OpenCreator(GR.Themes.Current())
  end)
  create:SetScript("OnEnter", GR.Guard("settings tip", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText(L["Create Themes"], 1, 1, 1)
    GameTooltip:AddLine(GR.ThemeKit.CreateHelp(), 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end))
  create:SetScript("OnLeave", GR.Guard("settings tip", function() if GameTooltip then GameTooltip:Hide() end end))
  if not isFloat then
    Button(panel, "Live Popout...", 558, -40, 90, function() S.ToggleFloat() end,
      "Live Popout Window", "Opens a movable floating copy of this settings window so you can watch the radar live while adjusting sliders.", "ANCHOR_BOTTOM")
  end

  refreshers[#refreshers + 1] = function()
    presetUpdate()
    local match = S.MatchPreset()
    if saveBtn.Disable then if match then saveBtn:Disable() else saveBtn:Enable() end end
    if delBtn.Disable then if match and not S.IsBuiltin(match) then delBtn:Enable() else delBtn:Disable() end end
  end

  -- Column A (ax = 16, width 196): Map & Zoom -------------------------------------------------------------------------------------
  local ax, y = 16, -72
  Header(panel, "Map & Zoom", ax, y, 196)
  y = -108
  local function SlA(title, key, fmt, scale)
    local spec = Radar.NUMBERS[key]
    Slider(panel, title, ax, y, 132, spec[2], spec[3], spec[6],
      function() return Radar.Get(key) end,
      function(v) Radar.Set(key, v) end,
      fmt, scale or 1, spec[4], TIPS[key], false)
    y = y - 56
  end
  SlA("Zoom (px/yd)", "scale", Dec2, 1)
  SlA("Radar Size", "size", Px, 1)
  SlA("Overall Opacity", "alpha", Pct, 100)
  SlA("Route Opacity", "route", Pct, 100)
  SlA("Route Thickness", "routeSize", Dec2, 1)
  SlA("Line Budget", "budget", Plain, 1)
  SlA("Recenter Delay (s)", "recenter", Dec1, 1)
  SlA("Shatter Time (s)", "decay", Dec1, 1)

  -- Route API selector (supports Grand Navigator by default, Shortest Path Forever, PathLab, Polestar)
  local routeLabel = Label(panel, "Route API", ax, -549, "GameFontNormal")
  local routeBtn, routePopup = ListDropdown(panel, ax + 68, -544, 128,
    function() return GR.RadarSource and GR.RadarSource.ActiveLabel() or L["None"] end,
    function()
      local src = GR.RadarSource
      local choice = src and src.Choice() or "auto"
      local items = { { text = L["Auto (GN first)"], value = "auto", selected = choice == "auto" } }
      for _, p in ipairs(src and src.PROVIDERS or {}) do
        local ready = p.get() ~= nil
        items[#items + 1] = { text = ready and p.label or format(L["%s (off)"], p.label), value = p.id, selected = choice == p.id }
      end
      items[#items + 1] = { text = L["Off"], value = "off", selected = choice == "off" }
      return items
    end,
    function(id) if GR.RadarSource then GR.RadarSource.SetChoice(id) end end,
    isFloat and "GRRoutePopupFloat" or "GRRoutePopup", 185)
  routeBtn:SetScript("OnEnter", GR.Guard("settings tip", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Route API"], 1, 1, 1)
    GameTooltip:AddLine(L["Selects which navigation addon draws routes on the radar. Auto uses Grand Navigator first, then Shortest Path Forever, PathLab, or Polestar."], 0.8, 0.8, 0.8, true)
    local avail = GR.RadarSource and GR.RadarSource.Available() or {}
    if #avail >= 2 then
      local names = {}
      for _, p in ipairs(avail) do names[#names + 1] = p.label end
      GameTooltip:AddLine(format(L["Warning: multiple route addons detected (%s). Pick one here or disable extras."], table.concat(names, ", ")), 1, 0.7, 0.3, true)
    elseif #avail == 1 then
      GameTooltip:AddLine(format(L["Detected: %s"], avail[1].label), 0.4, 0.9, 0.4, true)
    else
      GameTooltip:AddLine(L["No supported route addon detected."], 0.65, 0.65, 0.65, true)
    end
    GameTooltip:Show()
  end))
  routeBtn:SetScript("OnLeave", GR.Guard("settings tip", function() if GameTooltip then GameTooltip:Hide() end end))
  refreshers[#refreshers + 1] = function()
    local avail = GR.RadarSource and GR.RadarSource.Available() or {}
    if #avail >= 2 then
      LocText(routeLabel, "Route (!)")
      routeLabel:SetTextColor(1, 0.7, 0.3)
    else
      LocText(routeLabel, "Route API")
      routeLabel:SetTextColor(1, 0.82, 0)
    end
    FitText(routeLabel, 64)
  end

  -- Column B (bx = 228, width 170): Display & Marks -------------------------------------------------------------------------------
  local bx = 228
  Header(panel, "Display", bx, -72, 170)
  y = -108
  local function Ck(text, get, set, tipTitle, tipBody, step)
    local b = Check(panel, text, bx, y, get, set, tipTitle, tipBody, 148, 150)
    y = y - (step or ROW)
    return b
  end
  local DROW = 22
  Ck("Show Radar", function() return Radar.On() end, function(v) Radar.SetOn(v) end, "Show Radar", "Shows the see-through vector map over the game view. Set the key with the Hotkey button.", DROW)
  Ck("Fade Edges", function() return Radar.FadeOn() end, function(v) Radar.SetFade(v) end, "Fade Edges", "Softly fades the map out toward the circular edge.", DROW)
  Ck("Drag View (Key+LMB)", function() return Radar.DragOn() end, function(v) Radar.SetDrag(v) end, "Drag View", "Hold the radar key and drag with left mouse button to pan up to 400 yards away.", DROW)
  Ck("Hide Out-Of-View Cells", function() return Radar.CullOn() end, function(v) Radar.SetCull(v) end, "Hide Out-Of-View Cells", "Skips drawing cells outside the circle for higher FPS.", DROW)
  Ck("Merge Touching Walls", function() return Radar.MergeOn() end, function(v) Radar.SetMerge(v) end, "Merge Touching Walls", "Merges collinear wall pieces into fewer segments.", DROW)
  Ck("Close Fill Pixel Seams", function() return Radar.SeamOn() end, function(v) Radar.SetSeam(v) end, "Close Pixel Seams", "Eliminates 1 px seams between neighboring unwalkable fill tiles.", DROW)
  Ck("Wait For Fill Pictures", function() return Radar.WaitOn() end, function(v) Radar.SetWait(v) end, "Wait For Fill Pictures", "Waits briefly for fill textures to finish loading before showing a cell.", DROW)
  Ck("Shatter On Hide", function() return Radar.ShatterOn() end, function(v) Radar.SetShatter(v) end, "Shatter On Hide", "Breaks the map apart over Shatter Time when hiding instead of vanishing.", DROW)
  Ck("Drawn X Target Mark", function() return Radar.MarkStyle() == "pirate" end, function(v) Radar.SetMarkStyle(v and "pirate" or "classic") end, "Target Mark Style", "Draws a sketched red X at route destinations (off: crossed bars).", DROW)
  Ck("Unlock To Move", function() return Radar.Unlocked() end, function(v) Radar.Unlock(v) end, "Unlock To Move", "Lets you drag the radar frame to reposition it on screen.", DROW)
  Ck("Record Diagnostics", function() return Radar.Recording() end, function(v) Radar.SetRecord(v) end, "Record Diagnostics", "Records the last 20 seconds of radar state for the Diagnostics report.", DROW)
  local hubChk = Ck("Grand Minimap Button", function() return GR.ThemeKit.HubShown() end, function(v) GR.ThemeKit.SetHubShown(v) end, nil, nil, DROW)
  hubChk:SetScript("OnEnter", GR.Guard("settings tip", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Grand Minimap Button"], 1, 1, 1)
    GameTooltip:AddLine(GR.ThemeKit.HubHelp(), 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end))
  hubChk:SetScript("OnLeave", GR.Guard("settings tip", function() if GameTooltip then GameTooltip:Hide() end end))

  Header(panel, "Marks & Style", bx, y - 6, 170)
  y = y - 38
  local function PCheck(kind, label, body)
    Ck(label, function() return GR.Places and GR.Places.On(kind) or false end,
      function(v) if GR.Places then GR.Places.Set(kind, v) end end, label, body)
  end
  PCheck("givers", "Quest Givers / Turn-ins", "Shows quest giver and turn-in icons from QuestieDB.")
  PCheck("objectives", "Quest Objectives", "Shows gold objective diamonds for tracked quests.")
  PCheck("services", "Vendors & Services", "Shows repair, inn, flight master, bank, trainer, and vendor icons.")
  PCheck("names", "Names Beside Icons", "Shows short names beside quest and service icons.")

  -- Cyclers matching Grand Compass HUD's Cycler buttons (170 px wide)
  local function Cycler(list, get, set, fmtLabel, tipTitle, tipBody)
    local btn = Button(panel, "", bx, y, 170, function()
      local cur, idx = get(), 1
      for i, v in ipairs(list) do if v == cur then idx = i break end end
      set(list[idx % #list + 1])
    end, tipTitle, tipBody)
    refreshers[#refreshers + 1] = function() btn:SetText(fmtLabel(get())); btn.Fit() end
    y = y - 28
  end
  Cycler(Radar.ARROW_NAMES, function() return Radar.ArrowStyle() end, function(v) Radar.SetArrowStyle(v) end,
    function(v) return format(L["Arrow: %s"], L[v]) end, "Player Arrow Style", "Golden arrowhead (classic) or Blizzard's minimap arrow. Click to cycle.")
  Cycler(Radar.DETAILS, function() return Radar.Detail() end, function(v) Radar.SetDetail(v) end,
    function(v) return format(L["Detail: %s"], L[v]) end, "Line Detail", "Balanced thins faint contours; Light hides plain contours; Full draws everything. Click to cycle.")

  -- Column C (cx = 412, width 232): Layers & Player/Icons -------------------------------------------------------------------------
  local cx = 412
  Header(panel, "Layers", cx, -72, 232)
  y = -104
  local function SlC(title, key, fmt, scale)
    local spec = Radar.NUMBERS[key]
    Slider(panel, title, cx, y, 76, spec[2], spec[3], spec[6],
      function() return Radar.Get(key) end,
      function(v) Radar.Set(key, v) end,
      fmt, scale or 1, spec[4], TIPS[key], true, 102)
    y = y - 24
  end
  SlC("Backdrop", "backdrop", Pct, 100)
  SlC("Unwalkable Fill", "fill", Pct, 100)
  SlC("Walls & Edges", "walls", Pct, 100)
  SlC("Other Floors", "floors", Pct, 100)
  SlC("Trees & Objects", "props", Pct, 100)
  SlC("Roads", "roads", Pct, 100)
  SlC("Terrain Contours", "contours", Pct, 100)
  SlC("Street Contours", "streets", Pct, 100)
  SlC("Wall Line Width", "wallWidth", Px, 1)
  SlC("Contour Width", "lineWidth", Px, 1)

  Header(panel, "Player & Icons", cx, y - 8, 232)
  y = y - 40
  SlC("Arrow Opacity", "player", Pct, 100)
  SlC("Arrow Size", "arrow", Px, 1)
  SlC("Cone Opacity", "cone", Pct, 100)
  SlC("Cone Size", "coneSize", Px, 1)
  SlC("Icon Opacity", "icons", Pct, 100)
  SlC("Label Opacity", "labels", Pct, 100)

  HotkeyButton(panel, cx, y - 6, 232)

  -- Bottom bar (exact Grand Compass HUD coordinates: rule at -576 w=628, buttons at -588) -----------------------------------------
  local rule = panel:CreateTexture(nil, "ARTWORK")
  rule:SetPoint("TOPLEFT", 16, -576); rule:SetSize(628, 1); rule:SetColorTexture(unpack(RULE))
  Button(panel, "Center Radar", 16, -588, 112, function() Radar.Reset() end,
    "Center Radar", "Returns the radar to the center of the screen and recenters the view.", "ANCHOR_TOP")
  Button(panel, "Rebuild Map", 134, -588, 112, function() Radar.Rebuild() end,
    "Rebuild Map", "Clears all laid-out cells and redraws the radar from scratch.", "ANCHOR_TOP")
  Button(panel, "Diagnostics", 252, -588, 112, function() GR.ShowText(L["Grand Radar Diagnostics (Ctrl+A, Ctrl+C to copy)"], Radar.Diagnose()) end,
    "Diagnostics", "Opens a copyable diagnostics report of settings, cells, memory, and errors.", "ANCHOR_TOP")
  Button(panel, "Reset Layers", 370, -588, 122, function() S.ResetLayers() end,
    "Reset Layers", "Resets layer opacities, line widths, arrow, cone, and icon sliders to defaults.", "ANCHOR_TOP")
  Button(panel, "Reset All Settings", 498, -588, 146, function() Radar.Reset(); Radar.Defaults() end,
    "Reset All Settings", "Resets every Grand Radar setting and position to defaults (saved presets are kept).", "ANCHOR_TOP")

  panel:SetScript("OnShow", GR.Guard("settings show", S.Refresh))
  panel:SetScript("OnHide", function()
    if presetPopup then presetPopup:Hide() end
    themePopup:Hide()
    langPopup:Hide()
    if routePopup then routePopup:Hide() end
    if dialog then dialog:Hide() end
  end)
end

-- Blizzard Options Canvas registration -------------------------------------------------------------------------------------------
local canvas, categoryID, builtCanvas
function S.BuildCanvas()
  if builtCanvas or not canvas then return canvas end
  builtCanvas = true
  buildBody(canvas, false)
  if GR.Themes and GR.Themes.RegisterDecor then
    GR.Themes.RegisterDecor(canvas, { inset = 1, layer = "BACKGROUND", sublevel = 1 }, { size = 12, thickness = 1.5, inset = 4 }, 624)
  end
  S.Refresh()
  return canvas
end

function S.Register()
  if categoryID or not CreateFrame then return false end
  canvas = CreateFrame("Frame", "GrandRadarOptionsPanel", UIParent)
  canvas.name = S.NAME
  canvas:SetScript("OnShow", GR.Guard("settings show", function() S.BuildCanvas(); S.Refresh() end))
  local blizz = GR.Global("Settings")
  if blizz and blizz.RegisterCanvasLayoutCategory and blizz.RegisterAddOnCategory then
    local ok, cat = pcall(blizz.RegisterCanvasLayoutCategory, canvas, canvas.name)
    if ok and cat then
      pcall(blizz.RegisterAddOnCategory, cat)
      categoryID = cat.GetID and cat:GetID() or cat
      return true
    end
  end
  local ioa = GR.Global("InterfaceOptions_AddCategory")
  if ioa then pcall(ioa, canvas); categoryID = canvas; return true end
  return false
end

function S.Open()
  if not categoryID then S.Register() end
  S.BuildCanvas()
  local blizz = GR.Global("Settings")
  if blizz and blizz.OpenToCategory and categoryID then
    local ok = pcall(blizz.OpenToCategory, categoryID)
    if ok then return true end
  end
  local iof = GR.Global("InterfaceOptionsFrame_OpenToCategory")
  if iof and canvas then pcall(iof, canvas); return true end
  return S.ToggleFloat()
end

-- Movable live floating popout ("/gradar config") --------------------------------------------------------------------------------
local floatFrame
function S.ToggleFloat()
  if not CreateFrame then return false end
  if not floatFrame then
    local f = CreateFrame("Frame", "GrandRadarFloatingSettings", UIParent)
    f:SetSize(660, 624)
    local sh = UIParent.GetHeight and UIParent:GetHeight() or 624
    local sw = UIParent.GetWidth and UIParent:GetWidth() or 660
    local fit = math.min(GR.GoodNumber(sh) and sh > 0 and (sh - 40) / 624 or 1, GR.GoodNumber(sw) and sw > 0 and (sw - 40) / 660 or 1)
    if fit < 1 then f:SetScale(fit) end
    f:SetPoint("CENTER", UIParent, "CENTER", 260, 0)
    f:SetFrameStrata("DIALOG"); f:SetMovable(true); f:SetClampedToScreen(true)
    f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local edge = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1); edge:SetColorTexture(unpack(BORDER))
    local back = f:CreateTexture(nil, "BACKGROUND"); back:SetAllPoints(); back:SetColorTexture(0.06, 0.06, 0.07, 0.97)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 2, 2)
    buildBody(f, true)
    if GR.Themes and GR.Themes.RegisterDecor then
      GR.Themes.RegisterDecor(f, { inset = 1, layer = "BACKGROUND", sublevel = 1 }, { size = 12, thickness = 1.5, inset = 4 })
    end
    f:Hide()
    floatFrame = f
  end
  if floatFrame:IsShown() then
    floatFrame:Hide()
  else
    if not Radar.On() then Radar.SetOn(true) end
    S.Refresh()
    floatFrame:Show()
  end
  return floatFrame:IsShown()
end

function S.Frame() return canvas end
function S.FloatFrame() return floatFrame end

-- Sync external changes (wheel zoom, slash commands) back into the UI controls.
Radar.OnSet = function() if not S.busy then S.Refresh() end end

GR.On("PLAYER_LOGIN", function() S.Register() end)
