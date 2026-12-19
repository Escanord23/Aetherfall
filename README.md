# Aetherfall – Aetherflow Edition

A single-file Phaser 3 action game. Play as Ayla and restore the Aether Well.

## Play

- Open `Aetherfall.html` in a desktop or mobile browser.
- Or install `Aetherfall.apk` on an Android 7.0+ phone. The APK is a small WebView wrapper that runs the game offline and needs no permissions.

## Controls

- Move: `A`/`D` or arrow keys
- Attack: `Space` or `J`
- Dodge: `Shift` or `K`
- Jump: `Z` or `C` (touch button on mobile)
- Element: `Q` or `1`–`4`
- Special: `E`
- Heal: `H`
- Use / Talk: `F`
- Log / Map / Bag: `I` / `M` / `B`
- Retry: `R`

## Source layout

- `Aetherfall.html` – complete game (HTML, CSS, and JavaScript in one file).
- `build/base.html` – base game before the Aetherflow expansion patches.
- `build/upgrade.js` – Aetherflow expansion systems (jump, Surge, reactions, bosses, village, touch controls).
- `build/stage17.js` – Stage 17 boss and monster identity pass (monster roles, boss telegraphs/phase polish, impact and swing-anchor fixes). Loaded after Stage 16.
- `build/stage18.js` – Stage 18 living world and environmental interaction pass (NPC routines, reactive dialogue, gardens, interactive props, ambient effects, shrine tablets, optional finds and elemental seals). Loaded after Stage 17.
- `build/stage19.js` – Stage 19 timeline architecture and choice foundation (persistent choice records, world state, four equal ending blueprints and a sequel export). Loaded after Stage 18.
- `build/stage20.js` – Stage 20 world consequences and immersion pass (dynamic NPC reactions, village evolution, location reactions, progress-aware signs, entrance cleanup). Loaded after Stage 19.
- `build/patch.py` – applies the expansion to `build/base.html` and writes `Aetherfall.html`.
- `build/apk/` – Android wrapper source (`MainActivity.java`, `AndroidManifest.xml`, `build.sh`, icon script, offline test).

## Rebuild

```sh
# Rebuild the HTML game
python3 build/patch.py

# Rebuild the APK (needs JDK 17, Android build-tools 34, Android platform 34 jar, and Phaser 3.80.1 in build/apk/tools/)
bash build/apk/build.sh
```

The APK build script creates a local signing key at `build/apk/aetherfall.keystore` if it does not exist. Keep that key to sign later updates with the same signature.

## Credits

Game built with [Phaser](https://phaser.io/) 3.80.1.
