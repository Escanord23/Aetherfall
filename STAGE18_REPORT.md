# AETHERFALL — STAGE 18 REPORT
## Living World & Environmental Interaction

Stage 18 is loaded after Stage 17 as `build/stage18.js` (`window.AetherfallStage18.version = '1.8'`, `AetherfallFlow.version = '1.8'`). It works on the five existing areas only (Lumen Hollow, Whisperwood, Sunken Ruins, Cinder Caverns, Training Yard). No new region, boss, quest, map, NPC id or base save field was added. New optional progress is stored in `G.flags` with an `s18_` prefix, so saves from earlier stages keep working.

Art is drawn procedurally on cached canvas textures in the project's palette. Every new world object is placed with a ground origin (`0.5, ~0.9`) and depth equal to its ground line. Small colliders exist only for solid objects (garden beds, seal pedestals, the yard bell post).

---

## 1. Change log

### 1.1 Village — Lumen Hollow

| Addition | Detail |
| --- | --- |
| Vegetable garden `(268,472)` and herb garden `(716,118)` | New `s18_garden` / `s18_herb` art, solid bed colliders, prompts with progression-aware text ("Gloomroot fell…"). Both beds swap to a grown texture after the Gloomroot is cleansed. |
| Market stall dressing | Barrel, apple crate and two baskets beside Tobin's existing stall (no colliders; all behind or beside it). New "Browse the market goods" prompt reacts to the Glowleaf quest (`glow`) and to `boss1`. |
| NPC routines | Maren → bench `(332,310)`; Tobin → stall front `(552,224)`; Pip → signpost/chicken spot `(314,332)`; Hask → east road `(712,300)`. Each walks to the spot, plays an activity bubble, and gives small activity feedback (straw puffs, sparkles). |
| Reactive dialogue | `LORE` lines for Maren, Tobin, Pip, Hask, Sera and Ashe now append one extra line based on flags/quests (`boss1`, `boss2`, `glow`, `trial`, `grotto`, `wellBlessing`). Base lore lines and `SCRIPT` quest dialogue are unchanged (verified by test B8). |
| Reactive barks | Known base barks are replaced with state barks when progress exists (e.g. Maren after `boss1`, Tobin after `glow`, Hask after `trial`, Ashe after `boss2`). |
| Village mood dressing | Extra stall lantern string appears after the Glowleaf quest; three blossom shrubs appear after `boss1`; two gate pennants brighten after `boss1`. A live mood check runs every 350 ms in the village, so changes made while standing in the village apply immediately and are also applied on load. |
| Blossom petals | A light petal spawner in the village turns on after `boss1`. |

### 1.2 Environment — all areas

| Area | Environment additions |
| --- | --- |
| Village | Pollen/glow motes (existing base spawners) + blossom petals after `boss1`; garden beds and mood dressing above. |
| Whisperwood | 5 slow drifting canopy-shade blobs at ground level; 3 soft sloping sun shafts; glowing mushrooms `(360,455)` and `(880,610)` are now interactive ("Brush the glowing mushrooms" → spore burst + toast, 2 s cooldown); fallen log `(770,660)` is interactive ("Knock on the fallen log" → hollow knock); low ground mist spawner; occasional spores near the clusters. |
| Sunken Ruins | Both still pools `(740,125)` and `(290,555)` are interactive and react by element (water = bright rings + bubbles; fire = steam hiss; wind = double ripple; earth = silt puff); both blue braziers are interactive and react by element; extra pool-ripple spawner; low blue mist spawner; slow drips from the spire. |
| Cinder Caverns | Up to two existing base lava pools are interactive and react by element (water = steam cloud, fire = flare, earth = crust pop, wind = spark swirl), with warm glows; new steam vent prop at `(640,240)` (interactive); falling-ash overlay; occasional ceiling drip + ripple; lava pools inside the boss arena are skipped on purpose. |
| Training Yard | Six fluttering pennants on the top fence; new yard bell on a post at `(470,98)` ("Ring the yard bell" → rings, glow, toast that reacts to the `trial` quest); the three other training dummies are strike-able ("Strike the training dummy" → dummy wobble + straw puff); ambient dust motes. |

### 1.3 Exploration

| Addition | Detail |
| --- | --- |
| Shrine upgrades | Shrine ornaments are re-tinted with a per-area accent (village aqua, forest green-teal, ruins blue, caves amber). Two small wisps orbit each shrine crown. Resting still heals, saves and respawns exactly as before; the game now also counts rests in `G.flags.s18_rests`. |
| Shrine tablets | A small stone tablet beside each of the four shrines (no collider) opens region lore plus current state and the rest count. |
| Optional finds (5) | `Lost Button Tin` (village), `Mossbound Pouch` (forest), `Tideworn Locket` (ruins), `Ash-covered Satchel` (caves), `Sparring Token` (yard). Each uses the existing hidden-glint reveal: it appears when the player is within 80 px, then rewards gold + one consumable and sets `s18_f_<id>`. |
| Elemental seals (3) | `Rootsealed Cache` (forest, Earth, 45 gold + tonic), `Tidebound Cache` (ruins, Water, 50 gold + tonic), `Emberbound Cache` (caves, Fire, 55 gold + potion). They use the existing `AetherfallPuzzles` layer (`register` / `attempt` / `deny`) with the existing rune art. Wrong element: "SEAL RESISTS" + a hint toast; rune stays. Right element: rune dissolve, ring/sparks, one-time reward, `s18_seal_<id>`, and the seal shows a quiet message afterward. |

### 1.4 Regional identity summary

| Region | Atmosphere after Stage 18 |
| --- | --- |
| Lumen Hollow | Warm lamp light, cobbles, lantern string, blossom moods, tilled gardens, oak/market props, drifting petals after progress. |
| Whisperwood | Dappled canopy shade, sun shafts, spores, glowing mushrooms, low green mist, stone roots. |
| Sunken Ruins | Blue flame braziers, interactive still pools, salt-grey flagstones, low blue mist, spire drips, accent-tinted shrine. |
| Cinder Caverns | Basalt, ember glow, interactive lava/vent, falling ash, ceiling drips, amber shrine tint. |
| Training Yard | Sandy arena, fence pennants, bell, strike-able dummies, dust motes. |

### 1.5 Technical

- New file `build/stage18.js` is injected after Stage 17 by `build/patch.py`; `README.md` source layout updated.
- New state is only `G.flags.s18_*` (optional). Base save shape and save key `aetherfall-save-v1` are untouched.
- All new interactions are ordinary `pois` entries, so proximity detection, the `F / USE` key and the mobile `USE` button work without extra code.
- Cooldowns on reactive objects stop rapid re-triggers. Particle use reuses the existing `addFx` list with short lifetimes and low spawn rates.
- Random trees/tufts/critters are cleared around every new prompt, solid and routine spot, so nothing blocks a prompt or an NPC route.

---

## 2. Bugs found and fixed during testing

1. **Garden / seal / bell colliders were too shallow.** Ayla's physics body sits higher than her sprite art; the first 14–16 px tall boxes could be stepped over. Garden beds are now 56×26, seal pedestals 34×22 and the yard bell post 16×24. Keyboard walk-in tests now stop Ayla at the collider edge (B13, C14).
2. **Garden prompt sat inside its own collision box.** The inspect point (and 42 px prompt reach) overlapped the bed collider. Both garden prompts moved to the front edge of the bed (y + 10).
3. **Random trees could spawn on new prompts and routine spots.** This was intermittent (spotted by the reachability audit on the forest mushroom prompt). Added `clearDecor` calls around shrine tablets, mushroom prompts, the market, seal stones, finds, yard dummies/bell and every NPC routine spot. The area audit now also checks routine spots.
4. **No changes were needed to existing quest or boss code** — Gloomroot and Ashen Warden, quest accept/turn-in, door travel and Stage 16 saves were verified unchanged.

During testing, three reported failures were test-script mistakes, not game bugs (dialogue paging for multi-line cards, a wrong door coordinate, and expecting the base Maren lore array not to change when its own `boss1` branch is active). The tests were corrected to assert the real behavior.

---

## 3. Testing

Environment: headless Chromium 131 (Playwright 1.49.1), local HTTP server serving the built `Aetherfall.html`. Desktop 960×540 for logic/collision/save tests; mobile context 844×390, DPR 2, touch enabled for touch and performance tests. Browser flags `--disable-webgl --disable-webgl2` (Canvas renderer, same as earlier stages).

### 3.1 Automated checks — **59 / 59 passed**, 0 console errors, 0 page errors

| Group | Checks | What was verified |
| --- | --- | --- |
| A. Boot & world audit | 12 | Version 1.8 and Stage 16/17/18 hooks; every one of the 5 areas has its Stage 18 prompts; every prompt is outside static bodies and has free standing space within 32 px; no Stage 18 solid overlaps a door; no routine spot is blocked; all `s18_*` images alive with finite position/depth. |
| B. Village | 13 | Garden dialogue; market reactivity; shrine heals/saves/rest counter; tablet lore + rest count; mood change (blossoms, grown garden textures, lanterns, banners) and reset; reactive optional lore and state barks; all 4 NPC routines reach their spot and play their activity bubble; hidden find reveal + reward; garden collider blocks the player. |
| C. Forest / Ruins / Caves / Yard | 14 | Mushroom + log cooldown reactions; wrong element refused and right element solved for all three seals, reward granted once, rune removed afterwards; finds in all four areas; pool/brazier/lava/vent element reactions; Ashen Warden still spawns untouched; yard bell + three dummies; yard bell collider blocks the player. |
| D. Area NPC routines | 2 | Sera (ruins) and Ashe (caves) walk to their spots and start their activities. |
| E. Quest / progression preservation | 7 | Accept Maren's quest through the real dialogue menu; walk through the real forest door; defeat Gloomroot; quest turn-ins for `flicker` and `glow` still pay out; Maren lore reacts after `boss1`; return door works; reload keeps progress and shows the progressed village mood. |
| F. Save compatibility | 3 | A save created in `Aetherfall-Stage16.1.html` (gold 77, potion 3, `boss1`, kills 12, `flicker`/`glow` done, Stage 16 find, opened chest, intro flag) loads in the Stage 18 build with all values intact, picks up the progressed village mood immediately, and raises no errors. |
| G. Mobile | 8 | Landscape/touch layout (canvas fills 844×390, stage not rotated); touch `USE` opens the market interaction; touch `USE` triggers the yard bell reaction; frame-time sampling in all five areas. |

### 3.2 Mobile performance (844×390, DPR 2, 3.2 s per area, rAF deltas)

| Area | Avg frame | p95 | Max | Frames > 50 ms | Live ambient FX at sample |
| --- | --- | --- | --- | --- | --- |
| Village | 18.08 ms | 33.3 ms | 33.4 ms | 0 | 39 |
| Whisperwood | 19.03 ms | 33.3 ms | 50.0 ms | 0 | 30 |
| Sunken Ruins | 17.48 ms | 16.8 ms | 33.4 ms | 0 | 29 |
| Cinder Caverns | 17.97 ms | 33.3 ms | 33.4 ms | 0 | 53 |
| Training Yard | 16.84 ms | 16.8 ms | 33.4 ms | 0 | 15 |

### 3.3 Visual review

Six in-game screenshots were captured and reviewed (village with progressed mood, forest, forest seal area, ruins, caves, yard). They showed the new art grounded on its shadows, readable prompts, lamps/lanterns and glows sitting on their posts, the shrine tablet beside each dais, and no missing textures. The screenshots and temporary test scripts were removed after review.

---

## 4. Remaining issues / notes

- **No real phone or WebGL test.** Performance was measured in headless Chromium with the Canvas renderer at mobile viewport/DPR/touch emulation only.
- **APK not rebuilt.** `Aetherfall.apk` still contains the previous build. `Aetherfall.html` now contains Stage 18 and replaces it.
- **NPC routine pathing is simple.** NPCs use the base straight-line movement and collide with existing statics; if a new obstacle is introduced later, the base "stuck" timer returns them to idle. No pathfinding was added by design.
- **Lava interactions cover base lava decoration only.** Pools placed by the Warden arena art inside the boss arena are skipped so the fight floor stays clear.
- **Mood check is village-only.** Other regions do not change dressing dynamically; their prompts change text reactively when used.
- **Rewards are intentionally modest** (5 finds, 3 seals: 20–55 gold plus one consumable each) and are one-time flags, so they do not alter quest or combat balance.
- **Chrome zoom / small-screen overlap:** the new yard bell post and forest seal sit near the bottom of the world; on very small portrait windows the right-side control cluster can cover them visually, as with existing props. Controls and prompts still work.
