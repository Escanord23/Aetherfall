/* =====================================================================================
   AETHERFALL - STAGE 19: TIMELINE ARCHITECTURE & CHOICE FOUNDATION
   Loaded after Stage 18. It adds three things and replaces nothing:
     1. Persistent, deduplicated records of meaningful player choices and story events.
     2. A derived world state that changes NPC dialogue, the Aether Well, village lanterns
        and the village shrine tablet according to those records.
     3. A four-ending timeline architecture (four equal, independent timeline blueprints)
        and a stable export for a future Aetherfall 2.
   No new region, boss, quest, map or base save field is added. New progress lives in
   G.tl (with backward-compatible defaults). No ending is selected, forced or shown yet.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallStage19) return; window.__aetherfallStage19 = true;
  const P = Game.prototype, ADD = Phaser.BlendModes.ADD;
  const questDone = id => !!(G.quests && G.quests[id] && G.quests[id].s === 'done');

  /* =====================================================================================
     1. DEFINITIONS: choices, wishes, stances, events, endings
     ===================================================================================== */
  const QUEST_IDS = ['flicker', 'glow', 'secret', 'trial', 'pearls', 'embers'];
  const SEAL_IDS = ['rootseal', 'tideseal', 'emberseal'];
  const FIXED_EVENTS = ['grotto_opened', 'well_blessing', 'guardian_gloomroot_cleansed', 'guardian_ashenwarden_quelled'];

  // Wishes offered at the Aether Well (the first use of the well). Pure story choices.
  const WISHES = {
    lanterns: { label: 'For the lanterns of Lumen Hollow', accent: 0xffd27a, tablet: 'gold', palette: [0xffd27a, 0xffe6a8, 0xffc46a, 0xfff0c0, 0xffd27a],
      reply: 'The water brightens gold, like a window lit at dusk. Somewhere in the Hollow, a lantern catches without a hand to touch it.' },
    tide: { label: 'For the lost and the remembered', accent: 0x6fc8ff, tablet: 'blue', palette: [0x9fe8ff, 0x6fc8ff, 0xbfe8ff, 0x8fd0ff, 0xdff8ff],
      reply: 'The water stills to a mirror. For a breath you see a drowned street, and faces that are not afraid.' },
    ember: { label: 'For the courage to begin again', accent: 0xff9a5a, tablet: 'amber', palette: [0xffb37a, 0xff9a5a, 0xffd27a, 0xffc46a, 0xffe6a8],
      reply: 'Warm light climbs the well stones. The old bucket rope smells of a forge, and your hands feel steady.' },
    wind: { label: 'For the road that opens ahead', accent: 0xa8f0c0, tablet: 'green', palette: [0xa8f0c0, 0xc8ffd8, 0x9fe8ff, 0xd8ffe6, 0xbff0d0],
      reply: 'The bucket swings though no wind blows. A green scent of far places drifts up from the dark water.' }
  };
  const S18_LANTERN_PALETTE = [0xffd27a, 0xffb37a, 0xffe6a8, 0x9fe8ff, 0xffd27a];

  // Stances toward Orsolo Vane, asked by Elder Maren after "The First Flicker" is turned in.
  const STANCES = {
    blade: { label: 'I will meet him steel to steel.', short: 'steel',
      reply: 'Maren nods slowly. "Steel is honest. Make sure it is not the only thing you carry into that hall."',
      maren: 'You mean to meet Orsolo blade to blade. Steel is honest. Make sure it is not the only thing you carry into his hall.' },
    words: { label: 'I will try to reach the father before the magister.', short: 'words first',
      reply: 'Maren\'s eyes soften. "His grief is real, Ayla. If anyone can speak past it, it may be you."',
      maren: 'You mean to reach the father before the magister. His grief is real. If anyone can speak past it, it may be you.' },
    truth: { label: 'I will show him what the Wells truly hold.', short: 'the truth',
      reply: 'Maren lowers her voice. "Truth is a heavy lantern. Carry it low, so it lights the road and not just your own face."',
      maren: 'You mean to show him what the Wells truly hold. Truth is a heavy lantern. Carry it low, so it lights the road.' },
    unsure: { label: 'I do not know yet. I will decide when I see him.', short: 'not yet decided',
      reply: '"That is the most honest answer I have heard from a Wellkeeper in years," Maren says. "Some doors are answered only when you stand before them."',
      maren: 'You told me you do not know yet what you will hold to when you face him. That was honest. Some doors answer only when you stand before them.' }
  };

  const MarenWishLine = {
    lanterns: 'You wished for the lanterns of the Hollow. The Well remembers small, kind wishes. So do I.',
    tide: 'You wished for the lost to be remembered. That is not a small thing to ask of the Well.',
    ember: 'You wished for the courage to begin again. The Well gives that to those who ask plainly.',
    wind: 'You wished for the open road. Keep your feet on it, Ayla, even when the path turns.'
  };

  const questChoice = (q, label) => ({ cat: 'npc', label: label, quest: q, options: ['accepted', 'deferred'], upgrade: ['deferred', 'accepted'] });
  const CHOICE_DEFS = {
    well_wish: { cat: 'ancient', label: 'Wish made at the Aether Well', area: 'village', options: ['lanterns', 'tide', 'ember', 'wind'] },
    vane_stance: { cat: 'story', label: 'Stance toward Orsolo Vane', area: 'village', options: ['blade', 'words', 'truth', 'unsure'] },
    quest_flicker: questChoice('flicker', 'Answer to Elder Maren\'s call'),
    quest_glow: questChoice('glow', 'Answer to Tobin\'s Glowleaf request'),
    quest_secret: questChoice('secret', 'Answer to Pip\'s hidden grotto'),
    quest_trial: questChoice('trial', 'Answer to Warden Hask\'s Trial'),
    quest_pearls: questChoice('pearls', 'Answer to Sera\'s Tide Pearl request'),
    quest_embers: questChoice('embers', 'Answer to Ashe\'s Emberstone request')
  };

  // Four equal endings. None is canon. They are data only and are never shown in the UI yet.
  const ENDINGS = {
    ending_earth: { id: 'ending_earth', index: 1, title: 'The Rootbound Oath', well: 'earth', element: 'earth', accent: 0x9fd07a, color: '#a8e06a',
      motto: 'What is tended endures.', themes: ['stewardship', 'patience', 'shelter'], cast: ['maren', 'hask', 'tobin', 'pip'],
      worldTone: 'lanterns steady, gardens heavy with harvest, the forest quiet', sequelTag: 'rootbound' },
    ending_water: { id: 'ending_water', index: 2, title: 'The Drowned Promise', well: 'water', element: 'water', accent: 0x6fc8ff, color: '#8fe0ff',
      motto: 'What is remembered is not lost.', themes: ['memory', 'mercy', 'mourning'], cast: ['sera', 'maren'],
      worldTone: 'ruins pools still and clear, rain on the old gate, a name spoken at last', sequelTag: 'drowned' },
    ending_fire: { id: 'ending_fire', index: 3, title: 'The Ember Rekindled', well: 'fire', element: 'fire', accent: 0xff9a5a, color: '#ffb36a',
      motto: 'What burns bravely begins again.', themes: ['courage', 'renewal', 'defiance'], cast: ['ashe', 'hask'],
      worldTone: 'forge warm, yard banners bright, sparks carried on the wind', sequelTag: 'ember' },
    ending_wind: { id: 'ending_wind', index: 4, title: 'The Unbound Gale', well: 'wind', element: 'wind', accent: 0xa8f0c0, color: '#a8f0c0',
      motto: 'What is free cannot be chained.', themes: ['freedom', 'change', 'the open road'], cast: ['pip', 'tobin'],
      worldTone: 'lanterns in many colours, petals on the road east, shutters open', sequelTag: 'unbound' }
  };
  const ENDING_IDS = ['ending_earth', 'ending_water', 'ending_fire', 'ending_wind'];

  // Advisory inclination only. Every ending stays valid whatever the score says.
  const AFFINITY = {
    well_wish: { lanterns: 'ending_earth', tide: 'ending_water', ember: 'ending_fire', wind: 'ending_wind' },
    vane_stance: { blade: 'ending_fire', words: 'ending_water', truth: 'ending_earth', unsure: 'ending_wind' },
    quest_glow: { accepted: 'ending_earth' },
    quest_secret: { accepted: 'ending_wind' },
    quest_trial: { accepted: 'ending_fire' },
    quest_pearls: { accepted: 'ending_water' },
    quest_embers: { accepted: 'ending_fire' },
    quest_flicker: { accepted: 'ending_earth' }
  };
  const EVENT_AFFINITY = {
    guardian_gloomroot_cleansed: 'ending_earth', guardian_ashenwarden_quelled: 'ending_fire',
    grotto_opened: 'ending_wind', seal_solved_rootseal: 'ending_earth', seal_solved_tideseal: 'ending_water', seal_solved_emberseal: 'ending_fire',
    quest_done_flicker: 'ending_earth', quest_done_glow: 'ending_earth', quest_done_secret: 'ending_wind',
    quest_done_trial: 'ending_fire', quest_done_pearls: 'ending_water', quest_done_embers: 'ending_fire'
  };

  /* =====================================================================================
     2. STORE: normalization, backward-compatible defaults, de-duplicated recording
     ===================================================================================== */
  function freshTl() { return { v: 1, started: false, choices: {}, events: {}, order: [], timelines: [], activeTimeline: null, ending: null }; }
  function isObj(o) { return !!o && typeof o === 'object' && !Array.isArray(o); }
  function knownEvent(id) {
    if (typeof id !== 'string') return false;
    if (FIXED_EVENTS.indexOf(id) >= 0) return true;
    if (id.indexOf('quest_done_') === 0 && QUEST_IDS.indexOf(id.slice(11)) >= 0) return true;
    if (id.indexOf('seal_solved_') === 0 && SEAL_IDS.indexOf(id.slice(12)) >= 0) return true;
    return false;
  }
  function normChoiceEntry(id, e) {
    const def = CHOICE_DEFS[id]; if (!def) return null;
    let v, meta = {};
    if (typeof e === 'string') v = e;
    else if (isObj(e)) { v = e.v; meta = e; } else return null;
    if (def.options.indexOf(v) < 0) return null;
    const out = { v: v, t: (meta.t && isFinite(+meta.t)) ? +meta.t : 0, area: (typeof meta.area === 'string') ? meta.area : null };
    if (meta.late) out.late = true;
    if (meta.legacy) out.legacy = true;
    if (meta.was && def.upgrade && meta.was === def.upgrade[0] && v === def.upgrade[1]) out.was = meta.was;
    return out;
  }
  function normalizeTl(raw) {
    const out = freshTl(); let changed = false;
    if (!isObj(raw)) return { tl: out, changed: true };
    const rch = raw.choices;
    if (rch !== undefined && !isObj(rch)) changed = true;
    if (isObj(rch)) {
      Object.keys(rch).forEach(id => {
        const e = normChoiceEntry(id, rch[id]);
        if (!e) { changed = true; return; }
        if (typeof rch[id] !== 'object' || rch[id].v !== e.v) changed = true;
        out.choices[id] = e;
      });
    }
    const ordIn = Array.isArray(raw.order) ? raw.order : [];
    if (!Array.isArray(raw.order) && raw.order !== undefined) changed = true;
    ordIn.forEach(id => { if (out.choices[id] && out.order.indexOf(id) < 0) out.order.push(id); });
    Object.keys(out.choices).forEach(id => { if (out.order.indexOf(id) < 0) out.order.push(id); });
    if (ordIn.length !== out.order.length) changed = true;
    const rev = raw.events;
    if (rev !== undefined && !isObj(rev)) changed = true;
    if (isObj(rev)) {
      Object.keys(rev).forEach(id => {
        const e = rev[id]; const n = isObj(e) ? (isFinite(+e.n) ? +e.n : 0) : (e ? 1 : 0);
        if (!knownEvent(id) || n <= 0) { changed = true; return; }
        out.events[id] = { n: 1, t: (isObj(e) && e.t && isFinite(+e.t)) ? +e.t : 0 };
        if (isObj(e) && e.legacy) out.events[id].legacy = true;
      });
    }
    const rt = raw.timelines;
    if (rt !== undefined && !Array.isArray(rt)) changed = true;
    if (Array.isArray(rt)) {
      rt.forEach(r => {
        if (!isObj(r) || !ENDINGS[r.ending] || typeof r.timelineId !== 'string') { changed = true; return; }
        if (out.timelines.some(x => x.timelineId === r.timelineId || x.ending === r.ending)) { changed = true; return; }
        out.timelines.push(JSON.parse(JSON.stringify(r)));
      });
    }
    if (typeof raw.activeTimeline === 'string' && out.timelines.some(r => r.timelineId === raw.activeTimeline)) {
      out.activeTimeline = raw.activeTimeline;
      const ar = out.timelines.find(r => r.timelineId === raw.activeTimeline); out.ending = ar ? ar.ending : null;
    } else {
      if (raw.activeTimeline) changed = true;
      if (out.timelines.length) { out.activeTimeline = out.timelines[0].timelineId; out.ending = out.timelines[0].ending; changed = true; }
      else if (raw.ending) changed = true;
    }
    out.started = !!raw.started;
    if (raw.started === undefined) changed = true;
    if (raw.v !== 1) changed = true;
    return { tl: out, changed: changed };
  }
  function store() {
    const tl = G.tl;
    if (!isObj(tl) || tl.v !== 1 || !isObj(tl.choices) || !isObj(tl.events) || !Array.isArray(tl.order) || !Array.isArray(tl.timelines)) {
      G.tl = normalizeTl(tl).tl;
    }
    return G.tl;
  }
  // boot: create or repair the timeline store without touching existing progress
  (function boot() {
    const norm = normalizeTl(G.tl); G.tl = norm.tl;
    if (norm.changed) { try { commit(); } catch (e) {} }
  })();

  function getChoice(id) { const c = store().choices[id]; return c ? c.v : null; }
  function getChoiceRecord(id) { const c = store().choices[id]; return c ? Object.assign({}, c) : null; }
  function getEvent(id) { const e = store().events[id]; return e ? Object.assign({}, e) : null; }

  // Record one meaningful choice. First committed value wins. Only the registered
  // deferred -> accepted upgrade may change a record, and it never duplicates the entry.
  function recordChoice(id, value, opts) {
    if (!CHOICE_DEFS[id] || CHOICE_DEFS[id].options.indexOf(value) < 0) return false;
    const tl = store(), ex = tl.choices[id], def = CHOICE_DEFS[id];
    const area = (opts && typeof opts.area === 'string') ? opts.area : (G.area || 'village');
    if (ex) {
      if (ex.v === value) return true; // idempotent, no duplicate record
      if (def.upgrade && ex.v === def.upgrade[0] && value === def.upgrade[1]) {
        ex.v = value; ex.was = def.upgrade[0]; ex.late = true; ex.t = Date.now(); ex.area = area;
        commit(); return true;
      }
      return false; // conflicting value rejected
    }
    tl.choices[id] = { v: value, t: Date.now(), area: area };
    if (tl.order.indexOf(id) < 0) tl.order.push(id);
    commit();
    return true;
  }

  // Record one significant event. One entry per event id; repeats are ignored.
  function recordEvent(id, opts) {
    if (!knownEvent(id)) return false;
    const tl = store();
    if (tl.events[id]) return false;
    tl.events[id] = { n: 1, t: Date.now() };
    if (opts && opts.legacy) tl.events[id].legacy = true;
    commit();
    return true;
  }

  // Pull already-existing progress (old saves, or anything set outside the hooks) into the
  // event log and quest choices. Never changes flags, quests, items, gold or counters.
  function sync() {
    const tl = store(); let changed = false;
    const addEv = id => { if (!tl.events[id]) { tl.events[id] = { n: 1, t: Date.now(), legacy: true }; changed = true; } };
    const addCh = (id, v) => { if (!tl.choices[id]) { tl.choices[id] = { v: v, t: Date.now(), area: 'legacy', legacy: true }; if (tl.order.indexOf(id) < 0) tl.order.push(id); changed = true; } };
    if (G.flags.boss1) addEv('guardian_gloomroot_cleansed');
    if (G.flags.boss2) addEv('guardian_ashenwarden_quelled');
    if (G.flags.grotto) addEv('grotto_opened');
    if (G.flags.wellBlessing) addEv('well_blessing');
    QUEST_IDS.forEach(q => {
      const st = G.quests && G.quests[q];
      if (st && (st.s === 'active' || st.s === 'done')) addCh('quest_' + q, 'accepted');
      if (st && st.s === 'done') addEv('quest_done_' + q);
    });
    SEAL_IDS.forEach(s => { if (G.flags['s18_seal_' + s]) addEv('seal_solved_' + s); });
    if (!tl.started) { tl.started = true; changed = true; }
    if (changed) { try { commit(); } catch (e) {} }
    return changed;
  }

  /* =====================================================================================
     3. WORLD STATE: derived from choices, events, flags and quests
     ===================================================================================== */
  function questState(id) {
    if (G.quests && G.quests[id] && G.quests[id].s === 'done') return 'done';
    if (G.quests && G.quests[id] && G.quests[id].s === 'active') return 'active';
    const c = getChoice('quest_' + id);
    if (c) return c === 'deferred' ? 'deferred' : 'accepted';
    return 'none';
  }

  // One optional line per NPC that reflects the player's recorded choices.
  function npcExtraLines(id) {
    const ch = store().choices, wish = ch.well_wish ? ch.well_wish.v : null, stance = ch.vane_stance ? ch.vane_stance.v : null;
    const late = q => !!(ch['quest_' + q] && ch['quest_' + q].late);
    const out = [];
    if (id === 'maren') {
      if (stance) out.push(STANCES[stance].maren);
      else if (wish) out.push(MarenWishLine[wish]);
    } else if (id === 'tobin') {
      if (late('glow')) out.push('You took your time with my Glowleaf request, but you came back. That is what counts in business.');
      else if (wish === 'lanterns') out.push('Odd thing: the old Well\'s glow reaches further down the green now. Good for business.');
    } else if (id === 'pip') {
      if (late('secret')) out.push('You said "later" to my secret, but you still found the grotto! I knew you could not resist.');
      else if (wish === 'wind') out.push('The wind at the old Well spins my pinwheel faster now. Did you do that?');
    } else if (id === 'hask') {
      if (stance === 'blade') out.push('Maren says you mean to face Orsolo with steel. Make sure your guard is as steady as your promise.');
      else if (stance === 'words') out.push('Words before steel? Bold. Keep your blade loose anyway.');
      else if (stance === 'truth') out.push('Truth for a magister. Hm. Bring a shield as well.');
      else if (stance === 'unsure') out.push('Not knowing is no shame. Just do not walk into a fight before you decide what you are fighting for.');
      else if (late('trial')) out.push('You put off my Trial once, then came back and finished it. That is the right order for a soldier.');
    } else if (id === 'sera') {
      if (wish === 'tide') out.push('The old Well\'s light fell on the water in a way I have only read about. You wished for the lost, did you not?');
      else if (late('pearls')) out.push('You hesitated before gathering the pearls. Caution is welcome in these ruins.');
    } else if (id === 'ashe') {
      if (wish === 'ember') out.push('The old Well\'s flame-coloured glow reached my forge even from here. I think I know what you asked for.');
      else if (late('embers')) out.push('You left me waiting once. The embers are here now; that is the important thing.');
    }
    return out;
  }

  function affinity() {
    const tl = store(), scores = {};
    ENDING_IDS.forEach(id => { scores[id] = 0; });
    Object.keys(tl.choices).forEach(id => {
      const row = AFFINITY[id]; if (!row) return;
      const target = row[tl.choices[id].v]; if (target) scores[target]++;
    });
    Object.keys(tl.events).forEach(id => { if (EVENT_AFFINITY[id]) scores[EVENT_AFFINITY[id]]++; });
    let max = -1; ENDING_IDS.forEach(id => { if (scores[id] > max) max = scores[id]; });
    const leading = ENDING_IDS.filter(id => scores[id] === max);
    return { scores: scores, leading: leading, tied: leading.length > 1, max: max };
  }

  function worldState() {
    sync();
    const tl = store(), ch = tl.choices;
    const wish = ch.well_wish ? ch.well_wish.v : null, stance = ch.vane_stance ? ch.vane_stance.v : null;
    const W = wish ? WISHES[wish] : null;
    const b1 = !!G.flags.boss1, b2 = !!G.flags.boss2, glow = questState('glow') === 'done';
    const quests = {};
    QUEST_IDS.forEach(q => { const c = ch['quest_' + q]; quests[q] = { state: questState(q), choice: c ? c.v : null, late: !!(c && c.late) }; });
    const characters = {};
    ['maren', 'tobin', 'pip', 'hask', 'sera', 'ashe'].forEach(id => {
      const qid = { maren: 'flicker', tobin: 'glow', pip: 'secret', hask: 'trial', sera: 'pearls', ashe: 'embers' }[id];
      characters[id] = {
        quest: quests[qid].state, late: quests[qid].late,
        knowsWish: !!W && ((id === 'tobin' && wish === 'lanterns') || (id === 'pip' && wish === 'wind') || (id === 'sera' && wish === 'tide') || (id === 'ashe' && wish === 'ember') || (id === 'maren' && !stance)),
        knowsStance: (id === 'maren' || id === 'hask') && !!stance,
        reactions: npcExtraLines(id)
      };
    });
    const sealsSolved = SEAL_IDS.filter(s => !!G.flags['s18_seal_' + s]);
    const aff = affinity();
    return {
      version: 1,
      choices: JSON.parse(JSON.stringify(ch)),
      events: JSON.parse(JSON.stringify(tl.events)),
      village: {
        moodKey: (b1 ? '1' : '0') + (glow ? '1' : '0'), lanternsLit: glow, lanternPalette: W ? W.palette.slice() : S18_LANTERN_PALETTE.slice(),
        blossoms: b1, banners: b1 ? 'bright' : 'faded', gardens: b1 ? 'grown' : 'young',
        wellBlessed: !!G.flags.wellBlessing, wish: wish, wishAccent: W ? W.accent : null
      },
      wells: { earth: b1 ? 'cleansed' : 'dimmed', fire: b2 ? 'quiet' : 'cold', water: 'sealed', wind: 'far above' },
      guardians: { gloomroot: b1 ? 'cleansed' : 'restless', ashenwarden: b2 ? 'quelled' : 'roaring' },
      grottoOpened: !!(G.flags.grotto || tl.events.grotto_opened),
      quests: quests,
      characters: characters,
      locations: { shrineRests: G.flags.s18_rests || 0, sealsSolved: sealsSolved.length, sealsTotal: SEAL_IDS.length, finds: Object.keys(G.flags || {}).filter(k => k.indexOf('s18_f_') === 0).length },
      affinity: aff
    };
  }

  /* =====================================================================================
     4. TIMELINE ARCHITECTURE: four equal endings, independent snapshots, sequel export
     ===================================================================================== */
  function hashStr(s) { let h = 5381; for (let i = 0; i < s.length; i++) h = ((h * 33) ^ s.charCodeAt(i)) >>> 0; return h.toString(36); }
  function nextTimelineId(tl, endingId) {
    let n = tl.timelines.length + 1;
    const tag = ENDINGS[endingId].sequelTag;
    while (tl.timelines.some(r => r.timelineId === 'tl_' + String(n).padStart(2, '0') + '_' + tag)) n++;
    return 'tl_' + String(n).padStart(2, '0') + '_' + tag;
  }
  function clone(o) { return JSON.parse(JSON.stringify(o)); }

  // Begin (or fetch) the timeline record for one of the four endings.
  // Each ending gets its own independent, frozen snapshot; duplicate calls return the same record.
  function beginTimeline(endingId) {
    if (!ENDINGS[endingId]) return null;
    sync();
    const tl = store();
    const existing = tl.timelines.find(r => r.ending === endingId);
    if (existing) return clone(existing);
    const W = worldState(), E = ENDINGS[endingId];
    const rec = {
      timelineId: nextTimelineId(tl, endingId),
      ending: E.id, endingTitle: E.title, endingIndex: E.index, well: E.well, element: E.element, sequelTag: E.sequelTag,
      status: 'begun', isBeginning: true, independent: true,
      schema: 'aetherfall-timeline-v1', saveVersion: 19,
      createdAt: new Date().toISOString(),
      choices: clone(tl.choices), choiceOrder: tl.order.slice(), events: clone(tl.events),
      worldState: clone(W), characters: clone(W.characters),
      summary: {
        choiceCount: Object.keys(tl.choices).length, eventCount: Object.keys(tl.events).length,
        questsDone: QUEST_IDS.filter(q => questState(q) === 'done'), sealsSolved: W.locations.sealsSolved,
        affinity: W.affinity.scores
      }
    };
    rec.signature = hashStr(E.id + '|' + rec.choiceOrder.join(',') + '|' + rec.choiceOrder.map(k => k + '=' + rec.choices[k].v).join(',') + '|' + Object.keys(rec.events).sort().join(','));
    tl.timelines.push(rec);
    if (!tl.activeTimeline) { tl.activeTimeline = rec.timelineId; tl.ending = rec.ending; }
    commit();
    return clone(rec);
  }
  function timelineFor(endingId) { const r = store().timelines.find(x => x.ending === endingId); return r ? clone(r) : null; }

  // Stable hand-off for a future Aetherfall 2. Every timeline stays separate here.
  function exportForSequel() {
    sync();
    const tl = store();
    return {
      schema: 'aetherfall-timeline-v1', game: 'Aetherfall', version: '1.9', stage: 19,
      exportedAt: new Date().toISOString(),
      endingReached: tl.ending || null, activeTimeline: tl.activeTimeline || null,
      endings: ENDING_IDS.slice(), endingsEqual: true,
      timelines: clone(tl.timelines),
      choices: clone(tl.choices), choiceOrder: tl.order.slice(), events: clone(tl.events),
      worldState: worldState()
    };
  }

  /* =====================================================================================
     5. GAMEPLAY HOOKS: well wish, Maren's question, quest responses, events
     ===================================================================================== */
  // Wrapping UI.choose lets the base quest offers stay untouched: only the two-button
  // Accept / Later card for a SCRIPT quest is observed.
  const prevChoose = UI.choose;
  UI.choose = function (name, text, opts) {
    try {
      if (Array.isArray(opts) && opts.length === 2 && opts[0] && opts[1] && opts[0][0] === 'Accept' && opts[1][0] === 'Later' && typeof SCRIPT !== 'undefined') {
        const sdef = Object.keys(SCRIPT).map(k => SCRIPT[k]).find(s => s.who === name && s.ask === text);
        const qid = sdef && sdef.q;
        if (qid && CHOICE_DEFS['quest_' + qid]) {
          const a = opts[0][1], l = opts[1][1];
          opts = [
            ['Accept', function () { recordChoice('quest_' + qid, 'accepted', { area: G.area }); if (typeof a === 'function') a(); }],
            ['Later', function () { recordChoice('quest_' + qid, 'deferred', { area: G.area }); if (typeof l === 'function') l(); }]
          ];
        }
      }
    } catch (e) { /* never block a dialogue because of recording */ }
    return prevChoose.call(this, name, text, opts);
  };

  // Stage 19 well wish: shown once, before the existing first blessing flow runs.
  function openWellWish(scene, o) {
    UI.choose('The Aether Well', 'The old stones hum as you lean over the bucket. A wish rises in you before you can stop it. What do you ask of the Well?',
      Object.keys(WISHES).map(k => [WISHES[k].label, () => {
        recordChoice('well_wish', k, { area: scene.areaId });
        UI.say('The Aether Well', [WISHES[k].reply], () => { const before = snapProgress(); prevInteract.call(scene, o); afterInteract(scene, before); });
      }]));
  }

  // Maren's question about Orsolo Vane: one small story beat after "The First Flicker".
  const prevTalk = P.talk;
  function openVaneTalk(scene) {
    scene.s19Vane = true;
    UI.say('Elder Maren', ['The spiral eye on the Gloomroot was no accident. Orsolo Vane means to drain every Well to open the Veil Gate.', 'When the Order comes for the Water and the Fire, he may come himself. Ayla... when you face him, what will you hold to?'], () => {
      UI.choose('Elder Maren', 'What will you hold to when you face Orsolo Vane?', Object.keys(STANCES).map(k => [STANCES[k].label, () => {
        recordChoice('vane_stance', k, { area: scene.areaId });
        UI.say('Elder Maren', [STANCES[k].reply], () => { scene.s19Vane = false; prevTalk.call(scene, 'maren'); });
      }]));
    });
  }
  P.talk = function (id) {
    if (id === 'maren' && !this.s19Vane && questDone('flicker') && !getChoice('vane_stance')) return openVaneTalk(this);
    return prevTalk.call(this, id);
  };

  const prevTurnIn = P.turnIn;
  P.turnIn = function (id) {
    const had = !!(G.quests && G.quests[id]);
    const wasDone = questDone(id);
    if (had && CHOICE_DEFS['quest_' + id] && !getChoice('quest_' + id)) recordChoice('quest_' + id, 'accepted', { area: this.areaId });
    const r = prevTurnIn.call(this, id);
    if (!wasDone && questDone(id)) recordEvent('quest_done_' + id);
    return r;
  };

  const prevBossDown = P.bossDown;
  P.bossDown = function (type) {
    const r = prevBossDown.call(this, type);
    recordEvent(type === 'ashenwarden' ? 'guardian_ashenwarden_quelled' : 'guardian_gloomroot_cleansed');
    return r;
  };

  function snapProgress() {
    const seals = {}; SEAL_IDS.forEach(s => { seals[s] = !!G.flags['s18_seal_' + s]; });
    return { well: !!G.flags.wellBlessing, grotto: !!G.flags.grotto, boss1: !!G.flags.boss1, boss2: !!G.flags.boss2, seals: seals };
  }
  function afterInteract(scene, before) {
    if (!before.well && G.flags.wellBlessing) recordEvent('well_blessing');
    if (!before.grotto && G.flags.grotto) recordEvent('grotto_opened');
    if (!before.boss1 && G.flags.boss1) recordEvent('guardian_gloomroot_cleansed');
    if (!before.boss2 && G.flags.boss2) recordEvent('guardian_ashenwarden_quelled');
    SEAL_IDS.forEach(s => { const f = 's18_seal_' + s; if (!before.seals[s] && G.flags[f]) recordEvent('seal_solved_' + s); });
  }

  function tabletLine() {
    const ch = store().choices, wish = ch.well_wish ? ch.well_wish.v : null, st = ch.vane_stance ? ch.vane_stance.v : null;
    if (!wish && !st) return null;
    const bits = [];
    if (wish) bits.push('a ring of ' + WISHES[wish].tablet + ' light circles the old rim on the Well green');
    if (st) bits.push('a fresh mark beside it reads "' + STANCES[st].short + '"');
    return 'Someone has kept the tablet current: ' + bits.join('; ') + '.';
  }

  const prevInteract = P.interact;
  P.interact = function (o) {
    if (!o) return;
    if (o.kind === 'aetherwell' && !getChoice('well_wish')) return openWellWish(this, o);
    if (o.kind === 's18plaque') {
      const lines = (typeof o.lines === 'function' ? o.lines() : o.lines).slice();
      if (this.areaId === 'village') { const ex = tabletLine(); if (ex) lines.push(ex); }
      UI.say(o.title, lines);
      return;
    }
    const before = snapProgress();
    const r = prevInteract.call(this, o);
    afterInteract(this, before);
    return r;
  };

  /* =====================================================================================
     6. WORLD APPLICATION: dialogue, Well glow, lantern colours, tablet
     ===================================================================================== */
  function installLore() {
    if (typeof LORE === 'undefined') return;
    Object.keys(LORE).forEach(id => {
      const L = LORE[id]; if (!L || L.__s19) return;
      const orig = L.lines;
      L.lines = function () {
        const base = orig ? orig.call(L) : [];
        const ex = npcExtraLines(id);
        return ex.length ? base.concat([ex[0]]) : base.slice();
      };
      L.__s19 = true;
    });
  }
  installLore();

  function applyVillage(scene, force) {
    if (!scene || scene.areaId !== 'village') return;
    const ch = store().choices, wish = ch.well_wish ? ch.well_wish.v : null, st = ch.vane_stance ? ch.vane_stance.v : null;
    const key = (wish || '-') + '|' + (st || '-');
    let fx = scene.s19Fx;
    if (!fx || !fx.glow || !fx.glow.active) {
      fx = scene.s19Fx = { glow: null, motes: [] };
      fx.glow = scene.add.image(62, 274, 'lf_glow').setBlendMode(ADD).setScale(2.3).setAlpha(0.26).setDepth(263).setVisible(false);
      for (let i = 0; i < 3; i++) fx.motes.push(scene.add.image(62, 262, 'spark').setBlendMode(ADD).setScale(1.15).setAlpha(0.8).setDepth(264).setVisible(false));
    }
    if (!force && scene.s19MoodKey === key) return;
    scene.s19MoodKey = key;
    const W = wish ? WISHES[wish] : null;
    fx.glow.setVisible(!!W); if (W) fx.glow.setTint(W.accent);
    fx.motes.forEach((m, i) => { m.setVisible(!!W); if (W) m.setTint(i === 1 ? 0xffffff : W.palette[i % W.palette.length]); });
    const M = scene.s18Mood;
    if (M && M.lanterns) {
      const pal = W ? W.palette : S18_LANTERN_PALETTE;
      M.lanterns.forEach((im, i) => { if (im && im.active) im.setTint(pal[i % pal.length]); });
    }
  }

  function updateVillage(scene, time) {
    if (!scene || scene.areaId !== 'village') return;
    const fx = scene.s19Fx; if (!fx || !fx.glow || !fx.glow.active || !fx.glow.visible) return;
    fx.glow.setAlpha(0.2 + 0.08 * Math.sin(time / 700));
    fx.motes.forEach((m, i) => {
      if (!m.active) return;
      const a = time / 1100 + i * 2.094;
      m.setPosition(62 + Math.cos(a) * (14 + i * 3), 262 + Math.sin(a * 1.3 + i) * 5 - 8).setAlpha(0.55 + 0.35 * Math.sin(time / 300 + i * 2));
    });
  }

  const prevCreate = P.create;
  P.create = function () {
    this.s19Fx = null; this.s19MoodKey = ''; this.s19Vane = false;
    prevCreate.call(this);
    sync();
    applyVillage(this, true);
  };

  const prevMood = P.s18ApplyMood;
  P.s18ApplyMood = function (force) {
    const r = prevMood.call(this, force);
    applyVillage(this, force);
    return r;
  };

  const prevUpdate = P.update;
  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    updateVillage(this, time);
  };

  /* =====================================================================================
     7. INTROSPECTION + PUBLIC API
     ===================================================================================== */
  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null, tl = store();
        if (s) {
          s.stage19 = {
            choices: Object.keys(tl.choices).length,
            choiceIds: Object.keys(tl.choices),
            events: Object.keys(tl.events).length,
            timelines: tl.timelines.length,
            activeTimeline: tl.activeTimeline || null,
            ending: tl.ending || null,
            villageMoodKey: (sc && sc.s19MoodKey) || '',
            wellGlow: !!(sc && sc.s19Fx && sc.s19Fx.glow && sc.s19Fx.glow.active && sc.s19Fx.glow.visible),
            sequence: tl.order.slice()
          };
        }
        return s;
      } }); }
    flow.version = '1.9';
  }

  // Public API. All state is plain data and survives save/load in G.tl.
  window.AetherfallTimeline = {
    version: '1.9',
    schema: 'aetherfall-timeline-v1',
    choices: CHOICE_DEFS, endings: ENDINGS, endingIds: ENDING_IDS, wishes: WISHES, stances: STANCES,
    questIds: QUEST_IDS.slice(), sealIds: SEAL_IDS.slice(),
    getChoice: getChoice, getChoiceRecord: getChoiceRecord, getEvent: getEvent,
    choicesMap: () => clone(store().choices), eventsMap: () => clone(store().events),
    recordChoice: recordChoice, recordEvent: recordEvent, sync: sync,
    worldState: worldState, affinity: affinity, npcExtraLines: npcExtraLines,
    beginTimeline: beginTimeline, timelineFor: timelineFor, timelines: () => clone(store().timelines),
    exportForSequel: exportForSequel, normalize: normalizeTl
  };
  window.AetherfallStage19 = { version: '1.9', choices: CHOICE_DEFS, endings: ENDING_IDS, wishes: WISHES, stances: STANCES };
})();
