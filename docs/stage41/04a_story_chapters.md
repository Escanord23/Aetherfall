# Stage 41 — Main Story, Chapter by Chapter

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Chapter locks, quest ids, regions and bosses referenced here are defined in the
other documents. Chapters 1–5 keep the existing opening, lore and quests intact;
new material extends them.

## Story spine

Myravel is lit by four Aether Wells. A thousand years of Wellkeepers kept them
with song, not swords. When the Water Well was sealed in anger, a city drowned —
the Sunken Reach — and Magister Orsolo Vane lost his daughter **Liora** in the
Drowning Tide. Vane and his Veil Order now harvest the guardian hearts of the
Wells to open the Veil Gate and undo that day. Ayla, the last apprentice
Wellkeeper who can still call all four elements, must quiet each guardian, learn
what the gate truly is, and decide what to carry to it. The gate does not return
the dead. It only opens onto the veil. The four endings are four honest answers
to what Ayla does with that truth.

## Chapter table

| # | Chapter | Regions | Main quest | Key encounter | Unlock at end |
| --- | --- | --- | --- | --- | --- |
| 1 | The Lanterns Go Out | R1 | `flicker` (start) | Tutorial; Hask; Pip's stories | Whisperwood |
| 2 | The First Flicker | R1 | `flicker` (finish) | Gloomroot | `boss1`: Sunken Ruins, Cinder Caverns |
| 3 | Echoes in the Hollow | R1 | `promises` | Stance choice; seals; wish | `vane_stance`; Aether Well wish; Chapter 4 |
| 4 | The Sunken Reach | R2 | `waterheart` (`pearls`) | Tidebound Sentinel; Drowned Bell | `tide_heart`, `quest_pearls`; Tidewatch |
| 5 | Emberdeep | R3 | `fireheart` (`embers`) | Slag Warden; Ashen Warden | `boss2`, `veilgate_open`; west road next |
| 6 | The Hollowmere Road | R4 | `hollowmere` | Bogmaw; Mirebound Colossus | `road_west`, `hollowmere_done`; west road/ferry |
| 7 | The Spiral Eye | R5 | `cloister` | Confessor Vey; Magistra Calyx | `cloister_done`, `spiral_sigil`; Galecliff trail |
| 8 | The Windward Road | R6 | `galeheart` | Kite Warden; Tempest Stag | `gale_heart`; Saltmere boat |
| 9 | The Name in the Tide | R7 | `drownedcoast` | Black Boatman; Mourning Tide | `tide_name`; final barrier ready |
| 10 | The Veil Gate | R8 | `veilgate` | Ashen Shade; Orsolo Vane / Corrupted Guardian | `boss3`; Skyward Stair |
| 11 | The Wellheart | R8 | `wellheart` | Wellheart Altar choice | Ending timeline recorded |

## Detailed chapters

### Chapter 1 — The Lanterns Go Out

- **Opening (existing, preserved):** "Veyra was lit by four Aether Wells..."
  The four-well prologue, Ayla's introduction as the last apprentice who can call
  every element, and the control hints stay as written.
- **Events:** the lanterns of Lumen Hollow dim. Maren asks Ayla to go to
  Whisperwood. Tobin asks for Glowleaves; Pip shares her secret about sparks
  behind the cliff vines; Hask offers his Trial. The Training Yard opens.
- **Introductions:** Ayla, Maren, Tobin, Pip, Hask. Each has three layers of
  dialogue: quest, lore and a reactive line.
- **Discoveries:** the Aether Well accepts a wish; shrines heal and save; hidden
  chests glimmer when close; the three seals exist (root, tide, ember).
- **Quests:** `flicker` starts; `glow`, `secret`, `trial` available; `nooks`
  available from Pip; the wish is optional.
- **Transitions:** the east gate to Whisperwood is open. The west and south
  roads are visibly overgrown. The chapter ends when Gloomroot is cleansed.

### Chapter 2 — The First Flicker

- **Events:** Ayla enters Whisperwood, learns the advantage cycle in practice
  (Wind cuts the Earth guardian), finds Pip's Fire vines, the rootseal and the
  Old Waystone. The Gloomroot fight ends with the violet spiral eye on its bark.
- **Boss:** Gloomroot. Rewards: Earthheart Shard, Rootscythe, 100 gold and the
  completed `flicker` turn-in with Maren.
- **Discoveries:** the rot is the Veil Order's work; Vane lost a daughter to the
  Drowning Tide and wants the Veil Gate; "this was only the first flicker."
- **Character development:** Maren grieves the forest she could not tend; Peter
  Hask admits the grey cloaks came through two winters ago and that he "almost
  pitied" Vane.
- **Quests:** `flicker` complete; `glow`, `secret`, `trial` still available with
  new lore lines; `pearls` and `embers` become reachable.
- **Unlocks:** `boss1` opens Sunken Ruins and Cinder Caverns. The notice board
  and Old Waystone update. Thorn barriers visibly wither.
- **Transition:** Maren's post-Gloomroot conversation triggers the stance
  question (`vane_stance`) in Chapter 3. The pained earth of Whisperwood begins
  to flower.

### Chapter 3 — Echoes in the Hollow

- **Events:** Maren tells Ayla the old Wellkeeper promise and admits the old
  order once sealed the Water Well in anger. Ayla answers with her stance:
  *blade* ("steel to steel"), *words* ("reach the father before the magister"),
  *truth* ("show him what the Wells truly hold") or *unsure*. She may make the
  Aether Well wish (`lanterns`, `tide`, `ember` or `wind`). The three seals can
  be solved. The villagers' promises are available.
- **Choices:** `vane_stance` (permanent, advisory affinity), `well_wish`
  (permanent, advisory affinity), `maren_trust` later in this chapter after the
  first admission (forgive / together / harsh), quest accept/defer records.
- **Quests:** `promises` (main interlude: hear Maren, choose stance, optionally
  wish and solve seals); `nooks` and `garden` unlock. The original six promise
  quests remain the secret-ending set.
- **Discoveries:** the seals are "remembered" by the road; the tablet line about
  the wind ("a wish carried far, three seals remembered, and every promise in
  the Hollow kept") becomes a real player checklist.
- **Character development:** Maren's guilt; Pip's wish to be a Wellkeeper; Tobin
  worries about the west road; Hask's old service under Vane comes out.
- **Transitions:** Chapter 4 opens. The story does not force the side quests;
  their choices are recorded and later quoted.

### Chapter 4 — The Sunken Reach

- **Events:** Ayla travels through the east gate to the Sunken Ruins and meets
  Archivist Sera. The Water Well sleeps; the Sealed Gate's keystone carries
  fresh spiral scratches. Sera asks for three Tide Pearls. Ayla explores the
  Pearl Pools, finds the Tide Observers' vault and unlocks Bell Deeps.
- **NPCs:** Sera; Bram Tidewatch; Dockmaster Fen; Nia.
- **Mini-boss / boss:** Tidebound Sentinel at the Bell Deeps gate, then the
  Drowned Bell in the cistern. The Bell is calmed, not destroyed; the Water Well
  settles.
- **Discoveries:** the city was a city of Wellkeepers; it drowned when the Water
  Well was sealed in anger; the Order came here seeking the Tidal Heart; the
  Drowned Bell was the last guardian. Sera decides to write every name down.
- **Quests:** `pearls` (complete), `waterheart` (main), `tidewatch`, `locket`,
  `bells`.
- **Unlocks:** `tide_heart`, `quest_pearls`; Tidewatch grows; Saltwind opens.
- **Transition:** Sera joins the camp at Tidewatch. The Sealed Gate lights one
  third of its keystone. Chapter 5 is open.

### Chapter 5 — Emberdeep

- **Events:** Ayla descends into Cinder Caverns, meets Ashe at the Cold Forge and
  gathers Emberstones. The forge relights, the Emberfall Mine opens, and the
  Order's siphons are found draining the guardian. Ayla quells the Ashen Warden.
- **NPCs:** Ashe; Foreman Dalk; Rilla.
- **Mini-boss / boss:** Slag Warden (optional, Emberfall Mine) and the Ashen
  Warden (three phases, existing frames extended). The final phase shows the
  siphon and the stolen ember-core.
- **Discoveries:** Fire is the first Well; the Order came here first; Gloomroot
  was a test; Vane is binding guardian hearts to the gate. The Emberheart is the
  core Vane later uses.
- **Quests:** `embers` (complete), `fireheart` (main), `siphon`, `miners`.
- **Unlocks:** `boss2`, `quest_embers`, `veilgate_open` (with `boss1` and
  `quest_pearls`). Ember Forge becomes a working hub. The Veil Gate plateau can
  be visited, but the final barrier is closed.
- **Transition:** Maren's road writ (`road_west`) opens the west road out of
  Lumen Hollow, setting up Chapter 6. The notice board marks the first two Wells
  quiet.

### Chapter 6 — The Hollowmere Road

- **Events:** Ayla enters Hollowmere, meets Guildmaster Brann Oakhand, Keeper
  Odile, Merchant Ilsa and Rook. The Spoked Bridge's four-element lock is the
  first combined puzzle. The Guild Ledger exposes the Order's purchases. In the
  Old Wellkeeper Hall, the Drowned Archive reveals the truth: the Wellkeepers
  sealed the Water Well in anger, the city drowned, and Maren was one of the
  sealers. The Mirebound Colossus stirs; Ayla stills it and takes the
  Gatewright's Token.
- **NPCs:** Brann, Odile, Ilsa, Rook. Tobin has a homecoming scene with Brann.
- **Mini-boss / boss:** Bogmaw (Mirewalk) and the Mirebound Colossus (Old Hall).
- **Discoveries:** the old promise; Maren's past; the Gatewright's Token;
  Vane's daughter's name is close, but the Hall record is damaged. Odile says the
  Cloister keeps the rest.
- **Quests:** `hollowmere` (main), `ledger`, `bridge`, `lighthouse`.
- **Unlocks:** `road_west` in practice (bridge, ferry), `boss4`,
  `hollowmere_done`; Pilgrim's Rest road.
- **Transition:** Maren's confrontation scene (`maren_trust` deepens; dialogue
  changes). The world now knows what the old order did. Chapter 7 opens.

### Chapter 7 — The Spiral Eye

- **Events:** Ayla reaches Pilgrim's Rest and Brother Ansel, then enters the
  Spiral Cloister. The Gate Chart teaches the four-door order. The Grey Cells and
  Liora's Memorial Garden can be opened or restored. Ayla climbs the Eyrie,
  defeats Confessor Vey and confronts Magistra Calyx. Calyx's Spiral Ward forces
  her to switch elements mid-fight. On defeat, Ayla chooses `calyx_fate` (custody
  or exile), takes the Veilwarden Sigil and reads Liora's letters.
- **NPCs:** Ansel, Maeve, Calyx.
- **Mini-boss / boss:** Confessor Vey, Magistra Calyx.
- **Discoveries:** Vane's full plan; Liora's name; the gate does not return the
  dead; four hearts open the gate; the Drowning Coast remembers her. Ansel's
  testimony connects the Order's early ideal to the present horror.
- **Quests:** `cloister` (main), `defector`, `cells`, `cloister_garden`.
- **Unlocks:** `cloister_done`, `spiral_sigil`; Galecliff trail and Smuggler's
  Stair; the Saltmere rumour.
- **Transition:** Odelie/Ansel point north to the Wind Well. Halden's letter
  says the wind keeps the road open. Chapter 8 opens.

### Chapter 8 — The Windward Road

- **Events:** Ayla reaches Windmere, meets Keeper Halden, Ysolde and Tarn.
  Gale Dash and wind currents climb to the Wind Well. The three kite altars and
  the Skywatch Mirror teach the Wind puzzles. The Tempest Stag tests Ayla's
  promise; once calmed it gives the Galeheart without being owned.
- **NPCs:** Halden, Ysolde, Tarn, Captain Rhen.
- **Mini-boss / boss:** Kite Warden (Stormspine Pass), Tempest Stag.
- **Discoveries:** the Wind Well "asks for an open road": a wish carried far,
  three seals remembered and every promise kept. Halden reveals Maren left the
  Wellkeepers to tend a single village instead of a continent, and that this was
  not cowardice.
- **Quests:** `galeheart` (main), `kites`, `skywatch`, `stagfeather`.
- **Unlocks:** `gale_heart`; the storm over the outer coast steadies and the
  Saltmere boat can sail.
- **Transition:** Ayla sails from Tidewatch with Cormorant. Chapter 9 opens.

### Chapter 9 — The Name in the Tide

- **Events:** Ayla reaches Saltmere, meets Old Marrow and Sister Elowen, walks
  the Drowning Shore and is stopped by the Black Boatman. She enters the Chapel
  of the Tide, faces the Mourning Tide, hears Liora's last memory and learns the
  name **Liora Vane**. She finds Liora's Ribbon and chooses `liora_ribbon`
  (return to Vane / keep until the gate / leave at the Name-Stone). The twelve
  names can be carved into the Name-Stone.
- **NPCs:** Old Marrow, Sister Elowen, Cormorant.
- **Mini-boss / boss:** Black Boatman, Mourning Tide.
- **Discoveries:** the Drowning Tide was the Wellkeepers' own act; Liora died
  asking that no one else drown; Vane's grief is real; the gate only opens onto
  the veil. The player's stance and Maren's trust are tested in dialogue.
- **Quests:** `drownedcoast` (main), `names`, `ribbon`.
- **Unlocks:** `tide_name`; the final barrier now has every requirement except
  the last three chapters. Saltmere stills.
- **Transition:** Ayla returns to the Veil Gate. The four hearts and the sigil
  answer the menhirs. Chapter 10 opens.

### Chapter 10 — The Veil Gate

- **Events:** At the Veil Gate, the four hearts and the Veilwarden Sigil break
  Vane's barrier. The Ashen Shade tests the ember-core. Vane makes his case:
  he wants Liora back; the gate is the only door that might open. His first phase
  is the Veil Magister; at half health he draws the stolen ember-core and becomes
  the Corrupted Guardian. Ayla's stance changes the dialogue and openings:
  - `blade` — a harder physical duel, fewer talk openings, Vane respects steel.
  - `words` — Ayla can reach the father; with `liora_ribbon` returned or kept,
    Vane hesitates and phase 2 exposes a longer weak window.
  - `truth` — showing him what the Wells hold opens truth weak points and
    changes the epilogue line.
  - `unsure` — the standard fight; Vane's fall is quieter.
  The fight ends with Vane defeated; the Skyward Stair opens.
- **Mini-boss / boss:** Ashen Shade, Orsolo Vane / Corrupted Guardian.
- **Discoveries:** the gate opens onto the veil; it takes what is carried to it;
  the old promise was a mercy, not a prison. Vane's final condition follows the
  ending epilogue.
- **Quests:** `veilgate` (main), `echoes` (after `boss3`).
- **Unlocks:** `boss3`; Last Step Camp; Skyward Temple.
- **Transition:** the companions gather at Last Step Camp for the epilogue.
  Chapter 11 opens at the Wellheart Altar.

### Chapter 11 — The Wellheart

- **Events:** Ayla climbs the Skyward Stair, reads the Wellheart Tablet and the
  shrine tablet, and chooses at the Wellheart Altar. Three rings are always lit
  (Earth, Water, Fire). The fourth ring lights only when the secret conditions
  hold. The chosen ending plays, records its timeline, and changes the world
  state, the village and the companion lines.
- **Altar text:** keeps the existing intro and the existing "you have stood
  here before" line when repeating an ending.
- **Quests:** `wellheart` (main).
- **Endings:** see document 04b. All four timelines stay in one save; the
  Wellheart Vault opens after all four exist.
- **Transition:** the epilogue leads to **Myravel II: Convergence**: each
  timeline is a separate world with its own world tone, cast and choices, and
  all four remain valid.
