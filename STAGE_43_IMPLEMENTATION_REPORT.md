# Stage 43 Implementation Report - Region 2: The Sunken Reach

## Summary
Stage 43 implements Region 2 "The Sunken Reach" (water region, Chapter 4) of the planned world map: three new areas, four new quests, seven new enemy types including a mini-boss and a boss, new gear and NPC art, timeline and save integration, updated tests and audits, and a fresh signed Android APK. Region 1 and all existing suites stay green.

## Region 2 content
- Areas:
  - `tidewatch`: coastal hub. NPCs Bram, Dockmaster Fen and Nia with new sprites and portraits.
  - `bell_deeps`: dungeon. Mini-boss `tidebound_sentinel` (shell broken only by Earth, 3600 ms window) and boss `The Drowned Bell` (`drownedbell`, 500,540) with `tide_heart`.
  - `saltwind`: optional shallows. Locked chest `sw_vault` (needs tidal_heart) gives `tideglass_charm`; hidden find16 `saltwind_pearl_cave`.
- World map and map screen: Region 2 marked implemented with 3 locations, 6 landmarks, 3 map nodes and 3 links.
- Doors:
  - `ruins` <-> `tidewatch` (no requirement)
  - `ruins` <-> `bell_deeps` (requires `quest_pearls` done)
  - `tidewatch` <-> `saltwind` (requires `tide_heart`)
  - Door requirements now use `Data.cond_met(...)`.
- Quests (QUEST_IDS now 13; PROMISE_QUESTS stays 6):
  - `waterheart` (main, Sera, after pearls): goal `tide_heart`; 200g + tidal_heart + tidecaller_crest.
  - `tidewatch` (Bram, after tide_heart): 3 crate flags + `tidewatch_beacon`; 70g + potion x2 + tidewatch_compass.
  - `locket` (Fen): flag `s18_f_tide_locket`; 40g + potion + drowned_record.
  - `bells` (Sera, after tide_heart): `small_bell_1..4`; 80g + tonic x2 + hushed_bell.
- Items: `tidal_heart`, `tidecaller_crest`, `tidewatch_compass`, `drowned_record`, `hushed_bell` (quest items) and `tideglass_charm` (accessory with its own gear atlas entry `common/tideglass_charm`). Accessories now 8; gear frames 8064.
- Enemies: `drowned_echo` (delayed echo bolt), `bell_jelly` (slow ring), `reef_dasher` (wave hazard on lunge), `salt_brute`, `tidebound_sentinel` (Earth-only shell break), `drownedbell` (boss; resists fire, weak to earth; phases at 0.66/0.33; phase 2 summons 3 `bell_jar` with Chorus armor until they die; attacks toll/slam/ripple/tide) and `bell_jar`.
- Crest mechanic: `Player.water_cone_specs()` returns two cones while the player has the crest (`Data.has_water_crest()` checks items, inventory and equipment).
- Timelines: 6 new events (`quest_done_waterheart`, `quest_done_tidewatch`, `quest_done_locket`, `quest_done_bells`, `miniboss_tidebound_vanquished`, `guardian_drowned_bell_quelled`), 4 new QUEST_CHOICE entries with choice_defs and affinity rules. `sync()` records `bramble_down`, `tidebound_down` and `tide_heart`. Save version remains 2.
- HUD: boss label shows "The Drowned Bell".
- Audio and ambience: ambient particles and light pools added for `tidewatch`, `bell_deeps` and `saltwind`.

## Changed files
- `godot/data/world_map.json`, `map.json`, `areas.json`, `enemies.json`, `items.json`, `gear.json`, `script.json`: Region 2 data.
- `godot/scripts/autoload/Data.gd`, `Timeline.gd`: quests, items, conditions, map locks, lore, events, affinity.
- `godot/scripts/world/World.gd`, `Enemy.gd`, `Player.gd`, `HazardLayer.gd`: areas, doors, NPCs, interactables, quest turn-ins, boss and enemy behaviour, water crest, ambient.
- `godot/scripts/ui/HUD.gd`, `PortraitArt.gd`: boss label, new NPC portraits.
- `godot/assets/tex/npc_bram_tidewatch.png`, `npc_dockmaster_fen.png`, `npc_nia.png`, `gear/common/tideglass_charm.png` and their `.import` files.
- `godot/tests/Stage43Tests.gd` and `.tscn` (new): 108 checks.
- `godot/tests/Stage23GearTests.gd` (accessories 8, frames 8064), `Stage26Tests.gd` (areas 13), `Stage28PolishTests.gd` (playable 10), `Stage42Tests.gd` (10 playable, >=17 futures, 13 quests): updated counts.
- `godot/tests/Stage24Tests.gd`, `Stage26Tests.gd`: door gate helpers now also satisfy the pearls quest and `tide_heart`.
- `tools/stage41_audit.py`: updated expected counts and ids for Region 2.
- `godot/build/Aetherfall.apk`: fresh signed APK (rebuilt after the Region 2 visual pass).

## Test results (automated, Godot 4.3 headless)
- Stage43Tests: 108 passed, 0 failed.
- Stage22Tests: 273 passed, 0 failed.
- Stage23GearTests: 51 passed, 0 failed.
- Stage24Tests: 47 passed, 0 failed.
- Stage25Tests: 111 passed, 0 failed.
- Stage26Tests: 42 passed, 0 failed.
- Stage28PolishTests: 47 passed, 0 failed.
- Stage38Tests: 60 passed, 0 failed.
- Stage39CollisionTests: 102 passed, 0 failed.
- Stage40Tests: 128 passed, 0 failed.
- Stage42Tests: 114 passed, 0 failed.
- StageCombatAudit (Stage 27): 528 passed, 0 failed.
- `tools/world_audit.py`: 0 errors, 0 warnings.
- `tools/stage41_audit.py`: 0 errors, 0 warnings.

## Visual pass
A rendered visual pass of the three Region 2 areas (layout, prop overlap, NPC and chest
placement, boss arena, door labels and arrival transitions) was done in the running Web
build at 1280x720. Fixes are listed in `STAGE_43_VISUAL_REVIEW.md`; screenshots are in
`screenshots/visual_stage43/`. No debug code was left in the project.

## APK
- Location: `godot/build/Aetherfall.apk`
- Size: 85,650,048 bytes (82 MB)
- SHA-256: 1225da36e35caa562350177838207551552d097ee1a8b2b920bc098aba8f872d
- Package: `com.aetherfall.game` (unchanged); signed with the debug keystore (androiddebugkey).

## Known issues
- No real Android device testing was performed. Testing is automated headless logic only; the APK was built and signed but not installed or run on a phone.
- Real-device performance, touch feel, screen scaling and the sound mix for Region 2 were not verified on hardware.
- Region 2 visuals and animations were exercised through data, spawn, combat and collision tests, not by visual review on a device.

## Testing distinction
Automated testing covered logic, map navigation, quests, combat, save/load, input actions, collision and audits. Android device testing was not performed; the APK was built and signed but not installed or run on a phone.
