# Stage 39 — Collision and World Navigation Audit (correction pass)

## Status

- Code changes: done for the correction pass.
- Automated tests: pass (see the test table below).
- Signed Android APK: rebuilt and verified with `apksigner` (v1, v2, v3).
- Android gameplay on a real phone: **not checked**. No Android device and no
  emulator are available here. Per the Stage 39 rule, the stage stays **open**
  until the phone check is done.

## Root cause of "Ayla on the roofs"

The colliders were not the only problem. `Player._sync_depth()` set
`z_index = int(position.y)`, and the entity layer `ents` also has
`y_sort_enabled = true`. A non-zero `z_index` on the player overrides y-sort,
so Ayla always drew **in front of** every house, stall, well and tree, even
when she stood in the free lane behind or above them. `CanvasItem.y_sort_origin`
does not exist in Godot 4.3, so it cannot be used.

Fix (draw order):

| Node | Sort key |
| --- | --- |
| Ayla (`Player.gd`) | `z_index = 500 + int(position.y)` |
| World object (`World._add_sorted_sprite`) | `z_index = 500 + int(sprite_bottom − 15)` |
| Villager (`Npc.gd`) | `z_index = 500 + int(position.y − 12)` |
| Enemy (`Enemy.gd`) | `z_index = 500 + int(position.y)` |

Ayla's foot line is `position.y`; an object's foot line is its sprite bottom
minus 15 px (the player body's foot offset). Above an object's foot line she
draws behind it, below it she draws in front. The child sprites of the player
(shadow −1, accessory 1, helmet 2, weapon 3/−1) keep their relative z. Tree
art (32x48), house art (96x78), stall art (78x64), well art (56x64), props,
signs, lamps, gardens, fence, bell, dummies, rack, forest log and ruins
braziers now use `_add_sorted_sprite`; leaves, pickups, chests and glints stay
on the plain sprite path.

Follow-up fix (draw order of interactive sprites): chests (plain, locked,
hidden and the grotto chest), pickups (Tide Pearl, Emberstone), Glowleaves,
glints (stage 16 and stage 18 finds), vines, sealstones and door markers
(`door_wood` interior exits, `door_arch` gate arches) were still added as plain
sprites to `ents`, so their z stayed at 0 and they always drew behind Ayla.
They now use the same `_add_sorted_sprite` wrapper as the scenery. The sprite
keeps its art position; the wrapper sits at the sprite bottom minus 15 px and
carries `z_index = 500 + int(foot line)`. The bob tween moves the sprite inside
its wrapper, so the sort key stays fixed. Ayla above an object now draws
behind it, and below it she draws in front. No other sprite is added directly
to `ents` with the old path.

## Collision layers and masks

| Part | Layer | Mask | Shape | Note |
| --- | --- | --- | --- | --- |
| World statics (`World.statics`) | 2 | 0 | `RectangleShape2D` / `CircleShape2D` | One body per solid; cleared on area reload. |
| Ayla (`Player.gd`) | 1 | 2 + 4 + 8 | rect 14x12 at `(0, 9)` | **Now collides with villagers (layer 8).** |
| Enemies (`Enemy.gd`) | 4 | 2 + 8 | circle at the feet | **Now collides with villagers.** |
| NPCs (`Npc.gd`) | 8 | 2 + 1 + 4 | circle r7 at `(0, 0)` | Was r6 at `(0, 12)`, now on the feet (art 32x40, feet at `y + 3`). Collides with walls, Ayla and enemies. |

`World.solids` records every static collider (`shape`, `pos`, `kind`, size or
radius). It drives the spawn check in `spawn_enemy`, the flood-fill
walkability audit and the Stage 39 tests.

## Solid footprints changed in this pass

| Object | Art (w x h) | Solid shape | Free space kept |
| --- | --- | --- | --- |
| House | 96x78 (x hx±48, y hy−39..hy+39) | 3 rects: roof/upper block 92x56 at `(hx, hy−8)` (y hy−36..hy+20); left wall 36x22 at `(hx−28, hy+28)`; right wall 36x22 at `(hx+28, hy+28)` | 20 px wide doorway slot at x hx±10, y hy+17..hy+39 over the door trigger. Roof, chimney and walls are all solid. The lane above the roof (y < hy−36) stays walkable. |
| Market stall | 78x64 at (520,190) | rect 74x62 at (520,190) (x 483..557, y 159..221) | Counter, roof and posts block as one body; Ayla can pass on all four sides and behind/above it. |
| Aether Well | 56x64 at (62,250) | rect 52x62 at (62,251) (x 36..88, y 220..282) | Roof, frame and stone base all block; the wish POI (62,287) is still reachable from below. |
| Tree | 32x48 | circle r7 at `(x, y+16)` (trunk base) | Canopy stays free; Ayla walks behind it and draws behind it. Placement unchanged. |
| Villager | 32x40 | circle r7 at the feet | Ayla, enemies and walls block villagers; villagers block Ayla. |
| Fallen log (forest) | 84x34 | rect 76x22 at (770,660) | Moved from `deco_layer` to `ents` for correct draw order. |
| Garden / herb bed | 72x44 (art drawn 22 px above the data point) | rect 66x30 at (268,457) / (716,103) | Collider now follows the visible bed, not the data point. |
| Training dummy | 32x54 | rect 20x12 at `(x, y+20)` | Tight to the base. |
| Gate fence (yard) | 64x22 | rect 64x12 at (400,61) | Both fence ends stay walkable. |
| Bell | 22x38 | circle r6 at (470,111) | At the post foot. |
| Ruins brazier | 26x44 | circle r8 at `(x, y+14)` | Was r9 at offset 8 in `deco_layer`; now sorted in `ents`. |
| Pillar (temple) | 24x48 | rect 16x14 at y+17 | Base of the pillar. |
| Menhir / gatepost | 58x84 / 16x42 | rect 34x18 at y+33 / rect 12x12 at y+15 | Base of each stone. |
| Interior furniture (`PROP_SOLID`) | various | Lower edge moved to the art bottom for 22 entries (e.g. shop counter 168x28 at y+16, beds at y+28, bookshelves at y+33, herb rack 40x14 at y+22) | Walk paths and POI reachability re-checked by flood fill. |

Village: 3 houses (9 boxes), 1 stall, 1 well, 2 beds, 4 lamps, 3 water
circles (pond), market clutter, 3 trunks. Forest: 26 trunks + log. Ruins: 7
pillars, 4 water circles (2 pools), 1 brazier. Caves: 6 rocks, lava circles.
Yard: fence, 3 dummies, bell, rack, 3 trunks. Interiors, veilgate and temple
counts are unchanged apart from the `PROP_SOLID` edge alignment.

## Defects fixed in this pass (user-reported)

| # | Defect | Cause | Fix |
| --- | --- | --- | --- |
| 1 | Ayla stands on house roofs | House collider was only the 78x28 lower wall band; roof had no solid; z_index override drew Ayla in front | Whole house solid (3 rects) with one doorway slot; foot-line z sort |
| 2 | Ayla stands on the market stall | Collider was only the 72x26 counter base | Solid 74x62 matching the 78x64 art; z sort |
| 3 | Ayla stands on the well roof | Collider was a circle r18 at (62,264), well below the roof/frame | Solid 52x62 matching the 56x64 art; z sort |
| 4 | Ayla stands on tree canopies | Collider was already the trunk only, but z_index put Ayla in front of the canopy | Foot-line z sort: Ayla draws behind canopy above the trunk, in front below; trunk collider unchanged |
| 5 | Ayla overlaps NPCs | Player mask lacked layer 8; NPC collider was r6 at feet+12 | Player mask 2+4+8; NPC circle r7 at feet; enemy mask 2+8; NPC mask 2+1+4 |
| 6 | Props mismatched artwork | Several `PROP_SOLID` offsets ended 5–10 px above the art base; garden/herb beds used the data point rather than the drawn bed | Table offsets realigned to the art base; garden/herb, dummies, fence, bell, brazier, log and clutter colliders follow the drawn art |

Closed doors remain gated entrances (`veilgate_open`, `boss1` ×2, `boss3`).
Interior exit doorways and the temple arch are open.

## Every area checked

| Area | Size | Solids after the fix | Result |
| --- | --- | --- | --- |
| Lumen Hollow (`village`) | 800x520 | 9 house boxes (3 houses), 3 water circles, well, stall, 2 beds, 4 lamps, clutter, 3 trunks | Flood fill reaches all 5 doors and every POI; house roofs/walls/stall/well block from all sides; each house doorway slot is free; behind-roof lane free. |
| Whisperwood (`forest`) | 1280x720 | 26 trunks, log | Doors and POIs reachable; log blocks; trees block at the trunk. |
| Sunken Ruins (`ruins`) | 1000x640 | 7 pillars, 4 water circles, 1 brazier | Doors and POIs reachable; pools block. |
| Cinder Caverns (`caves`) | 1000x640 | 6 rocks, lava circles | Doors and POIs reachable; rocks and lava block. |
| Training Yard (`yard`) | 800x520 | fence, 3 dummies, bell, rack, 3 trunks | Doors and POIs reachable; fence blocks straight path, passable around ends. |
| Tobin's Trading Post | 640x360 | 4 walls + 13 furniture pieces | Exit works; walls block; POIs reachable. |
| The Lantern Rest | 640x360 | 4 walls + 20 furniture pieces | Exit works; walls block; POIs reachable. |
| Elder Maren's Cottage | 640x360 | 4 walls + 16 furniture pieces | Exit works; walls block; POIs reachable. |
| The Veil Gate | 1000x640 | 4 menhirs, 2 gateposts, 2 braziers | Stair gate closed/open works; POIs reachable. |
| Skyward Temple | 800x520 | 4 walls, 4 pillars, 2 braziers | Arch works with `boss3`; walls/pillars block; altar and sigils reachable. |

No area data, door, spawn, POI, story flag, quest, price, save field or ending
was changed.

## Automated tests

`godot/tests/Stage39CollisionTests.gd` / `.tscn` — **102 checks, 0 failed**:

| Group | Coverage |
| --- | --- |
| Area inventory | Layer 2 only, rect/circle shapes, size caps (house box ≤ 92x56, tree r ≤ 8, water r ≤ 34, lamp r ≤ 6), records inside bounds, spawns/enemies/NPCs on free ground, one trunk per tree, per-area counts (village house boxes = 9). |
| House footprints | Roof, chimney and upper walls solid; left, right, behind-roof and front-wall stops; behind-roof lane walkable; each doorway slot free. |
| Stall and well | Solid checks on roof/counter/posts and well body; stops from left, right, top and bottom. |
| All-area walkability | Flood fill (4 px grid) from the spawn with the real solids: every door trigger and every POI reachable in all 10 areas. |
| Trees | Trunk blocks from four sides, behind-canopy walk, diagonal slide. |
| Water, lava, rocks, props | Pond, ruins pools, lava; cave rock four sides + diagonal; dummy; clutter, garden bed, lamp, pillar, log. |
| Doors | 3 village house doors, prompt interaction, interior exit, temple arch, 4 gated doors closed/open. |
| Boundaries | Village and forest edges; enemy and NPC clamps. |
| NPC collision | Ayla blocked by a villager from left, right, front and back (no overlap, gap ≥ 6.8 px); diagonal slide around a villager; villager walking at a house wall never enters it; chasing enemy stops at a villager. |
| Enemy obstacles | Enemy chasing across a house and across the pond never enters those solids. |
| Draw order | Player z = 500 + y; `ents.y_sort_enabled`; behind-roof and behind-canopy draw behind the house/tree; front of the house draws in front. |
| Object draw order | Every chest, pickup, glint, leaf, vine and sealstone sprite in village, forest, ruins, caves, shop and veilgate sits in a wrapper with z = 500 + foot line (12 or more sprites checked); Ayla placed above/below a village chest, a ruins pearl and the ruins gate arch door marker draws behind it above and in front of it below. |
| Diagonal and layouts | House corner slide; fence-end pass; interior corner; landscape (1280x720) and portrait (720x1280) walls, trunks, interior walls, doors, temple arch. |

NPCs are parked far away in generic walk tests so they do not block test
lanes; the all-area inventory/flood pass keeps them in place.

## Regression tests (after the final edits)

| Suite | Result |
| --- | --- |
| Stage 39 collision | 102 passed, 0 failed |
| Stage 22 core | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 shop/potions | 47 passed, 0 failed |
| Stage 25 veil/temple | 111 passed, 0 failed |
| Stage 26 polish | 42 passed, 0 failed |
| Stage 28 polish | 47 passed, 0 failed |
| Stage 38 dialogue/UI | 60 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| `tools/world_audit.py` | 0 errors, 0 warnings |

## Android APK

- File: `godot/build/Aetherfall.apk`
- Package: `com.aetherfall.game`, version `2.0.0`, version code `1`
- Size: 82,770,367 bytes (about 78.9 MiB)
- SHA-256: `1dee9fc338eba96130e785ff761d247a08ccfa9efcad702e88bcd34696eab936`
- `apksigner verify --verbose`: Verifies; v1 true, v2 true, v3 true, v3.1 false
- Rebuilt after the draw-order follow-up and the final test pass.

## Remaining issues

1. **Android gameplay not checked.** No phone or emulator is available in this
   workspace. The APK is built and signed, but Stage 39 stays open until the
   areas and the five reported spots are checked by hand on a phone.
2. **No screenshots.** This pass was checked with headless tests only; the new
   draw order and footprints have not been viewed rendered. Check: Ayla behind
   a house roof, behind a tree canopy, in front of a door, next to the stall
   posts and the well; walk into them diagonally. Also check Ayla passing a
   chest, a pearl, a glint and the gate arch: behind them above, in front
   below. The exit door marker of each interior now sorts by its foot line, so
   Ayla draws behind it when she stands at the bottom doorway.
3. **Doorway slot.** The house doorway is a 20 px slot over the door trigger
   (Ayla's body is 14 px wide, so 2.6 px clearance per side with the 0.4 px test
   shrink). A player who approaches the door at an angle may slide along the
   front wall rather than enter; the door prompt still works from the step.
4. **Villagers in interiors.** Villagers now block Ayla everywhere. Interior
   NPCs (shop keeper, inn keeper, Maren) stand at their counters; check that
   they do not trap Ayla in narrow aisles. The flood fill ignores NPCs.
5. **Knockback / dashes.** Enemy shots and boss ground effects still ignore
   walls (existing combat design). If a dash or knockback pushes Ayla into a
   solid, the physics body resolves it on the next frame.
6. **Prompts on solids.** Shop counter, stall, garden, fallen log and pools
   carry their prompt; they are used from up to 42 px away, so the collider
   does not block them (flood fill confirms reachability).
7. **Forest tree overlap.** Some forest trees overlap each other; placement was
   left unchanged.
