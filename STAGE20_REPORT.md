# Aetherfall — Stage 20: World Consequences & Immersion

Build: `Aetherfall.html` (single-file Phaser build, `AetherfallFlow.version = '2.0'`).
Stage 20 is additive: `build/stage20.js` is loaded after Stage 19 by `build/patch.py` (`patches applied: 23 chars: 706338 inline scripts: 9`).

## 1. What was added

### 1.1 NPC world reactions (`AetherfallStage20`, `s20After`, `s20LoreLine`, state barks)
- **Quest epilogues**: after the Ashen Warden falls (`boss2`), `UI.say` swaps stale quest epilogue lines for updated ones:
  - Maren: "The forest is calm, the forge is warm…" / "Whatever comes next, you will not face it as an apprentice."
  - Tobin: "Bright as noon, thanks to you!" / "…a second stall by the ruins."
  - Pip: "Tell me every detail someday!" / "…you settled the Ashen Warden too!"
  - Hask: "You swing like a Wellkeeper." / "I rang the yard bell when word came from the caverns…"
  - Sera: "The gate still hums. One day, Ayla." / "…the water has not been this still. I am writing all of it down."
  - Ashe: "The forge roars warm again…"
  - Before `boss2`, every base epilogue is unchanged (Maren still says "still dim… a later chapter").
- **Lore (talk topics)**: one extra progress-aware line per NPC (never added twice, never longer than base + 3 including Stage 18/19 lines):
  - Maren: both guardians → "Gloomroot, then the Ashen Warden…"; all 6 quests done → "You have done a kindness for every soul in the Hollow…" (replaces the previous milestone line).
  - Tobin: both guardians → "Two wells quiet and the roads safe!"; Pip: both guardians → "I drew a map of everywhere you have been!"; Hask: both guardians + Trial done → "I rang the yard bell…", otherwise both guardians → "Two guardians down…"; Sera: Tide Pearls + Warden → "…the water has not been this still…"; Ashe: Emberstones + Warden → "…mend the old bell chain…" (Emberstones only → "The coals catch faster now…").
  - Base lines, Stage 18 lines and Stage 19 choice lines are preserved; duplicates are checked by normalised text.
- **State barks** (`P.npcSay`): Tobin, Pip and Maren swap base barks for fresh lines at the matching milestone; all other barks (Stage 18 included) are unchanged.

### 1.2 Village evolution (Lumen Hollow)
- Hearth smoke from 3 chimneys once oil is restored or the Warden is down (chance higher after the Warden).
- Warm porch light on the 3 cottages after the Glowleaf quest (stronger after the Warden).
- 6 Well-green flowers and 3 pond lilies after the Gloomroot falls; 5 lantern reflections on the pond after the Warden.
- Festival garland: rope plus 9 pennants between the two central lamps after both guardians.
- 3 thank-offering flowers at the shrine after all 6 quests.

### 1.3 Other locations react to progress
- **Whisperwood**: 6 clearing flowers, green halo and petal motes around the old Gloomroot spot after `boss1`.
- **Sunken Ruins**: reading lamp + light after Tide Pearls; 6 tide lilies on the two pools after `boss2`.
- **Caves**: forge flame/glow and ember motes near Ashe after Emberstones; warm halo at the sealed arch after `boss2`.
- **Training Yard**: 2 gold pennant standards at the arena entrance after Hask's Trial, 2 crimson ones after `boss2`. They stand below the top HUD row, flanking the central path, so they are visible in the normal 960x540 view.

### 1.4 Progress-aware signs (`P.interact`, `s20SignLines`)
- Notice Board: `boss2` + glow → "WELLS QUIET…" + "oil restored"; `boss1` → "EAST ROAD OPEN…" + current oil state.
- Old Waystone: after `boss1`/`boss2` → "both ways are open… old roots rest…".
- Sealed Gate: keeps the base gate text and adds notes after Tide Pearls / the Warden.
- Cold Forge: changes for Emberstones only, Warden only, or both; "no flame burns" never remains when the forge is lit.
- Base `poi.lines` arrays are not overwritten; signs are rebuilt on every interaction.

### 1.5 Entrance cleanup (`clearEntrances`)
- Random `treeL` trees are removed from doorways, village paths, cottage fronts, the Well green, the pond bank, the shrine square and the yard pennant spots. Count is exposed as `scene.s20TreesCleared`.
- New textures: `s20_bloom`, `s20_bunting`, `s20_lily`, `s20_flame`, `s20_lamp`.

### 1.6 Introspection
`AetherfallFlow.state.stage20` → `{ area, key, treesCleared, counters:{smoke,forestMotes,embers}, village?, forest?, ruins?, caves?, yard?, timelineIntact }`.
`window.AetherfallStage20 = { version:'2.0', signs, describe, signLines, loreLine, afterLines, areaKey, features }`.

## 2. Timeline / ending constraints
- No new save key, POI, region, boss, quest, ending trigger or Convergence code. Stage 20 state is derived only from existing flags, quests and `G.tl`.
- `ending_earth`, `ending_water`, `ending_fire`, `ending_wind` and `AetherfallTimeline.exportForSequel()` are untouched; nothing in Stage 20 calls `beginTimeline`.
- No timeline/ending/Convergence wording appears in dialogue, lore, signs, barks or on-screen UI.

## 3. Files
- NEW `build/stage20.js` — Stage 20 implementation.
- `build/patch.py` — loads Stage 20 after Stage 19.
- `README.md` — Stage 20 line added.
- `Aetherfall.html` — rebuilt.
- NEW `STAGE20_REPORT.md` — this report.
- Unchanged for this stage: `build/stage18.js`, `build/stage19.js`, `build/base.html`, `build/upgrade.js`, `build/stage14–17.js`.

## 4. Automated tests (executed)
Temporary Playwright suite (`build/s20test.tmp.js`, removed after the run) against `http://127.0.0.1:3010/Aetherfall.html`, headless Chromium with `--disable-webgl --disable-webgl2`, desktop 960x540 and mobile 844x390 (touch, DPR 2).

**Result: 55 / 55 checks passed; 0 console errors and 0 page errors in all 6 browser contexts.**

| Group | Checks | What was verified |
|---|---|---|
| Fresh save | 8 | Version 2.0, hooks, `stage20.key='0000'`, no new save key, 4 blueprint ids, base lore line counts, no Stage 20 epilogue or lore lines, base barks, Notice Board base text, Maren base epilogue before the Warden, Stage 19 Vane question/choice/stance line, no ending wording, no errors |
| Full progress | 19 | Base + Stage 18 + Stage 19 + Stage 20 lore lines for all 6 NPCs without duplicates; no reveal wording; real UI quest epilogues (Maren, Tobin, Pip, Hask, Sera, Ashe); state barks; Notice Board, Old Waystone, Sealed Gate, Cold Forge signs and Cold Forge variants; full village/forest/ruins/caves state; timeline still empty before `beginTimeline`, 4 independent frozen blueprints, `exportForSequel()` schema/stage/endings/`endingsEqual`, nothing shown on screen; reset (keep backup) keeps old save and clears choices/timelines/Stage 20 state |
| Live evolution | 17 | Fresh village has no Stage 20 objects/smoke; live steps (oil → flowers/pond → garland/glints → shrine); lore milestones appear and swap at the right time; smoke timer not duplicated across 3 restarts; 5 village restarts with 0 trees in door/path/house/well/pond/shrine rects; forest, ruins, caves, yard change live; all `s20_*` images in bounds; no `s20*` prompts; Stage 18 prompt counts unchanged (5/6/7/6/5) |
| Regression | 10 | Quest accept with Accept/Later and choice record; Gloomroot kill, reward, event; flicker turn-in, quest event, Maren Vane question; east/west doors; all 5 areas load; both bosses spawn (Gloomroot; Ashen Warden 440 HP); Warden kill with water, reward, event; inventory opens with reset button |
| Old saves | 6 | Legacy save fields all preserved; safe Stage 19 defaults; Stage 20 world state from old progress (`key '1000'`); old-save signs; reload stable with no duplicate records or new keys; corrupt `tl:'garbage'` repaired without losing progress |
| Mobile | 5 | Touch layout (844x390, not rotated, USE button present); tap selects Aether Well wish; tap USE opens Vegetable Garden prompt; frame timing with full progress in all 5 areas; no errors |

### Mobile frame timing (full Stage 20 progress, 844x390, 149 frames per area)

| Area | avg (ms) | p95 (ms) | max (ms) | frames > 50 ms | frames > 120 ms |
|---|---|---|---|---|---|
| Village | 16.67 | 16.7 | 16.8 | 0 | 0 |
| Forest | 16.67 | 16.7 | 16.8 | 0 | 0 |
| Ruins | 16.67 | 16.8 | 16.8 | 0 | 0 |
| Caves | 16.67 | 16.7 | 16.8 | 0 | 0 |
| Yard | 16.67 | 16.8 | 16.8 | 0 | 0 |

Thresholds: avg ≤ 27 ms, p95 ≤ 45 ms, 0 frames > 120 ms.

### Screenshots reviewed
Village (full progress), Whisperwood, Sunken Ruins, Caves, Training Yard (top area from two camera positions). Found and fixed during QA: the yard pennants originally hung on the top fence (over the village door gap, and behind the HUD on the 960x540 view). They now stand at the arena entrance flanking the path; the final screenshot shows four pennants fully visible. No other visual or placement problems were seen. The tree/entrance audit passed on 5 random village restarts and on every area in the regression run.

## 5. Known issues and limits
- **Renderer colours not visually confirmed**: tests and screenshots use headless Chromium with WebGL disabled (Canvas renderer), where Phaser `setTint` is ignored. The pennants/garland/flags appear white in screenshots; their gold/crimson/palette tints use the same mechanism as Stage 18 banners and were not seen in a WebGL browser.
- **No real device test**: mobile checks use emulated touch and viewport only. No real phone, and no APK/Godot rebuild was made (Phaser build is the reference).
- **Endings**: still API-only (`beginTimeline`/`exportForSequel`); not triggered or shown in play, as before.
- **Old-save behaviour**: a legacy save gets Stage 20 visuals from its existing flags/quests only; no Stage 19 choices are invented for it.
- **Random decor**: entrance cleanup removes random trees on scene build; other random decor (tufts/flowers) is unchanged.
- **Not committed**: Stage 19 and Stage 20 changes are left uncommitted in the worktree (no commit/push was requested).
