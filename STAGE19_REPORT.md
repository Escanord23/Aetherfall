# AETHERFALL — STAGE 19 REPORT
## Timeline Architecture & Choice Foundation

Stage 19 is loaded after Stage 18 as `build/stage19.js` (`window.AetherfallTimeline.version = '1.9'`, `window.AetherfallStage19.version = '1.9'`, `AetherfallFlow.version = '1.9'`, introspection at `AetherfallFlow.state.stage19`). It adds a choice/world-state foundation and a four-ending timeline architecture. No new region, boss, quest, map, NPC, base save field or existing system was replaced. The base story, combat, quests and both bosses are unchanged.

The guiding rule is kept: all four endings are equal, none is canon, and none is shown or chosen yet. Each ending is prepared as the separate beginning of its own timeline.

---

## 1. Summary of the new systems

### 1.1 Persistent choice records (`G.tl`)

All Stage 19 data lives in one new optional save key, `G.tl`, and is written through the existing `commit()` save path. It contains:

- `choices` — one record per meaningful choice. Each record stores `{ v: value, t: time, area: areaId }` plus optional flags (`late`, `was`, `legacy`).
- `events` — one record per significant story event (`{ n: 1, t: time }`).
- `order` — the order in which choices were first recorded (never contains duplicates).
- `timelines` — the four-ending timeline snapshots (empty until an ending begins).
- `activeTimeline`, `ending` — the timeline begun by this save (null until then).
- `started` — marks the store as initialised.

Tracked choices (8):

| Choice id | What it records | Options |
| --- | --- | --- |
| `well_wish` | Wish made on first use of the Aether Well | `lanterns`, `tide`, `ember`, `wind` |
| `vane_stance` | How Ayla answers Maren about facing Orsolo Vane (asked once, after "The First Flicker" is turned in) | `blade`, `words`, `truth`, `unsure` |
| `quest_flicker` | Answer to Maren's call | `accepted` / `deferred` (may upgrade to `accepted` later, marked `late`) |
| `quest_glow` | Answer to Tobin's Glowleaf request | same |
| `quest_secret` | Answer to Pip's hidden grotto | same |
| `quest_trial` | Answer to Hask's Trial | same |
| `quest_pearls` | Answer to Sera's Tide Pearl request | same |
| `quest_embers` | Answer to Ashe's Emberstone request | same |

Tracked events (one entry each):

- `guardian_gloomroot_cleansed`, `guardian_ashenwarden_quelled` (boss defeats).
- `grotto_opened`, `well_blessing`, and the existing "first use" milestones.
- `quest_done_flicker`, `quest_done_glow`, `quest_done_secret`, `quest_done_trial`, `quest_done_pearls`, `quest_done_embers`.
- `seal_solved_rootseal`, `seal_solved_tideseal`, `seal_solved_emberseal` (Stage 18 seals).

Small actions (resting at a shrine, opening normal chests, collecting items, finds, reactions) are deliberately not recorded.

Recording rules:

- An unregistered choice id or invalid option is rejected.
- The first value is final. Only the registered `deferred -> accepted` quest upgrade can change a record, and it keeps `was: 'deferred'` and `late: true` without adding a second entry.
- Events are one-time; repeated triggers return `false` and add nothing.
- `G.tl` is normalised on boot and repaired if corrupt (invalid ids, bad values, duplicate timeline records, wrong types); valid data is kept and stable across reloads.
- `sync()` also derives events and `accepted` quest choices from existing flags/quests for old saves or anything set outside the hooks. It never changes flags, quests, items, gold or counters.

The Aether Well choice is a new small step on first use: a four-option wish card appears before the existing blessing flow, which then runs exactly as before (same blessing, same +15 max HP, same label change, same 10-gold offering on later uses). Maren's Vane question is one optional story beat on a later talk; her normal menu opens after it.

### 1.2 World-state system

`AetherfallTimeline.worldState()` derives a plain, serialisable world state from choices, events, flags and quests:

- `village` — lanterns lit, lantern palette, blossoms, banners, gardens, Well blessed, wish and its accent colour.
- `wells` / `guardians` — status of the Earth, Fire, Water and Wind wells and of Gloomroot / Ashen Warden.
- `grottoOpened`, `quests` (state/choice/late for the six quests), `locations` (rests, seals, finds).
- `characters` — per-NPC record of the related quest, `knowsWish`, `knowsStance` and the agreed reaction lines.
- `affinity` — advisory inclination scores for the four endings, the leading ending(s) and a `tied` flag. It never selects or forces an ending.

Where the world shows it (all on existing maps and characters):

| Effect | Where |
| --- | --- |
| Choice-aware lore line | Every NPC's optional dialogue now appends one line derived from the records: Maren (Vane stance, or the wish), Tobin (late Glowleaf answer or lantern wish), Pip (late secret answer or wind wish), Hask (Vane stance or late Trial), Sera (tide wish or late pearl answer), Ashe (ember wish or late ember answer). Existing base and Stage 18 lines are kept. |
| Maren's Vane question | New one-time story beat after "The First Flicker", recorded as `vane_stance`; her answer and later lore line change with the stance. Hask's lore also comments on the stance. |
| Aether Well appearance | The Well on the village green gets an additive glow and three small motes tinted by the wish colour. |
| Village lanterns | Stage 18's lantern string is retinted to the wish palette (five colours per wish); without a wish it keeps the original Stage 18 colours. |
| Village shrine tablet | Opens with the Stage 18 lines, the rest count and state, plus one new line naming the wish colour and the Vane stance mark. |
| Quest outcomes | Accept and turn-in paths are observed without changing the quest menus, rewards or scripts; `late` answers are acknowledged by the NPC. |

### 1.3 Four-ending architecture

`AetherfallTimeline.endings` holds four equal, internal blueprints. They are data only and no text about them is shown in the game.

| Ending id | Internal title | Well / element | Themes | Cast | Sequel tag |
| --- | --- | --- | --- | --- | --- |
| `ending_earth` | The Rootbound Oath | Earth | stewardship, patience, shelter | Maren, Hask, Tobin, Pip | `rootbound` |
| `ending_water` | The Drowned Promise | Water | memory, mercy, mourning | Sera, Maren | `drowned` |
| `ending_fire` | The Ember Rekindled | Fire | courage, renewal, defiance | Ashe, Hask | `ember` |
| `ending_wind` | The Unbound Gale | Wind | freedom, change, the open road | Pip, Tobin | `unbound` |

Each has its own id, index, title, element, colour, accent, motto, themes, cast, world tone and sequel tag. None carries a canon/official marker.

`beginTimeline(endingId)` creates (or returns) that ending's independent timeline record:

```
{ timelineId, ending, endingTitle, endingIndex, well, element, sequelTag,
  status: 'begun', isBeginning: true, independent: true,
  schema: 'aetherfall-timeline-v1', saveVersion: 19, createdAt,
  choices, choiceOrder, events, worldState, characters, summary, signature }
```

- The snapshot is deep-copied: later choices do not change an existing record, and editing a returned copy does not change the save.
- One record per ending: repeating the call returns the same record. The four records have distinct ids (`tl_01_rootbound`, `tl_02_drowned`, `tl_03_ember`, `tl_04_unbound`).
- The first record begun in a save is stored as `activeTimeline` / `ending` ("the timeline the original adventure created"). Other records stay separate; nothing merges them.
- No in-game trigger calls `beginTimeline` yet, because the endings themselves are not written and must not be revealed. It is available through the public API for Stage 20 and tests.

### 1.4 Future Aetherfall 2 export

`AetherfallTimeline.exportForSequel()` returns a stable, JSON-safe object:

```
{ schema: 'aetherfall-timeline-v1', game: 'Aetherfall', version: '1.9', stage: 19, exportedAt,
  endingReached, activeTimeline, endings: [4 ids], endingsEqual: true,
  timelines: [ …independent records… ],
  choices, choiceOrder, events, worldState }
```

A future game can read which ending was reached, which choices and events were made, which characters and world conditions were affected, and which separate timeline the original adventure created. It does not implement the Convergence and keeps every timeline independent.

### 1.5 Public API

`window.AetherfallTimeline`: `choices`, `endings`, `endingIds`, `wishes`, `stances`, `questIds`, `sealIds`, `getChoice`, `getChoiceRecord`, `getEvent`, `choicesMap`, `eventsMap`, `recordChoice`, `recordEvent`, `sync`, `worldState`, `affinity`, `npcExtraLines`, `beginTimeline`, `timelineFor`, `timelines`, `exportForSequel`, `normalize`.

---

## 2. Files and systems modified

| File | Change |
| --- | --- |
| `build/stage19.js` | New. All Stage 19 systems (records, world state, village/NPC hooks, four-ending architecture, export, API). |
| `build/patch.py` | Reads `build/stage19.js` and injects it after Stage 18. |
| `README.md` | Build layout lists `build/stage19.js`. |
| `Aetherfall.html` | Rebuilt: 23 patches, 8 inline scripts. |

No edits were made to `build/base.html`, `build/upgrade.js` or stages 14–18. Base save key `aetherfall-save-v1` and its base fields are unchanged; Stage 19 adds only `G.tl`, which is omitted by older builds without error.

---

## 3. Testing

Environment: headless Chromium 131 (Playwright 1.49.1), local HTTP server, built `Aetherfall.html`. Desktop 960×540 for logic and gameplay, mobile context 844×390 / DPR 2 / touch for mobile checks. Browser flags `--disable-webgl --disable-webgl2` (Canvas renderer, same as earlier stages).

### 3.1 Automated checks — **59 / 59 passed**, zero console errors, zero page errors

| Group | Checks | Verified |
| --- | --- | --- |
| A. Boot & reveal guard | 4 | Version 1.9, hooks, fresh empty store; no ending chosen; no timeline/ending/Convergence wording visible to the player. |
| B. Recording rules | 7 | Unknown ids and invalid values rejected; repeat choice idempotent; conflicting value rejected; deferred→accepted upgrade allowed with `late`, downgrade rejected, one order entry; events one-time; worldState derived correctly; choices/events persist through reload; normalisation repairs corrupt data and keeps valid data stable. |
| C. Real gameplay journey | 12 | First Well use shows the wish card, records the wish and still grants the blessing; later Well use is the normal 10-gold offering only; accepting Maren's quest records the answer and still activates the quest; real Gloomroot defeat records the guardian event and rewards; turn-in records `quest_done_flicker`; Maren's Vane question appears once, records the stance, changes Maren/Hask lore and does not repeat; Tobin's "Later" then "Accept" upgrades the record with `late`, turn-in works and Tobin acknowledges it; village Well glow, motes and lantern palette follow the wish; village tablet shows wish and stance; grotto chest handler still works and records the event once; Stage 18 forest seal still solves and records its event once; full reload keeps choices, events, order and gold, keeps the extra lore lines, and re-applies the Well glow, lantern tints and tablet line. |
| D. Saves & reset | 7 | Reset game (keep backup) keeps the previous save in `aetherfall-save-v1-backup` (with its choices and 4 timelines), clears gold, bosses, quests, choices, events and timelines in the new game, and accepts fresh choices; legacy save (Stage 16.1-shaped: gold 77, 3 potions, 12 kills, boss1, flicker done, glow active, well blessing, finds, chests, gear) loads with every value unchanged, gets defaults plus legacy-derived records, and is stable on a second load with no duplicates; a save with a corrupt `tl` field is repaired without losing progress. |
| E. Four-ending architecture | 6 | Four distinct endings with their own identity; `beginTimeline` creates four independent, frozen snapshots preserving choices, events, characters and world state; duplicate request returns the same record; later choices do not alter snapshots and returned copies are isolated; `exportForSequel` is complete and JSON-safe; affinity scores all four endings and never forces one. |
| F. Regression | 14 | All five areas boot with Stage 18 prompt counts unchanged (village 5, forest 6, ruins 7, caves 6, yard 5) and no ending wording in prompts; Gloomroot and Ashen Warden (440 HP) still spawn; normal enemy combat plus Gloomroot and Ashen Warden defeats still pay rewards and record events; village↔forest doors still work; inventory opens and the reset button is present. |
| G. Mobile | 5 | Landscape, touch detection, 844×390 layout; touch tap chooses the Well wish; touch tap on the on-screen USE button opens the nearby garden prompt; frame timing in all five areas; no errors. |

### 3.2 Mobile performance (844×390, DPR 2, Canvas, 149 frames per area)

| Area | Avg frame | p95 | Max | Frames > 50 ms |
| --- | --- | --- | --- | --- |
| Lumen Hollow | 16.78 ms | 16.8 ms | 33.4 ms | 0 |
| Whisperwood | 16.67 ms | 16.8 ms | 16.8 ms | 0 |
| Sunken Ruins | 17.11 ms | 16.8 ms | 33.4 ms | 0 |
| Cinder Caverns | 17.22 ms | 16.8 ms | 33.4 ms | 0 |
| Training Yard | 16.89 ms | 16.7 ms | 33.3 ms | 0 |

### 3.3 Visual review

One village screenshot was taken after the full journey (tide wish, Vane stance, both quests, grotto, seal) and reviewed: the Aether Well shows its blue glow and motes on the green, the village scene, HUD, prompts and NPCs render normally, and no new art is misplaced. The temporary test files and screenshot were removed after review.

### 3.4 Bugs found and fixed during this stage

1. **Quest-response hook matched the NPC key instead of the quest id.** The first version looked up `SCRIPT` by NPC key, so it silently found no quest choice definition and recorded nothing on the Accept/Later card. It now uses `SCRIPT[...].q`. The later "legacy" sync had masked this by filling in `accepted` records after the fact, which the tests caught through the missing `deferred` → `late` path.
2. **`worldState().grottoOpened` ignored an event-only record.** It now reflects either the grotto flag or the `grotto_opened` event, so API-level events also show in world state.
3. **`questDone` was not in scope** in Stage 19's first draft (it is private to Stage 18). A local helper was added.

---

## 4. Save compatibility confirmation

- **Existing saves are preserved.** The Stage 16.1-shaped legacy save kept gold (77), items, kills, flags, quests, inventory, equipment, opened chests and discovered areas exactly. A corrupt `tl` field was repaired without touching that progress.
- **Older saves load without errors** and receive backward-compatible defaults: an empty `G.tl` is created, and events / accepted quest choices already implied by their progress are derived with `legacy: true`. No wish or Vane stance is invented for them.
- **No base save field was added or renamed.** `G.tl` is the only new top-level key, and older builds simply ignore it.
- **Records cannot duplicate or conflict.** Choices keep one value (only the quest `deferred -> accepted` upgrade is allowed), the order list never repeats an id, events are one-time, and duplicate timeline requests return the existing record. A second load of a legacy save produced no new entries.
- **Reset and new game still work.** "Reset game (keep backup)" still saves a backup of the previous progress, clears the active save, reloads into a clean game with no choices/events/timelines, and the new game records fresh choices normally. The inventory "Reset progress" button remains reachable.
- **Existing gameplay is intact.** All five maps, doors, six quests, combat, both bosses, Stage 18 prompts, markers, seals, finds and the Stage 18 mood were exercised in the suite; the village↔forest doors, both boss defeats, normal kills, quest accept/turn-in and inventory all still work.

---

## 5. Tests that could not be completed / notes

- **No real phone or WebGL test.** Mobile checks used headless Chromium with the Canvas renderer at 844×390, DPR 2 and touch emulation. The APK was not rebuilt, so `Aetherfall.apk` still contains the old build; `Aetherfall.html` now contains Stage 19.
- **The four endings themselves are not playable yet** (by design). `beginTimeline`, `timelineFor`, `affinity` and `exportForSequel` were tested through the public API only; no in-game ending trigger exists and no ending UI is shown.
- **No in-game screen displays choice records or timelines** (by design, to avoid revealing the four timelines early). The world reflects choices through dialogue, the Well, lanterns and the tablet.
- **The wish and Vane stance are one-time choices.** A quest answered "Later" can only change to `accepted`; a wish or stance cannot be changed after it is made.
- **Physical save-data fallback:** if localStorage is unavailable, the game still runs with in-memory state as before, and choices simply do not persist.
