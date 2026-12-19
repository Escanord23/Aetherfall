# Aetherfall — Stage 17: Boss & Monster Identity Upgrade

**Playable build:** [Aetherfall.html](Aetherfall.html)  
**Runtime version:** AetherfallFlow 1.7 (Stage 17 loaded after Stage 16)  
**Scope:** Existing four regular monsters and both existing bosses only. No new region, boss, map, quest, NPC, save field or progression track was added.

## Modified files

- `build/stage17.js` — new Stage 17 layer (monster AI, boss presentation, telegraphs, transitions, impact effects, swing-ghost anchoring).
- `build/base.html` — extra detail on the four monster sprite sets; swing ghost now starts from the hand pose recorded in `HERO_POSE`.
- `build/patch.py` — loads `build/stage17.js` after Stage 16 and writes it into the single-file build.
- `Aetherfall.html` — rebuilt playable game.
- `README.md` — source layout entry for Stage 17.
- `STAGE17_REPORT.md` — this report.

## Modifications

### Regular monsters — distinct movement and combat roles

Existing `TYPES` stats, damage numbers, hitboxes, wind-up durations, lunge speeds, recovery timings and drops are preserved. Reward/cooldown handling at the end of recovery keeps the original cooldown timing.

- **Slime — hop-settle pursuit.** Moves in a repeating 620 ms cycle: a strong hop followed by a short settle instead of a constant glide. Keeps its original contact and lunge damage, warning wind-up, and recovery opening. Lunge start now kicks up a small ground puff.
- **Spitter — lane keeper.** Strafes at its preferred range, backpedals and side-steps when the player closes in, fires only after its normal wind-up, and scoots away after recovery when crowded. Projectile speed, wind-up, recovery and damage are unchanged. Recoil puff added when it fires.
- **Dasher — flanker.** Orbits wider around the player, adds a short sideways **feint** burst before committing, lunges at the original speed, then retreats after recovery. Feints do not deal damage and do not shorten its attack cooldown. Lunge dust added.
- **Brute — deliberate heavy.** Advances at its original slower speed, stops for the full ground-slam wind-up, then recovers. No steering speed-up is applied while it advances; contact and slam damage are unchanged.
- **Separation steering.** Pack enemies add a light repulsion force when they crowd each other, on top of the existing enemy–enemy physics collider, so they no longer collapse into one stacked blob.
- **Reactions and grounding.** Big hits add a short directional strike streak; deaths add a small ground dust burst (larger for brutes). Existing Stage 16 squash/stretch, species rotation, shadows and footsteps remain active.
- **Sprite detail (same art direction, same silhouette bounds):** glossy highlight, lower jelly shade, cheek tint and bubble on the slime; root tips, belly shade, leaf plates and mouth line on the spitter; back stripe, chest patch, stripe and claw shading on the dasher; bracers, rivets, stone cracks and moss patches on the brute.

### Bosses — clearer identity, telegraphs and phase changes

- **Gloomroot**
  - Phase 2/3 transitions now clear old earth hazards before the new phase ring is built. The boss cannot be damaged while in the `phase` state and shows the same **IMMOVABLE** feedback style as the Warden. This removes the old inconsistency where Gloomroot's exposed core could be hit during the one-second phase transition.
  - Phase changes add a soft expanding ring, colour-matched motes and a ground impact ring over the first second.
  - Wind-ups draw a countdown arc around the boss with a moving marker at the remaining arc end, plus a thin outer pulse ring. Existing sweep/fan/erupt/bloom hazard markers are unchanged.
  - Slam and Bloom gain a small extra shockwave/mote impact so heavy impacts read with more weight without covering the hazard warning.
  - Burrow and emerge emit small soil puffs at the hole/destination.
  - Existing sweep, slam, fan, erupt, bloom, burrow/emerge, core exposure, phase thresholds and damage multipliers are preserved.
- **Ashen Warden**
  - Phase 2/3 transitions retain their existing hazard clear and immunity, and add an impact ring plus soft phase rings/motes over the first second.
  - **Furnace Rush** leaves short fading furnace-orange afterimages behind the charge.
  - Slam gains an extra impact ring at its real impact point (`e.x + cos(aim) * 38`), matching the damaging area.
  - Walking/emerging steps add small embers/ground dust puffs.
  - Wind-ups draw the same countdown arc and marker around the boss, with the existing core-exposure rings, lunge lane and hazard telegraphs kept on top.
  - Quench gauge, water-hit build-up, overheat stagger, all five attacks, phase thresholds and damage are unchanged.
- The Stage 14/15 warning layers remain the primary telegraph; the Stage 17 arc sits at depth 4.6 so it stays above them and is cleared every frame.

### Weapons, projectiles and impacts

- **Swing trail anchored to the hand:** the faint held-weapon swing ghost in `attack()` now uses the grip position from `HERO_POSE` for the current animation frame, and is re-synced after the animation frame advances (same idea as the worn weapon). Previously the ghost was placed at the hero's body centre.
- **Worn weapon attachment:** existing `syncGear()` hand attachment is preserved and verified. The worn spear/scythe matches the hand pose exactly in testing.
- **Projectile launch:** every `spawnShot()` gets a short, small tinted ring at the muzzle using the existing pooled FX system.
- **Heavy hit impact:** `elemImpact()` adds one short white core flash only for stronger hits (`power > 1.1`), so normal hits stay clean.
- Extra boss impact rings emit a limited number of motes. All extra effects use the existing pooled `fxAnim`/`fxPart` paths; if a pool is full, the extra effect is skipped rather than allocating new objects.

## Bugs fixed / inconsistencies resolved

1. **Held-weapon swing ghost detached from the hand:** it spawned at the character centre, so spear/scythe swing arcs did not line up with the weapon. It now follows the hand grip on every frame.
2. **Gloomroot could be damaged during its phase transition:** its core was marked open during `phase`, unlike the Warden. Phase transitions are now damage-immune for both bosses and show `IMMOVABLE`.
3. **Old Gloomroot hazards stayed active into a phase change:** lingering root/erupt hazards could hit the player during the transition. They are now cleared before the new phase ring is created.
4. **Monsters stacked into one overlapping blob:** added steering separation on top of physics collision; four slimes converging on one point stayed separated instead of collapsing together.
5. **Sliding/constant-glide movement on light monsters:** slime now hops and settles; dasher feints and retreats; spitter repositions and backpedals. Lunge starts add ground dust so direction changes are readable.
6. **Boss rush/burrow had weak motion trails:** Warden rush now leaves afterimages; Gloomroot burrow/emerge leaves soil puffs.
7. **Boss wind-ups had no single clear countdown:** added countdown arcs/markers for both bosses and regular monsters, without removing the existing hazard telegraphs.
8. **Swing/dash starts could read as weightless:** added small lunge/landing dust and impact rings.

## Testing results

**Test setup:** Headless Chromium (Playwright), Canvas renderer forced with `--disable-webgl --disable-webgl2`, local HTTP server, game built with `python3 build/patch.py`. Desktop viewport 1280×720; mobile emulation 844×390, DPR 2, touch enabled. `node --check build/final_inline.js` and `node --check build/stage17.js` passed. Final automated run: **38 / 38 checks passed**, with 0 console/page errors on desktop, mobile and save tests.

### Verified in the final run

- **Asset and version checks:** version `1.7`, Stage 17 hook present; all monster animation keys and frame textures exist for all four elements; all `TYPES` values unchanged (slime 30 HP / 15 dmg, spitter 20 / 8, dasher 18 / 9, brute 80 / 25, plus speeds, radii, wind-ups and ranges).
- **Slime identity:** observed states chase → windup → lunge → recover; speed varied from ~2 to ~100 px/s during chase (hop vs settle; the high sample includes separation/boost while in chase).
- **Spitter identity:** held range 154–161 px while strafing in the fixed-player test, fired 2 shots, stayed in the keep-distance band; separate close-range test moved from 60 to 81.5 px and entered `retreat` (16 samples) before returning to chase.
- **Dasher identity:** observed feint, chase, windup, lunge, recover and retreat; feint burst sampled at ~149 px/s.
- **Brute identity:** observed chase → windup → recover; chase speed sampled 0–30 px/s.
- **Monster animation usage:** all sampled enemies played valid element-specific `run`/`move`, `prep`, `atk`, `rec` animations.
- **Shadows and stability:** all four monsters kept active finite shadows and finite positions/velocities through the 5.6 s sample.
- **Separation collision:** four slimes chasing the same player point kept a minimum sampled centre distance of 17.3 px (body radii 10 + 10); no stack-up.
- **Player attack arc/targeting:** facing an enemy at 30 px reduced HP 30 → 18; facing away left HP at 30. Physics colliders active.
- **Weapon attachment:** worn `wp_spear` distance from the hand pose was **0.0 px** across 14 attack-frame samples. The faint 0.45-alpha swing ghost stayed within **2.5 px** (one frame of movement during the 150 px/s lunge; the ghost is a fading trail, not the solid weapon).
- **Attack timing and damage (def = 1, expected = `round(e.dmg × 0.96)`):**
  - Slime: wind-up 450 ms, hit at ~600 ms (lunge travel included), expected 14, dealt 14.
  - Spitter: wind-up 500 ms, projectile created at ~517 ms, hit at ~1167 ms, expected 8, dealt 8.
  - Dasher: wind-up 250 ms, hit at ~417 ms, expected 9, dealt 9.
  - Brute: wind-up 700 ms, hit at ~700 ms, expected 24, dealt 24.
- **Gloomroot setup/art:** spawns at 260 HP with arena, shadow and 54 existing animation keys; all frames exist.
- **Gloomroot phases:** phase 2 triggered at 63% HP, phase 3 at 31%; the pre-seeded old root hazard was removed; phase state was immune to a direct 50-damage hit; phase state ended into chase; phase rings active (`s17PhaseAt` set).
- **Gloomroot attacks:** sweep, slam, fan (9 projectiles at phase 3), erupt and bloom all executed; natural AI produced windup → sweep → recover → chase; burrow → emerge → recover completed with the physics body re-enabled. Slam damage matched expected 19.
- **Warden setup/art:** spawns at 440 HP with arena, shadow, 54 animation keys and 258 frame textures; all present.
- **Warden phases/Quench:** phase 2 and 3 triggered at 65% and 32%; pre-seeded old vent hazard was removed; phase hits were ignored; phase ended into chase. Quench entered the stagger state with `coreOpen` and exited back to chase with the gauge reset to 0.
- **Warden attacks:** slam, fan, rain, rush (2 afterimages observed) and cataclysm all executed; natural AI produced windup → cataclysm. Slam damage matched expected 21.
- **Mobile layout/touch:** landscape 844×390 viewport, logical 779×360, touch input detected; tapping the ATK button triggered `ayla-attack-right` and set the attack cooldown.
- **Mobile Canvas performance (headless software Canvas, DPR 2):**
  - Caves boss stress (Cataclysm + Rain + Fan + Slam stacked, 145 frames): average **20.11 ms**, p95 **49.9 ms**, max **66.7 ms**, 3 frames over 50 ms, no death/error.
  - Forest with all four monster types (115 frames, clean reload): average **16.96 ms**, p95 **16.7 ms**, max **33.3 ms**, 0 frames over 50 ms.
  - Repeated runs sampled roughly 17.7–20.6 ms average for the stacked Caves boss scene and 17.0–19.4 ms average for the clean Forest scene; occasional runner-side spikes up to 100 ms occurred in one shared-VM run.
- **Save compatibility:** a save written by `Aetherfall-Stage16.1.html` (version 1.6.1, key `aetherfall-save-v1`, gold 777, `boss1=true`, `boss2=false`, forest discovered) loaded in the Stage 17 build with all values intact and version 1.7 active.
- **Visual review:** four 1280×720 desktop screenshots were captured and inspected — all four monster types in wind-up, Ayla mid spear swing, Gloomroot phase 3 Bloom telegraph, and Warden phase 3 Cataclysm/phase telegraph. Countdown rings, phase rings, boss shadows, monster detail and HUD/landscape layout were visible with no missing textures. The test deliberately stacked hazards for the boss shots; normal single-pattern telegraphs are less dense.

### Not verified

- No real phone, real GPU/WebGL renderer or real touch hardware test was done. All performance numbers are from headless Chromium with the Canvas renderer and mobile viewport emulation.
- Not every animation frame or every screen was manually reviewed. Automated tests executed all boss patterns and all monster state transitions, but natural random boss selection was sampled rather than exhaustively enumerated; the remaining boss patterns were invoked directly through the game's execution methods.
- The Android APK was not rebuilt; only the HTML game was updated.

## Remaining issues / follow-ups

1. **Real-device performance needs one check.** On the headless mobile Canvas stress scene, occasional frames exceeded 50 ms when four Warden attacks were stacked at once. Average frame time stayed near 20 ms, but a mid-range phone and the WebGL build should be checked before release.
2. **Swing ghost has a one-frame trail lag.** The solid worn weapon is exact; the faint ghost can sit up to ~2.5 px behind the hand during a fast lunge while it fades. This is visually minor but could be removed by drawing the trail analytically in `postupdate` instead of with a tween.
3. **Gloomroot is now invulnerable during its phase transition.** This matches the Warden and makes the transition fair, but it is a gameplay change from Stage 16, where a phase-state Gloomroot could still be hit. If the earlier behavior was intentional, remove only the `phase` guard in Stage 17's `hitEnemy` wrapper.
4. **Telegraph density in late phases.** Phase 3 Bloom/Cataclysm patterns already produce many overlapping ground markers; Stage 17 adds only an outer countdown arc and brief phase rings, but if playtesting finds the layered rings noisy, the countdown arc width on bosses can be reduced without touching gameplay.
5. **No repository test harness.** The Stage 17 Playwright harness was temporary and was removed from the source tree after the run; `build/patch.py` and the game source remain clean.
