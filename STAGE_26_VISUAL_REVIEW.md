# Aetherfall - Stage 24-26 Rendered Visual Review

Date: 2026-12-23
Build checked: Web release export of the Stage 26 code (`--export-release "Web"`), served
locally and viewed in a 1280x720 desktop browser (16:9, the same logical 640x360 view as the
Android landscape build). The Godot web build renders the same scenes, scripts and textures as
the Android build.

The screenshots are in `screenshots/visual_stage24_26/`.

## What was checked

| Screen | Scenario | Screenshot |
| --- | --- | --- |
| Lumen Hollow (village) | all flags set, Ayla in the square | `village.png` |
| Tobin's Trading Post | interior, Ayla at the foot of the room | `shop.png` |
| Tobin's shop sheet | "Browse Tobin's wares" opened inside the shop | `shop_open.png` |
| The Lantern Rest | interior, Ayla at the foot of the room | `rest.png` |
| Elder Maren's Cottage | interior, Ayla at the foot of the room | `cottage.png` |
| The Veil Gate | gate open, stair door, shrine, camp notes sign | `veilgate.png`, `veilgate_gate.png` |
| The Veil Gate | Orsolo Vane (Veil Magister) and his HUD bar | `veilgate_boss.png` |
| Skyward Temple | hall from the foot, four element sigils, carpet | `temple.png` |
| Skyward Temple | top wall, stair arch, dais, rune ring | `temple_top.png` |
| Skyward Temple | Ayla at the Wellheart Altar with the prompt | `temple_altar.png` |
| Wellheart Altar choice | 4 endings + "Step back" (secret unlocked) | `altar.png` |
| Ending screen | The Rootbound Oath (`ending_earth`) | `ending_earth.png` |
| Ending screen | The Unbound Gale (secret, `ending_wind`) | `ending_wind.png` |
| World map (early) | village, forest, yard discovered; ruins/caves/Veil Gate/Temple locked | `map_early.png` |
| World map (late) | every area discovered and unlocked, player in the temple | `map_late.png` |

A temporary web-only debug hook in `Main.gd` loaded these states from the browser console.
It was removed again; no debug code is in the project.

## What looked wrong and was fixed

1. **Lumen Hollow interiors sat in the top-right corner of the screen.**
   The rooms are 420x300 and the logical view is 640x360. The camera limits pinned the
   room to the left/top corner, so big empty navy areas showed at the left and bottom and
   the exit label sat under the touch buttons.
   Fix (`World.gd`, `load_area`): when an area is smaller than the view, the camera limits
   are set around the area centre, so the room is centred at any aspect ratio.
   `_build_ground` also draws a dark surround behind walled rooms, so the margins read as a
   shadowed frame.
2. **World map: "The Veil Gate" and "Skyward Temple" overlapped each other, Sunken Ruins
   and the labels.** "Lumen Hollow" and "Training Yard" also barely touched.
   Fix (`godot/data/map.json`, `MapView.gd`): Veil Gate and Skyward Temple now form a clear
   column on the right (temple above veil gate, 22 px gap), Sunken Ruins and Cinder Caverns
   moved left, Training Yard moved down. The Skyward Temple label is drawn above its node,
   the Veil Gate label below its node. All labels are readable in `map_early.png` and
   `map_late.png`.
3. **Veil Gate: the "Skyward Temple" stair door label was hidden behind the HUD.**
   The label was placed 30 px above the door at y=40, i.e. at the very top edge under the HP
   bars. Fix (`areas.json`): the door now has `label_y: 78`, so "> Skyward Temple" shows
   below the stair arch (`veilgate_gate.png`).
4. **Wellheart Altar choice showed two ways to leave ("Step back" and "Cancel").**
   Fix (`Menu.gd`, `World.gd`): `choose()` takes an optional `add_cancel` flag; the altar
   passes `false` and keeps only "Step back" (`altar.png`).
5. **Ending text was oversized in the ending screen.**
   Epilogue lines were 14 pt and overflowed the panel quickly. Fix (`Menu.gd`): epilogue
   lines use 12 pt and the timeline line uses 10 pt. All four ending screens still scroll
   for the last paragraph, timeline line and "Continue exploring" button at 1280x720.

## What was NOT changed (seen, judged acceptable)

- On-screen touch buttons (HEAL/USE/SPEC/ATK...) sit over the right side of every scene,
  including the two right-hand element sigils in the temple, some shop/inn furniture and the
  Wellheart Tablet plaque. The buttons are translucent and the objects remain visible. This
  is the existing touch layout for all areas, not new to Stages 24-26.
- The ending screen scrolls for long endings (scrollbar is visible). The button is at the
  end of the text on purpose.
- "Whisperwood" on the map sits under the Whisperwood-Cinder Caverns link line. The text is
  readable; this is the Stage 22 layout and was left alone.

## Checks after the fixes

- Headless suites after the fixes: Stage 22 270/0, Stage 23 51/0, Stage 24 46/0,
  Stage 25 111/0, Stage 26 42/0 (all exit 0).
- World audit (`tools/world_audit.py`): 0 errors, 0 warnings.
- Web export: renders all scenes above without script errors.

## Not covered

- Real Android hardware: rendering, safe areas, touch feel and performance were not checked
  here (no device or emulator). Only a desktop browser at 1280x720 was used.
- Animations and combat in motion (attack, hurt, boss moves, ending FX) were not captured;
  the screenshots are still frames.
