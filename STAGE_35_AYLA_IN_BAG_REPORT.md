# Aetherfall — Stage 35: Ayla in the Bag Report

Date: 2026-12-26
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `7b748b0` (Stage 34)
Scope: replace the plain brown silhouette in the Bag's left card with Ayla, drawn with her real sprite and the gear she wears. No items, stats, saves, equip rules or prices changed.

## What changed

`InventoryView.gd` (Bag card):
- Removed the silhouette from the Bag card. In its place the card now draws Ayla's real in-game sprite in her idle pose, facing down: the same 128x160 hero frame the world uses, scaled to fit the card (about 1.55 design units per source pixel, centred at 254, 288) with a soft warm halo behind her.
- **Armor:** the body frame uses the armor skin for what she wears: Tunic, Hunter Leathers, Barkmail or Tidal Mail. If no armor is set, it falls back to Tunic.
- **Helmet and accessory:** the card draws the same baked helmet and accessory overlays the world uses (`Data.gear_frame`), on her head and chest, in the same layer order as the world player (body, then accessory, then helmet). They stay in the right place on her pose because the crop and source offset come from `data/gear.json`.
- **Weapon:** a sword is baked into the hero frames, as in the world. For the Gale Spear and Rootscythe the card draws the no-weapon body frames and adds the held weapon art (`wp_spear`, `wp_scythe`) in her hand, using the same grip pixel, pose offset and angle as `Player.gd`. Draw order: body, accessory, helmet, weapon.
- The plain silhouette stays only as a fallback if a skin texture is missing.

`Menu.gd`: `_inventory_model()` now includes a `hero` entry with the equipped armor, weapon kind, helmet and accessory, so the card reflects what is equipped at the time the Bag opens. Equipping or using an item already rebuilds the sheet, so the card updates at once.

## Tests

Stage 28 suite now has 47 checks (was 46). One new check inside `_t_parchment_inventory`:
- `bag: the parchment card shows Ayla with the armor, weapon, helmet and accessory she wears` — after the first Bag check (Gale Spear equipped), gives and equips Hunter Leathers, Warden Helm and Hearth Pendant, opens the Bag, and checks the model reports leather, spear, warden_helm and pendant, and that the card's body, helmet, accessory and weapon textures all load.

| Check | Result |
| --- | --- |
| Headless import | clean |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite | 47 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

## Screenshots (`screenshots/stage35/`, 2560x1440 from the Web build)

![Bag with starting gear: Tunic and sword](screenshots/stage35/bag_ayla_plain.png)
![Bag with Hunter Leathers, Warden Helm, Hearth Pendant and Gale Spear](screenshots/stage35/bag_ayla_equipped.png)

The screenshots used a temporary Web-only query hook in `Main.gd` that gave a few items and, for the second shot, equipped Hunter Leathers, Warden Helm, Hearth Pendant and Gale Spear, then opened the Bag. The hook was removed before the APK build. The first spear render had its rotation placed in local pixels instead of sheet pixels; that was fixed and the second screenshot shows the corrected pose.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,762,476 bytes** (78.93 MiB)
- SHA-256: `8041305aa065da5f385886e97cb6143ce849e81744429f39cf891c8534e6a6ea`
- Signed with the existing debug keystore; v1, v2 and v3 verified with `apksigner`.
- No `tests/` entries.
- Download: https://raw.githubusercontent.com/Escanord23/Aetherfall/freebuff/8e81cf40e1ded60e6adf4166/godot/build/Aetherfall.apk

## Known issues

- No physical Android device or emulator was available. The Bag with and without gear was checked in the Web build at 1280x720 only.
- The Bag was checked with Tunic and Hunter Leathers only; Barkmail and Tidal Mail use the same skin and overlay paths but were not screenshotted.
- The Rootscythe uses the same held-weapon path as the spear with its own grip and texture, but was checked by data only, not by screenshot.
- Helmets and accessories without baked art (none exist in the current item list) would not show on Ayla; the world draws a coloured dot for those instead.
- On a tall 9:16 phone the sheet is small with dark bars above and below.
