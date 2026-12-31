# Stage 45 Test Report - World & Visual Quality Integration

Date: 2026-12-31. Engine: Godot 4.3.stable (official). Environment: headless Linux runner (no display), plus a desktop Chromium browser for the web export captures. No Android device or Android emulator was available.

Stage 45 is not marked complete because the project builds. The checks below were run against the final committed code (the temporary screenshot hook in `Main.gd` was removed before the final runs and the APK build).

## 1. Automated test suites (headless Godot, real `Main.tscn`)

Command: `godot --headless --path godot res://tests/<Suite>.tscn` (exit code 0 = all checks passed).

| Suite | Result | Exit |
|---|---|---|
| Stage22Tests | 273 passed, 0 failed | 0 |
| Stage23GearTests | 51 passed, 0 failed | 0 |
| Stage24Tests | 47 passed, 0 failed | 0 |
| Stage25Tests | 111 passed, 0 failed | 0 |
| Stage26Tests | 42 passed, 0 failed | 0 |
| Stage28PolishTests | 47 passed, 0 failed | 0 |
| Stage38Tests | 60 passed, 0 failed | 0 |
| Stage39CollisionTests | 102 passed, 0 failed | 0 |
| Stage40Tests | 128 passed, 0 failed | 0 |
| Stage42Tests | 114 passed, 0 failed | 0 |
| Stage43Tests | 108 passed, 0 failed | 0 |
| Stage44Tests (regression) | 49 passed, 0 failed | 0 |
| StageCombatAuditTests | 528 passed, 0 failed | 0 |
| **Stage45Tests (new)** | **34 passed, 0 failed** | 0 |
| **Total** | **1694 passed, 0 failed** | |

The failing suites were re-run after the last code change (Main.gd hook removal, Npc bubble fix): Stage22, Stage28, Stage38, Stage39, Stage40, Stage43, Stage44, Stage45 all passed again. Stage45Tests was run three times in a row with the same result (34/0) to catch random-NPC flakiness.

One existing test was updated on purpose: `Stage22Tests` line 215 checks the prompt row position. On narrow logical screens (width below 762) the prompt is now lifted above the USE button cluster (Stage 45 fix for the prompt covering the USE button); the test now expects that new position on those sizes and the old position elsewhere.

## 2. Stage45Tests (new, `godot/tests/Stage45Tests.gd/.tscn`)

1. Safe area (6 checks): `UiSafe.insets` for side cutout (29.33 units at 800x360), top notch + gesture bar (40/20 on 540x1200), windowed = zero, impossible safe rect capped at 15 % per side, zero-inset full display = zero, `current()` = zero in a desktop window.
2. HUD (3): safe-area override moves status panel, nav, prompt and all five text rows by the insets and clears back; at five window sizes the area banner, boss name, boss bar, toast, cast label, wave banner, status panel and nav buttons never overlap (glyph rows); the area banner stays below the status panel.
3. Touch (2): ATK and joystick move in by the insets; at five window sizes the prompt bar never covers a touch button or the joystick base, no two buttons overlap, all buttons stay on screen and the prompt stays in the lower half.
4. Dialogue (3): at five window sizes the panel, wrapped text and portrait fit; font size = 21 u tall / 19 u landscape with 1.40 line height; portrait stays clear of the text column and of a right cutout; five choices fit, do not overlap, are at least min(46/34 u, font+6 u) tall, clear the panel/nameplate and can be tapped; chapter/narration title opens the narrator presentation with the emblem and hides the HUD; HUD and touch controls hide while dialogue is open and return after close or a choice tap; safe-area override keeps panel and portrait inside the safe area.
5. NPC visuals (1): all 9 NPCs - sprite path, origin/offset, shadow at the feet (z -1), name label at -64 with the display name, label above the art, collider r 7 on the feet; 14 barks per NPC - bubble width = clamp(text+20, 64, 208), centred, bottom never below -65.5 (above the name label), wrapping height for wide text.
6. NPC behaviour (1): all 9 NPCs - Ayla at 52 px puts the villager in chat and the villager does not move (0.75 px tolerance); Ayla far away -> villager leaves chat, target and position stay inside leash/routine bound; Ayla beside the villager can walk away freely (not trapped).
7. Data preserved (4): MD5 of `script.json`, `areas.json`, `enemies.json` unchanged; 9 NPC dialogue nodes, 4 endings, 3 prologue paragraphs; every NPC display name maps to its portrait character.
8. Boss art (2): all 558 frames of the Stage 45 atlases (`vw_`, `db_`, `bs_`, `ts_`) loaded from disk: correct size, no border pixel with alpha > 70 (nothing clipped), not blank, dark contour on idle/hurt/move, distinct frames per motion (idle/move n-1, defeat at least 3, others at least 2); Gloomroot/Ashen Warden atlases untouched.
9. Boss live (4): live Gloomroot, Ashen Warden, Veil Magister, Drowned Bell render the exact frame of every animation in every phase mood and idle/move advance over time (1023 frames checked); live Bramble/Tidebound Sentinels render every action frame and advance; phase 2 for each boss shows `m2_phase` art, adds phase effects and the HUD names boss + phase; each boss and sentinel plays its own defeat animation and advances.
10. Equipment in world (3): 64 live combinations (armor x weapon, armor x helmet, armor x accessory): skin path, `noweapon` frames for spear/scythe, sword hides the overlay, held weapon texture / grip position / pose angle, helmet over the head, accessory at the neck/back; spear behind the hero facing up and in front facing down; empty slots fall back to the resting sword and hidden overlays.
11. Doors (2): 24 doors in data - target area exists, arrival spawn inside the target's size, return door exists; live teleport of all 24 doors at the real trigger position with all requirements unlocked - arrives at the listed spawn, on free ground, and arriving never triggers a door straight back.
12. Prompt (2): the village sign is usable; prompt appears within 42 px with `F / USE: ...`, clears at 70 px, a second `interact_near()` inside 350 ms does nothing, touch USE does nothing while a menu is open, and the same prompt works again after 350 ms.

## 3. Python audits

| Tool | Result |
|---|---|
| `tools/world_audit.py` | errors 0, warnings 0 |
| `tools/stage41_audit.py` | errors 0, warnings 0 |
| Boss frame border scan (PIL, `db_/vw_/bs_/ts_`) | 0 of 558 frames touch their border after the final ring adjustment (an intermediate run still had 18 `db_` and 18 `vw_` frames clipped at the bottom by the phase/slam ring) |
| `tools/make_stage44_boss_tex.py` | regenerates all 558 frames without error |

## 4. Android export and APK verification

- Export: `godot --headless --path godot --export-debug "Android" build/Aetherfall.apk` (preset `Android`, unchanged export settings).
- File: `godot/build/Aetherfall.apk`
- Size: **92,834,805 bytes** (~88.5 MiB)
- SHA-256: **`867b29d198bcdbd8d0a5aef75ce385782469871a06816fbbaa0ec76043f183bf`**
- `apksigner verify --verbose --print-certs`: Verifies; v1, v2 and v3 schemes true; 1 signer; DN `CN=Android Debug, O=Android, C=US`; certificate SHA-256 `73c19526e7446379972375f6597d7ea31d853e690ad1bd76eaf38e78cd9e64de` (same debug key as Stage 44).
- `aapt dump badging`: `package: name='com.aetherfall.game' versionCode='1' versionName='2.0.0' compileSdkVersion='34'`; `sdkVersion:'21'`; `targetSdkVersion:'34'`; label `Aetherfall`; native code for `arm64-v8a` and `armeabi-v7a`.
- APK content check: contains `lib/arm64-v8a/libgodot_android.so`, `lib/armeabi-v7a/libgodot_android.so`, the new `UiSafe.gdc` and the imported `db_` texture set.
- Previous Stage 44 APK: 95,558,492 bytes, SHA-256 `fbdab2a4f5457c5453e20e8735ee9d03da660f18d7a4def6004770e5f54308e4`.

## 5. Visual evidence (before / after)

All captures are in `screenshots/stage45/before/` and `screenshots/stage45/after/`. The before set was captured from the Stage 44 build, the after set from the Stage 45 build, as a web export in a desktop Chromium browser, at 1280x720, 1024x768, 720x1280 and 1280x720-wide frames.

| Evidence | What it shows |
|---|---|
| `dlg_choices_tall.png` | Before: HUD visible during dialogue, choices sit on the nameplate ("Elder Maren" half covered) and are thin. After: HUD hidden, taller choice buttons on a burgundy plate, clear of the nameplate and panel. |
| `dlg_bram_landscape.png`, `dlg_bram_tall.png` | Dialogue with portrait: larger body text, HUD/touch hidden, portrait clear of the panel. |
| `dlg_narration_landscape.png`, `dlg_narration_tall.png`, `dlg_long_4x3.png` | Narrator page: before had a large dark circle behind the text; after has a gold compass-rose emblem and no dark circle. |
| `world_village_tall.png` | Before: black bars above and below the village map on a tall screen. After: camera zooms so the map fills the height. |
| `world_village.png`, `world_tidewatch_wide.png` | Landscape framing unchanged (zoom 1). |
| `bosses_drowned_bell.png`, `bosses_veil_magister.png`, `bosses_sentinels.png`, `boss_lineup_with_legacy.png` | Boss frame sheets before/after: dark contour, highlights, folds, unclipped rings, smooth defeat. |
| `boss_before_after_rows.png` | Top row before, bottom row after: Drowned Bell idle m1/m2, hurt, phase; Veil Magister idle, hurt, defeat. |
| `boss_gloomroot_arena.png`, `boss_ashenwarden_arena.png`, `boss_veilgate_arena.png`, `boss_belldeeps_arena.png` | In-engine boss arenas before/after. |
| `bag_spear_landscape.png`, `bag_scythe_landscape.png`, `bag_cinder_landscape.png`, `bag_spear_tall.png` | Bag previews: unchanged by Stage 45, re-checked by Stage44Tests. |

The after captures from the web build used a temporary URL-parameter demo hook in `Main.gd`. That hook was removed before the tests and the APK build; it is not in the committed code.

Screenshots viewed and checked by the agent: `boss_before_after_rows.png`, the four `after/bosses_*.png` sheets, `before/dlg_choices_tall.png`, `after/dlg_choices_tall.png`, `before/world_village_tall.png`, `after/world_village_tall.png`, `before/dlg_narration_landscape.png`, `after/dlg_narration_landscape.png`, `after/dlg_long_4x3.png`. The other captures in the folder were produced by the same capture run and reviewed earlier in the session.

## 6. Manually checked vs. automated only

Checked by reading the rendered captures (desktop browser / frame sheets):
- Dialogue layout on tall, landscape, wide and 4:3 frames; HUD/touch hiding; choice plate; narrator emblem; tall world framing; boss atlas frames.

Checked only by automated headless tests:
- Exact metrics of HUD/touch/dialogue layout on five window shapes, choice rectangles, safe-area math, NPC bubble metrics, NPC chat/leash/escape behaviour, prompt radius/debounce, all 24 live door transitions, equipment overlays, boss frame border/contour/motion analysis, live boss animation and phase presentation, data hashes.
- Note on engine tests: in headless Godot the stretch mode (`canvas_items`, aspect `expand`) gives the logical sizes 640x360 (16:9 and 2400x1080), 640x480 (4:3), 640x1137 (720x1280 and 360x640) and 640x640 (startup). The window sizes in the tests map to these logical sizes; they are the real layout units the game uses.

## 7. Not verified / limitations

- **No physical Android device or Android emulator testing.** Touch response, real cutout safe area, fullscreen behaviour, performance and the installed APK launch were not tested. The APK is signed and its package and content were verified with `apksigner` and `aapt`, but it was not installed or run.
- Web captures use desktop Chromium with mouse input; they do not prove Android touch behaviour.
- Gloomroot and Ashen Warden atlases were intentionally not regenerated (legacy art preserved); the Stage 45 contour check is therefore applied to the four new atlases only.
- Boss `rush` and `rain` animations are built from symmetric poses: some frames repeat within the loop (motion reads as out-and-back). Recorded as a known property, not a defect.
- The wave banner is combat-only; its row was moved down so it clears the cast label at small logical heights, which can put it over the toast row if both are visible at the same moment.
- No known failing automated check and no known regression at the time of this report.

## 8. Definition of done for Stage 45

- Planned changes implemented: yes (boss art, NPC bubbles/alignment, dialogue presentation, world framing, HUD/prompt/touch layout, safe area).
- Automated tests pass: 1694 passed, 0 failed; both Python audits clean.
- No newly introduced regressions: all previous suites pass, including Stage 39 collision and Stage 44 regression.
- APK exports and signature verified: yes (v1/v2/v3, debug key, package unchanged).
- Physical-device limits documented: yes (section 7).
- The game as a whole is not claimed complete.
