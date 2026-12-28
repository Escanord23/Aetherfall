# Stage 41 — Major Boss Catalogue (1–4)

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Bosses 5–8 are in [06b_major_bosses_2.md](06b_major_bosses_2.md). Each boss
has an arena, readable patterns, elemental weaknesses, at least two phases,
distinct art/animation identity, rewards and story consequences. Bosses must
teach a mechanic rather than repeat a damage race.

---

## 1. Gloomroot (R1 — Whisperwood, existing)

- **Identity and purpose:** the corrupted Earth Well guardian, a bark titan with
  a violet spiral eye. It teaches phase reading, area denial and the Wind > Earth
  advantage. Existing frame set (`gl_*` moods) stays.
- **Arena:** the Whisperwood boss clearing, ringed by roots and rune stones. The
  arena is open in the centre; root eruptions cover outer lanes, leaving a moving
  safe lane. Shrine nearby for retry.
- **Attack patterns and movement:** sweep (wide frontal arc), slam (telegraphed
  ground circle), thorn fan (cone of projectiles), bloom (radial burst), burrow
  (leaves the arena and emerges near the player), phase transition eruption.
  It moves slowly and repositions with burrow.
- **Weakness:** Wind (Wind > Earth). Water is resisted; Fire and Earth are
  neutral. Wind special Gale Dash and Wind slashes trigger the stagger window.
- **Phases:** Phase 1 (100–50%): sweep, slam, fan. Phase 2 (below 50%): adds
  bloom, faster burrow, root eruption patterns and a violet spiral pulse.
- **Visual and animation:** gnarled green-brown bark, hanging moss, glowing
  violet spiral eye; existing frames plus stage-40 impact rings. No new frame
  sheet required beyond polish.
- **Rewards and story:** Earthheart Shard (+10% basic attack damage), Rootscythe,
  100 gold, 150 gold quest turn-in; reveals the Veil Order spiral mark and
  Vane's motive. Unlocks Sunken Ruins and Cinder Caverns.

## 2. The Drowned Bell (R2 — Bell Deeps, new)

- **Identity and purpose:** the Water Well guardian and the last bell-ringer of
  the Sunken Reach, fused into a great bronze bell. It teaches Earth > Water,
  target priority and how to read sound-wave rings. It is the first "arena
  mechanic" boss: the floor itself changes.
- **Arena:** a drowned cistern with a circular central dais, four corner bell
  posts (which later become the small jars) and flood steps around the edge.
  The water level rises and falls by phase. A shrine seal sits at the entry.
- **Attack patterns and movement:** the bell hangs from a stone yoke and swings
  slowly. Attacks: Toll (expanding ring with a gap to dash through), Clapper
  Slam (line telegraph toward the player), Ripple Bolts (water orbs from the
  rim), Chorus (three bell jars spawn and must be silenced; the main bell is
  armored while any jar rings), Tide Wall (a slow sweep of water across the
  arena with safe daises).
- **Weakness:** Earth (Earth > Water); Earth's Stone Guard shatters the clapper
  shell. Fire is resisted; Wind is neutral. After a jar is silenced it drops a
  brief "mute" zone where Earth damage is amplified.
- **Phases:** Phase 1 (Tolling): Toll, Clapper Slam, Ripple Bolts. Phase 2
  (Chorus): three bell jars; silence all to expose the clapper for a long
  window. Phase 3 (Final Toll): faster tide wall, alternating safe daises, and
  the exposed clapper as the only damage zone.
- **Visual and animation:** moss-green bronze bell with a cracked rim, chained
  clapper, water rings, pale bell-ringer silhouette inside the bell; frames:
  idle sway, ring, slam, chorus, mute, stagger, tired. Water particles from the
  Stage 40 FxKit palette.
- **Rewards and story:** Tidal Heart; Tidecaller Crest; 200 gold. Reveals the
  drowned city's last guardian and the cost of the sealed Water Well. Opens
  Tidewatch's growth and lights the first third of the Sealed Gate keystone.

## 3. Ashen Warden (R3 — Cinder Caverns, existing)

- **Identity and purpose:** the Fire Well's former guardian, burned and bound by
  a Veil Order siphon. It is the existing boss expanded into three clear
  phases; it teaches Water > Fire, vent timing and the "exposed core" pattern.
  It is the source of the Warden Heart and the ember-core Vane steals.
- **Arena:** the Cinder Caverns boss chamber: round stone floor, four furnace
  vents on the diagonals, two lava channels at the edges, cool stone island in
  the centre. The vents glow before firing and can be cooled by Water.
- **Attack patterns and movement:** slam (hammer smash with a safe gap), fan
  (wide sweep of flame), rain (ember rain telegraphs on the floor), rush
  (furnace-propelled charge), cataclysm (full-arena ring with a safe core),
  stagger (opens the ember-core). Uses the existing `wd_*` frame set.
- **Weakness:** Water (Water > Fire); Wind is resisted; Earth and Fire are
  neutral. Water hits cool vents, interrupt rain, and open the core window.
- **Phases:** Phase 1 (100–65%): slam and fan; vents pre-fire. Phase 2
  (65–30%): adds ember rain and rush; vents fire in alternating pairs. Phase 3
  (below 30%): cataclysm with safe center, core exposed after a stagger; the
  siphon visibly drains the core. Hitting the core with Water ends the fight.
- **Visual and animation:** charred obsidian plate armor, glowing orange seams,
  violet siphon chains, exposed ember-core in the chest; existing frames plus a
  new core glow and vent telegraphs. Keep hitboxes readable on small screens.
- **Rewards and story:** Warden Heart (existing legendary accessory), Emberheart
  (key item), 180 gold; forge relit; `boss2`; with `boss1` and `quest_pearls`
  opens the Veil Gate plateau; reveals the harvesting plan.

## 4. Mirebound Colossus (R4 — Old Wellkeeper Hall, new)

- **Identity and purpose:** the archive guardian built by the old Wellkeepers
  from masonry, reeds and lake wood, now overgrown and confused. It teaches
  arena destruction (pillars), gravity/sinkholes and Wind > Earth. It guards the
  truth of the old seal.
- **Arena:** the Drowned Archive hall inside the Old Wellkeeper Hall. Four
  stone pillars hold the roof; water channels run between shelves. The floor is
  solid stone with shallow marsh pools at the edges. Pillars can be broken with
  Earth (Stone Guard) to make cover and to drop rubble on the Colossus.
- **Attack patterns and movement:** root sweep (long horizontal sweep), mire orb
  (slow lobbed projectiles that leave sinking pools), sinkhole slam (targeted
  circle that pulls), pillar throw (breaks a pillar toward the player), marsh
  flood (rises across the room with safe archive daises), boulder rain
  (falling debris), core exposure (opens the lantern core in its chest).
- **Weakness:** Wind (Wind > Earth); Water is resisted; Fire and Earth are
  neutral. Wind shreds the reed armor; Earth breaks pillars; never use Water as
  the "solution" (it feeds the marsh).
- **Phases:** Phase 1 (Reach, 100–65%): root sweeps, mire orbs, sinkhole slams.
  Phase 2 (Flood, 65–30%): raises the marsh, calls Mire Croakers and Bog Leeches,
  throws pillars, uses boulder rain. Phase 3 (Core, below 30%): the reed armor
  falls away, exposing the bright green lantern core; Wind opens the core
  window while the room floods to the daises.
- **Visual and animation:** hulking moss-stone body with bookshelves and masonry
  fused into its shoulders, glowing green Wardkeeper lantern core, hanging
  reeds and lily pads. Animation set: idle sway, stomp, sweep, throw, flood,
  core-open, stagger, fall. Reuse the Brute skeleton with new frames and a boss
  layer.
- **Rewards and story:** Gatewright's Token (clue to the Cloister), Oathkeeper's
  Signet (new), 300 gold; the Drowned Archive records are restored. Reveals the
  old seal, the drowning and Maren's role. Maren's `maren_trust` scene follows.
