# Aetherfall Stage 16.1 - Integration and Quality Control Report

## Summary
Stage 16.1 is a testing, bug-fix and polish pass on the Stage 16 build. It adds no region, map, boss or gameplay system. It keeps the Stage 14, 15 and 16 code, story, quests, NPCs, items, saves and elemental system in place. The game version string is now `1.6.1`.

## Files changed
- `build/stage16.js`: three fixes (see below) and version bump to `1.6.1`.
- `Aetherfall.html`: rebuilt from the existing sources with `python3 build/patch.py` (`patches applied: 23, chars: 559534, inline scripts: 5`).
- `Aetherfall-Stage16.1.html`: copy of the updated HTML for Chrome and device testing.
- `STAGE16_1_REPORT.md` (this report).

Base, Stage 14, Stage 15, `build/patch.py` and the existing save format were not changed. `node --check` passed for `build/stage16.js` and `build/final_inline.js`.

## Test setup
- Tests ran on the built HTML in the preview browser (Chromium), on the final `1.6.1` build unless noted.
- Desktop viewport 1280 x 720; mobile emulation at 844 x 390 landscape with touch, and 390 x 844 portrait with touch.
- Game state was prepared through the real save storage key `aetherfall-save-v1`, then loaded by a fresh page load. Controls were tested with real keyboard keys and real touch events.
- Boss regression checks were first done on the `1.6.0` content (before the fixes), then repeated as a smoke test on the final `1.6.1` build. The fixes touch seal runes, reset backup, a yard path and the version string only.

## 1. Existing regions and transitions
All five areas loaded with scene status 5 and no JavaScript errors: Lumen Hollow, Whisperwood, Training Yard, Sunken Ruins, Cinder Caverns.

All eight door paths were walked through the real door logic:
- village to forest, forest to village
- village to yard, yard to village
- forest to ruins, ruins to forest
- forest to caves, caves to forest

Each arrival had the correct area, spawn point and fade value that went to 0. No black screen.

Collision checks on the final build:
- Hollow Waystone: held W into the stone. Body top stopped at 410, the solid bottom edge (410).
- Training dummy: held W into the dummy post. Body top stopped at 178, the solid bottom edge (178).
- A geometry audit checked every Stage 16 solid against doors, NPCs, chests, pickups, signs, landmarks, finds and boss positions in all five areas. No solid overlaps a door or an important object. Solids only sit under their own landmark or prop.
- Solid bottom edges match the drawn art base within 0 to 3.4 px: waystone 409.1/410, menhir 135.9/136, fallen log 664.8/663, spire 268/266, arch 291.3/291, dummies 175.4/178 and 425.4/428, rack 108.6/112.

## 2. Environment and collision polish
- Audited all trees, new props and paths against house door areas (village), area doors, NPCs, chests, pickups and finds. No trees or Stage 16 props overlap a house entrance, door, NPC, chest or pickup.
- Village cottage door gaps stay clear: planters flank each door, path spurs reach the doors, and no collider or tree sits in the gap.
- No Stage 16 solid touches a boss arena or boss spawn. Gloomroot arena checks: the fallen log is outside the 205 px arena radius and the nearest Stage 16 prop (glowshroom at 880, 610) does not overlap any arena root, stump or fungus. Warden vents (330, 380), (670, 380), (340, 570), (660, 570) are clear of Stage 16 props and paths.
- Fixed: the Training Yard path strip ran under the bottom fence line. It now ends at y = 470, 17 px above the fence top (487).

## 3. Elemental chest seals
Both existing seals were tested on the final `1.6.1` build through the real interaction flow.

**Ruins chest r2 (needs Water)**
- Before the chest is discovered, the chest sprite is hidden (alpha 0.2). After the fix, the rune is also hidden (alpha 0).
- Near the chest, the chest reveals and the rune appears.
- Fire: seal resists, rune shakes red, no gold or item given, chest not opened.
- Water: chest opens once, +70 gold, `tidal_mail` added, seal marked solved, rune fades out.
- No prompt or reward after opening.
- After a page reload: gold 570, `tidal_mail` still owned, chest object absent, seal solved with no active rune.

**Caves chest c2 (needs Earth)**
- Before discovery, the rune is hidden with the chest. Near it, both appear.
- Fire: denied, no reward, chest stays closed.
- Earth: +60 gold, `cinder_edge` added, chest opens, rune removed.
- After a page reload: saved opened state contains `c2`, `cinder_edge` owned, chest absent, seal solved with no rune.

The existing base lock check and reward-once logic were not changed.

## 4. Optional discoveries
All five Stage 16 finds were collected in the running game through the real prompt (collected on the `1.6.0` content; yard was rechecked on the final `1.6.1` build):

| Area | Find | Reward seen | Flag seen |
| --- | --- | --- | --- |
| Village | Cottage Stash | +25 gold, +1 potion | `s16_village_nook` |
| Forest | Mossy Hollow Cache | +35 gold, +1 tonic | `s16_forest_nook` |
| Ruins | Drowned Offering | +45 gold, +1 potion | `s16_ruins_nook` |
| Caves | Ash-Sealed Nook | +50 gold, +1 tonic | `s16_caves_nook` |
| Yard | Whetstone Stash | +20 gold, +1 potion | `s16_yard_nook` |

- Each find was shown as hidden first, then gave its prompt within its normal 80 px discovery range.
- Calling interact again on the collected find gave 0 gold. After collection, the find sprite was destroyed and no prompt returned.
- After a reload, the collected find was not rebuilt (0 glint sprites, flag true).
- Finds did not block NPC, chest or landmark prompts.

## 5. Boss regression
**Gloomroot (Stage 14)**
- Spawns when `boss1` is not set; `glReady` true, arena glows 7, shadow active.
- States seen in play: windup, erupt, fan, sweep, recover, chase. Animations: `gloomroot-m1-prep_erupt`, `-erupt`, `-prep_fan`, `-fan`, `-prep_sweep`, `-sweep`, `-rec`, `-move`.
- Warning layer drew 65 to 113 commands during windups and attacks.
- Hit detection: wind hit on the open core dealt 24; hit while closed dealt 11. Boss contact dealt 27 damage to the player (100 to 73 HP).
- Phase 2 at HP 161/260 played `gloomroot-m2-phase` and `-move`; phase 3 at 78/260 played `gloomroot-m3-phase` and `-idle`.
- Defeat (pre-fix content): `boss1` saved, Earthheart Shard added, Rootscythe added, +100 gold, defeat messages shown.
- Final `1.6.1` smoke: boss spawns ready, attack states and animations run, warnings drawn (113 commands), open-core wind hit dealt 24.

**Ashen Warden (Stage 15)**
- Spawns when `boss2` is not set; `wdReady` true, arena has 4 vents and 6 glows, shadow active.
- States seen: windup, fan, rain, rush, recover, chase. Animations include `wd_m1_prep_rain`, `wd_m1_prep_rush`, `wd_m1_rush`, `wd_m1_fan`, `wd_m1_rec`, `wd_m1_rec_open`, `wd_m1_idle`, `wd_m1_move`.
- Warning layer drew 82 to 124 commands during windups.
- Hit detection: Water hit dealt 25 and added 22 Quench; Fire hit dealt 6 and added 0 Quench. Boss contact dealt 9 damage to the player.
- Phase 2 at HP 0.62 played `wd_m2_phase` and `wd_m2_move`; phase 3 at HP 0.30 played `wd_m3_phase` and `wd_m3_move`.
- Full Quench triggered the `quench` state: `wd_m3_stagger`, core open, gauge 100.
- Defeat: `boss2` saved, `warden_heart` added, +180 gold, messages shown.
- Final `1.6.1` smoke: boss spawns ready, attack states and animations run, warnings drawn (124 commands), Water hit dealt 20 and added 16 Quench.

Boss balance, phases, attack rules and animations were not changed.

## 6. Save system and reset
- Loaded saves with Stage 16 keys and saves without them (Stage 15 style). Both loaded with gold, flags, quest state and opened chests intact, and Stage 16 objects were rebuilt.
- Progress across areas, chest rewards, find rewards, boss defeat and quest state persisted through page reloads (`opened: {c2: 1}`, `s16_yard_nook`, quest `flicker` done, `boss1`/`boss2` saved).
- Reset flow tested through the real inventory button and dialog:
  - Before reset: gold 777, area caves, flags including `boss1`, `boss2`, `s16_caves_nook`, opened `r2` and `c2`, two quests.
  - After reset: new game in village, gold 0, only `intro` flag, no opened chests or quests.
  - Backup key `aetherfall-save-v1-backup` held the full previous save (gold 777, caves, flags, opened chests, quests).
- Fixed: a second reset used to overwrite the backup with the new game's save. Now an existing backup is never overwritten; after playing the new game to 12 gold and resetting again, the backup still held the 777 gold caves save.
- The save format and key names are unchanged.

## 7. Mobile, controls and performance
Tested with Chromium mobile emulation and real touch events:
- Landscape 844 x 390, touch on: game logical size 779 x 360, canvas fills the viewport, all five action buttons are inside the canvas (attack 719,298 r34; dodge 643,318 r26; special 719,228 r26; element 643,254 r26; use 569,290 r26).
- Touch attack tapped at the attack button fired an attack (`comboAt` updated, cooldown set).
- Touch joystick drag moved the player (x 409 to 460).
- Inventory opened from keyboard in landscape: card fits the screen (42, 12, 760 x 366), Reset button visible (53, 337, 132 x 32), close button 32 x 32, grid has `overflow-y: auto`.
- Portrait 390 x 844, touch on: stage gets the `rot` class (rotate-device prompt). No errors.
- No new DOM screens, HUD or touch-control changes were added by Stage 16.1.

Performance on the final build, headless software rendering in the preview VM, 2.6 s sample, enemies active:

| Area | FPS | Scene children | Tweens | Enemies |
| --- | --- | --- | --- | --- |
| Village | 29.7 | 449 | 37 | 0 |
| Forest | 19.3 | 524 | 22 | 5 |
| Ruins | 17.8 | 283 | 19 | 5 |
| Caves | 16.9 | 311 | 18 | 5 |
| Yard (wave 2) | 18.3 | 290 | 4 | 9 |
| Yard combat, later sample | 18.5 | 296 | 3 | 9 |

Limitation: these numbers come from headless software rendering. They are not real phone FPS.

## 8. Code quality
- Inspected Stage 14, 15 and 16 loading order: base, upgrade, Stage 14, Stage 15, then Stage 16. Stage 16 wraps existing functions once and keeps the `__aetherfallStage16` guard.
- No duplicate event listeners or duplicate update passes were added. The new hidden-rune check loops over the small seal list only (2 entries) once per frame. Warning drawing still clears its own graphics layer each frame.
- No syntax errors; runtime tests showed no JavaScript errors. Only the browser favicon request failed earlier.

## Bugs found and fixed
1. **Hidden chest seal runes were visible from afar.** Sealed chests r2 and c2 are hidden until the player is within 80 px, but their Stage 16 runes showed at full alpha from the start. Now a hidden chest's rune starts invisible and appears when the chest is revealed. Verified on both r2 and c2.
2. **A second reset overwrote the reset backup.** Resetting a new game replaced the previous backup. Now an existing backup is kept, and the dialog text says so. Verified with two resets in a row.
3. **Yard path ran under the bottom fence.** The centre path strip now ends above the fence line. Verified: path spans y 20 to 470, fence top 487.

## Still needs manual gameplay testing
- A real phone or tablet: touch feel, joystick precision, text size, speaker/zoom, rotating the device while playing, and real FPS in combat.
- Long play sessions to check memory and save growth, and a full playthrough from a new save through both bosses, all quests and all transitions without using prepared saves.
- Boss fights with normal player attacks rather than test calls, to confirm balance, dodge timing and telegraph readability on a real screen.
- Browser storage behaviour on iOS/Android Chrome, including the backup key after browser storage cleanup.

## Preservation confirmation
- Maps: the same five areas and their layouts.
- Quests, NPCs, story and dialogue: unchanged.
- Bosses: Gloomroot and Ashen Warden logic and stats unchanged.
- Save data: same keys and format; Stage 16 backup feature kept and made safer.
- Visual identity, Phaser 3.80.1 and existing architecture: kept.
