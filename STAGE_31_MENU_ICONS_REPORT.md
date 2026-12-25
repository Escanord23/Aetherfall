# Aetherfall — Stage 31: Menu Panel Icons Report

Date: 2026-12-25
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `c2bc35f` (Stage 30)
Scope: add matching icons to the remaining menu panels so every screen looks as finished as the HUD. No gameplay, prices, quests, items or panel text changed.

## What was added (`godot/scripts/ui/Menu.gd`)

A new heading helper draws a panel title with an icon inside a small rounded navy badge. The badge uses the same navy fill, soft purple border and rounded corners as the HUD buttons, and the icons are vector-drawn in the same cream/gold style as the touch-button logos.

| Panel | Title | Icon |
| --- | --- | --- |
| Shop | Tobin's Wares | Coin purse with a gold coin |
| Inventory | Bag | Satchel with handle, flap and gold buckle (same mark as the BAG button) |
| Quest log | Quest Log | Three-line bullet list (same mark as the LOG button) |
| Map | Map | Location pin (same mark as the MAP button) |
| Dialogue and choices | (screen title) | Speech bubble with three dots |
| Ending screen | (ending title, keeps its ending colour) | Gold four-point star with two sparks |

All other labels, buttons, prices and layouts in these panels are unchanged.

## Test updates

The heading is now a row (icon + title label), so the title label is nested one level deeper. The `_labels_text()` helpers in `Stage22Tests.gd`, `Stage24Tests.gd`, `Stage25Tests.gd` and `Stage26Tests.gd` now collect labels from child containers too. The title text and all button checks work as before.

A new check in `godot/tests/Stage28PolishTests.gd` opens the shop, bag, quest log and map panels plus a dialogue screen, and verifies that each has an icon element named `MenuIcon_*` and the expected title text. The Stage 28 suite now has 42 checks.

## Test results

| Check | Result |
| --- | --- |
| Headless import | clean |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite | 42 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

## Screenshots (`screenshots/stage31/`, 1280x720, rendered from the Web export)

![Shop panel](screenshots/stage31/panel_shop.png)
![Quest log panel](screenshots/stage31/panel_quest_log.png)
![Bag panel](screenshots/stage31/panel_bag.png)
![Map panel](screenshots/stage31/panel_map.png)

As before, the screenshots used a temporary Web-only query hook in `Main.gd` to open each panel. The hook was removed before the final tests and the APK build; it is not in the committed code.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,688,581 bytes** (78.86 MiB)
- SHA-256: `f310a207e01cd182187ecfc2f1209be0a21b2581557125d85096e6d64e13d0bb`
- Package `com.aetherfall.game`, version 2.0.0, ABIs arm64-v8a and armeabi-v7a.
- Signed with the existing debug keystore; v1, v2 and v3 signatures verified with `apksigner`.
- No `tests/` entries.
- Download: https://raw.githubusercontent.com/Escanord23/Aetherfall/freebuff/8e81cf40e1ded60e6adf4166/godot/build/Aetherfall.apk

## Known issues

- No physical Android device or emulator was available. The panels were viewed in the Web build at 16:9 only.
- The dialogue and ending headers were checked by the automated test, not by screenshots.
- Other small menu list labels such as "Equipped:", "Inventory:", "Consumables:" and "Tools:" stay as plain text labels.
