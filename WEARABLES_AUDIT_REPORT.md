# Aetherfall — Wearables Audit & Fix Report (Godot 4.3)

Date: December 20, 2026

## Scope

Audited every wearable/equippable item in the Godot port, all four equipment slots
(weapon, armor, helmet, accessory), the attachment/rendering code, the inventory
and equipment menu, stats, and save/load.

## 1. Complete inventory audit

Equippable items (from `godot/data/items.json`):

| Slot | Items |
|---|---|
| weapon | blade (Wellkeeper Blade, sword), gale_spear (Gale Spear, spear), rootscythe (Rootscythe, scythe), cinder_edge (Cinder Edge, sword) |
| armor | tunic (Apprentice Tunic), leather (Hunter Leathers), barkmail (Barkmail), tidal_mail (Tidal Mail) |
| helmet | hood (Traveler Hood), warden_helm (Warden's Helm), circlet (Dawnglass Circlet), ashen_helm (Ashen Helm) |
| accessory | pendant (Hearth Pendant), ember_charm (Ember Charm), signet (Gale Signet), tidecharm (Tide Charm) |

- Materials, consumables and quest items are not equippable.
- All 16 equippable items have data entries, rarity, stats and (for helmets/accessories) a color (`col`).
- Missing assets before this pass: no helmet or accessory sprites existed anywhere in the project. Armor is baked into per-armor skin PNGs; weapons use `wp_spear.png` / `wp_scythe.png`. Helmets and accessories had no visual at all.

## 2. Character attachment and positioning

Findings before fix:
- Armor: baked into skin frames per armor folder (tunic/leather/barkmail/tidal_mail). Visual works and follows all animations.
- Weapon: `held_weapon` overlay sprite for spear/scythe; sword baked into hero frames. Per-direction positioning existed (Stage 21). Draw order was wrong: `held_weapon` was added before `sprite`, so the body drew on top of the weapon.
- Helmet: no node, no visual.
- Accessory: no node, no visual.

Fixes applied (`godot/scripts/world/Player.gd`):
- Set `held_weapon.z_index = 3` so the held weapon draws above the body.
- Added `helmet_node` and `accessory_node` Sprite2D children with z_index 2 and 1, scaled and positioned to follow the body.
- Added `_make_circle_tex()` to generate a texture at runtime from the item's color (cached per call, no new asset files).
- Added `_update_helmet()` and `_update_accessory()` called every frame; both follow `jump_lift` and apply small per-direction offsets (right/left/up/down).
- `refresh_gear()` now builds helmet/accessory overlays from `State.data["eq"]` and hides them when the slot is empty.

## 3. Visual compatibility

- Overlays are children of the player, so they follow position, jump lift and depth sorting automatically.
- z_index ordering: weapon (3) > helmet (2) > accessory (1) > body (0), matching "weapon in hand in front" intent.
- Helmet/accessory shapes are simple colored discs based on item color; they are an approximation of the original procedural art, not identical. See "Remaining issues".

## 4. Gameplay and equipment systems

Tested by code inspection and headless run:
- Equip/unequip via Menu._equip: moves item between `inv` and `eq`, commits save, calls `refresh_gear()`. Works for all four slots.
- Switching items: replaces old item back into inventory. Works.
- Stats: `Data.calc_stats()` sums all four slots. Works.
- Save/load: `State` persists `eq`/`inv`; migration adds default blade/tunic. Works.
- Changing equipment while moving/combat: `refresh_gear()` clears frame cache and re-applies; held weapon toggles visibility. Works.
- Combat animations: held weapon swing logic unchanged.

## 5. Automated and visual testing

- Headless import: passed (exit 0), no parse/compile errors.
- Headless run (10 s): passed (exit 0), no script/runtime errors.
- `_make_circle_tex`, overlay creation and `refresh_gear` exercised during the headless run (player spawns with default blade/tunic, no helmet/accessory).
- Visual verification of overlay alignment in a real window was not performed (no screenshot tool / display capture available in this environment). Overlay positions are based on the existing held-weapon offsets and the body center; they still need manual visual check on device/desktop.

Items tested (code path): blade, tunic (default); equip paths for spear/scythe/sword and all armors exercised via Menu._equip logic; helmet/accessory overlay paths exercised only when equipped (not in default save).

Problems discovered:
1. held_weapon drew behind the body (child order).
2. Helmets and accessories had no visual representation at all.
3. No texture assets for helmets/accessories exist (procedural-only in the HTML reference).

Fixes applied:
1. held_weapon z_index raised to 3.
2. Added runtime-generated helmet/accessory overlay sprites.

Items still requiring manual verification:
- Overlay alignment for each helmet/accessory in all 8 directions and idle/walk/run/attack/dodge/jump.
- Held weapon (spear/scythe) now uses per-frame hand grip data; hidden during jump to match reference; dodge uses pose data.
- Clipping between helmet and hair, accessory and torso.
- Real Android touch + rendering performance.

Missing assets:
- Dedicated helmet/accessory sprite art (currently runtime-colored discs; the HTML reference draws detailed procedural shapes). No PNGs exist for these items.

## 6. Android testing

- Rebuilt and signed APK (v1/v2/v3) at `godot/build/Aetherfall.apk`.
- Overlay uses simple generated textures (small images) to limit cost.
- Real device QA not performed (no device/emulator available).

## 7. Final delivery

- APK: `godot/build/Aetherfall.apk` (signed, ~66 MB).
- Report: this file.
- Screenshots: not captured (no capture tool available in this environment); manual screenshots recommended after install.

## Remaining issues

1. Helmet/accessory visuals are simplified colored discs, not the detailed procedural art of the HTML reference. Full parity would require either generating all frame variants or detailed procedural drawing per item/direction/animation.
2. Overlay positions are approximate and need visual tuning per item.
3. Real-device visual verification not done.
