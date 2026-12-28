# Stage 41 — Technical Audit, Plan and Save Compatibility

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Roadmap and risks are in [08b_roadmap_and_risks.md](08b_roadmap_and_risks.md).

## 1. Current project audit

| System | File(s) | Size | What it does | Blueprint decision |
| --- | --- | --- | --- | --- |
| Data | `scripts/autoload/Data.gd` | 848 lines | Loads JSON; hard-codes stage data, quest meta/goals, lore, endings, choices, seals, finds, plaques | Reuse API; move new bulk data to JSON; keep existing ids and constants |
| State | `scripts/autoload/State.gd` | 263 lines | Save/load (`user://aetherfall_save.json` + backup), migration, items, flags, quests, XP, gear | Reuse; add-only migrations; never rename keys |
| Timeline | `scripts/autoload/Timeline.gd` | 344 lines | Choices, events, world state, four timelines, sequel export | Reuse schema; append events/choices/fields; keep `selects: null` advisory affinity |
| World | `scripts/world/World.gd` | 2,796 lines | Area build, props, doors, NPCs, POIs, quests, bosses, FX, input | Add region modules; do not grow the monolith with all new regions |
| Enemy | `scripts/world/Enemy.gd` | 1,291 lines | Enemy AI, boss patterns, phases, telegraphs | Reuse; add a BossDirector for new bosses; existing bosses unchanged |
| Player | `scripts/world/Player.gd` | 823 lines | Movement, combo, dodge, jump, elements, Stage 40 grip/blade helpers | Reuse; read InputMap actions |
| NPC | `scripts/world/Npc.gd` | 269 lines | Roaming, bubbles, talk anchor | Reuse; new NPCs via data |
| UI | `scripts/ui/*.gd` | Menu 772, DialogueView, Inventory, Map, HUD, TouchControls, PortraitArt | Menus, shop, cinematic dialogue, map, touch | Reuse; extend map/regions and new NPC dialogue |
| FX | `scripts/fx/*.gd` | Stage 40 set | Magic circle, four specials, sword trail, shared kit | Reuse everywhere; no replacements |
| Data files | `godot/data/*.json` | config, areas, map, enemies, items, gear, poses, script | Data-driven content | Extend; keep existing ids and shapes |
| Tests / audits | `godot/tests/*`, `tools/world_audit.py` | 12 suites + audit | Regression and world checks | Extend per region; keep all suites green |
| Export | `export_presets.cfg`, `project.godot` | Android, Linux smoke, Web | Godot 4.3, GL Compatibility, 640x360, `canvas_items` + `expand` | Keep package `com.aetherfall.game`; add desktop/iOS presets later |

Existing strengths to keep: data-driven areas/items, save backup, additive
migrations, Timeline schema, cinematic dialogue with expressions, Stage 40 FX,
touch controls, headless test suites, world audit, signed APK pipeline.

## 2. Missing systems and dependencies

Priorities: P0 blocks a region; P1 needed within the next two stages; P2 later.

| # | System or gap | Priority | Plan |
| --- | --- | --- | --- |
| 1 | **Condition service** — door `req` is a single flag; quests/barriers need compound checks | P0 | Add `Data.cond_met(cond)`: a string still means one flag; a dictionary accepts `all`, `any`, `not`, `flags`, `quests`, `choices`, `items`. Use it for doors, barriers, quest prereqs, dialogue and world state. Keep existing `req` strings working. |
| 2 | **Region metadata and map** — no region grouping; map nodes are a flat list | P0 | Add a region field per area and a region table; extend `map.json` with new nodes/links; map shows region names, visited/locked/hidden; lock notes come from conditions. Existing nodes keep ids and positions where possible. |
| 3 | **Quest data v2** — goals are hard-coded; no multi-stage quests | P0 | Move quest definitions into `data/quests.json` loaded by Data; keep `QUEST_META`, `quest_goal`, `QUEST_IDS` APIs and existing ids. Add fields: giver, type, region, chapter, prereqs, stages, choices, rewards, consequences, promise flag. Save entry stays `{s, base}` and adds `stage` only when needed. Add `PROMISE_QUESTS` (the original six) for the secret check. |
| 4 | **Region modules** — new areas would bloat `World.gd` | P0 | Add `scripts/world/regions/` with one builder per new region (e.g. `RegionSunken.gd`). `World._build_area` calls the builder for matching area ids. Existing five reference areas and interiors stay in World.gd untouched until a region stage needs to polish them. |
| 5 | **Puzzle kit** — no shared element puzzles | P1 | Add `scripts/world/PuzzleKit.gd` with reusable data-driven pieces: element lock, four-lock bridge, sluice, rune socket, wind lane, mirror, tide table, breakable pillar, timed gate. Each piece has a test hook. FX reuse Stage 40. |
| 6 | **Boss director** — new bosses need phases, ward cycles and hazards | P0 (before R2) | Add `scripts/world/BossDirector.gd` with data-driven phases, timers, arena hazards, telegraphs, ward cycles, dialogue hooks and test hooks. Gloomroot and Ashen Warden keep their current code; Drowned Bell is the first director boss. |
| 7 | **NPC and dialogue data** — six NPCs keyed in `script.json` with fixed lines | P1 | Extend `script.json` (or per-region files loaded into the same dictionary) with new NPC keys, condition-gated lines and quest hooks. Keep existing keys and line arrays. Reuse DialogueView expressions (happy, serious, worried, sad, surprised). |
| 8 | **World-state reactions** — hard-coded for old areas | P1 | Data-driven state lists per region: flags -> lines/signs/tints/spawn changes. Keep current `after_lines`, `s18_lore_line`, `s20_lore_line`, `sign_lines` behavior; add new functions rather than editing old outputs. |
| 9 | **Input abstraction** — keyboard is hard-coded key checks; no controller | P0 (foundation) | Define InputMap actions in `project.godot` (move, attack, dodge, jump, special, switch, use, heal, tonic, menus). Bind keyboard, mouse buttons and gamepad. `_apply_keyboard_input` becomes `_apply_input` reading actions; touch stays. Add device prompt switching. |
| 10 | **Save migration and versioning** — no explicit version field | P0 | Add an additive `save_version` and migration steps. Existing keys untouched. New flags default false; infer `tide_heart`/`boss4` etc. only where existing progress proves it. Test old-save fixtures. |
| 11 | **Cross-platform presets** — Android/Linux/Web only | P2 | Add Windows, Linux/Steam Deck and iOS/iPadOS presets in a release stage; keep existing presets. Safe areas for notches; controller/touch/keyboard tests. No renaming. |
| 12 | **Performance and asset budgets** — APK is ~79 MB | P0 (every stage) | Per-area budgets (below); atlas/compress new textures via `tools/make_*`; pool particles; no CPUParticles; no per-frame allocations; measure with headless smoke and device profiling. |
| 13 | **Fast travel / endgame navigation** — long backtracking after endings | P2 | Optional shrine network after `boss3`: shrines listing unlocked regions. Not required for any ending; add only if measured backtracking is tedious. |
| 14 | **Audio per region** — `Sfx` has a small set | P2 | Add region ambience hooks (wind, rain, forge, caves, bells) with small looped files; not a blocker. Avoid heavy streaming. |

## 3. Save and progression compatibility rules

1. **Never rename or remove** an existing save key, flag, quest id, item id,
   area id, map node id, timeline field or event id.
2. All new data is **additive**. `State.default_data()` gains only new keys with
   safe defaults via `_migrate()`. Old saves load with `save_version = 1`.
3. New flags for the full campaign: `tide_heart`, `gale_heart`, `spiral_sigil`,
   `tide_name`, `road_west`, `hollowmere_done`, `boss4`, plus new quest states.
   They default to false/absent. Existing flags (`boss1`, `boss2`, `boss3`,
   `veilgate_open`, `grotto`, `wellBlessing`, `ending`, `ended`) keep their
   names and meanings.
4. **Old saves mid-game** keep playing. If a new gate needs a new flag and the
   player already has the related boss flag, the migration grants only what is
   provable: `boss1` -> Earthheart present (already true); `boss2` -> Emberheart
   / Warden Heart present; `boss3` -> Vane defeated and Skyward Stair open.
   Missing new flags like `tide_heart` are earned by playing the new content;
   the final barrier checks `boss3` as an already-defeated exception.
5. **Post-ending saves** remain valid. New regions open in an aftermath state;
   the final boss stays defeated; the altar still offers endings and preserves
   every earlier timeline. New NPC lines react to the stored ending.
6. **Timeline**: `aetherfall-timeline-v1` stays. Append new event ids to
   `EVENT_DEFS`; extend `normalize()` to accept the additive fields. `sync()`
   derives old events from old flags; new flags map to new events. Existing
   `timeline_for()`, `timelines()` and `export_for_sequel()` contracts stay.
7. **Secrets**: the secret ending keeps the tested rules (wind wish, three
   seals, six promise quests). New side quests, caches and areas never gate it.
8. **Tests**: every region stage adds migration tests that load a pre-stage
   save fixture, play the region's entry step and verify no data loss.
9. **Export**: `exclude_filter = "tests/*"` stays; `com.aetherfall.game` and
   `Aetherfall.apk` stay until the naming transition is approved.

## 4. Android performance plan

Targets: 60 fps on a mid-range Android phone, never below 30 fps on low-end;
area load under 1.5 s; no ANR; APK under 95 MB (currently ~79 MB); memory under
250 MB on device.

| Budget | Limit | Notes |
| --- | --- | --- |
| Nodes in an area | < 600 | reuse sprites; hide off-screen; no per-frame instantiation |
| Static colliders | < 120 per area | one body per solid; reuse shapes |
| Active enemies | < 20 per area | waves; despawn far actors |
| FX nodes live | < 12 | Stage 40 pattern: analytic motion, fixed mote pool |
| Particles | pooled, < 80 sprites | **no CPUParticles**; reuse FxKit motes |
| Textures | atlased/compressed | ETC2/ASTC on Android; generated by `tools/make_*` |
| Shaders | existing CanvasItemMaterial only | no screen-filling custom shaders |
| Allocations | none in `_physics_process` | preallocate dictionaries/vectors |
| Area transitions | < 1.5 s | clear layers and caches on travel (Stage 39/40 behavior) |

Every region stage includes: headless smoke run, world audit, node/collider
count check, APK build and `apksigner` verify. Real-device FPS and touch checks
are done by the user on a phone; until then the stage report says they are not
verified.

## 5. Cross-platform and input architecture

- **Touch**: existing `TouchControls` stays the default on mobile; new
  interactions use the same "use" button and prompts. Safe-area insets for
  notched devices.
- **Keyboard and mouse**: InputMap actions replace hard-coded keys; mouse clicks
  work in menus and dialogue; keyboard arrows/WASD, Space/J, Shift/K, Z/C, E/L,
  Q/1-4, F, H, T, I/M/B/Esc keep their current behavior.
- **Controller**: left stick/D-pad move; face buttons attack, dodge, jump,
  special; bumpers switch element; Start opens menu/map; Back/B closes. Prompts
  switch icons by last device. Menus are navigable with focus.
- **Resolutions**: existing `canvas_items` + `expand` stays; test 16:9, 21:9,
  4:3 and 9:16; HUD anchors and panel limits from Stage 26/28 are preserved.
- **Platforms**: Android (current APK), Windows, Steam Deck/Linux and iOS/iPadOS
  are targeted from the same project. Godot 4.3 GL Compatibility is supported on
  all four. No platform-specific code in gameplay scripts; only input and
  export presets differ. The project name, package id and file names stay
  `Aetherfall`/`com.aetherfall.game` until the MYRAVEL rename is approved.
