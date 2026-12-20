# Aetherfall — Godot Recreation Migration Report

## Phase A: Feature inventory (summary)

The Phaser single-file reference (`Aetherfall.html` built from `build/base.html`, `build/upgrade.js`, `build/stage14.js`–`build/stage20.js`) was analyzed. Core systems reproduced:

- Player (Ayla): movement, 4 elements, attack combos, dodge, jump, Surge, specials, potions, equipment.
- Enemies: slime, brute, and the two guardians (Gloomroot, Ashen Warden) with full boss mechanics.
- World: 5 areas (Lumen Hollow, Whisperwood, Sunken Ruins, Cinder Caverns, Training Yard), doors, props, POIs, pickups, chests, shrines, signs, hazards.
- NPCs and dialogue: Maren, Tobin, Pip, Hask, Sera, Ashe; quests, lore, barks, Stage 18/19/20 reactions.
- Quests: 6 quests with goals, turn-in, rewards.
- Progression: items, 4 equipment slots, stats, gold, save/load.
- Timeline: 4 endings, choice records, events, world state, `export_for_sequel()`.
- UI: HUD, modal menu, shop, inventory, quest log, map, touch controls.
- Audio: synthesized SFX.

## Phase B–F: Implementation

Native Godot 4.3 project under `godot/`:

- Autoloads: `Data`, `State`, `Timeline`, `Sfx`.
- Scenes: `scenes/Main.tscn`.
- Scripts: `scripts/Main.gd`, `scripts/world/*`, `scripts/ui/*`, `scripts/autoload/*`.
- Data: `godot/data/*.json` (config, items, enemies, areas, script, map).
- Assets: baked PNG textures in `godot/assets/tex/`.
- Android export preset: `godot/export_presets.cfg` (GL Compatibility, landscape).

## Testing

- `godot --headless --path godot --import` completes with no parse or compile errors.
- `godot --headless --path godot --quit-after 10` runs with no script errors.
- Real-window run (Godot 4.3, X11 via Xvfb, Vulkan lavapipe, 960x540 window) was played with keyboard and mouse input:
  - Movement, doors, map travel, and area loads for Lumen Hollow, Whisperwood, Sunken Ruins, Cinder Caverns, and Training Yard.
  - NPC talk menus and quest offers/accepts: Maren (flicker), Tobin (glow), Pip (secret), Hask (trial), Sera (pearls).
  - Aether Well wish choice and blessing (+15 max HP), hidden village stash, hidden Mossy Hollow chest, Ruins chest, Tobin shop purchase, bag equip (Traveler Hood, Rootscythe).
  - Combat: slimes and spitter kills, element switch to Wind, death/retry, and the full Gloomroot boss fight (phases 2 and 3, boss-down dialog, +100 gold, Earthheart Shard, Rootscythe).
  - Quest turn-in: "The First Flicker" completed at Maren, "Chapter 1 complete" dialog, reward gold/potion/barkmail.
  - Shrine rest/save, save reload after process restart, and timeline choice/event records.
  - No script errors or runtime errors were logged during the session.
- Real device, WebGL colour, and full gameplay QA are not covered in this environment.

### Fixes made during the real-window run

- `HUD.gd`: added clickable LOG/MAP/BAG buttons, moved the prompt inside the 640x360 viewport, adjusted toast/font placement.
- `TouchControls.gd`: rebuilt the touch layout to fit 640x360, added dynamic joystick origin and ELEM/HEAL buttons.
- `Menu.gd`: modal panel fits the viewport and scrolls; scroll resets when reopened.
- `World.gd`: added B/I/M/Esc UI hotkeys (work even when a panel is open), fixed quest-state lookups in area dressing so Gloomroot/quest visuals use the real save data.

## Missing or incomplete features

- Full mobile touch QA on a real Android device.
- Visual colour verification in a WebGL renderer (headless uses software rendering).
- Some advanced UI polish and minimap detail.
- Endings remain API-only (`begin_timeline`/`export_for_sequel`), matching the reference; they are not triggered in play.
- Not yet exercised in the real-window run: Ashen Warden boss fight, turn-ins for glow/secret/trial/pearls quests, locked-chest element checks, and the hidden grotto vines interaction.

## APK

- Built `godot/build/Aetherfall.apk` (68.8 MB) with Godot 4.3 Android export preset (non-Gradle debug export).
- APK passed apksigner verification (v1/v2/v3).
- Signed with the debug keystore in this environment.
- Real device install and runtime testing were not performed.