# Stage 41 — Monsters and Mini-Bosses

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Major bosses are in [06b_major_bosses_1.md](06b_major_bosses_1.md) and [06b_major_bosses_2.md](06b_major_bosses_2.md). Damage tuning
is not changed by Stage 41; the numbers here are identity and level bands for
future tuning.

## 1. Enemy architecture

Existing archetypes (16 elemental variants):

| Archetype | Role | Identity | Elemental variants |
| --- | --- | --- | --- |
| Slime | Swarm melee | slow, low HP, groups | Slime, Water, Earth, Fire, Wind |
| Spitter | Ranged | keeps distance, bolts | Spitter, Water, Earth, Fire, Wind |
| Dasher | Burst melee | telegraphs, then darts | Dasher, Water, Earth, Fire, Wind |
| Brute | Heavy | high HP, slam, knockback | Brute, Water, Earth, Fire, Wind |

Total: 4 archetypes x 4 elements = **16 core entries**. Element labels set the
weak/resist pairing: Water beats Fire, Fire beats Wind, Wind beats Earth, Earth
beats Water. Weak multiplier 1.75, resist multiplier 0.5 (existing `config.json`).

Regional signature monsters (**27**): these are the named rosters listed in the
region catalogue. Each has one distinct behaviour on top of a familiar archetype,
a regional art treatment and a clear purpose. They are the main source of new
combat variety; no new basic archetype is needed.

## 2. Regional progression table

| Region | Target levels | Core variants used | Signature monsters | Mini-boss | Major boss |
| --- | --- | --- | --- | --- | --- |
| R1 Lumen Hollow Vale | 1–3 | Earth, Wind, Water, Fire | Thornling, Mossback, Gloom Moth | Bramble Sentinel | Gloomroot |
| R2 The Sunken Reach | 3–5 | Water, Earth, Wind | Drowned Echo, Bell Jelly, Reef Dasher, Salt Brute | Tidebound Sentinel | The Drowned Bell |
| R3 Emberdeep | 5–7 | Fire, Earth, Water, Wind | Cinder Hound, Ash Wisp, Magma Brute | Slag Warden | Ashen Warden |
| R4 Hollowmere | 7–9 | Earth, Water, Wind, Fire | Mire Croaker, Bog Leech, Reed Dasher, Bog Brute | Bogmaw | Mirebound Colossus |
| R5 The Spiral Cloister | 9–11 | Veil, Earth, Fire, Water, Wind | Veil Acolyte, Greycloak Stalker, Penitent Brute, Spiral Wisp | Confessor Vey | Magistra Calyx |
| R6 Galecliff Highlands | 11–13 | Wind, Earth, Water, Fire | Kestrel, Cloud Jelly, Storm Spitter, Gale Brute | Kite Warden | The Tempest Stag |
| R7 The Drowning Coast | 13–15 | Water, Fire, Wind, Veil | Drowned Sailor, Siren, Riptide Slime, Grief Wisp | The Black Boatman | The Mourning Tide |
| R8 The Veil Gate | 15–18 | Wind, Earth, Water, Fire, Veil | Veil Echo (one per element) | The Ashen Shade | Orsolo Vane / Corrupted Guardian |

## 3. Signature monsters (27)

Each entry: **name** — region, element, archetype; identity and behaviour.

### R1 — Lumen Hollow Vale
- **Thornling** — Earth, brute; a walking bramble knot that grows a short thorn
  ring before charging. Wind shreds its vines.
- **Mossback** — Earth, slime; a slow moss-covered slime that recovers HP while
  standing in grass. Fire stops the regrowth; Wind pushes it off the grass.
- **Gloom Moth** — Wind, spitter; a pale forest moth that fires pollen rings and
  flutters away from melee. Fire burns the pollen; Wind outpaces it.

### R2 — The Sunken Reach
- **Drowned Echo** — Water, spitter; a ripple-shaped caster that repeats the
  player's last element as a delayed orb. Earth breaks the echo.
- **Bell Jelly** — Water, slime; a translucent jelly that pulses a slowing ring
  before splitting into two small jellies at half HP. Earth shatters the ring.
- **Reef Dasher** — Water, dasher; a barnacled fish that darts along tide pools
  and turns sharply. Earth stops it in shallow water.
- **Salt Brute** — Water, brute; a salt-crusted husk that throws brine arcs and
  leaves a slippery patch. Earth cracks its crust.

### R3 — Emberdeep
- **Cinder Hound** — Fire, dasher; a hound of hot slag that leaves a short ember
  trail and circles before pouncing. Water quenches the trail.
- **Ash Wisp** — Fire, spitter; a drifting coal-smoke wisp whose embers linger
  and burst after a delay. Water puts the embers out.
- **Magma Brute** — Fire, brute; a walking furnace that vents heat in a wide
  ring when hurt. Water cools its vents; Wind makes the ring wider but weaker.

### R4 — Hollowmere
- **Mire Croaker** — Earth, spitter; a frog-like mud thrower that jumps between
  lily pads. Wind topples it mid-jump.
- **Bog Leech** — Water, slime; a leech that latches and drains slowly. Earth
  crushes it; Fire makes it let go.
- **Reed Dasher** — Wind, dasher; a reed-cloaked runner that hides in tall grass
  and darts out. Fire burns the reeds; Wind matches its speed.
- **Bog Brute** — Earth, brute; a peat giant whose slam leaves a sinking patch.
  Wind staggers it; Earth can break its footing.

### R5 — The Spiral Cloister
- **Veil Acolyte** — Veil, spitter; a grey-cloak caster whose bolt copies the
  element of her last shield. Break the shield with its counter to silence her.
- **Greycloak Stalker** — Veil, dasher; a hooded assassin that blinks between
  shadows and strikes from behind. Any counter-element breaks the blink.
- **Penitent Brute** — Earth/veil, brute; a chained penitent whose heavy swings
  crack the floor. Wind cuts the chains; Earth breaks the floor under him.
- **Spiral Wisp** — Veil, spitter; a floating spiral mark that orbits a caster
  and fires small beams. Fire destroys it fastest.

### R6 — Galecliff Highlands
- **Kestrel** — Wind, dasher; a diving hawk that marks a line before swooping.
  Fire burns the dive line; Earth grounds it.
- **Cloud Jelly** — Wind, slime; a floating jelly that drifts over gaps and
  drops small gusts. Fire bursts it; Wind pushes it away.
- **Storm Spitter** — Wind, spitter; a kite-shaped caster whose chain spark
  jumps between wet stones. Earth grounds the chain; Fire breaks the kite.
- **Gale Brute** — Wind, brute; a horned ram-spirit that charges in straight
  lanes and slides into walls. Fire staggers it; Earth stops the slide.

### R7 — The Drowning Coast
- **Drowned Sailor** — Water, brute; a slow, heavy husk with an oar that sweeps
  wide. Earth breaks its stance; Fire makes it reckless.
- **Siren** — Water, spitter; a tide-singer whose notes slow and pull. Earth
  stills the pool; Fire breaks her concentration.
- **Riptide Slime** — Water, slime; a slime that pulls the player into a small
  whirlpool. Earth anchors the player; Wind escapes the pull.
- **Grief Wisp** — Veil, spitter; a wisp that copies the player's last special
  as a faded echo. Water washes it away; any counter-element disrupts it.

### R8 — The Veil Gate
- **Veil Echo** — Veil, elite caster; one echo per element in the optional Echo
  Trials. Each echoes a different guardian pattern (root fan, bell ring, ember
  rain, wind lane). Break it with the element that beats its element.

## 4. Mini-bosses (8)

Mini-bosses are short, readable set-piece fights (roughly 1–2 minutes) that
teach the next major boss's core idea. They appear on the path or in optional
side areas.

| Mini-boss | Region / area | Element | Weak to | Arena and mechanics | Rewards / story |
| --- | --- | --- | --- | --- | --- |
| **Bramble Sentinel** | R1 / Whisperwood clearing (optional) | Earth | Wind | Root-slams in a line, then opens a thorn ring; summons Thornlings at two-thirds HP. Teaches Wind > Earth. | Gold + Rootseed charm (new); extra line from Maren about the old wardens. |
| **Tidebound Sentinel** | R2 / Bell Deeps gate (main) | Water | Earth | A drowned knight with a shell shield; shield breaks only to Earth, then the knight is vulnerable for a short window. | Opens Bell Deeps; teaches Earth > Water. |
| **Slag Warden** | R3 / Emberfall Mine (optional) | Fire | Water | Siphon-fused mine guardian; vent-burst telegraph, shield cracked by Water; calls Cinder Hounds. | `emberfall_cleared`; Slag Vault access; Cinder Mantle. |
| **Bogmaw** | R4 / Mirewalk (optional) | Earth | Wind | A chain-and-reed bridge beast; swallows paths to limit space, spits Mire Croakers; Wind cuts the reeds. | Mirewalk shortcut; Marsh Charm (new); lore on the Old Hall. |
| **Confessor Vey** | R5 / Cloister Eyrie stair (main) | Veil | counter of his current ward | Raises a single rotating four-colour shield and calls Spiral Wisps; breaks only to the counter. Rehearsal for Calyx. | Opens the Eyrie; teaches the Spiral Ward. |
| **Kite Warden** | R6 / Stormspine Pass (optional) | Wind | Fire | Rides wind lanes with three kite shields; Fire burns the kites; Earth grounds the lanes. | Opens Skywatch; Skywatch quest prerequisite; sky lore. |
| **The Black Boatman** | R7 / Drowning Shore (main) | Water | Earth | Asks for a name; rows across the path with a lantern (Fire), an oar that passes through Earth, and a true boat revealed by Water. Calmed, not killed. | Opens the Chapel path; teaches the Mourning Tide's memory mechanic. |
| **The Ashen Shade** | R8 / Veil Gate arena (main) | Fire | Water | A smaller echo of Vane's corrupted-guardian form: ember waves and a rush. Teaches phase-2 spacing. | `boss3` path; Vane's ember taunts. |

Visual and animation rules for monsters and mini-bosses: each has an idle,
move, telegraph, attack, recover and hurt cycle; telegraphs are readable for at
least the existing windup window; all use the existing sprite/frame pipeline;
particles are bounded and pooled (no CPUParticles); no mini-boss uses a unique
screen-filling shader. Reuse the Stage 40 `FxKit` for impact/telegraph rings.
