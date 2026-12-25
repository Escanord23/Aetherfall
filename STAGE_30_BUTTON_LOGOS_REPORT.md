# Aetherfall — Stage 30: Button Logos Report

Date: 2026-12-25
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `26bc01f` (Stage 29)
Scope: give each on-screen button a logo that shows its action. Buttons keep their existing size, position, colours, press feedback and multitouch behaviour.

## Action buttons (`godot/scripts/ui/TouchControls.gd`)

Each of the seven buttons now draws a vector logo on a child overlay: the icon on top and the text label underneath. Icons are drawn in code, so they stay sharp at any screen size.

| Button | Logo |
| --- | --- |
| ATK | A diagonal sword with gold guard and pommel, inside a slash arc |
| DODGE | Two right-pointing chevrons with two speed lines |
| JUMP | An upward arrow above a curved leap arc |
| SPEC | A large four-point power star with two small sparks |
| ELEM | A diamond split into the four element colours (fire orange, water blue, earth green, wind pale) with a white rim. The label shows ELEM and the current element name, and the button still takes the element colour |
| USE | A pointing hand |
| HEAL | A heart with a plus sign cut into it |

- The buttons' text is now empty; the overlay draws the label with an outline. The label is also stored in the button table (`label`) and set as the button tooltip.
- The ELEM overlay redraws when the equipped element changes.
- Sizes, positions, actions, press feedback and touch handling are unchanged.

## Top HUD buttons (`godot/scripts/ui/HUD.gd`)

The three top-right buttons also draw a logo on a child overlay: LOG shows a three-line journal list, MAP shows a location pin, and BAG shows a satchel. The text labels sit beside the icons. Button size, position and behaviour are unchanged.

## Tests

| Check | Result |
| --- | --- |
| Headless import | clean |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite | 41 passed, 0 failed (40 + 1 new button-logo check) |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

The new check in `godot/tests/Stage28PolishTests.gd` verifies that all seven action buttons have the correct label and a valid icon overlay with a draw handler, and that the three top HUD buttons have their icon overlays.

## Screenshot

![Village with button logos](screenshots/stage30/village_buttons.png)

Captured at 1280x720 (2x scale) from the Web export with a temporary query hook in `Main.gd`. The hook was removed before the final tests and the APK build; it is not in the committed code. A second capture in the shop is at `screenshots/stage30/shop_buttons.png`.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,684,485 bytes** (78.85 MiB)
- SHA-256: `28a2fa08bac203bd5e7f79b9790e379ee51e4d3a110909343371c6cc9e41263d`
- Package `com.aetherfall.game`, version 2.0.0, ABIs arm64-v8a and armeabi-v7a.
- Signed with the existing debug keystore; v1, v2 and v3 signatures verified with `apksigner`.
- No `tests/` entries.
- Download: https://raw.githubusercontent.com/Escanord23/Aetherfall/freebuff/8e81cf40e1ded60e6adf4166/godot/build/Aetherfall.apk

## Known issues

- No physical Android device or emulator was available, so the icons were checked in the Web build at 16:9 only.
- The screenshot hook is removed; button drawing itself was checked visually at 1280x720 and by the layout and logo tests at 16:9, 20:9 and 4:3.
