# Aetherfall — HTML-to-Godot Feature Parity Checklist

Reference: `Aetherfall.html` (Phaser 3, Stages 14–20) and `build/*.js`.
Godot target: `godot/` (Godot 4.3, GDScript).

Status legend: DONE = implemented and exercised; PARTIAL = implemented but unexercised or simplified; MISSING = not yet implemented.

## 1. Player (Ayla)
- Movement (8-dir, speed 150): DONE
- Attack combo (cooldown 350, range 50, damage 10): DONE
- Dodge (cost 25 energy, speed 350, 200 ms, cd 450): DONE
- Jump (air control, aerial slam): DONE
- Surge (stun enemies, open boss cores): DONE (Stage 22: `check_surge()` is now called during dodge; was dead code)
- Specials per element (Inferno, Tidal Wave, Stone Guard, Gale Dash): DONE
- Potions (40 HP) and Aether Tonic (full energy): DONE (Stage 22: tonic usable from Bag or `T`)
- Equipment (4 slots, stats): DONE
- Element switch (Q, 1-4, cd 1000): DONE
- Death / retry: DONE (Stage 22: defeated overlay + RETRY button for touch/mouse; `R` still works)
- XP, levels and progression: DONE (Stage 22: XP from kills/quests/finds/seals/bosses; +8 max HP and +4% damage per level; saved; HUD level + XP bar; bag/log readouts)

## 2. Combat
- Elemental weakness/resist (water>fire, fire>wind, wind>earth, earth>water): DONE
- Touch damage and lunge: DONE
- Knockback: DONE
- Burn (fire) and slow (water): DONE
- Surge stun and boss core open: DONE
- Aerial slam: DONE
- Combat feedback (sparks, popups, shake, flash): DONE

## 3. Enemies
- Slime (hop pursuit): DONE
- Spitter (ranged): DONE
- Dasher (feint/orbit): DONE
- Brute (slam): DONE
- Enemy animations (idle/move/run/prep/atk/rec/hurt/def): DONE
- Enemy health bars: DONE (Stage 22: verified on slimes, spitters, dashers, brutes and boss adds in the running build)

## 4. Bosses
- Gloomroot (3 phases, 5 attacks, burrow, core window): DONE (code), PARTIAL (visual polish)
- Ashen Warden (3 phases, 5 attacks, quench, vents, cataclysm): DONE (code), PARTIAL (visual polish)
- Boss HUD (name, HP bar, phase, quench %): DONE (Stage 22: readable name e.g. "Ashen Warden", phase text, quench %)
- Boss telegraphs/warnings: DONE
- Boss arena hazards: DONE

## 5. World
- 5 areas (village, forest, ruins, caves, yard): DONE
- Doors and travel (locked until boss1): DONE
- Map (5 nodes, links): DONE (Stage 22: drawn MapView with links, locked nodes, current-area ring, tap-to-travel)
- Trees, houses, props, deco: DONE
- Paths and ground textures: DONE
- Tint overlays: DONE
- Shrine rest/save: DONE
- Signs and tablets: DONE
- Chests (hidden, locked by element): DONE
- Pickups (glowleaf, tidepearl, emberstone): DONE
- Vines/grotto interaction: DONE
- Seals (element-locked caches): DONE
- Stage 16 hidden finds: DONE
- Stage 18 interactive props: DONE
- Stage 20 entrance cleanup/blossoms: DONE
- Ambient atmosphere (Stage 22): DONE (per-area particles and light pools in all 5 areas)

## 6. NPCs
- 6 NPCs (Maren, Tobin, Pip, Hask, Sera, Ashe): DONE
- NPC dialogue (offer/active/done/after): DONE
- Optional lore topics: DONE
- Stage 18/19/20 reactive dialogue: DONE
- NPC routines (wander to spot, bubble): DONE
- NPC barks: DONE
- Tobin shop: DONE

## 7. Quests
- 6 quests (flicker, glow, secret, trial, pearls, embers): DONE
- Quest goals and progress text: DONE
- Quest accept/defer: DONE
- Quest turn-in and rewards: DONE
- Quest log UI: DONE

## 8. Inventory / Equipment
- Bag (items, equipment, consumables): DONE (Stage 22: equip buttons, Use buttons for potion/tonic, level/XP/stats readout)
- 4 equipment slots: DONE
- Warden Heart reward (Stage 22): DONE (granted + auto-equipped on Ashen Warden kill; old saves migrated)
- Stats calculation: DONE
- Shop (buy): DONE
- Reset buttons (keep backup + hard reset): DONE

## 9. UI / HUD
- HUD (HP, energy, element, gold, kills, level + XP bar): DONE (Stage 22: numbers on HP/energy, level badge, XP bar, HP/energy text)
- LOG/MAP/BAG buttons: DONE
- Touch controls (joystick, buttons, true multitouch): DONE (Stage 21.1; Stage 22: bottom-left/bottom-right anchored, dead/ui input guard, 265-check suite)
- Prompt text: DONE
- Toasts: DONE
- Boss bar and cast label: DONE
- Wave banner (yard): DONE
- Defeated overlay + RETRY (Stage 22): DONE
- Minimap: MISSING (not in HTML either? HTML has map modal only)
- Mobile responsive layout: DONE (Stage 22: anchored HUD/touch buttons/prompt/menu; checked at 16:9, 20:9, 4:3 in headless tests and Web/Chromium)

## 10. Save / Timeline
- Save/load (JSON, disk): DONE
- Migration of old saves: DONE
- Reset (keep backup, hard): DONE
- Timeline choices (well_wish, vane_stance, quest choices): DONE
- Timeline events: DONE
- Affinity and world state: DONE
- Endings (API-only, 4 endings): DONE (API), MISSING (trigger in play, as in HTML)
- Sequel export: DONE (API)

## 11. Audio
- Synthesized SFX: DONE
- Element sounds: DONE
- Boss sounds: DONE

## 12. Mobile
- Landscape orientation: DONE (config)
- Touch controls: DONE
- Android export preset: DONE
- APK build/sign: DONE (Stage 22: rebuilt, 98.3 MB, v1/v2/v3 verified, arm64-v8a/armeabi-v7a/x86_64)
- Real device QA: MISSING (no device in env; APK not installed on hardware)

## 13. Graphics / Polish
- Pixel-art sprites (baked PNG): DONE
- Boss animated frames: DONE
- Environmental effects (blossoms, petals, lamps): DONE (Stage 22: ambient particles and light pools in all 5 areas)
- Lighting/shadows: PARTIAL (basic)
- Weapon attachment/equipment positioning: DONE (Stage 22.1: grip pixel anchored to sprite origin with centered=false; per-weapon grip table; per-frame hand grip from HERO_POSE data for all actions/facings; jump lift; z-order behind body when facing away; weaponless hero frames for spear/scythe across all armors)
- Helmet and accessory art (Stage 23): DONE (9 items: 4 helmets, 5 accessories including the custom Warden Heart; reference art baked into per-armor overlay atlases, 168 frames each, 4 facings x 7 actions; attached per frame, lifted during jumps, kept on the fallen pose and restored after retry; 49-check Stage 23 suite + labelled 4-facing screenshot sheet)
- Cinder Edge unique sword art: MISSING (shares the baked Wellkeeper sword, same as the reference)

## 14. World and map (Stage 24)
- Reference areas (village, forest, ruins, caves, yard) match `Aetherfall.html`; world audit: DONE (`tools/world_audit.py`, 0 errors, 0 warnings)
- Enterable Lumen Hollow buildings: DONE (`tobin_shop`, `lantern_rest`, `maren_cottage` with door textures, walls, floors, counter/inn/hearth props)
- Every door, exit and return spawn: DONE (Stage 24 + Stage 26 live tests walk all 18 doors)
- World map with unlock rules and lock notes: DONE (MapView rewrite; travel gated by `Data.map_unlocked()`)
- Shop sells Potion (25g) and Aether Tonic (20g) like the HTML reference: DONE

## 15. Veil Gate, story and endings (Stage 25)
- Veil Gate region (shrine, camp notes, satchel chest, violet ambience, final encounter): DONE
- Orsolo Vane, the Veil Magister (boss `veilwarden`, 520 HP, `boss3` flag): DONE
- Skyward Temple entrance (stair gate after `boss3`) and interior (Wellheart Altar, Wellheart Tablet, shrine tablet, calm sanctuary): DONE
- Four endings (Earth / Water / Fire main, Wind secret) chosen at the Wellheart Altar from recorded choices and events: DONE
- Secret ending conditions (wind wish, three seals, all quests kept) discoverable through camp notes and the Wellheart Tablet: DONE
- Four independent timelines for Myravel II: Convergence, saved and exported: DONE (`Timeline.begin_timeline`, `timelines()`, `export_for_sequel()`)
- Villagers, signs, notice board and world state react to the ending: DONE

## 16. Audit, polish and QA (Stage 26)
- Emblem switching sigil FX (emblem core flash + ring + glow + popup): DONE
- Touch ELEM button works while the joystick is held; cooldown respected: DONE (tested)
- Menu screens (bag, quest log, map, shop, ending) at 16:9, 21:9, 4:3 and 9:16: DONE (headless layout tests)
- Automated suites: Stage 22 (270), Stage 23 (51), Stage 24 (46), Stage 25 (111), Stage 26 (42) - all passing
- Headless import and runtime smoke: clean
- APK build/sign: DONE (Stage 26: 85,166,549 bytes, v1/v2/v3 verified, arm64-v8a/armeabi-v7a, no tests in APK)

## Summary of remaining work
1. Real device QA on an Android phone: install `godot/build/Aetherfall.apk`, check touch feel, safe areas, performance (main open item).
2. Visual review of Stages 24-26 additions: DONE for the web build at 1280x720 (interiors, Veil Gate, Skyward Temple, ending screen, map - see `STAGE_26_VISUAL_REVIEW.md`; fixes applied there). Still open: review on a real Android phone (hardware rendering, safe areas, touch sizes).
3. Tune first-pass progression numbers (XP curve, +8 HP / +4% damage per level), boss damage and the Veil Magister (520 HP) after play-testing.
4. Cinder Edge keeps the shared Wellkeeper sword art (same as the reference).
5. The HTML reference had no Veil Gate or Skyward Temple areas; those two regions are new Godot content built to the Stage 25 brief.
