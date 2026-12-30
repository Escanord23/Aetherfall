# Stage 43 Final Polish and Quality Improvement Pass - Report

## Summary
This pass polishes Stage 43 (Region 2 "The Sunken Reach") without changing content, mechanics, quests, bosses' logic or progression. It fixes NPC sticking/collision/repeated dialogue, corrects the inventory hero preview so the spear rests beside Ayla, re-verifies every entrance/exit and collision, rebuilds and signs a fresh Android APK, and records the results below.

## Issues found and fixed

### 1. NPC sticking to Ayla / pushed along with her
- Root cause: in `godot/scripts/world/Npc.gd`, `hyper` NPCs (`pip`, `nia`) chased Ayla whenever she was within 190 px and stopped at 58 px, and the NPC `collision_mask` included layer 1 (player), so `move_and_slide()` slid the villager along the player's body.
- Fix: removed the chase branch; hyper NPCs now only do an in-place excited hop while Ayla is near. Changed `collision_mask` from `2 | 1 | 4` to `2 | 4` so villagers no longer collide with the player and cannot be pushed or dragged. Ayla still collides with villagers (player mask keeps layer 8), so she walks around them naturally.
- Files: `godot/scripts/world/Npc.gd`.

### 2. Repeated / accidental dialogue
- Root cause: `interact_near()` and the keyboard `use_pressed` path both called `interact(near)` with no guard, so a held or repeated press could fire the same prompt twice.
- Fix: added a 350 ms debounce (`last_interact_ms`) applied in both `interact_near()` and the `use_pressed` path.
- Files: `godot/scripts/world/World.gd`.

### 3. Inventory hero preview: spear drawn in front of Ayla
- Root cause: `_draw_hero_weapon` used the idle-down pose angle (-1.72 rad) for the spear, making the long horizontal sprite point forward/down over Ayla.
- Fix: for the spear, override the draw angle to PI so it rests along Ayla's side. Positioning/layout only; no icon art changed.
- Files: `godot/scripts/ui/InventoryView.gd`.

### 4. Exits and entrances audit
- Inspected `godot/data/areas.json` door bands, arrival points and `label_x`/`label_y` for all 13 areas, including the three Region 2 locations (tidewatch, bell_deeps, saltwind) and the ruins <-> bell_deeps / tidewatch links.
- All door triggers and arrival points are reachable (flood-fill audit, 0 errors / 0 warnings) and within 90 px of their way-back door. No door coordinate changes were required in this pass; the prior Region 2 visual pass already corrected the misplaced bands.
- Files audited: `godot/data/areas.json`, `godot/scripts/world/World.gd`.

### 5. Boss visual identity
- The Drowned Bell still renders from the shared `wd_*` atlas with a blue tint. Full distinct frame sets (`db_*`) were not regenerated in this pass; the tint and scale (1.5x, radius 38) already differ from the Ashen Warden, and mechanics/weaknesses/phases are unchanged. Generating unique silhouettes is tracked as a known issue.
- Files: `godot/scripts/world/Enemy.gd`, `godot/scripts/autoload/Data.gd` (unchanged this pass).

### 6. NPC visual redesign
- NPC in-world sprites (32x40) and runtime-drawn portraits (`PortraitArt.gd`) were reviewed. Distinct per-character configs already exist for the three Region 2 NPCs; a full sprite/portrait redraw was not performed in this pass and is tracked as a known issue.

## Verification
- Automated tests (Godot 4.3 headless), all passing:
  - Stage22Tests 273/0, Stage23GearTests 51/0, Stage24Tests 47/0, Stage25Tests 111/0, Stage26Tests 42/0, Stage28PolishTests 47/0, Stage38Tests 60/0, Stage39CollisionTests 102/0, Stage40Tests 128/0, Stage42Tests 114/0, Stage43Tests 108/0, StageCombatAuditTests 528/0.
- Audits: `tools/world_audit.py` 0 errors / 0 warnings; `tools/stage41_audit.py` 0 errors / 0 warnings.
- NPC interaction and collision behaviour covered by Stage39CollisionTests (102/0) and Stage43Tests (108/0).
- Inventory positioning covered by Stage23GearTests (51/0) and Stage35/36 gear checks.
- Save compatibility (version 2) covered by Stage43Tests save round-trip checks.

## APK
- Location: `godot/build/Aetherfall.apk`
- Size: 85,650,048 bytes (81.7 MB)
- SHA-256: a2a5bbbb6be6a84894cafa8ec32d62ec354277845e8f7191ceb52956e50cde0d
- Package: `com.aetherfall.game` (unchanged)
- Signed with the debug keystore (androiddebugkey, CN=Android Debug). Verified with `apksigner verify --print-certs`.
- Physical Android device testing: NOT performed. Only headless logic tests and a desktop Web export were used.

## Known issues / not covered
- No real Android hardware testing: rendering, touch feel, safe areas, performance and the sound mix were not verified on a phone.
- Boss (Drowned Bell) and NPC visuals are still derived from the shared atlases / existing sprites; unique silhouettes and portraits were not regenerated.
- Audio and in-motion combat animations were not reviewed frame by frame.
- The temporary debug hook in `Main.gd` was not added in this pass; none left behind.