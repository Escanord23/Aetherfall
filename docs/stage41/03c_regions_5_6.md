# Stage 41 — Region Catalogue (5–6)

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).

---

## R5 — The Spiral Cloister

- **Element:** Veil / shifting ward (cycle-aware). **Chapters:** 7. **Status:**
  planned.
- **Purpose:** The Veil Order stronghold and the key story revelation. It turns
  Vane from a distant threat into a grieving father, reveals the Veil Gate's
  true nature and the four-heart price, and gives the player the Veilwarden
  Sigil needed for the final barrier. It also tests the player's mastery of all
  four elements against a shifting ward.
- **Atmosphere:** Grey-violet stone, spiral-eye mosaics, incense, quiet chanting,
  confession cells, a memorial garden that has been tended in secret. The camp
  outside is noisy and nervous; inside, the Order's certainty curdles into doubt.
- **Hub and settlement:** **Pilgrim's Rest** (`pilgrims_rest`) — a neutral camp
  outside the Cloister gate. Facilities: Brother Ansel's advice, Maeve's
  herbalist stall (potions/tonics), a rest mat, a rumour board, the defector's
  fire.
- **Areas:** `pilgrims_rest` (new hub), `cloister` (new stronghold dungeon
  containing the Eyrie, Confession Hall, Grey Cells, Liora's Memorial Garden and
  the Bell Tower).
- **Landmarks (6):** Spiral Eye mosaic; Liora's Memorial Garden; The Gate Chart;
  Confession Hall; The Eyrie; The Bell Tower.
- **Hidden and optional locations (4):** Grey Cells; Confessor's Garden; Liora's
  Letters; Smuggler's Stair (back route to the Sunken Ruins, `cloister_done`).
- **Shrines (1):** Pilgrim's Rest Shrine (defiled on arrival; purified after the
  Cloister is cleared and the garden is restored).
- **NPCs:** Brother Ansel (defector, quest giver); Maeve the Herbalist (supplies
  and Grey Cells quest); Magistra Calyx (Order leader, boss).
- **Main quest:** The Spiral Eye (`cloister`, new).
- **Side quests (3):** The Defector's Confession (`defector`); The Grey Cells
  (`cells`); Liora's Garden (`cloister_garden`).
- **Puzzles and secrets:** four barrier doors in the Confession Hall need the
  four elements in the order shown by the Gate Chart; the Eyrie lift needs Wind
  to turn its vanes and Earth to hold the counterweight; the Grey Cells need
  Fire to melt locks and Water to cool the old steam pipes; Liora's Garden needs
  Water, Earth and Wind to bloom; the Smuggler's Stair is hidden behind a
  movable shelf (Earth).
- **Region monsters:** Veil Acolyte (shifting veil caster); Greycloak Stalker
  (veil dasher); Penitent Brute (Earth/veil brute); Spiral Wisp (veil spitter);
  plus core variants.
- **Mini-boss:** **Confessor Vey** — Calyx's gaoler and gatekeeper on the Eyrie
  stair. He raises four rotating element shields and calls Spiral Wisps. Each
  shield breaks only to its counter; he is the rehearsal for Calyx.
- **Major boss:** **Magistra Calyx, the Spiral Eye** (Veil, shifting; uses a
  visible four-colour Spiral Ward). While warded to an element she resists
  everything except that element's counter. Phases: one ward with spiral bolts
  and chains; twin wards and two mirror clones; a fast ward cycle with a shrinking
  arena. Fire, Water, Earth and Wind must be switched correctly. Fire beats her
  Wind ward, Water beats Fire, Wind beats Earth and Earth beats Water. See
  document 06.
- **Rewards:** **Veilwarden Sigil** (story key); **Spiral Ward** (new charm that
  slightly improves resistance to the ward you last broke); Liora's Letters;
  320 gold; purified shrine; access to the Sunken Ruins back stair.
- **Connections and unlocks:** Hollowmere <-> Pilgrim's Rest (`hollowmere_done`);
  Pilgrim's Rest <-> Cloister (open); Cloister <-> Sunken Ruins (Smuggler's
  Stair, `cloister_done`).
- **World changes:** the defiled shrine is purified; Grey Cells prisoners return
  to Hollowmere and Tidewatch; the memorial garden can bloom; Brother Ansel's
  lines change from fear to resolve; Pilgrim's Rest gains new stalls; the
  Cloister's inner doors lock after Calyx falls (no respawning enemies inside;
  optional echoes stay in the Gate approach instead); `calyx_fate` changes
  whether she is held at Pilgrim's Rest or exiled to the coast.
- **Story link:** Chapter 7. The Order's records and Liora's letters reveal:
  Vane's daughter drowned in the Drowning Tide; he believes the Veil Gate can
  unmake that day; the gate does not return the dead — it opens onto a veil that
  takes what is carried to it; four Wellhearts are needed to open it fully. Calyx
  wanted a miracle; Vane wants his daughter. The player also learns the Drowning
  Coast exists and that Liora's name is remembered there.

---

## R6 — Galecliff Highlands

- **Element:** Wind. **Chapters:** 8. **Status:** planned.
- **Purpose:** The Wind Well region and the "open road" chapter. It gives the
  Wind element its own guardian and home, explains the secret ending's wish,
  unlocks the boat to the Drowning Coast and adds vertical, movement-based
  exploration using Gale Dash.
- **Atmosphere:** Wide grass on high cliffs, wind-bent trees, hanging gardens,
  kites and wind-harps, cloud shadows racing over stone, a skywatch mirror that
  catches far-off lightning. The air is clean and cold; sound carries strangely.
- **Hub and settlement:** **Windmere** (`windmere`) — a highland town of
  shepherds, harp-makers and skywatchers. Facilities: Ysolde's wind-harp stall,
  the Keeper's loft, a rest hearth, the Windmere Shrine. **Skywatch Tower**
  (`skywatch`) is an outpost hub on the crag.
- **Areas:** `galecliff_moors` (new wilds), `windmere` (new hub), `wind_well`
  (new dungeon), `skywatch` (new optional outpost).
- **Landmarks (6):** Whispering Arch; Skywatch Mirror; Windscar Bridge; Hanging
  Gardens; Kite Altars; Wind Well crag.
- **Hidden and optional locations (4):** Storm Cellar; Kite-maker's Loft;
  Skywatch Vault; Tempest Roost.
- **Shrines (1):** Windmere Shrine.
- **NPCs:** Keeper Halden (Windkeeper, Maren's old friend and rival); Ysolde
  Windharp (harp-maker, kites and feathers); Tarn (shepherd boy, hints and
  flavour); Captain Rhen (skywatch keeper, optional Skywatch guide).
- **Main quest:** The Tempest Stag (`galeheart`, new).
- **Side quests (3):** The Three Kites (`kites`); The Skywatch Mirror
  (`skywatch`); Tempest Feathers (`stagfeather`).
- **Puzzles and secrets:** Gale Dash through three wind currents to reach the
  Wind Well crag; turn three kite altars with Wind and hold their anchors with
  Earth; tune the Skywatch Mirror with Fire (light), Water (reflection) and
  Wind (angle); use Fire to burn storm anchors around the Stag arena; find the
  hidden Storm Cellar by following the harp sound.
- **Region monsters:** Kestrel (Wind dasher with dive attacks); Cloud Jelly
  (Wind slime that floats over gaps); Storm Spitter (Wind spitter with chain
  sparks); Gale Brute (Wind brute); plus core variants.
- **Mini-boss:** **The Kite Warden** — a storm-caller on Stormspine Pass who
  rides the wind lanes and shields herself with kites. Fire burns the kites;
  Earth grounds her lightning; she guards the path to Skywatch.
- **Major boss:** **The Tempest Stag** (Wind; weak to Fire; resists Earth). A
  storm-antlered stag spirit of the Wind Well. Phases: wind-lane charges and
  antler sweeps; storm call with wind pillars, kestrels and three wind-images
  (only the real image casts lightning; Fire burns the false ones); final Eye of
  the Storm with a calm centre and a landing window. See document 06.
- **Rewards:** **Galeheart**; **Skywatch Feather** (new accessory: small dodge
  cooldown reduction); **Windharp Charm** (new accessory); **Gale Mastery**
  (Gale Dash second charge); 340 gold; Windmere shop stock; unlocked boat to
  Saltmere.
- **Connections and unlocks:** Hollowmere (Mirewalk) <-> Galecliff Moors
  (`cloister_done`); Galecliff Moors <-> Windmere (open); Windmere <-> Wind Well
  (open); Galecliff Moors <-> Skywatch (`quest_kites`); Tidewatch <-> Saltmere
  boat (`tide_heart`, `cloister_done`, `gale_heart`).
- **World changes:** kites fly over Windmere; the skywatch mirror turns; the
  storm over the outer coast steadies (enabling the boat); the wind-harp
  soundscape replaces the howl; Halden's lines shift from challenge to respect;
  the Tempest Roost opens for an optional rematch; the Wind Well's crag becomes
  calm.
- **Story link:** Chapter 8. Halden explains that the Wind Well asks for an
  "open road": a wish carried far, three seals remembered and every promise in
  the Hollow kept. The Stag does not try to keep Ayla; it tests whether she will
  keep her word. The Galeheart steadies the sea for Chapter 9. This chapter makes
  the secret ending's philosophy explicit while keeping the three conditions the
  same as today.
