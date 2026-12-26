# Aetherfall — Stage 36: Bag gear render check

Date: 2026-12-26
Branch: `freebuff/8e81cf40e1ded60e6adf4166`
Base: `9c63c1a` (Stage 35)
Scope: check the Bag card in a browser with the gear that Stage 35 could not screenshot. No game code changed.

## What was checked

Opened the Web build's Bag with these loadouts and took a screenshot of each:

| Shot | Loadout | Result |
| --- | --- | --- |
| `bag_barkmail.png` | Barkmail, Warden's Helm, Hearth Pendant, Gale Spear | Ayla wears the green bark armor with the helm, pendant and upright spear. |
| `bag_tidal.png` | Tidal Mail, Warden's Helm, Hearth Pendant, Gale Spear | Ayla wears the blue scaled mail with the helm, pendant and upright spear. |
| `bag_rootscythe.png` | Apprentice Tunic, Rootscythe (no helm, no accessory) | Ayla holds the Rootscythe in her hand, blade up and left of her head. Empty helm and accessory slots show, as expected. |

The stat panel matches the gear in each shot (Barkmail: DEF 7, HP 125; Tidal Mail: DEF 5, HP 115, REGEN x1.05; Tunic: DEF 1, HP 100).

All four armor skins (Tunic, Hunter Leathers, Barkmail, Tidal Mail) and all three weapon renders (sword, Gale Spear, Rootscythe) have now been seen in the Bag.

## Screenshots (`screenshots/stage36/`, 2560x1440 from the Web build)

![Bag with Barkmail, Warden's Helm, Hearth Pendant and Gale Spear](screenshots/stage36/bag_barkmail.png)
![Bag with Tidal Mail, Warden's Helm, Hearth Pendant and Gale Spear](screenshots/stage36/bag_tidal.png)
![Bag with Apprentice Tunic and Rootscythe](screenshots/stage36/bag_rootscythe.png)

The shots used a temporary Web-only query hook in `Main.gd`, removed right after. The APK is unchanged from Stage 35.

## Notes

- The Rootscythe blade reaches over the inner top-left of the card frame. It stays inside the card and does not cover any slot icon. This matches the held pose the world uses.
- No physical Android device or emulator was available.
- The Bag was checked at 1280x720 in the Web build only.
