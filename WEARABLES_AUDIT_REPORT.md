# Aetherfall — Equipment Visual Audit & QA Report (Stage 23)

Date: December 22, 2026
Project: Godot 4.3 port (`godot/`), Android primary target
Scope: every wearable and equippable item — fitting, attachment, facing,
animation, layering, combinations, tests, screenshots, Android build.

> This file replaces the earlier Stage 12.4 wearables audit (December 20, 2026).
> History: before Stage 23, helmets and accessories were drawn as coloured
> circles generated at runtime (`_make_circle_tex`) with fixed offsets. That
> report listed them as "remaining issues: simplified coloured discs, not the
> detailed procedural art of the reference". Stage 23 closes that gap.

---

## 1. Complete equipment inventory

All equippable items come from `godot/data/items.json` (4 slots: weapon,
armor, helmet, accessory). Materials, consumables and quest items are not
equippable. **16 items** in total:

| # | Slot | Item id | Name | Visual asset | Status after Stage 23 |
|---|---|---|---|---|---|
| 1 | weapon | `blade` | Wellkeeper Blade (sword) | baked into hero skin frames (with the baked sword) | OK — follows every frame and facing |
| 2 | weapon | `cinder_edge` | Cinder Edge (sword) | baked into hero skin frames (shared sword art, same as reference) | OK — see "needs custom artwork" |
| 3 | weapon | `gale_spear` | Gale Spear (spear) | held overlay `wp_spear.png` (48x10, grip 16,5) + weaponless hero frames + `poses.json` | OK — in hand in all 168 frames, behind body facing up |
| 4 | weapon | `rootscythe` | Rootscythe (scythe) | held overlay `wp_scythe.png` (52x24, grip 15,18) + weaponless hero frames + `poses.json` | OK — same as spear |
| 5 | armor | `tunic` | Apprentice Tunic | baked hero skin frames per armor (with sword) + weaponless frames | OK |
| 6 | armor | `leather` | Hunter Leathers | baked hero skin frames | OK |
| 7 | armor | `barkmail` | Barkmail | baked hero skin frames | OK |
| 8 | armor | `tidal_mail` | Tidal Mail | baked hero skin frames | OK |
| 9 | helmet | `hood` | Traveler Hood | new baked overlay atlas (per armor) | OK — new detailed art |
| 10 | helmet | `warden_helm` | Warden's Helm | new baked overlay atlas (per armor) | OK — new detailed art |
| 11 | helmet | `circlet` | Dawnglass Circlet | new baked overlay atlas (per armor) | OK — new detailed art |
| 12 | helmet | `ashen_helm` | Ashen Helm | new baked overlay atlas (per armor) | OK — new detailed art |
| 13 | accessory | `pendant` | Hearth Pendant | new baked overlay atlas (per armor) | OK — new detailed art |
| 14 | accessory | `ember_charm` | Ember Charm | new baked overlay atlas (per armor) | OK — new detailed art |
| 15 | accessory | `signet` | Gale Signet | new baked overlay atlas (per armor) — ring on the sword hand | OK — new detailed art |
| 16 | accessory | `tidecharm` | Tide Charm | new baked overlay atlas (per armor) | OK — new detailed art |
| 17 | accessory | `warden_heart` | Warden Heart (legendary, Stage 22) | new **custom-authored** overlay atlas (shared across armors) | OK — new custom art |

(17 rows because `warden_heart` was added in Stage 22; it is one of the 5 accessories.)

### Requested categories that do not exist in this project

The game has no separate shoulder, glove, boot, back or shield slots, and no
emblem system. Adding them would be new equipment content, not a visual fix,
so they were not invented. The four slots above are complete: every item that
can be equipped is listed.

### Problems found in the audit (before Stage 23)

| Area | Problem |
|---|---|
| Helmets | A flat coloured 10 px disc (`_make_circle_tex`) at `(0, -10)`, scale 0.5. It covered Ayla's face, had no design identity, ignored the direction (only ±1 px on left/right) and ignored every animation (head moves in run, attack, dodge, jump, hurt). |
| Accessories | A flat coloured 6 px disc at `(0, +3)`; did not follow the pose; the Gale Signet was not shown on the sword hand, the Tide Charm not at the hip. |
| Death | When Ayla died the old hurt/run animation kept cycling and the overlay update functions were not called (the dead branch returned before `_update_helmet/_update_accessory`), so gear could stay at a stale offset. |
| Missing art | No helmet or accessory sprites existed anywhere (the reference bakes them into its hero frames, the port never ported that part). |
| Weapons | Spear/scythe were already fixed in Stage 22.1 (grip anchored, weaponless frames, behind body facing up). Verified again here. |
| Armor | Baked skins worked; verified all 4 armors × 168 frames (+ 168 weaponless frames each). |

---

## 2. The fix (system-level, not per-item patches)

### 2.1 Baked overlay atlases from the reference art

Helmets and accessories are now drawn with the **reference's own procedural
art** (`helmetArt` / `accessoryArt` inside `window.makeHeroFrame` in
`Aetherfall.html`), converted into overlay atlases:

- `tools/gear_bake.js` runs inside the reference page (Phaser build) and uses
  `window.HERO_ALL` / `window.makeHeroFrame` with the **same pose data** that
  draws Ayla's body.
- For every armor (tunic, leather, barkmail, tidal_mail) and every gear item:
  1. bake the armor's 168 hero frames with no helmet/accessory (base),
  2. bake the same frames with the item worn (full),
  3. the overlay is the set of pixels that change. Soft body edges are
     un-blended so overlay-over-base reproduces the reference pixel; antialias
     fringes ≤ 3/255 are skipped so no coloured fringe leaks onto other armors,
  4. all 168 overlay frames are cropped to one union bounding box and packed
     into one padded 14-column atlas PNG.
- Baking per armor makes the overlay exact for that armor, including parts of
  the armor that cover the gear (e.g. the larger leather shoulder pads).
- Result: 4 armors × 8 reference items = **32 atlas PNGs** in
  `godot/assets/tex/gear/<armor>/<item>.png`; metadata in
  `godot/data/gear.json` (frame size, source offset in the 128x160 hero frame,
  grid layout, frame count 168).
- Fidelity check during baking: composite(overlay, armor base frames) vs
  reference frames with the item worn. Only the skipped antialias-fringe
  pixels differ (measured max deviation ≤ 16/255 on a few hundred edge
  pixels), so the gear is visually identical to the reference art.

### 2.2 Warden Heart (custom art, no reference exists)

`warden_heart` was added in Stage 22 and has no art in the reference.
`tools/gear_bake.js` draws it on transparent 128x160 overlay canvases in the
same style and at the same anchors as the reference pendant, using the pose
data (`ub`, `lean`, `side`, `mir`) for every frame: a dark iron ember-cage
amulet with a molten orange core, bright centre, a small flame crown above the
frame and two ember sparks; front, back and side views. It is stored as
`godot/assets/tex/gear/common/warden_heart.png` and shared by all armors.

### 2.3 Runtime attachment (`Data.gd`, `Player.gd`)

- `Data.hero_frame_key(anim, dir, frame)` gives the canonical frame name
  (`ayla_idle_down_0`, `ayla_down_0`, `ayla_attack_right_3`, ...).
- `Data.gear_meta(armor, item)`, `Data.gear_has(item)`,
  `Data.gear_frame(armor, item, key)` return a cached `AtlasTexture` whose
  region is the frame's cell in the item's atlas for the worn armor
  (`filter_clip = true` so atlas neighbours cannot bleed).
- `Player.gd`: `helmet_node` and `accessory_node` are `Sprite2D` children with
  `centered = false` and scale 0.25 — the same 128x160 frame space as the body
  sprite. Their position is `(ox - 64, oy - 80) * 0.25` (plus `jump_lift`), so
  the cropped overlay lands on the exact source pixel of the hero frame. There
  is **no global weapon/gear offset**.
- `_apply_frame()` now also calls `_update_gear_frames()`, so the overlay
  texture switches with every body frame (walk, run, idle, attack, dodge,
  jump, hurt, death).
- `_update_gear()` (called each step) moves both overlays with `jump_lift`;
  `_update_helmet()` / `_update_accessory()` are kept as aliases.
- `refresh_gear()` calls `_setup_gear_slot()` for helmet and accessory: the
  item's metadata is looked up for the **currently worn armor**, so changing
  armor re-targets the overlay atlas.
- Layering: body 0 < accessory 1 < helmet 2 < held weapon 3 (facing up: weapon
  −1, behind the body and gear). Same order as the reference bake.
- Fallback: an item with no atlas (future data) still shows a small coloured
  marker instead of vanishing.

### 2.4 Death and recovery

- On lethal damage Ayla now falls to the last `hurt` frame of her facing, the
  jump lift is cleared, and `_apply_frame()` + `_update_held_weapon()` +
  `_update_gear()` run immediately.
- While dead, `step()` keeps updating body frame, weapon and gear overlays
  (previously it returned before the overlay update, and a dead player kept
  cycling the walk/run animation).
- After RETRY the new player resumes `idle` with all overlays on the idle
  frame and correct offsets.

### 2.5 Build tooling

- `tools/gear_bake.js` — in-browser baker (loaded into the reference page).
- `tools/gear_upload_server.py` — temporary local helper that receives the
  atlases and metadata from the browser (serves the web export dir, writes
  only under `godot/assets/tex/gear/` and `godot/data/gear.json`).
- `tools/gear_bake.js` also carries the Warden Heart drawing code.
- The atlas PNGs were re-saved with maximum PNG compression (6.4 MB → 4.8 MB)
  and verified pixel-identical.

---

## 3. Art coverage per item (measured by the test suite)

All 168 frames per item and armor (4 facings × 7 actions: walk 8, idle 12,
run 8, attack 4, dodge 4, jump 4, hurt 2). "Empty frames" are frames where the
item is completely hidden behind the body/arm in the reference art (charm or
pendant behind the sword arm); "sparse" = fewer than 20 visible pixels.

| Item | Atlas frame (source px) | Source offset | Visible px / frame | Empty frames | Sparse frames |
|---|---|---|---|---|---|
| Traveler Hood | 104×80 | (12, 4) | 869 – 2239 | 0 | 0 |
| Warden's Helm | 98×84 | (15, 6) | 1004 – 2275 | 0 | 0 |
| Dawnglass Circlet | 92×37 | (18, 26) | 311 – 564 | 0 | 0 |
| Ashen Helm | 108×88 | (10, 0) | 854 – 2502 | 0 | 0 |
| Hearth Pendant | 56×47 | (36, 68) | 39 – 315 | 1 | 0 |
| Ember Charm | 52×47 | (38, 68) | 12 – 324 | 2 | 6 |
| Gale Signet | 90×80 | (19, 48) | 75 – 193 | 0 | 0 |
| Tide Charm | 44×48 | (41, 90) | 142 – 281 | 0 | 0 |
| Warden Heart (custom) | 60×54 | (34, 64) | 322 – 549 | 0 | 0 |

(Frame sizes are for the tunic atlas; leather, barkmail and tidal_mail differ
by 0–2 px in the bounding box where armor covers a piece of gear.)

---

## 4. Automated and visual testing

### 4.1 Automated regression suite (new)

`godot/tests/Stage23GearTests.gd` + `.tscn` (excluded from all exports).
Command: `godot --headless --path godot res://tests/Stage23GearTests.tscn`
Result: **49 checks passed, 0 failed, exit 0.**

Checks:

1. **Inventory** — 4 weapons, 4 armors, 4 helmets, 5 accessories; every item
   has its visual asset; every non-sword weapon kind has a `WEAPON_ART` entry.
2. **Atlas metadata** — 36 entries (9 items × 4 armors): frame size, offset
   inside the 128×160 hero frame, grid, pad, frame count 168, source; every
   atlas texture loads and matches `cols*(fw+pad) × rows*(fh+pad)`; frame keys
   map 1:1 onto hero frame names.
3. **Frame coverage** — reads every atlas image and counts alpha pixels in
   all 168 frames of all 36 atlases: every item draws in every direction and
   action; empty frames only within the reference limit (pendant 1, ember
   charm 2).
4. **Attachment, every frame** — 9 items × 4 armors × 168 frames = **6048
   checks** on the real player: overlay visible, `AtlasTexture` region equals
   the expected frame cell, atlas is the current armor's atlas, node position
   equals the metadata offset, body frame present.
5. **Facing** — each item uses 4 distinct textures for down/up/left/right.
6. **Animation** — each item uses a distinct overlay frame for every frame of
   all 7 actions; the live walk/run loop advances the overlays; after moving
   right the overlay matches the current hero frame.
7. **Layers** — body 0 < accessory 1 < helmet 2, nodes are children of the
   player.
8. **Weapons** — `blade` and `cinder_edge` use baked sword frames, overlay
   hidden, helmet on the same attack frame, helmet above body; `gale_spear`
   and `rootscythe` stay in hand over weaponless frames while helmet and
   accessory keep their frames on all 168 frame/facing pairs, z-order −1 up /
   3 otherwise.
9. **Armor swap** — wearing each armor switches the overlay to that armor's
   atlas; Warden Heart uses the shared `common` atlas.
10. **Jump** — helmet and accessory rise with `jump_lift` (26.8 px measured)
    and return after landing; the spear follows the jump pose and rises by the
    full lift.
11. **Death / recovery** — falls to hurt frame 1 of the facing with helmet,
    accessory and weapon visible and on the right frame; stays frozen with
    gear attached; RETRY restores a live player with gear on the idle frame
    and correct offsets. Non-lethal hurt shows the hurt frame with the helmet
    on the same frame.
12. **Combinations** — 8 full sets (armor + helmet + accessory + weapon)
    rendered on all 168 frames each; switching helmet/accessory mid-play
    updates both overlays immediately.
13. **Fallback** — an item with no atlas shows a coloured marker; normal
    items return to the atlas path.
14. **Timing / memory** — equip+refresh warm cache: < 1 ms; gear swap average
    0.3 ms; two equipped gear atlases ≈ 8.0 MB VRAM vs 13.4 MB for the
    168 hero skin frames (128×160 RGBA; the 2 gear atlases are smaller than
    the body frames they decorate).

### 4.2 Existing suite (regression)

Command: `godot --headless --path godot res://tests/Stage22Tests.tscn`
Result: **265 checks passed, 0 failed, exit 0** (unchanged by Stage 23).

### 4.3 Static / import

- `godot --headless --path godot --import`: exit 0, 0 errors.
- Headless run: 0 script errors.

### 4.4 Visual verification (real Godot build in Chromium/WebGL)

The project was exported to Web and run in Chromium at 1280×720 (a temporary
harness, `GearShot.gd`, froze the running game on chosen equipment, facing,
animation frame and camera zoom; it was removed before the final exports and
the APK contains no harness). Screenshots in `screenshots/`:

| File | Content |
|---|---|
| `stage23_all_items_directions.png` | **All items in 4 facings** with labels: 4 helmets, 5 accessories, 4 weapons, 4 armors, 6 full combinations (23 rows × down/up/left/right) |
| `stage23_sheet_helmets_accessories.png` | Hood, Warden's Helm, Pendant, Ember Charm, Gale Spear, Rootscythe, Warden Heart |
| `stage23_sheet_acc_weapons_armors.png` | Circlet, Ashen Helm, Gale Signet, Tide Charm, Blade, Cinder Edge, Tunic, Leathers |
| `stage23_sheet_armors_combos.png` | Barkmail, Tidal Mail and 6 armor + helmet + accessory + weapon sets |
| `stage23_sheet_animations.png` | Idle, walk, run, attack, dodge, jump, hurt and up-facing attack across 4 sets |
| `stage23_sheet_live.png` | Live game (HUD visible): village, Whisperwood boss, Cinder Caverns boss, DEFEATED overlay |
| `stage23_helmets_1/2`, `stage23_acc_1/2/3`, `stage23_weapons_1/2`, `stage23_armors_1/2`, `stage23_combo_1/2/3`, `stage23_anim_1..4`, `stage23_live_*` | Full-resolution source captures |

What was seen in the captures: hood and helm follow the head in all four
facings and in attack/dodge/jump/hurt frames; the circlet band sits on the
forehead with the gem in front; the signet is on the sword hand in every
facing; pendant/ember charm/warden heart sit on the chest (smaller in back
view); the tide charm hangs at the hip; the spear and scythe stay in the hand
with the weaponless frames; gear is dimmed with Ayla behind the DEFEATED
overlay.

### 4.5 Android build verification

- APK: `godot/build/Aetherfall.apk`, 85,136,439 bytes (81.2 MiB), signed.
- `apksigner verify`: v1, v2, v3 true; 1 signer.
- `aapt dump badging`: `com.aetherfall.game`, 2.0.0, minSdk 21, targetSdk 34,
  native-code `arm64-v8a` `armeabi-v7a`.
- Contents: 33 gear atlas PNGs present; 672 weaponless hero frames present;
  no `GearShot` harness and no `tests/` files.
- SHA-256: `519027bdeb95509b2b900d7bba26f665a34c8dde79c1e73abb47f95de4823cdb`.
- **Architecture change**: `x86_64` was removed from the Android preset
  (Stage 22.1 had added it only for the software emulator). With the new
  atlas assets the APK would have been ~109 MB, above GitHub's 100 MiB file
  limit; arm64-v8a + armeabi-v7a cover all Android phones. Set
  `architectures/x86_64=true` in `godot/export_presets.cfg` for emulator
  builds.

### 4.6 Android performance / device testing — NOT PERFORMED

- No physical Android device is connected in this environment, and the
  software emulator from Stage 22.1 is not available (no `/dev/kvm`, and the
  compiled x86_64 emulator APK support was dropped for size — see 4.5).
- Therefore **frame rate on Android hardware was not measured**. What is
  known: the overlays are two extra `Sprite2D` nodes with `AtlasTexture`
  regions (no runtime pixel work, no per-frame texture creation); texture
  switching is a cached lookup; PNG atlases are compressed losslessly and are
  smaller than the hero skin set. Headless timing: see 4.1 item 14.
- The user should check on a phone: touch play with each helmet/accessory,
  the run/attack/dodge/jump poses, and general frame rate.

---

## 5. Items that still need custom artwork

| Item | What is missing | Current state |
|---|---|---|
| Cinder Edge (`cinder_edge`) | Its own sword design. It uses the same baked sword as the Wellkeeper Blade (this is what the reference game does; the item has `k: sword`). A unique look needs sword frames or a held-sword overlay for sword-kind weapons. | Shared sword art (reference behaviour) |
| Wellkeeper Blade (`blade`) | Independent sword overlay art if the sword should ever leave the baked frames (e.g. for future skins); not needed today. | Baked into hero frames |
| All items | Drawn inventory/shop icons. Every item uses an emoji icon (`ic`) in the bag and shop, exactly like the reference; there are no item sprite icons. | Emoji icons |
| Warden Heart (`warden_heart`) | Final hand-drawn/polished pass. Stage 23 authored its art procedurally in the reference style because no reference art exists; it is complete and animated in all 168 frames, but a dedicated sprite pass could refine it. | Custom procedural art (Stage 23) |
| Helmets / accessories | Nothing required. All 9 items use the reference's original designs for all armors, facings and frames. | Complete |

---

## 6. Files changed / added in Stage 23

Added:
- `godot/assets/tex/gear/common/warden_heart.png`, `godot/assets/tex/gear/<armor>/<item>.png` (32) + `.import`
- `godot/data/gear.json`
- `godot/tests/Stage23GearTests.gd`, `godot/tests/Stage23GearTests.tscn`
- `tools/gear_bake.js`, `tools/gear_upload_server.py`
- `screenshots/stage23_*` (20 captures + 6 sheets, including `stage23_all_items_directions.png`)

Changed:
- `godot/scripts/autoload/Data.gd` — gear data, frame keys, atlas/texture cache
- `godot/scripts/world/Player.gd` — atlas overlays, per-frame gear textures, jump/death/recovery handling, layering
- `godot/export_presets.cfg` — Android `x86_64=false` (size)
- `godot/build/Aetherfall.apk` — rebuilt and signed (85.1 MB)
- `WEARABLES_AUDIT_REPORT.md` — this report
- `FEATURE_PARITY_CHECKLIST.md`

Not changed: gameplay stats, items, quests, areas, dialogue, story, timeline,
controls, HUD, menus, save format.

---

## 7. Known limitations

1. On-device Android rendering and frame rate are unverified (see 4.6).
2. Ayla has four facings (down/up/left/right); diagonal movement uses the
   left/right frames, as in the reference. There are no unique diagonal frames.
3. A few frames hide almost all of the two small charms behind the sword arm
   (Ember Charm 2 frames fully hidden, 6 mostly hidden; Pendant 1 frame fully
   hidden). This is the reference layering, not a missing frame.
4. The overlays are separate sprites drawn above the body (same visual result
   as the reference bake, because the overlay pixels are the reference's own
   composite pixels; parts of the body drawn over gear in the reference are
   simply transparent in the overlay).
5. Equipment visual rules are documented here and enforced by the tests; any
   future helmet/accessory needs an atlas entry in `gear.json` (the bake
   script can produce it) or it falls back to a coloured marker.
