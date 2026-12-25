# Aetherfall — Stage 34: Parchment Quest Log and Map Report

Date: 2026-12-25
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `b8f4ecf` (Stage 33)
Scope: restyle the Quest Log and Map panels in the same parchment sheet as the Shop and Bag, so every menu is one screen. No quests, rewards, map nodes, links, locks, travel rules, saves or prices changed.

## What changed

`InventoryView.gd` now has four modes that share one sheet: `shop`, `inventory`, `log` and `map`. They share the parchment sheet, the left iron-framed card with the five top icons, the orange ribbon, the dark info panel, the detail strip, the close button and one bottom tab bar.

### Shared bottom tab bar
- Four tabs with icons: **Shop** (stall), **Inventory** (satchel), **Log** (open book) and **Map** (compass).
- The active tab has an orange halo and underline.
- Tapping a tab opens that sheet. This also wires the Inventory tab from the Shop and the Shop tab from the Bag.

### Quest Log sheet (`log`)
- Left card: large open journal with a quill and an orange bookmark, halo behind it, ribbon reading "AYLA - LEVEL n". The bottom panel shows "QUESTS DONE" with a big `done / total` in gold and "XP" with `into / need`.
- Right side: title "Quest Log", hint "Tap a quest to see its details.". The six quests are rows in dark iron-framed cards with rivets, like the item tiles. Each row has a status badge (gold check for DONE, orange diamond for active, grey dash for not accepted), the quest name, and a second line with type and state (`Main - DONE`, `Side - Glowleaves 2/3`, `Exploration - Not accepted`).
- Tap a row to select it (gold outline). The detail strip shows the quest name, reward (gold, items, gear, 60 XP) and description.
- With no quest selected, the detail strip shows the ending line: "Ending reached: <title>" with the timeline count, or "No ending yet." with the Wellheart Altar hint.
- `Menu.gd`: added `_log_model()`. The old text list of the log is still built in the hidden `menu.vbox`, so older tests keep working.

### Map sheet (`map`)
- Left card: large compass rose with an N marker, warm halo and gold studs, ribbon reading "MAP OF VEYRA". The bottom panel shows "YOU ARE IN" with the current area name and "FOUND" with `discovered / 7`.
- Right side: title "Map", hint "Tap a discovered area to travel there.". The drawn map sits in an iron-framed panel in parchment colours: torn-tan land, pale sea with waves, fields, forests, river, lake, mountains, lava glow, clouds and chart lines. Roads use the same open road, dashed locked road and bridge rules as before.
- Nodes use round badges with the same area icons as before. States: gold ring and gold "you" label for the current area; green tick badge for visited; blue fill for discovered but not visited; padlock for locked; "?" for undiscovered. Labels read e.g. "Sunken Ruins", "The Veil Gate (locked)", "Skyward Temple (?)", "Lumen Hollow - you".
- Tap a discovered, unlocked node to travel there. This runs the same travel code as before (`close()`, then `world.begin_travel(target, spawn)`). Tapping a locked or undiscovered node selects it and shows the lock note or hint in the detail strip without travelling.
- Hovering a node shows its name, state and note in the detail strip. With nothing hovered or selected, the strip shows the travel hint and the legend line.
- `Menu.gd`: added `_map_model()` and `_map_travel()`. The old `MapView` and text list are still built in the hidden `menu.vbox`, so Stage 24 and Stage 26 keep working.

`Menu.gd` also added `_parchment_nav(mode)` to switch sheets from the tabs, and passes it to `setup()` for all four modes.

## Tests

Stage 28 suite now has 46 checks (was 44). Two new checks inside `_t_parchment_inventory`:
- `log: parchment quest log opens, selects a quest and closes cleanly` — opens the log sheet, checks the parchment is shown instead of the dark panel, checks the six quest rows, taps the Glowleaf Gatherer row through `_gui_input`, checks the selection, then closes through the text-list Close button.
- `map: parchment map shows the regions, locks gated areas and travels on tap` — opens the map sheet, checks the seven visible regions, checks that the Sunken Ruins (discovered, not unlocked) are not open, taps the discovered Whisperwood node through `_gui_input`, waits, and checks the game travelled to `forest` and the menu closed.

| Check | Result |
| --- | --- |
| Headless import | clean |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite | 46 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

## Screenshots (`screenshots/stage34/`, 2560x1440 from the Web build)

![Parchment quest log](screenshots/stage34/log_parchment.png)
![Quest selected](screenshots/stage34/log_selected.png)
![Parchment map](screenshots/stage34/map_parchment.png)
![Locked region selected](screenshots/stage34/map_locked.png)
![After tapping Whisperwood to travel](screenshots/stage34/map_travel.png)

The screenshots used a temporary Web-only query hook in `Main.gd` that set two quest states, gold, discovered areas and visited areas, then opened the log or map. The hook was removed before the APK build. In the browser, the locked Veil Gate tap showed its lock note, and the Whisperwood tap closed the map and loaded Whisperwood.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,750,188 bytes** (78.92 MiB)
- SHA-256: `4789432e29f0b519fc244fab916000a38ce98834d03e9bab4d2e3055918aa878`
- Signed with the existing debug keystore; v1, v2 and v3 verified with `apksigner`.
- No `tests/` entries.
- Download: https://raw.githubusercontent.com/Escanord23/Aetherfall/freebuff/8e81cf40e1ded60e6adf4166/godot/build/Aetherfall.apk

## Known issues

- No physical Android device or emulator was available. Taps, locked note and travel were tried in the Web build at 1280x720 only.
- Tab-to-tab switching was not tapped in the browser (Shop -> Log -> Map -> Inventory); it uses the same tab hit test on every sheet and is covered by the automated open paths, not by a browser click test.
- The quest log with an ending reached (ending title and timeline count in the strip) was checked by the code path, not by screenshot.
- On a tall 9:16 phone the sheet is small with dark bars above and below.
- Selecting a locked node keeps its note in the strip until hover or a new tap.
