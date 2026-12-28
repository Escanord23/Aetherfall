# Stage 41 — Four Endings, Decisions and Timelines

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).
All four endings are valid. No ending is canon. The sequel brings all four
timelines together.

## 1. Shared gate to every ending

1. Defeat Orsolo Vane at the Veil Gate (`boss3`, Chapter 10).
2. Climb the Skyward Stair into the Skyward Temple.
3. Interact with the Wellheart Altar. The existing gating is kept: without
   `boss3` the altar sleeps; after `boss3` the options appear.
4. Selecting an option calls `_reach_ending(ending_id)`: it sets
   `flags.ending = ending_id` and `flags.ended = true`, records the event
   `ending_<well>`, opens `Timeline.begin_timeline(ending_id)`, plays the ending
   cinematic and shows the ending screen. Reaching another ending in the same
   save keeps all earlier timelines.

The final encounter itself requires the four Wellhearts (`boss1`, `boss2`,
`tide_heart`, `gale_heart`), the Veilwarden Sigil (`spiral_sigil`) and the Name
in the Tide (`tide_name`). Those are the campaign prerequisites of Chapter 10.

## 2. Ending catalogue

| | The Rootbound Oath | The Drowned Promise | The Ember Rekindled | The Unbound Gale |
| --- | --- | --- | --- | --- |
| Id | `ending_earth` | `ending_water` | `ending_fire` | `ending_wind` |
| Role | Main A | Main B | Main C | Secret |
| Well / element | Earth | Water | Fire | Wind |
| Timeline id | `tl_01_rootbound` | `tl_02_drowned` | `tl_03_ember` | `tl_04_unbound` |
| Motto | "What is tended with patience becomes shelter." | "What is remembered is not lost." | "What burns bravely begins again." | "What is free cannot be chained." |
| Themes | stewardship, patience, shelter | memory, mercy, mourning | courage, renewal, defiance | freedom, change, the open road |
| Cast line | Maren | Sera | Ashe | Pip |
| World tone | roots through the village green, steady lanterns, gardens in full leaf | ruins pools still, rain on the old gate, a name spoken at last | forge warm, yard banners bright, sparks on the wind | lanterns in many colours, petals on the east road, shutters open |
| Availability | Always at the altar after `boss3` | Always at the altar after `boss3` | Always at the altar after `boss3` | Only when the secret conditions hold |

### 2.1 Exact trigger and conditions

- **The Rootbound Oath** — Trigger: choose "The Rootbound Oath" at the altar.
  Conditions: `boss3` only. Always valid.
- **The Drowned Promise** — Trigger: choose "The Drowned Promise". Conditions:
  `boss3` only. Always valid.
- **The Ember Rekindled** — Trigger: choose "The Ember Rekindled". Conditions:
  `boss3` only. Always valid.
- **The Unbound Gale (secret)** — Trigger: choose "The Unbound Gale". The
  option is hidden until all of the following hold:
  1. `well_wish == "wind"` ("For the road that opens ahead" at the Aether Well);
  2. all three seals are solved: `rootseal`, `tideseal`, `emberseal`;
  3. all six promise quests are complete: `flicker`, `glow`, `secret`, `trial`,
     `pearls`, `embers`.
  These are exactly the current tested `secret_requirements()`. Reaching the
  altar already implies the full campaign. New side quests, new seals/caches and
  optional areas do not gate this ending.

## 3. Decisions that shape the endings

Existing choice ids keep their names and options. New choices are appended;
old saves treat them as unset. Affinity is advisory only — it never chooses an
ending (`Timeline.affinity()` keeps `selects: null`).

| Decision / event | Options and ending lean | Gates an ending? |
| --- | --- | --- |
| `well_wish` | lanterns → Earth; tide → Water; ember → Fire; wind → Wind | Wind option requires `wind` |
| `vane_stance` | truth → Earth; words → Water; blade → Fire; unsure → Wind | No; changes final dialogue/mechanics |
| `quest_flicker` | accepted → Earth | No; part of six promises |
| `quest_glow` | accepted → Earth | No; part of six promises |
| `quest_secret` | accepted → Wind | No; part of six promises |
| `quest_trial` | accepted → Fire | No; part of six promises |
| `quest_pearls` | accepted → Water | No; campaign prerequisite + six promises |
| `quest_embers` | accepted → Fire | No; campaign prerequisite + six promises |
| `maren_trust` (new) | forgive → Earth; together → Water; harsh → Fire | No; changes Maren/Hask epilogue and village tone |
| `calyx_fate` (new) | custody → Earth; release → Water | No; changes Cloister/Pilgrim's Rest state and epilogue |
| `liora_ribbon` (new) | leave at Name-Stone → Earth; return to Vane → Water; keep until the gate → Fire | No; changes final encounter dialogue, phase 2 opening, Water/Wind epilogues |
| Three seals | `rootseal`, `tideseal`, `emberseal` | Yes — Wind option only |
| Six promises | `flicker`, `glow`, `secret`, `trial`, `pearls`, `embers` done | Yes — Wind option only |
| `boss3` | Orsolo Vane defeated | Yes — every ending |
| Drowning Coast | `tide_name`, Liora's Ribbon | Campaign prerequisite; enriches every epilogue |

### 3.1 What each decision changes in the world

- **NPC dialogue and relationships.** `vane_stance` already changes Maren, Hask
  and the ending epilogue (existing). `maren_trust` changes Maren and Odile, and
  whether Hask defends or questions Maren in the epilogue. `calyx_fate` changes
  Ansel, Maeve and Calyx's epilogue line. `liora_ribbon` changes Vane's phase 2
  dialogue, Sera and Sister Elowen. Quest accept/defer timing keeps the existing
  "late help" lines and adds them for new quests. New NPCs greet Ayla by her
  latest region deed.
- **Village and regional states.** Hollowmere's bridge/lighthouse/archive;
  Tidewatch's shop; Ember Forge's heat; the Cloister shrine/garden/cells;
  Windmere's kites and mirror; Saltmere's lighthouse and Name-Stone; the Veil
  Gate's camp. Ending world lines extend to all new settlements.
- **Quest availability and outcomes.** New quests use prereqs (flags, earlier
  quests, chapter); accepting and deferring are recorded; three strike-team
  outcomes (`calyx_fate`, `liora_ribbon`, `maren_trust`) are recorded as choices,
  not as new quest states, so saves stay simple.
- **Important story events.** Every guardian death, seal, wish, stance, promise,
  region clear and ending is a Timeline event. New events are appended to
  `EVENT_DEFS`; existing event ids are unchanged.
- **The final encounter.** Phase 1 is always the Veil Magister. Phase 2 always
  draws the Ashen Warden's ember-core. Stance and ribbon change dialogue and kill
  windows: `blade` makes phase 2 a stricter duel; `words` plus ribbon returned or
  kept gives a longer father-reaching weak window; `truth` opens truth weak
  points; `unsure` is the standard fight. Vane is always defeated; his final
  condition follows the ending's epilogue.
- **The ending.** The altar pick selects one of four endings; wish, stance,
  trust, fate, ribbon and promises colour the epilogue, companion cast line,
  world tone, world state and sequel record.

## 4. Ending-by-ending epilogue inputs

- **Earth** — existing epilogue kept; adds lines when `maren_trust` is forgive or
  together (Maren puts down the gatewright's chalk), when `liora_ribbon` was left
  at the Name-Stone, and when the Hall archive was restored. Regions: gardens
  full leaf, roots along the Stair, pilgrims welcomed in Hollowmere.
- **Water** — existing epilogue kept; adds lines when `liora_ribbon` is returned
  (Vane says her name), when the twelve names are carved, and when `maren_trust`
  is together. Regions: still pools, rain on Hollowmere, names recorded, the
  Chapel lights lit. This is Sera's ending and the emotional completion of the
  Drowning Coast.
- **Fire** — existing epilogue kept; adds lines when `maren_trust` is harsh
  (Ayla carries the hard lesson without repeating it), when `liora_ribbon` was
  kept (Ayla carries the ribbon through the gate), and when the forge is whole.
  Regions: Ember Forge open to all, banners, new sparks.
- **Wind (secret)** — existing epilogue kept; adds lines when the seals, six
  promises, all side quests and the ribbon were completed (each promise listed
  once). Regions: all roads open, kites over every town, the Veil Gate open onto
  the cliffs, no one bound to one place.

## 5. Four independent timelines

`Timeline` keeps a schema field `aetherfall-timeline-v1` and one record per
ending. Record fields that must remain stable: `timelineId`, `ending`,
`endingTitle`, `endingIndex`, `well`, `element`, `sequelTag`, `status`,
`independent`, `schema`, `createdAt`, `choices`, `choiceOrder`, `events`,
`worldState`, `characters`, `summary`, `signature`.

Planned additive fields (old readers ignore them; existing saves migrate with
defaults): `regions` (per region state), `hearts` (four booleans), `promises`,
`seals`, `finalEncounter` (stance/ribbon/phase outcome), `campaignVersion`.

Rules kept:

- Reaching a second ending in the same save does not overwrite the first.
- Reaching an ending again returns the existing record for that ending.
- `timeline_for()`, `timelines()` and `export_for_sequel()` keep their contracts.
- Old saves with `boss3`/`ending` derive their timeline via `Timeline.sync()`;
  new events are appended to `EVENT_DEFS` so old `normalize()` still accepts the
  same records.

## 6. Myravel II: Convergence hook (not implemented here)

The sequel receives all four timelines from one or more saves. Each is a valid
world with its own world tone, cast, choices, hearts and consequences. The four
are not ranked and none is canon. The Convergence premise is that the four
versions of Myravel meet: a Rootbound world, a Drowned world, an Ember world and
an Unbound world, each with its own ending state and characters. The Wellheart
Vault in the Skyward Temple (opens after all four endings exist in one save) is
the in-game seed of that story: a letter addressed from "four roads" to the
Wellkeeper who walked them all.

Concrete data contract for the sequel: read `Timeline.export_for_sequel()`,
one entry per `timelineId`, with `ending`, `sequelTag`, `worldState`,
`characters`, `choices`, `events`, `summary`, plus the additive fields above.
No ending is deleted or merged by the first game.
