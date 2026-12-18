# Aetherfall Stage 16 - Change Report

## Summary
Stage 16 adds a regional world polish layer. It does not add regions, maps or bosses. It keeps all Stage 14 and Stage 15 content and logic in place. Existing quests, NPCs, enemies, items, saves and boss fights are not removed.

Version string: `AetherfallFlow.version = '1.6'`.

## Files changed
- `build/stage16.js` (new): all Stage 16 art, area polish, puzzle foundation, monster polish and reset backup.
- `build/patch.py`: injects `stage16.js` after the Stage 15 script.
- `Aetherfall.html`: rebuilt deliverable (5 inline scripts, 558612 characters after build).
- `STAGE16_CHANGE_REPORT.md` (new)
- `STAGE16_TESTING_REPORT.md` (new)

Base, Stage 14 and Stage 15 source files were not edited. Stage 16 hooks the existing `Game` prototype and replaces only the needed functions.

## Village polish
- Three new cottage textures (`s16_house_0..2`) replace the old house art. Size stays 96 x 78, so the existing house colliders still fit.
- Cottages show plaster walls, timber frames, shingle roofs, chimneys, shuttered windows with flower boxes, porches, plank doors, wall lanterns, plaques and ivy.
- Path spurs connect to cottage doors. Benches and planters sit beside paths and do not block doors.
- Planters, lit window glows, fence pieces and gateposts at area exits were added.
- The Hollow Waystone landmark stands at (744, 405). It has collision and a readable prompt.

## Exploration polish
- Ground paths use new per-area path textures with edges and wear: village soil, forest track, ruins flagstone, cave ash and yard packed dirt.
- Shrines in all areas use a new shrine texture, stone dais, animated rune ring and soft rising motes.
- Area exits have lit gateposts and threshold strips. Colors follow the area.
- New landmarks with prompts and collision:
  - Hollow Waystone - Lumen Hollow.
  - Elder Rootstone - Whisperwood.
  - Fallen log - Whisperwood.
  - Tide Observers' Spire - Sunken Ruins.
  - Emberglass Arch - Cinder Caverns.
  - Training post - Training Yard.
- Added cave crystals, ruins braziers and pools, forest glowshrooms and moss lamps, and a warm glow on the Cold Forge anvil.
- The Training Yard has a visual fence line, four training dummies and a weapon rack. Dummies and the rack have solid collision.
- New objects clear nearby small decor, so they do not cover old pickups, enemies or paths.
- Hidden optional finds: each area has one. Each gives gold and a consumable one time. Progress is stored in `G.flags` with `s16_` keys. No save schema change.

| Area | Find | Reward |
| --- | --- | --- |
| Village | Cottage Stash | 25 gold, 1 potion |
| Forest | Mossy Hollow Cache | 35 gold, 1 tonic |
| Ruins | Drowned Offering | 45 gold, 1 potion |
| Caves | Ash-Sealed Nook | 50 gold, 1 tonic |
| Yard | Whetstone Stash | 20 gold, 1 potion |

## Shrine and puzzle foundation
- `window.AetherfallPuzzles` is a reusable API: `register`, `get`, `createRune`, `attempt`, `deny`, `solve`, `clear`.
- Existing locked chests (`chest_r2`, `chest_c2`) are registered with their original elements and rewards:
  - Ruins r2 needs Water.
  - Caves c2 needs Earth.
- A matching element opens the chest through the original code. A wrong element shows a seal-resists message and keeps the seal.
- No new unfinished shrine or puzzle location was added.

## Monster polish
- Bosses are excluded from visual motion and telegraph changes. Boss animation, phases and balance stay in Stage 14 and Stage 15.
- Slimes, spitters, dashers and brutes get smooth species motion for idle, move, windup, attack and hurt states.
- Each non-boss enemy has a ground shadow that follows it and is removed on death.
- Moving enemies leave light footstep dust or spark particles.
- Non-boss attack telegraphs draw on one shared graphics layer:
  - Ranged attacks show a progress line.
  - Brute slams show a growing circle with a progress ring.
  - Melee attacks show a danger cone in the aim direction.
- Enemy balance and damage numbers were not changed.

## Technical
- New art is drawn once into Phaser canvas textures and cached for later scene loads.
- Reset override: "Reset game (keep backup)" copies the current save to `localStorage` key `aetherfall-save-v1-backup`, removes the active save, then reloads to a new game. The previous save is kept.
- Stage 16 does not add DOM screens or change control layout. Mobile layout and landscape controls stay as before.
- Stage 16 exposes `window.AetherfallStage16` for checks. `AetherfallFlow.state` now includes `stage16` details.

## Issues found and fixed during Stage 16 work
- A Phaser physics group was used for static solid bodies and failed on scene create. It was changed to a plain group with static bodies and colliders.
- Landmark prompts read a missing label field. Fixed.
- Melee warning circles were larger than the real hit area. Changed to aim-direction cones.
- Thin solid bodies let the player pass through during a slow frame. Solid body heights were increased to 22 to 30 px and collision was retested.
