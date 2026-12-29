# Stage 43 Visual Pass - Region 2 (Tidewatch Landing, Bell Deeps, Saltwind Shallows)

Date: 2026-12-29
Build checked: Godot 4.3 Web debug export of the current project, served over the chat
preview server and viewed in a 1280x720 browser (the same logical 640x360 view, scenes,
scripts and textures as the Android build). A temporary query-string debug hook in
`Main.gd` loaded areas and positions in the browser. It was removed again; no debug code
is in the project.

Screenshots are in `screenshots/visual_stage43/`. Files without `_fixed`/`final` show the
state before the fixes; `*_fixed*`, `*_final*` and `transition_*` show the final state.

## What was checked

| Area | Views |
| --- | --- |
| Tidewatch Landing | whole-area overview, ruins door, hub centre, ferry dock, bunkhouse, beacon/chest, Saltwind door, arrival from Saltwind, arrival from ruins |
| Bell Deeps | whole-area overview, top door and arrival, cistern pool, marked crate and cistern chest corner, mini-boss and boss arena with both enemies present |
| Saltwind Shallows | whole-area overview, west door and arrival, tide pool/rock, marked crate, locked vault chest, hidden pearl cave glint |
| Doors and transitions | walked through tidewatch -> ruins, Bell Deeps -> ruins and Saltwind -> Tidewatch with the keyboard in the browser; checked every new arrival point and door label |

## What looked wrong and was fixed

1. **A random tree stood on the Saltwind road.**
   The trunk and collider sat on the horizontal path and blocked the only route.
   Fix (`World.gd`): Region 2 tree placement now rejects positions on or near paths and
   around the dock, bunkhouse and vault, and retries up to 40 times so the tree count is
   kept. Saltwind's tree count went from 2 to 4 so the shore still has trees after the
   road is cleared; the overview shows four trees off the road (`sw_overview_fixed3.png`).
2. **Tidewatch's south path and points of interest did not connect.**
   The path branch ended in empty ground at y=570 while the Saltwind door (990,520),
   chest and beacon were off-path. The bunkhouse prompt sat on a bench, and the ferry dock
   prompt floated beside Fen with no dock.
   Fix (`areas.json`, `World.gd`): the south branch now turns east along y=520 to the
   Saltwind door; a bunkhouse house with solid walls, doorway and a lit window after
   Tidewatch Rising stands at (560,520) with its prompt at the front door (560,562); the
   bench moved to the salvage camp at (450,470); the ferry dock prompt is now at the north
   path end (480,150) with two dock lamps and a barrel, and Dockmaster Fen stands beside
   it at (540,178) (`tw_overview_fixed3.png`, `tw_dock_fixed.png`, `tw_bunk_fixed.png`).
3. **Bell Deeps rocks sat on the bottom path, and the cistern prompt had no water.**
   The two rocks at (320,620) and (680,620) blocked the horizontal path; the cistern prompt
   floated on bare floor on the corridor centre line.
   Fix (`areas.json`, `World.gd`): rocks moved to (320,565) and (680,565), flanking the
   boss arena; a cistern pool (`s16_pool` with a cool glow) sits at (400,468) beside the
   path and the cistern prompt moved to (400,486) (`bd_overview_fixed.png`,
   `bd_cistern_fixed.png`).
4. **The Bell Deeps door and arrival were hidden by the HUD.**
   The top door at y=8 drew its band and label under the HUD bar; with the Drowned Bell
   boss bar on screen, the old spawn at (500,80) stood behind the boss title and bar.
   Fix (`areas.json`): door moved to y=50 with its label at `label_y` 58 (in the gap
   between the top HUD bar and the boss title); spawn and the ruins-side arrival point
   moved to (500,140), below the boss bar. `label_x` support was added to door labels in
   `World.gd`. Ayla now stands clear below the boss bar on arrival (`bd_arrive_final.png`).
5. **Door labels sat under touch controls or off the screen edge.**
   Tidewatch's "Saltwind Shallows" label was behind SPEC/ATK; Saltwind's "Tidewatch
   Landing" label was behind the joystick; ruins' label was under ELEM.
   Fix (`areas.json`, `World.gd`): added `label_x`; tidewatch -> saltwind label at
   (930,404); saltwind -> tidewatch label at `label_y` 404; ruins -> tidewatch label at
   (880,290) (`tw_saltwind_door_fixed.png`, `sw_door_fixed.png`, `sw_arrive_final.png`).
6. **New arrival points landed Ayla under the touch buttons.**
   Fix (`areas.json`): arrivals moved to visible spots: Tidewatch from Saltwind (900,520,
   between JUMP/SPEC and ATK), Saltwind from Tidewatch (20,440, above-left of the
   joystick), Ruins from Tidewatch (900,380), Ruins from Bell Deeps (500,590), Bell Deeps
   from Ruins (500,140). Every arrival is within 90 px of its way-back door, so
   `tools/world_audit.py` keeps 0 warnings.
7. **Saltwind's tide pool prompt pointed at a bare rock, and the locked vault looked like a crate.**
   Fix (`World.gd`): added a shallow pool (`s16_pool`) under the north rock at (520,216)
   with a light glow; added a faint blue rune glow at the locked vault chest (780,112)
   (`sw_vault_fixed.png`, `sw_overview_fixed3.png`).

## What was not changed (seen, judged acceptable)

- The translucent touch buttons occupy the lower right of every scene; the tw1 chest
  (880,560) sits in the gap between SPEC and ATK/DODGE and is still visible. The door band
  for the right-edge Saltwind door sits behind the buttons, but its label and trigger are
  clear above them.
- On entering Bell Deeps the "Bell Deeps" area banner overlaps the boss title for about
  2.2 s before the banner fades; the boss title and bar stay readable (`bd_arrive_final.png`).
- The boss arena has no walled boundary; the pillars, rocks and water pool frame it in
  the open floor. Both the Tidebound Sentinel (top) and The Drowned Bell (bottom) render
  with their HUD as before (`bd_sentinel_fixed.png`, `bd_bossarena_fixed.png`).
- The marker glint at the hidden pearl cave is only shown when Ayla comes near, as
  designed.

## Checks after the fixes

- Stage 43: 108/0; Stage 22: 273/0; Stage 23 gear: 51/0; Stage 24: 47/0; Stage 25: 111/0;
  Stage 26: 42/0; Stage 28: 47/0; Stage 38: 60/0; Stage 39 collision: 102/0;
  Stage 40: 128/0; Stage 42: 114/0; Stage 27 combat audit: 528/0.
- `tools/world_audit.py`: 0 errors, 0 warnings.
- `tools/stage41_audit.py`: 0 errors, 0 warnings.
- Web debug export loads all three areas and every arrival view without script errors.
- Fresh signed Android debug APK rebuilt after the fixes.

## Not covered

- Real Android hardware: rendering, touch feel, safe areas and performance were not
  checked on a phone; only a desktop browser at 1280x720 was used.
- Animations and combat in motion, and audio, were not reviewed; the screenshots are still
  frames.
