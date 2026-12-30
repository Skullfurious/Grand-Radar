-- Grand Radar setup tour: opens automatically on first run (waiting for Grand Compass HUD's installer to finish
-- first when both are installed), and can be re-run at any time via /gradar install.
-- Built in the exact visual style of Grand Compass HUD's Install.lua: 6 short pages, live radar preview behind
-- the window, step dots, fade-in transitions, and closing in any way marks GrandRadarDB.tourDone = true.

local GR = GrandRadar
local Radar = GR.Radar
local format = string.format
local L, LocKey, LocText = GR.L, GR.LocKey, GR.LocText

local I = {}
GR.Install = I

local W, H = 560, 490
local STEPS = 6
local GOLD, GREY, GREEN, ORANGE = { 1, 0.82, 0 }, { 0.65, 0.65, 0.65 }, { 0.4, 0.9, 0.4 }, { 1, 0.7, 0.3 }

local frame, cur = nil, 0
local pages, dots = {}, {}
local pageT = 1
local told = false
local wasRadarOn = nil
local docked = false -- the window is at the left edge, clear of the radar preview

-- A wrapped text at a place on a page. `str` is an English key, shown in the language in use.
local function Text(parent, str, x, y, w, color, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
  fs:SetPoint("TOPLEFT", x, y); fs:SetWidth(w); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true)
  LocText(fs, str)
  if color then fs:SetTextColor(color[1], color[2], color[3]) end
  return fs
end

local function PageTitle(p, title, sub)
  GR.Settings.UI.KeepFit(Text(p, title, 24, -14, 500, GOLD, "GameFontNormalHuge"), 500)
  Text(p, sub, 24, -46, 500, GREY, "GameFontHighlightSmall")
end

-- Pages --------------------------------------------------------------------------------------------------------------------------

-- 1. Welcome
local function BuildWelcome(p)
  local UI = GR.Settings.UI
  local title = p:CreateFontString(nil, "OVERLAY"); GR.LocFont(title, STANDARD_TEXT_FONT, 32, "OUTLINE")
  title:SetPoint("TOP", p, "TOP", 0, -24); LocText(title, "Welcome to Grand Radar"); title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
  UI.KeepFit(title, W - 40)
  local sub = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  sub:SetPoint("TOP", title, "BOTTOM", 0, -8); LocText(sub, "A see-through vector map over your game view"); sub:SetTextColor(GREY[1], GREY[2], GREY[3])

  local CARDS = {
    { "1", LocKey("Look"), LocKey("Pick a performance preset and a color theme.") },
    { "2", LocKey("Hotkey"), LocKey("Bind a key to toggle, zoom with scroll wheel, and pan by dragging.") },
    { "3", LocKey("Marks"), LocKey("Choose quest givers, objectives, vendor icons, and names on the map.") },
    { "4", LocKey("Routes"), LocKey("Connect Grand Navigator, Shortest Path Forever, PathLab, or Polestar.") },
  }
  local cw, gap = 120, 10
  local x0 = (W - (4 * cw + 3 * gap)) / 2
  for i, c in ipairs(CARDS) do
    local card = CreateFrame("Frame", nil, p)
    card:SetSize(cw, 156); card:SetPoint("TOPLEFT", x0 + (i - 1) * (cw + gap), -114)
    local edge = card:CreateTexture(nil, "BACKGROUND", nil, -1)
    edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1); edge:SetColorTexture(unpack(UI.RULE))
    local bg = card:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.09, 0.09, 0.10, 1)
    local num = card:CreateFontString(nil, "OVERLAY"); GR.LocFont(num, STANDARD_TEXT_FONT, 26, "OUTLINE")
    num:SetPoint("TOPLEFT", 12, -10); num:SetText(c[1]); num:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    local head = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    head:SetPoint("TOPLEFT", 12, -46); LocText(head, c[2]); head:SetTextColor(1, 1, 1)
    UI.KeepFit(head, cw - 22)
    Text(card, c[3], 12, -68, cw - 22, GREY, "GameFontHighlightSmall")
  end
  local foot = Text(p, "About a minute. Every choice can be changed later with /gradar or /gradar config.", 40, -304, W - 80, GREY, "GameFontHighlightSmall")
  foot:SetJustifyH("CENTER")

  -- On the first page, so the rest of the tour is read in the language picked here.
  local LAB_W, LANG_W = 90, 200
  local lx = (W - LAB_W - 8 - LANG_W) / 2
  Text(p, "Language", lx, -342, LAB_W, GREY, "GameFontNormal"):SetJustifyH("RIGHT")
  local _, langPopup = UI.LanguageDropdown(p, lx + LAB_W + 8, -337, LANG_W, "GRInstallLanguagePopup")
  p:SetScript("OnHide", function() langPopup:Hide() end)
end

-- 2. Preset & Theme (live radar preview)
local function BuildLook(p)
  local UI = GR.Settings.UI
  local S = GR.Settings
  PageTitle(p, "Choose a preset & theme", "The radar behind this window updates live as you pick.")

  -- Preset row
  Text(p, "Preset (Default = Performance)", 24, -76, 300, GOLD, "GameFontNormal")
  local pBoxW = 260
  local pEdge = p:CreateTexture(nil, "BACKGROUND"); pEdge:SetColorTexture(unpack(UI.BORDER))
  pEdge:SetPoint("TOP", p, "TOP", 0, -96); pEdge:SetSize(pBoxW + 2, 34)
  local pFill = p:CreateTexture(nil, "BACKGROUND", nil, 1); pFill:SetColorTexture(0.1, 0.1, 0.12, 1)
  pFill:SetPoint("TOPLEFT", pEdge, "TOPLEFT", 1, -1); pFill:SetPoint("BOTTOMRIGHT", pEdge, "BOTTOMRIGHT", -1, 1)
  local pName = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  pName:SetPoint("CENTER", pEdge, "CENTER", 0, 0); pName:SetTextColor(1, 1, 1)

  -- Closes and reopens the radar so it is rebuilt with the new choice.
  local function Rebuild() Radar.Bounce() end

  local function StepPreset(dir)
    local list = S.BUILTIN_ORDER
    local match, idx = S.MatchPreset(), 0
    for i, n in ipairs(list) do if n == match then idx = i; break end end
    if idx == 0 then idx = (dir > 0) and 0 or 1 end
    S.ApplyPreset(list[(idx - 1 + dir) % #list + 1])
    Rebuild()
  end

  UI.Button(p, UI.PREV, (W - pBoxW) / 2 - 28 - 6, -101, 28, function() StepPreset(-1); if p.Refresh then p.Refresh() end end)
  UI.Button(p, UI.NEXT, (W + pBoxW) / 2 + 6, -101, 28, function() StepPreset(1); if p.Refresh then p.Refresh() end end)

  -- Theme row
  Text(p, "Color Theme", 24, -148, 300, GOLD, "GameFontNormal")
  local tBoxW = 260
  local tEdge = p:CreateTexture(nil, "BACKGROUND"); tEdge:SetColorTexture(unpack(UI.BORDER))
  tEdge:SetPoint("TOP", p, "TOP", 0, -168); tEdge:SetSize(tBoxW + 2, 54)
  local tFill = p:CreateTexture(nil, "BACKGROUND", nil, 1); tFill:SetColorTexture(0.1, 0.1, 0.12, 1)
  tFill:SetPoint("TOPLEFT", tEdge, "TOPLEFT", 1, -1); tFill:SetPoint("BOTTOMRIGHT", tEdge, "BOTTOMRIGHT", -1, 1)
  local tName = p:CreateFontString(nil, "OVERLAY"); GR.LocFont(tName, STANDARD_TEXT_FONT, 22, "OUTLINE")
  tName:SetPoint("TOP", tEdge, "TOP", 0, -8); tName:SetTextColor(1, 1, 1)
  local tCount = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  tCount:SetPoint("TOP", tName, "BOTTOM", 0, -2); tCount:SetTextColor(GREY[1], GREY[2], GREY[3])

  local themeList = GR.Themes.AllNames()
  local swatches = {}

  local function Update()
    themeList = GR.Themes.AllNames()
    local preset = S.MatchPreset()
    pName:SetText(preset and S.PresetLabel(preset) or L["Custom"])
    UI.FitText(pName, pBoxW - 12)
    local sel = GR.Themes.Current()
    local idx = 1
    for i, n in ipairs(themeList) do if n == sel then idx = i; break end end
    tName:SetText(GR.Themes.Label(sel))
    UI.FitText(tName, tBoxW - 12)
    tCount:SetText(format(L["%d of %d"], idx, #themeList))
    if p.matchChk then p.matchChk:SetChecked(GR.ThemeKit.Linked()) end
    for i, sw in ipairs(swatches) do
      local on = i == idx
      sw.edge:SetVertexColor(on and GOLD[1] or 0.25, on and GOLD[2] or 0.25, on and GOLD[3] or 0.25, 1)
      sw:SetSize(on and 18 or 14, on and 18 or 14)
      sw:SetFrameLevel(p:GetFrameLevel() + (on and 3 or 1)) -- the picked square covers its neighbours
    end
  end
  p.Refresh = Update

  local function StepTheme(dir)
    themeList = GR.Themes.AllNames()
    local sel, idx = GR.Themes.Current(), 1
    for i, n in ipairs(themeList) do if n == sel then idx = i; break end end
    GR.Themes.Select(themeList[(idx - 1 + dir) % #themeList + 1])
    Rebuild()
    Update()
  end

  UI.Button(p, UI.PREV, (W - tBoxW) / 2 - 28 - 6, -183, 28, function() StepTheme(-1) end)
  UI.Button(p, UI.NEXT, (W + tBoxW) / 2 + 6, -183, 28, function() StepTheme(1) end)

  -- One square per theme list entry, as many as fit
  local maxSw = math.min(#themeList, 28)
  local stepX = 18
  local totalW = maxSw * stepX
  for i = 1, maxSw do
    local n = themeList[i]
    local sw = CreateFrame("Button", nil, p)
    sw:SetSize(14, 14); sw:SetPoint("CENTER", p, "TOPLEFT", (W - totalW) / 2 + (i - 1) * stepX + 7, -245)
    sw.edge = sw:CreateTexture(nil, "BACKGROUND"); sw.edge:SetPoint("TOPLEFT", -2, 2); sw.edge:SetPoint("BOTTOMRIGHT", 2, -2)
    sw.edge:SetTexture("Interface\\Buttons\\WHITE8X8")
    local fill = sw:CreateTexture(nil, "ARTWORK"); fill:SetAllPoints(); fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    local pal = GR.Themes.PaletteFor(n)
    local c = pal and pal.accent or { 0.55, 0.82, 0.95 }
    fill:SetVertexColor(c[1], c[2], c[3], 1)
    sw:SetScript("OnClick", function() GR.Themes.Select(n); Rebuild(); Update() end)
    sw:SetScript("OnEnter", function(self)
      if not GameTooltip then return end
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(GR.Themes.Label(n), 1, 1, 1); GameTooltip:Show()
    end)
    sw:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    swatches[i] = sw
  end

  local matchChk = UI.Check(p, "Match All Grand Addons", (W - 260) / 2, -280,
    function() return GR.ThemeKit.Linked() end,
    function(v) GR.ThemeKit.SetLinked(v); Rebuild(); Update() end)
  p.matchChk = matchChk
  matchChk:SetHitRectInsets(0, -240, 0, 0)
  local hudNote = Text(p, "", 48, -310, W - 96, GREY, "GameFontHighlightSmall")
  hudNote:SetJustifyH("CENTER")

  p.OnOpen = function()
    if not Radar.On() then Radar.SetOn(true) end
    LocText(hudNote, "Pick a theme in any Grand addon and all of them use it.")
    Update()
  end
end

-- 3. Hotkey & Controls
local function BuildControls(p)
  local UI = GR.Settings.UI
  PageTitle(p, "Hotkey & controls", "Tap to show or hide the radar. Hold to zoom or drag the view.")

  UI.HotkeyButton(p, 24, -84, 280)
  Text(p, "Click the button, then press a key, key chord, or mouse button. Right-click clears it.", 24, -118, 500, GREY, "GameFontHighlightSmall")

  local rule = p:CreateTexture(nil, "ARTWORK"); rule:SetPoint("TOPLEFT", 24, -150); rule:SetSize(W - 48, 1); rule:SetColorTexture(unpack(UI.RULE))

  local c1 = UI.Check(p, "Fade Edges (soft circular mask)", 24, -168,
    function() return Radar.FadeOn() end, function(v) Radar.SetFade(v) end)
  c1:SetHitRectInsets(0, -300, 0, 0)
  local c2 = UI.Check(p, "Shatter On Hide (0.5s dissolve when hiding)", 24, -198,
    function() return Radar.ShatterOn() end, function(v) Radar.SetShatter(v) end)
  c2:SetHitRectInsets(0, -300, 0, 0)
  local c3 = UI.Check(p, "Drag View (hold hotkey + left mouse button to pan)", 24, -228,
    function() return Radar.DragOn() end, function(v) Radar.SetDrag(v) end)
  c3:SetHitRectInsets(0, -340, 0, 0)

  Text(p, "Tip: Hold your radar hotkey and scroll the mouse wheel to zoom in or out at any time.", 24, -280, 500, { 0.85, 0.85, 0.85 }, "GameFontHighlightSmall")
  p.OnOpen = function()
    c1:SetChecked(Radar.FadeOn())
    c2:SetChecked(Radar.ShatterOn())
    c3:SetChecked(Radar.DragOn())
  end
end

-- 4. Map Marks
local function BuildMarks(p)
  local UI = GR.Settings.UI
  PageTitle(p, "Map marks", "Choose which icons appear on the radar. Change any of these later in /gradar.")

  local function MarkCheck(y, kind, label, desc)
    local c = UI.Check(p, label, 24, y,
      function() return GR.Places and GR.Places.On(kind) or false end,
      function(v) if GR.Places then GR.Places.Set(kind, v) end end)
    c:SetHitRectInsets(0, -340, 0, 0)
    Text(p, desc, 48, y - 22, 460, GREY, "GameFontHighlightSmall")
    return c
  end

  local c1 = MarkCheck(-86, "givers", "Quest Givers & Turn-ins", "Exclamation marks and turn-in icons from QuestieDB.")
  local c2 = MarkCheck(-142, "objectives", "Quest Objectives", "Gold objective diamonds for your tracked quests.")
  local c3 = MarkCheck(-198, "services", "Vendors & Services", "Repair, innkeeper, flight master, bank, trainer, and vendor icons.")
  local c4 = MarkCheck(-254, "names", "Names Beside Icons", "Short labels beside nearby quest and service icons.")

  local qStatus = Text(p, "", 24, -320, 500, GREY, "GameFontHighlightSmall")
  p.OnOpen = function()
    if GR.Places then
      c1:SetChecked(GR.Places.On("givers"))
      c2:SetChecked(GR.Places.On("objectives"))
      c3:SetChecked(GR.Places.On("services"))
      c4:SetChecked(GR.Places.On("names"))
    end
    local qdb = GR.Global("QuestieDB") or GR.Global("QuestieLoader")
    if qdb then
      LocText(qStatus, "QuestieDB detected: quest and service marks are ready.")
      qStatus:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
    else
      LocText(qStatus, "QuestieDB not detected. Install or enable Questie / QuestieDB to show quest and service marks.")
      qStatus:SetTextColor(ORANGE[1], ORANGE[2], ORANGE[3])
    end
  end
end

-- 5. Route Addons (Grand Navigator, Shortest Path Forever, PathLab, Polestar)
local function BuildRoutes(p)
  local UI = GR.Settings.UI
  PageTitle(p, "Route addons", "Optional. Grand Radar draws routes from whichever navigation addon you use.")

  local src = GR.RadarSource
  local rows = {}
  for i, prov in ipairs(src and src.PROVIDERS or {}) do
    local y = -82 - (i - 1) * 48
    local name = Text(p, prov.label, 24, y, 220, GOLD, "GameFontNormal")
    local state = Text(p, "", 24, y - 16, 250, GREY, "GameFontHighlightSmall")
    local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    box:SetSize(245, 18); box:SetPoint("TOPLEFT", 285, y + 2); box:SetAutoFocus(false); box:SetText(prov.url); box:SetCursorPosition(0)
    box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    box:SetScript("OnTextChanged", function(self, user) if user then self:SetText(prov.url); self:HighlightText() end end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local useBtn = UI.Button(p, "Use This", 285, y + 2, 92, function()
      src.SetChoice(prov.id)
      if p.Refresh then p.Refresh() end
    end)
    useBtn:SetHeight(20)
    rows[i] = { name = name, state = state, box = box, useBtn = useBtn, prov = prov }
  end

  local multiNote = Text(p, "", 24, -280, 510, ORANGE, "GameFontHighlightSmall")
  local warnChk = UI.Check(p, "Warn me in chat when more than one route addon is active", 24, -318,
    function() return src and src.WarnOn() end,
    function(v) if src then src.SetWarn(v) end end)
  warnChk:SetHitRectInsets(0, -340, 0, 0)
  Text(p, "When several are enabled, Grand Navigator is used by default. You can switch anytime via Route API in /gradar.",
    24, -346, 510, GREY, "GameFontHighlightSmall")

  local function Refresh()
    if not src then return end
    local act = src.Active()
    local avail = src.Available()
    for _, r in ipairs(rows) do
      local ready = r.prov.get() ~= nil
      if ready then
        local active = (act == r.prov)
        LocText(r.state, active and "Found and in use." or "Found, not in use.")
        r.state:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
        r.box:Hide()
        r.useBtn:SetShown(#avail >= 2 and not active)
      else
        LocText(r.state, "Not found or switched off.")
        r.state:SetTextColor(ORANGE[1], ORANGE[2], ORANGE[3])
        r.box:Show()
        r.useBtn:Hide()
      end
    end
    if #avail >= 2 then
      LocText(multiNote, "Multiple route addons are active. Pick which one Grand Radar draws above, or disable extras in AddOns.")
    else
      LocText(multiNote, "")
    end
    warnChk:SetChecked(src.WarnOn())
  end
  p.Refresh = Refresh
  p.OnOpen = Refresh
end

-- 6. Done
local function BuildDone(p)
  local UI = GR.Settings.UI
  PageTitle(p, "You're all set", "A few commands worth knowing.")
  local ROWS = {
    { "/gradar", LocKey("Opens the full settings panel.") },
    { "/gradar config", LocKey("Opens the movable live settings popout.") },
    { "/gradar toggle | on | off", LocKey("Shows or hides the radar.") },
    { "/gradar unlock | lock | reset", LocKey("Moves the radar, locks it, or centers it.") },
    { "/gradar install", LocKey("Runs this setup tour again.") },
  }
  for i, r in ipairs(ROWS) do
    local y = -84 - (i - 1) * 28
    Text(p, r[1], 24, y, 200, GOLD, "GameFontHighlightSmall")
    Text(p, r[2], 232, y, 304, { 0.85, 0.85, 0.85 }, "GameFontHighlightSmall")
  end
  local rule = p:CreateTexture(nil, "ARTWORK"); rule:SetPoint("TOPLEFT", 24, -236); rule:SetSize(W - 48, 1); rule:SetColorTexture(unpack(UI.RULE))
  local showChk = UI.Check(p, "Keep the radar visible after closing setup", 24, -254,
    function() return Radar.On() end,
    function(v) Radar.SetOn(v); wasRadarOn = v end)
  showChk:SetHitRectInsets(0, -300, 0, 0)
  Text(p, "You can always toggle it with your radar hotkey or /gradar toggle.", 48, -280, 460, GREY, "GameFontHighlightSmall")
  p.OnOpen = function() showChk:SetChecked(Radar.On()) end
end

local BUILDERS = { BuildWelcome, BuildLook, BuildControls, BuildMarks, BuildRoutes, BuildDone }

-- The window ---------------------------------------------------------------------------------------------------------------------
local backBtn, nextBtn, stepText

-- Moves the window to the left edge and thins its background on the preview page; centres it elsewhere.
-- The window is only moved when this changes, so a dragged window stays where it was put.
local function Place(preview)
  frame.bg:SetColorTexture(0.06, 0.06, 0.07, preview and 0.85 or 0.98)
  if preview == docked then return end
  docked = preview
  frame:ClearAllPoints()
  if preview then
    frame:SetPoint("LEFT", UIParent, "LEFT", 16, -20)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, -20)
  end
end

-- Shows the step number and the wording of the forward button for the current page.
local function UpdateNav()
  stepText:SetText(format(L["Step %d of %d"], cur, STEPS))
  LocText(nextBtn, cur == 1 and "Begin" or cur == STEPS and "Finish" or "Next")
  nextBtn.Fit()
end

-- A language change updates the fixed texts by itself; the rest is worked out again here.
GR.OnLocaleChange(function()
  if not (frame and pages[cur]) then return end
  UpdateNav()
  if frame:IsShown() and pages[cur].OnOpen then pages[cur].OnOpen() end
end)

local function Go(n)
  n = math.max(1, math.min(STEPS, n))
  if pages[cur] then pages[cur]:Hide() end
  cur = n
  Place(n == 2)
  local p = pages[n]
  if not p then
    p = CreateFrame("Frame", nil, frame)
    p:SetPoint("TOPLEFT", 0, -44); p:SetPoint("BOTTOMRIGHT", 0, 58)
    pages[n] = p
    BUILDERS[n](p)
  end
  p:SetAlpha(0); p:Show(); pageT = 0
  if p.OnOpen then p.OnOpen() end
  for i, d in ipairs(dots) do
    if i == cur then d:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1); d:SetSize(10, 10)
    elseif i < cur then d:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.45); d:SetSize(8, 8)
    else d:SetVertexColor(0.4, 0.4, 0.4, 1); d:SetSize(8, 8) end
  end
  UpdateNav()
  backBtn:SetEnabled(cur > 1)
  if GR.Settings then GR.Settings.Refresh() end
end

local function Build()
  local UI = GR.Settings.UI
  local f = CreateFrame("Frame", "GRInstall", UIParent)
  f:SetSize(W, H); f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetToplevel(true)
  f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetClampedToScreen(true); f:Hide()
  f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local edge = f:CreateTexture(nil, "BACKGROUND", nil, -1)
  edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1); edge:SetColorTexture(unpack(UI.BORDER))
  local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.06, 0.07, 0.98)
  f.bg = bg
  if GR.Themes and GR.Themes.RegisterDecor then
    GR.Themes.RegisterDecor(f, { inset = 1, layer = "BACKGROUND", sublevel = 1 }, { size = 12, thickness = 1.5, inset = 4 })
  end
  if UISpecialFrames then table.insert(UISpecialFrames, "GRInstall") end

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 20, -14); LocText(title, "GRAND RADAR SETUP")
  stepText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  stepText:SetPoint("TOPRIGHT", -96, -19); stepText:SetTextColor(GREY[1], GREY[2], GREY[3])
  local skip = CreateFrame("Button", nil, f)
  skip:SetSize(70, 18); skip:SetPoint("TOPRIGHT", -16, -17)
  local skipText = skip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  skipText:SetAllPoints(); skipText:SetJustifyH("RIGHT"); LocText(skipText, "Skip tour"); skipText:SetTextColor(GREY[1], GREY[2], GREY[3])
  UI.KeepFit(skipText, 70)
  skip:SetScript("OnEnter", function() skipText:SetTextColor(1, 1, 1) end)
  skip:SetScript("OnLeave", function() skipText:SetTextColor(GREY[1], GREY[2], GREY[3]) end)
  skip:SetScript("OnClick", function() f:Hide() end)

  local top = f:CreateTexture(nil, "ARTWORK"); top:SetPoint("TOPLEFT", 20, -40); top:SetSize(W - 40, 1); top:SetColorTexture(unpack(UI.RULE))
  local bottom = f:CreateTexture(nil, "ARTWORK"); bottom:SetPoint("BOTTOMLEFT", 20, 56); bottom:SetSize(W - 40, 1); bottom:SetColorTexture(unpack(UI.RULE))

  backBtn = UI.Button(f, "Back", 20, -(H - 44), 100, function() Go(cur - 1) end)
  nextBtn = UI.Button(f, "Next", W - 20 - 120, -(H - 44), 120, function()
    if cur >= STEPS then f:Hide() else Go(cur + 1) end
  end)
  for i = 1, STEPS do
    local d = f:CreateTexture(nil, "ARTWORK"); d:SetTexture("Interface\\Buttons\\WHITE8X8")
    d:SetPoint("BOTTOM", f, "BOTTOM", (i - (STEPS + 1) / 2) * 18, 24)
    dots[i] = d
  end

  f.openT = 1
  f:SetScript("OnUpdate", function(self, elapsed)
    if self.openT < 1 then self.openT = math.min(1, self.openT + elapsed / 0.35); self:SetAlpha(self.openT) end
    if pageT < 1 and pages[cur] then pageT = math.min(1, pageT + elapsed / 0.3); pages[cur]:SetAlpha(pageT) end
  end)
  f:SetScript("OnHide", function()
    GR.DB().tourDone = true
    if wasRadarOn == false and Radar.On() then Radar.SetOn(false) end
    wasRadarOn = nil
    if not told then told = true; GR.Print(L["setup closed. Type /gradar install to run it again."]) end
  end)
  return f
end

-- Returns the setup wizard frame once created (for tests and diagnostics).
function I.Frame() return frame end

function I.Start()
  if not (CreateFrame and GR.Settings and GR.Settings.UI) then return end
  frame = frame or Build()
  wasRadarOn = Radar.On()
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, -20)
  docked = false
  frame.openT = 0; frame:SetAlpha(0)
  frame:Show()
  Go(1)
end

-- /gradar install: confirms reset to first-run defaults (saved presets are kept) and opens the setup tour.
if StaticPopupDialogs then
  StaticPopupDialogs["GR_RERUN_SETUP"] = {
    text = "", -- set in I.Rerun, in the language in use
    button1 = ACCEPT or "OK", button2 = CANCEL or "Cancel",
    OnAccept = function()
      Radar.Reset()
      Radar.Defaults()
      GR.DB().tourDone = false
      I.Start()
    end,
    OnShow = function(self) self:SetFrameStrata("TOOLTIP"); self:Raise() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  }
end

function I.Rerun()
  if StaticPopup_Show and StaticPopupDialogs and StaticPopupDialogs["GR_RERUN_SETUP"] then
    StaticPopupDialogs["GR_RERUN_SETUP"].text = L["Run the Grand Radar setup again? This resets Grand Radar settings to defaults (saved presets are kept)."]
    StaticPopup_Show("GR_RERUN_SETUP")
  else
    GR.DB().tourDone = false
    I.Start()
  end
end

-- First run: waits for Grand Compass HUD's installer to finish first when both addons are installed,
-- then opens after combat/death clears.
local function compassPending()
  local gch = GR.Global("GCHInstall")
  if gch and gch.IsShown and gch:IsShown() then return true end
  local cdb = GR.Global("GrandCompassHUDDB")
  if type(cdb) == "table" and not cdb.tourDone then return true end
  return false
end

local hookedGCH = false
local startedOnce = false
GR.On("PLAYER_ENTERING_WORLD", function()
  if startedOnce or not CreateFrame then return end
  startedOnce = true
  local ct = GR.Global("C_Timer")
  if not (ct and ct.After) then return end
  local tries = 0
  local function Try()
    if GR.DB().tourDone then return end
    if frame and frame:IsShown() then return end
    if compassPending() then
      local gch = GR.Global("GCHInstall")
      if gch and not hookedGCH and gch.HookScript then
        hookedGCH = true
        gch:HookScript("OnHide", function() ct.After(1, Try) end)
      end
      ct.After(2, Try)
      return
    end
    tries = tries + 1
    local combat = GR.Global("InCombatLockdown")
    local dead = GR.Global("UnitIsDeadOrGhost")
    if (combat and combat()) or (dead and dead("player")) then
      if tries < 24 then ct.After(5, Try) end
      return
    end
    I.Start()
  end
  -- 6.5s so Grand Compass HUD's 6s first-run timer creates GCHInstall first when both are fresh.
  ct.After(6.5, Try)
end)
