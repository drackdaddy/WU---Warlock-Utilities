local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Options page
-- General tab (where to start, the minimap icon and tooltip ID switches, slash
-- commands, the Discord link and the audio alert voice), Range tab (the range
-- display, in three sub-tabs), CDM tab with Cooldowns (the cooldown bar),
-- Abilities (which abilities are on it), Debuffs (the debuff tracker),
-- Demon Armor (the player frame timer), Custom (the custom cooldown bar) and
-- Appearance (the look the cooldown bars share) sub-tabs, Trinket tab (the
-- trinket and gear bars, rotation and mount swap) and Combat tab (moving the
-- game's combat text on its Text Mover sub-tab, the cursor ring on its Cursor
-- sub-tab, and threat, the target highlight and the nameplate health bar
-- style on its Threat sub-tab). The page is its own window, opened and closed
-- with /wu or the minimap icon, so it opens in combat too (Blizzard's
-- Settings panel won't). Drag it to move it, or its bottom right corner to
-- scale it; Escape or the X closes it. A
-- sidebar on the left picks the tab, with each tab's sub-tabs listed under it.
-- The window's colors are one of four themes, picked on the General tab
-- (Options window > Colors): Standard (the game's own menu look, default),
-- Affliction, Demonology or Destruction. It is a plain frame, and settings
-- that would change secure frames in combat wait for combat to end where they
-- are applied (see Trinkets.lua).
-- The header shows the addon version from the TOC's ## Version line, and a
-- Change Log button at the top right (see Changelog.lua).
-- SavedVariables: every setting in Core.lua's defaults except the ones only
--   set in Edit Mode (positions, icon sizes, "only show in combat", the threat
--   list's size)
--------------------------------------------------------------------------------
local WIDTH, HEIGHT, NAV_W, HEAD_H = 840, 640, 150, 40
local MIN_SCALE, MAX_SCALE = 0.5, 2
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- Window colors per theme (db.optTheme, see ns.LISTS.optTheme in Core.lua),
-- as RRGGBB: window, header and sidebar backgrounds, the border and rule
-- lines, the selected sidebar row, body text, muted text and the accent
-- (headings, bullets, the selected row's bar). The window's edge and
-- background textures, and how far inside the edge the header and sidebar
-- start (inset), are the rounded tooltip border on a flat color unless a
-- theme sets its own: Standard uses the game's dialog box frame, as its
-- menus do, with gold headings and white text.
local THEMES = {
  std = { panel = "ffffff", header = "141414", nav = "0a0a0a", border = "5a4a2a", active = "3a3118",
    text = "ffffff", muted = "a0a0a0", accent = "ffd100",
    edge = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 32, inset = 11,
    bg = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark" },
  aff = { panel = "0f1410", header = "151c16", nav = "0b0f0c", border = "2b3a2d", active = "1b261d",
    text = "dbe6dc", muted = "98ab9b", accent = "6fc24a" },
  demo = { panel = "120f17", header = "19151f", nav = "0d0b11", border = "352b42", active = "221b2b",
    text = "e2dbea", muted = "a699b3", accent = "a06be0" },
  destro = { panel = "161008", header = "1e160d", nav = "100b06", border = "3d2b19", active = "281c10",
    text = "ebdfd0", muted = "b3a08a", accent = "f07a22" },
}
local opt
local paints = {} -- functions that color one part of the window from the theme

-- The current theme's colors.
local function Theme()
  return THEMES[db.optTheme]
end

-- r, g, b (0 to 1) and alpha a (1 when nil) from an RRGGBB string.
local function RGB(hex, a)
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, a or 1
end

-- Colors part of the window with fn(theme) now, and again on every theme change.
local function Paint(fn)
  paints[#paints + 1] = fn
  fn(Theme())
end

-- Recolors the whole window from the current theme. Used by Colors
-- and when the window opens (after /wu reset).
local function Repaint()
  local t = Theme()
  for _, fn in ipairs(paints) do fn(t) end
end

-- Scales the window to db.optScale, or as large as fits the screen.
local function ApplyScale()
  opt:SetScale(math.min(db.optScale, UIParent:GetWidth() / WIDTH, UIParent:GetHeight() / HEIGHT))
end

-- Adds the corner grip that scales the window while dragged. The top left
-- corner stays put, and the text and controls scale with the window.
local function AddScaleGrip()
  local grip = CreateFrame("Button", nil, opt)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -6, 6)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  local left, top, startScale, startReach -- the window's corner and scale when the drag began
  -- How far the cursor is right of and below the window's top left corner.
  local function Reach()
    local x, y = GetCursorPosition()
    local ui = UIParent:GetEffectiveScale()
    return x / ui - left + top - y / ui
  end
  local function Follow()
    db.optScale = math.max(MIN_SCALE, math.min(MAX_SCALE, startScale * Reach() / startReach))
    ApplyScale()
    local scale = opt:GetScale() -- offsets are in the window's own scale
    opt:ClearAllPoints()
    opt:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / scale, top / scale)
  end
  local function Stop()
    if not left then return end
    grip:SetScript("OnUpdate", nil)
    db.optScale, left = opt:GetScale(), nil -- not more than fit on the screen
  end
  grip:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    startScale = opt:GetScale()
    left, top = opt:GetLeft() * startScale, opt:GetTop() * startScale
    startReach = Reach()
    grip:SetScript("OnUpdate", Follow)
  end)
  grip:SetScript("OnMouseUp", Stop)
  grip:SetScript("OnHide", Stop)
end

-- Shows the options window, or hides it when shown is false. Used by the combat text Move mode.
function ns.ShowOptions(shown)
  opt:SetShown(shown ~= false)
end

-- Opens the options window, or closes it if open. Used by /wu and the minimap
-- icon.
function ns.ToggleOptions()
  opt:SetShown(not opt:IsShown())
end

function ns.BuildOptions()
  -- Named so Escape can close it (UISpecialFrames holds frame names).
  opt = CreateFrame("Frame", "WUOptionsFrame", UIParent, "BackdropTemplate")
  opt:SetSize(WIDTH, HEIGHT)
  opt:SetPoint("CENTER")
  opt:SetFrameStrata("HIGH") -- below the color picker and other dialogs it opens
  opt:SetToplevel(true)
  opt:SetClampedToScreen(true)
  -- The tooltip border gives the window rounded corners; it is tinted with
  -- the theme's muted color at half strength for a soft edge. A theme with
  -- its own frame (Standard) shows its textures in their own colors.
  Paint(function(t)
    local inset = t.inset or 4
    opt:SetBackdrop({ bgFile = t.bg or WHITE, tile = t.bg ~= nil, tileSize = 32,
      edgeFile = t.edge or "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = t.edgeSize or 16,
      insets = { left = inset, right = inset, top = inset, bottom = inset } })
    opt:SetBackdropColor(RGB(t.panel))
    if t.edge then opt:SetBackdropBorderColor(1, 1, 1) else opt:SetBackdropBorderColor(RGB(t.muted, 0.5)) end
  end)
  opt:EnableMouse(true)
  opt:SetMovable(true)
  opt:RegisterForDrag("LeftButton")
  opt:SetScript("OnDragStart", opt.StartMoving)
  opt:SetScript("OnDragStop", opt.StopMovingOrSizing)
  opt:Hide()
  opt:SetScript("OnShow", function()
    Repaint()
    ApplyScale()
  end)
  AddScaleGrip()
  tinsert(UISpecialFrames, "WUOptionsFrame")
  local close = CreateFrame("Button", nil, opt, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -2, -4)

  -- Header: a band across the top with the addon's logo in a circle ringed in
  -- the accent color, the name and the version (read from the TOC so it is
  -- only ever set in one place).
  local head = opt:CreateTexture(nil, "BACKGROUND", nil, 1)
  local headLine = opt:CreateTexture(nil, "BORDER")
  headLine:SetPoint("TOPLEFT", head, "BOTTOMLEFT")
  headLine:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT")
  headLine:SetHeight(1)
  -- Returns a texture size px across on opt, cut to a circle by a mask.
  local function Circle(size, layer)
    local tex = opt:CreateTexture(nil, layer)
    tex:SetSize(size, size)
    local mask = opt:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(tex)
    tex:AddMaskTexture(mask)
    return tex
  end
  local mark = Circle(30, "ARTWORK")
  mark:SetPoint("LEFT", head, "LEFT", 12, 0)
  local logo = Circle(26, "OVERLAY")
  logo:SetPoint("CENTER", mark)
  logo:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Assets\\icon")
  local title = opt:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("LEFT", mark, "RIGHT", 8, 0)
  title:SetTextColor(1, 1, 1)
  title:SetText("WU")
  local subtitle = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  subtitle:SetPoint("LEFT", title, "RIGHT", 8, 0)
  subtitle:SetText("Warlock Utilities")
  local version = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  version:SetPoint("LEFT", subtitle, "RIGHT", 10, 0)
  version:SetText("v" .. C_AddOns.GetAddOnMetadata(addonName, "Version"))
  Paint(function(t)
    local inset = t.inset or 4
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", inset, -inset)
    head:SetPoint("TOPRIGHT", -inset, -inset)
    head:SetHeight(HEAD_H - inset)
    head:SetColorTexture(RGB(t.header))
    headLine:SetColorTexture(RGB(t.border))
    mark:SetColorTexture(RGB(t.accent))
    subtitle:SetTextColor(RGB(t.muted))
    version:SetTextColor(RGB(t.muted))
  end)

  ------------------------------------------------------------------------------
  -- Tabs
  ------------------------------------------------------------------------------
  -- Builds one page on parent per entry of list ({ key, name } each), from
  -- (x, y) off parent's top left to (right, bottom) off its bottom right.
  -- Returns the pages by key and a function that shows one of them. The
  -- sidebar (built at the end) picks them. A page added to pages afterwards
  -- has no sidebar row (the change log); showing it leaves every row
  -- unselected.
  local function Tabs(parent, list, x, y, right, bottom)
    local pages = {}
    for _, info in ipairs(list) do
      local page = CreateFrame("Frame", nil, parent)
      page:SetPoint("TOPLEFT", x, y)
      page:SetPoint("BOTTOMRIGHT", right, bottom)
      pages[info[1]] = page
    end
    return pages, function(name)
      for k, page in pairs(pages) do page:SetShown(k == name) end
    end
  end

  local TABS = {
    { "general", "General" }, { "range", "Range" }, { "cdm", "CDM" }, { "trinket", "Trinket" }, { "combat", "Combat" },
  }
  local pages, ShowTab = Tabs(opt, TABS, NAV_W + 18, -HEAD_H - 14, -18, 16)
  local subs = {} -- [tab key] = { list = sub-tabs, show = function }, for the sidebar

  ------------------------------------------------------------------------------
  -- Page builders
  -- Each tab is laid out like a short readme: gold headings with a rule under
  -- them, then bullets, commands or checkboxes. Begin(page) starts a page or a
  -- column; each piece is then anchored under the last one placed.
  ------------------------------------------------------------------------------
  local page, prev

  local function Begin(p) page, prev = p, nil end

  -- Splits p into two side-by-side columns 16 px apart; returns left, right.
  -- Pass each to Begin to fill it.
  local function Columns(p)
    local left = CreateFrame("Frame", nil, p)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMRIGHT", p, "BOTTOM", -8, 0)
    local right = CreateFrame("Frame", nil, p)
    right:SetPoint("TOPRIGHT")
    right:SetPoint("BOTTOMLEFT", p, "BOTTOM", 8, 0)
    return left, right
  end

  -- Tab buttons across the top of p, one per entry of list ({ key, name }
  -- each), with a page under them for each; the first shows. The shown
  -- tab's name is in the accent color. Returns the pages by key.
  local function InnerTabs(p, list)
    local tabPages, buttons, shown, theme = {}, {}, list[1][1], nil
    local function Draw()
      for k, tabPage in pairs(tabPages) do tabPage:SetShown(k == shown) end
      for k, b in pairs(buttons) do
        if k == shown then b:LockHighlight() else b:UnlockHighlight() end
        if theme then b:GetFontString():SetTextColor(RGB(k == shown and theme.accent or theme.text)) end
      end
    end
    for i, info in ipairs(list) do
      local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
      b:SetSize(110, 22)
      b:SetText(info[2])
      b:SetPoint("TOPLEFT", 4 + (i - 1) * 116, -2)
      b:SetScript("OnClick", function()
        shown = info[1]
        Draw()
      end)
      buttons[info[1]] = b
      local tabPage = CreateFrame("Frame", nil, p)
      tabPage:SetPoint("TOPLEFT", 0, -32)
      tabPage:SetPoint("BOTTOMRIGHT")
      tabPages[info[1]] = tabPage
    end
    Paint(function(t)
      theme = t
      Draw()
    end)
    Draw()
    return tabPages
  end

  -- Anchors region under the previous one (gap pixels down, x pixels in). A
  -- stretched region also reaches the page's right edge, so text wraps there.
  local function Place(region, gap, x, stretch)
    if prev then
      region:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", x or 0, -gap)
    else
      region:SetPoint("TOPLEFT", 4, -4)
    end
    if stretch then region:SetPoint("RIGHT", page, "RIGHT", -4, 0) end
    prev = region
  end

  -- White text for names the player looks for on screen (keys, settings).
  local function Key(text) return "|cffffffff" .. text .. "|r" end

  local function Heading(text)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    Place(fs, 18, 0, true)
    local rule = page:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    Place(rule, 4, 0, true)
    Paint(function(t)
      fs:SetTextColor(RGB(t.accent))
      rule:SetColorTexture(RGB(t.accent, 0.35))
    end)
  end

  -- Body text wrapped to the page width; returns the font string.
  local function Text(text, gap, x)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    fs:SetSpacing(4)
    fs:SetText(text)
    Place(fs, gap or 8, x, true)
    Paint(function(t) fs:SetTextColor(RGB(t.text)) end)
    return fs
  end

  -- One text block with an accent-colored bullet before each line.
  local function Bullets(lines)
    local fs = Text("")
    Paint(function(t)
      local bullet = "|cff" .. t.accent .. "\226\128\162|r  "
      fs:SetText(bullet .. table.concat(lines, "\n" .. bullet))
    end)
  end

  -- One slash command: the command in the accent color (w px wide, 88 when nil), then its
  -- description on one line that ends at the page's right edge.
  local function Command(cmd, desc, w)
    local c = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c:SetWidth(w or 88)
    c:SetJustifyH("LEFT")
    c:SetText(cmd)
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("LEFT", c, "RIGHT", 8, 0)
    d:SetPoint("RIGHT", page, "RIGHT", -4, 0)
    d:SetJustifyH("LEFT")
    d:SetWordWrap(false)
    d:SetText(desc)
    Place(c, 6)
    Paint(function(t)
      c:SetTextColor(RGB(t.accent))
      d:SetTextColor(RGB(t.text))
    end)
  end

  -- Setting controls (checkboxes, steppers, dropdowns and color swatches). Each has a label and
  -- a Draw method that draws it from db. All are redrawn when their page
  -- shows (so /wu reset is reflected) and after any of them changes, so a
  -- control whose disabled() returns true is greyed out as soon as the
  -- setting it depends on changes.
  local controls = {}
  local function RefreshControls()
    for _, c in ipairs(controls) do
      local off = c.disabled and c.disabled()
      c:SetEnabled(not off)
      if c.reset then c.reset:SetEnabled(not off) end
      c.label:SetFontObject(off and "GameFontDisable" or "GameFontHighlight")
      c:Draw()
    end
  end

  -- Audio alert settings are read when an alert plays (see Alerts.lua), so
  -- changing one needs nothing else applied.
  local function Nothing() end

  -- Every control's label starts this far right of the page's left edge, so
  -- labels line up whatever the control's size.
  local LABEL_X = 26

  -- Places control under the previous piece with its left edge indent pixels
  -- from the page's left edge, gives it a label at LABEL_X and adds it to
  -- controls. Place offsets from the previous piece, so the previous
  -- control's indent is taken off.
  local function AddControl(control, label, indent, disabled)
    control.disabled, control.indent = disabled, indent
    control.label = control:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    control.label:SetPoint("LEFT", control, "LEFT", LABEL_X - indent, 0)
    control.label:SetText(label)
    control:SetScript("OnShow", RefreshControls)
    Place(control, 6, indent - (prev and prev.indent or 0))
    controls[#controls + 1] = control
  end

  -- Checkbox for an "off" setting: checked while db[key] is false. apply runs
  -- after a click.
  local function OnOff(label, key, apply, disabled)
    local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    function cb:Draw() self:SetChecked(not db[key]) end
    cb:SetScript("OnClick", function(self)
      db[key] = not self:GetChecked()
      apply()
      RefreshControls()
    end)
    -- The checkbox art has a few transparent pixels around the box, so -4
    -- lines the box up with the text above.
    AddControl(cb, label, -4, disabled)
  end

  -- Number setting db[key], from low to high in steps of step: the label, then
  -- - and + buttons with the value between them. The control itself is an
  -- empty box the size of a checkbox, so the label lines up with the others.
  -- apply runs after every change.
  local function Stepper(label, key, low, high, step, apply, disabled)
    local st = CreateFrame("Frame", nil, page)
    st:SetSize(26, 26)
    local value = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    value:SetWidth(30)
    local function StepButton(text, dir)
      local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
      b:SetSize(24, 22)
      b:SetText(text)
      b:SetScript("OnClick", function()
        db[key] = math.min(high, math.max(low, db[key] + dir * step))
        apply()
        RefreshControls()
      end)
      return b
    end
    local minus, plus = StepButton("-", -1), StepButton("+", 1)
    function st:Draw() value:SetText(db[key]) end
    function st:SetEnabled(on)
      minus:SetEnabled(on)
      plus:SetEnabled(on)
      value:SetFontObject(on and "GameFontHighlight" or "GameFontDisable")
    end
    AddControl(st, label, -4, disabled)
    minus:SetPoint("LEFT", st.label, "RIGHT", 10, 0)
    value:SetPoint("LEFT", minus, "RIGHT", 2, 0)
    plus:SetPoint("LEFT", value, "RIGHT", 2, 0)
  end

  -- Slider for a whole number from low to high, in steps of step (1 when
  -- nil): the label, with Blizzard's slider (arrows at each end, the value on
  -- its right) under it. key is a db
  -- key, or { get = function, set = function } for a game setting. apply runs
  -- after the player moves it, not when the page redraws it. The control is an
  -- empty box tall enough for both, so the label lines up with the others.
  local function Slider(label, key, low, high, apply, disabled, step)
    local get = type(key) == "table" and key.get or function() return db[key] end
    local set = type(key) == "table" and key.set or function(v) db[key] = v end
    local sl = CreateFrame("Frame", nil, page)
    sl:SetSize(26, 42)
    local bar = CreateFrame("Frame", nil, page, "MinimalSliderWithSteppersTemplate")
    bar:SetWidth(220)
    local Right = MinimalSliderWithSteppersMixin.Label.Right
    bar:Init(get(), low, high, (high - low) / (step or 1), { [Right] = CreateMinimalSliderFormatter(Right) })
    bar:RegisterCallback("OnValueChanged", function(_, v)
      if v ~= get() then
        set(v)
        apply()
      end
    end, sl)
    function sl:Draw() bar:SetValue(get()) end
    function sl:SetEnabled(on) bar:SetEnabled(on) end
    AddControl(sl, label, -4, disabled)
    sl.label:ClearAllPoints()
    sl.label:SetPoint("TOPLEFT", sl, "TOPLEFT", LABEL_X + 4, 0)
    bar:SetPoint("TOPLEFT", sl.label, "BOTTOMLEFT", -6, -4)
  end

  -- Dropdown: the label, then Blizzard's dropdown button showing the current
  -- choice, one of the { value, name } pairs getList() returns when the menu
  -- opens. get() returns the current value and set(value) stores a pick. Like
  -- the stepper, the control itself is an empty checkbox-sized box so the
  -- label lines up.
  local function Pick(label, getList, get, set, disabled)
    local ch = CreateFrame("Frame", nil, page)
    ch:SetSize(26, 26)
    local dd = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    dd:SetWidth(150)
    dd:SetupMenu(function(_, root)
      for _, o in ipairs(getList()) do
        root:CreateRadio(o[2], function() return get() == o[1] end, function()
          set(o[1])
          RefreshControls()
        end)
      end
    end)
    -- Regenerating the menu updates the shown choice (after /wu reset).
    function ch:Draw() dd:GenerateMenu() end
    function ch:SetEnabled(on) dd:SetEnabled(on) end
    AddControl(ch, label, -4, disabled)
    dd:SetPoint("LEFT", ch, "LEFT", 130, 0)
  end

  -- Dropdown for db[key], one of the ns.LISTS[key] choices (see Core.lua), or
  -- of the list getList returns. apply runs after a pick.
  local function Choice(label, key, apply, disabled, getList)
    Pick(label, getList or function() return ns.LISTS[key] end, function() return db[key] end,
      function(v)
        db[key] = v
        apply()
      end, disabled)
  end

  -- Checkbox drawn from get(); set(checked) runs after a click.
  local function Check(label, get, set, disabled)
    local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    function cb:Draw() self:SetChecked(get()) end
    cb:SetScript("OnClick", function(self)
      set(self:GetChecked())
      RefreshControls()
    end)
    AddControl(cb, label, -4, disabled)
  end

  -- Grid of clickable icon slots, perRow to a row and at most max, one per
  -- entry of the list spec.list() returns, in order. spec.look(e) returns the
  -- entry's texture, name, whether it is left off the bar (drawn faded) and
  -- whether it glows (a gold tick in the corner). Clicking a slot selects it
  -- (spec.select(i); spec.selected() says which is, outlined in the accent color), and
  -- dragging a slot onto another runs spec.move(from, to) (no dragging when
  -- spec.move is nil). spec.tip replaces the tooltip's how-to line.
  -- spec.empty is shown while the list is empty.
  local SLOT, SLOT_GAP = 36, 6
  local function SlotGrid(max, perRow, spec)
    local grid = CreateFrame("Frame", nil, page)
    grid:SetSize(perRow * (SLOT + SLOT_GAP), math.ceil(max / perRow) * (SLOT + SLOT_GAP))
    local empty = grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("TOPLEFT", 0, -4)
    empty:SetText(spec.empty or "")
    local slots, from = {}, nil
    function grid:Draw()
      local list = spec.list()
      empty:SetShown(#list == 0)
      for i, b in ipairs(slots) do
        local e = list[i]
        b:SetShown(e ~= nil)
        if e then
          local tex, _, off, glow = spec.look(e)
          b.icon:SetTexture(tex)
          b.icon:SetDesaturated(off)
          b.icon:SetAlpha(off and 0.35 or 1)
          b.tick:SetShown(glow)
          b.sel:SetShown(i == spec.selected())
        end
      end
    end
    function grid:SetEnabled(on)
      for _, b in ipairs(slots) do b:SetEnabled(on) end
      grid:SetAlpha(on and 1 or 0.5)
    end
    for i = 1, max do
      local b = CreateFrame("Button", nil, grid)
      b:SetSize(SLOT, SLOT)
      b:SetPoint("TOPLEFT", ((i - 1) % perRow) * (SLOT + SLOT_GAP), -math.floor((i - 1) / perRow) * (SLOT + SLOT_GAP))
      b.icon = b:CreateTexture(nil, "ARTWORK")
      b.icon:SetAllPoints()
      b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
      b.tick = b:CreateTexture(nil, "OVERLAY")
      b.tick:SetSize(16, 16)
      b.tick:SetPoint("TOPRIGHT", 4, 4)
      b.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
      b.tick:SetVertexColor(1, 0.82, 0.2)
      b.sel = CreateFrame("Frame", nil, b, "BackdropTemplate")
      b.sel:SetPoint("TOPLEFT", -3, 3)
      b.sel:SetPoint("BOTTOMRIGHT", 3, -3)
      b.sel:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
      Paint(function(t) b.sel:SetBackdropBorderColor(RGB(t.accent)) end)
      if spec.move then b:RegisterForDrag("LeftButton") end
      b:SetScript("OnClick", function()
        spec.select(i)
        RefreshControls()
      end)
      b:SetScript("OnDragStart", function(self)
        from = i
        self:SetAlpha(0.4)
      end)
      b:SetScript("OnDragStop", function(self)
        self:SetAlpha(1)
        for to, t in ipairs(slots) do
          if to ~= from and t:IsShown() and t:IsMouseOver() then
            spec.move(from, to)
            RefreshControls()
            break
          end
        end
        from = nil
      end)
      b:SetScript("OnEnter", function(self)
        local _, name = spec.look(spec.list()[i])
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(name or "?", 1, 1, 1)
        GameTooltip:AddLine(spec.tip or "Click: select. Drag: move.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", GameTooltip_Hide)
      slots[i] = b
    end
    grid.label = grid:CreateFontString() -- RefreshControls sets every control's label font
    grid:SetScript("OnShow", RefreshControls)
    Place(grid, 8, 0)
    controls[#controls + 1] = grid
    return grid
  end

  -- Moves entry from to position to in list l (the others shift along).
  local function Move(l, from, to)
    table.insert(l, to, table.remove(l, from))
  end

  -- Color swatch for db[key] ({ r, g, b, a }). Clicking it opens Blizzard's
  -- color picker, with opacity unless noAlpha (then a stays 1); changes apply
  -- as the color is picked, and
  -- Cancel puts back the color from before it opened. The Default button next
  -- to it restores the default color. apply runs after every change.
  local function ColorSwatch(label, key, apply, disabled, noAlpha)
    local sw = CreateFrame("Button", nil, page) -- the size of the checkbox's box
    sw:SetSize(20, 20)
    local edge = sw:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(0.6, 0.58, 0.52, 1)
    local fill = sw:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", -2, 2)
    function sw:Draw()
      local c = db[key]
      fill:SetColorTexture(c.r, c.g, c.b, c.a)
    end
    local function Set(r, g, b, a)
      db[key] = { r = r, g = g, b = b, a = a }
      apply()
      RefreshControls()
    end
    local function FromPicker()
      local r, g, b = ColorPickerFrame:GetColorRGB()
      Set(r, g, b, noAlpha and 1 or ColorPickerFrame:GetColorAlpha())
    end
    sw:SetScript("OnClick", function()
      local old = db[key]
      ColorPickerFrame:SetupColorPickerAndShow({
        r = old.r, g = old.g, b = old.b, opacity = old.a, hasOpacity = not noAlpha,
        swatchFunc = FromPicker, opacityFunc = FromPicker,
        cancelFunc = function() Set(old.r, old.g, old.b, old.a) end,
      })
    end)
    AddControl(sw, label, 0, disabled)
    sw.reset = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    sw.reset:SetSize(80, 22)
    sw.reset:SetText("Default")
    sw.reset:SetPoint("LEFT", sw.label, "RIGHT", 12, 0)
    sw.reset:SetScript("OnClick", function()
      local c = ns.Default(key)
      Set(c.r, c.g, c.b, c.a)
    end)
  end

  ------------------------------------------------------------------------------
  -- General tab, in two columns so it fits the window. The Discord link is a
  -- read-only edit box because addons can't open URLs or write to the
  -- clipboard; clicking it selects the text for Ctrl+C.
  ------------------------------------------------------------------------------
  local DISCORD = "https://discord.gg/Xja4mR87Bk"
  local left, right = Columns(pages.general)

  Begin(left)
  Heading("Getting started")
  Bullets({
    "Debuffs, Demon Armor and cooldown bars: the " .. Key("CDM") .. " tab.",
    "Distance to your target: the " .. Key("Range") .. " tab.",
    "Trinkets and usable gear: the " .. Key("Trinket") .. " tab.",
    "Threat, cursor ring and combat text: the " .. Key("Combat") .. " tab.",
  })

  Heading("Moving things")
  Bullets({
    "Press " .. Key("Esc") .. ", choose " .. Key("Edit Mode") .. " and click anything with a " .. Key("WU") .. " name.",
    "Drag it, or use the " .. Key("arrow keys") .. " (" .. Key("Shift") .. ": 10 pixels). Its size is set there too.",
    "Each Edit Mode layout keeps its own positions.",
  })

  Heading("Minimap icon")
  Text("Click it to open these options; right-click to unlock the trinket bars. Drag it around the minimap's edge"
    .. " to move it.")
  OnOff("Show minimap icon", "minimapOff", ns.RefreshMinimap)

  Heading("Options window")
  Choice("Colors", "optTheme", Repaint)

  Begin(right)
  Heading("Slash commands")
  Command("/wu", "Open options")
  Command("/wu reset", "Reset all settings")
  Command("/wu range", "Range debug commands")

  Heading("Bugs, features and questions")
  Text("Join the WU Discord:")
  -- InputBoxTemplate draws its border outside the box, hence the 6px inset.
  local link = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
  link:SetHeight(20)
  link:SetAutoFocus(false)
  link:SetText(DISCORD)
  link:SetCursorPosition(0)
  Place(link, 6, 6)
  link:SetPoint("RIGHT", page, "RIGHT", -6, 0)
  local function SelectAll(self) self:HighlightText() end
  link:SetScript("OnEditFocusGained", SelectAll)
  link:SetScript("OnMouseUp", SelectAll)
  -- Typing or pasting puts the link back, so it can't be changed.
  link:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(DISCORD)
      self:HighlightText()
    end
  end)
  Text("Click the link, then press Ctrl+C to copy.", 6, -6)

  -- The voice and sound channel every audio alert uses.
  Heading("Audio alert voice")
  Choice("Voice", "alertVoice", Nothing)
  Choice("Sound channel", "alertChannel", Nothing)
  local test = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  test:SetSize(80, 22)
  test:SetText("Test")
  test:SetScript("OnClick", function() ns.PlayAlert("corruption") end)
  Place(test, 8, 4)

  Heading("Tooltips")
  Check("Show item and spell IDs on tooltips", function() return db.tooltipIds end, function(on)
    db.tooltipIds = on
  end)

  ------------------------------------------------------------------------------
  -- Range tab (see Range.lua), in three sub-tabs: Display (what it shows, when
  -- and how it looks), Nameplate & Labels (the nameplate display and the
  -- focus and mouseover labels) and Zones (zones set by hand, colours and the
  -- debug commands). Everything but the display switch is greyed out while the
  -- display is off, and each group's settings while that group is off.
  ------------------------------------------------------------------------------
  do
    local list = { { "display", "Display" }, { "plates", "Nameplate & Labels" }, { "zones", "Zones" } }
    local sub, ShowSub = Tabs(pages.range, list, 0, 0, 0, 0)
    subs.range = { list = list, show = ShowSub }
    local function Off() return db.rangeOff end
    local function NotTape() return db.rangeOff or db.rangeLook ~= "tape" end

    -- Display
    local left, right = Columns(sub.display)
    Begin(left)
    Heading("Distance to your target")
    Bullets({
      Key("Red") .. " melee, " .. Key("green") .. " Fear range, " .. Key("blue") .. " casting range.",
      Key("Grey") .. " out of range, or a friendly player.",
      "Ranges come from your spells, so range talents count. The label says " .. Key("AFFLICTION") .. " or "
        .. Key("DESTRUCTION") .. " where only that school reaches.",
      Key("no data") .. ": the game gave no range answer.",
      "Move it in " .. Key("Edit Mode") .. " (" .. Key("WU Range Display") .. ").",
    })
    Heading("Show")
    OnOff("Show range display", "rangeOff", ns.RefreshRange)
    OnOff("Show out of combat", "rangeOocOff", ns.RefreshRange, Off)
    OnOff("Show on friendly players", "rangeFriendlyOff", ns.RefreshRange, Off)
    OnOff("Show \"yd\" after the number", "rangeUnitOff", ns.RefreshRange,
      function() return db.rangeOff or db.rangeLook == "badge" end)
    Heading("Credits")
    Text("Thanks to " .. Key("artand") .. " (Andrii Zolotarenko), creator of the "
      .. Key("Good Range") .. " addon, for the idea behind this range display. "
      .. "It is adapted from Good Range under the MIT license.")

    Begin(right)
    Heading("Look")
    Choice("Look", "rangeLook", ns.RefreshRange, Off)
    Choice("Font", "rangeTextFont", ns.RefreshRange, Off)
    Stepper("Font size", "rangeSize", 12, 64, 2, ns.RefreshRange, Off)
    Stepper("Opacity (%)", "rangeOpacity", 10, 100, 10, ns.RefreshRange, Off)
    Heading("Tape")
    Stepper("Width", "rangeWidth", 80, 300, 10, ns.RefreshRange, NotTape)
    Stepper("Height", "rangeHeight", 16, 60, 1, ns.RefreshRange, NotTape)
    Stepper("Pixels per yard", "rangeScale", 10, 40, 2, ns.RefreshRange, NotTape)

    -- Nameplate & Labels
    left, right = Columns(sub.plates)
    Begin(left)
    Heading("Nameplate")
    Bullets({
      "Puts the display on your target's nameplate, with the same look.",
      Key("Nameplate") .. " uses the screen spot while the target has no nameplate.",
    })
    local function NoPlate() return db.rangeOff or db.rangePlace == "screen" end
    Choice("Show on", "rangePlace", ns.RefreshRange, Off)
    Stepper("Height above nameplate", "rangePlateY", 0, 60, 2, ns.RefreshRange, NoPlate)
    Stepper("Nameplate size (%)", "rangePlateScale", 50, 150, 10, ns.RefreshRange, NoPlate)

    Begin(right)
    Heading("Focus and mouseover")
    Bullets({
      "Small labels with the distance to your focus and to the unit under the mouse.",
      "Move the focus label in " .. Key("Edit Mode") .. " (" .. Key("WU Range Focus") .. "); with nameplates on, it sits on the focus's nameplate.",
    })
    OnOff("Focus label", "rangeFocusOff", ns.RefreshRange, Off)
    OnOff("Mouseover label", "rangeMouseOff", ns.RefreshRange, Off)
    Stepper("Label size (%)", "rangeLabelScale", 50, 200, 10, ns.RefreshRange,
      function() return db.rangeOff or db.rangeFocusOff and db.rangeMouseOff end)

    -- Zones
    left, right = Columns(sub.zones)
    Begin(left)
    Heading("Zones")
    Bullets({
      Key("Automatic") .. " zones follow your own spells' ranges.",
      "Untick it to set them by hand, in a row from 0 yd: each ends where you set it.",
      "Set a zone's end to the one before it to leave it out.",
    })
    local function Auto() return db.rangeOff or not db.rangeAutoOff end
    OnOff("Automatic zones", "rangeAutoOff", ns.RefreshRange, Off)
    Stepper("Melee (red) to", "rangeZone1", 0, 50, 1, ns.RefreshRange, Auto)
    Stepper("Fear (green) to", "rangeZone2", 0, 50, 1, ns.RefreshRange, Auto)
    Stepper("Casting (blue) to", "rangeZone3", 0, 50, 1, ns.RefreshRange, Auto)

    Begin(right)
    Heading("Colors")
    ColorSwatch("Melee", "rangeColorMelee", ns.RefreshRange, Off, true)
    ColorSwatch("Fear", "rangeColorFear", ns.RefreshRange, Off, true)
    ColorSwatch("Casting", "rangeColorCast", ns.RefreshRange, Off, true)
    ColorSwatch("Out of range", "rangeColorFar", ns.RefreshRange, Off, true)
    Heading("Debug commands")
    Command("/wu range list", "Range steps and answers", 112)
    Command("/wu range stats", "The estimate's error", 112)
    Command("/wu range clear", "Clear the stats", 112)

    ShowSub("display")
  end

  ------------------------------------------------------------------------------
  -- CDM tab: sub-tabs for the cooldown bar, the abilities on it, the debuff
  -- tracker, the Demon Armor timer, the custom bar and the look the cooldown
  -- bars share.
  ------------------------------------------------------------------------------
  do
    local list = {
      { "bar", "Cooldowns" }, { "abilities", "Abilities" }, { "debuffs", "Debuffs" }, { "armor", "Demon Armor" },
      { "custom", "Custom" }, { "look", "Appearance" },
    }
    local sub, ShowSub = Tabs(pages.cdm, list, 0, 0, 0, 0)
    subs.cdm = { list = list, show = ShowSub }

    -- Cooldowns sub-tab (see CooldownBar.lua): on the left the bar and glow
    -- switches; on the right the abilities on the bar (picked on the Abilities
    -- tab) as icon slots in bar order (click to select, drag to move) and the
    -- selected ability's own settings: glow when ready and its glow type.
    -- Everything is greyed out while the bar is off, and the glow settings
    -- while the bar's glow is off.
    local selected = 1 -- the selected slot
    local function BarOff() return db.cdOff end
    local left, right = Columns(sub.bar)

    Begin(left)
    Heading("Cooldown bar")
    Bullets({
      "Each icon shows its cooldown and the time left.",
      "It glows when you can cast it: off cooldown, with the mana, Soul Shard or debuff it needs.",
      "Pick which abilities are on it on the " .. Key("Abilities") .. " tab.",
      "Abilities you haven't learned are left off, and a demon's show while that demon is out.",
      "Change how the icons look on the " .. Key("Appearance") .. " tab; an ability can have its own glow type.",
      "Move it and set its size in " .. Key("Edit Mode") .. " (" .. Key("WU Cooldown Bar") .. ").",
    })
    Heading("Settings")
    OnOff("Show cooldown bar", "cdOff", ns.RefreshCooldowns)
    OnOff("Glow when ready", "cdGlowOff", ns.RefreshCooldowns, BarOff)

    Begin(right)
    Heading("Bar order")
    Text(Key("Click") .. " an icon to set it up below. " .. Key("Drag") .. " it onto another to move it"
      .. " (top left is leftmost on the bar).")
    -- The ability on the selected slot (nil when the bar has none).
    -- Moves the selection back in range when abilities were taken off.
    local function Ability()
      local order = ns.CooldownOrder()
      selected = math.min(selected, math.max(#order, 1))
      return order[selected]
    end
    local function NoAbility() return BarOff() or not Ability() end
    SlotGrid(#ns.ABILITIES, 6, {
      list = function() return ns.CooldownOrder() end,
      look = function(id)
        return C_Spell.GetSpellTexture(id), C_Spell.GetSpellName(id), false,
          not db.cdGlowOff and not db.cdNoGlow[id]
      end,
      selected = function()
        Ability()
        return selected
      end,
      select = function(i) selected = i end,
      move = function(from, to)
        local order = ns.CooldownOrder()
        Move(order, from, to)
        db.cdOrder = order
        if selected == from then selected = to end
        ns.RefreshCooldowns()
      end,
      empty = "No abilities on this bar. Add them on the Abilities tab.",
    }).disabled = BarOff

    -- The selected ability's own settings.
    local name = CreateFrame("Frame", nil, page)
    name:SetSize(26, 26)
    function name:Draw()
      local id = Ability()
      self.label:SetText(id and "|T" .. C_Spell.GetSpellTexture(id) .. ":18|t  " .. Key(C_Spell.GetSpellName(id)) or "")
    end
    function name:SetEnabled() end
    AddControl(name, "", -4)
    Check("Glow when ready", function() return not db.cdNoGlow[Ability()] end, function(on)
      db.cdNoGlow[Ability()] = not on or nil
      ns.RefreshCooldowns()
    end, function() return NoAbility() or db.cdGlowOff end)
    Pick("Glow type", function() return ns.GLOW_TYPES end,
      function() return db.cdGlowStyle[Ability()] or "default" end, function(v)
        db.cdGlowStyle[Ability()] = v ~= "default" and v or nil
        ns.RefreshCooldowns()
      end, function() return NoAbility() or db.cdGlowOff or db.cdNoGlow[Ability()] end)

    -- Abilities sub-tab: every ability the bar can show (ns.ABILITIES), ticked
    -- when it is on it. Clicking one puts it on the bar or takes it off. New
    -- ones go at the end of the bar; move them on the Cooldowns tab.
    Begin(sub.abilities)
    Heading("Abilities on the bar")
    Bullets({
      Key("Click") .. " an ability to put it on the cooldown bar or take it off. A gold tick marks the ones on it.",
      "An ability you add goes at the end of the bar; move it on the " .. Key("Cooldowns") .. " tab.",
      "Spell Lock and Devour Magic show with your Felhunter out, Suffering with your Voidwalker.",
      "For a Healthstone, Soulstone or any other item or spell, use the " .. Key("Custom") .. " tab.",
    })
    Heading("Abilities")
    SlotGrid(#ns.ABILITIES, 10, {
      list = function() return ns.ABILITIES end,
      look = function(id)
        local on = ns.BarHas(id)
        return C_Spell.GetSpellTexture(id), C_Spell.GetSpellName(id), not on, on
      end,
      selected = function() end,
      select = function(i)
        local id = ns.ABILITIES[i]
        ns.SetBarHas(id, not ns.BarHas(id))
        ns.RefreshCooldowns()
      end,
      tip = "Click: put on the bar or take off.",
    })

    -- Demon Armor sub-tab: what the player frame timer shows and its switches
    -- (see ArmorTimer.lua), then its audio alert. The rest of the timer is
    -- greyed out while the whole timer is off.
    Begin(sub.armor)
    local function TimerOff() return db.armorOff end

    Heading("On the player frame")
    Bullets({
      "A bar behind your name empties as " .. Key("Demon Skin") .. " or " .. Key("Demon Armor") .. " runs out.",
      "A countdown at the end of your name shows the time left.",
      "Your name flashes " .. Key("red") .. " while it is missing in combat.",
      Key("Demon Armor Missing") .. " also shows above the player frame then.",
      "Out of combat, nothing shows while it is missing.",
    })

    Heading("Settings")
    OnOff("Show Demon Armor timer", "armorOff", ns.RefreshArmor)
    OnOff("Show countdown", "armorTextOff", ns.RefreshArmor, TimerOff)
    OnOff("Flash when missing in combat", "armorFlashOff", ns.RefreshArmor, TimerOff)
    OnOff("Show \"Demon Armor Missing\" text", "armorWarnOff", ns.RefreshArmor, TimerOff)
    Stepper("Text size", "armorWarnSize", 10, 30, 2, ns.RefreshArmor,
      function() return db.armorOff or db.armorWarnOff end)
    ColorSwatch("Bar color", "armorColor", ns.RefreshArmor, TimerOff)

    Heading("Audio alert")
    Text("Says " .. Key("Demon Armor") .. " in combat when it is about to run out, or when you enter combat"
      .. " without it. Voice and sound channel are on the " .. Key("General") .. " tab.")
    OnOff("Demon Armor alert", "armorAlertOff", Nothing)
    Stepper("Seconds left when it plays", "armorAlertSec", 0, 10, 1, Nothing, function() return db.armorAlertOff end)

    -- Debuffs sub-tab: the debuff tracker (see Debuffs.lua) on the left, its
    -- debuff switches greyed out while it is off; the debuff audio alerts
    -- (see Alerts.lua) on the right. Their voice is on the General tab.
    local left, right = Columns(sub.debuffs)
    Begin(left)
    local function TrackerOff() return db.debuffOff end

    Heading("On your target")
    Bullets({
      "Your own debuffs, with the time left. Other warlocks' don't count.",
      Key("Bane") .. " is Agony, Doom or Havoc: whichever one you have on it.",
      Key("Curse") .. " is any of your Curses.",
      "A dimmed icon means that debuff is missing.",
      "Move it and set its size in " .. Key("Edit Mode") .. " (" .. Key("WU Debuffs") .. ").",
    })

    Heading("Settings")
    OnOff("Show debuff tracker", "debuffOff", ns.RefreshDebuffs)
    OnOff("Track Corruption", "corruptionOff", ns.RefreshDebuffs, TrackerOff)
    OnOff("Track Bane", "baneOff", ns.RefreshDebuffs, TrackerOff)
    OnOff("Track Immolate", "immolateOff", ns.RefreshDebuffs, TrackerOff)
    OnOff("Track Siphon Life", "siphonOff", ns.RefreshDebuffs, TrackerOff)
    OnOff("Track Curse", "curseOff", ns.RefreshDebuffs, TrackerOff)

    Heading("Countdown")
    Choice("Position", "debuffTextPos", ns.RefreshDebuffs, TrackerOff)
    Choice("Font", "debuffFont", ns.RefreshDebuffs, TrackerOff)
    ColorSwatch("Color", "debuffTextColor", ns.RefreshDebuffs, TrackerOff, true)

    Begin(right)
    Heading("Audio alerts")
    Bullets({
      "In combat, says the debuff's name when yours is about to fall off your target.",
      "Read from the target (or its nameplate) when the game allows; otherwise timed from your casts.",
      "A spell that is resisted is taken back when you're solo.",
    })
    for _, a in ipairs({
      { "Corruption", "corruption" }, { "Bane", "bane" }, { "Immolate", "immolate" },
      { "Siphon Life", "siphon" }, { "Curse", "curse" },
    }) do
      local name, key = a[1], a[2]
      OnOff(name .. " alert", key .. "AlertOff", Nothing)
      Stepper("Seconds left", key .. "AlertSec", 0, 10, 1, Nothing, function() return db[key .. "AlertOff"] end)
    end

    -- Custom sub-tab: the custom bar (see CustomBar.lua). On the left the bar
    -- switch and a box to add a spell or item by ID; on the right one row per
    -- entry, in bar order, with Up, Down and Remove. So
    -- row i shows whichever entry is i-th, and rows past the end hide (the
    -- first one says the list is empty instead).
    left, right = Columns(sub.custom)
    Begin(left)
    Heading("Custom cooldowns")
    Bullets({
      "Tracks the cooldowns you add here, in the order you set.",
      "Type a " .. Key("spell ID") .. " or an " .. Key("item ID") .. " (for trinkets) and press " .. Key("Add") .. ".",
      "An ID that is both counts as an item you carry, then a spell you know.",
      "Find IDs on Wowhead: the number in the page's address.",
      "Move it and set its size in " .. Key("Edit Mode") .. " (" .. Key("WU Custom Bar") .. ").",
    })
    Heading("Settings")
    OnOff("Show custom bar", "customOff", ns.RefreshCustom)

    Heading("Add")
    local picked = 1 -- the selected entry on the right; a new entry is selected
    local box = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    box:SetSize(90, 20)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    Place(box, 10, 10)
    local status = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetJustifyH("LEFT")
    -- Works out what an ID means, since a number can be both a spell and an
    -- item: an item the player has (equipped or in the bags), then a spell
    -- the player knows, then any item, then any spell. Returns "item",
    -- "spell" or nil.
    local function KindOf(id)
      if C_Item.GetItemCount(id) > 0 then return "item" end
      if IsPlayerSpell(id) then return "spell" end
      if C_Item.DoesItemExistByID(id) then return "item" end
      if C_Spell.DoesSpellExist(id) then return "spell" end
    end
    -- Adds the ID in the box as whatever KindOf finds.
    local add = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    add:SetSize(80, 22)
    add:SetText("Add")
    add:SetPoint("LEFT", box, "RIGHT", 8, 0)
    add:SetScript("OnClick", function()
      local id = tonumber(box:GetText())
      local kind = id and KindOf(id)
      if #db.customList >= ns.CUSTOM_MAX then
        status:SetText("The bar holds " .. ns.CUSTOM_MAX .. " at most.")
      elseif not kind then
        status:SetText("No spell or item with that ID.")
      else
        if kind == "item" then C_Item.RequestLoadItemDataByID(id) end
        table.insert(db.customList, { kind = kind, id = id })
        picked = #db.customList
        box:SetText("")
        status:SetText("Added " .. kind .. " " .. id .. ".")
        ns.RefreshCustom()
        RefreshControls()
      end
    end)
    status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -6, -6)
    status:SetPoint("RIGHT", page, "RIGHT", -4, 0)

    Begin(right)
    Heading("Tracked")
    Text(Key("Click") .. " an icon to set it up below. " .. Key("Drag") .. " it onto another to move it"
      .. " (top left is leftmost on the bar).")
    -- The selected entry, or nil while the list is empty.
    local function Entry()
      picked = math.max(1, math.min(picked, #db.customList))
      return db.customList[picked]
    end
    SlotGrid(ns.CUSTOM_MAX, 6, {
      list = function() return db.customList end,
      look = function(e)
        local name, tex = ns.CustomInfo(e)
        return tex or 134400, name or (e.kind == "item" and "Item " or "Spell ") .. e.id, e.off,
          e.kind == "spell" and not e.noGlow
      end,
      selected = function() return picked end,
      select = function(i) picked = i end,
      move = function(from, to)
        Move(db.customList, from, to)
        if picked == from then picked = to end
        ns.RefreshCustom()
      end,
      empty = "Nothing added yet.",
    })

    -- The selected entry's own settings. Items can't glow (see
    -- CooldownLook.lua), so their glow settings stay greyed out.
    local info = CreateFrame("Frame", nil, page)
    info:SetSize(26, 26)
    function info:Draw()
      local e = Entry()
      if not e then
        self.label:SetText("")
        return
      end
      local name, tex = ns.CustomInfo(e)
      self.label:SetText("|T" .. (tex or 134400) .. ":18|t  " .. Key(name or "") .. " (" .. e.kind .. " " .. e.id .. ")")
    end
    function info:SetEnabled() end
    AddControl(info, "", -4)
    local function None() return not Entry() end
    local function NotSpell() return not Entry() or Entry().kind ~= "spell" end
    Check("Show on bar", function() return Entry() and not Entry().off end, function(on)
      Entry().off = not on or nil
      ns.RefreshCustom()
    end, None)
    Check("Glow when ready", function() return Entry() and Entry().kind == "spell" and not Entry().noGlow end,
      function(on)
        Entry().noGlow = not on or nil
        ns.RefreshCustom()
      end, NotSpell)
    Pick("Glow type", function() return ns.GLOW_TYPES end,
      function() return Entry() and Entry().glowStyle or "default" end, function(v)
        Entry().glowStyle = v ~= "default" and v or nil
        ns.RefreshCustom()
      end, function() return NotSpell() or Entry().noGlow end)
    local remove = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    remove:SetSize(80, 22)
    remove:SetText("Remove")
    remove:SetScript("OnClick", function()
      if not Entry() then return end
      table.remove(db.customList, picked)
      ns.RefreshCustom()
      RefreshControls()
    end)
    Place(remove, 8, 4)

    -- Appearance sub-tab: the look every cooldown bar's icons share (see
    -- CooldownLook.lua): the ready glow on the left, the on-cooldown look and
    -- a preview of both on the right. The preview icons always show, ready
    -- and on cooldown, whatever the player's cooldowns are doing.
    left, right = Columns(sub.look)
    local function Look()
      ns.RefreshLook()
      RefreshControls()
    end
    Begin(left)
    Heading("When an ability is ready")
    Choice("Glow", "glowStyle", Look)
    ColorSwatch("Glow color", "glowColor", Look, nil, true)
    Choice("Speed", "glowSpeed", Look, function() return db.glowStyle == "static" end)
    Stepper("Thickness", "glowSize", 1, 4, 1, Look)
    OnOff("Glow out of combat", "glowOocOff", Look)

    Heading("While on cooldown")
    Choice("Icon", "cdLook", Look)
    Bullets({
      "An icon still greys out while you can't use it (no mana, Soul Shard or debuff it needs).",
      Key("Hidden") .. " icons keep their place on the bar.",
      "This is for the cooldown bar and the custom bar.",
      "Items on the custom bar only show their cooldown.",
    })

    Begin(right)
    Heading("Preview")
    local preview = CreateFrame("Frame", nil, page)
    preview:SetSize(140, 64)
    local readyIcon, coolIcon = ns.NewCooldownIcon(preview), ns.NewCooldownIcon(preview)
    for i, f in ipairs({ readyIcon, coolIcon }) do
      f.preview = true
      f:SetSize(44, 44)
      f:SetPoint("TOPLEFT", 8 + (i - 1) * 72, -6)
      local tex = C_Spell.GetSpellTexture(ns.ABILITIES[i])
      f.tex:SetTexture(tex)
      f.cdGrey.tex:SetTexture(tex)
      ns.SetIconGlow(f, true)
      local label = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      label:SetPoint("TOP", f, "BOTTOM", 0, -4)
      label:SetText(i == 1 and "Ready" or "On cooldown")
    end
    function preview:Draw()
      ns.PreviewIcon(readyIcon, true)
      ns.PreviewIcon(coolIcon, false)
    end
    function preview:SetEnabled() end
    preview.label = preview:CreateFontString()
    preview:SetScript("OnShow", RefreshControls)
    Place(preview, 8, 0)
    controls[#controls + 1] = preview

    ShowSub(list[1][1])
  end

  ------------------------------------------------------------------------------
  -- Trinket tab (see Trinkets.lua and TrinketAuto.lua), in two sub-tabs:
  -- General (the bars and credits) and Auto (the mount and Argent Dawn swaps
  -- on the left; each trinket slot's rotation on the right, as icon slots in
  -- priority order: click to select, drag to move).
  ------------------------------------------------------------------------------
  do
    local list = { { "general", "General" }, { "auto", "Auto" } }
    local sub, ShowSub = Tabs(pages.trinket, list, 0, 0, 0, 0)
    subs.trinket = { list = list, show = ShowSub }
    local left, right = Columns(sub.general)
    Begin(left)
    Heading("Trinket bar")
    Bullets({
      Key("Click") .. " a trinket, or its key (" .. Key("Key Bindings") .. "), to use it.",
      "Hover a slot to swap in an item from your bags; a pick made in combat goes on when it ends.",
      Key("Alt+click") .. " a trinket in that list to add it to the slot's rotation (on " .. Key("Auto") .. ").",
      "Move the bars in " .. Key("Edit Mode") .. ", or " .. Key("right-click") .. " the minimap icon to unlock and drag them.",
    })
    OnOff("Show trinket bar", "trinketOff", ns.RefreshTrinkets)
    OnOff("Show the list on hover", "trinketMenuOff", ns.RefreshTrinkets)
    Choice("List opens", "trinketMenuSide", Nothing, function() return db.trinketMenuOff end)
    OnOff("Show tooltips", "trinketTipOff", Nothing)
    OnOff("Show usable gear bar", "gearOff", ns.RefreshTrinkets)
    Choice("Bar border", "trinketBorder", ns.RefreshTrinkets)
    Begin(right)
    Heading("Credits")
    Text("Adapted from " .. Key("Forever Trinket Menu") .. " by " .. Key("sk0lu") .. " (MIT license).")

    left, right = Columns(sub.auto)
    Begin(left)
    Heading("Mount")
    Text("Carrot on a Stick or Riding Crop, or The Desert Rose in Tanaris and Silithus.")
    OnOff("Mount Trinket", "mountSwapOff", ns.RefreshTrinkets)
    Choice("Put it in", "mountSlot", ns.RefreshTrinkets, function() return db.mountSwapOff end)
    OnOff("Hyjal Postal Clasp while swimming", "swimSwapOff", Nothing, function() return db.mountSwapOff end)

    Heading("Argent Dawn")
    Text("Rune of the Dawn, then Seal of the Dawn, then Argent Dawn Commission, in the Plaguelands, Stratholme,"
      .. " Scholomance and Naxxramas. Your own trinket goes back when you leave.")
    OnOff("Argent Dawn Trinket", "dawnSwapOff", Nothing)
    Choice("Put it in", "dawnSlot", Nothing, function() return db.dawnSwapOff end)

    Begin(right)
    Heading("Rotation")
    Text("When your trinket is on cooldown, the first ready one on the list goes on (in combat, when combat ends)."
      .. " " .. Key("Drag") .. " to change the order.")
    for i, slot in ipairs({ 13, 14 }) do
      local picked = 1
      local function Rotation() return db.trinketQueue[slot] end
      local function Off() return db["rotate" .. slot .. "Off"] end
      OnOff("Rotate Trinket " .. i, "rotate" .. slot .. "Off", Nothing)
      SlotGrid(6, 6, {
        list = Rotation,
        look = function(id)
          return C_Item.GetItemIconByID(id), C_Item.GetItemNameByID(id) or ("Item " .. id), false, false
        end,
        selected = function() return picked end,
        select = function(n) picked = n end,
        move = function(from, to)
          Move(Rotation(), from, to)
          if picked == from then picked = to end
        end,
        empty = "Alt+click trinkets in the swap list to add them.",
      }).disabled = Off
      local remove = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
      remove:SetSize(130, 22)
      remove:SetText("Remove selected")
      remove:SetScript("OnClick", function()
        if Rotation()[picked] then table.remove(Rotation(), picked) end
        RefreshControls()
      end)
      Place(remove, 4, 4)
    end
    ShowSub("general")
  end

  ------------------------------------------------------------------------------
  -- Combat tab, with a Text Mover sub-tab (see CombatText.lua): target text
  -- on the left, self text on the right. The self text controls are greyed out while self text is
  -- off in the game's options. A Cursor sub-tab (see Cursor.lua): when the
  -- ring shows on the left, its look on the right; off until turned on, and
  -- everything but the switch is greyed out while it is off. The ring shows
  -- while the sub-tab is open, so changes can be seen. A Threat sub-tab (see
  -- Threat.lua, TargetHighlight.lua and NameplateBar.lua) with three tabs of
  -- its own: General (the switch, role, threat list, colors and credits),
  -- Nameplates (health bar style and size, and threat on the nameplates) and
  -- Target (the target highlight and the target's bar color). Off until
  -- turned on, and everything but the switch and the nameplate size (a game
  -- setting) is greyed out while it is off.
  ------------------------------------------------------------------------------
  do
    local list = { { "mover", "Text Mover" }, { "cursor", "Cursor" }, { "threat", "Threat" } }
    local sub, ShowSub = Tabs(pages.combat, list, 0, 0, 0, 0)
    subs.combat = { list = list, show = ShowSub }
    local left, right = Columns(sub.mover)
    Begin(left)
    Heading("Target text")
    if ns.HasTargetText() then
      Text("The numbers above your target: damage you deal, heals, misses. Lift them when nameplates hide them."
        .. " This is a game setting, so it stays even with WU off.")
      Slider("Target height", { get = ns.GetTargetHeight, set = ns.SetTargetHeight }, -100, 200, Nothing)
      local reset = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
      reset:SetSize(120, 22)
      reset:SetText("Reset height")
      reset:SetScript("OnClick", function()
        ns.SetTargetHeight(0)
        RefreshControls()
      end)
      Place(reset, 8, 4)
    else
      Text("This game client doesn't have the settings that move target text.")
    end

    Heading("Credits")
    Text("Adapted from " .. Key("SCT Mover") .. " by " .. Key("KidMoxie") .. " (MIT license).")

    Begin(right)
    local function Off() return not ns.SelfTextOn() end
    Heading("Self text")
    Text("The numbers near your character: damage you take, heals you get.")
    local note = Text("Self text is off in the game's options.")
    note:SetTextColor(1, 0.25, 0.25)
    local watch = CreateFrame("Frame", nil, page) -- shows the note only while self text is off
    function watch:Draw() note:SetShown(Off()) end
    function watch:SetEnabled() end
    watch.label = watch:CreateFontString()
    controls[#controls + 1] = watch
    Check("Show above other UI elements", function() return db.ctRaised end, function(on)
      db.ctRaised = on
      ns.RefreshCombatText()
    end, Off)
    Slider("Horizontal", "ctX", -ns.CT_MAX_X, ns.CT_MAX_X, ns.RefreshCombatText, Off)
    Slider("Vertical", "ctY", -ns.CT_MAX_Y, ns.CT_MAX_Y, ns.RefreshCombatText, Off)
    local move = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    move:SetSize(80, 22)
    move:SetText("Move")
    move:SetScript("OnClick", ns.MoveSelfText)
    Place(move, 8, 4)
    local resetPos = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    resetPos:SetSize(120, 22)
    resetPos:SetText("Reset position")
    resetPos:SetPoint("LEFT", move, "RIGHT", 8, 0)
    resetPos:SetScript("OnClick", function()
      db.ctX, db.ctY = 0, 0
      ns.RefreshCombatText()
      RefreshControls()
    end)
    Text(Key("Move") .. " shows a box with sample text where self text starts: drag it, then click "
      .. Key("Done") .. ". Not in combat.")

    sub.cursor:SetScript("OnShow", function() ns.cursorPreview = true end)
    sub.cursor:SetScript("OnHide", function() ns.cursorPreview = false end)
    local function CursorOff() return db.cursorOff end
    left, right = Columns(sub.cursor)
    Begin(left)
    Heading("Cursor ring")
    Text("A ring around your mouse cursor, so you can find it in a busy fight. It shows while this page is open.")
    OnOff("Turn on Cursor", "cursorOff", ns.RefreshCursor)
    Choice("Show ring", "cursorShow", Nothing, CursorOff)
    Check("Hide in the open world", function() return db.cursorHideWorld end,
      function(on) db.cursorHideWorld = on end, CursorOff)
    Choice("Hide inside", "cursorHideIn", Nothing, CursorOff)
    Check("Hide while game menus are open", function() return db.cursorHideMenus end,
      function(on) db.cursorHideMenus = on end, CursorOff)
    Choice("Mouselook", "cursorMouselook", Nothing, CursorOff)
    Bullets({
      Key("Always, force in combat") .. " also shows it in combat where it is hidden.",
      Key("Mouselook") .. " is while you hold the right mouse button to turn the camera: the ring stays"
        .. " where the cursor was, and can show even where it is hidden and shrink.",
    })

    Begin(right)
    Heading("Look")
    Choice("Style", "cursorStyle", ns.RefreshCursor, CursorOff)
    Choice("Size", "cursorSize", ns.RefreshCursor, CursorOff)
    OnOff("Global cooldown", "cursorGcdOff", Nothing, CursorOff)
    Choice("Color", "cursorColorMode", ns.RefreshCursor, CursorOff)
    ColorSwatch("Picked color", "cursorColor", ns.RefreshCursor,
      function() return db.cursorOff or db.cursorColorMode ~= "custom" end, true)
    Choice("Aggro", "cursorAggro", ns.RefreshCursor, CursorOff)
    Bullets({
      Key("Global cooldown") .. ": the Classic ring sweeps and the Modern ring pulses, and both pop when it ends.",
      Key("Aggro") .. " turns the ring red on a hostile target, or while you have threat on it.",
    })
    Heading("Credits")
    Text("Adapted from " .. Key("Hello Cursor") .. " by " .. Key("Daniel Peters") .. " (MIT license).")

    -- The switch also turns the target highlight and health bar style on or off.
    local Apply, Mark, Bar = ns.RefreshThreat, ns.RefreshTargetHighlight, ns.RefreshNameplateBar
    local function All()
      Apply()
      Mark()
      Bar()
    end
    local function ThreatOff() return db.threatOff end
    local function MarkOff() return db.threatOff or db.targetOff end
    local SIZES = { { 1, "Small" }, { 2, "Medium" }, { 3, "Large" } }
    local tab = InnerTabs(sub.threat, { { "general", "General" }, { "plates", "Nameplates" }, { "target", "Target" } })

    left, right = Columns(tab.general)
    Begin(left)
    Heading("Threat")
    Text("Who has each enemy, and who is about to take it.")
    OnOff("Turn on Threat", "threatOff", All)
    Choice("Role", "threatRole", Apply, ThreatOff)
    Text(Key("Automatic") .. ": Tank with the tank role, Damage otherwise.")
    Heading("Threat list")
    Text("Everyone on your target, highest first. Move it and set its rows and width in " .. Key("Edit Mode")
      .. " (" .. Key("WU Threat List") .. ").")
    OnOff("Show threat list", "threatListOff", Apply, ThreatOff)
    Stepper("Warn at (%)", "threatWarnPct", 50, 100, 5, Apply, ThreatOff)
    Stepper("Warn seconds before", "threatWarnSec", 0, 10, 1, Apply, ThreatOff)
    Text("A climber's row shows the seconds until they take it at their pace, and flashes at the warn percent"
      .. " or seconds.")
    Begin(right)
    Heading("Colors")
    ColorSwatch("Safe", "threatColorSafe", Apply, ThreatOff, true)
    ColorSwatch("Warning", "threatColorWarn", Apply, ThreatOff, true)
    ColorSwatch("Danger", "threatColorDanger", Apply, ThreatOff, true)
    ColorSwatch("Other tank", "threatColorOther", Apply, ThreatOff, true)
    Bullets({
      Key("Tank") .. ": safe while you hold it, warning while it is slipping, danger once it is lost, other tank"
        .. " while a tank or main tank in your group has it.",
      Key("Damage") .. ": safe below 100%, warning at 100%, danger once it is on you.",
    })
    Heading("Credits")
    Text("Ideas from " .. Key("Threat Plates") .. ", " .. Key("Threat Box") .. " (jonlipin) and "
      .. Key("ThreatClassic2") .. " (dfherr). The code and art are WU's own.")

    left, right = Columns(tab.plates)
    Begin(left)
    Heading("Health bar")
    Choice("Style", "plateBar", function()
      Bar()
      Mark() -- the Bar color takes the new fill
    end, ThreatOff)
    Pick("Nameplate size", function() return SIZES end, ns.GetNameplateSize, ns.SetNameplateSize)
    OnOff("Show level", "plateLevelOff", Bar, ThreatOff)
    Bullets({
      Key("Modern") .. " looks like Threat Plates: a shaded bar with a thin dark outline, no gold border, and the"
        .. " level inside the bar.",
      Key("Classic") .. " is a glossy fill like the original game's bars.",
      "Back to " .. Key("Game default") .. " bars after a " .. Key("/reload") .. ".",
      Key("Nameplate size") .. " is the game's own setting, so it works with Threat off and stays with WU off."
        .. " Picked in combat, it changes when combat ends.",
    })
    Begin(right)
    Heading("Threat on nameplates")
    OnOff("Color nameplates", "threatPlateOff", Apply, ThreatOff)
    OnOff("Threat number", "threatNumberOff", Apply, ThreatOff)
    OnOff("Name on your target's nameplate", "threatNameOff", Apply, ThreatOff)
    Bullets({
      "In combat, the health bar and its outline are in your threat color (see " .. Key("General") .. ")."
        .. " Your target's own bar color, if on, covers it.",
      "The number is your threat, where 100% takes the enemy. While you hold it, it is the next highest"
        .. " player's instead.",
      "The name is who holds your target, or who is next while you do.",
    })

    left, right = Columns(tab.target)
    Begin(left)
    Heading("Target highlight")
    OnOff("Highlight your target", "targetOff", Mark, ThreatOff)
    Choice("Style", "targetStyle", Mark, MarkOff)
    ColorSwatch("Style color", "targetColor", Mark, MarkOff)
    Stepper("Arrow size", "targetSize", 16, 64, 4, Mark, function()
      return MarkOff() or db.targetStyle == "border" or db.targetStyle == "glow"
    end)
    Bullets({
      Key("Border") .. " is a line around the health bar and " .. Key("Glow") .. " a soft fade around it. "
        .. Key("Arrow") .. " and " .. Key("Amazing Arrow") .. " point down onto it; " .. Key("Curved Arrow")
        .. " arcs in onto its left or right end.",
      "The style color tints the arrows; white keeps the Amazing Arrow's steel.",
      "Border and Glow sit just outside the threat outline, so both show.",
    })
    Begin(right)
    Heading("Target health bar")
    OnOff("Color your target's bar", "targetBarOff", Mark, ThreatOff)
    ColorSwatch("Bar color", "targetBarColor", Mark, function() return db.threatOff or db.targetBarOff end, true)
    Bullets({
      "Paints your target's health bar in the bar color, so threat colors only show on its outline.",
      "The threat or game color comes back when you change target.",
    })
    ShowSub("mover")
  end

  ------------------------------------------------------------------------------
  -- Change log: the Change Log button at the top right shows every version's
  -- changes (ns.CHANGELOG, see Changelog.lua) in a scrolling page in place of
  -- the tabs, filtered by the Version dropdown. Clicking a sidebar row goes
  -- back.
  ------------------------------------------------------------------------------
  local log = CreateFrame("Frame", nil, opt)
  log:SetPoint("TOPLEFT", NAV_W + 18, -HEAD_H - 14)
  log:SetPoint("BOTTOMRIGHT", -18, 16)
  log:Hide()
  pages.changelog = log
  local logButton = CreateFrame("Button", nil, opt, "UIPanelButtonTemplate")
  logButton:SetSize(100, 22)
  logButton:SetText("Change Log")
  logButton:SetPoint("RIGHT", head, "RIGHT", -40, 0)

  local shown = "all" -- the version picked in the dropdown
  local SECTIONS = { { "added", "New" }, { "changed", "Changed" }, { "removed", "Removed" }, { "fixed", "Fixed" } }
  local scroll = CreateFrame("ScrollFrame", nil, log, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -36)
  scroll:SetPoint("BOTTOMRIGHT", -26, 0)
  local body = CreateFrame("Frame", nil, scroll)
  scroll:SetScrollChild(body)
  local text = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", 4, -4)
  text:SetJustifyH("LEFT")
  text:SetSpacing(4)

  -- Writes the picked version (or every version) into the page and sizes
  -- the scrolling area to fit it.
  local function DrawLog()
    local accent = "|cff" .. Theme().accent
    local gold, bullet, lines = accent, accent .. "\226\128\162|r  ", {}
    for _, v in ipairs(ns.CHANGELOG) do
      if shown == "all" or shown == v.version then
        lines[#lines + 1] = gold .. "Version " .. v.version .. "|r  |cff9d9d9d" .. v.date .. "|r"
        for _, sec in ipairs(SECTIONS) do
          if v[sec[1]] then
            lines[#lines + 1] = "|cffffffff" .. sec[2] .. "|r"
            for _, item in ipairs(v[sec[1]]) do lines[#lines + 1] = bullet .. item end
          end
        end
        lines[#lines + 1] = " "
      end
    end
    local w = scroll:GetWidth()
    body:SetWidth(w)
    text:SetWidth(w - 8)
    text:SetText(table.concat(lines, "\n"))
    body:SetHeight(text:GetStringHeight() + 8)
    scroll:SetVerticalScroll(0)
  end
  log:SetScript("OnShow", DrawLog)
  scroll:SetScript("OnSizeChanged", DrawLog)

  local versionLabel = log:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  versionLabel:SetPoint("TOPLEFT", 4, -8)
  versionLabel:SetText("Version")
  local versions = CreateFrame("DropdownButton", nil, log, "WowStyle1DropdownTemplate")
  versions:SetWidth(150)
  versions:SetPoint("LEFT", versionLabel, "RIGHT", 12, 0)
  versions:SetupMenu(function(_, root)
    local function Radio(value, name)
      root:CreateRadio(name, function() return shown == value end, function()
        shown = value
        DrawLog()
      end)
    end
    Radio("all", "All versions")
    for _, v in ipairs(ns.CHANGELOG) do Radio(v.version, v.version) end
  end)

  ------------------------------------------------------------------------------
  -- Sidebar: a row per tab, with its sub-tabs as smaller rows under it. The
  -- selected row has the theme's selected background and an accent bar on its
  -- left; for a tab with sub-tabs that is the sub-tab, and the tab's own
  -- label turns white. Clicking a tab shows its first sub-tab.
  ------------------------------------------------------------------------------
  local nav = opt:CreateTexture(nil, "BACKGROUND", nil, 1)
  local navLine = opt:CreateTexture(nil, "BORDER")
  navLine:SetPoint("TOPLEFT", nav, "TOPRIGHT")
  navLine:SetPoint("BOTTOMLEFT", nav, "BOTTOMRIGHT")
  navLine:SetWidth(1)
  Paint(function(t)
    local inset = t.inset or 4
    nav:ClearAllPoints()
    nav:SetPoint("TOPLEFT", inset, -HEAD_H)
    nav:SetPoint("BOTTOMLEFT", inset, inset)
    nav:SetWidth(NAV_W - inset)
    nav:SetColorTexture(RGB(t.nav))
    navLine:SetColorTexture(RGB(t.border))
  end)

  local rows, tab, subTab = {}, nil, nil

  -- Places and colors every row for the theme and the tab and sub-tab shown.
  local function DrawNav(t)
    local inset = t.inset or 4
    for _, r in ipairs(rows) do
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", inset, r.top)
      r:SetWidth(NAV_W - inset)
      local on = r.tab == tab and r.sub == subTab
      r.bg:SetShown(on)
      r.bar:SetShown(on)
      r.bg:SetColorTexture(RGB(t.active))
      r.bar:SetColorTexture(RGB(t.accent))
      r:GetHighlightTexture():SetVertexColor(RGB(t.active, 0.6))
      if on or (not r.sub and r.tab == tab) then
        r.label:SetTextColor(1, 1, 1)
      else
        r.label:SetTextColor(RGB(t.muted))
      end
    end
  end

  -- Shows tab key (and sub-tab subKey on it), or the change log.
  local function Select(key, subKey)
    ShowTab(key)
    if subKey then subs[key].show(subKey) end
    tab, subTab = key, subKey
    DrawNav(Theme())
  end
  logButton:SetScript("OnClick", function() Select("changelog") end)

  -- Adds a sidebar row under the last one: a tab (larger and heavier), or
  -- with subKey one of its sub-tabs (smaller and further in).
  local function Row(key, subKey, name)
    local r = CreateFrame("Button", nil, opt)
    r:SetHeight(subKey and 22 or 28)
    r.top = -HEAD_H - 8 - (rows.y or 0) -- placed by DrawNav, as the inset depends on the theme
    rows.y = (rows.y or 0) + r:GetHeight()
    r.tab, r.sub = key, subKey
    r.bg = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.bg:SetAllPoints()
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetPoint("TOPLEFT")
    r.bar:SetPoint("BOTTOMLEFT")
    r.bar:SetWidth(3)
    r:SetHighlightTexture(WHITE)
    r.label = r:CreateFontString(nil, "OVERLAY", subKey and "GameFontHighlightSmall" or "GameFontHighlight")
    r.label:SetPoint("LEFT", subKey and 30 or 16, 0)
    r.label:SetText(name)
    if not subKey then
      -- The game's fonts have no bold weight, so a tab's label is 2 points
      -- larger with a thin outline to stand out from its sub-tabs.
      local file, size = r.label:GetFont()
      r.label:SetFont(file, size + 2, "OUTLINE")
    end
    r:SetScript("OnClick", function()
      Select(key, subKey or (subs[key] and subs[key].list[1][1]))
    end)
    rows[#rows + 1] = r
  end

  for _, info in ipairs(TABS) do
    Row(info[1], nil, info[2])
    for _, s in ipairs(subs[info[1]] and subs[info[1]].list or {}) do Row(info[1], s[1], s[2]) end
  end
  Paint(DrawNav)

  Select("general")

  -- /wu            open or close options
  -- /wu reset      reset every setting
  -- /wu range list | stats | clear   range debug output (see Range.lua)
  -- SLASH_WU1 and SlashCmdList.WU are globals the game requires. Set here, at
  -- login on warlocks only, so /wu stays free for other addons on characters
  -- where this one is off.
  SLASH_WU1 = "/wu"
  SlashCmdList.WU = function(msg)
    msg = strtrim(msg:lower())
    if msg == "" then
      ns.ToggleOptions()
    elseif msg:match("^range") then
      ns.RangeCommand(strtrim(msg:sub(6)))
    elseif msg == "reset" then
      wipe(db)
      ns.LoadDB()
      ApplyScale()
      ns.RefreshMinimap()
      ns.RefreshRange()
      ns.RefreshArmor()
      ns.RefreshDebuffs()
      ns.RefreshLook()
      ns.RefreshCooldowns()
      ns.RefreshCustom()
      ns.RefreshTrinkets()
      ns.RefreshCombatText()
      ns.RefreshCursor()
      ns.RefreshThreat()
      ns.RefreshTargetHighlight()
      ns.RefreshNameplateBar()
      print("WU - Warlock Utilities reset")
    else
      print("WU - Warlock Utilities: /wu, /wu reset, /wu range")
    end
  end
end
