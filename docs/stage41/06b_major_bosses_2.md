# Stage 41 — Major Boss Catalogue (5–8)

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
Bosses 1–4 are in [06b_major_bosses_1.md](06b_major_bosses_1.md).

---

## 5. Magistra Calyx, the Spiral Eye (R5 — The Spiral Cloister, new)

- **Identity and purpose:** Vane's second-in-command and true believer. She is
  the "element-switch" exam: the first boss whose resistance changes during the
  fight. She has a visible four-colour **Spiral Ward**; only the element that
  beats the current ward damages her. She teaches the player to read a colour
  and switch with the Stage 40 magic circle without breaking rhythm.
- **Arena:** the top of the Eyrie, a circular stone platform with a spiral-eye
  mosaic in the centre, four coloured rune pylons on the rim and veil ribbons
  hanging from the open roof. The arena shrinks slightly in the last phase as
  spiral light closes in from the rim.
- **Attack patterns and movement:** she floats and teleports short distances.
  Attacks: Spiral Bolt (homing single bolt of the ward element), Veil Chain
  (line that roots for a moment), Page Storm (fan of paper cuts), Mirror Self
  (two clones in phase 2; only the one with a lit ward is real), Ward Pulse
  (ring when the ward changes; safe gap), Prayer (channels a big hit if not
  interrupted with the correct counter).
- **Weakness and ward rule:** if the ward is Fire, Water beats it; Wind ward →
  Fire beats it; Earth ward → Wind beats it; Water ward → Earth beats it. The
  ward changes on a clear two-beat telegraph and a chime. Wrong elements deal
  resisted chip damage and do not break the ward.
- **Phases:** Phase 1 (Confession, 100–65%): one ward, bolts and chains, one
  ward change every ~8 seconds. Phase 2 (Spiral Eye, 65–30%): two mirror clones,
  faster ward changes, Page Storm. Phase 3 (Last Prayer, below 30%): fast ward
  cycle, shrinking arena, Prayer windows; breaking three wards in a row stuns
  her for the final window.
- **Visual and animation:** grey-violet robes, a spiral-eye mask with four
  coloured inlay segments, floating book pages and veil ribbons; ward aura ring
  around her with four clear colours. Animations: float, cast, teleport, ward
  shift, prayer, clone, stagger, yield. Reuse the Ashen Warden skeleton with a
  new caster layer and the Stage 40 magic-circle materials for the ward.
- **Choices and consequences:** after defeat the player picks `calyx_fate`:
  `custody` (held at Pilgrim's Rest, returns to Hollowmere) or `release` (sent
  to Saltmere to tend the chapel). Her line and Ansel's/Maeve's lines change.
- **Rewards and story:** Veilwarden Sigil, Spiral Ward charm, Liora's Letters,
  320 gold. Reveals Vane's plan, Liora's name, the gate's true nature and the
  four-heart price. Opens the Galecliff trail and the Smuggler's Stair.

## 6. The Tempest Stag (R6 — The Wind Well, new)

- **Identity and purpose:** the Wind Well guardian: a storm-antlered stag spirit
  that refuses to be owned. It teaches Fire > Wind, space control (wind lanes)
  and target identification (clones). It is the only guardian that tests a
  promise rather than guarding a wound.
- **Arena:** the Wind Well crag, a long oval of stone and grass with wind lanes
  running north–south, four storm-anchor stones around the edge, and cloud
  edges as the boundary. The lanes push the player gently; Gale Dash rides them.
- **Attack patterns and movement:** charge (gallop along a marked lane),
  lightning antler sweep (wide cone), leap (lands on a marked circle and releases
  a ring), gale kick (short knockback), wind pillars (rising gusts), summon
  kestrels, split into three wind-images (only the real one casts lightning; the
  others stir the lanes). Storm-anchor stones can be burned with Fire to stop
  the pillars.
- **Weakness:** Fire (Fire > Wind); Earth is resisted; Water and Earth deal
  neutral chip damage. Fire burns the storm anchors, reveals the real stag among
  the images, and opens the landing window.
- **Phases:** Phase 1 (Charge, 100–65%): charge, antler sweep, leap. Phase 2
  (Storm Call, 65–30%): wind pillars, kestrels, three images, faster lanes.
  Phase 3 (Eye of the Storm, below 30%): the stag lands in the calm centre;
  radial gales push the player out; Fire window on the antlers ends the fight.
  It is calmed, not killed.
- **Visual and animation:** translucent deep-teal stag with antlers of cloud and
  lightning, hooves trailing wind ribbons, eyes calm rather than angry.
  Animations: idle, paw, charge, leap, antler sweep, split, bolt, calmed.
- **Rewards and story:** Galeheart, Skywatch Feather accessory, Gale Mastery
  (Gale Dash second charge), 340 gold. Reveals the "open road" philosophy and
  the secret ending's wording; steadies the outer sea for the Saltmere boat.

## 7. The Mourning Tide (R7 — Chapel of the Tide, new)

- **Identity and purpose:** not a creature but the collective grief of the
  Drowning Tide. It teaches the difference between defeating and quieting, and
  gives the story its emotional peak. Earth > Water calms it; Fire is resisted.
  It is the only boss with a pacifist resolution.
- **Arena:** the flooded nave of the Chapel of the Tide. A central altar dais,
  rows of pews as stepping stones, tall windows pouring grey light, and water
  that rises and falls. At the far end, the Name-Stone and Liora's memory.
- **Attack patterns and movement:** memory wave (a wide wave with a gap, marked
  by a glint), grasping hands (targeted grabs from the water), voice echo
  (rings that slow and pull), undercurrent (pulls toward the deep), siren notes
  (projectiles from the side chapels), grief swell (rising water with pews as
  safe islands), memory vignettes (non-damaging images of the drowned that play
  between phases).
- **Weakness:** Earth (Earth > Water); Fire is resisted; Wind and Water are
  neutral. Earth's Stone Guard anchors the player against the undercurrent and
  stills wave sections. The Name-Stone can be used during the third phase to
  open the pacifist ending.
- **Phases:** Phase 1 (Memory Wave, 100–65%): waves, grabs, voice echoes.
  Phase 2 (The Drowning, 65–30%): rising water, undercurrent, sirens, pews.
  Phase 3 (Still Water, below 30%): the tide kneels and shows Liora's last
  memory; the player can calm it with Earth or with the Name-Stone. It
  dissipates into clear water.
- **Visual and animation:** a tall humanoid wave carrying the shapes of faces
  and rain-veils, lit by chapel-glass blue and gold; animations: swell, wave,
  grasp, echo, kneel, still, clear. Use additive soft shapes and the Stage 40
  FxKit; avoid heavy particles.
- **Rewards and story:** Name in the Tide (`tide_name`), Liora's Ribbon, Tide of
  Names mastery, 360 gold. Reveals Liora's name and last wish; shapes Vane's
  final dialogue and the Water/Wind epilogues.

## 8. Orsolo Vane, the Veil Magister / The Corrupted Guardian (R8 — The Veil Gate, existing + extended)

- **Identity and purpose:** Vane is the final encounter. Phase 1 keeps the
  existing Veil Magister (Wind). Phase 2 reveals the brief's "corrupted former
  guardian": Vane fuses with the stolen ember-core of the Ashen Warden, the
  former Fire guardian, and becomes the Corrupted Guardian. The fight tests
  everything: elemental switching under pressure, reading openings, and the
  player's stance.
- **Arena:** the Veil Gate plateau: the four menhirs at the corners, two
  braziers, the gateposts and the Skyward Stair at the north. The arena is an
  open circle with four stone plinths that act as cover against the veil rushes.
  The gate barrier glows violet until the hearts are presented; after Vane
  falls the braziers clear.
- **Phase 1 — Orsolo Vane, the Veil Magister (Wind; weak to Fire; resists
  Earth):** uses the existing `wd_*` frame set tinted violet and the existing
  pattern language: veil slam, fan of rifts, veil rain, rush, short teleport,
  cataclysm. Dialogue changes by `vane_stance` and `liora_ribbon`.
- **Phase 2 — The Corrupted Guardian (Fire; weak to Water; resists Wind):**
  at 50% Vane draws the ember-core from his cloak. The form is the Ashen
  Warden's corrupted silhouette in violet-and-ember: ember rain, furnace rush,
  core cataclysm, a closing ring, and a staggered core. The weakness flips
  from Wind to Fire, forcing a switch from Fire to Water mid-fight.
- **Stance and ribbon openings:** `blade` makes phase 2 a stricter duel with
  fewer openings; `words` plus Liora's Ribbon returned or kept opens a longer
  "reach the father" weak window; `truth` opens truth weak points after each
  cataclysm; `unsure` is the standard fight. The fight always ends with Vane
  defeated; his final condition (sets down the cloak, yields, weeps, or is
  offered the road) follows the chosen ending.
- **Rewards and story:** 250 gold, Veilwarden's Ember (new accessory), `boss3`,
  the Skyward Stair, the epilogue at Last Step Camp. Reveals the gate opens onto
  the veil and takes what is carried to it.
- **Visual and animation:** existing `wd_*` frames for both phases (violet
  phase 1, ember-violet phase 2) plus a core overlay, barrier crystals and the
  Stage 40 impact rings. Performance: existing boss frame counts, no new
  per-pixel shaders.
