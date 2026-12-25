# Aetherfall / MYRAVEL — Stage 28 World & Gameplay Polish Report

Date: 2026-12-25
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `fa99bef` (Stage 27 merge, same as `main`)
Note: project files, package ID (`com.aetherfall.game`) and public asset names are unchanged. The work is on the MYRAVEL polish brief; no rename was performed.

## What was inspected first

- Repository, branch and commit history; existing reports for Stages 16–27.
- All Godot scripts (`World.gd`, `Player.gd`, `Enemy.gd`, `Npc.gd`, `HUD.gd`, `Menu.gd`, `MapView.gd`, `TouchControls.gd`, `Data.gd`, `State.gd`), scenes, data (`areas.json`, `map.json`, config, items) and tests.
- The HTML reference `Aetherfall.html` (five outdoor areas) and the existing world audit tool.
- Existing automation: Stage 22 (270), Stage 23 (51), Stage 24 (47), Stage 25 (111), Stage 26 (42), Stage 27 combat audit (528).

## 1. Mobile HUD and touch controls redesigned

`godot/scripts/ui/TouchControls.gd`
- The joystick is now drawn (outer disc, rim, four direction ticks, a knob that follows the finger). It is no longer a square colour block. It sits bottom-left at `(76, H-78)`.
- The seven actions stay and keep their order/actions: ATK, DODGE, SPEC, JUMP, ELEM, USE, HEAL.
- Consistent sizes (ATK 68 px, the other six 56 px), consistent 12 px rounded corners, action colours, 2 px borders, outlined labels, even spacing in a compact right-hand cluster.
- Press feedback: the pressed button brightens and sinks slightly; release restores it.
- The ELEM button shows the current element name and takes the element colour.
- True multitouch is kept: per-finger touch index, the joystick claims only the left zone, buttons never share a finger, releasing one finger never cancels another control. ATK stays at `(W-64, H-64)`, the joystick at `(76, H-78)` and the prompt at `H-98` so earlier layout checks still hold.

`godot/scripts/ui/HUD.gd`
- New rounded status panel behind the readouts: HP bar + numbers, energy bar + number, coloured emblem dot + element name, level, XP bar, gold coin dot + gold.
- LOG / MAP / BAG buttons restyled, same 8 px right margin, evenly spaced.
- New area-name banner shown briefly on arrival.
- Boss bar, wave banner, cast label, toasts, flash, prompt and the defeat/retry overlay all kept; readable outlined text everywhere.

## 2. Every house and building — one main entrance

Problem found: each village house sprite already draws a door, and the world also drew a second `door_wood` sprite 10–20 px below it. That made every house look like it had a small door and a large door.

Fix:
- `godot/data/areas.json`: the three village house doors (Tobin's Trading Post, The Lantern Rest, Elder Maren's Cottage) no longer carry `door_tex`; their triggers are centred on the house front at the baked door (`x = house.x`, `y = house.y + 40`).
- `World.gd`: no second door sprite is drawn over village house fronts. A soft warm entrance glow and a label mark the single entrance. Each house door also has an interactable prompt (USE) in addition to walking through it.
- All house return spawns now match the new interior spawn point.
- Every other door in the game was re-audited by `tools/world_audit.py`: 0 errors, 0 warnings (doors in bounds, ways back, return spawns outside doors, map links matching doors).

## 3. Interiors fully fixed and full-screen

The three interiors were rebuilt for full-screen presentation (`godot/data/areas.json`, `godot/scripts/world/World.gd`):
- Rooms are now 640x360 (the base viewport), with furniture, signs, props, rugs and the hidden stash/ledger laid out for the larger space.
- On any screen shape the room is fitted (camera zoom = `min(view/room)`) and centred, so the complete room is visible. On wider or taller screens the floor, tint and wall bands extend to the screen edges, with matching colliders, so the room always covers the whole playable screen and no exterior is visible.
- The camera stays fixed on the room centre while inside (it never follows Ayla), and the walkable rect (`play_bounds`) follows the extended walls.
- Walls enclose the room on all four sides; the exit door sits on the bottom wall at the screen edge, with the door art, a label to its left, and a trigger band that adapts to the aspect ratio.
- A viewport resize or rotation while inside rebuilds the room for the new shape.
- The Skyward Temple is handled as a hall: its north arch door stays where the art places it, and only the sides extend on wide screens.
- All three interiors were entered and exited by walking in the tests; screenshots were reviewed (`screenshots/stage28/interior_shop.png`, `interior_inn.png`, `interior_cottage.png`).

## 4. World map visual and functional upgrade

`godot/scripts/ui/MapView.gd`, `godot/data/map.json`, `Menu.show_map`, `World.load_area`, `State.gd`
- Visual: coast/sea with waves, a river from the northern hills to a lake and the sea, forest canopy, snow-capped mountains, lava glow in the Cinder Caverns, fields around Lumen Hollow and the Training Yard, clouds over the Skyward Temple, road shoulders with a centre stripe, a bridge where the Ruins road crosses water, and unique landmark icons for each region (village house, forest tree, crossed swords for the yard, ruins columns, cavern mountain, Veil Gate arch, temple).
- Functional: every drawn node is a real playable area; every drawn road matches a real pair of doors (interior nodes stay hidden); node positions were retuned so labels no longer overlap each other or the footer.
- States: current (pulsing gold ring + "- you"), visited (coloured icon + tick badge), unvisited (coloured icon, no tick), locked (grey padlock + reason), unknown/future (dark "?" node). New `visited` map in the save data (old saves migrate safely).
- Tap travels only when a node is discovered and unlocked; locked nodes explain how to unlock them; the footer shows the current region, a hover/tap note, a legend and the locked-place list.

## 5. Regions feel alive (existing content preserved)

- All five reference areas keep their spawns, doors, NPCs, signs, chests, leaves, pickups, props, foes, bosses, shrines and secrets; Veil Gate and Skyward Temple keep their Stage 25 content. The world audit still reports 0 errors / 0 warnings against the HTML reference.
- Added: area-name banner on arrival, region visited tracking, count of ambient/POI checks in the new test suite (each outdoor region keeps encounters, landmarks and something to discover).
- No placeholder or filler regions were added.

## 6. Combat preserved

- No combat code was changed in this stage. Stage 27 combat audit re-run: 528 passed, 0 failed.
- Stage 28 adds checks that attack FX still spawn near the sword, hits still damage enemies, emblem switching still updates the HUD and element, Fire stays red/orange, Water stays blue, and the four element palettes are present.
- Touch redesign keeps all combat controls (attack, dodge, jump, special, heal, emblem switch, use) and their simultaneous use.

## 7. Technical requirements

- Godot 4.3 and the existing project architecture are unchanged.
- Save data compatibility kept; new `visited` field migrates old saves; equipment, gold, quests, flags, XP, inventory survive save/load (tests).
- Package ID, project filename, public asset names unchanged.
- No platform-specific code added; Android touch path and desktop keyboard path both tested.

## 8. QA results (final code, after removing the temporary screenshot hook)

| Check | Result |
| --- | --- |
| Headless import | clean, no script errors |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite (new) | 39 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

New suite `godot/tests/Stage28PolishTests.gd` / `.tscn` covers: single aligned house entrance per house, no duplicate door sprite, door prompts, enter/leave all buildings, interior full-screen cover/zoom/camera/walk-bounds/exit at 16:9 (1280x720), 20:9 (2400x1080) and 4:3 (1024x768), wall enclosure, HUD/touch layout and overlap checks at three aspect ratios, four-finger simultaneous input, emblem HUD sync, area banner, map nodes/links/states/locking/visited, region content and ambience, combat FX checks, save round trip and old-save migration.

Screenshots (rendered from the Web export at 1280x720, SwiftShader Chromium):
- `screenshots/stage28/village_hud.png` — redesigned HUD and touch controls in Lumen Hollow
- `screenshots/stage28/village_attack.png` — village with attack FX
- `screenshots/stage28/interior_shop.png` — Tobin's Trading Post, full-screen interior
- `screenshots/stage28/interior_inn.png` — The Lantern Rest, full-screen interior
- `screenshots/stage28/interior_cottage.png` — Elder Maren's Cottage, full-screen interior
- `screenshots/stage28/world_map.png` — upgraded world map with visited/locked states

The screenshots were taken through a temporary web-only query hook in `Main.gd`. The hook was removed before the final tests and the APK build; it is not in the committed code.

## 9. Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,623,609 bytes** (78.80 MiB)
- SHA-256: `01952f03d636ab2a407b0ab002ac82b68ec959ea61a439abd0235a284c4acf60`
- Package: `com.aetherfall.game`, versionName `2.0.0`, versionCode `1`, minSdk 21, targetSdk 34
- ABIs: `arm64-v8a`, `armeabi-v7a`
- Signature: v1, v2 and v3 verified (`apksigner verify --verbose`, 1 signer). Signed with the existing debug keystore (no release keystore exists in the project).
- Tests are excluded from the APK (no `tests/` entries).
- Note: GitHub warns that this 78.8 MB file is above the 50 MB recommendation.

## 10. Known issues / not covered

- No physical Android device or emulator was available. Touch feel, performance and real safe areas on hardware remain unverified.
- The APK is signed with the debug keystore because the project has no release keystore.
- Interior art still uses the existing procedural furniture sprites; the rooms are functional and full-screen but no new painted furniture art was added.
- The Skyward Temple and Veil Gate keep their Stage 25 art (the Veil Magister still reuses tinted Ashen Warden frames).
- Screenshots were captured in a desktop Chromium at 16:9 only; the 20:9 and 4:3 layouts are covered by automated layout checks, not by rendered images.
- First-pass balance numbers (XP curve, boss damage, Veil Magister 520 HP) are unchanged and still need play-test tuning.
