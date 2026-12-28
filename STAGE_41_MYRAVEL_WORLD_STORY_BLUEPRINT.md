# Myravel: The First Flicker — Stage 41 Complete World & Story Blueprint

**Status:** Stage 41 blueprint complete and audited. Planning only — no region
gameplay, placeholder areas or balance changes were added in this stage.

**Branch:** `freebuff/8e81cf40e1ded60e6adf4166`
**Audit report:** [STAGE_41_AUDIT_REPORT.md](STAGE_41_AUDIT_REPORT.md)
**Machine-readable audit:** `tools/stage41_audit.py`

## What this blueprint is

This is the complete world, story, progression and content plan for Myravel:
The First Flicker, built on the Stage 24–40 game. The Stage 24 map is treated as
the foundation only (Lumen Hollow Vale and the Veil Gate endgame), not as the
finished world. The next stage, Stage 42, begins implementing the first fully
polished region: **R1 Lumen Hollow Vale**. Later regions start only after the
previous one is implemented, tested and polished.

The blueprint is split into focused documents. Each is linked below.

| Document | Contents |
| --- | --- |
| [01 — Existing World Audit and Lore Preservation](docs/stage41/01_existing_world_audit_and_lore.md) | What exists today, gaps, preserved lore, documented new lore, Myravel/Veyra naming note |
| [02 — World Map, Routes and World Evolution](docs/stage41/02_world_map_and_connections.md) | Continent map, 8 regions, 30 areas, 31 routes, unlock tokens, locked-route messages, world changes across the story |
| [03a](docs/stage41/03a_regions_1_2.md) · [03b](docs/stage41/03b_regions_3_4.md) · [03c](docs/stage41/03c_regions_5_6.md) · [03d](docs/stage41/03d_regions_7_8.md) | Region catalogue R1–R8: identity, hubs, areas, landmarks, hidden places, shrines, NPCs, quests, puzzles, monsters, bosses, rewards, connections, world changes, story links |
| [04a — Main Story, Chapter by Chapter](docs/stage41/04a_story_chapters.md) | 11 chapters from the lanterns going out to the Wellheart |
| [04b — Four Endings, Decisions and Timelines](docs/stage41/04b_endings_and_timelines.md) | Exact conditions and decisions for all four endings, four timelines, sequel hook |
| [05a — Character Catalogue](docs/stage41/05a_characters.md) | 28 characters: role, personality, motivation, dialogue progression, connections |
| [05b — Main Quests](docs/stage41/05b_quests_main.md) · [05c — Side Quests](docs/stage41/05c_quests_side.md) | 10 main and 24 side quests with givers, requirements, objectives, choices, rewards, consequences, ending effects |
| [06a — Monsters and Mini-Bosses](docs/stage41/06a_monsters_and_minibosses.md) · [06b-1](docs/stage41/06b_major_bosses_1.md) · [06b-2](docs/stage41/06b_major_bosses_2.md) | Progression roster, 27 regional monsters, 8 mini-bosses, 8 detailed major bosses |
| [07 — Elemental Gameplay, Progression and Playtime](docs/stage41/07_elements_progression_playtime.md) | Cycle, abilities, puzzles/exploration/enemies/bosses, unlocks, completion rules, playtime |
| [08a — Technical Audit, Plan and Save Compatibility](docs/stage41/08a_technical_plan.md) · [08b — Roadmap, Risks and Checklist](docs/stage41/08b_roadmap_and_risks.md) | System audit, missing systems, save migration, Android/performance, cross-platform/input, Stages 42–50 roadmap, risk audit, completion checklist, approvals |

## Blueprint at a glance

| Item | Count |
| --- | --- |
| Major regions | **8** (plus Skyward Temple as the endgame sanctuary) |
| Areas | **30** (10 existing + 20 planned) |
| Villages / towns | **5** (Lumen Hollow, Tidewatch Landing, Windmere, Hollowmere, Saltmere) |
| Outposts / camps / hubs | **4** (Ember Forge, Pilgrim's Rest, Skywatch Tower, Last Step Camp) |
| Region dungeons | **8** (Earth Well/Whisperwood, Bell Deeps, Cinder Caverns/Emberfall Mine, Old Wellkeeper Hall, The Spiral Cloister, The Wind Well/Skywatch, Chapel of the Tide, The Veil Gate) + Skyward Temple |
| Optional areas | **5** (Saltwind Shallows, Slag Vault, Ashfall Overlook, Skywatch, Tidelock Vault) + hidden grottoes and cellars |
| Shrines | **10** (2 existing in R1, 1 in each of R2–R8, plus Skyward Temple) |
| Major landmarks | **51** across the 8 regions |
| Hidden / optional locations | **37** across the 8 regions |
| Main story chapters | **11** |
| Quests | **34** (10 main + 24 side; 6 existing preserved) |
| Existing "promise" quests (secret-ending set) | **6**: The First Flicker, Glowleaf Gatherer, Pip's Hidden Stash, Hask's Trial, Echoes of the Deep, Forge Embers |
| Characters | **28** (8 existing + 20 new/named) |
| Regular enemies | **43** entries: 16 core elemental variants + 27 regional signatures |
| Mini-bosses | **8** |
| Major bosses | **8** (3 existing + 5 new) |
| Endings | **4** (3 main + 1 secret), four independent timelines |
| Implementation stages | **9** (Stages 42–50) |
| Playtime target | **12–16 hours** main story; **20–26 hours** completionist |

## World at a glance

Story and implementation order: **R1 Lumen Hollow Vale** (Earth) → **R2 The
Sunken Reach** (Water) → **R3 Emberdeep** (Fire) → **R4 Hollowmere** (Earth
marsh) → **R5 The Spiral Cloister** (Veil) → **R6 Galecliff Highlands** (Wind) →
**R7 The Drowning Coast** (Water/grief) → **R8 The Veil Gate + Skyward Temple**
(Wind/Fire finale).

All 30 areas are connected from Lumen Hollow. Every route has a condition and
a denial message. Every area has a purpose; none exists only to enlarge the map.
See document 02 for the map, route table and unlock tokens.

## Story at a glance

Chapters 1–2 preserve the existing opening: the lanterns dim, Ayla cleanses
Gloomroot, takes the Earthheart Shard, and learns of Magister Orsolo Vane and the
Veil Order. Chapter 3 adds Maren's confession (the old Wellkeepers sealed the
Water Well in anger) and the player's stance and Aether Well wish. Chapters 4–9
take Ayla through the Sunken Reach (Drowned Bell), Emberdeep (Ashen Warden),
Hollowmere (Maren's past and the old Hall records), the Spiral Cloister (Liora's
letters and the gate's truth), Galecliff (the Wind Well and the "open road") and
the Drowning Coast (Liora's name and the Mourning Tide). Chapter 10 is the final
encounter at the Veil Gate: Vane as the Veil Magister, then the Corrupted
Guardian fused with the Ashen Warden's stolen ember-core. Chapter 11 is the
Wellheart Altar and the four endings.

## Four endings in brief

- **The Rootbound Oath (Earth)** — main, always available after Vane falls.
  Tend what remains; Maren's ending; roots and full-leaf gardens.
- **The Drowned Promise (Water)** — main, always available. Remember the lost;
  Sera's ending; Liora's name spoken; still pools and rain.
- **The Ember Rekindled (Fire)** — main, always available. Begin again bravely;
  Ashe's ending; forge warm and banners in the yard.
- **The Unbound Gale (Wind)** — secret, offered only when the Aether Well wish is
  "the open road", all three seals (`rootseal`, `tideseal`, `emberseal`) are
  solved and all six promise quests are complete. The only other requirements are
  the normal campaign path to the altar.

Affinity from wishes, stance (`blade` / `words` / `truth` / `unsure`), quests and
the new choices (`maren_trust`, `calyx_fate`, `liora_ribbon`) is advisory and
changes dialogue and epilogues — it never selects an ending. All four timelines
stay valid and independent for **Myravel II: Convergence**.

## What changes in the existing game

- Existing area ids, quest ids/names, item ids, boss ids, ending ids/titles,
  timeline ids, save keys, package id (`com.aetherfall.game`), file names and
  public assets stay unchanged.
- The sealed door to the Veil Gate plateau keeps its current condition
  (`boss1`, `boss2`, `pearls`). The **final barrier** inside the plateau adds
  the four Wellhearts, the Veilwarden Sigil and the Name in the Tide.
- The secret ending keeps the tested rules; new side quests do not gate it.
- Stage 40's magic circle, element colours, four special attacks and sword
  effects stay in every region.
- Existing saves remain readable. New flags are additive; migrations are
  provable and tested per stage (document 08a).

## Approvals requested before Stage 42

Documented in full in [01 §5](docs/stage41/01_existing_world_audit_and_lore.md)
and [08b §6](docs/stage41/08b_roadmap_and_risks.md). In short:

1. **Liora Vane** as the daughter's name.
2. **Maren's role** in sealing the Water Well (the Drowning Tide's cause).
3. The new continents regions/characters and the three new choices.
4. The extended final barrier and the Corrupted Guardian phase.
5. The MYRAVEL naming transition stays unapproved and unstarted; no renames.

## Stage 41 verification

`tools/stage41_audit.py` checks the structured blueprint against the docs and
the existing game data: counts, region purposes, area references, quest
references, giver and chapter links, route conditions and reachability, token
sources, final-barrier requirements, all four ending paths, preserved existing
ids/names and lore terms, roadmap order and coverage. Existing regression suites
and `tools/world_audit.py` are also run. Results, per-suite pass counts and
remaining issues are in [STAGE_41_AUDIT_REPORT.md](STAGE_41_AUDIT_REPORT.md).
