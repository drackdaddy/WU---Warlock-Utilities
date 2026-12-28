local _, ns = ...

--------------------------------------------------------------------------------
-- Change log
-- Every version's changes, newest first, shown by the Change Log button on
-- the options page (see Options.lua). Addons can't read files from disk in
-- game, so the history lives here; CHANGELOG.md in the repo has the same
-- text. Add a new version at the top of both on each release.
-- Each version: version, date (YYYY-MM-DD) and its added, changed, removed
-- and fixed lists (any may be left out).
--------------------------------------------------------------------------------
ns.CHANGELOG = {
  { version = "1.0.0", date = "2026-12-28",
    added = {
      "First release. Type /wu or click the minimap icon to open the options. Drag the window's bottom right corner to scale it.",
      "Debuff tracker: your own Corruption, Bane (Agony, Doom or Havoc), Immolate, Siphon Life (off until you turn it on) and Curse on your target, with the time left.",
      "Demon Armor timer on the player frame, with a flash and a warning while it is missing in combat.",
      "Audio alerts in three voices when one of your debuffs or Demon Armor is about to run out.",
      "Cooldown bar for warlock and demon abilities, from Conflagrate and Shadowburn to Spell Lock, with a ready glow. Pick and order them under CDM.",
      "Custom bar for any spell or item, such as a Healthstone or Soulstone.",
      "Range display: melee, Fear and casting range from your own spells, range talents included.",
      "Trinket and usable gear bars with swapping, rotation, and mount and Argent Dawn swaps (Rune of the Dawn first).",
      "Combat text mover and, off until you turn them on, the cursor ring, threat colors, number and list, target highlight and nameplate styles.",
    },
  },
}
