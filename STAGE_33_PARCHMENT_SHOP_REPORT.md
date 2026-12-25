# Aetherfall — Stage 33: Parchment Shop Report

Date: 2026-12-25
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `ac64073` (Stage 32)
Scope: restyle Tobin's Wares in the same parchment sheet as the Bag, with item tiles, icons and a gold display. No prices, items, stats, saves or rules changed.

## What changed

`InventoryView.gd` now has two modes, `inventory` and `shop`, that share the same sheet, left card, tile grid, icons, detail strip, tabs and close button.

Shop mode:
- Left card: same iron frame, paper and five tab icons. A large market stall emblem sits in the middle with a warm halo and small floating gold coins. The orange ribbon reads "TOBIN'S WARES". Below it a dark gold panel shows a big coin and "YOUR GOLD" with the current gold total.
- Right side: title "Tobin's Wares", hint "Tap an item, then Buy.". The 5x4 tile grid holds the six wares: Potion 25g, Aether Tonic 20g, Gale Spear 90g, Hunter Leathers 100g, Traveler Hood 40g and Hearth Pendant 35g. Each tile uses the same item icon and rarity glow as the Bag, with a gold coin price pill at the bottom.
- Gear you already own shows a gold "OWNED" badge, dims, and has no price pill.
- The detail strip shows the item icon, name, rarity, stat and price. Its button reads "Buy". The button turns grey and does nothing when you do not have enough gold. Owned gear shows "Owned" instead.
- The "Shop" tab glows and is underlined; the "Inventory" tab opens the Bag sheet. The close button works as before.
- Buying runs the same code as the old shop buttons: it takes the gold, adds the item, shows the toast and redraws the sheet.

`Menu.gd`: added `_shop_priced()`, `_shop_owned()`, `_buy_item()`, `_shop_model()` and `_shop_on_buy()`. The old text list of the shop (with prices, "(owned)" and Close) is still built in the hidden `menu.vbox`, so older tests keep working.

Also fixed a small coordinate bug in the drawn market stall (potion and coin on the counter used an absolute Y), so the stall icon now shows its potion and coin.

## Tests

New Stage 28 check inside `_t_parchment_inventory`: with 100 gold, opens the shop sheet, checks the shop mode and tiles, taps the Potion tile through `_gui_input`, presses Buy, and checks gold went from 100 to 75 and the potion count rose by one. Then it closes through the text-list Close button and checks the sheet is hidden. Stage 28 suite now has 44 checks.

| Check | Result |
| --- | --- |
| Headless import | clean |
| Stage 22 | 270 passed, 0 failed |
| Stage 23 gear | 51 passed, 0 failed |
| Stage 24 | 47 passed, 0 failed |
| Stage 25 | 111 passed, 0 failed |
| Stage 26 | 42 passed, 0 failed |
| Stage 27 combat audit | 528 passed, 0 failed |
| Stage 28 polish suite | 44 passed, 0 failed |
| `tools/world_audit.py --write` | 0 errors, 0 warnings |

## Screenshots (`screenshots/stage33/`, 2560x1440 from the Web build)

![Parchment shop](screenshots/stage33/shop_parchment.png)
![Potion selected](screenshots/stage33/shop_selected.png)
![After buying a potion](screenshots/stage33/shop_bought.png)

The screenshots used a temporary Web-only query hook in `Main.gd` that set gold to 120, gave Hunter Leathers (to show the OWNED badge) and opened the shop. The hook was removed before the APK build.

## Android APK

- File: `godot/build/Aetherfall.apk`
- Exact size: **82,725,612 bytes** (78.89 MiB)
- SHA-256: `5b312560a868abae4e97a8b08cf6c703bda9dda23287458569beee1ff2bbb351`
- Signed with the existing debug keystore; v1, v2 and v3 verified with `apksigner`.
- No `tests/` entries.
- Download: https://raw.githubusercontent.com/Escanord23/Aetherfall/freebuff/8e81cf40e1ded60e6adf4166/godot/build/Aetherfall.apk

## Known issues

- No physical Android device or emulator was available. Tap, Buy and the gold change were tried in the Web build at 1280x720 only.
- The Inventory tab on the shop sheet was not tapped in the browser; it uses the same tab hit test as the Shop tab on the Bag.
- The grey "Buy" button when gold is short was checked by reasoning and the automated path, not by screenshot.
- On a tall 9:16 phone the sheet is small with dark bars above and below.
