# Stage 41 — World Map, Routes and World Evolution

Part of the Stage 41 blueprint. See the [master document](../../STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md).

## 1. Continent overview

Myravel is a temperate continent gathered around four Aether Wells. The playable
continent begins in the green upland valley of Lumen Hollow (the historic
heartland of Veyra), runs east to the drowned river-city of the Sunken Reach,
south into the volcanic Emberdeep, west to the lake market of Hollowmere, north
to the wind-bitten Galecliff Highlands, out to the storm shore of the Drowning
Coast, and finally to the Veil Gate plateau above the clouds.

Eight major regions. Thirty areas: the ten existing areas plus twenty new ones.
Every area, region, settlement, dungeon, shrine and landmark has a purpose; no
area exists only to enlarge the map.

```
                    ┌───────────────────────────┐
                    │  R6 GALE CLIFF HIGHLANDS  │
                    │  Windmere · Wind Well     │
                    └─────────────┬─────────────┘
                                  │ cliff trail
   ┌────────────────┐   ┌─────────┴────────┐   ┌────────────────────┐
   │ R5 SPIRAL      │──▶│ R4 HOLLOWMERE    │──▶│ R1 LUMEN HOLLOW    │
   │ CLOISTER       │   │ market hub       │   │ VALE (start)       │
   └───────┬────────┘   └─────────┬────────┘   └───┬────────┬───────┘
           │ back stair           │ ferry          │ east   │ south
           ▼ (after clear)        ▼                ▼        ▼
   ┌───────────────────────────┐  ┌───────────────────────────┐
   │ R2 THE SUNKEN REACH       │  │ R3 EMBERDEEP              │
   │ Tidewatch · Water Well    │  │ Ember Forge · Fire Well   │
   └────┬──────────────┬───────┘  └───────────────────────────┘
        │ boat         │ Sealed Gate
        ▼              ▼
   ┌────────────┐  ┌────────────────────────────┐
   │ R7 DROWNING│  │ R8 THE VEIL GATE           │
   │ COAST      │  │ + Skyward Temple (endings) │
   └────────────┘  └────────────────────────────┘
```

## 2. Region summary

| # | Region id | Region | Element | Chapter | Hub(s) | Major boss | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R1 | `r1_lumen` | Lumen Hollow Vale | Earth | 1–3 | Lumen Hollow | Gloomroot | Foundation exists; polish in Stage 42 |
| R2 | `r2_sunken` | The Sunken Reach | Water | 4 | Tidewatch Landing | The Drowned Bell | Planned; ruins exist |
| R3 | `r3_emberdeep` | Emberdeep | Fire | 5 | Ember Forge | Ashen Warden | Planned; caves exist |
| R4 | `r4_hollowmere` | Hollowmere | Earth (marsh) | 6 | Hollowmere town | Mirebound Colossus | Planned |
| R5 | `r5_cloister` | The Spiral Cloister | Veil (shifting) | 7 | Pilgrim's Rest | Magistra Calyx | Planned |
| R6 | `r6_galecliff` | Galecliff Highlands | Wind | 8 | Windmere, Skywatch | The Tempest Stag | Planned |
| R7 | `r7_drowning` | The Drowning Coast | Water (grief) | 9 | Saltmere | The Mourning Tide | Planned |
| R8 | `r8_veilgate` | The Veil Gate | Wind / Fire | 10–11 | Last Step Camp, Skyward Temple | Orsolo Vane / Corrupted Guardian | Finale exists; full barrier planned |

## 3. Area list (30)

Existing (10): `village`, `yard`, `forest`, `tobin_shop`, `lantern_rest`,
`maren_cottage`, `ruins`, `caves`, `veilgate`, `temple`.

New (20): `tidewatch`, `bell_deeps`, `saltwind`, `ember_forge`, `emberfall_mine`,
`slag_vault`, `ashfall_overlook`, `hollowmere`, `mirewalk`, `old_hall`,
`pilgrims_rest`, `cloister`, `galecliff_moors`, `windmere`, `wind_well`,
`skywatch`, `saltmere`, `drowning_shore`, `chapel_tide`, `tidelock_vault`.

Every area's purpose is listed in the region catalogue (document 03). Area ids
are stable and must not be renamed after release.

## 4. Route plan (31 two-way routes)

### 4.1 Existing routes (9, kept; existing tests must keep passing)

| From | To | Condition | Note |
| --- | --- | --- | --- |
| village | forest | open | east gate |
| village | yard | open | south gate |
| village | tobin_shop | open | shop door |
| village | lantern_rest | open | inn door |
| village | maren_cottage | open | cottage door |
| forest | ruins | `boss1` | east path; thorns cleared |
| forest | caves | `boss1` | south path; thorns cleared |
| ruins | veilgate | `veilgate_open` | The Sealed Gate |
| veilgate | temple | `boss3` | Skyward Stair |

### 4.2 Planned routes (22)

| From | To | Condition | Purpose |
| --- | --- | --- | --- |
| village | hollowmere | `road_west` | West road opens in Chapter 6 after both first guardians are quieted |
| ruins | tidewatch | open | Tidewatch Landing beside the ruins |
| ruins | bell_deeps | `quest_pearls` | Pearls wake the Water Well descent |
| tidewatch | saltwind | `tide_heart` | Low tide reveals the optional shallows |
| tidewatch | saltmere | `tide_heart`, `cloister_done`, `gale_heart` | Boat to the Drowning Coast; calm sea |
| tidewatch | mirewalk | `road_west` | Hollowmere ferry loop |
| caves | ember_forge | open | Ashe's forge outpost |
| caves | emberfall_mine | `quest_embers` | Rekindled forge clears the mine head |
| emberfall_mine | slag_vault | `emberfall_cleared` | Optional vault after the Slag Warden |
| caves | ashfall_overlook | `boss2` | Optional overlook after the Ashen Warden |
| hollowmere | mirewalk | open | Town to marsh |
| mirewalk | old_hall | open | Entrance puzzle gates the boss |
| hollowmere | pilgrims_rest | `hollowmere_done` | Road to the Spiral Cloister |
| mirewalk | galecliff_moors | `cloister_done` | Highland trail after Calyx |
| pilgrims_rest | cloister | open | Cloister gate |
| cloister | ruins | `cloister_done` | Smuggler's Stair shortcut |
| galecliff_moors | windmere | open | Town road |
| windmere | wind_well | open | Path to the Wind Well |
| galecliff_moors | skywatch | `quest_kites` | Optional tower after the kites fly |
| saltmere | drowning_shore | open | Shore path |
| drowning_shore | chapel_tide | open | Chapel of the Tide |
| chapel_tide | tidelock_vault | `quest_ribbon` | Optional vault after the ribbon quest |

The final encounter in `veilgate` also has an internal barrier (not a door). It
requires `boss1`, `boss2`, `tide_heart`, `gale_heart`, `spiral_sigil` and
`tide_name`. Before those are met, Vane is not present in the arena and the
pilgrims' camp notes and shrine remain readable.

## 5. Unlock tokens

| Token | Granted by | Chapter available | What it opens |
| --- | --- | --- | --- |
| `boss1` | Defeat Gloomroot | 2 | Ruins, Caves, `road_west` prerequisite |
| `quest_pearls` | Complete Echoes of the Deep | 4 | Bell Deeps |
| `tide_heart` | Quiet the Drowned Bell | 4 | Saltwind, Saltmere prerequisites |
| `boss2` | Quell the Ashen Warden | 5 | Ashfall Overlook; Sealed Gate |
| `quest_embers` | Complete Forge Embers | 5 | Emberfall Mine |
| `veilgate_open` | `boss1` + `boss2` + `quest_pearls` | 5 | Ruins <-> Veil Gate plateau |
| `emberfall_cleared` | Defeat the Slag Warden (optional) | 5 | Slag Vault |
| `road_west` | Chapter 6 / Maren's road writ | 6 | Hollowmere, Tidewatch ferry |
| `hollowmere_done` | Still the Mirebound Colossus + Gatewright's Token | 6 | Pilgrim's Rest road |
| `boss4` | Still the Mirebound Colossus | 6 | Story flag for Hollowmere |
| `cloister_done` | Defeat Magistra Calyx | 7 | Galecliff trail, Smuggler's Stair |
| `spiral_sigil` | Take the Veilwarden Sigil | 7 | Final barrier |
| `gale_heart` | Calm the Tempest Stag | 8 | Saltmere boat, final barrier |
| `quest_kites` | Complete The Three Kites (optional) | 8 | Skywatch |
| `kite_warden` | Defeat the Kite Warden (optional) | 8 | Skywatch quest prerequisite |
| `tide_name` | Quiet the Mourning Tide | 9 | Final barrier, Tidelock story |
| `quest_ribbon` | Complete Liora's Ribbon (optional) | 9 | Tidelock Vault |
| `boss3` | Defeat Orsolo Vane | 10 | Skyward Temple door |

Progression simulation (verified by `tools/stage41_audit.py`): starting only from
Lumen Hollow, every area in chapter N is reachable by chapter N, the final
barrier is satisfied by Chapter 10, and the Skyward Temple is reachable after
`boss3`.

## 6. Locked routes and denial messages

- **Thorns (`boss1`)** — Whisperwood east and south. Existing message kept.
- **Sealed Gate (`veilgate_open`)** — Sunken Ruins north arch. Existing message
  kept; in the full build it also names the missing pieces (Ashen Warden, three
  Tide Pearls).
- **West road (`road_west`)** — Lumen Hollow west gate; "The west road is
  overgrown until the first two Wells are quieted."
- **Bell Deeps (`quest_pearls`)** — "Three pearls still sing to the water."
- **Mine head (`quest_embers`)** — "The forge must breathe before the mine can."
- **Slag Vault / Skywatch / Tidelock Vault** — optional locked rooms with their
  own element/quest hints.
- **Cloister road (`hollowmere_done`)** — "Guildmaster Brann must vouch for you."
- **Galecliff trail (`cloister_done`)** — "The highland path is watched until
  the Spiral Eye closes."
- **Boat to Saltmere (`tide_heart`, `cloister_done`, `gale_heart`)** — "The sea
  is not calm enough, and no one knows the coast well enough."
- **Final barrier (four hearts + sigil + name)** — the four plinths show which
  of Earthheart, Tidal Heart, Emberheart, Galeheart, Veilwarden Sigil and Name in
  the Tide is missing. Message lists the missing pieces; no silent wall.
- **Skyward Stair (`boss3`)** — existing message kept.

## 7. How the world changes across the story

| Stage | Lumen Hollow and Whisperwood | Sunken Reach | Emberdeep | Hollowmere | Cloister | Galecliff | Drowning Coast | Veil Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Fresh save | Lanterns dim; Gloomroot rot; thorns | Drowned, quiet | Cold forge, grey coals | Closed road, broken bridge | Sealed | Kites down, storms | Closed, mist | Camp notes only |
| After Chapter 2 | Thorns gone; flowers; notice board; Tobin market | Accessible | Accessible | — | — | — | — | — |
| After Chapter 3 | Wish glow; seals; promises | — | — | — | — | — | — | — |
| After Chapter 4 | — | Water still; Tidewatch shop; gate lit | — | — | — | — | — | — |
| After Chapter 5 | — | — | Forge warm; miners return; siphons gone | West road opens | — | — | — | Plateau reachable |
| After Chapter 6 | — | Ferry loop | — | Bridge, lighthouse, archive, alliance | Road open | — | — | — |
| After Chapter 7 | — | Smuggler's Stair | — | Prisoners return | Shrine purified; garden can bloom | Trail opens | Boat rumour | — |
| After Chapter 8 | — | Boat to Saltmere opens | — | — | — | Kites fly; storms steady | Reachable | — |
| After Chapter 9 | — | — | — | — | — | — | Tide still; name carved | Final barrier can open |
| After Chapter 10 | — | — | — | — | — | — | — | Barrier broken; stair open; Last Step Camp |
| Ending | Ending world line; notice board; lanterns | Ending world line | Ending world line | Ending world line | Ending world line | Ending world line | Ending world line | Ending world tone |

World states are additive flags and derived values. Existing flags (`boss1`,
`boss2`, `boss3`, `veilgate_open`, `grotto`, `wellBlessing`, `ending`, `ended`)
keep their names and meanings.

## 8. Hidden locations and optional exploration

Every region has optional content (full list in document 03). Categories:

- **Element-locked chests** — Fire vines, Earth cracked walls, Water runes, Wind
  sealed lids. Existing three seals stay the only seals needed for the secret
  ending; new caches add gear and lore.
- **Optional sub-areas** — Saltwind Shallows, Slag Vault, Skywatch, Tidelock
  Vault, Ashfall Overlook and hidden grottoes/cellars.
- **Optional mini-encounters** — Slag Warden, Kite Warden, Bogmaw and the four
  Echo Trials are optional; Tidebound Sentinel, Confessor Vey and the Black
  Boatman are on the main path.
- **Lore collectibles** — drowned locket, Liora's letters, the Gatewright's
  ledger, the First Hearth tablet.

No optional area gates a main ending. Optional areas can add gear, lore,
epilogue lines and the secret-ending requirements only through the six existing
promise quests and the three existing seals.
