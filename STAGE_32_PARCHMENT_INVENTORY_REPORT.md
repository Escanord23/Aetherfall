# Aetherfall — Stage 32: Parchment Inventory Report

Date: 2026-12-25
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `f9bdc33` (Stage 31)
Scope: restyle the Bag (inventory) screen in the parchment "Objects & equipment" style from the reference image. No items, stats, prices, saves or rules changed.

## What was added

New file `godot/scripts/ui/InventoryView.gd` draws the whole inventory sheet in vector art, in a 1120x640 design space scaled to fit any screen. `Menu.gd` shows it instead of the dark panel for the Bag, and passes a model built from the current save.

Left card (dark iron frame, cream paper):
- Five small tab icons across the top: swords, open book, shield, boots, signpost.
- Hero silhouette in the middle with connector lines.
- Left column: the four real equipment slots (Weapon, Armor, Helmet, Accessory) with the equipped item's icon, rarity glow and slot label.
- Right column: four stat tiles (ATK, DEF, HP, REGEN) with values.
- Orange ribbon with "AYLA - LEVEL n".
- Eight quick slots: consumables, materials and quest items with mini icons and counts.

Right side:
- Title "Objects & equipment" and the hint "Tap an item, then Equip or Use.".
- A 5x4 grid of dark metal-framed tiles. Each tile has a beveled frame, dark interior, rarity-coloured glow, a vector item icon and a count badge. Empty slots show as empty frames.
- Item icons: sword (silver blade; Cinder Edge has a hot glow), spear, scythe, four armours (tunic, leather with strap, barkmail with bark lines and sprouts, tidal mail with scales), hood, helm (Ashen Helm has ember slits and horns), circlet with gem, pendant, ember flame, signet ring, tide medallion, warden heart, potion flask, tall Aether Tonic, pearl, Emberstone gem, Glowleaf, Earthheart Shard, and a fallback bundle.
- Detail strip under the grid: selected item icon, name, rarity and stat or description, plus an orange "Equip" or "Use" button.
- Bottom-left tabs: "Shop" (market stall) and "Inventory" (glowing satchel, active).
- Round close button top-right.

Taps work by mouse or touch. Equipping or using an item updates the save and rebuilds the sheet, so the grid and equipped slots stay in sync. The Shop tab opens Tobin's Wares.

## Tests

- New Stage 28 check `_t_parchment_inventory`: opens the bag, checks the sheet is shown and the dark panel is hidden, taps the Gale Spear tile through `_gui_input`, presses Equip and checks the save, then closes through the text-list Close button. The Stage 28 suite now has 43 checks.
- The existing text list still exists in `menu.vbox` (hidden while the sheet is open), so the older bag checks for "Equipped:", "Consumables:", "Use Potion", item names and Close keep working.

| Check | Result |
| --- | --- |
| Headless import | clean |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite | 43 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

## Screenshots (`screenshots/stage32/`, 2560x1440 from the Web build)

![Parchment inventory](screenshots/stage32/inventory_parchment.png)
![Gale Spear selected](screenshots/stage32/inventory_selected.png)
![After Equip](screenshots/stage32/inventory_equipped.png)

The screenshots used a temporary Web-only query hook in `Main.gd` that gave the hero some items and opened the Bag. The hook was removed before the final tests and APK build.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,721,516 bytes** (78.89 MiB)
- SHA-256: `837c3b17afc540d8c2495427ceb39c7df72c110569855aa2ec200df636ac53fb`
- Signed with the existing debug keystore; v1, v2 and v3 verified with `apksigner`.
- No `tests/` entries.
- Download: https://raw.githubusercontent.com/Escanord23/Aetherfall/freebuff/8e81cf40e1ded60e6adf4166/godot/build/Aetherfall.apk

## Known issues

- No physical Android device or emulator was available. Tap, Equip and close were tried in the Web build at 1280x720 only.
- The Shop tab and the Use button were not tapped in the browser; they use the same tap path and callbacks as Equip.
- The sheet fits the screen by scaling, so on a tall 9:16 phone it is small with dark bars above and below.
- The grid shows 20 tiles; if a save ever has more than 20 items, the extras stay in the text list but do not show in the grid.
