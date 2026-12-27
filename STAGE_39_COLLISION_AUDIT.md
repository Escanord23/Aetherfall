# Stage 39 — Collision and World Navigation Audit

## Status

- Code changes: done.
- Automated tests: pass (see the test table below).
- Signed Android APK: rebuilt and verified with `apksigner`.
- Android gameplay on a real device: **not checked**. No Android device and no
  emulator can run here. Per the Stage 39 rule, the stage is **not marked
  complete** until this check is done on a device.

## How collision works now

| Part | Layer / mask | Shape | Rule |
| --- | --- | --- | --- |
| World statics (`World.statics`) | layer 2, mask 0 | `RectangleShape2D` or `CircleShape2D` | One body per solid object, built with the area and cleared on reload. |
| Ayla (`Player.gd`) | layer 1, mask 2 + 4 | rectangle 14x12 at `(0, 9)` | `move_and_slide()`; position clamped to `play_bounds` (x ±8, top +10, bottom −6). |
| Enemies (`Enemy.gd`) | layer 4, mask 2 | circle at the feet | `move_and_slide()`; **new:** position clamped to `play_bounds` by radius + 2. |
| NPCs (`Npc.gd`) | layer 8, mask 2 | circle r6 at `(0, 12)` | `move_and_slide()`; **new:** position clamped to `play_bounds` (20 px sides, 30 px top and bottom). |

`World.solids` keeps one record for every static collider (`shape`, `pos`,
`kind`, size or radius). The records drive:

- spawn checks for random enemies (`spawn_enemy` moves a spawn point that lands
  inside a solid, at least 40 px from the requested point),
- the automated flood-fill walkability audit,
- the Stage 39 tests.

Solid shapes follow the visible base of each sprite. Circles are used for
trunks, rocks, lamps, wells, barrels, baskets, braziers, plants and water.
Rectangles are used for walls, houses, furniture, counters, crates, fences,
logs and menhirs. Colliders are invisible, so no art changed.

## Defects fixed

| # | Area | Defect before | Fix |
| --- | --- | --- | --- |
| 1 | Village | The pond (`af_pond`, 150x92) had no collider; Ayla could walk on the water. | Three overlapping circles (r33) fill the oval water surface (about 124x66) at (611,412), (640,412), (669,412); the bank stays walkable. |
| 2 | Village | The market stall (`af_stall`) had no collider. | Rectangle 72x26 at the counter base. |
| 3 | Village | The four lamp posts (`af_lamp`) had no collider. | Circle r5 at the post foot. |
| 4 | Village | Market clutter (2 barrels, 1 crate, 2 baskets) drawn in the village dressing had no colliders. | Barrel and basket circles (r8, r7), crate rectangle 22x16. |
| 5 | Village | The Aether Well collider was a 36x20 rectangle below the stone (66,282) and did not match the round well. | Circle r18 at (62,264), aligned with the stone; the wish prompt is still reachable from below. |
| 6 | Village | House collider was 66x25 at y+22 inside a 96x78 house: 15 px of wall at each side was open, and the door step gave only about a 2.5 px reachable band. | Rectangle 78x28 at y+24, aligned with the lower walls; the roof band above it stays free to walk behind; door steps are fully reachable. |
| 7 | All outdoor areas | Tree trunk collider was a 14x10 rectangle at y+15, wider than the trunk. | Circle r7 at (x, y+16) on the trunk base. The canopy stays free, so Ayla walks behind trees. Tree placement is unchanged (same 3 village, 26 forest and 3 yard trees as before). |
| 8 | Forest | The fallen log (`s16_fallenlog`, 84x34) had no collider. | Rectangle 76x20 at (770,657). |
| 9 | Ruins | Both still pools (`s16_pool` at 740,125 and 290,555) had no collider; Ayla could walk on deep water. | Two circles r11 per pool (four in total), inside the pool rim. |
| 10 | Ruins | The blue brazier (`s16_brazier`, 560,96) had no collider. | Circle r9. |
| 11 | Caves | Rocks used a 24x16 rectangle at y+10; it hung 4 px below the 32x28 rock. | Circle r12 at y+2, inside the rock base. |
| 12 | Caves | Lava pools (random `lava` deco, 48x24) had no collider; Ayla could stand in lava. | Two circles r10 per pool. A lava sprite that would overlap another solid is skipped, not kept. |
| 13 | Yard | The fence at the north gate (400,60) had no collider. | Rectangle 64x10 at (400,62); both fence ends stay walkable, so the gate remains reachable around the fence. |
| 14 | Yard | The three training dummies had no colliders. | Rectangle 16x12 at each dummy foot. |
| 15 | Yard | The weapon rack (350,300) had no collider. | Rectangle 30x14. |
| 16 | Yard | The bell used a loose 12x12 box at (470,104). | Circle r6 at the bell post. |
| 17 | Maren's cottage | The moss lamp prop (`s16_mosslamp`, 490,152) had no collider. | Circle r6 at its base. |
| 18 | All areas | No prop shape table; colliders were rectangles even for round objects. | New `World.PROP_SOLID` table: circles for rocks, braziers, barrels, baskets, ferns, flower pots and the moss lamp; rectangles for pillars, crates, shelves, beds, tables, chairs, counters, wardrobes and other box-shaped furniture. |
| 19 | All areas | Enemy spawns could land inside a solid; nothing kept enemies inside the area after knockback, lunges or dashes. | Spawn check against `solids` (radius 8, relocated at least 40 px away from the requested point); `Enemy.step()` clamps to `play_bounds` after `move_and_slide()`. |
| 20 | All areas | Villagers stopped colliding with walls, but nothing kept them inside the area bounds. | `Npc.step()` clamps to `play_bounds` after `move_and_slide()`. |

Closed doors are gated entrances (flag check in `check_world`): the ruins Veil
Gate arch (`veilgate_open`), the forest gates to the ruins and caves (`boss1`),
and the Veil Gate stair to the temple (`boss3`). A closed gate blocks travel and
shows its message; an open gate travels. Interior exit doorways and the temple
arch are open.

## Every area inspected

| Area | Size | Solids found after the fix | Walkable areas checked | Result |
| --- | --- | --- | --- | --- |
| Lumen Hollow (`village`) | 800x520 | 3 house walls, 3 water circles (pond), well, stall, 2 garden beds, 4 lamps, barrels/crate/baskets, 3 trunks, 2 house door zones | Paths, well green, market counter front, garden edges, pond bank, house door steps, Whisperwood gate, Yard gate, back of each house | All doors and POIs reachable by flood fill; walls, water, props block; doors enter. |
| Whisperwood (`forest`) | 1280x720 | 26 trunks, fallen log | Paths to village, ruins and caves, shrine square, grove | All doors and POIs reachable; log blocks; trunks block on all sides; gates closed/open work. |
| Sunken Ruins (`ruins`) | 1000x640 | 7 pillars, 2 pools (4 water circles), brazier | Central path, pillar gaps, pool banks, arch to the Veil Gate | All doors and POIs reachable; pools block; closed arch denies, open arch travels. |
| Cinder Caverns (`caves`) | 1000x640 | 6 rocks, lava pools | Entrance from the forest, boss floor, rock gaps | All doors and POIs reachable; rocks and lava block; boss does not spawn in a solid. |
| Training Yard (`yard`) | 800x520 | Fence, 3 dummies, bell, weapon rack, 3 trunks | Gate gap at both fence ends, arena floor | All doors and POIs reachable; fence blocks straight path, passable around ends. |
| Tobin's Trading Post (`tobin_shop`) | 640x360 | 4 walls + 13 furniture pieces | Doorway, shop front, ledger desk, rug, counter aisles | Exit doorway works; all walls block; shop POIs reachable. |
| The Lantern Rest (`lantern_rest`) | 640x360 | 4 walls + 20 furniture pieces | Doorway, hearth front, table aisles, bed area | Exit doorway works; walls block; inn POI reachable. |
| Elder Maren's Cottage (`maren_cottage`) | 640x360 | 4 walls + 16 furniture pieces | Doorway, hearth front, desk, table and bed aisles | Exit doorway works; walls block in all layouts; POIs reachable. |
| The Veil Gate (`veilgate`) | 1000x640 | 4 menhirs, 2 gateposts, 2 braziers | Stair path, boss floor, gap between the gate posts | All doors and POIs reachable; stair gate closed/open works. |
| Skyward Temple (`temple`) | 800x520 | 4 walls, 4 pillars, 2 braziers; dais, rune ring and 4 emblem sigils stay walkable | Arch entrance, path around the dais, altar front, four emblem sigils | Arch works with `boss3`; walls and pillars block; altar and sigils reachable. |

Notes:

- The temple dais (`s16_dais`), rune ring (`s16_rune_ring`) and emblem cores
  (`emb_core_*`) are flat floor art or emblems. They stay walkable as an
  accessible platform; nothing is placed on top of them.
- There are no bridges, cliffs or mountain sprites in any playable area.
  Mountains and the bridge appear only on the map screen. Nothing to collide.
- Paths, grass, rugs, interior floors, doorways and the dais are all free of
  colliders (flood fill confirms this).

## Automated tests added

`godot/tests/Stage39CollisionTests.gd` / `.tscn` (83 checks, all pass):

| Check group | What it covers |
| --- | --- |
| Every area inventory | Every area builds colliders only on layer 2 with `Rect`/`Circle` shapes; one record per body; shape caps (tree r≤8, house box ≤82x32, water r≤34, lamp r≤6); all records inside the bounds; spawn, enemies and NPCs start on free ground; one trunk collider per tree; per-area solid counts (village, forest, ruins, caves, yard, veilgate, temple, three interiors). |
| All-area walkability | Flood fill (4 px grid) from the spawn using the real solid records and the player body: every door trigger and every POI within 42 px is reachable in all 10 areas. |
| Walking into walls | Village house from left, right, front and behind; tobin_shop's four interior walls; yard fence; market stall; fallen log; walking behind a house roof line. |
| Trees | Trunk blocks from left, right, above and below; equal clearance in all four directions; walking behind the canopy; diagonal slide around the trunk. |
| Water and lava | Village pond from west and north banks; diagonal crossing attempt fails; both ruins pools; caves lava pools. |
| Rocks and props | Cave rock from four sides and diagonal slide; yard dummy; Aether Well; market clutter; garden bed; lamp post; temple pillar. |
| Doors | Walk into all 3 village house doors; door prompt interaction; interior exit doorway; temple arch; 4 gated doors (closed blocks, open travels). |
| Boundaries | Village west/east/north/south; forest west/east; enemy pushed past the west, east and south edges is clamped; villager walking to the west and east edges stays inside. |
| Enemy and NPC obstacles | Enemy chasing through a house never enters the wall; enemy chasing across the pond never enters the water; villager walking uphill at a house wall never enters it. |
| Diagonal movement | House corner slide; yard fence-end pass; interior corner push without penetration. |
| Layouts | Landscape (1280x720) and portrait (720x1280): boundary and house wall stops, tree trunk stop, interior walls on all four sides, interior exit doorway, temple arch. |

## Regression tests (all after the final edits)

| Suite | Result |
| --- | --- |
| Stage 39 collision | 83 passed, 0 failed |
| Stage 22 core | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 shop/potions | 47 passed, 0 failed |
| Stage 25 veil/temple | 111 passed, 0 failed |
| Stage 26 polish | 42 passed, 0 failed |
| Stage 28 polish | 47 passed, 0 failed |
| Stage 38 dialogue/UI | 60 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| `tools/world_audit.py` | 0 errors, 0 warnings |

The regressions cover quests, combat, saves, map transitions and all four
endings. No area data, door coordinate, spawn point, POI, story flag or ending
was changed.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Package: `com.aetherfall.game`, version `2.0.0`, version code `1`
- Size: 82,770,367 bytes (about 78.9 MiB)
- SHA-256: `f112f26acbbbc38c600c3c468652f9895af5bc2b41ddf736b30f434d3ef0eee1`
- `apksigner verify`: v1 true, v2 true, v3 true, v3.1 false
- Rebuilt after the final test pass.

## Remaining issues

1. **Android gameplay not checked.** There is no Android device or emulator in
   this workspace. The APK is built and signed, but the stage is not complete
   until someone plays the areas on a device and checks collision by hand.
2. Houses are entered through door prompts and triggers; Ayla cannot walk into
   the house picture. This is the existing design and is unchanged.
3. Ayla still does not collide with villagers (NPC layer 8). They collide with
   walls; Ayla passes through them. Kept as is so villagers cannot block narrow
   interiors.
4. Enemy shots and boss ground effects still ignore walls. Only body movement
   respects obstacles. This is the existing combat design.
5. Some prompts sit on the object they describe (shop counter, market stall,
   garden, fallen log, pools). They are used from up to 42 px away, so the solid
   collider does not block them. Flood fill confirms every prompt is reachable.
6. Trees can still overlap each other in the forest. Placement was left
   unchanged to keep the existing scenery.
7. Interior furniture hitboxes are rectangles sized to the art base; chairs and
   tables use compact boxes, not the full sprite.
8. No new screenshots were taken. No art or layout changed, and the collision
   test run was headless (no rendered view).
