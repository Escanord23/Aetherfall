# Aetherfall Stage 16 - Testing Report

## Test setup
- Tests ran on the built `Aetherfall.html` in the preview browser (Chromium) at desktop viewport.
- Headless software rendering was used. Absolute FPS in this environment is low for both Stage 15 and Stage 16. See Performance.
- Game state was controlled through the running scene and save functions. All 5 areas were restarted and exercised on the final build.
- `node --check` passed for `build/stage16.js` and `build/final_inline.js`.
- Build command `python3 build/patch.py` passed: `patches applied: 23 chars: 558612 inline scripts: 5`.

## Area load
All areas reached active status 5 with no JavaScript exceptions: village, forest, ruins, caves, yard.

## Village
- House textures are `s16_house_0..2`. Gateposts (4), path tiles (8), planters, benches and solid (1) exist.
- No object blocks a cottage door. Path spurs reach the doors.
- Shrine restores HP and saves the new position (`village`, `[400, 306]`).
- Hollow Waystone prompt opens. Hidden find shows prompt, gives 25 gold and 1 potion, and sets `s16_village_nook`.
- Waystone collision: player held W into the stone. Body stopped at the solid bottom edge (body top 410, solid bottom 410). Pass.

## Forest
- Elder Rootstone prompt opens. Fallen log, glowshrooms, moss lamps and paths exist.
- Hidden find gives 35 gold and sets `s16_forest_nook`.
- Enemy checks: slime, spitter and dasher show species scale and rotation changes, ground shadows are active, and footstep particles run.
- Telegraph check: in windup, the warning layer has geometry commands (35 commands drawn).
- Tree and path checks: no decorative trees sit in the path corridors.
- Gloomroot (Stage 14): boss exists, `glReady` true, arena objects present, shadow active. Animations moved from `gloomroot-m1-move` to `gloomroot-m1-sweep`. Setting HP to 160 triggered phase 2 (`gloomroot-m2-phase`). No errors.

## Ruins
- Tide Observers' Spire prompt opens. Pools and blue braziers exist. Flagstone path renders.
- Rune-sealed chest r2: seal is registered for Water with a rune.
  - Wrong element (Fire): chest does not open, rune stays active, gold unchanged.
  - Correct element (Water): chest opens once, gold +70, `tidal_mail` added, seal marked solved, rune removed after the animation.
- Hidden find gives 45 gold and sets `s16_ruins_nook`.
- Spire collision: held W into the spire. Body stopped at solid bottom edge (body top 266, solid bottom 266). Pass.

## Caves
- Emberglass Arch prompt opens. Cave crystals, gateposts and path exist.
- Cracked chest c2: seal is registered for Earth with a rune.
  - Wrong element (Fire): chest does not open.
  - Correct element (Earth): chest opens once, gold +60, `cinder_edge` added.
- Hidden find gives 50 gold and sets `s16_caves_nook`.
- Arch collision: held W into the arch. Body stopped at solid bottom edge (body top 291, solid bottom 291). Pass.
- Ashen Warden (Stage 15): boss exists, `wdReady` true, arena floor and 4 vents exist. Animations moved from `wd_m1_move` to `wd_m1_slam`. Water hit built quench 16 and removed 20 HP. Setting HP to 300 plus a Water hit triggered phase 2 (`wd_m2_phase`), and quench reset to 0. No errors.
- Travel forest to caves: `travel` moved the scene to caves. Fade alpha ended at 0, status 5, boss animation `wd_m1_idle`. No black screen.

## Training Yard
- Wave starts (wave 1, 4 enemies). Path tiles 2, fence pieces 20, dummies 4, rack 1, solids 5.
- Dummy and rack bodies are 20 x 22 and 34 x 22.
- Dummy collision: held W into the post. Body stopped at solid bottom edge (178 / 178). Pass.
- Rack collision: held W into the rack. Body stopped at solid bottom edge (112 / 112). Pass.
- Hidden find gives 20 gold and sets `s16_yard_nook`.

## Hidden find persistence
- All five finds were collected once. Each set its `s16_*` flag and called `commit()`, so the flag enters the save.
- On area reload, finds with the flag are not rebuilt.

## Save compatibility and reset
- Legacy save compatibility: loaded a Stage-15-style save with no Stage 16 keys. It loaded in forest with gold 321, potions 2, flags, quest state and opened chests intact. Stage 16 added its objects and POIs. No save schema change was needed.
- New-game reset:
  - Before reset: gold 777, area caves, flags `testMarker` and `s16_test`.
  - Used BAG, Reset progress, "Reset game (keep backup)".
  - After reload: new game in village, gold 0, flags only `intro`.
  - Backup key `aetherfall-save-v1-backup` held the old save with gold 777, area caves and the extra test flags. Pass.

## Performance and mobile
- Measured with the same headless preview environment and method, 2.3 s per area:

| Build | Area | FPS | Scene children | Active tweens |
| --- | --- | --- | --- | --- |
| Stage 15 baseline | Village | 19 | 405 | 23 |
| Stage 16 | Village | 17 | 435 | 37 |
| Stage 15 baseline | Forest | 20 | 475 | 4 |
| Stage 16 | Forest | 18 | 511 | 21 |

- Stage 16 added about 30 to 36 scene objects in these areas. In this headless run, both builds were slow, and Stage 16 was about 2 FPS lower.
- Mobile layout: Stage 16 adds no DOM screens and does not change the HUD, touch controls or landscape layout. A resize event raised no errors.
- Limitation: no physical phone or tablet was available. Real-device FPS and touch play were not measured.

## Issues and limits not fully resolved
- Collision was verified at the preview frame rate with the taller solid bodies. Very low frame rates (well below the tested rate) were not retested; the earlier tunneling case at 14 to 16 px bodies did not occur in the retest.
- The backup save is stored in browser storage. There is no new in-game restore button; the task asked to keep the previous save on reset, and that backup is verified.
- Boss balance and non-boss enemy balance were left unchanged.

## Console
Final test run showed no JavaScript errors. Only `favicon.ico` returned 404. Earlier 404 entries were from a temporary baseline test file that was removed.
