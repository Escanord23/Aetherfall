# Stage 41 — Region Roadmap, Risks and Completion Checklist

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Technical details are in [08a_technical_plan.md](08a_technical_plan.md).

## 1. Roadmap rules

- One region per stage, in story order. **Do not start the next region until
  the current region is fully implemented, tested and polished** and its report
  is written.
- Stage 41 is planning only. No placeholder area, quest, boss or flag is added
  to gameplay data in Stage 41.
- Every region stage delivers: data, art/audio, NPC dialogue, main and side
  quests, puzzles/secrets, monsters, mini-boss, major boss, world-state
  changes, automated tests, world/blueprint audit, signed Android APK and a
  report that states what was not verified (especially real-phone checks).
- Every region stage keeps all existing regression suites green and adds a
  dedicated suite (`Stage42Tests`, `Stage43Tests`, ...). Test files stay under
  `tests/` and out of the APK.

## 2. Stage plan (Stages 42–50)

| Stage | Focus | Depends on | Main deliverables | Exit gate |
| --- | --- | --- | --- | --- |
| **42** | Foundations + **R1 Lumen Hollow Vale** polish | Stage 41 approval | Condition service; quest data v2; region metadata; input action layer + controller; save version/migration; R1 new content (Bramble Sentinel, signature monsters, `nooks`, `garden`, Chapter 3 scene, `promises`, new loot); polish dialogue/world state; `Stage42Tests`; APK | All R1 completion requirements in doc 07 §2.5; existing suites + Stage 42 green; APK verified; report |
| **43** | **R2 The Sunken Reach** | 42 | `tidewatch`, `bell_deeps`, `saltwind`; Sera/Bram/Fen/Nia; `waterheart`, `tidewatch`, `locket`, `bells`; new monsters; Tidebound Sentinel (director-first mini-boss); Drowned Bell (BossDirector); Tidewatch state changes; `Stage43Tests` | R2 complete; final barrier tokens; APK; report |
| **44** | **R3 Emberdeep** | 43 | `ember_forge`, `emberfall_mine`, `slag_vault`, `ashfall_overlook`; Dalk/Rilla; `fireheart`, `siphon`, `miners`; signature monsters; Slag Warden; Ashen Warden 3-phase polish; Ember Forge state; `Stage44Tests` | R3 complete; `veilgate_open` behavior verified; APK; report |
| **45** | **R4 Hollowmere** | 44 | `hollowmere`, `mirewalk`, `old_hall`; Brann/Odile/Ilsa/Rook; `hollowmere`, `ledger`, `bridge`, `lighthouse`; Bogmaw; Mirebound Colossus; four-lock bridge; ferry loop; `maren_trust` scene; `Stage45Tests` | R4 complete; ferry/west road; APK; report |
| **46** | **R5 The Spiral Cloister** | 45 | `pilgrims_rest`, `cloister`; Ansel/Maeve/Calyx; `cloister`, `defector`, `cells`, `cloister_garden`; Confessor Vey; Magistra Calyx ward boss; `calyx_fate`; Smuggler's Stair; `Stage46Tests` | R5 complete; sigil; APK; report |
| **47** | **R6 Galecliff Highlands** | 46 | `galecliff_moors`, `windmere`, `wind_well`, `skywatch`; Halden/Ysolde/Tarn/Rhen; `galeheart`, `kites`, `skywatch`, `stagfeather`; Kite Warden; Tempest Stag; wind lanes; Saltmere boat opens; `Stage47Tests` | R6 complete; Galeheart; APK; report |
| **48** | **R7 The Drowning Coast** | 47 | `saltmere`, `drowning_shore`, `chapel_tide`, `tidelock_vault`; Marrow/Elowen/Cormorant; `drownedcoast`, `names`, `ribbon`; Black Boatman; Mourning Tide; `liora_ribbon`; `Stage48Tests` | R7 complete; Name in the Tide; APK; report |
| **49** | **R8 The Veil Gate + Skyward Temple** | 48 | Final barrier; Last Step Camp; `veilgate`, `echoes`; Ashen Shade; Vane two-phase rework; stance/ribbon variants; all four endings extended with new regions/NPCs/choices; Wellheart Vault; `Stage49Tests` | All four endings valid; timeline export; APK; report |
| **50** | Full-campaign integration, balance and portability | 49 | End-to-end progression test from fresh save through all four endings; save migration from pre-Stage-42 saves; balance pass; measured playtime; performance profiling; controller/touch/keyboard checks; Windows/Linux-Steam Deck/iOS presets; launch checklist; final audit | Full game passes all suites and audits; all four endings; no placeholder content; release build verified |

In sequence the roadmap is: Stage 42 (R1), Stage 43 (R2), Stage 44 (R3),
Stage 45 (R4), Stage 46 (R5), Stage 47 (R6), Stage 48 (R7), Stage 49 (R8) and
Stage 50 (integration). Stage 42 is the next implementation stage: **R1 Lumen
Hollow Vale must be fully polished before R2 starts.** Each later stage repeats
the same gate.

## 3. Per-stage test and audit obligations

- Run every existing suite (Stages 22, 23, 24, 25, 26, 28, 38, 39, 40,
  StageCombatAudit) and the new region suite.
- Run `tools/world_audit.py` (door/spawn/map parity) and extend it for new
  areas; run `tools/stage41_audit.py` where the blueprint data changes.
- New checks per region: doors and return spawns, route locks and deny text,
  quest prereqs/rewards/consequences, puzzle state and reset, boss phases and
  telegraph timings, elemental weakness/resist outcomes, world-state lines,
  save/load round trip and migration, input (touch/keyboard/controller), node
  and collider budgets, area load time.
- Build and verify the APK each stage; report size and SHA-256.
- Real-phone checks remain the user's to confirm; reports must say "not
  verified on device" when that is true.

## 4. Risk audit

| Risk | Impact | Mitigation |
| --- | --- | --- |
| **Scope volume**: 8 regions, 20 new areas, 34 quests, 25+ characters, 8 bosses, 8 mini-bosses | High — half-built regions or missed polish | Stage-gated roadmap; one region at a time; region completion checklist; no next region until exit gate passes |
| **`World.gd` monolith** (2,796 lines) grows further | High — regressions and slow iterations | Add region modules and helper systems (condition, quest, puzzle, boss director) before adding content; keep existing area code stable; test per region |
| **Boss complexity and balance** (wards, phases, hazards) | Medium–High — unfair or trivial fights | Data-driven BossDirector; telegraph windows; weakness rules fixed by the cycle; one new mechanic per boss; retry-friendly shrines; per-boss automated tests and tuning pass in Stage 50 |
| **Save migration regressions** | High — lost progress or broken timelines | Add-only keys, save version, provable migrations, old-save fixtures in every stage, never rename ids, keep existing tests green |
| **Secret-ending condition drift** | High — secret inaccessible or trivially opened | Keep `secret_requirements()` as the single check; `PROMISE_QUESTS` fixed to the six original ids; tests prove each condition independently |
| **Four-ending and choice test matrix** | Medium — epilogue branches unchecked | Timeline-advisory affinity; endings chosen only at the altar; tests per ending and per new choice; `export_for_sequel()` checked for all four in one save |
| **Android memory, APK size and FPS** (APK ~79 MB today) | Medium–High — low-end crashes or slow loads | Per-area budgets, atlased textures, pooled motes, no CPUParticles, no heavy shaders, headless smoke plus device check by user |
| **Input and platform gaps** (no controller today; Windows/iOS untested) | Medium — design works on keyboard/touch only | InputMap action layer in Stage 42; controller bindings; UI focus; platform presets in Stage 50; document untested platforms |
| **No device/emulator in this environment** | Medium — visual/touch issues found late | Honest reports; Stage 41 does not claim device validation; user tests APKs; fixes follow |
| **Art and audio volume** | Medium — placeholder feel or bloated APK | Reuse/retint existing frame sets where identity allows; new art only for bosses/signatures/regions; generate textures with scripts; budget each asset |
| **Story volume and continuity** (25+ characters, 11 chapters) | Medium — inconsistent voices | Chapter/character/quest catalogues are the source of truth; each region stage updates them if canon changes; no silent lore changes |
| **Naming transition** (`MYRAVEL`) | Medium — rename could break saves/export/paths | No rename in Stage 41 or per-region stages; availability checks and explicit approval later; package `com.aetherfall.game` kept |
| **Stage 39 phone check still open** | Low–Medium — prior change unverified on hardware | Keep in the open-items list; Stage 41 changes no gameplay code; user confirms on phone |
| **Schedule optimism** | Medium — pressure to skip polish | Each stage ends with a report and explicit "not done" list; unfinished work is not marked complete |

## 5. Stage 41 verification checklist

The audit report (`STAGE_41_AUDIT_REPORT.md`) records the results. Target checks:

1. Every planned region has a clear purpose, a hub or justified final-camp
   structure, quests, monsters, a mini-boss, a major boss and story links.
2. Routes and progression conditions are consistent: token sources, chapter
   order, reachability from Lumen Hollow, final barrier by Chapter 10, temple
   after `boss3`, no circular dependency, denial messages everywhere.
3. All four endings have valid paths: three always available after `boss3`; the
   secret ending matches the tested wind wish + three seals + six promises and
   is not gated by new side quests; all four timelines independent.
4. Existing lore and quests are preserved: all names, areas, quest ids/names,
   items, bosses, ending ids/titles/timeline ids and the element cycle appear in
   the blueprint and match the code.
5. No important story dependency is missing: each chapter has prereqs, quests,
   encounters and unlocks; each region has a chapter and vice versa; each quest
   has a giver and a reward; each character is placed; each boss has rewards and
   story consequences.
6. The roadmap is realistic: 9 stages, one region per stage, dependencies in
   order, exit gates, tests, save migration and portability plans, risk
   mitigations.
7. Existing regression suites, `tools/world_audit.py` and
   `tools/stage41_audit.py` pass; the report includes counts, results and
   remaining issues.

## 6. Approvals requested before Stage 42

These additions are documented in document 01 §5. They extend, and do not
replace, established lore. Please confirm or change them before Stage 42:

1. **Liora Vane** as the name of Vane's daughter.
2. **Maren's role** as one of the Wellkeepers who sealed the Water Well in
   anger (the Drowning Tide's cause).
3. The new continent regions and their characters (Hollowmere, Spiral Cloister,
   Galecliff, Drowning Coast, expanded Sunken Reach/Emberdeep).
4. The three new choices (`maren_trust`, `calyx_fate`, `liora_ribbon`) and the
   new side quests, gear and mastery upgrades.
5. The **extended final barrier** (four hearts + Veilwarden Sigil + Name in the
   Tide) while the Veil Gate plateau door keeps its current condition.
6. **"The Corrupted Guardian"** as Vane's phase 2, fused with the Ashen Warden's
   stolen ember-core.
7. The **MYRAVEL** naming transition remains separate and unapproved until
   availability checks are done; no rename in Stage 41.

No approvals are needed to keep the existing Stage 24/25/40 content unchanged;
Stage 41 adds only documentation, audit tooling and this plan.
