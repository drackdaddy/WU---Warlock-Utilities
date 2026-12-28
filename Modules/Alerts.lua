local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Audio alerts
-- Says the name when your Corruption, Bane, Immolate, Siphon Life or Curse on
-- the target, or your Demon Skin or Demon Armor, is about to run out, a set
-- number of seconds before it does (0 = when it runs out). Demon Armor also
-- alerts when you enter combat without it. Alerts only play in combat, and
-- the debuffs only for the enemy you target and only once you have put them
-- on it, so a spell you don't use never speaks.
--
-- Each aura has a clock (when it runs out), set the way Ultimate Warrior does:
--   1. Read the aura list (your debuffs on the target, or for Demon Armor
--      your own buffs). In combat the game may refuse (an error, caught with
--      pcall) or hand back secret values; both count as hidden and nothing is
--      read from them. When the target's list is hidden, the same mob's
--      nameplate is tried. A readable list sets the clock from the aura
--      itself. A list that comes back hidden in combat isn't asked again that
--      fight (for the target, until it changes).
--   2. While the list is hidden, the player's own casts
--      (UNIT_SPELLCAST_SUCCEEDED, spell ID checked with issecretvalue)
--      restart the clock for that spell's duration (see ns.SPELLS). A spell
--      with a cast time counts for the enemy targeted when the cast began.
--   3. A spell the target resisted or was immune to (UNIT_COMBAT on the
--      target within moments of the cast) is taken back. In a group that
--      could be someone else's spell, so it is only believed when solo.
-- An empty list only ends a running clock once the list has shown that aura
-- on this target (so it is really readable) and the player is solo; in a
-- group or instance the game can hand back an empty list for a mob that has
-- the debuff. Every debuff keeps a clock per target. While the game hides
-- which enemy is which, only the current target's clocks are kept.
--
-- The voice is one of WU's recorded clips (George, Bella or Emma, in
-- Assets\Voices), played on the chosen game sound channel, so that channel's
-- volume slider sets how loud it is.
-- Set up on the Demon Armor and Debuffs tabs under CDM on the options page.
-- Events: PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED,
--   PLAYER_TARGET_CHANGED, UNIT_AURA, UNIT_SPELLCAST_START,
--   UNIT_SPELLCAST_SUCCEEDED (player), UNIT_COMBAT (target)
-- SavedVariables: corruptionAlertOff, baneAlertOff, immolateAlertOff,
--   siphonAlertOff, curseAlertOff, armorAlertOff, corruptionAlertSec,
--   baneAlertSec, immolateAlertSec, siphonAlertSec, curseAlertSec,
--   armorAlertSec, alertVoice, alertChannel
--------------------------------------------------------------------------------

local VOICES = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Voices\\"

-- Demon Armor's alert. It holds its clock (expires, warned, seen, castAt)
-- itself; the debuffs below keep one per target in clocks.
local ARMOR = { key = "armor", clip = "demon_armor", unit = "player", filter = "HELPFUL" }
-- Each alert: settings prefix (also its ns.SPELLS list), its voice clip's name
-- in Assets\Voices, and the unit and filter its aura is read with. names is
-- filled in when built: [spell name] = its longest rank's duration.
local ITEMS = {
  { key = "corruption", clip = "corruption", unit = "target", filter = "HARMFUL|PLAYER", clocks = {} },
  { key = "bane", clip = "bane", unit = "target", filter = "HARMFUL|PLAYER", clocks = {} },
  { key = "immolate", clip = "immolate", unit = "target", filter = "HARMFUL|PLAYER", clocks = {} },
  { key = "siphon", clip = "siphon_life", unit = "target", filter = "HARMFUL|PLAYER", clocks = {} },
  { key = "curse", clip = "curse", unit = "target", filter = "HARMFUL|PLAYER", clocks = {} },
  ARMOR,
}
local INTERVAL = 0.2 -- seconds between checks in combat
local GRACE = 1 -- seconds a fresh cast's aura may take to show in the list
local RESIST_WINDOW = 0.4 -- seconds between a cast and a resist that belong together
local RESISTS = { RESIST = true, IMMUNE = true }
local HIDDEN_TARGET = "target" -- clock key while the game hides the target's GUID
local ticker, lastResistAt, lastCast = nil, 0, nil
local castSpell, castTarget -- the cast under way: its spell ID and target key
-- [unit] = true once that unit's list (and for the target, its nameplate's)
-- came back hidden this fight: it stays hidden, so it isn't asked again
-- until combat ends or, for the target, the target changes.
local hidden = {}

-- Plays clip (an ITEMS clip name) in the chosen voice on the chosen channel.
-- Also used by the options page's Test button.
function ns.PlayAlert(clip)
  PlaySoundFile(VOICES .. clip .. "_" .. db.alertVoice .. ".ogg", db.alertChannel)
end

-- What the current target's clocks are kept under: its GUID, HIDDEN_TARGET
-- while the game hides it, or nil without a target.
local function TargetKey()
  local guid = UnitGUID("target")
  if issecretvalue(guid) then return HIDDEN_TARGET end
  return guid
end

-- item's clock: its own for Demon Armor, otherwise the one for target key
-- (nil when there is no key).
local function Clock(item, key)
  if not item.clocks then return item end
  if not key then return end
  item.clocks[key] = item.clocks[key] or {}
  return item.clocks[key]
end

local function Solo()
  return not (IsInGroup() or IsInInstance())
end

-- The target's nameplate unit ("nameplateN"), or nil when it has none or the
-- game hides it.
local function TargetPlate()
  local ok, unit = pcall(function()
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    return plate and plate.namePlateUnitToken
  end)
  if ok and type(unit) == "string" and not issecretvalue(unit) then return unit end
end

-- Looks for item's aura in unit's list: "found" and the aura, "absent", or
-- "hidden" when the game refuses or any answer is secret.
local function Scan(unit, item)
  for i = 1, 40 do
    local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, item.filter)
    if not ok or issecretvalue(a) then return "hidden" end
    if not a then return "absent" end
    if issecretvalue(a.spellId) then return "hidden" end
    if ns.SPELLS[item.key][a.spellId] then return "found", a end
  end
  return "absent"
end

-- Reads item's aura (trying the target's nameplate when the target's list is
-- hidden) and moves its clock to match; see the header for the rules.
local function Read(item)
  if not UnitExists(item.unit) or hidden[item.unit] then return end
  local c = Clock(item, TargetKey())
  if not c then return end
  local state, a = Scan(item.unit, item)
  if state == "hidden" and item.unit == "target" then
    local plate = TargetPlate()
    if plate then state, a = Scan(plate, item) end
  end
  if state == "hidden" and UnitAffectingCombat("player") then hidden[item.unit] = true end
  if state == "found" then
    local expires = a.expirationTime
    if issecretvalue(expires) or expires == 0 then return end
    if expires ~= c.expires then c.expires, c.warned = expires, nil end
    c.seen = true
  elseif state == "absent" then
    local now = GetTime()
    if c.castAt and now - c.castAt < GRACE then return end
    if not (c.expires and now < c.expires) then
      -- A missing Demon Armor counts as run out, so it alerts; a missing
      -- debuff that wasn't running just has no clock.
      if item == ARMOR and c.expires ~= 0 then c.expires, c.warned = 0, nil
      elseif item ~= ARMOR then c.expires = nil end
    elseif c.seen and Solo() then
      c.expires = now -- it really ended early: alert now
    end
  end
end

-- Plays each alert that is on once its clock reaches its warning time.
local function Check()
  local enemy = UnitCanAttack("player", "target")
  for _, item in ipairs(ITEMS) do
    if not db[item.key .. "AlertOff"] and (item == ARMOR or enemy) then
      Read(item)
      local c = Clock(item, TargetKey())
      if c and c.expires and not c.warned and GetTime() >= c.expires - db[item.key .. "AlertSec"] then
        c.warned = true
        ns.PlayAlert(item.clip)
      end
    end
  end
end

local function ReadAll()
  for _, item in ipairs(ITEMS) do Read(item) end
end

ns.On("PLAYER_ENTERING_WORLD", function()
  ReadAll()
  ticker:SetShown(UnitAffectingCombat("player"))
end)
-- A missing Demon Armor already warned about last fight warns again when the
-- next one starts without it.
ns.On("PLAYER_REGEN_DISABLED", function()
  ARMOR.warned = nil
  ticker:Show()
end)
ns.On("PLAYER_REGEN_ENABLED", function()
  ticker:Hide()
  for _, item in ipairs(ITEMS) do
    if item.clocks then wipe(item.clocks) end
  end
  wipe(hidden)
  ReadAll()
end)
-- With the target's GUID hidden, the clocks kept so far belonged to the last
-- target, so they (and a cast begun on it) are dropped.
ns.On("PLAYER_TARGET_CHANGED", function()
  hidden.target = nil
  if castTarget == HIDDEN_TARGET then castTarget = nil end
  for _, item in ipairs(ITEMS) do
    if item.clocks then
      item.clocks[HIDDEN_TARGET] = nil
      Read(item)
    end
  end
end)
ns.On("UNIT_AURA", function() Read(ARMOR) end)

-- Remembers which enemy a cast began on, as the player may change target
-- before it finishes.
ns.On("UNIT_SPELLCAST_START", function(_, _, spellID)
  if issecretvalue(spellID) then
    castSpell = nil
  else
    castSpell, castTarget = spellID, TargetKey()
  end
end)

-- The player's own cast restarts that aura's clock. Ranks are matched by ID,
-- or by name in case the client reports another ID for a rank. A debuff cast
-- keeps the clock's old state so a resist can put it back; a resist reported
-- just before the cast means it never landed.
ns.On("UNIT_SPELLCAST_SUCCEEDED", function(_, _, spellID)
  if issecretvalue(spellID) then return end
  local key
  if spellID == castSpell then key = castTarget else key = TargetKey() end
  castSpell = nil
  local name, now = C_Spell.GetSpellName(spellID), GetTime()
  for _, item in ipairs(ITEMS) do
    local duration = ns.SPELLS[item.key][spellID] or name and item.names[name]
    local c = duration and Clock(item, key)
    if c and (item == ARMOR or not (Solo() and now - lastResistAt < RESIST_WINDOW)) then
      if item ~= ARMOR then lastCast = { c = c, at = now, expires = c.expires, warned = c.warned } end
      c.expires, c.warned, c.castAt = now + duration, nil, now
    end
  end
end)

-- A resist or immune on the target right after a debuff cast takes that cast
-- back (solo only: in a group it may be someone else's spell).
ns.On("UNIT_COMBAT", function(_, action)
  if issecretvalue(action) or not RESISTS[action] or not Solo() then return end
  local now = GetTime()
  lastResistAt = now
  if lastCast and now - lastCast.at < RESIST_WINDOW then
    local c = lastCast.c
    c.expires, c.warned, c.castAt = lastCast.expires, lastCast.warned, nil
    lastCast = nil
  end
end, "target")

function ns.BuildAlerts()
  for _, item in ipairs(ITEMS) do
    item.names = {}
    for id, duration in pairs(ns.SPELLS[item.key]) do
      local name = C_Spell.GetSpellName(id)
      if name then item.names[name] = math.max(duration, item.names[name] or 0) end
    end
  end
  local elapsed = 0
  ticker = CreateFrame("Frame")
  ticker:Hide()
  ticker:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < INTERVAL then return end
    elapsed = 0
    Check()
  end)
end
