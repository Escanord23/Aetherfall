# Stage 44 - Character, Boss & Inventory Visual Polish Report

Godot 4.3 Android build of Aetherfall. No Phaser project was created, no project/package/repository/asset identifiers were renamed, and no gameplay mechanics, balance, quests, progression or save format were changed (save_version stays 2, package stays `com.aetherfall.game`).

## 1. Ayla inventory preview

Issues found:
- The spear was drawn horizontally across Ayla's torso. Stage 43 set its draw angle to PI while the hand point was computed with the wrong pose scale (the 32x40 pose space was used as if it were already the 128x160 hero frame), so the weapon pivoted near her centre.
- The scythe had the same hand-point error, so it also crossed her body.
- The preview did not define a placement rule for held weapons.

Root cause: `InventoryView._draw_hero_weapon` mixed pose-space and frame-space units and had no separate "preview rest pose" for held weapons.

Fix (`godot/scripts/ui/InventoryView.gd`):
- Added `HERO_POSE_SCALE = 4.0` and `_hero_hand_pos()`, which matches `Player._grip_local()` exactly.
- Added `PREVIEW_HELD`: per-weapon grip, resting angle, card scale and side offset. Both spear and scythe now rest upright (`-PI/2`) beside Ayla on her left, just outside her face and torso, with the grip next to her hand.
- Added `_weapon_preview_for()`, `weapon_preview()` and `hero_preview_layout()` (body, face and torso rectangles plus the rotated weapon bounding box) so placement is testable.
- Sword-class weapons keep the baked blade; no overlay is drawn. Empty weapon slot falls back to the resting sword frames.
- `Menu._inv_on_equip` still calls `show_inventory()`, so every equip/unequip rebuilds the preview; this is now covered by tests.

Evidence: `screenshots/stage44/bag_before_spear.png` vs `bag_after_spear.png` and `bag_before_scythe.png` vs `bag_after_scythe.png` (composites built from the real hero frame, the real weapon textures and the exact preview geometry).

## 2. NPC visual redesign

Issues found:
- Bram Tidewatch, Dockmaster Fen and Nia shared the generic "traveller" portrait (same hooded silhouette, palette swap only), breaking the "distinctive important NPCs" direction.

Fix (`godot/scripts/ui/PortraitArt.gd`):
- Added three dedicated portrait designs and mapped their `kind` values:
  - `bram`: grey swept hair, sideburns, short beard and moustache, raised sea-captain coat collar, double-breasted teal coat with brass buttons, white cravat, compass pendant.
  - `fen`: teal dockmaster cap with dark brim and brass badge, grey sideburns, leather dock vest, teal neckerchief, coiled rope on the shoulder and across the chest, brass harbour-bell badge.
  - `nia`: dark hair with a high wind-swept ponytail, coral ribbon, freckles, coral top with white trim, pearl necklace, satchel strap and satchel, shell pin.
- The existing nine in-world sprites were reviewed and already have distinct palettes and silhouettes (confirmed in `screenshots/stage44/npc_sprites.png`); they were left unchanged. Names, dialogue, quests, barks and behaviour flags are unchanged.

Not changed: the other portraits (Ayla, Maren, Tobin, Pip, Hask, Sera, Ashe, Vane, Warden) already had distinct designs and were left as they were.

## 3. Boss visual identities

Issues found:
- Drowned Bell used the Ashen Warden's `wd_*` frames tinted blue. The mini-bosses Bramble Sentinel and Tidebound Sentinel used the shared `brute_*` frames tinted, and their animation frames did not advance (the frame-count lookup used `en_fr[type]`, which is missing for `bramble_sentinel`, and `tidebound_sentinel` had its own entry while the art came from the brute alias).
- Veil Magister also shared the Ashen Warden atlas.

Fix:
- New tool `tools/make_stage44_boss_tex.py` generates four unique frame sets with their own silhouette, proportions, palette, glow effects and per-action poses:
  - `db_m{1,2,3}_{anim}_{i}.png` (128x128, 258 frames): Drowned Bell - bronze/teal bell body with hanging crown, flared rim with rivets, barnacles, kelp strands, root-claw arms, glowing cracked core-eye, chorus jars orbiting in phases 2/3; per-action poses for slam, fan, rain, rush, cataclysm, rec_open, stagger, hurt, phase, def.
  - `vw_m{1,2,3}_{anim}_{i}.png` (128x128, 258 frames): Veil Magister - floating hooded robed spectre with pale mask, spiral eye, wide sleeves, staff with a spiral-eye crystal, tattered hem, rune shards in later phases.
  - `bs_{anim}_{i}.png` (64x64, 21 frames): Bramble Sentinel - wooden root golem with moss patches, branch antlers, thorn claws and a glowing chest knot.
  - `ts_{anim}_{i}.png` (64x64, 21 frames): Tidebound Sentinel - bronze/teal shell crab guardian with glowing visor-core, pincer claws, barnacles and kelp.
- `godot/scripts/autoload/Data.gd`: added `boss_prefix()`, `boss_counts()`, `boss_rates()`, `enemy_counts()`, `enemy_rates()`. Gloomroot (`gl_`) and Ashen Warden (`wd_`) keep their original atlases. `enemy_frames()` now returns the `bs_`/`ts_` sets for the two sentinels. `boss_frame_list()` picks the boss's own prefix.
- `godot/scripts/world/Enemy.gd`: all boss/regular animation lookups now use those helpers; the hard-coded `gl`/`wd` selection was removed. Removed the blue tint on the Drowned Bell and the green/blue tints on the two sentinels (their palettes are now in the art). Kept the violet veil tint that the Veil Magister encounter and its existing regression test require.
- Mechanics, phases, weaknesses, attack data, collision radius, scale and rewards are unchanged. Drowned Bell: 620 HP, fire resist, earth shell, phase 2 at 66%, phase 3 at 33%.

Evidence: `screenshots/stage44/boss_identities_idle.png`, `drowned_bell_animations.png`, `veil_magister_animations.png`, `sentinel_identities_actions.png`.

## 4. Combat visual polish

- Added a directional hit mark in `World.elem_impact()` (`godot/scripts/world/World.gd`): one small `fx_slash_thin` crescent per elemental hit, tinted from the element colour toward white, sweeping along the strike direction, drawn in the character layer at player z + 4 (just above the struck enemy) and expiring after 110 ms. It does not add full-screen flashes and does not cover the fighters or damage numbers.
- The existing Stage 40 attack slate, sword trail, elemental slashes, special attack scripts and hit-stop/weak/resist feedback were left intact. Tests assert the previous impact-burst counts are unchanged.

## 5. Files changed

- `godot/scripts/ui/InventoryView.gd` - Bag weapon preview placement helpers and drawing.
- `godot/scripts/ui/PortraitArt.gd` - three new NPC portrait designs and kind assignments.
- `godot/scripts/autoload/Data.gd` - boss atlas prefixes/tables and enemy count/rate helpers.
- `godot/scripts/world/Enemy.gd` - use the new boss/sentinel frame tables; remove obsolete recolour tints.
- `godot/scripts/world/World.gd` - directional hit mark.
- `godot/tests/Stage44Tests.gd`, `godot/tests/Stage44Tests.tscn` - new Stage 44 test suite (49 checks).
- `tools/make_stage44_boss_tex.py` - reproducible boss frame generator.
- `godot/assets/tex/{db_,vw_,bs_,ts_}*.png` (+ `.import`) - 558 new sprite frames.
- `screenshots/stage44/*.png` - visual evidence sheets.
- `godot/build/Aetherfall.apk` - fresh Android build.

## 6. Automated test results (Godot 4.3 headless)

| Suite | Result |
|---|---|
| Stage 44 (new) | 49 passed, 0 failed |
| Stage 22 | 273 passed, 0 failed |
| Stage 23 Gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 28 Polish | 47 passed, 0 failed |
| Stage 38 | 60 passed, 0 failed |
| Stage 39 Collision | 102 passed, 0 failed |
| Stage 40 | 128 passed, 0 failed |
| Stage 42 | 114 passed, 0 failed |
| Stage 43 | 108 passed, 0 failed |
| Stage 27 Combat Audit | 528 passed, 0 failed |
| `tools/world_audit.py` | 0 errors, 0 warnings |
| `tools/stage41_audit.py` | 0 errors, 0 warnings |

Stage 44 tests cover: preview geometry for every weapon x armor (16), all 512 weapon/armor/helmet/accessory combinations, spear/scythe upright-and-beside checks, real tile+action taps for armor/weapon equip, weapon switching, old item returning to the bag, item selection, close/reopen, unequip/empty-slot fallback, boss atlas assignments for every phase and action, live boss sprite textures and phase art, sentinel frame sets and frame advancement, NPC sprite/portrait resource assignments and a portrait draw probe for all seven expressions, the directional hit mark per element and its cleanup, and regressions for Drowned Bell HP/phase 2, gear stats, save version and all ten playable areas.

## 7. APK

- File: `godot/build/Aetherfall.apk`
- Size: 95,558,492 bytes (91.13 MB)
- SHA-256: `fbdab2a4f5457c5453e20e8735ee9d03da660f18d7a4def6004770e5f54308e4`
- Package ID: `com.aetherfall.game` (versionCode 1, versionName 2.0.0; minSdk 21, targetSdk 34) - unchanged.
- Signing: debug keystore `androiddebugkey`, `CN=Android Debug, O=Android, C=US`; certificate SHA-256 `73c19526e7446379972375f6597d7ea31d853e690ad1bd76eaf38e78cd9e64de`. `apksigner verify --print-certs` reports the signer and Godot's export step reports "Verifying APK... export: end".
- APK content check: `aapt dump badging` shows the package above; the archive contains the new `db_`, `vw_`, `bs_` and `ts_` imported textures.
- Download: https://github.com/Escanord23/Aetherfall/raw/main/godot/build/Aetherfall.apk

## 8. Physical vs automated verification

- Automated: everything in section 6, headless Godot logic/render-resource tests plus offline image sheets built from the actual assets.
- Physical Android device: NOT performed. No phone or emulator was available. Actual on-device rendering, touch feel, safe areas, frame rate and audio mix were not verified.
- The Bag preview and NPC portraits were visually reviewed through offline composites and the headless draw probe, not through a live rendered Godot window.

## 9. Known remaining visual issues

- Drowned Bell, Veil Magister and the two sentinels are newly generated procedural sprites; they are clearly distinct, but they do not match the hand-painted shading density of the legacy Gloomroot/Ashen Warden atlases.
- NPC in-world sprites remain the original 32x40 pixel sprites; only the three Region 2 portraits were redesigned in this pass.
- The hit mark and existing combat FX were verified by tests and code review, not by watching real-time combat on a device.
- No save-schema change was needed or made.
- Stage 44 is not marked complete for Android gameplay: automated checks pass, but physical Android verification is still outstanding.
