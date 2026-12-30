local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Cooldown bar
-- A row of icons for the warlock and demon abilities that have a cooldown,
-- each with Blizzard's cooldown swipe and countdown. Which abilities are on
-- it is picked on the Abilities tab under CDM on the options page (it starts
-- with a default list); the Cooldowns tab turns the bar on or off, sets a
-- "ready" glow on or off for the whole bar and for each ability, each
-- ability's own glow type and the order they show in. Abilities the player
-- hasn't learned are left out, as are a demon's while that demon isn't out.
-- The icons, their glow and how they look on cooldown or short of mana or a
-- Soul Shard come from CooldownLook.lua, which never reads cooldown times.
-- The icons are plain frames with no mouse input: they only show cooldowns
-- and never cast anything.
-- Moved and set up in Edit Mode as "WU Cooldown Bar" (see ns.AddEditModeFrame
-- in Core.lua): icon size and "only show in combat". In Edit Mode it always
-- shows so it can be placed, faded when it is off.
-- Events: PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED,
--   SPELLS_CHANGED, UNIT_PET, SPELL_UPDATE_COOLDOWN
-- SavedVariables: cdLayouts, cdSize, cdCombatOnly, cdOff, cdGlowOff, cdHide,
--   cdAdd, cdOrder, cdNoGlow, cdGlowStyle
--------------------------------------------------------------------------------

-- The abilities on the bar until the player changes it, in bar order (rank 1
-- spell IDs, which settings are saved under; the bar shows the rank the
-- player has).
local DEFAULTS = {
  1293817, -- Conflagrate
  17877, -- Shadowburn
  6353, -- Soul Fire
  603, -- Bane of Doom
  6789, -- Death Coil
  5484, -- Howl of Terror
  6229, -- Shadow Ward
  18288, -- Amplify Curse
  18708, -- Fel Domination
  19244, -- Spell Lock (Felhunter)
}

-- Every ability the bar can show, in the order the Abilities tab lists them.
ns.ABILITIES = CopyTable(DEFAULTS)
for _, id in ipairs({
  19505, -- Devour Magic (Felhunter)
  17735, -- Suffering (Voidwalker)
  1122, -- Inferno
  18540, -- Ritual of Doom
}) do ns.ABILITIES[#ns.ABILITIES + 1] = id end

local GAP = 4 -- pixels between icons
local DEFAULT_POS = { point = "CENTER", x = 0, y = -215 }
local holder, PlacePosition
local icons, count = {}, 0 -- icon frames (reused) and how many are in use
local ranks = {} -- spell name -> spell ID of the highest rank the player or their demon has

-- Whether ability id is on the bar: one of the defaults the player hasn't
-- taken off (db.cdHide), or one they added (db.cdAdd).
function ns.BarHas(id)
  return (db.cdAdd[id] or tContains(DEFAULTS, id)) and not db.cdHide[id]
end

-- Puts ability id on the bar (on true) or takes it off.
function ns.SetBarHas(id, on)
  local default = tContains(DEFAULTS, id)
  db.cdHide[id] = not on and default or nil
  db.cdAdd[id] = on and not default or nil
end

-- Returns a new list of the bar's abilities in the player's order: the saved
-- order (db.cdOrder), then any ability it doesn't list (a default added in a
-- later version, or one just put on the bar) in ns.ABILITIES order. Used by
-- the bar and the options page.
function ns.CooldownOrder()
  local order, seen = {}, {}
  local function Add(id)
    if not seen[id] and ns.BarHas(id) then
      order[#order + 1], seen[id] = id, true
    end
  end
  for _, id in ipairs(db.cdOrder) do Add(id) end
  for _, id in ipairs(ns.ABILITIES) do Add(id) end
  return order
end

-- The spell ID of the highest rank the player has of an ability (given its
-- rank 1 ID), or nil if it isn't learned.
local function KnownRank(id)
  return ranks[C_Spell.GetSpellName(id)] or C_SpellBook.IsSpellKnown(id) and id or nil
end

-- Hands each icon's cooldown to its swipe and glow (see CooldownLook.lua).
local function UpdateCooldowns()
  for i = 1, count do ns.UpdateIconCooldown(icons[i]) end
end

-- Lays out the icons, sizes the bar to fit them and shows or hides it. The bar
-- always shows in Edit Mode, even when "only show in combat" would hide it.
-- An icon glows when ready only if the bar's glow and its own are on.
local function Update()
  local glow = not db.cdOff and not db.cdGlowOff
  count = 0
  for _, id in ipairs(ns.CooldownOrder()) do
    local rank = KnownRank(id)
    if rank then
      count = count + 1
      icons[count] = icons[count] or ns.NewCooldownIcon(holder)
      local f, tex = icons[count], C_Spell.GetSpellTexture(id)
      f.spell = rank
      ns.SetIconGlow(f, glow and not db.cdNoGlow[id], db.cdGlowStyle[id])
      f.tex:SetTexture(tex)
      f.cdGrey.tex:SetTexture(tex)
      f.unusable.tex:SetTexture(tex)
      f:SetSize(db.cdSize, db.cdSize)
      f:ClearAllPoints()
      f:SetPoint("LEFT", (count - 1) * (db.cdSize + GAP), 0)
      f:Show()
    end
  end
  for i = count + 1, #icons do icons[i]:Hide() end

  local n = math.max(count, 1) -- keeps one icon's room in Edit Mode
  holder:SetSize(n * db.cdSize + (n - 1) * GAP, db.cdSize)
  holder:SetShown(LEM:IsInEditMode() or not db.cdOff and count > 0
    and (not db.cdCombatOnly or UnitAffectingCombat("player")))
  holder:SetAlpha(db.cdOff and 0.4 or 1)
  UpdateCooldowns()
end

-- Reads the ranks in the player's and the demon's spellbooks again, then
-- updates the bar.
local function SpellsChanged()
  wipe(ranks)
  local function Keep(id, name) ranks[name] = id end
  ns.EachSpell(Keep)
  ns.EachPetSpell(Keep)
  Update()
end
ns.On("PLAYER_ENTERING_WORLD", SpellsChanged)
ns.On("PLAYER_REGEN_DISABLED", Update)
ns.On("PLAYER_REGEN_ENABLED", Update)
ns.On("SPELLS_CHANGED", SpellsChanged)
ns.On("UNIT_PET", SpellsChanged)
ns.On("SPELL_UPDATE_COOLDOWN", function() if holder:IsShown() then UpdateCooldowns() end end)

-- Applies every cooldown bar setting; used when built, after a setting
-- changes on the options page and after /wu reset.
function ns.RefreshCooldowns()
  PlacePosition()
  Update()
end

function ns.BuildCooldownBar()
  holder = CreateFrame("Frame", nil, UIParent)
  holder:SetClampedToScreen(true)

  local T, Option = LEM.SettingType, ns.EditModeOption
  PlacePosition = ns.AddEditModeFrame(holder, "cdLayouts", DEFAULT_POS, "WU Cooldown Bar", {
    Option(T.Slider, "Icon Size", "cdSize", Update, nil, { minValue = 24, maxValue = 64, valueStep = 2 }),
    Option(T.Checkbox, "Only Show in Combat", "cdCombatOnly", Update),
  }, Update)
  ns.RefreshCooldowns()
end
