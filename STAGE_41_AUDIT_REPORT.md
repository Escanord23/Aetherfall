# Stage 41 — Audit Report

**Stage:** 41 — Complete Myravel World & Story Blueprint
**Branch:** `freebuff/8e81cf40e1ded60e6adf4166`
**Type:** planning + documentation + audit tooling. **No gameplay code, data
balance, save format or export preset was changed in this stage.**

## 1. Status

Stage 41 is complete: the full world and story blueprint is documented,
internally consistent and audited. The next stage, Stage 42, begins implementing
the first fully polished region (R1 Lumen Hollow Vale). No region was
implemented or added as a placeholder in this stage.

## 2. Deliverables created

| File | Contents |
| --- | --- |
| `STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md` | Master document: index, counts, world and story summary, ending summary, approvals, verification |
| `docs/stage41/01_existing_world_audit_and_lore.md` | Audit of the Stage 24–40 game, gaps, preserved lore, documented new lore, Myravel/Veyra note |
| `docs/stage41/02_world_map_and_connections.md` | Continent map, 8 regions, 30 areas, 31 routes, 18 unlock tokens, locked-route messages, world evolution matrix |
| `docs/stage41/03a_regions_1_2.md` | R1 Lumen Hollow Vale and R2 The Sunken Reach |
| `docs/stage41/03b_regions_3_4.md` | R3 Emberdeep and R4 Hollowmere |
| `docs/stage41/03c_regions_5_6.md` | R5 The Spiral Cloister and R6 Galecliff Highlands |
| `docs/stage41/03d_regions_7_8.md` | R7 The Drowning Coast and R8 The Veil Gate / Skyward Temple |
| `docs/stage41/04a_story_chapters.md` | 11 chapters: events, discoveries, prerequisites, encounters, unlocks, transitions |
| `docs/stage41/04b_endings_and_timelines.md` | Four endings, exact decision/condition map, epilogue inputs, four timelines, Convergence hook |
| `docs/stage41/05a_characters.md` | 28 characters with role, personality, motivation, dialogue progression, connections, id index |
| `docs/stage41/05b_quests_main.md` | 10 main quests in full |
| `docs/stage41/05c_quests_side.md` | 24 side quests with givers, prereqs, objectives, choices, rewards, consequences |
| `docs/stage41/06a_monsters_and_minibosses.md` | Progression table, 16 core variants, 27 regional signatures, 8 mini-bosses |
| `docs/stage41/06b_major_bosses_1.md` | Gloomroot, The Drowned Bell, Ashen Warden, Mirebound Colossus |
| `docs/stage41/06b_major_bosses_2.md` | Magistra Calyx, The Tempest Stag, The Mourning Tide, Orsolo Vane / Corrupted Guardian |
| `docs/stage41/07_elements_progression_playtime.md` | Element cycle and integration, masteries, unlocks, region completion rules, playtime |
| `docs/stage41/08a_technical_plan.md` | System audit, missing systems, save compatibility, Android performance, cross-platform and input plan |
| `docs/stage41/08b_roadmap_and_risks.md` | Stages 42–50 roadmap, test obligations, risk audit, checklist, approvals |
| `tools/stage41_audit.py` | Structured blueprint audit against docs and existing game data |
| `STAGE_41_AUDIT_REPORT.md` | This report |

No existing file was modified. No Godot area, script, save key, package id or
asset was changed.

## 3. Blueprint counts

| Item | Count |
| --- | --- |
| Major regions | 8 (plus Skyward Temple endgame sanctuary) |
| Areas | 30 (10 existing + 20 planned) |
| Villages / towns | 5 |
| Outposts / camps / hubs | 4 |
| Region dungeons | 8 + Skyward Temple |
| Optional areas | 5 |
| Shrines | 10 |
| Major landmarks | 51 |
| Hidden / optional locations | 37 |
| Main story chapters | 11 |
| Quests | 34 (10 main + 24 side; existing 6 preserved) |
| Existing "promise" quests (secret-ending set) | 6 |
| Characters | 28 (8 existing + 20 new/named) |
| Regular enemy entries | 43 (16 core elemental variants + 27 regional signatures) |
| Mini-bosses | 8 |
| Major bosses | 8 (3 existing + 5 new) |
| Endings | 4 (3 main + 1 secret) |
| Implementation stages | 9 (Stages 42–50) |
| Playtime target | 12–16 hours main; 20–26 hours completionist |

## 4. Stage 41 verification against completion criteria

| Criterion | Result | Evidence |
| --- | --- | --- |
| Every planned region has a clear purpose | PASS | Audit §1: all 8 region sections contain Purpose, Atmosphere, Areas, Landmarks (count), Hidden and optional locations (count), Shrines (count), NPCs, Main quest, Side quest, Puzzles, Region monsters, Mini-boss, Major boss, Rewards, Connections and unlocks, World changes, Story link. |
| Routes and progression conditions are consistent | PASS | Audit §3: 31 routes (9 existing exactly match `areas.json` doors, 22 planned), 18 unlock tokens with valid sources/chapter grants, graph connected from Lumen Hollow, every area reachable by its introduced chapter, final barrier and Skyward Temple reachable by Chapter 10, all denial paths documented. |
| All four endings have valid paths | PASS | Audit §8: 3 main + 1 secret; ending ids, titles, wells, indexes, sequel tags and timeline ids match `Data.gd`; secret rules match the six promises, three seals and wind wish in `Data.gd`; all four timelines independent; no main ending depends on optional new content. |
| Existing lore and quests are preserved | PASS | Audit §§2, 6, 8, 9, 11: 10 existing areas match `areas.json`; 6 existing quest ids/names/types preserved and present in `Data.gd`; ending blocks match; element cycle, multipliers and four special names match `config.json`; all required lore terms present. |
| No important story dependency is missing | PASS | Audit §§4–8: each chapter has prereqs, main quests, regions and grants; every main quest is in exactly one chapter; every region is in a chapter; every quest has a valid giver, region, chapter and prerequisites; every character is placed; every region has a mini-boss and a major boss. |
| The implementation roadmap is realistic | PASS | Audit §10: Stages 42–50 in order, one region per stage, every region covered, Stage 42 starts R1, gate rule documented; doc 08a/08b include saving, performance, cross-platform and risk mitigation. |
| Regression tests and audit run | PASS | `tools/stage41_audit.py`: 0 errors, 0 warnings. `tools/world_audit.py`: 0 errors, 0 warnings. All 10 existing test suites pass (table below). |

### 4.1 Stage 41 blueprint audit result

Command: `python3 tools/stage41_audit.py` → exit 0.

```
## 1. Regions               OK  8 regions; doc labels match; 51 landmarks, 37 hidden, 10 shrines
## 2. Areas                 OK  30 areas (10 existing match areas.json, 20 planned)
## 3. Routes and reachability OK 31 routes, 18 tokens, all reachable by chapter, barrier/temple by ch10
## 4. Chapters              OK  11 chapters, linear prereqs, 10 main quests assigned once
## 5. Characters            OK  28 characters, every region has at least one, ids/names in docs
## 6. Quests                OK  34 (10 main, 24 side), existing 6 preserved, promises = original six
## 7. Monsters / bosses     OK  43 regular, 8 mini-bosses, 8 major bosses, one each per region
## 8. Endings / timelines   OK  3 main + 1 secret; ids/titles/timelines match Data.gd
## 9. Elements              OK  cycle, 1.75/0.5, Inferno/Tidal Wave/Stone Guard/Gale Dash match
## 10. Roadmap              OK  Stages 42-50, one region per stage, Stage 42 starts R1
## 11. Lore and terms       OK  required terms present; existing names still in Data.gd
## 12. Document set         OK  master + 17 section documents
Errors: 0  Warnings: 0
```

### 4.2 World audit

`python3 tools/world_audit.py` → errors: **0**, warnings: **0**. Existing doors,
spawns, map nodes and links are unchanged and still consistent.

### 4.3 Regression suites (all pass, exit 0)

| Suite | Result |
| --- | --- |
| Stage22Tests | 270 passed, 0 failed |
| Stage23GearTests | 51 passed, 0 failed |
| Stage24Tests | 47 passed, 0 failed |
| Stage25Tests | 111 passed, 0 failed |
| Stage26Tests | 42 passed, 0 failed |
| Stage28PolishTests | 47 passed, 0 failed |
| Stage38Tests | 60 passed, 0 failed |
| Stage39CollisionTests | 102 passed, 0 failed |
| Stage40Tests | 128 passed, 0 failed |
| StageCombatAuditTests | 528 passed, 0 failed |
| **Total** | **1,386 passed, 0 failed** |

## 5. How the four endings work (summary)

- All endings are chosen at the Wellheart Altar after Orsolo Vane falls
  (`boss3`) and the Skyward Stair opens.
- **The Rootbound Oath (Earth)**, **The Drowned Promise (Water)** and **The Ember
  Rekindled (Fire)** are always offered.
- **The Unbound Gale (Wind)** is offered only when the Aether Well wish is
  "For the road that opens ahead" (`well_wish == "wind"`), all three seals
  (`rootseal`, `tideseal`, `emberseal`) are solved, and all six promise quests
  (`flicker`, `glow`, `secret`, `trial`, `pearls`, `embers`) are complete. This
  matches the existing tested `secret_requirements()`.
- Wishes, stance (`blade` / `words` / `truth` / `unsure`), quest choices and the
  new choices (`maren_trust`, `calyx_fate`, `liora_ribbon`) are advisory: they
  change dialogue, the final encounter openings and epilogues, never which
  endings are offered.
- Each ending records an independent timeline (`tl_01_rootbound`,
  `tl_02_drowned`, `tl_03_ember`, `tl_04_unbound`). Earlier timelines stay in
  the save. All four remain valid for **Myravel II: Convergence**; none is canon.

## 6. Documented decisions needing approval before Stage 42

These extend, and do not replace, established lore. Full text in document 01 §5
and 08b §6.

1. **Liora Vane** as the name of Vane's daughter.
2. **Maren's role** as one of the Wellkeepers who sealed the Water Well in anger.
3. New continent regions and 20 new/named characters.
4. Three new choices (`maren_trust`, `calyx_fate`, `liora_ribbon`), new side
   quests, gear and mastery upgrades.
5. Extended final barrier (four hearts + Veilwarden Sigil + Name in the Tide)
   while the Veil Gate plateau door keeps its current condition.
6. "The Corrupted Guardian" as Vane's phase 2, fused with the Ashen Warden's
   stolen ember-core.
7. The MYRAVEL naming transition remains separate, unapproved and unstarted;
   `com.aetherfall.game` and all existing file/asset names stay.

## 7. Remaining issues and limits

- **Blueprint only.** No region, quest, boss, character, choice or area is
  implemented yet. Every planned item is marked planned or foundation; nothing
  is marked complete in gameplay.
- **Audit scope.** `tools/stage41_audit.py` checks document/index/game-data
  consistency (counts, references, conditions, reachability, preserved ids and
  lore). It cannot play-test the future regions; each region stage adds its own
  gameplay tests and audits.
- **No new Godot test suite.** Stage 41 changes no gameplay code, so no
  `Stage41Tests.tscn` was added. All 10 existing suites were run and pass.
- **Stage 39 phone check still open.** Stage 39 remains pending the user's
  real-phone gameplay check from before; Stage 41 does not change it.
- **No real-device check in this environment.** No Android device or emulator is
  available. Stage 41 changes no UI or gameplay, so there is no new device
  check to perform; future region stages will need the user's phone checks.
- **Playtime is a target, not measured.** 12–16 h main / 20–26 h completionist
  will be measured in Stage 50.
- **Approvals pending** from section 6. It is recommended to confirm them before
  Stage 42 starts.

## 8. Verification commands

```sh
python3 tools/stage41_audit.py
python3 tools/world_audit.py
# for each suite in godot/tests (Stage22, Stage23Gear, Stage24, Stage25, Stage26,
# Stage28Polish, Stage38, Stage39Collision, Stage40, StageCombatAudit):
#   godot --headless --path godot res://tests/<Suite>.tscn
```
