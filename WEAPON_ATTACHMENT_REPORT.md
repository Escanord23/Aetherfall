# Aetherfall — Stage 22.1: Permanent Weapon Attachment Fix

Date: December 21, 2026
Project: Godot 4.3 port (`godot/`)

## 1. Root cause

The held weapon (`held_weapon` Sprite2D in `godot/scripts/world/Player.gd`) used a
centered sprite (`centered = true`, the Sprite2D default) with `offset = -grip`.

For a centered Sprite2D, Godot draws a texture pixel `g` at
`g - size/2 + offset`. With `offset = -grip`, the grip pixel landed at
`-size/2` relative to the node origin, not at the origin. The whole weapon was
therefore displaced by `-size/2 * scale`, then rotated by the carry angle:

- Spear (48x10): displaced by roughly 19 px, rotated with the pose angle.
- Facing right, that displacement points left/back from Ayla's hand — exactly
  the "floating behind and to the left" seen in the Android screenshot.
- Scythe (52x24): similar displacement, larger in Y.

Every direction and animation was affected. The per-frame hand-grip coordinates
ported from the reference `HERO_POSE` data were correct; the pivot mapping from
texture pixels to the sprite origin was wrong.

Second issue found: the reference removes the baked sword from Ayla's hero
frames when a spear or scythe is equipped (`skinHero(..., 'none')`). The port's
baked armor skins always contained the sword, so Ayla still showed a sword in
her hand while the spear/scythe floated separately. That made the held weapon
look disconnected even after the pivot fix.

## 2. Fix (system-level, data-driven)

Modified files:

- `godot/scripts/world/Player.gd`
  - `WEAPON_ART` table for per-weapon grip point (texture pixels) and texture
    key: spear `(16, 5)`, scythe `(15, 18)`; fallback for unknown held weapon
    kinds uses `(width * 0.33, height * 0.5)` like the reference.
  - Held weapon now uses `centered = false` and `offset = -grip`, so the grip
    pixel sits exactly on the node origin. Position/rotation/scale pivot on the
    real grip point; no global offset is used.
  - Position still comes from `poses.json` per action, per direction and per
    frame (`HERO_POSE` port), includes the jump lift (sprite and weapon lift
    together), and uses the existing squash-aware scaling.
  - Draw order kept from the reference: weapon behind the body when facing up
    (`z_index = -1`), in front of the body for all other facings (`z_index = 3`).
  - `frames_for()` requests weaponless hero frames when the weapon kind is not
    `"sword"`; cache key includes that state.
- `godot/scripts/autoload/Data.gd`
  - `skin_tex(armor, key, nosword)` and `hero_frame_list(armor, dir, anim, nosword)`
    load `assets/tex/skins/<armor>/noweapon/<key>.png` for held spear/scythe,
    with a separate texture cache key. Sword weapons still use the baked
    sword frames.
- `godot/assets/tex/skins/<armor>/noweapon/*.png` (new, 168 frames x 4 armors =
  672 PNGs + `.import` files)
  - Generated from the original reference art (`Aetherfall.html`) using the
    reference's own `skinHero(armor, '', '', 'none')` frame generator, so the
    art direction is preserved exactly: hand pose without sword for every
    action, direction and armor.
- `godot/export_presets.cfg`
  - Added a Web export preset (used for browser-based visual verification and
    for future web ports). Android preset unchanged.
- `godot/data/poses.json` (from earlier stage, verified against reference):
  per-frame grip `(x, y, angle)` for idle/walk/run/attack/dodge/jump/hurt and
  all facings; values match the reference `HERO_POSE` output.

Android APK rebuilt and signed: `godot/build/Aetherfall.apk` (99 MB, universal: arm64-v8a, armeabi-v7a, x86_64; v1/v2/v3).

## 3. Verification method

Visual verification was done on the real Godot 4.3 project, not a mock: the
project was exported to Web (same scripts, scenes, data and renderer) and run
in Chromium with WebGL. Screenshots are full 1280x720 browser captures of the
running Godot game; crops are enlarged from those captures.

A temporary in-project test harness (`DevShot`) set equipment, direction,
animation and frame, and later drove keyboard/touch input and real
`Player.step()`/`Menu._equip()` code paths. It was removed before the final
build; the shipped APK contains no test harness.

### Before / after

![Before and after — spear and scythe facing right](screenshots/before_after_comparison.png)

Left column: before the fix (weapon detached behind Ayla, sword still in hand).
Right column: after the fix (grip in hand, no baked sword, correct carry angle).

### All eight movement directions (live keyboard input)

![Eight directions](screenshots/after_8_directions_sheet.png)

Live keyboard movement was driven in the running game. Ayla's art and pose data
have four facings; diagonals map to left/right facings as in the reference
(`Data.dir_name`):

| Input direction | Facing used | Result |
|---|---|---|
| Up | up | run anim, weapon behind body, `z=-1`, attached |
| Up-right | right | run anim, weapon in hand, `z=3`, attached |
| Right | right | run anim, weapon in hand, `z=3`, attached |
| Down-right | right | run anim, weapon in hand, `z=3`, attached |
| Down | down | run anim, weapon in hand, `z=3`, attached |
| Down-left | left | run anim, weapon in hand, `z=3`, attached |
| Left | left | run anim, weapon in hand, `z=3`, attached |
| Up-left | left | run anim, weapon in hand, `z=3`, attached |

Full-res per-direction captures: `screenshots/after_live_dir_*_full.png`.

### Animations

![Animations](screenshots/after_actions_sheet.png)

- Idle: all four facings for spear and scythe
  (`screenshots/after_spear_idle_*`, `after_scythe_idle_*`).
- Walking: live joystick/keyboard state (`anim=walk`).
- Running: live keyboard state for all eight directions (`anim=run`).
- Attack: live queued attack, frozen at physics frame 5 — `anim=attack`,
  weapon swung with hand (`after_live_attack_*`), plus per-frame attack poses
  for spear/scythe (`after_spear_attack_right_*`, `after_scythe_attack_down_*`).
- Dodge: live queued dodge — `anim=dodge`, weapon follows
  (`after_live_dodge_*`, `after_spear_dodge_down_*`).
- Jump: live queued jump — `anim=jump`, `jump_lift=26.8`, weapon rises with
  body (`after_live_jump_*`, `after_spear_jump_right_*`, `after_scythe_jump_up_*`).
- Hurt: live damage — `anim=hurt`, weapon stays in hand
  (`after_live_hurt_*`, `after_spear_hurt_right_*`).

### Weapon and armor coverage

- Wellkeeper Blade (`blade`, sword): baked sword frames, overlay hidden
  (`after_live_blade_idle_*`).
- Cinder Edge (`cinder_edge`): no `k` key, so weapon kind is `"sword"`; uses
  the same baked-sword path as the Blade (code-path check, not separately
  screenshotted).
- Gale Spear (`gale_spear`, `k: spear`): `wp_spear` 48x10, grip `(16,5)`.
- Rootscythe (`rootscythe`, `k: scythe`): `wp_scythe` 52x24, grip `(15,18)`.
- Armors: tunic (most captures), leather (`after_scythe_leather_idle_right_*`),
  barkmail (`after_spear_barkmail_idle_down_*`),
  tidal_mail (`after_spear_tidal_idle_right_*`), all using weaponless frames
  when a spear/scythe is held.

### Regression checks

- Equip / unequip / switch: `Menu._equip()` was called on the live player:
  blade -> `held_weapon.visible=false`; gale_spear -> visible, `offset=(-16,-5)`,
  texture 48x10; rootscythe -> visible, `offset=(-15,-18)`, texture 52x24;
  blade again -> hidden. Bag screen opens and lists equipped gear and inventory
  (`screenshots/after_live_bag_open.png`).
- Save / load: equipping Rootscythe through `Menu._equip()` committed the save;
  after a full page reload the player loaded with `eq=rootscythe`, weapon
  visible, `offset=(-15,-18)`.
- Combat: live attack, dodge, jump and hurt exercised through the normal
  player update loop; no script errors in the browser console or Godot log.
- Mobile touch controls: simulated multi-touch in Chromium (touch-enabled
  emulation) on the running Godot build: finger 1 dragged the virtual joystick
  right (player moved 400 -> 449, `anim=walk`), finger 2 pressed JUMP while the
  joystick stayed held (player kept moving to 529, `anim=jump`, `lift=20.9`,
  weapon visible). Screenshot: `screenshots/after_touch_multitouch_full.png`.
- Headless import and 10-second headless run: no parse/script errors; timeout
  124 as expected for the running game.
- Android build: exported with Godot 4.3 Android preset and signed; `apksigner
  verify` reports v1, v2 and v3 schemes true. APK contains the 672 weaponless
  frame entries and no test harness.

### Android device / emulator check (follow-up)

- No physical Android device was connected (`adb devices` was empty) and this VM
  has no `/dev/kvm` hardware virtualization.
- An Android 9 (API 28, x86_64) emulator was installed and started with software
  CPU emulation (TCG) and SwiftShader software GPU. The first APK attempt failed
  with `INSTALL_FAILED_NO_MATCHING_ABIS` because it only had ARM libraries, so
  `architectures/x86_64=true` was added to the Android preset and the APK was
  rebuilt (now arm64-v8a + armeabi-v7a + x86_64, 99 MB).
- The rebuilt APK installed successfully on the emulator
  (`package:com.aetherfall.game`). The app launched and the Godot engine started
  (`Godot Engine v4.3.stable.official`, `OpenGL ES 3.0 SwiftShader`). Godot also
  logged one software-GLES shader link warning (`SceneShaderGLES3` fragment
  uniform limit) that is specific to the emulator driver.
- The emulator was too slow for gameplay: Android system UI showed "isn't
  responding" dialogs, and after more than 10 minutes the app still showed the
  starting splash/white window instead of the game scene. `gfxinfo` reported 0
  frames rendered for the activity view hierarchy. Gameplay and weapon rendering
  could not be reached on this emulator.
- Result: the weapon could NOT be visually checked on Android in this
  environment. The earlier Godot Web visual verification (same project, all
  directions/animations) remains the only visual verification. No additional
  visual issues were found or fixed in this follow-up; the only project change
  was adding the x86_64 Android architecture.

## 4. Deliverables

- Fixed Godot project: `godot/`
- Fresh signed Android APK: `godot/build/Aetherfall.apk`
- This report: `WEAPON_ATTACHMENT_REPORT.md`
- Screenshots: `screenshots/` (before/after comparison, 8-direction sheet,
  action sheet, per-case full-resolution captures, menu and touch captures)
- Modified/new source files:
  - `godot/scripts/world/Player.gd`
  - `godot/scripts/autoload/Data.gd`
  - `godot/export_presets.cfg` (Web preset + Android x86_64 architecture enabled)
  - `godot/assets/tex/skins/tunic/noweapon/*`
  - `godot/assets/tex/skins/leather/noweapon/*`
  - `godot/assets/tex/skins/barkmail/noweapon/*`
  - `godot/assets/tex/skins/tidal_mail/noweapon/*`
  - `godot/build/Aetherfall.apk` (rebuilt)

## 5. Remaining issues / not verified

- No physical Android device is available. A software-only Android 9 emulator
  installed the APK and started the Godot engine, but it was too slow to reach
  gameplay, so on-device weapon rendering is still unverified. Visual
  verification used the same Godot project in Chromium/WebGL, not Android
  hardware.
- Attack/dodge/hurt screenshots were captured with the test harness freezing
  physics a few frames after the real input was applied, so the frame would
  not pass during the screenshot round-trip. The game logic executed normally
  up to the freeze.
- Ayla's sprites and pose data have four facings; diagonal movement uses the
  left/right facing frames as in the original reference. There are no unique
  eight-way frames.
- Helmet and accessory visuals are still the simplified colored overlays from
  the previous stage; they were not part of this fix.
- Cinder Edge uses the sword path by data (`k` absent) and was not separately
  screenshotted.
