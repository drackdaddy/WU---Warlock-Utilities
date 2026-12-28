--[[
  WU - Warlock Utilities (WoW Forever)
  A tracker for the player's Corruption, Bane, Immolate, Siphon Life and Curse
  on the target and a Demon Armor timer on the player frame, both with audio
  alerts, a cooldown bar for warlock and demon abilities, a custom cooldown
  bar, a range display (distance to the target, adapted from Good Range) and
  trinket and usable gear bars with swapping (adapted from Forever Trinket
  Menu), moving the game's combat text (adapted from SCT Mover) and, off until
  turned on, a ring around the cursor (adapted from Hello Cursor) and threat
  colors and numbers on nameplates with a threat list, a target highlight and
  a Modern or Classic nameplate health bar (Threat). Loads on warlocks only.

  Forever runs the Midnight (12.x) UI engine and its addon restrictions: in
  combat some values are "secret" (they can be shown, but not compared, indexed
  or used in math). The Demon Armor timer and the debuff tracker are drawn by
  Blizzard's aura containers, so the addon never reads the auras; the cooldown
  bars hand cooldowns to Blizzard's Cooldown widget and curves, so the addon
  never reads their times.

  Files (TOC load order): Libs\LibEditMode (embedded on the namespace as
  ns.LibEditMode, no LibStub), Core, TooltipIDs, RangeEstimator, RangeTape,
  Range, ArmorTimer, Debuffs, Alerts, CooldownLook, CooldownBar, CustomBar,
  Trinkets, TrinketAuto, CombatText, Cursor, Threat, TargetHighlight,
  NameplateBar, Minimap, Changelog, Options.
  Code and state shared between files live on the addon namespace (ns); code
  used by one file stays local to it.
]]
local addonName, ns = ...
local LEM = ns.LibEditMode

--------------------------------------------------------------------------------
-- Saved settings
-- SavedVariables (per character): WUWarlockDB.
-- Defaults are applied once on ADDON_LOADED. Keys from older versions are
-- dropped and invalid choices are reset. ns.db is the table the game saves
-- (WUWarlockDB points to it), so every file can keep its own reference to
-- ns.db.
--------------------------------------------------------------------------------
local defaults = {
  minimapOff = false, minimapAngle = 225, -- minimap icon; angle in degrees, counterclockwise from the right
  optTheme = "std", optScale = 1, -- options window colors and scale (see Options.lua)
  tooltipIds = false, -- item and spell IDs on tooltips, off by default (see TooltipIDs.lua)
  rangeOff = false, rangeOocOff = false, -- range display on; shown out of combat
  rangeLook = "tape", rangeTextFont = "changa", rangeSize = 32, -- rangeSize: number font size
  rangeWidth = 130, rangeHeight = 31, rangeScale = 20, -- tape size; rangeScale: pixels per yard
  rangeUnitOff = false, rangeOpacity = 100, rangeFriendlyOff = true,
  rangeLayouts = {}, -- range display position per Edit Mode layout name
  rangePlace = "screen", rangePlateY = 4, rangePlateScale = 100, -- nameplate display
  rangeFocusOff = true, rangeMouseOff = true, rangeLabelScale = 100, -- focus and mouseover labels
  rangeFocusLayouts = {}, -- focus label position per Edit Mode layout name
  rangeAutoOff = false, rangeZone1 = 5, rangeZone2 = 20, rangeZone3 = 30, -- zones set by hand: where each ends
  rangeColorMelee = { r = 0.95, g = 0.33, b = 0.31, a = 1 },
  rangeColorFear = { r = 0.373, g = 0.878, b = 0.416, a = 1 },
  rangeColorCast = { r = 0.302, g = 0.659, b = 1, a = 1 },
  rangeColorFar = { r = 0.545, g = 0.565, b = 0.6, a = 1 },
  armorOff = false, armorTextOff = false, armorFlashOff = false, armorWarnOff = false,
  armorWarnSize = 14, -- "Demon Armor Missing" font size
  armorColor = { r = 0.45, g = 0.25, b = 0.75, a = 0.75 }, -- Demon Armor bar
  debuffOff = false, corruptionOff = false, baneOff = false, immolateOff = false, curseOff = false,
  siphonOff = true, -- Siphon Life is a talent, so off by default
  debuffLayouts = {}, -- debuff tracker position per Edit Mode layout name
  debuffSize = 36, debuffCombatOnly = false, -- debuff icon size in pixels
  debuffFont = "friz", debuffTextColor = { r = 1, g = 1, b = 1, a = 1 }, -- debuff countdown
  debuffTextPos = "middle",
  corruptionAlertOff = false, baneAlertOff = false, immolateAlertOff = false, siphonAlertOff = true, -- audio alerts
  curseAlertOff = false, armorAlertOff = false,
  corruptionAlertSec = 3, baneAlertSec = 3, immolateAlertSec = 3, siphonAlertSec = 3, -- seconds left when each plays
  curseAlertSec = 3, armorAlertSec = 5,
  alertVoice = "george", alertChannel = "Dialog", -- voice, and the channel it plays on (see Alerts.lua)
  cdLayouts = {}, -- cooldown bar position per Edit Mode layout name
  cdSize = 36, -- cooldown icon size in pixels
  cdCombatOnly = false,
  cdOff = false, cdGlowOff = false, -- the bar, and its ready glow
  cdHide = {}, -- [spell ID] = true: default ability taken off the bar
  cdAdd = {}, -- [spell ID] = true: ability added to the bar
  cdOrder = {}, -- spell IDs in bar order; empty = default order
  cdNoGlow = {}, -- [spell ID] = true: that ability never glows
  cdGlowStyle = {}, -- [spell ID] = that ability's own glow type
  customOff = false, customList = {}, -- custom bar entries in bar order (see CustomBar.lua)
  customLayouts = {}, customSize = 36, customCombatOnly = false, -- custom bar position, icon size
  glowStyle = "pulse", glowSpeed = "medium", glowSize = 2, glowOocOff = false, -- cooldown icon look
  glowColor = { r = 1, g = 0.82, b = 0.2, a = 1 }, cdLook = "normal",
  trinketOff = false, trinketMenuOff = false, trinketTipOff = false, trinketLayouts = {}, trinketSize = 36, trinketCombatOnly = false, trinketVertical = false,
  trinketBorder = "none", -- border around the trinket and gear bars
  trinketMenuSide = "up", -- side of the slot the swap list opens on
  gearOff = true, gearLayouts = {}, gearSize = 32, gearCombatOnly = false, gearVertical = false, -- usable gear bar, off by default
  trinketQueue = { [13] = {}, [14] = {} }, rotate13Off = true, rotate14Off = true, -- rotation (item IDs by slot)
  mountSwapOff = true, mountSlot = 14, mountPrev = 0, -- mount swap; mountPrev: trinket that belongs in the mount slot
  swimSwapOff = true, -- swim swap: Hyjal Postal Clasp in the mount slot while swimming
  dawnSwapOff = true, dawnSlot = 13, dawnPrev = 0, -- Argent Dawn swap; dawnPrev: trinket that belongs in its slot
  ctRaised = false, ctX = 0, ctY = 0, -- self text: above other UI, offset in Blizzard's reference units
  cursorOff = true, cursorShow = "combat", cursorHideMenus = true, -- cursor ring, off by default (see Cursor.lua)
  cursorHideWorld = false, cursorHideIn = "none", cursorMouselook = "show_shrink", cursorGcdOff = false,
  cursorStyle = "neon", cursorSize = 80, cursorColorMode = "custom", cursorAggro = "none",
  cursorColor = { r = 0.988, g = 0.039, b = 0.643, a = 1 }, -- Hello Cursor's pink
  threatOff = true, threatRole = "auto", -- threat, off by default (see Threat.lua)
  threatPlateOff = false, threatNumberOff = false, threatNameOff = false, -- nameplate color, number, name
  threatColorSafe = { r = 0.2, g = 0.85, b = 0.25, a = 1 }, threatColorWarn = { r = 1, g = 0.75, b = 0.1, a = 1 },
  threatColorDanger = { r = 0.95, g = 0.15, b = 0.1, a = 1 }, threatColorOther = { r = 0.3, g = 0.55, b = 1, a = 1 },
  threatListOff = false, threatSolo = false, threatWidth = 200, threatRows = 6, threatLayouts = {}, -- threat list
  threatWarnPct = 90, threatWarnSec = 5, -- a list row flashes from this percent, or this many seconds before it takes the enemy
  targetOff = true, targetStyle = "border", targetColor = { r = 1, g = 1, b = 1, a = 1 }, targetSize = 32, -- target highlight, off by default
  targetBarOff = true, targetBarColor = { r = 1, g = 0, b = 1, a = 1 }, -- target's health bar color, off by default
  plateBar = "default", plateLevelOff = false, -- nameplate health bar style and level (see NameplateBar.lua)
}

-- Choice lists: saved value and display name. Used by validation and dropdowns.
ns.LISTS = {
  rangeLook = {
    { "tape", "Tape" }, { "label", "Label + Number" }, { "badge", "Label Only" }, { "number", "Number Only" },
  },
  alertVoice = { { "george", "George" }, { "bella", "Bella" }, { "emma", "Emma" } },
  rangePlace = { { "screen", "Screen" }, { "plate", "Nameplate" }, { "both", "Screen and Nameplate" } },
  rangeTextFont = {
    { "changa", "Changa Bold" }, { "skurri", "Skurri" }, { "arial", "Arial Narrow" }, { "2002", "2002 Bold" },
    { "friz", "Friz Quadrata" }, { "nimrod", "Nimrod" }, { "morpheus", "Morpheus" },
  },
}
ns.LISTS.debuffFont = ns.LISTS.rangeTextFont
ns.LISTS.glowStyle = { { "pulse", "Pulsing border" }, { "sparks", "Marching sparks" }, { "static", "Static border" } }
-- An ability's own glow type: the Appearance one, or one of the above.
ns.GLOW_TYPES = { { "default", "Appearance setting" } }
for _, o in ipairs(ns.LISTS.glowStyle) do ns.GLOW_TYPES[#ns.GLOW_TYPES + 1] = o end
ns.LISTS.glowSpeed = { { "slow", "Slow" }, { "medium", "Medium" }, { "fast", "Fast" } }
ns.LISTS.trinketBorder = {
  { "none", "None" }, { "thin", "Thin line" }, { "panel", "Dark panel" }, { "tooltip", "Tooltip" }, { "gold", "Gold" },
}
ns.LISTS.trinketMenuSide = { { "up", "Above or right" }, { "down", "Below or left" } }
-- The game's sound channels, for audio alerts (each has its own volume
-- slider).
ns.LISTS.alertChannel = {
  { "Master", "Master" }, { "Music", "Music" }, { "SFX", "Effects" }, { "Ambience", "Ambience" },
  { "Dialog", "Dialog" },
}
ns.LISTS.mountSlot = { { 13, "Trinket 1" }, { 14, "Trinket 2" } }
ns.LISTS.dawnSlot = ns.LISTS.mountSlot
ns.LISTS.cursorShow = { { "combat", "In combat" }, { "always", "Always" }, { "override", "Always, force in combat" } }
ns.LISTS.cursorHideIn = { { "none", "None" }, { "pve", "Dungeons and raids" }, { "pvp", "Battlegrounds" }, { "all", "All instances" } }
ns.LISTS.cursorMouselook = {
  { "show_shrink", "Show and shrink" }, { "show", "Show" }, { "shrink", "Shrink" }, { "none", "Nothing" },
}
ns.LISTS.cursorStyle = { { "neon", "Modern" }, { "classic", "Classic" } }
ns.LISTS.cursorSize = {
  { 24, "Smallest" }, { 36, "Small" }, { 48, "Compact" }, { 64, "Standard" }, { 80, "Medium" }, { 96, "Large" },
}
ns.LISTS.cursorColorMode = { { "custom", "Picked color" }, { "class", "Class color" }, { "target", "Target's reaction" } }
ns.LISTS.cursorAggro = { { "none", "None" }, { "hostile", "Hostile target" }, { "threat", "Threat on you" } }
ns.LISTS.optTheme = { { "std", "Standard" }, { "aff", "Affliction" }, { "demo", "Demonology" }, { "destro", "Destruction" } }
ns.LISTS.cdLook = { { "normal", "Normal" }, { "grey", "Greyed out" }, { "faded", "Faded" }, { "hidden", "Hidden" } }
ns.LISTS.debuffTextPos = { { "middle", "Middle" }, { "above", "Above the icon" }, { "below", "Below the icon" } }
ns.LISTS.threatRole = { { "auto", "Automatic" }, { "tank", "Tank" }, { "dps", "Damage" } }
ns.LISTS.targetStyle = { { "border", "Border" }, { "glow", "Glow" }, { "arrow", "Arrow" }, { "amazing", "Amazing Arrow" },
  { "curveLeft", "Curved Arrow (from left)" }, { "curveRight", "Curved Arrow (from right)" } }
ns.LISTS.plateBar = { { "default", "Game default" }, { "modern", "Modern" }, { "classic", "Classic" } }

-- The auras WU watches: every rank's spell ID and how long that rank lasts in
-- seconds. Shared by the debuff tracker, the Demon Armor timer and the audio
-- alerts. Forever renamed Curse of Agony and Curse of Doom to Banes, which
-- have their own slot next to a Curse.
ns.SPELLS = {
  corruption = {
    [172] = 12, [6222] = 15, [6223] = 18, [7648] = 18, [11671] = 18, [11672] = 18, [25311] = 18,
  },
  bane = {
    [980] = 24, [1014] = 24, [6217] = 24, [11711] = 24, [11712] = 24, [11713] = 24, -- Bane of Agony
    [603] = 60, -- Bane of Doom
    [1225228] = 300, -- Bane of Havoc
  },
  immolate = {
    [348] = 15, [707] = 15, [1094] = 15, [2941] = 15, [11665] = 15, [11667] = 15, [11668] = 15, [25309] = 15,
  },
  siphon = { [18265] = 30, [18879] = 30, [18880] = 30, [18881] = 30 },
  curse = {
    [440892] = 300, [1311676] = 300, [1311677] = 300, [1311680] = 300, -- Curse of the Elements
    [702] = 120, [1108] = 120, [6205] = 120, [7646] = 120, [11707] = 120, [11708] = 120, -- Curse of Weakness
    [704] = 120, [7658] = 120, [7659] = 120, [11717] = 120, -- Curse of Recklessness
    [1714] = 30, [11719] = 30, -- Curse of Tongues
    [18223] = 12, -- Curse of Exhaustion
  },
  armor = {
    [687] = 1800, [696] = 1800, -- Demon Skin
    [706] = 1800, [1086] = 1800, [11733] = 1800, [11734] = 1800, [11735] = 1800, -- Demon Armor
  },
}

local db = {}
ns.db = db

-- Copies known keys from saved (the loaded WUWarlockDB, or nil after /wu reset) into
-- db, fills defaults, fixes invalid choices and makes WUWarlockDB point at db.
-- Table defaults are copied so a reset never hands out the defaults table.
function ns.LoadDB(saved)
  for k, v in pairs(saved or {}) do
    if defaults[k] ~= nil then db[k] = v end
  end
  for k, v in pairs(defaults) do
    if db[k] == nil then db[k] = type(v) == "table" and CopyTable(v) or v end
  end
  for key, list in pairs(ns.LISTS) do
    local valid
    for _, o in ipairs(list) do valid = valid or o[1] == db[key] end
    if not valid then db[key] = defaults[key] end
  end
  WUWarlockDB = db
end

-- Returns the default value for key (a copy for tables).
function ns.Default(key)
  local v = defaults[key]
  return type(v) == "table" and CopyTable(v) or v
end

--------------------------------------------------------------------------------
-- Aura containers
-- Shared by the Demon Armor timer and the debuff tracker. Blizzard's aura
-- containers (Blizzard_AuraContainer) watch a unit's auras themselves, in and
-- out of combat, and draw what the addon hands them, so Lua never reads the
-- auras. Spell ID filters only work on helpful auras of friendly units and
-- harmful auras of enemies.
--------------------------------------------------------------------------------

-- New aura container at the top left of parent, watching unit's auras that
-- match filter ("HELPFUL", or "HARMFUL|PLAYER" for the player's own debuffs)
-- and whose spell ID is a key of spells (see ns.SPELLS), with room for one
-- w x h frame. init(frame), if given, sets up that frame once when the game
-- creates it. Returns the container.
function ns.AuraContainer(parent, unit, filter, spells, w, h, init)
  local set = {}
  for id in pairs(spells) do set[id] = true end
  local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
  c:SetPoint("TOPLEFT")
  c:AddAuraGroup("aura", filter, {
    candidateFilters = { includeSpellIDs = set },
    maxFrameCount = 1,
    layout = { elementWidth = w, elementHeight = h },
    initializeFrame = function(frame)
      frame:SetSize(w, h)
      frame:SetMouseClickEnabled(false)
      frame:EnableMouseMotion(false)
      if init then init(frame) end
    end,
  })
  c:SetUnit(unit)
  return c
end

--------------------------------------------------------------------------------
-- Spellbook helpers
-- Shared by the range display (the player's spells) and the cooldown bar (the
-- player's and the demon's). A spell can be in the book at several ranks;
-- these only return the highest one.
--------------------------------------------------------------------------------

-- Calls fn(spellID, name) for each learned, active spell in slots first to
-- last of bank, at its highest known rank.
local function EachIn(bank, first, last, fn)
  for i = first, last do
    local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
    if item and item.spellID and item.itemType ~= Enum.SpellBookItemType.FutureSpell and not item.isPassive
      and not C_SpellBook.IsSpellBookItemLowRank(i, bank) then
      fn(item.spellID, item.name)
    end
  end
end

-- Calls fn(spellID, name) for each active spell the player has learned.
function ns.EachSpell(fn)
  for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
    local lineInfo = C_SpellBook.GetSpellBookSkillLineInfo(line)
    if lineInfo and not lineInfo.shouldHide then
      local offset = lineInfo.itemIndexOffset
      EachIn(Enum.SpellBookSpellBank.Player, offset + 1, offset + lineInfo.numSpellBookItems, fn)
    end
  end
end

-- Calls fn(spellID, name) for each active spell of the demon that is out.
function ns.EachPetSpell(fn)
  EachIn(Enum.SpellBookSpellBank.Pet, 1, C_SpellBook.HasPetSpells() or 0, fn)
end

--------------------------------------------------------------------------------
-- Edit Mode helpers
-- Shared by every frame the player can move. LibEditMode registers a frame
-- with Blizzard's Edit Mode: it draws the selection highlight, handles
-- dragging, arrow-key nudges and "Reset To Default Position", shows the
-- settings panel when the frame is selected, and reports the active Edit Mode
-- layout. Positions are saved per layout name in db[key], so each layout
-- keeps its own spot; layouts created as copies, renamed or deleted are kept
-- in step. Panel settings are per character (the same in every layout).
-- LibEditMode does not snap custom frames to the grid or to other frames.
--------------------------------------------------------------------------------

-- One panel setting bound to db[key]: apply runs after a change, disabled
-- greys it out, extra holds the kind's own fields. The layout name LibEditMode
-- passes is ignored because these settings are per character.
function ns.EditModeOption(kind, name, key, apply, disabled, extra)
  local s = {
    kind = kind, name = name, default = defaults[key], disabled = disabled,
    get = function() return db[key] end,
    set = function(_, value)
      db[key] = value
      apply()
    end,
  }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end

-- Registers frame in Edit Mode under name with the given panel settings, its
-- position saved per layout in db[key] (default: { point, x, y }). onToggle
-- runs on entering and leaving Edit Mode. Returns a function that moves the
-- frame to its saved spot in the active layout (used again after /wu reset).
function ns.AddEditModeFrame(frame, key, default, name, settings, onToggle)
  local layoutName -- nil until the game reports the active layout
  local function Place()
    local p = layoutName and db[key][layoutName] or default
    frame:ClearAllPoints()
    frame:SetPoint(p.point, UIParent, p.point, p.x, p.y)
  end
  LEM:AddFrame(frame, function(_, layout, point, x, y)
    db[key][layout] = { point = point, x = x, y = y }
  end, default, name)
  LEM:AddFrameSettings(frame, settings)
  LEM:RegisterCallback("layout", function(layout)
    layoutName = layout
    Place()
  end)
  LEM:RegisterCallback("create", function(layout, _, source)
    if source and db[key][source] then db[key][layout] = CopyTable(db[key][source]) end
  end)
  LEM:RegisterCallback("rename", function(old, new)
    db[key][new], db[key][old] = db[key][old], nil
  end)
  LEM:RegisterCallback("delete", function(layout) db[key][layout] = nil end)
  LEM:RegisterCallback("enter", onToggle)
  LEM:RegisterCallback("exit", onToggle)
  return Place
end

--------------------------------------------------------------------------------
-- Event dispatch
-- One event frame for the addon. Each feature file adds its handlers with
-- ns.On when it loads; they are registered on PLAYER_LOGIN, for warlocks
-- only, after every feature is built.
-- UNIT_ events are registered for the player only, unless a handler names
-- another unit.
-- Events: ADDON_LOADED (settings; other addons' go to the handlers),
--   PLAYER_LOGIN (build frames, register events)
--------------------------------------------------------------------------------
local handlers, units = {}, {} -- units: [event] = the unit it is registered for

-- Adds fn as a handler for event; for a UNIT_ event, unit (if given) replaces
-- "player" as the unit it is registered for.
function ns.On(event, fn, unit)
  units[event] = unit or units[event]
  handlers[event] = handlers[event] or {}
  table.insert(handlers[event], fn)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, ...)
  if event == "ADDON_LOADED" and ... == addonName then
    self:UnregisterEvent(event) -- registered again at login if a feature waits for another addon
    ns.LoadDB(WUWarlockDB)
  elseif event == "PLAYER_LOGIN" then
    self:UnregisterEvent(event)
    if select(2, UnitClass("player")) ~= "WARLOCK" then return end
    ns.BuildTooltipIDs()
    ns.BuildRange()
    ns.BuildArmorTimer()
    ns.BuildDebuffs()
    ns.BuildAlerts()
    ns.BuildCooldownLook()
    ns.BuildCooldownBar()
    ns.BuildCustomBar()
    ns.BuildTrinkets()
    ns.BuildTrinketAuto()
    ns.BuildCombatText()
    ns.BuildCursor()
    ns.BuildThreat()
    ns.BuildTargetHighlight()
    ns.BuildNameplateBar()
    ns.BuildOptions()
    ns.BuildMinimap()
    for name in pairs(handlers) do
      if name:find("^UNIT_") then
        self:RegisterUnitEvent(name, units[name] or "player")
      else
        self:RegisterEvent(name)
      end
    end
  elseif handlers[event] then
    for _, fn in ipairs(handlers[event]) do fn(...) end
  end
end)
