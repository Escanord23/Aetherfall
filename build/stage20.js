/* =====================================================================================
   AETHERFALL - STAGE 20: WORLD CONSEQUENCES & IMMERSION
   Loaded after Stage 19. Additive only:
     1. NPC dialogue that reacts to completed quests, defeated guardians and recorded
        choices, with progress-aware quest epilogues and state barks. Base lines,
        Stage 18/19 lines and all quest menus/rewards stay untouched.
     2. Village evolution: hearth smoke, porch light, Well-green flowers, pond lilies
        and lantern reflections, a festival garland after both guardians, shrine
        offerings after all quests.
     3. Location reactions: the cleansed Gloomroot clearing, Sera's reading lamp and
        tide lilies, Ashe's rekindled forge and warm arch, yard champion pennants.
     4. Progression-aware signposts (Notice Board, Old Waystone, Sealed Gate, Cold Forge).
     5. Entrance cleanup: random trees are cleared from doors, paths and cottage fronts.
   No new region, boss, quest, map, save key, POI, ending trigger or Convergence logic.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallStage20) return; window.__aetherfallStage20 = true;
  const P = Game.prototype, ADD = Phaser.BlendModes.ADD, TAU = Math.PI * 2;
  const questDone = id => !!(G.quests && G.quests[id] && G.quests[id].s === 'done');
  const QUEST_IDS = ['flicker', 'glow', 'secret', 'trial', 'pearls', 'embers'];
  const both = () => !!(G.flags && G.flags.boss1 && G.flags.boss2);
  const allQuests = () => QUEST_IDS.every(questDone);
  const rnd = (a, b) => a + Math.random() * (b - a);
  const norm = s => String(s).toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();

  /* ---------- small art helper ---------- */
  function mkTex(scene, key, w, h, draw) {
    const T = scene.textures; if (T.exists(key)) return;
    const c = T.createCanvas(key, w, h), x = c.getContext();
    x.lineCap = 'round'; x.lineJoin = 'round'; draw(x, w, h); c.refresh();
  }

  /* =====================================================================================
     1. NPC WORLD REACTIONS
     ===================================================================================== */
  // Progress-aware quest epilogues ("after" lines shown after a quest is finished).
  const AFTER_REF = {};
  if (typeof SCRIPT !== 'undefined') Object.keys(SCRIPT).forEach(id => { AFTER_REF[SCRIPT[id].after] = id; });

  function s20After(id) {
    if (!both()) return null; // below both guardians the base epilogues are still accurate
    const b2 = !!(G.flags && G.flags.boss2);
    if (!b2) return null;
    if (id === 'maren') return ['The forest is calm, the forge is warm, and the lanterns burn steady over the Hollow.', 'Whatever comes next, you will not face it as an apprentice. Rest tonight, Ayla.'];
    if (id === 'tobin') return ['Bright as noon, thanks to you!', 'With the roads safe, I might even open a second stall by the ruins.'];
    if (id === 'pip') return ['Tell me every detail someday!', 'And you settled the Ashen Warden too! I am telling everyone at the signpost.'];
    if (id === 'hask') return ['You swing like a Wellkeeper.', 'I rang the yard bell when word came from the caverns. First time in years.'];
    if (id === 'sera') return ['The gate still hums. One day, Ayla.', 'Since you quieted the caverns, the water has not been this still. I am writing all of it down.'];
    if (id === 'ashe') return ['The forge roars warm again. Sit by the coals whenever the road tires you.'];
    return null;
  }

  // Replace the displayed quest epilogue when the whole journey has moved on.
  const prevSay = UI.say;
  UI.say = function (name, lines, done) {
    try {
      const id = AFTER_REF[lines];
      if (id) { const alt = s20After(id); if (alt) lines = alt; }
    } catch (e) { /* never block a dialogue */ }
    return prevSay.call(this, name, lines, done);
  };

  // One extra contextual line per NPC for the "both guardians / all quests" milestones.
  function s20LoreLine(id) {
    const b1 = !!(G.flags && G.flags.boss1), b2 = !!(G.flags && G.flags.boss2), bothB = b1 && b2;
    if (id === 'maren') {
      if (allQuests()) return 'You have done a kindness for every soul in the Hollow. That, more than any blade, is what keeps a Well lit.';
      if (bothB) return 'Gloomroot, then the Ashen Warden. The old stories only ever needed one Wellkeeper for one of them. You have done both.';
    } else if (id === 'tobin') {
      if (bothB) return 'Two wells quiet and the roads safe! I have been saving my best stock for customers who come back alive.';
    } else if (id === 'pip') {
      if (bothB) return 'I drew a map of everywhere you have been! It goes from the Hollow to the caverns... the paper ran out at the caverns.';
    } else if (id === 'hask') {
      if (bothB && questDone('trial')) return 'I rang the yard bell when word came from the caverns. First time in years. The road has never been this quiet.';
      if (bothB) return 'Two guardians down. I will be honest, Ayla: I did not think the roads would ever be quiet again.';
    } else if (id === 'sera') {
      if (questDone('pearls') && b2) return 'The gate still will not open, but the water has not been this still since you quieted the caverns. I am writing all of it down.';
    } else if (id === 'ashe') {
      if (questDone('embers') && b2) return 'The forge is hot enough to mend the old bell chain. When you are next in the Training Yard, listen for it.';
      if (questDone('embers')) return 'The coals catch faster now. There is a small fire in the pit again.';
    }
    return null;
  }

  // Wrap the existing (Stage 18 + Stage 19) lore lines: add one fresh line, never repeat one.
  if (typeof LORE !== 'undefined') Object.keys(LORE).forEach(id => {
    const L = LORE[id]; if (!L || L.__s20) return;
    const prev = L.lines;
    L.lines = function () {
      const base = prev ? prev.call(L) : [];
      const extra = s20LoreLine(id);
      if (extra) {
        const key = norm(extra);
        if (!base.some(l => norm(l) === key)) return base.concat([extra]);
      }
      return base.slice();
    };
    L.__s20 = true;
  });

  // State barks that Stage 18 has no rule for (Tobin/Pip after the Warden; Maren after every quest).
  const BASE_BARKS = new Set([
    'Ah, Ayla… the lanterns, the lanterns.', 'Mind the thorns out east, dear.', 'Hollow has weathered worse. I think.',
    'Best prices in the Hollow! Only prices!', 'Potions, tonics, dubious rumours!', 'Psst… oil is short. Prices are not.',
    'Catch me if you can!', 'Found any secrets yet?', 'Race you to the signpost!',
    'Halt! …Oh. It’s you.', 'I saw nothing. Nothing at all.', 'Keep to the path, Ayla.',
    'Fascinating… truly.', 'Mind the water. It remembers.', 'Another pearl? Marvellous.',
    'Cold… so very cold.', 'The anvil’s been silent too long.', 'Bring me embers, spark.'
  ]);
  const S20_BARKS = {
    maren: [[allQuests, ['Every lantern in the Hollow burns a little steadier tonight.', 'You have given this village more than you know.']]],
    tobin: [[both, ['Two quiet wells and open roads! Best trade in years!', 'I am saving my finest wares for the Wellkeeper.']]],
    pip: [[both, ['I am drawing a map of all your adventures! The paper keeps running out!', 'The Warden fell and the caverns are warm! I knew you could do it!']]]
  };
  let s20BarkIx = 0;
  function s20Bark(n, txt, time) {
    if (!n || !BASE_BARKS.has(txt)) return null;
    const rules = S20_BARKS[n.id]; if (!rules) return null;
    for (let i = 0; i < rules.length; i++) {
      if (rules[i][0]()) { const arr = rules[i][1]; return arr[s20BarkIx++ % arr.length]; }
    }
    return null;
  }
  const prevNpcSay = P.npcSay;
  P.npcSay = function (n, txt, time, ms) {
    const rep = s20Bark(n, txt, time);
    if (rep) txt = rep;
    return prevNpcSay.call(this, n, txt, time, ms);
  };

  /* =====================================================================================
     2. PROGRESSION-AWARE SIGNS
     ===================================================================================== */
  function s20SignLines(title, base) {
    const b1 = !!(G.flags && G.flags.boss1), b2 = !!(G.flags && G.flags.boss2), glow = questDone('glow');
    const pearls = questDone('pearls'), embers = questDone('embers');
    const B = Array.isArray(base) ? base : [];
    if (title === 'Notice Board') {
      const l2 = B[1] || 'FOUND: one very large slime-print behind the Warden’s post. Hask denies everything.';
      if (b2) return ['WELLS QUIET: the Ashen Warden has fallen and the roads are safe. Lumen Hollow thanks its Wellkeeper.',
        glow ? 'LANTERN WATCH: oil restored. Please trim wicks before midnight.' : l2];
      if (b1) return ['EAST ROAD OPEN: the thorns have withered. Travelers may now reach the Sunken Ruins and Cinder Caverns.',
        glow ? 'LANTERN WATCH: oil restored. The square burns bright again.' : 'LANTERN WATCH: oil is short. See Tobin.'];
      if (glow) return ['LANTERN WATCH: oil restored! Tobin’s lanterns burn through the night. Please trim wicks before midnight.', l2];
      return null;
    }
    if (title === 'Old Waystone') {
      if (b1) return (b2
        ? ['East: the Sunken Ruins. South: the Cinder Caverns. The thorns have withered and both ways are open.', 'The forest is quiet now. Even the old roots rest.']
        : ['East: the Sunken Ruins. South: the Cinder Caverns. The thorns have withered and both ways are open.']);
      return null;
    }
    if (title === 'The Sealed Gate') {
      const out = B.slice();
      if (pearls) out.push('Fresh notes in the margin read: "The pearls remembered Water. The gate is listening."');
      if (b2) out.push('The air here is calm. Whatever the Order wanted, it did not find it in the caverns either.');
      return out.length > B.length ? out : null;
    }
    if (title === 'Cold Forge') {
      if (embers && b2) return ['The forge burns bright again. Coals crack and pop, and sparks drift toward the Emberglass Arch.'];
      if (embers) return ['The anvil glows with a small steady fire. Coals crack and pop, and the chamber feels warmer.'];
      if (b2) return ['The anvil is warm again, though the pit of coals still waits for a forgekeeper’s hand.'];
      return null;
    }
    return null;
  }

  /* =====================================================================================
     3. WORLD ART + SCENE EVOLUTION
     ===================================================================================== */
  function buildArt(scene) {
    mkTex(scene, 's20_bloom', 10, 12, (x) => { // tiny ground flower, near-white petals so a tint carries the colour
      x.strokeStyle = '#3f7f4a'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(5, 11); x.quadraticCurveTo(4.4, 8, 5, 6); x.stroke();
      x.fillStyle = '#4f9a56'; x.beginPath(); x.ellipse(3.2, 8.4, 2.1, 1.1, -0.5, 0, TAU); x.fill(); x.beginPath(); x.ellipse(6.9, 9.2, 2, 1, 0.45, 0, TAU); x.fill();
      x.fillStyle = 'rgba(255,255,255,.96)'; [[5, 2.4], [7.4, 4], [5, 5.6], [2.6, 4]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 2, 0, TAU); x.fill(); });
      x.fillStyle = '#ffe6a0'; x.beginPath(); x.arc(5, 4, 1.3, 0, TAU); x.fill();
    });
    mkTex(scene, 's20_bunting', 12, 12, (x) => { // small triangular festival pennant (tinted per flag)
      x.fillStyle = 'rgba(255,255,255,.97)'; x.beginPath(); x.moveTo(1, 0); x.lineTo(11, 0); x.lineTo(6, 10.5); x.closePath(); x.fill();
      x.fillStyle = 'rgba(120,90,60,.22)'; x.beginPath(); x.moveTo(1, 0); x.lineTo(6, 10.5); x.lineTo(6, 0); x.closePath(); x.fill();
      x.fillStyle = 'rgba(255,255,255,.9)'; x.fillRect(0.5, 0, 11, 1.4);
    });
    mkTex(scene, 's20_lily', 18, 12, (x) => { // floating lily pad with a pale blossom
      x.fillStyle = '#3e8650'; x.beginPath(); x.ellipse(9, 8, 8, 3.2, 0, 0.25, TAU - 0.2); x.lineTo(9, 8); x.closePath(); x.fill();
      x.fillStyle = '#6fb56e'; x.beginPath(); x.ellipse(7.4, 6.8, 4.4, 1.5, 0, 0, TAU); x.fill();
      x.fillStyle = 'rgba(255,255,255,.97)'; [[9, 4.6, 2.4], [6.6, 5.8, 2], [11.4, 5.8, 2], [9, 7, 2]].forEach(([px, py, r]) => { x.beginPath(); x.arc(px, py, r, 0, TAU); x.fill(); });
      x.fillStyle = '#ffe08a'; x.beginPath(); x.arc(9, 5.7, 1.5, 0, TAU); x.fill();
    });
    mkTex(scene, 's20_flame', 14, 20, (x) => { // small forge flame
      x.fillStyle = '#ff7a2a'; x.beginPath(); x.moveTo(7, 1); x.quadraticCurveTo(13, 8, 11.4, 14); x.quadraticCurveTo(10.4, 18.6, 7, 19); x.quadraticCurveTo(3.6, 18.6, 2.6, 14); x.quadraticCurveTo(1.4, 9.4, 5.2, 6.2); x.quadraticCurveTo(5.4, 3.8, 7, 1); x.closePath(); x.fill();
      x.fillStyle = '#ffb347'; x.beginPath(); x.moveTo(7.2, 6); x.quadraticCurveTo(10.8, 11, 9.4, 15); x.quadraticCurveTo(8.6, 18, 7, 18.4); x.quadraticCurveTo(5, 17.6, 4.8, 14.4); x.quadraticCurveTo(4.8, 10.6, 7.2, 6); x.closePath(); x.fill();
      x.fillStyle = '#ffe6a0'; x.beginPath(); x.ellipse(7, 14.6, 2, 3.2, 0, 0, TAU); x.fill();
    });
    mkTex(scene, 's20_lamp', 18, 34, (x) => { // small scholarly lamp post with a warm hanging lantern
      x.fillStyle = 'rgba(10,16,20,.3)'; x.beginPath(); x.ellipse(9, 32, 7, 2.2, 0, 0, TAU); x.fill();
      x.fillStyle = '#3a3a44'; x.fillRect(8, 11, 2.4, 21); x.fillStyle = '#666a78'; x.fillRect(8.6, 12, 0.9, 19);
      x.fillStyle = '#40414f'; x.fillRect(5, 30, 8, 2.4);
      x.strokeStyle = '#40414f'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(9, 11); x.lineTo(13, 8); x.stroke();
      x.fillStyle = '#ffd77b'; x.beginPath(); x.roundRect ? x.roundRect(10.2, 8.4, 6.4, 8, 1.6) : x.rect(10.2, 8.4, 6.4, 8); x.fill();
      x.fillStyle = '#fff3c4'; x.fillRect(11.6, 9.8, 2.4, 4.6);
      x.fillStyle = '#40414f'; x.fillRect(9.6, 6.4, 7.6, 2); x.fillRect(9.6, 16.4, 7.6, 1.6);
    });
  }

  function addImg(scene, x, y, key, o) {
    o = o || {};
    const im = scene.add.image(x, y, key).setOrigin(o.ox === undefined ? 0.5 : o.ox, o.oy === undefined ? 0.9 : o.oy).setDepth(o.depth === undefined ? y : o.depth);
    if (o.tint !== undefined) im.setTint(o.tint);
    if (o.scale !== undefined) im.setScale(o.scale);
    if (o.alpha !== undefined) im.setAlpha(o.alpha);
    if (o.add) im.setBlendMode(ADD);
    if (o.hidden) im.setVisible(false);
    return im;
  }

  // Clear random trees from doors, walks, cottage fronts and key village spaces.
  function clearEntrances(scene) {
    const a = scene.area; if (!a || !scene.treeL || !scene.trees) return 0;
    const rects = [];
    (a.doors || []).forEach(d => rects.push([d.x - d.w / 2 - 30, d.y - d.h / 2 - 30, d.w + 60, d.h + 60]));
    if (scene.areaId === 'village') {
      rects.push([0, 243, 800, 38]);            // central east-west path
      rects.push([381, 262, 38, 276]);          // path to the south gate
      rects.push([185, 184, 30, 84]);           // spur to the first cottage
      rects.push([605, 158, 30, 108]);          // spur to the second cottage
      rects.push([166, 403, 236, 34]);          // spur to the third cottage
      [[200, 150], [620, 130], [170, 380]].forEach(h => rects.push([h[0] - 44, h[1] - 12, 88, 104])); // cottage fronts
      rects.push([16, 246, 92, 68]);            // Aether Well green
      rects.push([504, 392, 166, 84]);          // pond and its bank
      rects.push([292, 290, 216, 50]);          // shrine square
    } else if (scene.areaId === 'yard') {
      // keep the arena entrance standards clear of random trees
      [[352, 150], [448, 150], [322, 150], [478, 150]].forEach(p => rects.push([p[0] - 22, p[1] - 34, 44, 46]));
    }
    let removed = 0;
    (scene.treeL || []).forEach(tr => {
      if (!tr || !tr.t) return;
      const x = tr.t.x, y = tr.t.y;
      if (rects.some(r => x >= r[0] && x <= r[0] + r[2] && y >= r[1] && y <= r[1] + r[3])) {
        scene.trees.remove(tr.t, true, true); tr.dead = true; removed++;
      }
    });
    scene.treeL = (scene.treeL || []).filter(tr => tr && !tr.dead);
    scene.s20TreesCleared = removed;
    return removed;
  }

  /* ---------- build per-area evolution objects ---------- */
  function buildScene(scene) {
    buildArt(scene);
    const id = scene.areaId;
    const S = scene.s20 = { area: id, key: '', count: { smoke: 0, forestMotes: 0, embers: 0 } };
    const top = scene.add.image ? scene : null; // (keeps the reference tidy for minifiers)
    if (id === 'village') {
      const V = S.v = { wellFlowers: [], pondLilies: [], pondGlints: [], garland: [], rope: null, shrineFlowers: [], doorGlow: [] };
      // flowers around the Aether Well green (after the Gloomroot falls)
      [[92, 287, 0xffd27a], [86, 297, 0xffe6a8], [72, 303, 0xffb8d1], [52, 303, 0xffffff], [38, 297, 0xffe6a8], [32, 287, 0xffd27a]].forEach(([x, y, tint]) => {
        V.wellFlowers.push(addImg(scene, x, y, 's20_bloom', { tint, hidden: true }));
      });
      // pond blossoms after the forest is cleansed, warm lantern reflections after the Warden falls
      [[558, 428, 0xdff4ff], [604, 420, 0xffffff], [616, 444, 0xffe6f0]].forEach(([x, y, tint]) => {
        V.pondLilies.push(addImg(scene, x, y, 's20_lily', { oy: 0.8, depth: 2.08, tint, hidden: true }));
      });
      [[552, 436], [590, 416], [626, 438], [576, 446], [606, 450]].forEach(([x, y], i) => {
        const im = addImg(scene, x, y, 'spark', { ox: 0.5, oy: 0.5, depth: 2.12, scale: 0.9, alpha: 0.7, tint: 0xffe6a8, add: true, hidden: true });
        scene.tweens.add({ targets: im, alpha: 0.25, scale: 1.25, duration: 1100 + i * 160, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        V.pondGlints.push(im);
      });
      // festival garland between the two central lamp posts (after both guardians)
      const rope = scene.add.graphics().setDepth(289);
      V.rope = rope;
      const pal = [0xffd27a, 0xb84a3e, 0x4f7fb0, 0xa8f0c0, 0xffb8d1, 0xffe6a8, 0x4f7fb0, 0xb84a3e, 0xffd27a];
      for (let i = 0; i < 9; i++) {
        const t = (i + 0.5) / 9, x = 332 + t * 138, y = 252 + Math.sin(t * Math.PI) * 10;
        const im = addImg(scene, x, y, 's20_bunting', { oy: 0, depth: 289.2, tint: pal[i], hidden: true });
        scene.tweens.add({ targets: im, angle: 4, duration: 900 + i * 90, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        V.garland.push(im);
      }
      // thank-offering flowers at the village shrine once every request in the Hollow is answered
      [[384, 297, 0xffd27a], [400, 301, 0xffb8d1], [416, 297, 0xffffff]].forEach(([x, y, tint]) => {
        V.shrineFlowers.push(addImg(scene, x, y, 's20_bloom', { tint, hidden: true }));
      });
      // warm porch light on each cottage once oil is restored (stronger after the Warden)
      (scene.area.houses || []).forEach(h => {
        const gl = addImg(scene, h[0], h[1] + 16, 'lf_glow', { ox: 0.5, oy: 0.5, depth: h[1] + 2, scale: 2.0, alpha: 0.11, tint: 0xffc46a, add: true, hidden: true });
        V.doorGlow.push(gl);
      });
      // hearth smoke from the cottage chimneys
      scene.time.addEvent({ delay: 280, loop: true, callback: () => {
        if (!scene.sys.isActive || !scene.sys.isActive() || scene.areaId !== 'village') return;
        const lit = questDone('glow') || !!G.flags.boss2; if (!lit) return;
        if ((scene.fxp || []).length > 110) return;
        const v = scene.cameras.main.worldView, heavy = !!G.flags.boss2;
        (scene.area.houses || []).forEach(h => {
          const cx = h[0] + 24, cy = h[1] - 38;
          if (cx < v.x - 30 || cx > v.right + 30 || cy < v.y - 20 || cy > v.bottom + 30) return;
          if (Math.random() > (heavy ? 0.34 : 0.2)) return;
          scene.addFx({ x: cx + rnd(-3, 3), y: cy + rnd(-2, 2), tex: 'lf_soft', tint: heavy ? 0xded6cb : 0xc4c4c4, vx: rnd(5, 11), vy: -rnd(10, 18), sway: 6, swf: 0.002, life: rnd(2600, 4200), s0: 0.26, s1: heavy ? 1.05 : 0.85, a0: heavy ? 0.25 : 0.17, a1: 0, d: h[1] + 2 });
          S.count.smoke++;
        });
      } });
    } else if (id === 'forest') {
      const F = S.f = { flowers: [], halo: null };
      // flowers and soft green air return to the old Gloomroot clearing
      [[930, 480, 0xffffff], [962, 580, 0xffd0e0], [1020, 452, 0xfff0a8], [1070, 565, 0xffffff], [1046, 485, 0xdff8ff], [982, 596, 0xfff0a8]].forEach(([x, y, tint]) => {
        F.flowers.push(addImg(scene, x, y, 's20_bloom', { tint, hidden: true }));
      });
      F.halo = addImg(scene, 1000, 508, 'lf_glow', { ox: 0.5, oy: 0.5, depth: 2.2, scale: 4.2, alpha: 0.1, tint: 0xa8f0c0, add: true, hidden: true });
      scene.tweens.add({ targets: F.halo, alpha: 0.045, scale: 5.0, duration: 3600, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      scene.time.addEvent({ delay: 950, loop: true, callback: () => {
        if (!scene.sys.isActive || !scene.sys.isActive() || scene.areaId !== 'forest' || !G.flags.boss1) return;
        if ((scene.fxp || []).length > 110) return;
        const v = scene.cameras.main.worldView;
        if (1000 < v.x - 80 || 1000 > v.right + 80) return;
        scene.addFx({ x: 1000 + rnd(-78, 78), y: 520 + rnd(-52, 46), tex: 'lf_petal', tint: Phaser.Utils.Array.GetRandom([0xc8ffd8, 0xffffff, 0xfff0b0]), vy: rnd(6, 14), vx: rnd(4, 12), sway: 8, swf: 0.003, life: rnd(2200, 3600), a0: 0.85, a1: 0, rot: rnd(-1.6, 1.6), d: 897 });
        S.count.forestMotes++;
      } });
    } else if (id === 'ruins') {
      const R = S.r = { lamp: [], lilies: [] };
      // Sera's reading lamp after the Tide Pearls are delivered
      R.lamp.push(addImg(scene, 156, 348, 's20_lamp', { tint: 0xffffff, alpha: 0.98, hidden: true }));
      const lg = addImg(scene, 167, 338, 'lf_glow', { ox: 0.5, oy: 0.5, depth: 349, scale: 1.5, alpha: 0.26, tint: 0xffd27a, add: true, hidden: true });
      scene.tweens.add({ targets: lg, alpha: 0.17, scale: 1.3, duration: 1400, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      R.lamp.push(lg);
      // pale tide lilies open on the still pools after the Warden is quelled
      [[716, 130, 0xbfe8ff], [752, 124, 0xffffff], [764, 140, 0xbfe8ff], [264, 558, 0xffffff], [296, 552, 0xbfe8ff], [310, 566, 0xffffff]].forEach(([x, y, tint]) => {
        R.lilies.push(addImg(scene, x, y, 's20_lily', { oy: 0.8, depth: 2.62, tint, hidden: true }));
      });
    } else if (id === 'caves') {
      const C = S.c = { forge: [], archHalo: null };
      const fl = addImg(scene, 458, 238, 's20_flame', { alpha: 0.96, hidden: true });
      scene.tweens.add({ targets: fl, scaleY: 1.07, alpha: 0.82, duration: 420, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      const fg = addImg(scene, 458, 230, 'lf_glow', { ox: 0.5, oy: 0.5, depth: 238.1, scale: 1.6, alpha: 0.32, tint: 0xff9a3a, add: true, hidden: true });
      scene.tweens.add({ targets: fg, alpha: 0.22, scale: 1.4, duration: 800, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      C.forge.push(fl, fg);
      C.archHalo = addImg(scene, 880, 258, 'lf_glow', { ox: 0.5, oy: 0.5, depth: 284, scale: 2.4, alpha: 0.16, tint: 0xffb36a, add: true, hidden: true });
      scene.tweens.add({ targets: C.archHalo, alpha: 0.08, scale: 2.8, duration: 2200, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      scene.time.addEvent({ delay: 620, loop: true, callback: () => {
        if (!scene.sys.isActive || !scene.sys.isActive() || scene.areaId !== 'caves' || !questDone('embers')) return;
        if ((scene.fxp || []).length > 110) return;
        const v = scene.cameras.main.worldView;
        const forgeNear = 458 > v.x - 30 && 458 < v.right + 30, archNear = G.flags.boss2 && 880 > v.x - 60 && 880 < v.right + 60;
        if (!forgeNear && !archNear) return;
        const useArch = archNear && (!forgeNear || Math.random() < 0.4);
        const x = useArch ? 880 + rnd(-14, 14) : 458 + rnd(-7, 7), y = useArch ? rnd(268, 292) : rnd(226, 236);
        scene.addFx({ x, y, tex: 'spark', tint: Phaser.Utils.Array.GetRandom([0xffb347, 0xffd27a, 0xff8a3a]), vx: rnd(-4, 6), vy: -rnd(10, 22), sway: 5, swf: 0.003, life: rnd(900, 1600), s0: 1.1, s1: 0.25, a0: 0.9, a1: 0, d: 897 });
        S.count.embers++;
      } });
    } else if (id === 'yard') {
      const Y = S.y = { trial: [], boss2: [] };
      // champion pennants after Hask's Trial, and two more once the Warden falls.
      // They stand in the visible arena entrance below the top HUD row, flanking the central path.
      [[352, 0xffd27a], [448, 0xffd27a]].forEach(([x, col], i) => {
        const y = 150, im = addImg(scene, x, y, 's18_banner', { oy: 1, depth: y + 0.3 + i * 0.01, tint: col, hidden: true });
        scene.tweens.add({ targets: im, angle: 5, duration: 860 + i * 140, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        Y.trial.push(im);
      });
      [[322, 0xb84a3e], [478, 0xb84a3e]].forEach(([x, col], i) => {
        const y = 150, im = addImg(scene, x, y, 's18_banner', { oy: 1, depth: y + 0.3 + i * 0.01, tint: col, hidden: true });
        scene.tweens.add({ targets: im, angle: 5, duration: 980 + i * 130, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        Y.boss2.push(im);
      });
    }
    clearEntrances(scene);
  }

  /* ---------- key + live application ---------- */
  function areaKey(scene) {
    const b1 = !!G.flags.boss1, b2 = !!G.flags.boss2;
    switch (scene.areaId) {
      case 'village': return (b1 ? '1' : '0') + (b2 ? '1' : '0') + (questDone('glow') ? '1' : '0') + (allQuests() ? '1' : '0');
      case 'forest': return b1 ? '1' : '0';
      case 'ruins': return (questDone('pearls') ? '1' : '0') + (b2 ? '1' : '0');
      case 'caves': return (questDone('embers') ? '1' : '0') + (b2 ? '1' : '0');
      case 'yard': return (questDone('trial') ? '1' : '0') + (b2 ? '1' : '0');
    }
    return '';
  }

  function applyScene(scene, force) {
    const S = scene && scene.s20; if (!S) return;
    const key = areaKey(scene); if (!force && key === S.key) return;
    S.key = key;
    const b1 = !!G.flags.boss1, b2 = !!G.flags.boss2, glow = questDone('glow');
    if (scene.areaId === 'village' && S.v) {
      const V = S.v, show = (arr, on) => arr.forEach(im => { if (im && im.active) im.setVisible(!!on); });
      show(V.wellFlowers, b1);
      show(V.pondLilies, b1);
      show(V.pondGlints, b2);
      show(V.garland, b1 && b2);
      show(V.shrineFlowers, allQuests());
      const mid = 252 + Math.sin(0.5 * Math.PI) * 10;
      if (V.rope) {
        V.rope.clear();
        if (b1 && b2) {
          V.rope.lineStyle(1.3, 0x5a4632, 0.85);
          V.rope.beginPath();
          for (let i = 0; i <= 12; i++) { const t = i / 12, x = 332 + t * 138, y = 252 + Math.sin(t * Math.PI) * 10; if (i === 0) V.rope.moveTo(x, y); else V.rope.lineTo(x, y); }
          V.rope.strokePath();
        }
      }
      V.doorGlow.forEach(im => { if (!im || !im.active) return; im.setVisible(glow || b2); im.setAlpha(b2 ? 0.17 : 0.11); });
    } else if (scene.areaId === 'forest' && S.f) {
      S.f.flowers.forEach(im => { if (im && im.active) im.setVisible(b1); });
      if (S.f.halo && S.f.halo.active) S.f.halo.setVisible(b1);
    } else if (scene.areaId === 'ruins' && S.r) {
      S.r.lamp.forEach(im => { if (im && im.active) im.setVisible(questDone('pearls')); });
      S.r.lilies.forEach(im => { if (im && im.active) im.setVisible(b2); });
    } else if (scene.areaId === 'caves' && S.c) {
      S.c.forge.forEach(im => { if (im && im.active) im.setVisible(questDone('embers')); });
      if (S.c.archHalo && S.c.archHalo.active) S.c.archHalo.setVisible(b2);
    } else if (scene.areaId === 'yard' && S.y) {
      S.y.trial.forEach(im => { if (im && im.active) im.setVisible(questDone('trial')); });
      S.y.boss2.forEach(im => { if (im && im.active) im.setVisible(b2); });
    }
  }

  /* ---------- hooks ---------- */
  const prevCreate = P.create;
  P.create = function () {
    this.s20 = null; this.s20Next = 0;
    prevCreate.call(this);
    buildScene(this);
    applyScene(this, true);
  };

  const prevMood = P.s18ApplyMood;
  P.s18ApplyMood = function (force) {
    const r = prevMood.call(this, force);
    if (this.s20) applyScene(this, force);
    return r;
  };

  const prevUpdate = P.update;
  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    if (this.s20 && time > (this.s20Next || 0)) { this.s20Next = time + 350; applyScene(this, false); }
  };

  const prevInteract = P.interact;
  P.interact = function (o) {
    if (o && o.kind === 'sign') {
      const lines = s20SignLines(o.title, o.lines);
      if (lines) { UI.say(o.title, lines); return; }
    }
    return prevInteract.call(this, o);
  };

  /* =====================================================================================
     4. INTROSPECTION + PUBLIC INFO
     ===================================================================================== */
  function visibleCount(arr) { return (arr || []).filter(im => im && im.active && im.visible).length; }
  function describe(scene) {
    const S = scene && scene.s20; if (!S) return null;
    const out = { area: S.area, key: S.key, treesCleared: scene.s20TreesCleared || 0, counters: Object.assign({}, S.count) };
    if (S.v) out.village = { wellFlowers: visibleCount(S.v.wellFlowers), pondLilies: visibleCount(S.v.pondLilies), pondGlints: visibleCount(S.v.pondGlints), garland: visibleCount(S.v.garland), garlandRope: !!(S.v.rope && S.v.rope.commandBuffer && S.v.rope.commandBuffer.length), shrineFlowers: visibleCount(S.v.shrineFlowers), doorGlow: visibleCount(S.v.doorGlow), doorGlowAlpha: S.v.doorGlow[0] ? S.v.doorGlow[0].alpha : 0 };
    if (S.f) out.forest = { flowers: visibleCount(S.f.flowers), halo: !!(S.f.halo && S.f.halo.visible) };
    if (S.r) out.ruins = { lamp: visibleCount(S.r.lamp), lilies: visibleCount(S.r.lilies) };
    if (S.c) out.caves = { forge: visibleCount(S.c.forge), archHalo: !!(S.c.archHalo && S.c.archHalo.visible) };
    if (S.y) out.yard = { trial: visibleCount(S.y.trial), boss2: visibleCount(S.y.boss2) };
    return out;
  }

  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null;
        if (s && sc) {
          s.stage20 = describe(sc);
          s.stage20.timelineIntact = !!(window.AetherfallTimeline && window.AetherfallTimeline.exportForSequel && window.AetherfallTimeline.endingIds && window.AetherfallTimeline.endingIds.length === 4);
        }
        return s;
      } }); }
    flow.version = '2.0';
  }

  window.AetherfallStage20 = {
    version: '2.0',
    signs: ['Notice Board', 'Old Waystone', 'The Sealed Gate', 'Cold Forge'],
    describe: describe, signLines: s20SignLines, loreLine: s20LoreLine, afterLines: s20After,
    areaKey: areaKey,
    features: ['village evolution', 'location reactions', 'progress-aware signs', 'dynamic quest epilogues', 'state barks', 'entrance tree cleanup']
  };
})();
