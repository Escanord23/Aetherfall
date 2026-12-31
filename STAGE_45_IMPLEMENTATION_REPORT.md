# Stage 45 Implementation Report - World & Visual Quality Integration

Godot 4.3 Android project of Aetherfall. No Phaser project was created. No repository, package (`com.aetherfall.game`), project-file, asset or franchise identifiers were renamed. No region, story, quest, ending, lore, save format (save_version stays 2), control or gameplay/balance value was changed. `godot/data/script.json`, `areas.json` and `enemies.json` are byte-identical to the previous commit (checked by MD5 in `Stage45Tests`).

This is a quality-integration pass, not the final release. Stage 45 is not a claim that the whole game is complete.

## 1. Boss visual polish

Scope: every existing boss and mini-boss. Gloomroot (`gl_`) and the Ashen Warden (`wd_`) keep their established atlases and identities untouched.

What was wrong (found by automated frame analysis in `tools/make_stage44_boss_tex.py`):
- Drowned Bell (`db_`), Veil Magister (`vw_`), Bramble Sentinel (`bs_`) and Tidebound Sentinel (`ts_`) frames had no consistent contour: edges blended into the background on dark maps.
- Many frames were clipped by their own frame border (FX rings, drops, shadows at the rim), most visible on `slam`, `cataclysm`, `prep_cataclysm`, `phase` and the defeat frames.
- Several animations had no real motion: `rec` was 4 identical frames, `def` tilted left and right between frames (a wobble instead of a collapse), the defeat frames could touch the frame bottom.

Changes (`tools/make_stage44_boss_tex.py`, regenerated 558 PNG frames):
- Crisp dark contour: `Frame.finish(name, line, ow)` builds a dilated silhouette under the sprite (MaxFilter + Gaussian + threshold), so every frame gets the same 2 px dark outline in its own palette across all moods and phases.
- Specular highlights and cloth/armor fold strokes added to the Drowned Bell, Veil Magister and both sentinels for a consistent cel-shaded, anime-inspired read.
- New `Frame.shrink(s, cx, cy)` (0.84) keeps poses and FX inside the frame; phase/def ring and drop radii were reduced so ring pulses and falling drops no longer touch the border. Result: 0 of 558 frames touch their border.
- Defence animation: one steady collapse direction per frame instead of the alternating tilt.
- Recover (`rec`): real settle-back motion (bob, lean and glow change over the frames) instead of identical frames.
- Phase presentation: the existing `_m2_phase_` / `_m3_phase_` frame sets now render with a clear dark contour and a contained expanding ring; the live phase code is unchanged (see section 9 for the phase HUD check).
- Drowned Bell and Veil Magister keep 258 frames each (three phase moods, 128x128); the two sentinels keep 21 frames each (64x64). Mechanically nothing changed: HP, resistances, phase thresholds, attacks, radius, scale and rewards are identical.

Evidence: `screenshots/stage45/boss_before_after_rows.png`, `screenshots/stage45/before/bosses_*.png` vs `screenshots/stage45/after/bosses_*.png`, `boss_lineup_with_legacy.png`, and the in-engine arena captures `before/boss_*_arena.png` vs `after/boss_*_arena.png`.

## 2. NPC visual consistency

- All 9 NPCs (village, ruins, caves, tidewatch) were reviewed in world and in dialogue: sprite origin, feet/shadow alignment, name label position and collider all agree (`Npc.setup`; shadow at the feet, label above the art, collider r=7 on the feet).
- Speech bubbles (`godot/scripts/world/Npc.gd`): bubbles were a fixed 140x18 box, so long barks spilled out of the bubble. `say()` now sizes the bubble to the text (64..208 px wide), wraps wider text and grows upward while its bottom edge stays above the name label.
- Found and fixed a Stage 45 regression in the same file: the per-frame bob in `step()` reset the bubble position to `-86` every frame, which pushed long wrapped bubbles down onto the name label and the head. The per-frame position override was removed; the position set in `say()` is kept.
- No NPC was given a new identity, portrait, dialogue or behaviour flag. No NPC chases or follows Ayla (`step()` only turns the villager to face her while she is within 74 px); Stage 45 tests now lock this in.

## 3. Dialogue presentation

Files: `godot/scripts/ui/DialogueView.gd`, `Menu.gd`, `HUD.gd`, `TouchControls.gd`, new `godot/scripts/ui/UiSafe.gd`.

- Cinematic cast mode: while a dialogue is open the HUD and the touch controls are hidden (`Menu._set_cast_mode`, called from `_open_cine`, `_show` and `close`), so the portrait, chapter banner and text have a clean stage. Any held touch is released when the cast mode hides the controls. Regular menus (bag, map, log, shop) still show the HUD; the cast mode ends with the dialogue and on death.
- Safe area: `UiSafe.insets()` converts the display safe area (camera cutout, notch, gesture bar) into 2D UI units when the window is fullscreen; capped at 15 % per side; zero on desktop or in a window. Used by the HUD, the touch controls and the dialogue view (panel, portrait, choices all stay inside the safe area).
- Text: taller body font in dialogue (21 u tall screens, 19 u landscape, 1.40 line height), wider line spacing and larger choice text and buttons (tall 23 u text, buttons at least 46 u high; landscape 20 u / 34 u).
- Tall-screen choices: a burgundy plate behind the choice list; the list clears the nameplate and panel. On very short screens where five large choices would not fit above the panel, the button height is reduced toward the font height instead of covering the nameplate.
- Narrator: removed the large dark backdrop circle; added a refined gold compass-rose emblem for narration (chapter) pages.
- Portrait placement: unchanged rule (right side, clear of the text column), now also kept off a right cutout (`_portrait_rect(..., sr)`).
- All dialogue content, portraits, expressions and branches are unchanged (script.json byte-identical).

Evidence: `screenshots/stage45/before/dlg_*` vs `after/dlg_*` (bram, choices, narration, fen wide, long 4:3, tall variants).

## 4. Inventory and equipment

- Bag previews (Stage 44) were re-audited by `Stage44Tests` (49/0) and are unchanged.
- In-world equipment (`Player.refresh_gear`, `_update_held_weapon`): verified for every armor x weapon (skin frames, `noweapon` frames for spear/scythe, held weapon in the hand at the pose angle, hidden for swords, behind the hero when facing up), every armor x helmet and armor x accessory (baked overlay at the head/neck), and every unequip fallback (resting sword frames, hidden overlays). 64 live combinations checked; no code change was needed here, the existing placement is correct.

## 5. World consistency and interactions

- Outdoor camera framing (`World._fit_camera`, `_on_view_resized`): on viewports taller than the map (720x1280, 360x640, tall phones) the camera now zooms so the map fills the screen height (zoom = viewport height / area height) with limits that keep the visible region inside the map; landscape stays at zoom 1. This removes the black bars above and below the map that were visible in the Stage 45 "before" tall screenshot. Interiors still rebuild their walled room on resize.
- HUD rows (`HUD._layout`): area banner (52), boss name (78), boss bar (102), toast (118), cast label (156) and wave banner (at least 182 or 36 % of height) each have their own row, so the boss name no longer draws over the boss bar and the cast label no longer sits on the toast.
- Interaction prompt (`HUD._layout`): on narrow screens (logical width below 762) the prompt bar is lifted above the USE/HEAL buttons; previously it covered the upper part of the USE button on tall and 4:3 screens. `Stage22Tests` was updated for this deliberate change (expected prompt y on narrow screens).
- Doors: the full door matrix (24 doors, 13 areas) is verified in data and live: target exists, arrival spawn is inside the target area and on free ground, and arriving never triggers a door straight back.
- Prompt radius (42 px), text, clearing at distance, 350 ms debounce, and touch USE not firing through an open menu are covered by tests. NPCs and solid collision remain as fixed in Stage 39 (102/0).

## 6. Android usability

- Safe-area insets for HUD, touch controls and dialogue (see section 3). On a fullscreen cutout display, the status panel, nav buttons, touch buttons, joystick, prompt, dialogue panel, portrait and choices move inside the safe area; in a window or on desktop nothing moves.
- Touch controls: ATK/DODGE/SPEC/JUMP/ELEM/USE/HEAL never overlap each other or the joystick base at the tested shapes; the prompt never covers a button or the joystick.
- HUD readability: all readout rows are separated at 16:9, 20:9, 4:3 and two portrait shapes.
- Inventory and dialogue on mobile: bag/dialogue flows stay usable (Stage 38/44 suites), dialogue now hides the HUD and touch controls and offers larger touch targets.
- Movement, combat and menu regressions: covered by Stage 22/26/39/40/42/43/44 and StageCombatAudit suites (all pass).
- **Physical-device testing was not available** in this environment. Nothing in this stage was run on an Android phone or emulator. Web (desktop browser) captures and headless Godot tests are not Android verification; see the test report for the exact limits.

## 7. Technical requirements

- Godot 4.3 project preserved (`godot/project.godot` untouched).
- No Phaser. Package ID `com.aetherfall.game` unchanged. Export presets unchanged.
- No renames of project files, assets, scenes or identifiers.
- Save format and progression untouched (version 2; `Stage44Tests` save check passes).
- No unrelated gameplay or balance changes. Quests, choices, endings and lore untouched.

## 8. Changed files

- `tools/make_stage44_boss_tex.py` - contour, highlights, folds, `shrink`, contained FX rings, collapse/recover motion.
- `godot/assets/tex/{db,vw,bs,ts}_*.png` - 558 regenerated frames.
- `godot/scripts/ui/UiSafe.gd` (new) - safe-area math.
- `godot/scripts/ui/HUD.gd` - safe insets, separated rows, narrow-screen prompt lift, cast mode.
- `godot/scripts/ui/TouchControls.gd` - safe insets, cast mode (releases held touches).
- `godot/scripts/ui/Menu.gd` - touch reference, `_set_cast_mode`.
- `godot/scripts/ui/DialogueView.gd` - safe-aware metrics, larger text/choices, choice plate, short-screen squeeze, narrator emblem.
- `godot/scripts/world/World.gd` - `_fit_camera`, resize refit for outdoor areas.
- `godot/scripts/world/Npc.gd` - text-fitted wrapping speech bubble; removed bubble position override in `step()`.
- `godot/scripts/Main.gd` - `menu.touch = touch` only (temporary screenshot hook removed before commit).
- `godot/tests/Stage45Tests.gd/.tscn` (new) - 34 checks.
- `godot/tests/Stage22Tests.gd` - expected prompt y on narrow screens (deliberate layout change).
- `screenshots/stage45/` - before/after evidence.

## 9. Signed Android APK

- Built with the unchanged `Android` export preset: `godot/build/Aetherfall.apk`.
- Size: 92,834,805 bytes. SHA-256: `867b29d198bcdbd8d0a5aef75ce385782469871a06816fbbaa0ec76043f183bf`.
- `apksigner verify`: v1, v2 and v3 schemes true; signer `CN=Android Debug`; certificate SHA-256 `73c19526e7446379972375f6597d7ea31d853e690ad1bd76eaf38e78cd9e64de` (same key as Stage 44).
- `aapt dump badging`: package `com.aetherfall.game`, versionName 2.0.0, compileSdk 34, minSdk 21, targetSdk 34, native code `arm64-v8a` + `armeabi-v7a`.
- The APK was not installed or run on a device (see section 6).

## 10. Known issues and remaining work

- No physical Android device or emulator test was possible (see section 6).
- Gloomroot and the Ashen Warden keep their original art on purpose. Their contour is thinner than the new Stage 45 contour on the other bosses; unifying them would replace their established look, which the brief forbids.
- `UiSafe.current()` only produces insets when the window fills the screen; Android's fullscreen behaviour, cutout reporting and multi-window mode were not observable here.
- The boss `rush` and `rain` animations are built from symmetric poses, so a few frames repeat within the loop (motion reads as an out-and-back lunge / falling drops). This is intentional and not a static animation.
- The wave banner and the combat toast can both be on screen; both are placed so they do not overlap the cast label, but the wave banner is combat-only and short-lived.
