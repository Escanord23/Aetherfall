# Stage 41 — Main Quest Catalogue (10)

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Each entry lists the start, requirements, objectives, choices, rewards,
consequences and ending effects. Reward item ids in backticks are existing
items unless marked new. Side quests are in document 05c.

## Quest system rules

- Existing quest ids and names are frozen: `flicker`, `glow`, `secret`, `trial`,
  `pearls`, `embers`.
- Main quests run in chapter order; each must exist when its chapter opens.
- Side quests use the same accept/defer flow as today; new quests add
  `quest_<id>` choice records only where a deferral changes dialogue.
- The six **promise quests** are `flicker`, `glow`, `secret`, `trial`, `pearls`
  and `embers`. They are the only quests that gate the secret ending.
- "Ending effect" says whether a quest affects the main story, an ending
  option, or only epilogue/affinity text.

## Main quests

### 1. `flicker` — The First Flicker (existing)
- **Start:** Elder Maren in Lumen Hollow (quest offer).
- **Chapter / region:** 2 / R1. **Requires:** nothing.
- **Objectives:** speak with Maren; go east to Whisperwood; cleanse Gloomroot;
  return to Maren for the turn-in.
- **Choices:** accept / defer (existing `quest_flicker` record); the turn-in is
  the existing completion flow.
- **Rewards:** 150 gold, 2 Potions, Barkmail; boss also gives Earthheart Shard,
  Rootscythe and 100 gold.
- **Consequences:** thorns open Sunken Ruins and Cinder Caverns; Maren reveals
  the Veil Order and Vane's loss; the stance question opens.
- **Ending effect:** main story; promise quest; affinity Earth.

### 2. `promises` — Promises of the Hollow (new interlude)
- **Start:** Elder Maren after the Gloomroot turn-in (existing stance talk is
  the first objective).
- **Chapter / region:** 3 / R1. **Requires:** `flicker`.
- **Objectives:** hear Maren's account of the old promise; choose `vane_stance`;
  answer `maren_trust`; optionally make the Aether Well wish; optionally solve
  the three seals; speak with the villagers about their promises (optional
  leads).
- **Choices:** `vane_stance` (permanent); `well_wish` (permanent, optional but
  recorded); `maren_trust` (new, permanent); accept / defer for the optional
  leads.
- **Rewards:** 40 gold and 1 Tonic; the wish's visual blessing at the Aether
  Well; the seals' caches stay available.
- **Consequences:** records the stance and trust that colour every ending;
  unlocks Chapter 4; Maren's later lines and Hask's defence change.
- **Ending effect:** main story; affinity Earth (truth / forgive / lanterns),
  Water (words / together / tide), Fire (blade / harsh / ember); Wind affinity
  comes from the existing Wind choices and does not depend on this quest.

### 3. `waterheart` — The Drowned Bell (new)
- **Start:** Archivist Sera at the Sunken Ruins after `pearls` is complete.
- **Chapter / region:** 4 / R2. **Requires:** `pearls` (the existing quest).
- **Objectives:** deliver the three Tide Pearls to Sera; open the descent to
  Bell Deeps; pass the Tidebound Sentinel; quiet the Drowned Bell; take the
  Tidal Heart.
- **Choices:** accept / defer (Sera dialogue).
- **Rewards:** Tidal Heart (key item), Tidecaller Crest (Water mastery: one
  extra Tidal Wave crest), 200 gold.
- **Consequences:** the Water Well stills; Tidewatch Landing gains its shop and
  bunkhouse; Sera joins the camp; the Sealed Gate's keystone lights one third;
  Sera's and Bram's lines change.
- **Ending effect:** main story; campaign prerequisite; affinity Water.

### 4. `fireheart` — The Ashen Warden (new)
- **Start:** Ashe at the Cold Forge in Cinder Caverns after `embers` is complete.
- **Chapter / region:** 5 / R3. **Requires:** `embers` (existing quest).
- **Objectives:** relight the forge (from `embers`); enter the Warden arena;
  quell the Ashen Warden through three phases; take the Emberheart and the
  Warden Heart.
- **Choices:** accept / defer.
- **Rewards:** Warden Heart (existing, auto-equipped), Emberheart (key item),
  180 gold, Forgefire Anvil (repair/craft point).
- **Consequences:** the forge roars; Ember Forge becomes a working hub; the
  siphons and the stolen core are revealed; with `boss1` and `quest_pearls`,
  `veilgate_open` opens the plateau; `road_west` is written next.
- **Ending effect:** main story; campaign prerequisite; affinity Fire.

### 5. `hollowmere` — The Hollowmere Road (new)
- **Start:** Guildmaster Brann Oakhand in Hollowmere.
- **Chapter / region:** 6 / R4. **Requires:** `waterheart`, `fireheart`
  (the west road opens after both first Wells are quieted).
- **Objectives:** reach Hollowmere; meet Brann and Keeper Odile; solve the
  four-element lock on the Spoked Bridge; cross the Mirewalk; enter the Old
  Wellkeeper Hall; still the Mirebound Colossus; take the Gatewright's Token.
- **Choices:** accept / defer; the optional `ledger`, `bridge`, `lighthouse`
  quests change rewards and dialogue.
- **Rewards:** Gatewright's Token (key item), Oathkeeper's Signet (new
  accessory), 300 gold.
- **Consequences:** Hollowmere allies with Ayla; the Drowned Archive reveals the
  old seal and Maren's role; the ferry loop opens; `road_west`, `boss4` and
  `hollowmere_done` are recorded; Maren's confrontation scene plays.
- **Ending effect:** main story; affinity Earth; epilogue lines in every ending
  for the restored archive.

### 6. `cloister` — The Spiral Eye (new)
- **Start:** Keeper Odile's referral / Brother Ansel at Pilgrim's Rest.
- **Chapter / region:** 7 / R5. **Requires:** `hollowmere` (and
  `hollowmere_done`).
- **Objectives:** reach Pilgrim's Rest; enter the Spiral Cloister; open the four
  Confession Hall doors in Gate Chart order; climb the Eyrie; defeat Confessor
  Vey; defeat Magistra Calyx; choose `calyx_fate`; take the Veilwarden Sigil and
  Liora's Letters.
- **Choices:** accept / defer; `calyx_fate` = `custody` (held at Pilgrim's Rest)
  or `release` (sent to Saltmere to tend the chapel).
- **Rewards:** Veilwarden Sigil (key item), Spiral Ward (new charm), 320 gold,
  Liora's Letters (lore item).
- **Consequences:** the Cloister clears; the shrine can be purified; prisoners
  can return; the garden can bloom; the Galecliff trail and Smuggler's Stair
  open; Vane's plan, Liora's name and the gate's truth are revealed.
- **Ending effect:** main story; campaign prerequisite (`spiral_sigil`);
  affinity Water (custody/release are earth/water lean); epilogue lines.

### 7. `galeheart` — The Tempest Stag (new)
- **Start:** Keeper Halden in Windmere.
- **Chapter / region:** 8 / R6. **Requires:** `cloister` (`cloister_done`).
- **Objectives:** reach Windmere; read Halden's map; ride the wind currents to
  the Wind Well crag; calm the Tempest Stag through three phases; take the
  Galeheart.
- **Choices:** accept / defer.
- **Rewards:** Galeheart (key item), Skywatch Feather (new accessory), Gale
  Mastery (Gale Dash second charge), 340 gold.
- **Consequences:** the highland storm steadies; the Saltmere boat can sail;
  Halden's "open road" conversation opens the secret-ending philosophy; kites
  and the skywatch mirror can be restored through side quests.
- **Ending effect:** main story; campaign prerequisite (`gale_heart`); affinity
  Wind; enriches the secret ending's epilogue.

### 8. `drownedcoast` — The Name in the Tide (new)
- **Start:** Cormorant at the Saltmere jetty / Old Marrow in Saltmere.
- **Chapter / region:** 9 / R7. **Requires:** `galeheart` and the Saltmere boat
  (`tide_heart`, `cloister_done`, `gale_heart`).
- **Objectives:** sail from Tidewatch to Saltmere; cross the Drowning Shore;
  meet the Black Boatman; enter the Chapel of the Tide; quiet the Mourning Tide;
  learn Liora's name; find Liora's Ribbon; choose `liora_ribbon`.
- **Choices:** accept / defer; `liora_ribbon` = `return` (give the ribbon to
  Vane at the gate), `keep` (carry it through the gate), or `leave` (place it on
  the Name-Stone).
- **Rewards:** Name in the Tide (key item/flag `tide_name`), Liora's Ribbon (key
  item), Tide of Names (Water mastery), 360 gold.
- **Consequences:** the final barrier has every requirement; Saltmere stills;
  the Name-Stone gains Liora's name; Vane's phase 2 dialogue and weak window
  change by ribbon; Sera and Elowen lines change.
- **Ending effect:** main story; campaign prerequisite (`tide_name`); affinity
  Water (return/leave lean) and epilogue lines in Water and Wind endings.

### 9. `veilgate` — The Veil Gate (new)
- **Start:** Maren at Last Step Camp when the four hearts and sigil answer the
  menhirs (automatic story quest).
- **Chapter / region:** 10 / R8. **Requires:** `drownedcoast`, `waterheart`,
  `fireheart`, `hollowmere`, `cloister`, `galeheart` (all four hearts, sigil and
  name).
- **Objectives:** present the four Wellhearts and Veilwarden Sigil at the gate;
  break the final barrier; defeat the Ashen Shade; defeat Orsolo Vane (phase 1);
  defeat the Corrupted Guardian (phase 2); open the Skyward Stair.
- **Choices:** the existing stance and `liora_ribbon` shape dialogue and phase 2
  openings; no new permanent choice.
- **Rewards:** 250 gold, Veilwarden's Ember (new accessory), `boss3`, the
  Skyward Stair.
- **Consequences:** Last Step Camp gathers the companions; Vane's final
  condition follows the ending; the temple altar wakes.
- **Ending effect:** main story; required for every ending.

### 10. `wellheart` — The Wellheart Choice (new)
- **Start:** discovery at the Wellheart Altar in the Skyward Temple.
- **Chapter / region:** 11 / R8-temple. **Requires:** `veilgate` (`boss3`).
- **Objectives:** climb the Skyward Stair; read the Wellheart Tablet and shrine
  tablet; choose an ending at the altar (or step back).
- **Choices:** the four ending options, with the Wind option visible only under
  the secret conditions; "Step back" leaves the choice open.
- **Rewards:** the chosen ending, its cinematic, its timeline record and its
  world state; progress toward the Wellheart Vault.
- **Consequences:** sets `ending` and `ended`; records the ending event; updates
  village/region lines; preserves all earlier timelines.
- **Ending effect:** main story; this is the ending choice itself.
