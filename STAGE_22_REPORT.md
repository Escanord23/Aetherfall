# AETHERFALL — STAGE 22 REPORT
## World, Gameplay & Systems Completion

Date: December 22, 2026
Project: Godot 4.3 port (`godot/`), Android primary target
Build: `godot/build/Aetherfall.apk` (98.3 MB, signed, universal)

---

## 1. Summary

Stage 22 started with a full audit of the Godot project (scenes, scripts, data,
save system, UI, mobile controls) and then fixed the real gaps it found, without
rebuilding working systems:

- **Mobile game-over dead end**: the player could not retry after dying on a
  touch screen (only the keyboard `R` worked). Added a defeated overlay with a
  RETRY button.
- **Missing reward**: the Ashen Warden's "Warden Heart" (+10% damage, +15 HP,
  +2 defense) was granted as an unknown item id and gave no stats. It is now a
  real legendary accessory and is equipped automatically.
- **Dead feature restored**: Aether Surge (dodge through enemies/projectiles to
  stun and refund energy) was never triggered because `check_surge()` was not
  called. It now runs during every dodge.
- **Unusable consumable**: Aether Tonic could be collected but not used. It can
  now be used from the Bag or with `T`.
- **No progression**: added XP, levels, level-up rewards, HUD level + XP bar and
  bag/quest-log readouts. Kills, quests, hidden finds, seals and bosses award XP.
- **Timeline bug**: `Timeline.begin_timeline()` appended new timelines to a
  stale dictionary, so a begun ending timeline was never saved. Fixed.
- **Responsive UI**: HUD, touch controls and menus were locked to 640x360
  pixel positions and broke on wider/taller screens. They now anchor to the
  visible viewport.
- **World polish**: per-area ambient particles and lamp/water/forge light
  pools, a drawn travel map, richer quest log and bag, clearer menu panel.

---

## 2. Audit result (before changes)

| System | State found | Action |
|---|---|---|
| Scenes / scripts | 1 scene (`Main.tscn`), scripts build World/HUD/Menu/Touch in code; 13 GDScript files, ~5.8k lines | Kept; no rewrite |
| Player combat | Attack, 3-hit combo, dodge, jump, aerial slam, 4 element specials, Surge code | Surge trigger fixed; verified all |
| Enemies | slime / spitter / dasher / brute with full state machines, health bars, separation | Verified; one typo fixed (`"ranged"` vs `T.get("ranged")`) |
| Bosses | Gloomroot and Ashen Warden with 3 phases, 5 attacks each, hazards, quench gauge, HUD bar | Verified every attack path; HUD name/phase/quench shown |
| Equipment | 4 slots, stats, bag, shop, 4 armors with baked art, weaponless frames for spear/scythe | Kept; equip logic moved to `State.equip()`; Warden Heart added |
| Elements | weakness x1.75, resist x0.5, burn, slow, shields, seals, element-locked chests, element props | Verified |
| NPCs / quests | 6 NPCs, 6 quests, offer/defer/active/turn-in/after, lore topics, routines, shop | Verified end-to-end |
| Maps / travel | 5 areas, doors with boss1 gate, map modal (flat button list) | Travel verified; map rebuilt as a drawn map |
| Save/load | JSON save + backup + hard reset + old-save migration | Kept; xp/lvl/warden_heart added to migration |
| UI / mobile | HUD bars without numbers, fixed coordinates, no death screen | Rewritten layout, retry overlay, responsive |
| Progression | None (no XP or level in the reference either) | Added a light XP/level layer |
| Endings | Four-ending timeline store + API, no in-play trigger (same as reference) | Kept API-only; persistence bug fixed |

---

## 3. Completed features and fixed bugs

### 3.1 Death and retry on touch (critical mobile fix)
- `godot/scripts/ui/HUD.gd`: added a full-screen defeated overlay ("DEFEATED —
  Tap RETRY or press R") with a 170x46 logical-pixel RETRY button.
  `World.on_player_died()` calls `hud.show_death()`.
- Retry calls the existing `World.retry()`, which reloads the area at the last
  spawn point, clears carried HP and respawns bosses at full health.
- Touch action buttons and the HUD panels ignore input while the player is dead.
- Keyboard `R` still works (unchanged path, also covered by tests).

### 3.2 Warden Heart is real equipment
- `godot/data/items.json`: new item `warden_heart` (accessory, legendary,
  +10% damage, +15 max HP, +2 defense).
- `World.boss_down("ashenwarden")`: grants the item and equips it through
  `State.equip()`; the player's stats refresh and +15 HP is applied.
- `State._migrate()`: old saves with `flags.boss2` receive the Warden Heart
  (worn if the accessory slot is free, otherwise placed in the bag); the stray
  `warden_heart` material entry from the old reward path is removed.
- `State.give_item()` now rejects unknown item ids with a warning instead of
  silently creating a nameless material.

### 3.3 Aether Surge restored
- `Player.step()` now calls `check_surge()` during the dodge. Dodging within
  34 px of an enemy or 26 px of a projectile stuns nearby enemies for 420 ms,
  refunds 18 energy, opens the Gloomroot's core and adds the "AETHER SURGE!"
  popup. (The function existed but had no caller before Stage 22.)

### 3.4 Consumables
- `Player.use_tonic()`: restores full energy, refuses at full energy, consumes
  one Aether Tonic.
- Bag screen: consumables are now buttons ("Use Potion x2 — Restores 40 HP",
  "Use Aether Tonic x1 — ..."); the bag refreshes after use.
- Keyboard `T` uses a tonic (edge-triggered like `H` for potions).

### 3.5 XP, leveling and progression
- `State.gd`: `xp_need(level) = 60 + 40 × (level − 1)`, `level_for_xp()`,
  `xp_progress()`, `add_xp()` (returns levels gained), max level 50.
  XP and level persist in the save; old saves start at level 1 with 0 XP.
- Level rewards: +8 max HP (`State.max_hp()`) and +4% damage
  (`Data.calc_stats()` `mul`), applied to every hit through the existing
  `stat.mul` path. Level-up restores 25% HP and refreshes player stats.
- XP sources: slime/spitter/dasher 6, elite 10, brute 14, Gloomroot 90,
  Ashen Warden 140, quest turn-in 60, grotto 30, Stage 18 seal 20,
  Stage 18 find 12, Stage 16 find 10.
- UI: HUD level badge and XP bar; Bag shows level, XP, ATK/DEF/HP/regen; Quest
  log shows level, XP, quests done and per-quest reward.

### 3.6 Timeline persistence bug
- `Timeline.begin_timeline()` built its record with helpers that call
  `ensure()`, which replaces `State.data["tl"]` with a freshly normalised copy.
  The new timeline was then appended to the old, detached dictionary. The code
  now re-fetches the live store right before appending. Verified: a begun
  timeline is stored, becomes `activeTimeline`, and is included in
  `export_for_sequel()`.

### 3.7 Enemy AI fix
- `Enemy._normal_step()` "recover" state compared `type == "ranged"` (never
  true) instead of the `ranged` flag; corrected.

### 3.8 Query guard
- `World.interact()` ignores a POI dictionary that has no `kind`.

---

## 4. World and exploration improvements

- **Ambient atmosphere in all 5 areas** (`World._build_ambient()`), built only
  from existing art (lightweight `CPUParticles2D`, ≤ 30 particles per emitter,
  plus soft `lf_glow` light pools):
  - Lumen Hollow: warm lantern motes, drifting leaves, lamp glows.
  - Whisperwood: green fireflies, falling leaves, mushroom glow pools.
  - Sunken Ruins: cold blue mist and pool reflections.
  - Cinder Caverns: rising orange embers and heat glow.
  - Training Yard: drifting chaff/dust and torch glow at the posts and bell.
- **Travel map** (`godot/scripts/ui/MapView.gd`, new): the Map screen now draws
  the five areas at their map coordinates with links, discovered/locked state,
  a pulsing "you are here" ring, and tap/click travel to discovered areas.
- **Menu readability** (`Menu.gd`): opaque bordered panel; the bag keeps itself
  open after equipping/using an item; equipped items show their stat line;
  rarity is shown; the quest log lists type, description, progress, reward and
  a completion counter.
- **HUD readability** (`HUD.gd`): HP bar shows "current/max", energy shows its
  value, boss bar shows name, phase and Warden Quench %, all with outlines.
- **Boss name**: the Ashen Warden is shown as "Ashen Warden" (was
  "Ashenwarden").
- No area layout, NPC, quest, lore line, door or encounter was removed or
  reworded. Story canon, Ayla, the four-ending timeline and Aetherfall 2
  compatibility fields are untouched.

---

## 5. Visual / animation quality

- Weapon attachment from the previous stage is preserved and re-verified in the
  running Web build: spear and scythe grip stays in Ayla's hand while running
  right, running up-left, facing up (behind the body) and attacking; the
  weaponless hero frames are used so no second sword shows. Screenshots:
  `screenshots/stage22_weapons_sheet.png`.
- New look: ambient particles, light pools, bordered menu panel, numbered bars,
  level/XP readout, drawn map, defeated overlay
  (`screenshots/stage22_*_live.png`).

---

## 6. Tests performed and results

### 6.1 Static and import
- `godot --headless --path godot --import`: exit 0, 0 errors.
- `godot --headless --path godot` for 10 s: exit 124 (expected for a running
  game), 0 script errors.

### 6.2 Automated gameplay regression suite (headless, real `Main.tscn`)
Command: `godot --headless --path godot res://tests/Stage22Tests.tscn`
Result: **265 checks passed, 0 failed, exit 0.**
The suite (`godot/tests/Stage22Tests.gd`, excluded from APK and Web exports)
drives the real game loop, UI buttons and touch input events:

- Boot, data integrity (5 areas, doors, NPCs, foes, items, quests, lore, 4 endings).
- Responsive layout at 800x360 (20:9), 1024x768 (4:3), 640x360 (16:9): HUD nav,
  touch buttons, prompt, joystick and menu panel stay inside the screen.
- Movement in all 8 directions (joystick) plus keyboard `D`.
- Combat: fire resist, water weakness, burn damage over time, slow, 3-hit combo
  and heavy finisher, attack animation, jump, air attack, landing slam,
  knockback.
- XP: kill rewards, level-up at 60 XP, +8 HP, +4% damage, HUD XP bar, multi-level.
- Potions, Aether Tonic, use from Bag buttons, shrine rest.
- Dodge cost/duration, Aether Surge trigger + stun + refund, all 4 element
  specials (Inferno, Tidal Wave, Stone Guard shield absorb, Gale Dash), energy
  regeneration.
- Death overlay, RETRY button, `world.retry()`, boss respawn after death.
- Equipment through Bag buttons: spear, scythe, 4 armors, helmet, accessory;
  grip offsets, texture sizes, weaponless frames, jump lift, z-order, blade
  fallback, stronger weapon deals more damage.
- Spear and scythe attachment on **every frame of all 7 actions × 4 facings**
  (196 frame/facing/weapon combinations checked for frames, pose data, visible
  weapon, z-order).
- Save/load (equipment, gold, XP/level, flags, quests, timeline choice),
  reset-keep-backup, hard reset, old-save migration (XP defaults, boss/quest
  gear, Warden Heart).
- Timeline: choices, events, immutability, affinity, `begin_timeline`,
  `sync`, four-ending sequel export.
- NPC talk flows for Maren and Tobin; accept/defer; all 6 quests turned in with
  rewards and item costs; quest log; shop purchase and refusal without gold.
- Finds (Stage 16/18), interactive props in every area, Aether Well wish and
  blessing, locked chest element check, normal chest, seals, vines → grotto →
  circlet, signs/tablets in all 5 areas.
- Enemy AI: all 4 enemy types detect, move and reach their attack states;
  spitter shoots; death animation and removal; pack separation.
- Bosses: Gloomroot closed/open core damage, phases 2 and 3, all 5 attacks,
  hazards damaging the player, burrow, kill rewards, no double reward; Ashen
  Warden Quench gauge, overheat, quench damage, phases, all 5 attacks, kill
  rewards, Warden Heart stats.
- Door travel between all 5 areas including the boss1-gated roads; Training
  Yard arena wave start and wave 2; ambient layer present in all 5 areas;
  area content check.
- Multitouch: joystick drag, ATK + joystick, release isolation, JUMP and DODGE
  as extra fingers, second finger cannot claim a held button, stray drag is
  ignored, USE interacts with a nearby NPC.

### 6.3 Visual verification (Web export in Chromium, Playwright)
The same project was exported to Web and run in Chromium at 1280x720, 1600x720
and 1024x768. Screenshots saved in `screenshots/`:

| File | Shows |
|---|---|
| `stage22_village_live.png`, `stage22_wide_live.png`, `stage22_43_live.png` | HUD, touch controls and world at 16:9, 20:9 and 4:3 |
| `stage22_bag_live.png` | Bag with level/XP/stats, equipment, Use buttons |
| `stage22_map_live.png` | Drawn map with links, locked Caverns, "you are here" |
| `stage22_log_live.png` | Quest log with descriptions and rewards |
| `stage22_death_live.png` | Defeated overlay with RETRY |
| `stage22_weapons_sheet.png` | Spear (run right, attack), scythe (run up-left, facing up) |
| `stage22_forest_live.png`, `stage22_caves_live.png`, `stage22_ruins_live.png`, `stage22_yard_live.png` | Boss fights with HUD bar/phase, hazards, Ruins, arena |
| `stage22_clean_build_boot.png` | Final clean Web build boots to the prologue |

Not viewed: the portrait browser layout (the game is landscape-locked on
Android; the layout test only checked that controls stay on screen there).

### 6.4 Android build verification
- Exported with `godot --headless --path godot --export-debug "Android" godot/build/Aetherfall.apk`.
- `apksigner verify --verbose`: Verifies; v1, v2, v3 all true; 1 signer.
- `aapt dump badging`: `com.aetherfall.game`, versionName 2.0.0, minSdk 21,
  targetSdk 34, label "Aetherfall".
- Native code: `arm64-v8a`, `armeabi-v7a`, `x86_64` (universal).
- Contents: 672 weaponless hero frame entries present; no `DevShot` harness and
  no `tests/` files in the APK.
- Size: 103,069,875 bytes (98.3 MiB).
- SHA-256: `ad25ebf42a10715fbd2aa54a457133f6e950bf5dc470af7dbb79021ad451d861`.

### 6.5 Actual Android device testing — NOT PERFORMED
- No physical Android device is connected in this environment, and the
  software Android emulator used in the previous stage is not available in
  this restored environment (no `/dev/kvm`; emulator image/libs not restored).
- Therefore the APK was **not installed or run on a device** in Stage 22. The
  build, signature, metadata and contents were verified, and gameplay/UI were
  verified in Godot headless and in the Web export, but touch feel, on-device
  rendering and performance on real Android hardware remain unverified.
- The environment's Android SDK build-tools/platform-tools were missing at the
  start of this stage and were reinstalled with `sdkmanager` before the export.

---

## 7. Remaining limitations

1. **On-device QA is still open** (see 6.5). This is the main unverified area.
2. Ayla's art and pose data have 4 facings; diagonal movement uses the
   left/right frames (same as the reference). There are no unique 8-way frames.
3. Helmet and accessory visuals are still the simplified coloured overlays.
4. The four endings remain API-only (no in-play ending trigger), matching the
   reference design.
5. The map screen is schematic (node/link layout), not a scaled tile map, and
   there is no minimap (not present in the reference either).
6. The bag supports equip and use; there is no unequip or sell action (equip
   swaps the old item back to the bag).
7. Training Yard waves escalate without an end state or score (as in the
   reference).
8. Progression was added in this stage; balance numbers (XP curve, +8 HP /
   +4% damage per level) are first-pass values and may need tuning after
   play-testing.
9. Ambient particles use the existing sprite art; no new art assets were made.

---

## 8. Files changed / added

Changed:
- `godot/scripts/world/Player.gd` (Surge call, `use_tonic`)
- `godot/scripts/world/World.gd` (XP awards, Warden Heart equip, ambience, interact guard)
- `godot/scripts/world/Enemy.gd` (ranged-flag typo)
- `godot/scripts/autoload/Data.gd` (level damage bonus in `calc_stats`)
- `godot/scripts/autoload/State.gd` (XP/level, `equip()`, migration, item guard, max HP level bonus)
- `godot/scripts/autoload/Timeline.gd` (timeline persistence fix)
- `godot/scripts/ui/HUD.gd` (responsive layout, numbered bars, level/XP, death overlay, boss name)
- `godot/scripts/ui/TouchControls.gd` (responsive anchoring, dead-state input guard)
- `godot/scripts/ui/Menu.gd` (panel style, bag/consumables/log/map)
- `godot/data/items.json` (Warden Heart)
- `godot/build/Aetherfall.apk` (rebuilt, signed, 98.3 MB)
- `FEATURE_PARITY_CHECKLIST.md`

Added:
- `godot/scripts/ui/MapView.gd`
- `godot/tests/Stage22Tests.gd`, `godot/tests/Stage22Tests.tscn`
- `STAGE_22_REPORT.md`
- `screenshots/stage22_*.png`

Unchanged from before Stage 22: scenes, `project.godot`, export presets,
area/quest/dialogue data, weaponless hero frames, pose data, story/timeline
definitions.

---

## 9. Recommended next stage

**Stage 23 — On-device polish and play-testing:**
1. Install `godot/build/Aetherfall.apk` on a physical Android phone; check touch
   ergonomics in landscape and on 20:9 screens, notch/safe areas, the RETRY
   button, joystick zone, performance and battery.
2. Tune progression numbers (XP curve, level bonuses) and boss damage with real
   play-testing.
3. Presentation pass: boss/enemy art polish, helmet/accessory sprites, sound
   mute/volume settings persisted in the save.
4. Optional: in-play ending presentation using the existing timeline API, and
   a bag unequip/sell action.
