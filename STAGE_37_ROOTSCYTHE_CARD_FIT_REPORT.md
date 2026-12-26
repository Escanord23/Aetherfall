# Aetherfall — Stage 37: Rootscythe fits the Bag card

Date: 2026-12-26
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `b7de022` (Stage 36)

## Change

The Rootscythe blade reached over the inner top-left of the Bag card and the top-right corner of the WEAPON slot tile. The card now draws the scythe at 75% of the world size (`card_scale: 0.75` in `HELD_ART`, `InventoryView.gd`). The grip stays in Ayla's hand, the rotation stays the same, and the Gale Spear and sword are not changed.

## Check

- Web build at 1280x720 (2560x1440 shot, `screenshots/stage37/bag_rootscythe.png`): blade area is x 168..230, y 177..219 in sheet units. Card cream area starts at x 96, y 52. The WEAPON slot tile ends at x 152, y 194. The blade is clear of both, and the shaft still passes through her hand.
- `bag_barkmail.png` and `bag_tidal.png` show the Gale Spear at the same size as in Stage 36, so those loadouts are unchanged.
- Stage 28 Polish: 47 passed, 0 failed. Stage 22: 270 passed, 0 failed. Stage 23 Gear: 51 passed, 0 failed.
- Web-only query hook in `Main.gd` was reverted after the shots.

## APK

`godot/build/Aetherfall.apk`: 82,762,476 bytes, SHA-256 `0e0e1eb0a447c9fe767f77d5a05e1cc65e81d7a8dc6367129ade50bda5e8216c`. v1/v2/v3 signatures verify. No physical Android device or emulator was available for QA.
