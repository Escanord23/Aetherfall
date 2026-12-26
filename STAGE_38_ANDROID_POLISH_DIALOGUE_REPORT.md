# Aetherfall — Stage 38: Android polish and cinematic dialogue

Date: 2026-12-26
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `9ecaa66` (Stage 37)

## Summary

Stage 38 adds a cinematic visual-novel dialogue layer, a tall-screen parchment layout, touch control fixes, and an equipment, world and story audit. Package ID `com.aetherfall.game` and all file and asset names stay the same. Saves, combat, prices, items, stats, quests, map rules, story conditions and the four endings are unchanged. No ending is made canon.

## 1. Cinematic dialogue (new)

- `godot/scripts/ui/DialogueView.gd`: visible dialogue overlay. Burgundy panel with gold double border, corner flourishes, central crest and damask pattern. Large portrait on the right. Chapter banner at the top. Typewriter text, one tap shows the full page, the next tap advances. A blinking gold diamond marks a full page. Player choices sit above the panel and show when the text is complete.
- `godot/scripts/ui/PortraitArt.gd`: original vector portraits drawn at runtime, so no new binary assets are added. Cast: Ayla, Elder Maren, Tobin, Pip, Warden Hask, Archivist Sera, Ashe, Orsolo Vane, the Ashen Warden, and a traveller fallback for future NPCs. Each has 7 expressions (neutral, happy, sad, angry, worried, surprised, serious). `expr_from_text` picks an expression from the words; explicit expressions are set on key lines in `World.gd` and `Data.gd`.
- `Menu.say/choose` keep their signatures and gain optional `expr` / `chapter` arguments. The old `menu.vbox` text list stays in sync for the tests. `panel.visible` is false while the dialogue view is up.
- Open and close animation, text reveal, advancing, choices, and five new tones in `Sfx.gd` (`dlg_open`, `dlg_advance`, `dlg_choice`, `dlg_close`, `dlg_text`).
- Endings: `show_ending()` still builds the ending screen. The epilogue then plays as a cinematic with the cast portrait and the ending title as chapter banner, and the choice-aware epilogue lines. The ending screen is hidden during the conversation and shown when it closes.
- Boss epilogues (Gloomroot, Orsolo Vane) and chapter banners ("The Gloomroot Cleansed", "Chapter 1 Complete") play through the same view.

## 2. Tall-screen parchment menus

- `InventoryView.gd`: landscape keeps the old layout. On tall screens (width < height * 1.08) the sheet reflows: compact hero card header, full-width item area below, bottom tab strip, close button at the top right. Taps map through the same layout (`_design_to_screen`, `tall_layout()`, `tile_screen_rect()`, `action_screen_rect()`, `tab_screen_rect()`, `close_screen_rect()`).
- Bag, Quest Log, Map and Shop all use the reflow.

## 3. Touch controls

- New touches are ignored while a menu or dialogue is open (`world.ui_open`).
- Action buttons win over the joystick zone.

## 4. Fixes found in the Stage 38 visual pass

1. Title "The Ashen Warden" matched the name "Ashe" and showed her portrait instead of the warden. Fixed in `PortraitArt.char_for_title`.
2. Inventory action button taps did nothing before the first draw. Added `_action_ready()`.
3. Tall tab strip sat at the wrong height. Fixed the `_tab_off` y offset.
4. Four-line narration touched the bottom-left corner flourish. Text padding changed (`top_pad 40u`, `bottom_pad 48u`).
5. Chapter banner overlapped the HUD buttons and the ending screen title. The banner now sits below the top bar; the ending screen waits hidden behind the epilogue.
6. Ending banner overlapped the portrait on long titles. The banner now uses the free area left of the portrait and scales the font to fit.
7. Tall Bag: the hero weapon reset the draw transform, so the equipment slots, ribbon and quick slots were drawn unscaled and the right-area backdrop landed on the card. The weapon now uses the card transform and the backdrop is drawn in screen space.
8. Nameplate touched the top-left flourish. Moved right and clamped to the panel.
9. `Stage28PolishTests.gd` click points updated to `_design_to_screen` (headless viewport 640x640 uses the tall layout).

## 5. Automated checks (headless)

| Suite | Result |
|---|---|
| Stage 38 (new) | 60 passed, 0 failed |
| Stage 28 Polish | 47 passed, 0 failed |
| Stage 23 Gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 Story | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 22 | 270 passed, 0 failed |
| Stage 27 Combat audit | 528 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

Stage 38 suite covers: dialogue core (open, typewriter, tap, advance, close, sounds), choices and choice taps, portraits and expressions for every character, story/quests/Vane/boss epilogues, the four endings and timelines, layout at 1280x720, 2400x1080, 1024x768 and 720x1280, touch controls during dialogue, real taps on tall parchment menus, equipment audit, world and save.

## 6. Desktop web check (Chromium, SwiftShader)

Web export was served on `127.0.0.1:3001` and shot at 1280x720 and 720x1280. No console errors in the capture runs. The temporary query hook in `Main.gd` was reverted after the shots.

Screenshots in `screenshots/stage38/`:
- Dialogue: `dlg_ayla_happy`, `dlg_maren_worried`, `dlg_tobin_happy`, `dlg_pip_surprised`, `dlg_hask_angry`, `dlg_sera_sad`, `dlg_ashe_worried`, `dlg_vane_angry`, `dlg_warden_angry`.
- Banners, choices and endings: `dlg_prologue`, `dlg_choices`, `dlg_ending_earth`, `dlg_ending_wind`.
- Tall layout: `dlg_tall`, `bag_tall`, `log_tall`, `map_tall`.
- Landscape Bag: `bag`.
- Combat effects by element and direction: `combat_fire_right`, `combat_water_left`, `combat_earth_up`, `combat_wind_down`, and weapon variants `combat_spear_water`, `combat_scythe_earth`.
- Before (old dialogue panel): `screenshots/visual_stage24_26/altar.png`.

I looked at these images. The dialogue panel, portraits, choices, banners and endings are readable and clear of the HUD and flourishes. The tall Bag, Log and Map no longer overlap. Combat slash and element effects sit on the weapon and the enemy.

## 7. QA categories

- Automated (headless test suites): passed, see table.
- Desktop web (Chromium at 1280x720 and 720x1280): checked by screenshots, passed.
- Android device / emulator: not available. Not tested on a device. Touch, safe areas and performance on real hardware are unverified.

## 8. Known issues and notes

- The portraits are simple flat vector art made in code, not hand-painted illustrations.
- On the tall dialogue panel there is extra empty panel space below a one-line page.
- In the combat shots the enemy is a test slime spawned in the village; the effects are the real game effects.

## 9. APK

`godot/build/Aetherfall.apk`
- Package: `com.aetherfall.game`, versionName 2.0.0, versionCode 1.
- Size: 82,770,367 bytes (about 78.9 MiB).
- SHA-256: `adaeec2f3e23687867bcf43809b225d39c60be8a3294560f7f1585a1ff4aca24`.
- `apksigner verify --verbose`: Verifies. v1 true, v2 true, v3 true, v3.1 false, v4 false.

## 10. Not done in this stage

Stage 39 was not started. Nothing was merged into `main`.
