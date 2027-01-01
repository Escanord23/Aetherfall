# Stage 46 Test Report - Emberdeep

All tests ran headless with Godot 4.3 (`/tmp/godot.sh --headless --path godot res://tests/<Suite>.tscn`) on Linux. No device, emulator, browser or on-screen run was used.

## Health suites (exit 0)

| Suite | Passed | Failed |
| --- | --- | --- |
| Stage22Tests | 277 | 0 |
| Stage23GearTests | 51 | 0 |
| Stage24Tests | 47 | 0 |
| Stage25Tests | 111 | 0 |
| Stage26Tests | 42 | 0 |
| Stage28PolishTests | 47 | 0 |
| Stage38Tests | 60 | 0 |
| Stage39CollisionTests | 102 | 0 |
| Stage40Tests | 128 | 0 |
| Stage42Tests | 114 | 0 |
| Stage43Tests | 108 | 0 |
| Stage44Tests | 49 | 0 |
| Stage45Tests | 34 | 0 |
| **Stage46Tests (new)** | **120** | **0** |
| StageCombatAuditTests | 528 checks | 0 |
| **Total** | **1818** | **0** |

Audits: `python3 tools/world_audit.py` -> 0 errors, 0 warnings. `python3 tools/stage41_audit.py` -> Errors: 0, Warnings: 0 (17 existing / 13 planned areas, 16 existing / 15 planned routes).

## What Stage46Tests covers (120 checks)

Data: 17 areas, 17 nodes / 16 links, five implemented Emberdeep locations, six landmarks, unchanged regional order (Emberdeep, Hollowmere, Spiral Cloister, Galecliff, Drowning Coast, Veil Gate, Skyward), four items, three gear atlases, six enemy types, mini-boss frame sets (`sl_`, `ca_`), single siphon texture, three NPCs (sprite, dialogue, NPC data, portrait, title mapping), Orrin's cryptic offer, 17 quests, four new timeline events, six promise quests untouched.

Travel and areas: each new area loads, NPCs/POIs/chests/finds/foes/mini-boss are present, hidden nook is hidden; caves west -> Ember Forge; Emberfall Mine gated by `quest_embers`; Slag Vault gated by `emberfall_cleared` (via the Slag Warden); Overlook gated by `boss2` (via the Ashen Warden); every gated route works after its flag is set and lands in the target area.

Puzzles: scald vent (wrong element = hint only, Water opens the shaft, no damage); mine pylons (wrong element = no effect and no damage; out-of-order touch resets the sequence, dims pylons and keeps the seal closed with no damage and no hazard; Water, Earth, Wind opens the east seal; solved seal stays open after reload); vault sockets (Water first resets cleanly; Earth, Water, Wind opens the vault gate; no damage); Forgefire Anvil (cold = hint and no heal; lit = full heal and save).

Quests: Orrin offers `watchfire` (accept + timeline choice), Water on a brazier does nothing, Fire lights all three, goal completes, turn-in pays 40 gold + potion; siphon stones ignore Fire and break to Water, all three complete the goal, turn-in pays 80 gold, 2 potions and the equippable Emberglass Charm; Dalk gated until `embers`, Rilla gated until `emberfall_cleared`; tokens collect in the mine (2) and vault (1), turn-in pays 90 gold, tonic and the equippable Miners' Lantern; Ashe's `fireheart` quest goal follows the Warden and the siphon, turn-in pays 120 gold; the Slag Vault strongbox gives and equips the Cinder Mantle.

Combat: Slag Warden shield (non-Water reduced, Water opens a 4.2 s window, full damage inside it, summon at 66%, rewards/flags/event once); Cinder Alpha (nimble to non-Water, Water stronger, exposed after a pounce, pounce trail, rewards/flags/event once); Ashen Warden (no siphon at start, phase 2 spawns one siphon in the Cinder Caverns at ~(860, 560), warded before the Quench, Quench hold ~2 s while it lives, heals ~6 HP/s, hit only while quenched with Water 1.6x vs others 0.7x, break clears the link and records the event, no healing and 3.2 s hold after the break, no second siphon at phase 3, `boss_down("ashenwarden")` silences the siphon, grants the Emberheart and records both events); Cinder Hound and Ash Wisp spawn; the Ash Wisp leaves a delayed ember pool.

Save: `Timeline.sync` derives the three new events; puzzle flags, mini-boss flags, the Emberheart, the new accessories and the equipped mantle survive a JSON save/adopt round trip; gold marker preserved.

## Existing suites adapted (expected count/data updates only)

- Stage23GearTests: accessories 8 -> 11, gear frames 8064 -> 10080, new accessory ids.
- Stage24Tests / Stage26Tests / Stage45Tests: gate flag lists include `emberfall_cleared` and completed `embers`; area count 13 -> 17.
- Stage28PolishTests / Stage42Tests / Stage43Tests: playable 10 -> 14, planned future locations 17 -> 13, quests 13 -> 17, areas 13 -> 17, map 13/12 -> 17/16.
- Stage39CollisionTests: the walkability pass opens the Emberdeep gates and gated doors before flooding; caves solids check now expects 6 rocks, the siphon stone (`r3prop`) and the lava pools.
- Stage44Tests: accessories 11, combinations 704, NPCs 12.
- Stage45Tests: NPC counts 9 -> 10 in the areas it walks, 12 dialogue nodes; data MD5 baselines updated to the Stage 46 files (Stage 45 checks still verify unchanged content against those baselines).

## Not checked

- No physical Android device and no emulator: no touch input, no real frame pacing, no save-file I/O on device.
- Visual review is limited to eleven Web-browser captures in `screenshots/stage46/` (see the implementation report, section 7); they were inspected and show the five areas, the wrong-order reset, both mini-bosses, the phase-2 Warden with the siphon, the world map, Orrin's dialogue and the Miners' Board clue. Small-screen readability on a phone, all animation frames and the new NPC portraits at other sizes were not reviewed on a device.
- Balance was not play-tested by hand; HP, damage and reward values are design values only.
- No external reference exists for the four new areas; only `caves` is compared against the reference by `world_audit.py`.
