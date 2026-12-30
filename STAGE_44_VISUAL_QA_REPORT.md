# Stage 44 - Visual QA Report

## Scope and method
Reviewed: Ayla's Bag preview (all weapon/equipment combinations), NPC sprites and portraits, all boss/mini-boss visual identities, combat hit feedback, and visual regressions.

Method:
- Automated headless Godot tests (`Stage44Tests`, 49 checks) plus all existing suites and both audit scripts.
- Direct inspection of the new frame atlases and comparison sheets built from the real image files.
- Offline composites of the Bag preview using the real hero frame, real weapon textures and the exact preview geometry from `InventoryView.gd`.
- No live rendered Godot window and no Android device or emulator were available. All "visual" evidence is therefore asset-level or test-level, not an on-device screenshot.

## 1. Inventory preview

Before / after evidence:
- `screenshots/stage44/bag_before_spear.png` - horizontal spear across Ayla's torso, tip pointing far left, butt over her right arm.
- `screenshots/stage44/bag_after_spear.png` - upright spear with its head above her shoulder line, shaft at her left side, butt by her foot, face and torso completely clear.
- `screenshots/stage44/bag_before_scythe.png` - horizontal scythe across her body.
- `screenshots/stage44/bag_after_scythe.png` - upright scythe at her left side, curved blade arcing above and to the left of her head; face and torso clear.

Automated checks:
- Every weapon (blade, cinder_edge, gale_spear, rootscythe) x every armor (tunic, leather, barkmail, tidal_mail): correct body frames, correct `noweapon` frame selection, and safe preview geometry.
- All 512 weapon x armor x helmet x accessory combinations: correct model, non-null helmet/accessory overlay, and the preview invariant holds.
- Spear/scythe preview is upright (|sin(angle)| >= 0.9, no horizontal angle), its bounding box does not intersect Ayla's face or torso-core rectangles, its origin is left of the torso, and the whole box stays inside the card content area.
- Real taps: select armor tile -> action button equips it and the body switches to the leather frames; select spear -> equips and shows spear overlay (live player too); select Rootscythe -> switches; select blade -> overlay removed and sword frames return; selection moves between tiles; close/reopen keeps the same model and preview; empty weapon slot falls back to sword frames safely.
- All tests use the real `Main.tscn`, `Menu`, `InventoryView` and `State`.

## 2. NPC visuals

- Sprite sheet: `screenshots/stage44/npc_sprites.png` (all 9 NPCs, 32x40). They already have distinct colours and silhouettes: Maren (white hair, purple robe), Tobin (brown hat, merchant coat), Pip (blue cat-ear hood, red scarf), Hask (steel helm, blue-grey plate), Sera (indigo hood, book), Ashe (auburn bun, red apron, ember), Bram (white beard, green coat), Fen (teal cap, green clothes), Nia (dark hair, red top).
- Portraits: `bram_tidewatch`, `dockmaster_fen` and `nia` no longer use the shared "traveller" kind. Each now has a dedicated vector design (see report) while keeping the same 340x430 bust space, expression system and palette family as the existing portraits.
- Automated: every NPC id in `NPC_BASE` has a unique `npc_<id>.png` 32x40 texture and a `PortraitArt.CHARS` entry; the title mapping for Bram/Fen/Nia resolves; the draw probe renders every character x every expression; a live Tidewatch load shows Bram, Fen and Nia with their own sprites; dialogue and behaviour data are unchanged.
- Not verified: a live rendered portrait frame (no renderer in the headless test environment); this relies on the draw probe and code review.

## 3. Boss and mini-boss identities

Identity sheet: `screenshots/stage44/boss_identities_idle.png` shows, left to right, Gloomroot, Ashen Warden, Veil Magister and Drowned Bell phases 1-3. Four clearly different subjects:
- Gloomroot: broad tree/root mass with purple fruit and wooden face (`gl_*`, unchanged).
- Ashen Warden: horned armoured knight with ember core (`wd_*`, unchanged).
- Veil Magister: tall hooded robed ghost with pale mask, spiral eye and staff crystal (`vw_*`, new).
- Drowned Bell: bronze/teal bell body with crown loop, hanging rim, kelp, claws and a large glowing core-eye; phases 2 and 3 brighten the core and add orbiting chorus jars/coral accents (`db_*`, new).

Animation sheets:
- `screenshots/stage44/drowned_bell_animations.png`: idle, prep_slam, slam, fan, rain, rush, cataclysm, phase, rec_open, phase 3, def.
- `screenshots/stage44/veil_magister_animations.png`: idle, prep_slam, slam, fan, rain, phase 2, phase 3 idle, phase 3 flare.
- `screenshots/stage44/sentinel_identities_actions.png`: Bramble Sentinel (root golem) and Tidebound Sentinel (shell crab) across idle, move, prep, atk, hurt and def.

Automated checks:
- Each major boss uses its own atlas prefix and every phase/action returns the full frame count from that atlas (4 bosses x 18 actions x 3 moods).
- Phase 1 and phase 3 idle frames differ for every boss.
- Drowned Bell no longer reads any `wd_` texture.
- Live spawned bosses render `db_m1/m2/m3`, `vw_m1/m3`, `gl_m1` and `wd_m1` textures as expected; Drowned Bell keeps scale 1.5 and radius 38.
- Sentinels load `bs_`/`ts_` frames for all seven actions and their attack animation advances to a different frame when advanced by 260 ms.
- Mechanics regression: Drowned Bell still has 620 HP, fire resistance, boss flags and enters phase 2 at 66% HP.

## 4. Combat visual polish

- New directional hit mark verified by test: one hit mark per attack for each of the four elements, placed on the struck enemy at y - 6, sorted at player z + 4, using `fx_slash_thin`, and all four element tints are different.
- After 30 physics frames no hit-mark entries remain.
- Existing Stage 40 layering tests and Stage 27 combat audit still pass, so hit-stop, weak/resist feedback, reactions, slash/impact counts and FX cleanup are unchanged.

## 5. Regression and audits

All suites pass: see the results table in `STAGE_44_VISUAL_POLISH_REPORT.md`. `world_audit.py` and `stage41_audit.py` report 0 errors and 0 warnings. Save version remains 2 and package ID remains `com.aetherfall.game`.

## 6. APK verification

- Size: 95,558,492 bytes (91.13 MB)
- SHA-256: `fbdab2a4f5457c5453e20e8735ee9d03da660f18d7a4def6004770e5f54308e4`
- Package: `com.aetherfall.game`, versionCode 1, versionName 2.0.0.
- Signature: `apksigner verify --print-certs` -> `CN=Android Debug, O=Android, C=US`, cert SHA-256 `73c19526e7446379972375f6597d7ea31d853e690ad1bd76eaf38e78cd9e64de`.
- `aapt dump badging` succeeds; the APK archive contains the new `db_`, `vw_`, `bs_` and `ts_` texture imports.

## 7. Physical testing statement

No physical Android device or emulator was available. Physical installation, launch, touch controls, safe areas, performance, audio, and real-time screen appearance were NOT tested. This report distinguishes automated/asset-level checks from physical verification; physical verification is still outstanding.

## 8. Known remaining visual issues

- No live rendered screenshot of the Bag or dialogue portraits; verified by geometry tests, draw probe and offline composites.
- New boss/sentinel sprites are procedurally generated and flatter than the legacy hand-painted atlases.
- In-world NPC sprites remain the original 32x40 pixel art; portraits for Bram, Fen and Nia are the only NPC portraits redesigned in this pass.
- No changes to save data, package IDs, controls, or UI flow.
