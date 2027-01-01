# Stage 46 Implementation Report - Emberdeep (Region 3)

Godot 4.3 Android project of Aetherfall. No Phaser project. No rename of package (`com.aetherfall.game`), project files, assets, area/quest/boss/item ids or save format (`save_version` stays 2). The regional order is unchanged: Emberdeep, Hollowmere, Spiral Cloister, Galecliff Highlands, Drowning Coast, Veil Gate and Skyward Temple.

This stage builds Region 3 on top of the existing `caves` (Cinder Caverns) and the Stage 41 blueprint. Emberdeep is playable end to end; the stage is not a claim that the whole game is complete. No physical-device test and no visual capture were done (see the Test Report).

## 1. World (built first)

Areas: 13 -> 17. `caves` is expanded, four areas are new.

| Area | Size | Role | Enemies | Exit / boss |
| --- | --- | --- | --- | --- |
| Cinder Caverns (`caves`, existing) | 1000x640 | hub and final arena | existing foes + Ashen Warden | Orrin, watch-braziers, siphon stone, doors west (Ember Forge), east (Emberfall Mine), south (Ashfall Overlook) |
| Ember Forge (`ember_forge`) | 900x620 | hub | none | Dalk, Rilla, Forgefire Anvil, supply chest, board sign |
| Emberfall Mine (`emberfall_mine`) | 1100x700 | puzzle dungeon | Cinder Hound x3, Ash Wisp x2, Magma Brute, Slag Warden | scald vent, three pylons, east seal, chest, two miner tokens |
| Slag Vault (`slag_vault`) | 900x600 | puzzle vault | Ash Wisp, Cinder Hound x2, Magma Brute | three sockets, tally lock, strongbox (Cinder Mantle), third token |
| Ashfall Overlook (`ashfall_overlook`) | 1000x620 | mini-boss arena and view | Ash Wisp x2, Cinder Hound x2, Cinder Alpha | siphon stone, cache chest, hidden nook |

- New doors: `caves <-> ember_forge` (open), `caves <-> emberfall_mine` (needs `quest_embers`, deny "The forge must breathe before the mine can."), `emberfall_mine <-> slag_vault` (needs `emberfall_cleared`, deny "The Slag Warden still bars the vault."), `caves <-> ashfall_overlook` (needs `boss2`). All doors have a working return and safe arrival points.
- Map data: `map.json` has 17 nodes and 16 links (Ember Forge, Emberfall Mine, Slag Vault, Ashfall Overlook added). `world_map.json`: `r3_emberdeep` is `implemented`; the four locations are `implemented`; four landmarks are added (First Hearth, Order Siphon, Emberfall Mine Head, Ashfall Overlook) for six in the region.
- Art (`tools/make_stage46_tex.py`): `ed_basalt`, `ed_path`, `ed_forge`, `ed_siphon`, `ed_siphon_broken`, `ed_rune_pylon`, `ed_gate_seal`, `ed_scald_vent`, three NPC sprites, three gear atlases (`cinder_mantle`, `emberglass_charm`, `miners_lantern`, 490x624), and 21 frames each for the two mini-bosses (`sl_*`, `ca_*`, 64x64, built on the brute animation table).
- `caves` reference-audited data (NPC, signs, chests, props) lives in new `r3_*` keys; `world_audit.py` stays clean (0 errors, 0 warnings).

## 2. Discoverable puzzles, fair logic, clean resets

All clues are in-world text; nothing needs guessing, and no wrong answer hurts Ayla.

- **Scald vent (Emberfall Mine, x=660):** the vent blocks the shaft and roars. Touching it with Water sets `ed_scald_vent`, opens the shaft gate and quiets the vent. Any other element only gives the hint "The scalding vent roars with dry heat. Water would cool it." The slab at the caverns and the Forge board both say: "When the vent roars, drown it."
- **Mine pylon order (Water -> Earth -> Wind):** the "Miner's Tally" sign at the mine entry and the Forge board read: "First cool the breath, then break the stone, last sweep the dust." The three pylons are tinted per element and name their element. A pylon only answers the matching element (wrong element: hint only, no reset). A correct first or second pylon glows bright and counts up. A pylon touched out of order dims every pylon, clears the sequence, shows "WRONG ORDER - RESET" and the toast "The runes dim and wake again. Read the tally, then start over." No damage, no hazard. Completing the order sets `ed_vent_order` and opens the east seal (`ed_vent_seal`).
- **Vault tally lock (Earth -> Water -> Wind):** the "Old Tally" sign in the Slag Vault reads: "We broke the stone. We cooled the steel. We blew the dust clear." Three sockets at x=400 use the same rules and reset the same way. Completing the order sets `ed_tally_lock` and opens the vault gate (`ed_tally_lock`), which reveals the Slag Vault strongbox (120 gold + Cinder Mantle).
- **Gate logic:** `_add_gate` builds a full-height wall across the shaft with one gap, every piece tagged with its gate id; `_open_gate` removes only that gate's solids and sprites. A solved gate is not rebuilt when the area reloads.
- **Forgefire Anvil (Ember Forge):** with `quest_done("embers")` it heals fully and saves the game; before that it gives a hint about Ashe and the Emberstones.

## 3. NPCs and quests (13 -> 17 quests)

- **Gatewatch Orrin** (`gatewatch_orrin`, Cinder Caverns, wary and cryptic): new sprite, portrait, NPC data, four-part dialogue and lore topic. He counts the dark braziers, hints at the mine's rule and at "what drinks a Warden's heart", and gives the entry quest **The Gatewatch's Embers** (`watchfire`, Side): light three watch-braziers with Fire (`ed_watch_1..3`). Other elements only get a hint. Reward: 40 gold + potion.
- **The Fireheart** (`fireheart`, Main, Ashe, after `embers`): goal = quell the Ashen Warden and break the heart siphon. Reward: 120 gold + tonic; the Emberheart itself comes from the Warden.
- **Silence the Siphons** (`siphon`, Side, Foreman Dalk in Ember Forge, after `embers`): drown three Order siphon stones with Water (`ed_siphon_1..3`, in the caverns, the mine and the Overlook). Fire "only feeds them". Reward: 80 gold + 2 potions + Emberglass Charm.
- **The Miners' Tokens** (`miners`, Side, Rilla in Ember Forge, after `emberfall_cleared`): find three tokens (`s18_f_token_1..3`; two in the mine, one in the Slag Vault). Reward: 90 gold + tonic + Miners' Lantern.
- New items: `emberheart` (quest), accessories `cinder_mantle` (+15 HP, +3 DEF), `emberglass_charm` (+8 HP, +6% damage, regen), `miners_lantern` (+10% damage, +5 HP). Accessories 8 -> 11; `gear.json` and equipment work as for earlier accessories.
- `Data.gd`: `QUEST_META`, `QUEST_IDS`, `choice_defs`, `affinity_rules`, `quest_goal`, `NPC_BASE`, `NPC_FOOT`, `LORE_BASE`, `finds` (mine tokens, vault token), `finds16` (hidden `ashfall_nook`), `sign_lines` (five new signs, flag-aware), `plaque_lines` (caves tablet gets new lines after `embers` / `boss2`), `map_unlocked`, `map_lock_note`, `enemy_frames` (own `sl_`/`ca_` sets; single static siphon texture). `Timeline.gd`: new events and quest choices, sync for `slagwarden_down`, `cinder_alpha_down`, `ed_heart_siphon`. `PortraitArt.gd`: three new characters and art. `HUD.gd`: mini-boss names.

## 4. Monsters, mini-bosses, and the unique final boss mechanic

- Region monsters (existing art, Fire palette): **Cinder Hound** (dasher; its lunge leaves an ember trail), **Ash Wisp** (spitter; its shot leaves a delayed ember pool where Ayla stood), **Magma Brute** (brute slam).
- **Slag Warden** (Emberfall Mine, 340 HP): armored furnace golem with its own `sl_*` frames. Its iron shield turns non-Water hits to 30%. Water cools it for 4.2 s (`mb_vuln_until`), during which every element deals full damage and Water 1.35x. It calls two Cinder Hounds at 66% and 33%, and slams with a three-burst vent pattern. Water is its weakness. Defeat sets `slagwarden_down` and `emberfall_cleared`, records `miniboss_slagwarden_vanquished`, pays 55 gold + 40 bonus gold and opens the vault road.
- **Cinder Alpha** (Ashfall Overlook, 260 HP): giant ember hound with its own `ca_*` frames. It pounces in a line with an ember trail; after each pounce it is "EXPOSED" for about 1 s and takes 1.35x from everything. Water always hurts it (1.15x); other elements are reduced (0.7x) and show "NIMBLE". It calls two Cinder Hounds at 50%. Defeat sets `cinder_alpha_down`, records `miniboss_cinder_alpha_vanquished`, pays 50 gold + 80 bonus gold.
- **Ashen Warden - Emberheart Siphon** (Cinder Caverns arena): at phase 2 the Warden grows an `order_siphon` at (860, 560) (once per fight). While it lives:
  - the Quench hold drops from 3.2 s to 2.0 s;
  - the Warden heals about 6 HP/s (not while phasing or quenched);
  - the siphon is warded: every hit is deflected with "WARDED - QUENCH THE WARDEN".
  While the Warden is quenched (`state == "quench"`) the ward drops: Water deals 1.6x and other elements 0.7x. When it breaks, the flags `ed_heart_siphon` and the event `emberheart_siphon_broken` are set, the Warden stops healing and its Quench hold returns to 3.2 s. The siphon does not return. If the Warden dies first, `boss_down("ashenwarden")` silences any remaining siphon without extra reward and grants the Emberheart and the Warden Heart. HP, phases, attacks and the 180 gold / 140 XP of the Warden are unchanged.

## 5. Files changed

- New: `tools/make_stage46_tex.py`, `godot/tests/Stage46Tests.gd`, `godot/tests/Stage46Tests.tscn`, this report, `STAGE_46_TEST_REPORT.md`, new textures and gear atlases.
- Data: `godot/data/items.json`, `gear.json`, `enemies.json`, `areas.json`, `map.json`, `world_map.json`, `script.json`.
- Scripts: `godot/scripts/autoload/Data.gd`, `Timeline.gd`, `godot/scripts/world/World.gd`, `Enemy.gd`, `godot/scripts/ui/HUD.gd`, `PortraitArt.gd`.
- Tests/tools: count updates in Stage23/24/26/28/39/42/43/44/45 tests; `tools/stage41_audit.py` (Region 3 areas and routes are now existing: 17 existing / 13 planned areas, 16 existing / 15 planned routes).

## 6. Limits of this verification

- Everything was verified headless: logic, data, collision, flood-fill walkability, live door triggers, scripted mini-boss/boss states, save round trip, and text audits. No real device or emulator was used, no touch input was tried, and no frame was viewed by eye. The new areas, bosses and UI wording should be judged on a device before this stage is treated as finished.
- Balance numbers (HP, damage, rewards) are set by design and checked by tests; they were not tuned by live play.
- The `caves` reference comparison passes, but the four new areas have no external reference: they follow the game's own conventions.

## 7. Screenshots (added after the test run)

`screenshots/stage46/` holds eleven real captures of the running game: `01_cinder_caverns_orrin`, `02_ember_forge_hub`, `03_emberfall_mine_entry`, `04_mine_pylon_wrong_order_reset`, `05_slag_vault_sockets`, `06_slagwarden_fight`, `07_cinder_alpha_fight`, `08_ashen_warden_siphon_phase2`, `09_world_map`, `10_orrin_dialogue`, `11_forge_sign`.

How they were made: a small capture harness (`godot/vis46/Vis46Capture.gd/.tscn`, not part of the game; the main scene is still `res://scenes/Main.tscn`) drives the real `Main.tscn` through those eleven situations. The project was exported to Web with that scene as the temporary entry, served locally, and a headless Chromium browser took one 1280x720 picture per situation. For the three boss shots the touch buttons were hidden so the boss and the siphon are visible; the HUD stays. No game logic or data was changed for the captures. These are desktop-browser renders, not Android device captures.
