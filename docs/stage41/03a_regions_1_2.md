# Stage 41 — Region Catalogue (1–2)

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Each region is listed in story and implementation order. "Area ids" match
`godot/data/areas.json` or a planned new id. "Status" states what exists today.

---

## R1 — Lumen Hollow Vale

- **Element:** Earth. **Chapters:** 1–3. **Status:** foundation exists (village,
  Whisperwood, Training Yard, three interiors, Gloomroot); needs polish and the
  new side content from Stage 42.
- **Purpose:** The home region and tutorial. It teaches movement, the four
  elements, the advantage cycle, quests, shrines, seals, crafting-adjacent
  gathering, boss telegraphs, and the cost of the old Wellkeeper promise. It is
  the emotional anchor for every ending.
- **Atmosphere:** A green hollow in Veyra with warm lantern light, vegetable
  beds, smoke from the forge-less chimneys, and a forest that feels alive but
  uneasy. After Gloomroot falls, white flowers and moss replace the rot.
- **Hub and settlement:** **Lumen Hollow village** (`village`) with Tobin's
  Trading Post (`tobin_shop`), The Lantern Rest (`lantern_rest`), Elder Maren's
  Cottage (`maren_cottage`) and the Training Yard (`yard`).
- **Areas:** `village`, `yard`, `forest` (Whisperwood, contains the Earth Well),
  `tobin_shop`, `lantern_rest`, `maren_cottage`.
- **Landmarks (7):** Aether Well; Notice Board; Old Waystone; Training Yard
  (dummies and bell); Fallen Log; Cliff Vines; Gloomroot's Stump.
- **Hidden and optional locations (7):** Pip's Grotto; Hidden Stash (village
  chest); Cottage Stash; Lost Button Tin; Mossy Hollow; Whetstone Stash;
  Rootsealed Cache.
- **Shrines (2):** Lumen Hollow Shrine; Whisperwood Shrine.
- **NPCs:** Elder Maren, Tobin the Peddler, Pip, Warden Hask. Ayla is the player.
- **Main quests:** The First Flicker (`flicker`, existing); Promises of the
  Hollow (`promises`, new interlude).
- **Side quests (5):** Glowleaf Gatherer (`glow`, existing); Pip's Hidden Stash
  (`secret`, existing); Hask's Trial (`trial`, existing); The Hollow's Lost
  Things (`nooks`, new); Maren's Garden (`garden`, new).
- **Puzzles and secrets:** burn the Cliff Vines with Fire; wake the Rootsealed
  Cache with Earth; spot hidden chests (hidden chests reveal when close); solve
  the three village seals as part of the secret-ending path; light the Lantern
  Watch posts with Fire (side objective in `garden`/`nooks`); use the Aether Well
  to record the wish that colours every ending.
- **Region monsters:** Thornling (Earth brute), Mossback (Earth slime), Gloom
  Moth (Wind spitter), plus Earth/Wind/Water/Fire slime, spitter, dasher and
  brute variants.
- **Mini-boss:** **Bramble Sentinel** — a thorn-bound root construct in the
  Whisperwood clearing that guards the sealed Earth path. Teaches elemental
  weakness (Wind > Earth), telegraphed root slams and adds during the wave.
- **Major boss:** **Gloomroot** (`gloomroot`, existing, Earth; weak to Wind). A
  bark titan with a violet spiral eye; root slams, thorn fans, bloom bursts,
  burrowing and eruptions; two phases. Defeat gives the Earthheart Shard, the
  Rootscythe, 100 gold and the truth about the Veil Order.
- **Rewards:** Earthheart Shard, Rootscythe, Barkmail, Warden's Helm, Ember
  Charm, Gale Signet, Dawnglass Circlet, Hearth Pendant, Potions, Tonics, Glowleaf
  lanterns, 20–150 gold per quest.
- **Connections and unlocks:** Lumen Hollow <-> Whisperwood (open); Lumen Hollow
  <-> Training Yard and the three interiors (open); Whisperwood <-> Sunken Ruins
  and Cinder Caverns (requires `boss1`); Lumen Hollow <-> Hollowmere west road
  (requires `road_west`, opened in Chapter 6 after `boss1` and `boss2`).
- **World changes:** lanterns brighten after Gloomroot; Tobin's market glows
  after Glowleaf Gatherer; the grotto opens; the notice board updates; the old
  waystone changes; gardens bloom; the Aether Well shows the wish colour; after
  each ending the village lines and the notice board change (already implemented
  for the current slice).
- **Story link:** Chapter 1-3. Gloomroot's spiral mark introduces the Veil Order.
  Maren's journal and the Chapter 3 conversation reveal the old seal and set up
  the stance choice. The three seals and the wish feed the secret ending.

---

## R2 — The Sunken Reach

- **Element:** Water. **Chapters:** 4. **Status:** planned. Sunken Ruins exists;
  Tidewatch Landing, Bell Deeps and Saltwind Shallows are new.
- **Purpose:** The Water Well region. It turns Sera's quiet scholarship into
  action, shows the drowned city's grief, introduces Tidewatch as a second
  settlement, and opens the route to the Veil Gate plateau.
- **Atmosphere:** Rain on salt-bleached stone, shallow water mirroring broken
  columns, slow blue light under the surface, bell-ropes swaying in drowned
  belfries. Quiet, sad and beautiful; danger comes from tides and echoes rather
  than fire.
- **Hub and settlement:** **Tidewatch Landing** (`tidewatch`) — a salvager
  outpost built on the shore beside Sera's camp. It grows from a camp to a
  working landing after the Water Well is quieted. Facilities: salvage shop,
  bunkhouse, ferry dock, water-rune board.
- **Areas:** `ruins` (existing Sunken Ruins, Water Well entrance), `tidewatch`
  (new hub), `bell_deeps` (new dungeon, Water Well cistern), `saltwind` (new
  optional shallows).
- **Landmarks (6):** The Sealed Gate; Drowned Bell Tower; Pearl Pools; Broken
  Span; Saltwind Shallows; Tidewatch Beacon.
- **Hidden and optional locations (5):** Tideworn Locket; Drowned Offering;
  Rune-sealed Cache; Saltwind Pearl Caves; Tide Observers' Vault.
- **Shrines (1):** Sunken Ruins Shrine (existing).
- **NPCs:** Archivist Sera (existing); Bram Tidewatch (salvage captain); Dockmaster
  Fen (ferryman); Nia, a young pearl diver (quest helper and dialogue).
- **Main quest:** The Drowned Bell (`waterheart`, new). It requires the existing
  quest **Echoes of the Deep** (`pearls`).
- **Side quests (4):** Echoes of the Deep (`pearls`, existing); Tidewatch Rising
  (`tidewatch`); The Tideworn Locket (`locket`); Still the Small Bells (`bells`).
- **Puzzles and secrets:** collect three Tide Pearls from the Pearl Pools; place
  them in the Tide Observers' sockets to open the descent to Bell Deeps; use
  Water to fill sluice basins and raise the Broken Span, Earth to break cracked
  sea-walls, Fire to dry flooded braziers and Wind to clear sea-mist; solve the
  Tidebound rune chest; find the Saltwind caves by following the low-tide marks.
- **Region monsters:** Drowned Echo (Water spitter that repeats a delayed bolt);
  Bell Jelly (Water slime that pulses a slowing ring); Reef Dasher (Water
  dasher); Salt Brute (Water brute); plus core elemental variants.
- **Mini-boss:** **Tidebound Sentinel** — a drowned knight fused into the Bell
  Deeps gate, with a shield that only Earth can crack. Teaches Earth > Water and
  the Stone Guard burst.
- **Major boss:** **The Drowned Bell** (Water; weak to Earth; resists Fire). A
  vast sunken bell with the city's last bell-ringer bound inside. Three phases:
  tolling shockwaves; a choir of three bell jars that must be silenced to expose
  the clapper; a final rotating tide with a single Earth window. See document
  06.
- **Rewards:** Tidal Heart; Tide Charm (existing); Tidal Mail (existing rune
  chest); **Tidecaller Crest** (Water mastery upgrade: Tidal Wave gains one
  extra crest); 200 gold; Tidewatch shop stock; new accessory from the Saltwind
  vault.
- **Connections and unlocks:** Sunken Ruins <-> Whisperwood (existing, `boss1`);
  Sunken Ruins <-> Tidewatch Landing (open once the ruins are reached); Sunken
  Ruins <-> Bell Deeps (`quest_pearls`); Tidewatch <-> Saltwind (`tide_heart`);
  Tidewatch <-> Hollowmere ferry (`road_west`); Tidewatch <-> Saltmere boat
  (`tide_heart`, `cloister_done`, `gale_heart`); Sunken Ruins <-> The Veil Gate
  (`veilgate_open`); Sunken Ruins <-> The Spiral Cloister back stair
  (`cloister_done`).
- **World changes:** the water settles after the Drowned Bell; the city's spire
  bell stops tolling; Tidewatch gains a shop and bunkhouse; the Sealed Gate's
  Order scratches dim as the pearls sing; the sunken street reveals new paths;
  Sera's lines and the tide-warning board update.
- **Story link:** Chapter 4. Sera's pearls prove the Veil Order came here before
  Ayla. The Drowned Bell was the city's guardian; the city drowned when the
  Water Well was sealed in anger. Sera joins the journey as chronicler. The quieted
  Water Well lets the Sealed Gate open alongside the Emberheart and the pearls.

Stage 47 areas: nerathis nerathis_library nerathis_palace pearlhaven oldwater hidden_quarter drowned_sanctum sanctum_deep sanctum_core
