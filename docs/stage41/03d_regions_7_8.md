# Stage 41 — Region Catalogue (7–8)

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).

---

## R7 — The Drowning Coast

- **Element:** Water (grief and memory). **Chapters:** 9. **Status:** planned.
- **Purpose:** The emotional heart of the story. It names Liora Vane, shows what
  the Drowning Tide took, and gives Ayla something to carry to the Veil Gate. It
  is the region that makes Vane's grief real without excusing his plan. Its
  reward changes the final encounter and the Water ending.
- **Atmosphere:** A grey storm shore, black rocks, a half-drowned chapel, tide
  pools holding names, a single ribbon tree, a fishing hamlet that leaves a lamp
  lit for people who never came home. Rain, distant bells, gulls. Quiet and
  heavy, then still.
- **Hub and settlement:** **Saltmere** (`saltmere`) — a small fishing hamlet
  with a jetty, a smokehouse, the keeper's cottage and the Name-Stone. Facilities:
  rest hearth, Sister Elowen's chapel supplies, ferry back to Tidewatch.
- **Areas:** `saltmere` (new hub), `drowning_shore` (new wilds), `chapel_tide`
  (new dungeon), `tidelock_vault` (new optional vault).
- **Landmarks (6):** Name-Stone; Liora's Cove; Ribbon Tree; The Black Boat;
  Chapel Nave; Tidelock.
- **Hidden and optional locations (4):** Liora's Cove; Tidelock Vault; Chapel
  Crypt; Ribbon Tree (the ribbon itself is found in the Cove; the tree is where
  the hamlet leaves tokens).
- **Shrines (1):** Saltmere Shrine (in the Chapel porch).
- **NPCs:** Old Marrow (fisherman who found the ribbon; quest giver); Sister
  Elowen (chapel keeper, has kept Liora's name for years); Cormorant (the
  boatman who ferries Ayla across the tide).
- **Main quest:** The Name in the Tide (`drownedcoast`, new).
- **Side quests (2):** The Twelve Names (`names`); Liora's Ribbon (`ribbon`).
- **Puzzles and secrets:** read the tide tables to find the safe path; use Water
  to still the flooded nave, Earth to raise the Name-Stone steps, Wind to part
  the sea-mist and Fire to light the boat's beacon; find the Tidelock Vault by
  matching the twelve names to the twelve lock teeth; the Chapel Crypt hides
  Sera's family record.
- **Region monsters:** Drowned Sailor (Water brute with slow, heavy swings);
  Siren (Water spitter whose song slows the player); Riptide Slime (Water slime
  that pulls); Grief Wisp (veil spitter that echoes the player's last special);
  plus core variants.
- **Mini-boss:** **The Black Boatman** — the ferryman of the drowned, who rows
  the shore road and asks travellers for a name before he lets them pass. His
  lantern is Fire; his oar passes through Earth; Water reveals his true boat.
  He is calmed, not killed.
- **Major boss:** **The Mourning Tide** (Water; weak to Earth; resists Fire).
  Not a monster but a tide full of memory. Phases: Memory Wave with gaps and
  voices; The Drowning with rising water, pews as safe ground and undercurrent
  pulls; Still Water, where the tide kneels and shows Liora's last memory. Earth
  calms the water; the Name-Stone and Liora's Ribbon open the pacifist end of
  the fight. See document 06.
- **Rewards:** **Name in the Tide** (`tide_name`); **Liora's Ribbon** (key item);
  **Tide of Names** (Water mastery: Tidal Wave heals a little when it passes
  through an ally-free wave); **Ribbon of the Tide** (new accessory); 360 gold.
- **Connections and unlocks:** Tidewatch <-> Saltmere boat (`tide_heart`,
  `cloister_done`, `gale_heart`); Saltmere <-> Drowning Shore (open); Drowning
  Shore <-> Chapel of the Tide (open); Chapel <-> Tidelock Vault (`quest_ribbon`).
- **World changes:** the tide stills after the Mourning Tide; the chapel lights
  return; the Name-Stone gains Liora's name; Saltmere's lamps burn steady; Old
  Marrow and Sister Elowen change their lines; if the ribbon is returned or
  placed on the ribbon tree, a new line appears in Vane's final encounter and in
  the Water and Wind endings.
- **Story link:** Chapter 9. Ayla learns Liora's name and the day she drowned.
  The Drowning Tide happened because the Wellkeepers sealed the Water Well in
  anger; Vane's grief is real. Ayla also learns the gate does not return the dead:
  it only opens onto the veil. What she carries to the gate — truth, a ribbon,
  a promise — changes the final encounter.

---

## R8 — The Veil Gate and Skyward Temple

- **Element:** Wind / Fire (Vane's two phases). **Chapters:** 10–11 (approach
  explorable from Chapter 5). **Status:** the `veilgate` and `temple` areas exist
  with the current final boss and ending flow; the full final-barrier conditions,
  Last Step Camp, Echo Trials and new epilogues are planned.
- **Purpose:** The final encounter and the choice. The Veil Gate is the promise
  the old Wellkeepers made and the place Orsolo Vane tries to break it. The
  Skyward Temple is the Wellheart Altar, where the four endings are chosen and
  recorded as four independent timelines.
- **Atmosphere:** Violet dusk on a wind-scoured plateau, four tall menhirs, two
  braziers, an arch of cloud, a stair that climbs into the sky. The temple above
  is calm, bright and open: four rings of light around an altar, wind-polished
  stone, a view of the whole continent.
- **Hub and settlement:** **Last Step Camp** (within `veilgate`) — the old Veil
  Order camp, abandoned after Vane's fall; before the fight it holds only his
  notes and the Order satchel. Afterward, Maren, Sera, Ashe, Tobin, Pip and Hask
  gather here for the epilogue and the ending conversations. It is a story hub,
  not a town.
- **Areas:** `veilgate` (existing plateau and final arena), `temple` (existing
  endgame sanctuary).
- **Landmarks (8):** Four Menhirs; Braziers; Gateposts; Veil Order Camp / Last
  Step Camp; Skyward Stair; Wellheart Altar; Wellheart Tablet; Four Core Plinths.
- **Hidden and optional locations (4):** Keystone Hollow; Veil Order Satchel;
  Four Echo Trials; Wellheart Vault (lore and gear; opens only after all four
  endings are recorded in one save).
- **Shrines (2):** Veil Gate Shrine; Skyward Temple Shrine.
- **NPCs:** Orsolo Vane (final boss; dialogue before and after); the returning
  cast for the ending conversations: Maren, Sera, Ashe, Tobin, Pip, Hask. No new
  named NPC is required here.
- **Main quests:** The Veil Gate (`veilgate`, new); The Wellheart Choice
  (`wellheart`, new).
- **Side quests (1):** Echoes of the Four (`echoes`, new, available after
  `boss3`).
- **Puzzles and secrets:** the final barrier at the gate needs the four
  Wellhearts (Earthheart, Tidal Heart, Emberheart, Galeheart), the Veilwarden
  Sigil and the Name in the Tide; four alignment plinths show which is missing;
  the four Echo Trials test each element on the approach; the Wellheart Vault
  opens after all four timelines are recorded and holds the Convergence epilogue
  letter.
- **Region monsters:** Veil Slime, Veil Spitter, Veil Dasher, Veil Brute (existing
  `veilgate` foes), plus Veil Echoes (one per element) for the optional trials.
- **Mini-boss:** **The Ashen Shade** — the corrupted ember-core's shadow, sent
  ahead of Vane to test Ayla. It mirrors Vane's phase 2 pattern at a smaller
  scale and is weak to Water.
- **Major boss:** **Orsolo Vane, the Veil Magister** (phase 1 Wind, weak to Fire,
  resists Earth) and **The Corrupted Guardian** (phase 2 Fire, weak to Water,
  resists Wind). Phase 1 uses the existing Veil Magister fight with veil
  teleports, rifts, missile fans and rush patterns. At half health Vane draws
  the stolen ember-core of the Ashen Warden into himself; phase 2 is the former
  guardian's corrupted form. The `vane_stance` and `liora_ribbon` choices change
  dialogue and which openings appear. The fight always ends with Vane defeated
  and the Skyward Stair open; his final condition follows the epilogue. See
  document 06.
- **Rewards:** 250 gold (existing); **Veilwarden's Ember** (new accessory:
  boosts the element of the last ward broken); **Veilwarden Sigil** spent at the
  gate; **Wellheart Vault** letter; the four ending timelines; epilogues.
- **Connections and unlocks:** Sunken Ruins <-> Veil Gate (existing,
  `veilgate_open`); Veil Gate <-> Skyward Temple (existing, `boss3`); the final
  arena only activates when the final-barrier conditions are met
  (`boss1`, `boss2`, `tide_heart`, `gale_heart`, `spiral_sigil`, `tide_name`).
  The plateau itself can be visited earlier to read the camp notes and shrine.
- **World changes:** after Vane falls the menhirs steady, the braziers burn
  clean, the Order camp becomes Last Step Camp, the stair opens, the temple
  altar wakes; each ending transforms the plateau and the whole continent via
  its epilogue and world state; the Wellheart Vault opens after all four
  timelines exist.
- **Story link:** Chapters 10–11. Vane makes his final argument; Ayla's stance
  and what she carries answer it. The Wellheart Altar offers three main endings
  always and the secret Wind ending only under the tested conditions. Every
  ending records its own timeline for **Myravel II: Convergence**.
