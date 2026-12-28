# WU - Warlock Utilities

A debuff tracker, Demon Armor timer, cooldown bar, range display and threat display for warlocks on **World of Warcraft: Forever**.

WU shows the time left on your own Corruption, Bane, Immolate, Siphon Life and Curse on the target and on your Demon Armor, says their name before they run out, tracks your and your demon's cooldowns, shows how far your target is and what reaches it, and can show who has each enemy and who is about to take it. The addon loads on warlocks only, and settings are saved per character.

## Install

1. Unzip the addon zip.
2. Delete any older `WU - Warlock Utilities` folder from `Interface\AddOns`.
3. Copy the `WU - Warlock Utilities` folder into
   `World of Warcraft\_classic_beta_\Interface\AddOns`.
4. Restart WoW (a new addon isn't found by `/reload`).
5. Log in on a warlock (the addon stays off on other classes).

## Debuff tracker

A row of icons for your own debuffs on an enemy target. It shows while you target something you can attack.

| Slot | Shows |
| --- | --- |
| Corruption | The time left |
| Bane | Bane of Agony, Bane of Doom or Bane of Havoc, whichever you have on it (a warlock can have one Bane on a target) |
| Immolate | The time left |
| Siphon Life | The time left. Off until you turn on **Track Siphon Life** |
| Curse | Any of your Curses: the Elements, Weakness, Recklessness, Tongues or Exhaustion |

- A dimmed icon means your debuff is missing. Other warlocks' debuffs don't count.
- The game tracks the debuffs itself through Blizzard's aura containers and draws the icons and countdowns, so it works in combat without the addon reading the target's debuffs.
- In Edit Mode, click **WU Debuffs** to move it, set **Icon Size** (24 to 64, default 36) and turn on **Only Show in Combat** (default off). Its position is per Edit Mode layout.

Set it up on the **Debuffs** sub-tab under **CDM** on the options page (`/wu`):

| Setting | Notes |
| --- | --- |
| Show debuff tracker | Turns the whole tracker on or off (default on) |
| Track Corruption, Bane, Immolate, Curse | (default on) |
| Track Siphon Life | (default off) |
| Position | Where the countdown goes: Middle, Above the icon, Below the icon (default Middle) |
| Font | The countdown's font (default Friz Quadrata) |
| Color | The countdown's color. **Default** puts back white |

## Demon Armor timer

Shown on Blizzard's player frame, behind your name. Demon Skin and Demon Armor both count.

- A bar empties as the buff runs down, with the time left at the right end of your name.
- Your name flashes red while it is missing in combat, and **Demon Armor Missing** shows above the player frame.
- The game tracks the buff itself and draws all of it, so it works in combat. It only attaches to Blizzard's player frame.

Set it up on the **Demon Armor** sub-tab under **CDM**: the timer, countdown, flash and warning text (all default on), the warning's text size (10 to 30, default 14) and the bar color (default purple).

## Audio alerts

In combat, WU says the name when your **Corruption**, **Bane**, **Immolate**, **Siphon Life** or **Curse** is about to fall off your target, or when your **Demon Armor** is about to run out. Demon Armor also alerts when you enter combat without it. A debuff only alerts once you have put it on the target, so spells you don't use stay silent.

- WU reads your debuffs on the target (or your buffs) whenever the game allows; when the target's list is hidden in combat it tries the same mob's nameplate. Anything the game hides is skipped, never read.
- While the list is hidden, your own casts time it: a cast restarts that timer for the spell's duration, on the enemy you were targeting when the cast began. A spell that is resisted is taken back when you're solo (in a group the resist could be someone else's).
- Each debuff is timed per target, and only your current target's alerts play. If the game hides which enemy is which, timers start over when you change target.
- Debuffs put on through a mouseover or focus macro are timed as if cast on your target while the game hides the debuff list.

| Setting | Where | Notes |
| --- | --- | --- |
| Corruption, Bane, Immolate and Curse alerts | CDM > Debuffs | (default on) |
| Siphon Life alert | CDM > Debuffs | (default off) |
| Demon Armor alert | CDM > Demon Armor | (default on) |
| Seconds left | Next to each alert | When it plays, 0 to 10 (default 3 for debuffs, 5 for Demon Armor); 0 plays when it runs out |
| Voice | General | George (default), Bella or Emma, clips in `Assets\Voices`. **Test** plays it |
| Sound channel | General | Master, Music, Effects, Ambience, Dialog (default): the game volume slider (Esc > Options > Audio) that sets how loud |

## Cooldown bar

A row of icons for abilities with a cooldown, each with the cooldown swipe and the time left. Abilities you haven't learned are left off, and a demon's abilities show while that demon is out.

| | Abilities |
| --- | --- |
| On the bar at first | Conflagrate, Shadowburn, Soul Fire, Bane of Doom, Death Coil, Howl of Terror, Shadow Ward, Amplify Curse, Fel Domination, Spell Lock (Felhunter) |
| Can be added | Devour Magic (Felhunter), Suffering (Voidwalker), Inferno, Ritual of Doom |

Pick them on the **Abilities** sub-tab under **CDM** (click to put one on or take it off), then set the bar up on the **Cooldowns** sub-tab:

| Setting | Notes |
| --- | --- |
| Show cooldown bar | (default on) |
| Glow when ready | Turns the ready glow off for the whole bar (default on) |
| Bar order | One icon per ability, in bar order (top left is leftmost); a gold tick marks the ones that glow. **Click** an icon to set its **Glow when ready** and **Glow type** below. **Drag** an icon onto another to move it |

- The glow only shows when the game says you could cast it: off cooldown, with the mana, Soul Shard or debuff it needs. It stays on during the global cooldown, so it doesn't blink after every spell.
- An icon greys out while you can't use it.
- The game draws the swipe and glow from the cooldown itself, so it works in combat without the addon reading cooldown times.
- In Edit Mode, click **WU Cooldown Bar** to move it, set **Icon Size** (24 to 64, default 36) and turn on **Only Show in Combat** (default off).
- The icons only display cooldowns; clicking them does nothing.

### Appearance

The **Appearance** sub-tab under **CDM** sets how the icons on every cooldown bar look (the cooldown bar and the custom bar), with a preview of an icon that is ready and one on cooldown:

| Setting | Notes |
| --- | --- |
| Glow | Pulsing border, Marching sparks (bright dashes running around the edge) or Static border (default Pulsing border). An ability can have its own on the Cooldowns and Custom tabs |
| Glow color | **Default** puts back gold |
| Speed | Slow, Medium, Fast (default Medium); not for the static border |
| Thickness | 1 to 4 (default 2) |
| Glow out of combat | Off: the glow only shows in combat (default on) |
| While on cooldown: Icon | Normal, Greyed out, Faded, Hidden (default Normal). Hidden icons keep their place on the bar |

- Every effect is drawn by the game from the cooldown itself, so it all works in combat. Items on the custom bar only show their cooldown swipe.

## Custom bar

A bar for any cooldowns you want to watch, such as a Healthstone, Soulstone or trinket. Set it up on the **Custom** sub-tab under **CDM** (`/wu`):

- Type a spell ID or an item ID (for trinkets and other usable items) and press **Add**. A number can be both a spell and an item, so WU picks, in order: an item you have equipped or in your bags, a spell you know, any item, any spell. The row shows which it picked. You can find IDs on Wowhead: it's the number in the page's address.
- Up to 12 entries, shown as icons in bar order (top left is leftmost). **Click** an icon to select it, then set it up below the icons: **Show on bar**, **Glow when ready** and **Glow type** (spells only; items can't glow), or **Remove** it. **Drag** an icon onto another to move it. The bar's icons use the look set on the **Appearance** sub-tab.
- **Show custom bar** turns it on or off (default on).
- Each icon shows the game's cooldown swipe and countdown, so it works in combat without the addon reading cooldown times. The icons only display cooldowns; clicking them does nothing.
- In Edit Mode, click **WU Custom Bar** to move it, set **Icon Size** (24 to 64, default 36) and turn on **Only Show in Combat** (default off). Its position is per Edit Mode layout.

## Range display

Shows how far your target is, in yards, colored by what you can do from there. Adapted from [Good Range](https://www.curseforge.com/wow/addons/good-range-target-distance-range-finder) by Andrii Zolotarenko (MIT).

| Color | Meaning |
| --- | --- |
| Red | Melee range (0 to 5 yd): it can hit you |
| Green | Fear range |
| Blue | Casting range |
| Grey | Out of range, or a friendly player (**FRIENDLY**) |

- The ranges come from your own spells (Fear, Corruption and Shadow Bolt), so talents that add range count. Where only one school still reaches, the label says **AFFLICTION** or **DESTRUCTION**.
- The game only answers "in range or not" at fixed ranges (range-check items, interact distances and your own spells). WU checks the ones around the last reading many times a second and estimates the distance smoothly between them from how fast you and the target move.
- Answers the game hides in combat are skipped, never read. If none are left, the display turns grey and says **no data**. On friendly players in combat the game allows no item or interact checks, so expect **no data** there.
- It only reads range answers; it never casts or targets anything.

Set it up on the **Range** tab of the options page (`/wu`), which has three sub-tabs.

**Display**

| Setting | Notes |
| --- | --- |
| Show range display | Turns the whole feature on or off (default on) |
| Show out of combat | (default on) |
| Show on friendly players | Friendly NPCs never show (default off) |
| Show "yd" after the number | (default on) |
| Look | Tape (a sliding ruler), Label + Number, Label Only, Number Only (default Tape) |
| Font | Changa Bold, Skurri, Arial Narrow, 2002 Bold, Friz Quadrata, Nimrod, Morpheus (default Changa Bold) |
| Font size | 12 to 64 (default 32) |
| Opacity (%) | 10 to 100 (default 100); also used by the labels |
| Width, Height, Pixels per yard | Tape look only (default 130, 31 and 20) |

**Nameplate & Labels**

| Setting | Notes |
| --- | --- |
| Show on | Screen, Nameplate, Screen and Nameplate (default Screen). Nameplate uses the screen spot while the target has no nameplate |
| Height above nameplate | 0 to 60 (default 4) |
| Nameplate size (%) | 50 to 150 (default 100) |
| Focus label | A small label with the distance to your focus (default off). With nameplates on, it sits on the focus's nameplate |
| Mouseover label | A small label beside the cursor with the distance to the unit under it, when that isn't your target (default off) |
| Label size (%) | 50 to 200 (default 100) |

**Zones**

| Setting | Notes |
| --- | --- |
| Automatic zones | Zones follow your spells' ranges (default on) |
| Melee (red) to, Fear (green) to, Casting (blue) to | With automatic zones off: the zones run in a row from 0 yd, each ending where you set it, 0 to 50 (default 5, 20, 30). Set one to the same as the zone before it to leave it out |
| Colors | Melee, Fear, Casting and Out of range colors. **Default** puts one back |

In Edit Mode, click **WU Range Display** to move the screen display, or **WU Range Focus** to move the focus label (positions are per Edit Mode layout). Each can be turned off there too. In Edit Mode they show sample values when there's nothing to measure.

## Trinket bar

Adapted from [Forever Trinket Menu](https://www.curseforge.com/wow/addons/forever-trinket-menu) by sk0lu (MIT). Set it up on the **Trinket** tab of the options page (`/wu`): the bars on **General**, the mount and Argent Dawn swaps and the rotation on **Auto**.

- **Trinket bar**: your two trinkets. Click one, or its key (**Esc > Key Bindings > WU - Warlock Utilities**: Use Trinket 1 and 2), to use it. Each shows its cooldown and key.
- **Swap list**: hover a slot to see the items in your bags that fit it (for a trinket, also the one in the other slot); click one to put it on. In combat or while you're dead the game won't change gear, so the pick waits (gold border, with a small icon of the incoming item in the bottom left corner) and goes on when combat ends or you're alive again.
- **Usable gear bar** (off by default): the same for your other gear with a "Use:" effect, worn or in your bags (engineering helms, cloaks, rings, weapons).
- **Rotation**: **Alt+click** a trinket in the swap list to add it to that slot's list (or take it off). With **Rotate Trinket 1/2** on, when the trinket you wear is on cooldown, the first ready one on the list goes on; in combat it is queued, shown on the slot, and goes on when combat ends. Nothing rotates while you're dead. One with 30 seconds or less left counts as ready, as putting a trinket on starts a 30 second cooldown anyway. A ready trinket stays on until you use it, and one without a "Use:" effect is left alone. Drag icons on Trinket > Auto to change the order; **Remove selected** takes one off.
- **Mount**: with **Mount Trinket** on, your riding trinket goes in the chosen slot when you mount: The Desert Rose in sandy zones (Tanaris and Silithus), otherwise Carrot on a Stick or Riding Crop. Riding into or out of a sandy zone swaps between them, and the trinket it replaced goes back when you get off. Getting off in combat queues the swap back, shown on the slot like a pick made in combat. Flight paths don't count: nothing is swapped while you fly. With **Hyjal Postal Clasp while swimming** also on, the Hyjal Postal Clasp (5% running and swimming speed) goes in the same slot while you swim and aren't mounted, and the trinket it replaced goes back when you leave the water.
- **Argent Dawn**: with **Argent Dawn Trinket** on, your best Argent Dawn trinket goes in the chosen slot in Western and Eastern Plaguelands, Stratholme, Scholomance and Naxxramas: Rune of the Dawn (spell damage), then Seal of the Dawn, then Argent Dawn Commission. The trinket it replaced goes back when you leave. It waits for combat to end. If **Mount Trinket** uses the same slot, the Argent Dawn trinket wins in those zones: it stays on while you ride there, and your riding trinket goes on once you ride out.
- The buttons only use an item when you click them; nothing is ever used or cast for you. In Edit Mode, **WU Trinket Bar** and **WU Gear Bar** each have **Icon Size**, **Only Show in Combat** and **Vertical** (a column instead of a row; the swap list then opens beside the slot, on the side set by **List opens**).
- **Moving**: in Edit Mode, or **right-click the minimap icon** to unlock the bars (they turn blue) and drag them; right-click again to lock. Out of combat only; combat starting locks them. The spot is saved for your current Edit Mode layout.

| Setting | Notes |
| --- | --- |
| Show trinket bar | (default on) |
| Show the list on hover | The swap list (default on) |
| List opens | Above or right (default), or Below or left: above or below the slot on a row, to its right or left on a vertical bar |
| Show tooltips | Item tooltips on the trinket and gear bars and the swap list (default on) |
| Show usable gear bar | (default off) |
| Bar border | Around both bars: None, Thin line, Dark panel, Tooltip, Gold (default None) |
| Mount Trinket | (default off); **Put it in** Trinket 1 or Trinket 2 (default Trinket 2); **Hyjal Postal Clasp while swimming** (default off) |
| Argent Dawn Trinket | (default off); **Put it in** Trinket 1 or Trinket 2 (default Trinket 1) |
| Rotate Trinket 1, Rotate Trinket 2 | (default off) |

## Combat text

Adapted from [SCT Mover](https://github.com/dbspringer/sct-mover) by KidMoxie (MIT). It moves the game's own combat text; it doesn't draw its own. Set it up on the **Text Mover** sub-tab under **Combat** (`/wu`).

- **Target text**: the numbers above your target (damage you deal, heals, misses). **Target height** (a slider, -100 to 200, default 0) lifts or lowers them, for example clear of nameplates; **Reset height** puts them back. It's a game setting, so it stays even with WU off.
- **Self text**: the numbers near your character (damage you take, heals you get). **Show above other UI elements** draws them on top. The **Horizontal** (-1024 to 1024) and **Vertical** (-768 to 768) sliders move them, or click **Move** for a box with sample text where they start: drag it, then **Done**. **Reset position** puts them back. Not in combat. Greyed out while self text is off in the game's options.
- In Forever, an addon that writes to the game's combat text frame breaks it (the amounts are secret values), so WU only moves it with an animation, and draws the sample text itself.

## Cursor ring

Adapted from Hello Cursor by Daniel Peters (MIT), without its Retail-only parts (player housing, the game's Settings panel entry, the AddOn compartment button and `/hc`). Off until you turn it on (**Turn on Cursor**) on the **Cursor** sub-tab under **Combat** (`/wu`). The ring shows while that sub-tab is open, so you can see your changes.

- A ring around your mouse cursor, so it's easy to find in a busy fight. It only draws: it never clicks, casts or moves the camera.
- While you hold the right mouse button to turn the camera, the ring stays where the cursor was.
- If the game keeps a value secret from addons in combat (the global cooldown, threat, a target's reaction), WU doesn't read it: the ring just doesn't sweep, pulse or turn red for it.

| Setting | Notes |
| --- | --- |
| Turn on Cursor | The ring (default off) |
| Show ring | In combat (default), Always, or Always, force in combat (also in combat where it is hidden) |
| Hide in the open world | (default off) |
| Hide inside | None (default), Dungeons and raids, Battlegrounds, All instances |
| Hide while game menus are open | The game menu and the game's options (default on) |
| Mouselook | While turning the camera: Show and shrink (default), Show, Shrink, Nothing |
| Style | Modern (neon glow, default) or Classic (flat) |
| Size | Smallest, Small, Compact, Standard, Medium (default), Large |
| Global cooldown | The Classic ring sweeps and the Modern ring pulses through the global cooldown, and both pop when it ends (default on) |
| Color | Picked color (default pink), Class color, or Target's reaction |
| Picked color | Used with Picked color (and by Target's reaction when you have no target), with **Default** |
| Aggro | None (default), Hostile target, or Threat on you: the ring turns red |

## Threat

Off until you turn it on (**Turn on Threat**) on the **Threat** sub-tab under **Combat** (`/wu`). The sub-tab has three tabs of its own: **General**, **Nameplates** and **Target**. Everything on them needs Threat on, except the nameplate size, which is a game setting. It brings together ideas from Threat Plates (the colors, the Modern bar and the target highlight), Threat Box (the number on the nameplate) and ThreatClassic2 (the list); the code and art are WU's own.

- **Nameplate color** (**Color nameplates**): each enemy you or your group is fighting has its nameplate's health bar, and an outline around it, in your threat color. If **Color your target's bar** is on, your target's bar keeps its own color and only the outline shows threat.
- **Threat number**: left of each enemy's nameplate, your threat, where 100% is the point you take the enemy (in melee or at range). While you hold it, it shows the next highest player's threat instead, so you see who is closing in. It turns red from the warn percent.
- **Name**: your target's nameplate also names who holds it, or who is next while you do.
- **Threat list**: everyone on your target's threat list, the holder first, then highest first, as bars to 100%. WU follows each climber's pace: under 10 seconds out, their row shows the seconds until they take it, and it flashes red at the warn percent (default 90%) or the warn seconds (default 5). Move it and set it up in Edit Mode (**WU Threat List**): **Disable Threat List**, **Show When Solo** (default off), **Width** (140 to 400, default 200) and **Rows** (2 to 10, default 6).
- Threat is read five times a second in combat. If the game hides a value from addons (a secret value), WU skips it instead of reading it: that number or row doesn't show. The game can hide the numbers on enemies other than your target; their colors still show.
- **Health bar style**: **Modern**, like Threat Plates' bars (a shaded fill, a thin dark outline, no gold target border, and the level inside the right end of the bar in place of its box; nothing is drawn on plates without a bar, such as mailboxes and mining nodes), **Classic** (glossy, like the original game's bars) or **Game default** (default), which leaves the bars alone; going back to it from Modern or Classic shows after `/reload`. The game still colors the bars and draws their health text.
- **Show level** (default on): off hides the level on every nameplate (the game's level box, and the level inside Modern bars).
- **Nameplate size**: the game's own Nameplate Size setting (Small, Medium or Large), so it works with Threat off and stays with WU off. Picked in combat, it changes when combat ends.
- **Target highlight** (**Highlight your target**, default off): your target's nameplate gets a **Border** line around the health bar, a soft **Glow** around it, or an **Arrow** or **Amazing Arrow** (a dark steel medieval arrowhead with chipped edges and a raised ridge) pointing down onto the top of the health bar (over the name), or a **Curved Arrow** arcing in from the left or right onto that end of the bar, in the **Style color** (default white; white keeps the Amazing Arrow's own colors, other colors tint it). Border and Glow sit just outside the threat outline, so both show.
- **Target health bar** (**Color your target's bar**, default off): your target's health bar in the **Bar color** (default magenta). WU lays its own texture over the bar's fill (under the health text), so threat colors don't show through (the outline still has them); it goes when you change target.
- What WU sets on the game's nameplates: the health bar's texture, a texture of its own over the target's bar fill and, for Modern, the gold target border and the level box hidden (put back when you leave Modern). Nothing is cast or targeted.

| Color | Tank | Damage |
| --- | --- | --- |
| Safe (green) | You hold it | Below 100% |
| Warning (yellow) | Someone is above you, or you are about to take it back | At or above 100% |
| Danger (red) | You've lost it | It's on you |
| Other tank (blue) | A group member with the tank role or main tank assignment holds it | |

| Tab | Setting | Notes |
| --- | --- | --- |
| General | Turn on Threat | (default off) |
| General | Role | Automatic (default: Tank with the tank role, Damage otherwise), Tank, Damage |
| General | Show threat list | (default on) |
| General | Warn at (%) | 50 to 100 (default 90) |
| General | Warn seconds before | 0 to 10 (default 5) |
| General | Safe, Warning, Danger, Other tank | The colors, each with **Default** |
| Nameplates | Style | Game default (default), Modern, Classic |
| Nameplates | Nameplate size | The game's setting: Small, Medium (the game's default) or Large |
| Nameplates | Show level | (default on) |
| Nameplates | Color nameplates, Threat number, Name on your target's nameplate | (default on) |
| Target | Highlight your target | (default off); **Style** Border (default), Glow, Arrow, Amazing Arrow, Curved Arrow (from left) or Curved Arrow (from right); **Style color** (default white); **Arrow size** 16 to 64 (default 32) |
| Target | Color your target's bar | (default off); **Bar color** (default magenta) |

## Options

`/wu` or the minimap icon opens the options in their own window, in or out of combat; type `/wu` or click the icon again, press **Esc** or click the **X** to close it. Drag the window to move it, or drag its bottom right corner to make everything in it larger or smaller (50% to 200%, up to the size of your screen; saved per character). The sidebar on the left picks a tab, with its sub-tabs listed under it. **Colors** under **Options window** on the General tab sets the window's theme: Standard (default; the game's own menu look), Affliction, Demonology or Destruction.

**Change Log** at the top right shows what changed in each version. The same list is in `CHANGELOG.md`.

Right-click the minimap icon to unlock or lock the trinket bars for dragging. Drag the icon to move it around the minimap's edge. **Show minimap icon** on the General tab hides it (default on).

**Show item and spell IDs on tooltips** on the General tab (default off) adds a grey **Item ID** or **Spell ID** line to item, toy, spell, buff and debuff tooltips.

## Slash commands

| Command | Action |
| --- | --- |
| `/wu` | Open options |
| `/wu range list` | Prints the range steps, the target's last answer at each, hidden answers counted and the zones |
| `/wu range stats` | The estimate's measured error at each step crossing, against the middle of the step |
| `/wu range clear` | Clears those stats |
| `/wu reset` | Reset all settings and positions in every layout to default |

## Releases

Every push to `main` runs `.github/workflows/release.yml`. If the `## Version:` in the TOC has no release yet, it zips the addon into a `WU - Warlock Utilities` folder, publishes a GitHub release named `v<version>` with that version's notes from `CHANGELOG.md`, and posts the notes and download link to Discord. A push without a new version makes no release. The Discord post needs the repository secret `DISCORD_WEBHOOK_URL` (a channel webhook URL); without it, only the GitHub release is made. The workflow can also be run by hand from the **Actions** tab.

## Files

| File | Contents |
| --- | --- |
| `Libs\LibEditMode` | LibEditMode by p3lim (Edit Mode support), embedded unmodified; see its `LICENSE.txt` |
| `.github\workflows\release.yml` | Makes the GitHub release (and Discord post) for each new version; not part of the addon |
| `Bindings.xml` | Key bindings for Use Trinket 1 and 2 |
| `Core\Core.lua` | Settings, shared aura container and Edit Mode helpers, event dispatch |
| `Core\Changelog.lua` | Every version's changes, shown by the options page's Change Log button (the same as `CHANGELOG.md`) |
| `Core\Minimap.lua` | Minimap icon that opens the options |
| `Core\Options.lua` | Options window (including the CDM sub-tabs), slash commands |
| `Modules\TooltipIDs.lua` | Item and spell IDs on tooltips |
| `Modules\Range\Range.lua` | Range display: range checks, zones, nameplate, focus and mouseover, Edit Mode positions and the `/wu range` commands |
| `Modules\Range\RangeEstimator.lua` | Range display: turns range check answers into a smooth distance (from Good Range) |
| `Modules\Range\RangeTape.lua` | Range display: the tape's looks and the focus and mouseover label (from Good Range) |
| `Modules\ArmorTimer.lua` | Demon Armor timer on the player frame |
| `Modules\Debuffs.lua` | Tracker for your debuffs on the target and its Edit Mode settings |
| `Modules\Alerts.lua` | Audio alerts for your debuffs and Demon Armor |
| `Modules\Cooldowns\CooldownLook.lua` | Cooldown icons shared by the cooldown bars: ready glow styles, on-cooldown look |
| `Modules\Cooldowns\CooldownBar.lua` | Cooldown bar for warlock and demon abilities and its Edit Mode settings |
| `Modules\Cooldowns\CustomBar.lua` | Custom cooldown bar for spells and items picked by ID, and its Edit Mode settings |
| `Modules\Trinkets\Trinkets.lua` | Trinket and usable gear bars, swap list and combat queue (from Forever Trinket Menu) |
| `Modules\Trinkets\TrinketAuto.lua` | Trinket rotation, mount swap (from Forever Trinket Menu) and Argent Dawn swap |
| `Modules\CombatText.lua` | Moving the game's target and self combat text (from SCT Mover) |
| `Modules\Cursor.lua` | Ring around the mouse cursor (from Hello Cursor) |
| `Modules\Threat.lua` | Threat color and number on nameplates, the threat list and its Edit Mode settings |
| `Modules\TargetHighlight.lua` | Border, glow or arrow on your target's nameplate, and its health bar color |
| `Modules\NameplateBar.lua` | Modern or Classic nameplate health bars (Modern: outline and level inside the bar) and the nameplate size |
| `Assets` | The addon icon, the Changa Bold font (`Fonts`), range display art (`Range`), the cursor ring art (`Cursor`, from Hello Cursor), the target highlight arrows (`Target`), the nameplate bars (`Nameplates`) and the audio alert voice clips (`Voices`) |
| `Licenses` | Licenses for the code and font WU uses from others (see Credits) |

## Credits

- The trinket bar, swap list, rotation and mount swap are adapted from Forever Trinket Menu by sk0lu, MIT license; see `Licenses/ForeverTrinketMenu.txt`.
- Combat text moving is adapted from SCT Mover by KidMoxie (Derek Springer), MIT license; see `Licenses/SCTMover.txt`.
- The range display is adapted from Good Range by Andrii Zolotarenko, MIT license; see `Licenses/GoodRange.txt`. Its range-check item list comes from LibRangeCheck-3.0 (MIT).
- The cursor ring and its art in `Assets\Cursor` are adapted from Hello Cursor by Daniel Peters, MIT license; see `Licenses/HelloCursor.txt`.
- The threat display takes its ideas from Threat Plates (Suicidal Katt, Blacksalsify), Threat Box (jonlipin) and ThreatClassic2 (dfherr); no code is taken from them.
- The Changa Bold font in `Assets\Fonts` is by The Changa Project Authors, SIL Open Font License 1.1; see `Licenses/OFL-Changa.txt`.
- The alert voices in `Assets\Voices` were generated with the Kokoro text-to-speech model (hexgrad, Apache License 2.0).

## Disclaimer

This addon was made with the assistance of Claude AI.
