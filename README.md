### Download Addon: [https://github.com/Geeksterer/CLC_DK2](https://github.com/Geeksterer/CLC_DK2)

# CLC DK2

**Version:** 1.0.2  
**Game Version:** World of Warcraft: Wrath of the Lich King (3.3.5a / Interface `30300`)  
**Author:** Copper  
**Credits:** Based on the original `CLC_DK` addon by **Nu7a (Threk)**

**CLC DK2** is a lightweight, Death Knight-only HUD for WoW 3.3.5a featuring a predictive 6-rune priority queue with out-of-range indicators and numeric ready countdowns, 16 configurable tracker slots per profile (`4x2` grids on each side) with a searchable A-Z ability picker and custom Spell ID support, automatic **PvE DPS / Tanking / PvP** mode switching, cooldown-aware Runic Power banking, a docked 6-rune strip, a Main-Hand melee swing timer bar, a target cast bar with target-of-target alerts, and Heroism/Bloodlust-adjusted Time-To-Die (TTD) tracking.

The addon stays completely dormant on all non-Death Knight characters.

![CLC DK2](https://i.imgur.com/lrVHZRT.png)

---

## Installation

### Option 1: Download from Releases (Recommended)
1. Open the **Releases** section on the right side of the GitHub repository.
2. Download the latest release `.zip` archive (for example, `CLC_DK2_1-0-2.zip`).
3. Extract the archive into your WoW AddOns folder:
   ```text
   World of Warcraft/Interface/AddOns/
   ```
4. Confirm that your folder structure looks like this (no extra nested folder):
   ```text
   Interface/AddOns/CLC_DK2/CLC_DK2.toc
   ```
5. Launch World of Warcraft (or type `/reload` if you are already in-game) and verify **CLC DK2** is enabled on the character select screen.

### Option 2: Download Using the Green `<> Code` Button
1. On the main page of the GitHub repository, click the green **`<> Code`** button and select **Download ZIP**.
2. Extract the downloaded `.zip` file.
3. **Look inside the zip for the folder** `CLC_DK2`.
   > **Important:** WoW will not load the addon unless the folder name matches `CLC_DK2.toc` exactly.
4. Move the `CLC_DK2` folder into:
   ```text
   World of Warcraft/Interface/AddOns/
   ```
5. Confirm `Interface/AddOns/CLC_DK2/CLC_DK2.toc` exists directly inside the folder, then launch WoW.

---

## Features

### Automatic Spec, Glyph & Presence Detection
* **Dual Spec Auto-Sync:** Automatically detects **Unholy**, **Frost**, or **Blood** via your active talent group (with a spellbook failsafe at login).
* **Automatic Glyph Scanning:** Reads your equipped glyphs automatically, including **Glyph of Disease** (Pestilence disease refreshes), **Glyph of Frost Strike** (32 RP cost), **Glyph of Howling Blast** (Frost Fever application), and **Glyph of Scourge Strike** (disease extensions).
* **Presence-Aware GCDs:** Dynamically adjusts simulation timing between `1.0s` (Unholy Presence) and `1.5s` (Blood/Frost Presence).

### Automatic 3-Mode Switching (`PvE` / `Tank` / `PvP`) + Clickable HUD Mode Pill
When set to `AUTO`, **CLC DK2** resolves your active mode using a strict priority hierarchy so defensive PvP stance-dancing and PvE tank enchants never clash:
1. **Arena or Battleground Instance** -> **`PVP`**
2. **Resilience Rating `>= 250`** *(configurable `0-1200`)* -> **`PVP`** *(ignores minor PvE tank shoulder enchants)*
3. **Open-World Hostile Player Target** *(optional, 10s combat grace; disabled inside dungeons/raids)* -> **`PVP`**
4. **Frost Presence Active** *(checked only when not in PvP)* -> **`TANK`**
5. **Fallback** -> **`PVE`**

A compact **PVE / PVP / TANK Mode Pill** sits on the bottom-right of the HUD and stays clickable even while the frame is locked:
* **Left-Click:** Cycles manual overrides (`AUTO -> PVP -> PVE -> TANK -> AUTO`). Manual overrides display a `*` prefix and gold border.
* **Right-Click:** Snaps immediately back to `AUTO`.

### Predictive 6-Rune Priority Engine
The center 3-slot queue (`NOW`, `2`, `3`) simulates all 6 individual rune slots ahead of time:
* **Clean Icons + Numeric Ready Countdown:** Priority Slots 1–3 omit dark cooldown clock sweeps so icons remain unobstructed. Whenever the top-priority ability in Slot 1 is waiting on runes, GCD, or a cooldown, a crisp seconds countdown displays directly on the icon (turning gold under `1.0s`).
* **Per-Ability Out-of-Range Feedback (Slots 1–3):** Checks live range per queued ability via `IsSpellInRange` (safely ignoring self, pet, and ground-targeted spells like Horn of Winter, Bone Shield, Ghoul Frenzy, Raise Dead, and Death and Decay). Out-of-range melee abilities gently grey down with a crisp `2px` red border while ranged abilities (such as Death Coil or Icy Touch) stay lit.
* **Death Rune Conversion Modeling:** Accurately forecasts **Blood of the North** (Frost), **Reaping** (Unholy), and **Death Rune Mastery** (Blood), plus the 3.3.5a **2.5-second rune grace period**.
* **Proactive Disease Uptime (`5.0s` Default Lead Time) & Anti-Starve Protection:**
  * Prompts pre-expiry refreshes (`5.0s` default, configurable `1.5s–8.0s`) for both **Glyph of Disease** (`Pestilence`) and manual **Icy Touch** + **Plague Strike** refreshes (with automatic IT/PS rescue if Blood runes will not recharge in time for Pestilence), escalating to urgent red at `<= 2.5s`.
  * Includes an **F+U rune anti-starve guard** so **Scourge Strike**, **Death and Decay**, **Bone Shield**, and **Ghoul Frenzy** never starve an upcoming disease refresh while **Blood Strike**, **Death Coil**, and **Horn of Winter** fill dead globals.
* **Talented RP & Dead-GCD Lookahead:** Accounts for **Chill of the Grave** and **Dirge** Runic Power gains, holds a Blood/Death rune when a **Glyph of Disease** Pestilence refresh is imminent, skips unnecessary late-fight disease refreshes based on TTD, and looks ahead up to `5.5s` (next recharging rune, Horn of Winter CD, or imminent disease refresh window) so icons do not flicker empty.
* **PvE DPS Specs:**
  * **Unholy:** High-priority disease upkeep (Pestilence w/ Glyph of Disease or pre-expiry Icy Touch + Plague Strike with F+U rune protection), Bone Shield, optional Ghoul Frenzy, anti-cap Death Coil, optional single-target Death and Decay weaving (Morbidity builds), Scourge Strike, native-Blood Blood Strike (maintaining Desolation & Reaping without eating Death Runes), Death Coil dump, and Horn of Winter filler.
  * **Frost:** Diseases (including free Rime Howling Blast when Glyph of Howling Blast is equipped), anti-cap Frost Strike, Killing Machine Frost Strike priority, Obliterate, native-Blood Blood Strike (Blood of the North), Rime (Freezing Fog) Howling Blast, Frost Strike dump, and Horn of Winter filler.
  * **Blood:** Diseases, anti-cap Death Coil, Heart Strike (consuming both Blood and DRM Death Runes, falling back to Blood Strike if untalented), native F+U Death Strike (converting F+U into Death Runes without consuming existing Death Runes), Death Coil dump, and Horn of Winter filler.
* **Spec-Aware Tanking (Blood, Frost & Unholy):**
  * Highlights off-GCD **Rune Strike** whenever usable (`>= 20 RP`) and not yet queued without stalling your GCD queue.
  * Maintains mandatory **Frost Fever** (-20% boss attack speed) and **Blade Barrier** (5% damage reduction) when talented.
  * Supports both **Balanced** (Death Strike sustain/DRM, HP%-based Death Strike pivots for Frost/Unholy tanks, Bone Shield priority for Unholy, Annihilation check for Frost) and **Snap Threat** (Icy Touch spam on Frost/Death runes with emergency Death Strike sustain).
* **PvP Engine (Unholy, Frost & Blood):**
  * Uses **Chains of Ice** for Frost Fever + snare (toggleable), maintains **Bone Shield**, and pivots F+U runes into **Death Strike** below your configured HP% threshold (automatically raising the floor to at least `75%` when stance-dancing into Frost Presence).
  * **Lichborne Self-Heal Override:** Highlights self-cast **Death Coil (`SELF`)** while Lichborne is active and your HP is below your threshold, bypassing RP reserves for emergency healing.
  * **Out-of-Melee / Kited Logic:** Smoothly switches to Chains of Ice, free Rime Howling Blast (Frost), Death Coil pokes, and Horn of Winter when out of melee range.

### Cooldown-Aware Runic Power Reserve (Anti-Magic Shell & Defensives)
Stop getting caught with `0 RP` right before a raid soak or PvP burst window:
* **Smart PvE AMS Reserve (`SMART` default):** Includes a built-in WotLK magic-soak encounter list (including **Blood-Queen Lana'thel**, **Sindragosa**, **The Lich King**, **Professor Putricide**, **Halion**, **Anub'arak**, and more). Whenever **Anti-Magic Shell** is ready or within `<= 3s` of coming off cooldown, the engine banks `20 RP` (configurable) and immediately releases your full bar once AMS goes on cooldown. Also configurable to `BOSS`, `ALWAYS`, or `OFF`.
* **Tank & PvP Reserves:** Banks RP whenever AMS, Icebound Fortitude, Rune Strike (Tank), Death Pact (PvP with living pet), or Mind Freeze (PvP without 2/2 Endless Winter) is available.
* **Visual Bar Indicator:** Draws a color-coded tick mark and shaded reserve zone directly on the Runic Power bar (Green = PvE AMS, Gold = Tank, Crimson = PvP).

### Automatic CLEU Multi-Target AoE Mode
Watches your own `Pestilence`, `Blood Boil`, `Death and Decay`, `Howling Blast`, and `Heart Strike` combat log events. Hitting **3 or more unique targets** within 4.5 seconds automatically activates spec- and tank-appropriate AoE rotations (never triggers in PvP). You can also toggle AoE manually at any time with `/clcdk2 aoe`.

### Widened 16-Slot HUD, Searchable Picker, Swing Timer & Custom Spell IDs
* **16 Configurable Tracker Slots per Profile (`4x2` Left + `4x2` Right):** Expanded `442px` HUD with 8 left slots (Slots `1-8`) and 8 right slots (Slots `9-16`) across five independent profiles (`Unholy`, `Frost`, `Blood`, `Tanking`, `PvP`), with automatic SavedVariables migration from earlier versions.
* **Searchable Tracker Picker (Instant A-Z Filtering):** Each tracker slot in the options panel displays a clickable `[Icon] Ability Name` button (`Left-Click` to search, `Right-Click` to clear). Clicking a slot opens a floating picker with an auto-focused search bar — start typing any ability name, category, or Spell ID (including multi-word queries like `frost proc` or `67383`), press **Enter** to pick the top match, or filter by category.
* **Complete 3.3.5a Death Knight Catalog (80 Built-In Trackers, Sorted A-Z):** Covers every 3.3.5a Death Knight ability across 10 categories:
  * **Defensives & Survival:** AMS, AMZ, Blade Barrier, Bone Shield, Death Pact, Icebound Fortitude, Lichborne, Rune Tap, Vampiric Blood.
  * **Diseases & Debuffs:** Blood Plague, Chains of Ice, Desecration, Ebon Plague / Crypt Fever, Frost Fever, Mark of Blood (debuff + CD), Razorice (Frost Vulnerability stacks), Unholy Blight.
  * **Ghoul & Pet:** Ghoul Frenzy, Ghoul Huddle, Ghoul Leap, Gnaw, Living Ghoul Status.
  * **Interrupts & Utility:** Dark Command, Death Gate, Death Grip, Hungering Cold, Mind Freeze, Path of Frost, Raise Ally, Strangulate.
  * **Major Cooldowns:** Army of the Dead, Blood Tap, Dancing Rune Weapon, Empower Rune Weapon, Hysteria, Raise Dead (CD), Summon Gargoyle, Unbreakable Armor.
  * **Presences:** Active Presence (Auto) plus individual Blood, Frost, and Unholy Presence trackers.
  * **Rotational & Rune Abilities:** Blood Boil, Blood Strike, Corpse Explosion, Death and Decay, Death Coil, Death Strike, Frost Strike, Heart Strike, Howling Blast, Icy Touch, Obliterate, Pestilence, Plague Strike, Rune Strike, Scourge Strike.
  * **Self Buffs & Procs:** Abomination's Might, Cinderglacier, Desolation, Horn of Winter / Strength of Earth, Icy Talons, Improved Icy Talons, Killing Machine, Rime (Freezing Fog), Scent of Blood, T10 Blood Armor (4pc Tank), T10 DPS Advantage (4pc), Unholy Strength (Fallen Crusader).
  * **Smart Adaptive Slots & Items:** `Auto Spec Tank CD`, `Auto Spec Tank Tool`, `Auto PvP CC`, `Auto PvP Survival`, `Auto PvP Burst`, Engineering Gloves, Combat Potions, PvP Trinket / Every Man, Trinket 1 & 2, and Racial Cooldown.
* **Custom Spell IDs Tab (`Custom`):** Add any 3.3.5a Spell ID (such as trinket procs like *Deathbringer's Will*, *Sharpened Twilight Scale*, *Death's Verdict*, or *Sigil of Virulence*), preview the real icon and localized spell name live before saving, assign its category (automatically searchable and sorted A-Z in the tracker picker), and choose its tracking mode (`Auto`, `Player Buff`, `Target Debuff - You`, `Target Debuff - Any`, or `Spell Cooldown Only`).
* **Docked 6-Rune Strip:** Toggleable 6-segment rune bar displayed in standard visual order (**Blood, Blood, Frost, Frost, Unholy, Unholy**) with live Death Rune recoloring and smooth per-frame recharge timers.
* **Docked Melee Swing Timer Bar:** Toggleable slim Main-Hand swing timer bar docked between the 6-Rune Strip and Runic Power bar. Tracks white melee swings and **Rune Strike** replacements via combat log, filters dual-wield off-hand hits, rescales cleanly on haste changes, and highlights cyan (`SWING [RS]`) whenever Rune Strike is queued.
* **Specialized Tracker Glows:**
  * **Summon Gargoyle Snapshot Glow:** Pulses orange when off CD (`>= 60 RP`) with **Unholy Strength** (Fallen Crusader) and a Haste buff (Hyperspeed, Heroism/Bloodlust, Potion of Speed, or Berserking) active.
  * **Mind Freeze & Strangulate Interrupt Glow:** Flashes urgent red whenever your target is casting an interruptible spell.
  * **Engineering Gloves & Potions:** Automatically detects Engineering (`>= 400`) + Hyperspeed Accelerators on Slot 10, and tracks Potion of Speed / Indestructible Potion (with separate Tank potion choice and in-combat lockout awareness).
* **Top Target Cast Bar + Target-of-Target Pill:** Auto-hides when idle, distinguishes normal, channeled, and uninterruptible casts, and displays who your target is casting at — flashing red **`>> YOU <<`** on target snaps like Defile, Polymorph, or Chaos Bolt.
* **Heroism/Bloodlust-Adjusted TTD Badge:** Estimates target Time-To-Die using rolling regression (including the Lich King 10% fight-end floor) and automatically hides on training dummies, during immunities/air phases, or in PvP.
* **Multi-Purpose Alert Banner:**
  * **Missing Ghoul (`Master of Ghouls`):** Flashes red (`NO GHOUL - RAISE DEAD`) and elevates Raise Dead to Slot 1 when off cooldown; displays a steady countdown (`GHOUL DEAD - RAISE IN Xs`) when Raise Dead is on cooldown so your combat queue stays usable.
  * **Presence Check:** Warns if no Presence is active or if Frost Presence is active in PvE DPS mode.
  * **Horn of Winter Check:** Alerts when missing while respecting Shaman **Strength of Earth Totem**.

---

## How the Addon Works

1. **Zero-GC State Capture (`Trackers.lua`):** Every `0.08s` (and immediately on target swaps, rune/pet changes, or spellcasts), the addon captures a unified combat snapshot — all 6 rune timers/types, Runic Power, player/pet/target auras (up to 100 slots for 25-man raids), active GCD, melee range, interruptible target casts, and cooldown-aware RP reserves — using reusable aura pools to avoid memory churn.
2. **Mode & Context Resolution (`ModeDetect.lua` & `BossDetect.lua`):** Determines whether you are in `PVE`, `TANK`, or `PVP`, flags active raid encounters and AMS magic-soak fights, and updates rolling TTD health samples for `target` and `boss1`-`boss4`.
3. **3-Step Predictive Simulation (`Rotation.lua` + `Rot_*.lua`):** Copies your live state into a lightweight simulation snapshot, routes to `engines[mode][spec]`, picks Priority Slot 1, applies that ability's exact rune spend, Death Rune conversion, RP delta, and Presence GCD, checks per-slot target range and ready countdowns, and repeats twice more to forecast Slots 2 and 3.
4. **Smooth HUD Rendering (`UI.lua`):** Updates the 6-rune fill bars, Main-Hand swing timer bar, glowing border pulses, and target cast bar smoothly every frame while keeping heavy logic throttled.

---

## Configuration & Slash Commands

Open the 7-tab configuration window (`General`, `Unholy`, `Frost`, `Blood`, `Tanking`, `PvP`, `Custom`) via:
* **Death Coil Minimap Button:** Left-click for Config | Right-click to Lock/Unlock HUD | Drag to reposition.
* **Blizzard Menu:** `Esc -> Interface -> AddOns -> CLC DK2`
* **Slash Commands:** `/clcdk2` or `/clcd2`

| Command | Description |
| :--- | :--- |
| `/clcdk2 config [tab]` | Open the configuration window (optional tab: `general`, `unholy`, `frost`, `blood`, `tank`, `pvp`, `custom`) |
| `/clcdk2 mode <auto\|pve\|pvp\|tank>` | Set or inspect active combat mode |
| `/clcdk2 ams <smart\|boss\|always\|off>` | Configure PvE Anti-Magic Shell RP reserve (no argument toggles `SMART` / `OFF`) |
| `/clcdk2 aoe` | Toggle manual AoE mode on or off |
| `/clcdk2 test` | Toggle HUD preview mode (click the Mode Pill in test mode to preview all layouts) |
| `/clcdk2 lock` / `/clcdk2 unlock` | Lock (click-through, Mode Pill stays clickable) or unlock HUD dragging |
| `/clcdk2 scale <0.5-2.0>` | Scale the HUD frame |
| `/clcdk2 vis <always\|combat\|target>` | Set HUD visibility rule |
| `/clcdk2 minimap` | Show or hide the Death Coil minimap button |
| `/clcdk2 spec` | Print detected spec, talent points, presence, mode, and glyphs |
| `/clcdk2 debug` | Print a live diagnostic snapshot of mode, resilience, RP reserve, TTD, custom IDs, and queue reasoning |
| `/clcdk2 reset` | Reset HUD position and scale to default |

---

## Changelog

### v1.0.2
* **Out-of-Range Feedback on Priority Queue (Slots 1–3):** Added per-ability `IsSpellInRange` checks across all three priority queue icons (safely ignoring self, pet, and ground-targeted spells). Out-of-range abilities softly dim/desaturate with a crisp `2px` red border while ranged abilities (such as Death Coil or Icy Touch) remain lit.
* **Clean Priority Icons + Ready Countdown Timer:** Removed the dark cooldown clock sweep from Priority Slots 1–3 and added a numeric seconds countdown on Slot 1 whenever the top-priority ability is waiting on runes, GCD, or a cooldown (turning gold under `1.0s`).
* **Docked Melee Swing Timer Bar:** Added a toggleable Main-Hand swing timer bar between the 6-Rune Strip and Runic Power bar (`General -> Show Melee Swing Timer Bar`) that tracks melee swings and **Rune Strike** replacements, filters dual-wield off-hand hits, rescales on haste changes, and highlights cyan (`SWING [RS]`) when Rune Strike is queued.
* **Proactive Disease Uptime (`5.0s` Default) & Unholy Anti-Starve Guard:**
  * Updated default **Disease Refresh** lead time to `5.0s` (slider expanded to `1.5s–8.0s`, with automatic v1.0.1 -> v1.0.2 migration for default profiles) and enabled pre-expiry **Icy Touch** + **Plague Strike** refreshes alongside **Glyph of Disease** (`Pestilence`), escalating to urgent red at `<= 2.5s`.
  * Added an **F+U rune anti-starve guard** (`ShouldHoldRunesForDiseases`) in Unholy PvE (single-target and AoE) so **Scourge Strike**, **Death and Decay**, **Bone Shield**, and **Ghoul Frenzy** never starve an upcoming disease refresh, and extended dead-GCD lookahead to `5.5s` including disease refresh trigger timestamps.
* **Searchable Tracker Picker:** Replaced nested tracker dropdowns across all 5 profile tabs with compact `[Icon] Ability Name` buttons (`Left-Click` to open the auto-focused A-Z Searchable Picker by ability name, category, or Spell ID; `Enter` to select top match; `Right-Click` on any slot to clear).

### v1.0.1
* Expanded tracker grids from 12 slots (`3x2`) to **16 slots (`4x2` left + `4x2` right)** per profile and widened the HUD to `442px` (rescaling the 6-rune strip, Runic Power bar, Status/Mode row, Target Cast Bar, Alert Banner, and TTD badge to match).
* Added automatic v1.0.0 -> v1.0.1 SavedVariables migration so existing Left Grid slots (`1-6`) stay put and old Right Grid slots (`7-12`) shift cleanly to slots `9-14`.
* Expanded built-in Death Knight tracking from 46 to **80 tracker keys across 10 alphabetically sorted categories**, covering every 3.3.5a DK spellbook ability (including **Army of the Dead**, **Death and Decay**, **Howling Blast**, **Corpse Explosion**, **Mark of Blood**, **Raise Ally**, **Raise Dead CD**, **Path of Frost**, **Death Gate**, all rotational strikes, Ghoul **Leap/Huddle**, **Active Presence**, and Runeforge/Talent/T10 procs).
* Added the **Custom Spell IDs** (`Custom`) configuration tab (`/clcdk2 config custom`) with live `GetSpellInfo` icon/name preview, target category selection, 5 tracking modes (`Auto`, `Buff`, `My Debuff`, `Any Debuff`, `Cooldown`), scrollable management list, and safe slot cleanup on removal.
* Enforced strict **A-Z alphabetical sorting** across all category menus, built-in abilities, and merged custom Spell IDs.

### v1.0.0
* Initial release of **CLC DK2** for World of Warcraft 3.3.5a (`30300`).
* Full support for **Unholy**, **Frost**, and **Blood** across **PvE DPS**, **Tanking**, and **PvP** modes.
* Added automatic mode detection (`ModeDetect.lua`), clickable HUD Mode Pill, docked 6-rune strip, cooldown-aware AMS/Tank/PvP Runic Power reserve, CLEU multi-target AoE detection, Gargoyle snapshot glow, Mind Freeze/Strangulate interrupt glows, Target Cast Bar + Target-of-Target alerts, Lust-normalized TTD badge, and 6-tab configuration UI.

### Download Addon: [https://github.com/Geeksterer/CLC_DK2](https://github.com/Geeksterer/CLC_DK2)
