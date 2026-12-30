# Stage 43 Visual QA Report

## Scope
Visual QA for the Stage 43 final polish pass: Region 2 areas (Tidewatch Landing, Bell Deeps, Saltwind Shallows), NPC proximity/collision/dialogue, inventory hero preview, boss presentation, and every entrance/exit.

## Method
- Code and data inspection of `godot/data/areas.json`, `godot/scripts/world/World.gd`, `godot/scripts/world/Npc.gd`, `godot/scripts/ui/InventoryView.gd`, `godot/scripts/world/Enemy.gd`, `godot/scripts/ui/PortraitArt.gd`.
- Automated headless verification: all Stage tests (22, 23, 24, 25, 26, 28, 38, 39, 40, 42, 43, combat audit) plus `world_audit.py` and `stage41_audit.py`.
- No on-device or full browser screenshot pass was performed in this pass; visual claims are limited to code/data review plus the prior Region 2 visual pass screenshots in `screenshots/visual_stage43/`.

## Findings

### NPC collision and proximity
- Before: hyper NPCs chased Ayla within 190 px and slid along her body because their mask included the player layer.
- After: villagers hold position, only an in-place excited hop when Ayla is near, and no longer collide with the player layer. Ayla still collides with them and slides around. Verified by Stage39CollisionTests (102/0).

### Repeated / accidental dialogue
- Before: held/repeated USE could fire the same prompt twice.
- After: 350 ms debounce in `interact_near()` and the `use_pressed` path. Verified by Stage43Tests (108/0) and Stage38Tests (60/0).

### Inventory hero preview
- Before: spear drawn with the idle-down pose angle, pointing forward/down over Ayla.
- After: spear drawn at PI, resting along Ayla's side. Layout only; icons unchanged. Verified by Stage23GearTests (51/0).

### Exits and entrances
- All 13 areas' door bands, arrival points and labels reviewed. Flood-fill audit confirms every door trigger and POI reachable from its spawn; 0 errors / 0 warnings. Arrival points sit within 90 px of their way-back door.
- No coordinate edits required in this pass.

### Boss presentation
- The Drowned Bell still uses the shared `wd_*` atlas with a blue tint and 1.5x scale. Distinct silhouette art was not regenerated; flagged as a known issue. Mechanics, weaknesses and phases unchanged and verified by Stage43Tests (108/0).

### NPC visuals
- Sprites and portraits reviewed; per-character configs exist for the three Region 2 NPCs. Full redraw not performed; flagged as a known issue.

## Tests run
Stage22 273/0, Stage23Gear 51/0, Stage24 47/0, Stage25 111/0, Stage26 42/0, Stage28 47/0, Stage38 60/0, Stage39Collision 102/0, Stage40 128/0, Stage42 114/0, Stage43 108/0, StageCombatAudit 528/0. Audits: world_audit 0/0, stage41_audit 0/0.

## Known issues
- No on-device Android testing; no fresh screenshot pass in this pass. Touch feel, safe areas, performance and the audio mix were not verified on hardware.
- Boss and NPC unique visual identities were not fully regenerated (shared atlases / existing sprites remain).
- In-motion combat animations and audio were not reviewed frame by frame.