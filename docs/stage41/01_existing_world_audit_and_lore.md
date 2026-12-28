# Stage 41 — Existing World Audit and Lore Preservation

This document is part of the Stage 41 blueprint. Start at
[STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).

## 1. Why this audit exists

Stage 24 made the map *connected*. It did not make the map *complete*. This audit
records exactly what exists today, so the blueprint builds on facts instead of
assumptions. No gameplay code was changed in Stage 41.

## 2. What exists today (audited from data and scripts)

### 2.1 Areas and world map

`godot/data/areas.json` holds 10 areas. `godot/data/map.json` holds 10 map nodes
(3 hidden interiors) and 9 links.

| Area id | Name | Role today | Reference or Godot addition |
| --- | --- | --- | --- |
| `village` | Lumen Hollow | Village hub; 4 NPCs; 3 enterable houses; Aether Well wish; notice board | Reference |
| `forest` | Whisperwood | Earth Well forest; Gloomroot boss; Pip's grotto (Fire vines); rootseal | Reference |
| `ruins` | Sunken Ruins | Drowned city; Archivist Sera; Tide Pearl pickups; rune-sealed chest; The Sealed Gate | Reference |
| `caves` | Cinder Caverns | Fire caverns; Ashe; Emberstone pickups; emberseal; Ashen Warden arena | Reference |
| `yard` | Training Yard | Combat arena; Hask's Trial wave loop | Reference |
| `tobin_shop` | Tobin's Trading Post | Enterable shop; ledger; exit | Godot addition (Stage 24) |
| `lantern_rest` | The Lantern Rest | Enterable inn; rest for 5 gold; ledger | Godot addition (Stage 24) |
| `maren_cottage` | Elder Maren's Cottage | Enterable home; Maren's journal | Godot addition (Stage 24) |
| `veilgate` | The Veil Gate | Violet plateau; 4 menhirs; camp notes; final arena in current build | Godot addition (Stage 25) |
| `temple` | Skyward Temple | Endgame sanctuary; Wellheart Altar; 4 endings | Godot addition (Stage 25) |

Existing door graph (all bidirectional):

- Lumen Hollow <-> Whisperwood, Training Yard, Tobin's Trading Post, The Lantern Rest, Elder Maren's Cottage
- Whisperwood <-> Sunken Ruins (`req: boss1`), Cinder Caverns (`req: boss1`)
- Sunken Ruins <-> The Veil Gate (`req: veilgate_open`)
- The Veil Gate <-> Skyward Temple (`req: boss3`)

### 2.2 Quests today (6)

| Quest id | Name | Type | Giver | Notes |
| --- | --- | --- | --- | --- |
| `flicker` | The First Flicker | Main | Elder Maren | Defeat Gloomroot; rewards 150g, 2 Potions, Barkmail |
| `glow` | Glowleaf Gatherer | Side | Tobin | 3 Glowleaves; rewards 60g, 2 Potions, Ember Charm |
| `secret` | Pip's Hidden Stash | Exploration | Pip | Find grotto behind Fire vines; rewards 80g, Tonic, Gale Signet |
| `trial` | Hask's Trial | Combat | Warden Hask | Defeat 6 foes; rewards 100g, Tonic, Warden's Helm |
| `pearls` | Echoes of the Deep | Exploration | Archivist Sera | 3 Tide Pearls; rewards 90g, Tonic, Tide Charm; gates Veil Gate |
| `embers` | Forge Embers | Side | Ashe | 3 Emberstones; rewards 90g, 2 Potions, Ashen Helm |

Shared quest state lives in `State.data["quests"]` (`s`, `base`), with goals
hard-coded in `Data.quest_goal()`. Choice records live in `Timeline` (`tl`).

### 2.3 Characters and bosses today

- Playable: Ayla, the last apprentice Wellkeeper. Four elements, four specials
  (Inferno, Tidal Wave, Stone Guard, Gale Dash), sword combo, dodge, jump, heal.
- Lumen Hollow NPCs: Elder Maren, Tobin the Peddler, Pip, Warden Hask.
- Other NPCs: Archivist Sera (Sunken Ruins), Ashe the Forgekeeper (Cinder Caverns).
- Antagonist: Magister Orsolo Vane, the Veil Magister (Veil Gate final boss).
- Bosses: Gloomroot (`gloomroot`, Earth, Whisperwood), Ashen Warden
  (`ashenwarden`, Fire, Cinder Caverns), Veil Magister (`veilwarden`, Wind, Veil
  Gate). Three boss fights. No named mini-bosses.
- Regular enemies: 4 archetypes (`slime`, `spitter`, `dasher`, `brute`) with four
  elemental skins each; AI and tuning live in `Enemy.gd` and `enemies.json`.

### 2.4 Four endings today

Endings are chosen at the Wellheart Altar in the Skyward Temple after the Veil
Magister falls (`boss3`). The three main endings are always offered. The fourth is
secret and appears only when all three conditions hold:

- Aether Well wish = "For the road that opens ahead" (`well_wish == "wind"`).
- All three seals solved (`rootseal`, `tideseal`, `emberseal`).
- All six current quests completed.

Each ending writes an independent timeline record (`tl_01_rootbound`,
`tl_02_drowned`, `tl_03_ember`, `tl_04_unbound`) for `Myravel II: Convergence`.
Earlier timelines stay in the save when another ending is reached.

### 2.5 Systems reused by the blueprint

Godot 4.3, GL Compatibility renderer, 640x360 base viewport with `canvas_items`
stretch and `expand` aspect. Autoloads: `Data`, `State`, `Timeline`, `Sfx`.
World, player, enemy, NPC, UI and FX scripts are listed in document 07. Test
suites exist for Stages 22-26, 28, 38, 39 and 40 plus a combat audit, and
`tools/world_audit.py` checks doors, spawns and map links. Stage 40 added the
element-switch magic circle, four redesigned specials and the sword trail; Stage
41 keeps them as required.

## 3. Gaps between today's game and the complete blueprint

1. **Map**: 10 areas cover one valley plus one endgame plateau. The continent
   needs 8 major regions, 30 areas, settlements, dungeons and alternate routes.
2. **Quests**: 6 quests, with hard-coded goals and no multi-stage chains or
   prerequisites beyond one flag.
3. **Characters**: 6 talkable NPCs plus Vane. Eight regions need 25 characters
   with evolving dialogue.
4. **Bosses**: 3 bosses, no named mini-bosses, no generic phase/ward framework.
5. **Enemy rosters**: 16 elemental core variants, no region signatures.
6. **World state**: state changes exist for Lumen Hollow, Whisperwood, ruins and
   caverns only; 6 new regions need their own state reactions.
7. **Input**: keyboard is read from hard-coded key checks and touch controls
   handle mobile. There is no action map and no controller path. This is a
   portability gap for Windows, Steam Deck/Linux and controller play.
8. **Quests and dialogue data**: mostly constants inside `Data.gd`; scaling to 34
   quests and 28 characters needs data files and reusable condition checks.
9. **World script size**: `World.gd` is 2,796 lines and holds area building,
   interaction, quests, bosses, FX and input. New content should be additive and
   split into helpers before it grows further.

## 4. Lore that must be preserved

The blueprint keeps every established fact below. Existing text, item names,
quest names, area ids and save keys stay unchanged.

- Ayla, the last apprentice Wellkeeper, can call all four elements.
- Lumen Hollow; Elder Maren; Tobin the Peddler; Pip; Warden Hask.
- The four Aether Wells: Earth beneath Whisperwood, Water beneath the Sunken
  Ruins, Fire beneath the Cinder Caverns, Wind above the cliffs.
- Gloomroot guards the Earth Well; the Earthheart Shard and Rootscythe come from it.
- The Veil Order (grey cloaks, spiral eye) and Magister Orsolo Vane, who lost his
  daughter to the Drowning Tide and wants to open the Veil Gate to bring her back.
- The Sunken Ruins were "drowned when the Water Well was sealed in anger".
- The Ashen Warden is the corrupted Fire Well guardian; the Warden Heart is its
  ember-core; Ashe's forge went cold; "Fire is the first Well".
- The Veil Gate; the Skyward Temple; the Wellheart Altar; the four endings
  (Rootbound Oath, Drowned Promise, Ember Rekindled, Unbound Gale).
- The secret ending's three conditions (wind wish, three seals, all six promises).
- The elemental cycle Water > Fire > Wind > Earth > Water and the four specials.
- Existing quest names: The First Flicker, Glowleaf Gatherer, Pip's Hidden Stash,
  Hask's Trial, Echoes of the Deep, Forge Embers.
- Existing items: Wellkeeper Blade, Rootscythe, Barkmail, Warden's Helm, Ember
  Charm, Gale Signet, Dawnglass Circlet, Tidal Mail, Warden Heart, Tide Charm,
  Cinder Edge, Ashen Helm, Tide Pearl, Emberstone, Glowleaf, Earthheart Shard,
  Potion, Aether Tonic.

## 5. New lore added by this blueprint (documented, not silently changed)

New material is needed for a full continent and a full campaign. It is listed
here so the reviewer can approve or veto it before implementation.

| New element | Content | Why it is needed |
| --- | --- | --- |
| Name | **Liora Vane**, Vane's lost daughter | She is central to the story but unnamed today. A name lets NPCs, the Drowning Coast and the Water ending speak about her directly. |
| Motivation detail | The Drowning Tide was caused when the old Wellkeepers sealed the Water Well in anger. **Maren was one of those Wellkeepers.** Vane lost Liora in the flood. | Existing Sera lore already says the city drowned "when the Water Well was sealed in anger". This connects Maren, Sera, Vane and the endings without changing that fact. |
| New continent regions | Hollowmere, Spiral Cloister, Galecliff, Drowning Coast, expanded Sunken Reach and Emberdeep | The Stage 24 map is only the starting valley and the endgame plateau. |
| New characters | 20 new or newly named characters (see document 05a) | Each region needs its own voices and quest givers. |
| New choices | `maren_trust`, `calyx_fate`, `liora_ribbon` | Decisions that change dialogue, region states and the final encounter. Existing choices and their ids are unchanged. |
| Secret-ending rule clarification | The "six promises" that gate the secret ending stay the six existing quests. New side quests add gear, lore and epilogue lines but do not gate the secret ending. | Preserves the current tested secret condition while allowing 18 new side quests. |
| Extended final gate | The final encounter at the Veil Gate requires all four Wellhearts, the Veilwarden Sigil and the Name in the Tide. The sealed *door* to the Veil Gate plateau keeps its current condition (`boss1`, `boss2`, `pearls`). | Gives all four regions a role in the finale without breaking the existing route tests. |
| "Corrupted former guardian" | The Veil Gate boss is still Orsolo Vane, the Veil Magister. In phase 2 he fuses with the stolen ember-core of the **Ashen Warden**, the former Fire guardian. | Reconciles the brief's "corrupted former guardian" with the existing Stage 25 boss, Vane. |

### 5.1 Naming note: Myravel and Veyra

The brief names the setting **Myravel** and the next game **Myravel II:
Convergence**. Existing in-game text says "Veyra was lit by four Aether Wells" and
"the Skyward Temple waits above Veyra". The blueprint treats **Myravel** as the
continent and **Veyra** as the upland heartland that holds Lumen Hollow and the
five original areas. Existing text stays as written. No file, package id
(`com.aetherfall.game`), public asset name or identifier is renamed. The MYRAVEL
rename remains subject to availability checks and approval.
