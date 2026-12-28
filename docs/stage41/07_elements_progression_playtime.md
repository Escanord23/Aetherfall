# Stage 41 — Elemental Gameplay, Progression and Playtime

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).

## 1. Elemental cycle (preserved)

Cycle: **Water > Fire > Wind > Earth > Water**. Weak hits deal 1.75x damage;
resisted hits deal 0.5x (existing `config.json`). Neutral hits deal 1.0x.

| Element | Strong against | Weak to | Resists | Existing ability | Cooldown / cost (existing) |
| --- | --- | --- | --- | --- | --- |
| Fire | Wind | Water | Wind | **Inferno** | 3000 ms / 30 energy |
| Water | Fire | Earth | Fire | **Tidal Wave** | 2500 ms / 25 energy |
| Earth | Water | Wind | Water | **Stone Guard** | 5000 ms / 30 energy |
| Wind | Earth | Fire | Earth | **Gale Dash** | 2000 ms / 20 energy |

The four elements, the cycle, the existing abilities and their ids stay
unchanged. Stage 40's restored element-switch **magic circle**, the per-element
colours (Fire orange/red, Water blue, Earth green/ochre, Wind pale cyan), the
transformation aura and the four redesigned special effects stay in every new
region. New content reuses `FxKit`, `MagicCircle`, `SpecialFxBase` and the four
special scripts; no region replaces them.

### 1.1 Elemental interactions across play

| Element | Exploration / barriers | Puzzles | Enemies and bosses | Environment |
| --- | --- | --- | --- | --- |
| Fire | burn vines and bramble seals; light braziers, kites, beacons | light order runes; burn storm anchors; dry flooded braziers | strong vs Wind (Tempest Stag phase 1, Kite Warden); resisted by Water | Ember Forge heat, Hollow Star lamp, Saltmere boat beacon |
| Water | wake rune-sealed chests and sockets; fill sluice basins; cool lava vents | raise the Broken Span; tune the Skywatch Mirror; still the Chapel nave | strong vs Fire (Ashen Warden, Vane phase 2, Cinder Hound); resisted by Earth | cools Emberdeep vents; fills Tidewatch and Hollowmere channels |
| Earth | break cracked walls and shelving; anchor wind vanes; hold bridge gears | Stone Guard on pressure plates; raise Name-Stone steps; hold the Spoked Bridge | strong vs Water (Drowned Bell, Tidebound Sentinel, Mourning Tide, Black Boatman); resisted by Wind | Mirewalk marsh, Old Hall pillars, Drowned Archive vault |
| Wind | part sea-mist and coal dust; turn wind vanes and kites; ride wind currents | Gale Dash across wind gaps; turn the Eyrie lift; push smoke away | strong vs Earth (Gloomroot, Mirebound Colossus, Bogmaw); resisted by Fire | Windmere kites, Skywatch Mirror, Galecliff lanes |

### 1.2 Existing seals and caches

The three existing seals stay where they are and keep their ids: `rootseal`
(Whisperwood, Earth), `tideseal` (Sunken Ruins, Water), `emberseal` (Cinder
Caverns, Fire). They are still the only seals required for the secret ending.
New region caches add gear and lore and may use any element, but do not count
toward the secret ending's "three seals remembered".

### 1.3 Elemental mastery (planned, optional)

Each region's major boss grants one mastery upgrade for an existing ability. No
new ability is added; the FX and inputs stay the same:

| Boss | Mastery | Effect (tuning target) |
| --- | --- | --- |
| Gloomroot | Earthheart Shard (existing) | +10% basic attack damage (existing) |
| Drowned Bell | Tidecaller Crest | Tidal Wave gains one extra crest |
| Ashen Warden | Emberheart attunement | Inferno leaves a slightly longer ember patch |
| Mirebound Colossus | Harvest Ward | Stone Guard lasts one extra beat |
| Magistra Calyx | Spiral Ward charm | You resist the last ward you broke (accessory, not a skill) |
| Tempest Stag | Gale Mastery | Gale Dash gains a second charge |
| Mourning Tide | Tide of Names | Tidal Wave briefly heals while crossing a wave |
| Orsolo Vane | Veilwarden's Ember | Accessory: boosts the last element you switched to |

Masteries are tuned against existing damage numbers; no existing value in
`config.json` is changed by Stage 41. Balance reviews happen in the per-region
stages.

## 2. Progression

### 2.1 Main story progression

Linear chapters 1–11 (document 04a). Each chapter unlocks the next region or
hub. The critical path uses only main quests, the four guardian bosses, the
required mini-bosses (`Tidebound Sentinel`, `Confessor Vey`, `Black Boatman`,
`Ashen Shade`) and the final Vane fight. Optional side quests are never required
for a main ending.

### 2.2 Optional exploration

Each region has hidden chests/nooks, one optional mini-boss (except where noted),
at least one optional sub-area or vault, and lore objects. Optional content
gives gear, gold, lore, epilogue lines and (for the original six) the secret
ending requirements. Map discovery stays the same: hidden interiors are not
drawn; locked regions show a lock note.

### 2.3 Side quest progression

Side quests unlock by chapter, boss flag or earlier side quest (see document
05c). Accepting and deferring are recorded; later acceptance produces the
existing "late help" dialogue for the original quests and equivalent lines for
new ones. No side quest is repeatable or radiant.

### 2.4 Equipment and ability unlocks

| Source | Unlocks |
| --- | --- |
| Start | Wellkeeper Blade, Apprentice Tunic; four elements and four specials |
| Shop / quests | Potions, Aether Tonics, Hood, Pendant, Ember Charm, Gale Signet, Warden's Helm |
| R1 | Earthheart Shard, Rootscythe, Barkmail, Dawnglass Circlet, Hearth Pendant |
| R2 | Tidal Mail, Tide Charm, Tidecaller Crest, Tidewatch Compass, Hushed Bell |
| R3 | Warden Heart, Cinder Edge, Ashen Helm, Forgefire Anvil, Cinder Mantle |
| R4 | Oathkeeper's Signet, Marshward Charm, Harbor Charm, Guild Token |
| R5 | Spiral Ward, Memorial Bloom, Veilwarden Sigil |
| R6 | Skywatch Feather, Windharp Charm, Skywatch Lens, Gale Mastery, Skywatch gear |
| R7 | Liora's Ribbon, Tide of Names, Ribbon of the Tide |
| R8 | Veilwarden's Ember, Echo Charm, Wellheart Vault letter |

### 2.5 Region completion requirements

A region is "complete" for the roadmap exit gate only when all of these hold:

1. Every area, door, spawn and map link for the region passes the world audit.
2. Main quests in the region are playable start to finish with correct
   prerequisites and consequences.
3. Every listed side quest is playable, with its reward and consequence.
4. The mini-boss and the major boss are implemented with all phases, telegraphs,
   weaknesses and rewards; each has an automated test.
5. Every listed hidden location, cache and optional sub-area is reachable and
   tested.
6. World-state changes (dialogue, signs, textures/tints, spawn changes, sound)
   are implemented and tested on a fresh save and a progressed save.
7. The region's NPC dialogues update with chapter, quest and choice state.
8. Touch, keyboard and controller paths are checked for every new interaction.
9. Performance check on mid/low Android and a headless smoke run pass; the APK
   builds and verifies.
10. The region's report is written and no placeholder content remains.

## 3. Estimated playtime

Estimates assume first-time play, reading dialogue, exploring optional rooms and
one boss retry or two. They do not include idle time or repeating content; there
is no repeatable grinding content in the plan.

| Region | Main path (hours) | Completionist (hours) | Notes |
| --- | --- | --- | --- |
| R1 Lumen Hollow Vale | 1.0–1.5 | 1.5–2.0 | tutorial and home; side quests are quick but authored |
| R2 The Sunken Reach | 1.5–2.0 | 2.0–2.5 | two bosses, optional shallows |
| R3 Emberdeep | 1.5–2.0 | 2.0–2.5 | two bosses, optional vault |
| R4 Hollowmere | 1.5–2.0 | 2.0–2.5 | town + dungeon + ferry loop |
| R5 The Spiral Cloister | 1.5–2.0 | 2.0–2.5 | ward boss; optional cells/garden |
| R6 Galecliff Highlands | 1.5–2.0 | 2.0–2.5 | vertical exploration, optional Skywatch |
| R7 The Drowning Coast | 1.0–1.5 | 1.5–2.0 | short, dense, optional vault |
| R8 The Veil Gate / Temple | 1.5–2.0 | 2.0–2.5 | final boss, endings, echo trials |
| **Total** | **12–16** | **20–26** | plus 1–2 h for exploring all four endings on one save |

The main story target is **12–16 hours**. Completionist play is **20–26 hours**.
All four endings on one save adds roughly **1–2 hours** (fast travel is not
required; the altar remains reachable after an ending). These totals are targets
for tuning, not promises; the per-region stages will record measured times.

## 4. Save and progression compatibility

- Existing save keys, flags, quest ids, item ids and timeline schema stay
  readable. New flags default to false; new quests default to absent; new
  regions/areas are locked until their route conditions are met.
- Existing saves with `boss3`/`ending` remain valid post-ending saves. They keep
  their timelines; new region content becomes available in an aftermath state
  (the final boss stays defeated; the altar still allows other endings).
- Existing saves mid-game continue from their current flags. If a new gate
  requires a new flag (for example `tide_heart`) and the player already defeated
  the boss, the migration grants the flag from existing progress where it can
  be inferred; otherwise the region's quest re-offers the step. Exact migration
  rules are in document 08.
