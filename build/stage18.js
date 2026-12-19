/* =====================================================================================
   AETHERFALL - STAGE 18: LIVING WORLD & ENVIRONMENTAL INTERACTION
   Loaded after Stage 17. It deepens the five existing areas (village, forest, ruins,
   caves, yard) with NPC routines, reactive dialogue, gardens, interactive environment
   objects, ambient effects, shrine tablets and optional finds/seals.
   No new region, boss, quest, map or base save field is added. New optional progress
   is stored in G.flags with an "s18_" prefix so older saves keep working.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallStage18) return; window.__aetherfallStage18 = true;
  const P = Game.prototype, TAU = Math.PI * 2, ADD = Phaser.BlendModes.ADD;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const questDone = id => !!(G.quests && G.quests[id] && G.quests[id].s === 'done');
  const rnd = (a, b) => a + Math.random() * (b - a);

  /* ---------- art helper: every texture is cached once and reused on scene restarts ---------- */
  function mkTex(scene, key, w, h, draw) {
    const T = scene.textures; if (T.exists(key)) return;
    const c = T.createCanvas(key, w, h), x = c.getContext();
    x.imageSmoothingEnabled = true; x.lineJoin = 'round'; x.lineCap = 'round';
    draw(x, w, h); c.refresh();
  }

  /* ---------- 1. STAGE 18 ART ---------- */
  function drawGarden(x, ripe, herb) {
    // shadow + timber frame
    x.fillStyle = 'rgba(14,22,14,.28)'; x.beginPath(); x.ellipse(36, 40, 33, 4.4, 0, 0, TAU); x.fill();
    x.fillStyle = '#5b3d28'; x.fillRect(3, 11, 66, 26); x.fillStyle = '#8d6844'; x.fillRect(5, 13, 62, 22);
    x.fillStyle = '#a37b52'; x.fillRect(5, 13, 62, 1.6); x.fillStyle = '#4a3020'; x.fillRect(5, 33, 62, 2);
    x.fillStyle = '#4a3524'; x.fillRect(8, 15, 56, 18);
    x.fillStyle = '#5b422c'; x.fillRect(10, 18, 52, 3); x.fillRect(10, 24, 52, 3); x.fillRect(10, 30, 52, 2);
    // soil speckles
    x.fillStyle = 'rgba(30,20,12,.35)'; [[14, 22], [34, 17], [52, 22], [24, 29], [58, 27], [44, 31]].forEach(([px, py]) => x.fillRect(px, py, 2, 1.2));
    for (let r = 0; r < 3; r++) for (let c = 0; c < 5; c++) {
      const px = 14 + c * 11 + (r % 2 ? 4 : 0), py = 19 + r * 6;
      if (herb) {
        // bushy herbs: soft leaf clusters with tiny blossoms when ripe
        x.fillStyle = ripe ? '#4f9a56' : '#3f7f4a'; x.beginPath(); x.arc(px, py, 3.4, 0, TAU); x.fill();
        x.fillStyle = ripe ? '#86cf74' : '#68a85f'; x.beginPath(); x.arc(px - 1, py - 1, 1.9, 0, TAU); x.fill();
        if (ripe) { x.fillStyle = c % 2 ? '#ffe08a' : '#d8c8ff'; x.beginPath(); x.arc(px + 1.4, py - 2.2, 1.1, 0, TAU); x.fill(); }
      } else if (ripe) {
        // ripe vegetables: big cabbages, carrots and a few flowers
        x.fillStyle = '#3f8a4f'; x.beginPath(); x.arc(px, py, 3.8, 0, TAU); x.fill();
        x.fillStyle = '#7bc46c'; x.beginPath(); x.arc(px - 1, py - 1, 2.3, 0, TAU); x.fill();
        x.fillStyle = '#d8893a'; x.beginPath(); x.arc(px + 1.6, py + 1.5, 1.5, 0, TAU); x.fill();
        if (c === 2 && r === 1) { x.fillStyle = '#ffd36a'; x.beginPath(); x.arc(px - 3, py - 3, 1.3, 0, TAU); x.fill(); }
      } else {
        // young sprouts
        x.fillStyle = '#4f8a52'; x.beginPath(); x.ellipse(px - 1.2, py, 1.7, 1, -0.5, 0, TAU); x.fill();
        x.fillStyle = '#6fae62'; x.beginPath(); x.ellipse(px + 1.2, py - 0.5, 1.7, 1, 0.5, 0, TAU); x.fill();
      }
    }
    // tiny corner pegs
    x.fillStyle = '#d0a16c'; x.fillRect(4, 11, 2.4, 5); x.fillRect(66, 11, 2.4, 5);
  }

  function buildArt(scene) {
    mkTex(scene, 's18_garden', 72, 44, (x) => drawGarden(x, false, false));
    mkTex(scene, 's18_garden_g', 72, 44, (x) => drawGarden(x, true, false));
    mkTex(scene, 's18_herb', 72, 44, (x) => drawGarden(x, false, true));
    mkTex(scene, 's18_herb_g', 72, 44, (x) => drawGarden(x, true, true));

    mkTex(scene, 's18_barrel', 20, 26, (x) => { // oak barrel with iron hoops
      x.fillStyle = 'rgba(14,22,14,.3)'; x.beginPath(); x.ellipse(10, 24, 8, 2.4, 0, 0, TAU); x.fill();
      x.fillStyle = '#6e4c30'; x.beginPath(); x.ellipse(10, 21.5, 7.2, 2.6, 0, 0, TAU); x.fill();
      x.fillStyle = '#8a6240'; x.fillRect(3, 6, 14, 17);
      x.fillStyle = '#a67c52'; x.fillRect(4.5, 6, 2.4, 17); x.fillStyle = 'rgba(40,26,14,.35)'; x.fillRect(12.5, 6, 2.4, 17);
      x.fillStyle = '#8a6240'; x.beginPath(); x.ellipse(10, 6, 7, 2.6, 0, 0, TAU); x.fill();
      x.fillStyle = '#5b3d26'; x.beginPath(); x.ellipse(10, 6, 5.4, 1.8, 0, 0, TAU); x.fill();
      x.fillStyle = '#4a4f5a'; x.fillRect(3, 10, 14, 2); x.fillRect(3, 18, 14, 2); x.fillStyle = '#7c8492'; x.fillRect(4, 10.4, 12, 0.7);
    });
    mkTex(scene, 's18_crate', 26, 24, (x) => { // apple crate
      x.fillStyle = 'rgba(14,22,14,.3)'; x.beginPath(); x.ellipse(13, 22, 11, 2.6, 0, 0, TAU); x.fill();
      x.fillStyle = '#6b4a2f'; x.fillRect(2, 8, 22, 14); x.fillStyle = '#93704a'; x.fillRect(4, 10, 18, 10);
      x.fillStyle = '#a88358'; x.fillRect(2, 8, 22, 2.2); x.fillRect(2, 19, 22, 2.2);
      x.strokeStyle = '#6b4a2f'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(5, 11); x.lineTo(21, 19); x.moveTo(21, 11); x.lineTo(5, 19); x.stroke();
      x.fillStyle = '#c55a4c'; [[8, 7], [12, 5.6], [15.6, 6.8], [18.6, 5.4]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 2.5, 0, TAU); x.fill(); });
      x.fillStyle = '#e08a6a'; [[7.2, 6.2], [11.4, 4.9], [17.8, 4.7]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 0.9, 0, TAU); x.fill(); });
      x.fillStyle = '#4f8a52'; x.beginPath(); x.ellipse(14, 5, 1.6, 0.9, 0.4, 0, TAU); x.fill();
    });
    mkTex(scene, 's18_basket', 22, 15, (x) => { // woven basket
      x.fillStyle = 'rgba(14,22,14,.26)'; x.beginPath(); x.ellipse(11, 13, 9, 2, 0, 0, TAU); x.fill();
      x.fillStyle = '#a37a4b'; x.beginPath(); x.ellipse(11, 8, 9, 5.5, 0, 0, TAU); x.fill();
      x.fillStyle = '#c49a66'; x.beginPath(); x.ellipse(11, 6.6, 8.4, 3, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(90,58,30,.5)'; x.lineWidth = 0.9; x.beginPath(); x.moveTo(4, 9); x.lineTo(18, 9); x.moveTo(7, 11.4); x.lineTo(15, 11.4); x.stroke();
      x.fillStyle = '#ffd36a'; [[7, 5.2], [11, 4.2], [14.6, 5]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 1.6, 0, TAU); x.fill(); });
      x.fillStyle = '#ff9ab8'; [[9, 4.4], [13, 4.6]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 1.2, 0, TAU); x.fill(); });
    });
    mkTex(scene, 's18_plaque', 24, 28, (x) => { // small shrine tablet
      x.fillStyle = 'rgba(8,16,20,.3)'; x.beginPath(); x.ellipse(12, 25, 9, 2.6, 0, 0, TAU); x.fill();
      x.fillStyle = '#3f4c53'; x.fillRect(5, 24, 14, 3);
      x.fillStyle = '#4e5f68'; x.beginPath(); x.moveTo(4, 22); x.lineTo(5, 6); x.lineTo(8, 2); x.lineTo(16, 2); x.lineTo(19, 6); x.lineTo(20, 22); x.closePath(); x.fill();
      x.fillStyle = '#6d838d'; x.beginPath(); x.moveTo(6, 21); x.lineTo(7, 7); x.lineTo(9, 4); x.lineTo(11, 4); x.lineTo(9, 8); x.lineTo(8, 21); x.closePath(); x.fill();
      x.fillStyle = '#8fa9b2'; x.beginPath(); x.moveTo(15, 21); x.lineTo(17, 8); x.lineTo(18.6, 7.4); x.lineTo(18, 21); x.closePath(); x.fill();
      x.strokeStyle = '#9fe8ff'; x.lineWidth = 1.2; x.beginPath(); x.moveTo(12, 7); x.lineTo(15, 11); x.lineTo(12, 15); x.lineTo(9, 11); x.closePath(); x.stroke();
      x.fillStyle = '#d6f8ff'; x.beginPath(); x.arc(12, 11, 1.2, 0, TAU); x.fill();
      x.fillStyle = 'rgba(30,44,52,.7)'; x.fillRect(9, 18, 6, 1); x.fillRect(10, 20, 4, 0.8);
    });
    mkTex(scene, 's18_sealstone', 40, 36, (x) => { // carved pedestal with a rune socket
      x.fillStyle = 'rgba(6,12,14,.34)'; x.beginPath(); x.ellipse(20, 32, 16, 4.4, 0, 0, TAU); x.fill();
      x.fillStyle = '#3a4750'; x.fillRect(6, 27, 28, 6); x.fillStyle = '#5f747e'; x.fillRect(8, 25, 24, 4);
      x.fillStyle = '#7d939d'; x.fillRect(9, 25, 22, 1.2);
      x.fillStyle = '#46555f'; x.beginPath(); x.moveTo(10, 25); x.lineTo(12, 10); x.lineTo(16, 5); x.lineTo(24, 5); x.lineTo(28, 10); x.lineTo(30, 25); x.closePath(); x.fill();
      x.fillStyle = '#627984'; x.beginPath(); x.moveTo(12.6, 24); x.lineTo(14.4, 11); x.lineTo(17, 7.4); x.lineTo(19, 7.4); x.lineTo(16, 12); x.lineTo(15, 24); x.closePath(); x.fill();
      x.fillStyle = '#8ea7b1'; x.beginPath(); x.moveTo(20, 24); x.lineTo(20, 12); x.lineTo(23, 8); x.lineTo(25, 10); x.lineTo(26, 24); x.closePath(); x.fill();
      x.fillStyle = '#2a343b'; x.beginPath(); x.ellipse(20, 13, 7, 4.6, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(160,230,255,.55)'; x.lineWidth = 1.1; x.beginPath(); x.ellipse(20, 13, 7, 4.6, 0, 0, TAU); x.stroke();
      x.fillStyle = '#33424b'; x.fillRect(13, 21, 3, 1.2); x.fillRect(24, 21, 3, 1.2);
      x.fillStyle = '#5a8f7c'; [[10, 20, 3, 1.6], [29, 17, 2.6, 1.4]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.3, 0, TAU); x.fill(); });
    });
    mkTex(scene, 's18_vent', 28, 22, (x) => { // basalt crack with warm inner glow
      x.fillStyle = 'rgba(6,4,6,.35)'; x.beginPath(); x.ellipse(14, 19, 11, 3, 0, 0, TAU); x.fill();
      x.fillStyle = '#2b2730'; x.beginPath(); x.moveTo(2, 19); x.lineTo(5, 11); x.lineTo(11, 8); x.lineTo(15, 11); x.lineTo(19, 6); x.lineTo(25, 12); x.lineTo(26, 19); x.closePath(); x.fill();
      x.fillStyle = '#443c48'; x.beginPath(); x.moveTo(5, 17); x.lineTo(7, 12); x.lineTo(12, 10); x.lineTo(14, 13); x.lineTo(11, 16); x.closePath(); x.fill();
      x.fillStyle = '#ff8a3a'; x.beginPath(); x.moveTo(12, 17); x.lineTo(14, 10); x.lineTo(16, 12); x.lineTo(17, 17); x.closePath(); x.fill();
      x.fillStyle = '#ffd27a'; x.beginPath(); x.moveTo(13.4, 16.4); x.lineTo(14.4, 12); x.lineTo(15.2, 13.4); x.lineTo(15.6, 16.4); x.closePath(); x.fill();
      const gr = x.createRadialGradient(14.4, 13, 0, 14.4, 13, 11); gr.addColorStop(0, 'rgba(255,150,70,.35)'); gr.addColorStop(1, 'rgba(255,150,70,0)'); x.fillStyle = gr; x.beginPath(); x.arc(14.4, 13, 11, 0, TAU); x.fill();
      x.fillStyle = '#ffb347'; [[9, 12], [21, 14]].forEach(([px, py]) => x.fillRect(px, py, 1.4, 1.4));
    });
    mkTex(scene, 's18_bell', 22, 38, (x) => { // yard bell on a timber post
      x.fillStyle = 'rgba(12,20,14,.3)'; x.beginPath(); x.ellipse(11, 35, 9, 2.6, 0, 0, TAU); x.fill();
      x.fillStyle = '#4a3525'; x.fillRect(9, 14, 4, 21); x.fillStyle = '#7d5a3c'; x.fillRect(10, 15, 1.2, 19);
      x.fillStyle = '#6b4a31'; x.fillRect(4, 32, 14, 3.4); x.fillStyle = '#8d6644'; x.fillRect(5, 32, 12, 1.1);
      x.fillStyle = '#5a3f2b'; x.fillRect(4, 10, 14, 3.6); x.fillStyle = '#8a6546'; x.fillRect(5, 10.4, 12, 1);
      x.fillStyle = '#3e2c1e'; x.fillRect(10.4, 13, 1.2, 2.6);
      // bell body
      x.fillStyle = '#b8862e'; x.beginPath(); x.moveTo(6, 20); x.quadraticCurveTo(4, 12, 11, 9.5); x.quadraticCurveTo(18, 12, 16, 20); x.lineTo(18, 22); x.lineTo(4, 22); x.closePath(); x.fill();
      x.fillStyle = '#e8bc58'; x.beginPath(); x.moveTo(8, 18); x.quadraticCurveTo(7.4, 13, 11, 11); x.quadraticCurveTo(10, 14, 10.6, 19); x.closePath(); x.fill();
      x.fillStyle = '#8a6420'; x.fillRect(4, 21, 14, 1.8);
      x.fillStyle = '#5c4218'; x.beginPath(); x.arc(11, 23.4, 1.8, 0, TAU); x.fill();
      // red ribbon and clapper pull
      x.fillStyle = '#b84a3e'; x.fillRect(10, 25, 2, 8); x.fillStyle = '#e0786a'; x.fillRect(10, 25, 0.8, 8);
      x.fillStyle = '#e8bc58'; x.beginPath(); x.arc(11, 34, 1.6, 0, TAU); x.fill();
    });
    mkTex(scene, 's18_banner', 16, 28, (x) => { // flutter pennant (white = tinted at runtime)
      x.strokeStyle = '#6b4a31'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(2, 1); x.lineTo(2, 27); x.stroke();
      x.fillStyle = '#ffffff'; x.beginPath(); x.moveTo(3, 2); x.lineTo(15, 5); x.lineTo(11, 9); x.lineTo(15, 13); x.lineTo(11, 17); x.lineTo(14, 21); x.lineTo(3, 23); x.closePath(); x.fill();
      x.fillStyle = 'rgba(0,0,0,.16)'; x.beginPath(); x.moveTo(3, 15); x.lineTo(14, 18); x.lineTo(3, 23); x.closePath(); x.fill();
      x.fillStyle = 'rgba(255,255,255,.55)'; x.fillRect(4, 6, 5, 1.2); x.fillRect(4, 10, 3.6, 1);
      x.fillStyle = '#d8c8a0'; x.fillRect(1, 1, 3, 3);
    });
    mkTex(scene, 's18_blossom', 28, 20, (x) => { // flowering shrub (village blooms after the Gloomroot falls)
      x.fillStyle = 'rgba(12,22,16,.28)'; x.beginPath(); x.ellipse(14, 17, 12, 3, 0, 0, TAU); x.fill();
      x.fillStyle = '#3a7a48'; [[6, 12, 5], [12, 9, 6], [19, 11, 5.4], [23, 14, 3.6], [3, 15, 3.4]].forEach(([px, py, r]) => { x.beginPath(); x.arc(px, py, r, 0, TAU); x.fill(); });
      x.fillStyle = '#5aa862'; [[7, 10.4, 3], [13, 7.4, 3.6], [19, 9.4, 3.2]].forEach(([px, py, r]) => { x.beginPath(); x.arc(px, py, r, 0, TAU); x.fill(); });
      x.fillStyle = '#ffd36a'; [[6, 8.6], [12, 5.6], [17.6, 6.4], [22, 11.4]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 1.9, 0, TAU); x.fill(); });
      x.fillStyle = '#ff9ab8'; [[9.4, 7.2], [15.4, 5.2], [20.4, 9.4], [4.6, 12.4]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 1.6, 0, TAU); x.fill(); });
      x.fillStyle = '#fff3c4'; [[8.6, 7.0], [14.6, 5.0], [19.6, 9.2]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 0.7, 0, TAU); x.fill(); });
    });
  }

  /* ---------- 2. SHARED WORLD HELPERS ---------- */
  function clearDecor(scene, x, y, r) {
    if (scene.trees) {
      const removed = new Set();
      scene.trees.getChildren().slice().forEach(t => { if (Phaser.Math.Distance.Between(t.x, t.y, x, y) < r) { scene.trees.remove(t, true, true); removed.add(t); } });
      if (removed.size && scene.treeL) scene.treeL = scene.treeL.filter(tr => !removed.has(tr.t));
    }
    if (scene.tufts) for (let i = scene.tufts.length - 1; i >= 0; i--) { const u = scene.tufts[i]; if (Phaser.Math.Distance.Between(u.x, u.y, x, y) < r * 0.7) { if (u.im && u.im.active) u.im.destroy(); scene.tufts.splice(i, 1); } }
    if (scene.crit) for (let i = scene.crit.length - 1; i >= 0; i--) { const c = scene.crit[i]; if (Phaser.Math.Distance.Between(c.x, c.y, x, y) < r * 0.55) { if (c.im && c.im.active) c.im.destroy(); if (c.sh && c.sh.active) c.sh.destroy(); scene.crit.splice(i, 1); } }
  }
  function addSolid(scene, x, y, w, h) {
    const r = scene.add.rectangle(x, y, w, h, 0x000000, 0).setVisible(false);
    scene.physics.add.existing(r, true);
    scene.s18Solids.push(r);
    [scene.player, scene.enemies, scene.npcs].forEach(grp => { if (grp) scene.physics.add.collider(grp, r); });
    return r;
  }
  function glowSpot(scene, x, y, tint, scale, a0, dur, depth) {
    const gl = scene.add.image(x, y, 'lf_glow').setBlendMode(ADD).setTint(tint).setScale(scale).setAlpha(a0).setDepth(depth === undefined ? y : depth);
    scene.tweens.add({ targets: gl, alpha: Math.min(1, a0 * 1.5), scale: scale * 1.14, duration: dur || 1300, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    return gl;
  }
  function addReact(scene, id, x, y, label, cd, fn) {
    scene.pois.push({ kind: 's18react', id, x, y, label, _cd: cd || 1500, _next: 0 });
    scene.s18React[id] = fn;
  }
  function puff(scene, x, y, n, tint, sc) {
    if (!scene.addFx) return;
    for (let i = 0; i < n; i++) scene.addFx({ x: x + rnd(-9, 9), y: y + rnd(-3, 3), tex: 'lf_soft', tint, vy: -rnd(7, 24), vx: rnd(-16, 16), life: rnd(600, 1100), s0: 0.25, s1: sc || 0.95, a0: 0.42, a1: 0, d: y + 2 });
  }
  function riseGlow(scene, x, y, n, tint) {
    if (!scene.addFx) return;
    for (let i = 0; i < n; i++) scene.addFx({ x: x + rnd(-9, 9), y: y + rnd(-4, 4), tex: 'lf_glow', add: 1, tint, vy: -rnd(12, 30), vx: rnd(-10, 10), sway: 4, life: rnd(520, 900), s0: 0.55, s1: 0.12, a0: 0.85, a1: 0, d: y + 3 });
  }
  function bubbles(scene, x, y, n, tint) {
    if (!scene.addFx) return;
    for (let i = 0; i < n; i++) scene.addFx({ x: x + rnd(-14, 14), y: y + rnd(-4, 4), tex: 'lf_bubble', tint, vy: -rnd(10, 22), vx: rnd(-6, 6), sway: 3, life: rnd(700, 1300), s0: 0.6, s1: 1.2, a0: 0.85, a1: 0, d: y + 3 });
  }
  function addSpawner(scene, every, fn) {
    if (!scene.spawners) return;
    scene.spawners.push({ every, fn, next: scene.time.now + 300 + Math.random() * every });
  }
  function sparkleBurst(scene, x, y, col) {
    scene.sparks(x, y, col, 12, 32);
    scene.ringFx(x, y, col, 30, true);
  }
  function rewardText(scene, rew, got) {
    if (rew.gold) { G.gold += rew.gold; got.push(rew.gold + ' gold'); }
    Object.keys(rew.items || {}).forEach(k => { G.items[k] = (G.items[k] || 0) + rew.items[k]; got.push(rew.items[k] + 'x ' + ITEMS[k].n); });
  }

  /* ---------- 3. DATA: SEALS (element puzzles), FINDS (optional discoveries), PLAQUES, ROUTINES ---------- */
  const SEALS18 = {
    forest: { id: 'rootseal', x: 1080, y: 650, el: 'earth', title: 'Rootsealed Cache', label: 'Touch the rootsealed stone', hint: 'The rune smells of damp loam. Earth might wake it.', rew: { gold: 45, items: { tonic: 1 } },
      lines: ['Loam-green runes drink in the Earth sigil. The lid of the old cache stone grinds open.', 'Inside, wrapped in oiled bark: a tonic and 45 gold, set aside for a traveller who could wake the roots.'] },
    ruins: { id: 'tideseal', x: 700, y: 580, el: 'water', title: 'Tidebound Cache', label: 'Touch the tidebound stone', hint: 'Blue water-runes shimmer on the socket. Water might wake them.', rew: { gold: 50, items: { tonic: 1 } },
      lines: ['The socket fills with a thin film of water that defies the air. The cache stone opens.', 'Inside: a tonic and 50 gold, sealed away by the Tide Observers before the drowning.'] },
    caves: { id: 'emberseal', x: 950, y: 200, el: 'fire', title: 'Emberbound Cache', label: 'Touch the emberbound stone', hint: 'Ember-runes glow in the socket. Fire would wake them.', rew: { gold: 55, items: { potion: 1 } },
      lines: ['Ember-runes flare white-hot and the cache stone cracks neatly down its seam.', 'Inside: a potion and 55 gold, still warm from the vent beneath the floor.'] }
  };
  const FINDS18 = {
    village: [{ id: 'button_tin', x: 752, y: 474, title: 'Lost Button Tin', label: 'Open the lost button tin', rew: { gold: 20, items: { potion: 1 } },
      lines: ['A dented tin sits in the grass beside the waystone, half hidden by clover.', 'Inside: a sealed potion, 20 gold in old coins, and a child\'s collection of bright buttons. Someone will miss this.'] }],
    forest: [{ id: 'moss_pouch', x: 1030, y: 96, title: 'Mossbound Pouch', label: 'Open the mossbound pouch', rew: { gold: 30, items: { potion: 1 } },
      lines: ['A waxed pouch lies wedged between two roots, green with moss but dry inside.', 'Inside: a sealed potion and 30 gold. A scrap of paper reads: "For the next Wellkeeper through."'] }],
    ruins: [{ id: 'tide_locket', x: 70, y: 90, title: 'Tideworn Locket', label: 'Take the tideworn locket', rew: { gold: 35, items: { potion: 1 } },
      lines: ['A small silver locket lies in the wet grass, its chain long rusted away.', 'The clasp gives easily. Inside: a tiny portrait worn smooth, and 35 gold folded behind it.'] }],
    caves: [{ id: 'ash_satchel', x: 700, y: 90, title: 'Ash-covered Satchel', label: 'Open the ash-covered satchel', rew: { gold: 40, items: { tonic: 1 } },
      lines: ['A leather satchel sits against the basalt, dusted grey with ash.', 'Inside: a tonic and 40 gold, along with a miner\'s tally of ember seams that no longer exist.'] }],
    yard: [{ id: 'spar_token', x: 466, y: 444, title: 'Sparring Token', label: 'Pick up the sparring token', rew: { gold: 20, items: { potion: 1 } },
      lines: ['A brass token lies half buried in the sand, stamped with a crossed sword.', 'The back reads "ONE FREE BOUT". Beneath it: a potion and 20 gold tucked into the sand for safekeeping.'] }]
  };
  const ACCENT = { village: 0x9fe8ff, forest: 0xa8f0c0, ruins: 0x8fdcff, caves: 0xffb36a, yard: 0xffe4a0 };
  const PLAQUES = {
    village: { title: 'Shrine Tablet of Lumen Hollow', base: ['Four rings are cut into the stone: Fire, Water, Earth and Wind.', 'The words beneath are worn soft by generations of Wellkeepers: "Rest here. Remember the road."'] },
    forest: { title: 'Shrine Tablet of Whisperwood', base: ['A spiral leaf marks the tablet, older than Lumen Hollow itself.', 'The forest keeps its shrines clean. Moss has been brushed from the letters, though no hand is near.'] },
    ruins: { title: 'Shrine Tablet of the Sunken Ruins', base: ['The letters are half drowned and ringed with salt.', 'They read: "The Deep remembers every traveller who stops to listen."'] },
    caves: { title: 'Shrine Tablet of the Cinder Caverns', base: ['The tablet is warm, as if held near a hearth.', 'Scratched into the back: "The first Well was Fire. Keep it burning."'] }
  };
  const ROUTINES = {
    maren: { area: 'village', spot: [332, 310], act: 'bench', bubble: () => 'Watching the road from the bench…' },
    tobin: { area: 'village', spot: [552, 224], act: 'stall', bubble: () => questDone('glow') ? 'Polishing the Glowleaf lanterns…' : 'Arranging the stall wares…' },
    pip: { area: 'village', spot: [314, 332], act: 'chase', bubble: () => 'Chasing the chickens again…' },
    hask: { area: 'village', spot: [712, 300], act: 'watch', bubble: () => G.flags.boss1 ? 'Watching the east road. It is quiet now.' : 'Watching the east road.' },
    sera: { area: 'ruins', spot: [178, 364], act: 'study', bubble: () => 'Studying the tide marks on the shrine…' },
    ashe: { area: 'caves', spot: [446, 254], act: 'forge', bubble: () => G.flags.boss2 ? 'Hammering at the warm forge…' : 'Tapping at the cold anvil…' }
  };

  /* ---------- 4. SHRINE UPGRADES (all shrine areas) ---------- */
  function buildShrine(scene) {
    const A = scene.area; if (!A.shrine) return;
    const sx = A.shrine[0], sy = A.shrine[1], accent = ACCENT[scene.areaId] || 0x9fe8ff;
    scene.s18Accent = accent;
    // re-tint the Stage 16 shrine dressing (only objects within reach of the shrine, not chest runes)
    scene.children.list.forEach(o => {
      if (!o.texture || !o.active) return;
      const k = o.texture.key;
      if ((k === 's16_rune_ring' || k === 's16_rune') && Phaser.Math.Distance.Between(o.x, o.y, sx, sy) < 48) {
        if (o.setTint && o.tintTopLeft !== accent) o.setTint(accent);
      }
    });
    // two small wisps circle the shrine crown: quiet life that marks an active shrine
    const w1 = scene.add.image(sx, sy - 26, 'lf_glow').setBlendMode(ADD).setTint(accent).setScale(1.05).setAlpha(0.78).setDepth(sy + 9.2);
    const w2 = scene.add.image(sx, sy - 26, 'lf_glow').setBlendMode(ADD).setTint(0xffffff).setScale(0.62).setAlpha(0.6).setDepth(sy + 9.3);
    scene.s18Wisp.push({ im: w1, cx: sx, cy: sy - 28, rx: 22, ry: 7, sp: 1.1, ph: 0 }, { im: w2, cx: sx, cy: sy - 22, rx: 12, ry: 5, sp: -1.7, ph: 2.2 });
    // small stone tablet beside the dais (no collider, never blocks the shrine)
    const px = sx + 34, py = sy + 18;
    clearDecor(scene, px, py, 30); // keep random trees off the tablet prompt
    scene.add.image(px, py, 's18_plaque').setOrigin(0.5, 0.9).setDepth(py + 0.5);
    glowSpot(scene, px, py - 14, accent, 0.9, 0.18, 1700, py + 0.6);
    const Pq = PLAQUES[scene.areaId] || { title: 'Shrine Tablet', base: ['A small tablet marks this shrine.'] };
    scene.pois.push({ kind: 's18plaque', x: px, y: py + 2, label: 'Read the shrine tablet', title: Pq.title, lines: () => {
      const rests = G.flags.s18_rests || 0, cleaned = G.flags.boss1 || G.flags.boss2;
      const state = scene.areaId === 'village' ? (G.flags.boss2 ? 'Lanterns around the square burn steady and bright.' : G.flags.boss1 ? 'A ribbon of new blossom has been tied to the tablet.' : 'A single lantern waits beside it, ready for nightfall.')
        : scene.areaId === 'forest' ? (G.flags.boss1 ? 'The roots around the tablet are calm. New moss grows over the old scars.' : 'The roots nearby twitch, as if the forest is holding its breath.')
        : scene.areaId === 'ruins' ? (G.flags.boss1 ? 'Clean water beads along the letters instead of salt.' : 'The tablet is cold and slick with mist.')
        : (G.flags.boss2 ? 'The letters glow faintly amber, warm as a banked fire.' : 'Ash has settled into the carved letters.');
      return Pq.base.concat([state, 'The shrine remembers ' + rests + ' rest' + (rests === 1 ? '' : 's') + '.' + (cleaned ? ' The wells near this place feel lighter.' : '')]);
    } });
  }

  /* ---------- 5. VILLAGE: gardens, market details, blossom moods ---------- */
  function buildVillage(scene) {
    const M = scene.s18Mood;
    // --- garden beds ---
    const gardens = [
      { id: 'veg', x: 268, y: 472, key: 's18_garden', gkey: 's18_garden_g', title: 'Vegetable Garden',
        lines: () => G.flags.boss1
          ? ['Neat rows of cabbages, carrots and beans. The soil feels calm since the Gloomroot fell, and the cabbages have doubled in size.', 'A small painted sign reads: "Please do not feed Pip\'s chickens."']
          : ['Neat rows of young cabbages and carrots. The leaves tremble in the breeze.', 'A small painted sign reads: "Please do not feed Pip\'s chickens."'] },
      { id: 'herb', x: 716, y: 118, key: 's18_herb', gkey: 's18_herb_g', title: 'Herb Garden',
        lines: () => G.flags.boss1
          ? ['Sweetmint, lantern-sage and moon-thyme grow in careful rows. Since the forest was cleansed, the herbs have come in strong and bright.', 'Maren\'s neat tag reads: "For the shrine, for the sick, and for stew."']
          : ['Sweetmint, lantern-sage and moon-thyme grow in careful rows. The scent is sharp and clean.', 'Maren\'s neat tag reads: "For the shrine, for the sick, and for stew."'] }
    ];
    gardens.forEach(g => {
      clearDecor(scene, g.x, g.y, 40);
      const im = scene.add.image(g.x, g.y, g.key).setOrigin(0.5, 0.92).setDepth(g.y);
      addSolid(scene, g.x, g.y - 12, 56, 26);
      scene.pois.push({ kind: 's18garden', x: g.x, y: g.y + 10, label: g.id === 'veg' ? 'Inspect the vegetable garden' : 'Inspect the herb garden', title: g.title, lines: g.lines });
      M.gardens.push({ im, key: g.key, gkey: g.gkey });
    });

    // --- market stall dressing around Tobin's awning (no colliders, all behind or beside the stall) ---
    scene.add.image(514, 188, 's18_barrel').setOrigin(0.5, 0.92).setDepth(188);
    scene.add.image(602, 198, 's18_crate').setOrigin(0.5, 0.92).setDepth(198);
    scene.add.image(604, 214, 's18_basket').setOrigin(0.5, 0.92).setDepth(214);
    scene.add.image(528, 212, 's18_basket').setOrigin(0.5, 0.92).setDepth(212);
    scene.pois.push({ kind: 's18market', x: 506, y: 202, label: 'Browse the market goods', title: 'Tobin\'s Market Stall', lines: () => {
      if (questDone('glow')) return ['Glowleaf lanterns hang beneath the awning, bright as noon even in daylight.', 'Tobin\'s chalk board: "Oil restored! Prices absolutely unchanged. Mostly."'];
      if (G.flags.boss1) return ['Fresh coils of rope, bright root-vegetables and folded cloth now cover the counter.', 'A lantern hangs dark at the corner. The note beside it reads: "Oil short. See Tobin."'];
      return ['Baskets of root vegetables, a folded map of the Hollow and a row of unlit lanterns fill the counter.', 'A chalk board reads: "Oil short. Lanterns sold empty — sorry!"'];
    } });
    clearDecor(scene, 552, 198, 60);

    // --- village mood dressing: lanterns (after Glowleaf quest), blossoms + banners (after Gloomroot) ---
    const lanternPts = [[522, 160, 0xffd27a], [538, 154, 0xffb37a], [554, 151, 0xffe6a8], [570, 152, 0x9fe8ff], [584, 158, 0xffd27a]];
    lanternPts.forEach(([x, y, col], i) => {
      const im = scene.add.image(x, y, 'spark').setTint(col).setScale(1.9).setDepth(186).setAlpha(0.92).setVisible(false);
      glowSpot(scene, x, y, col, 1.5, 0.22, 900 + i * 90, 185);
      M.lanterns.push(im);
    });
    [[150, 300], [326, 480], [716, 352]].forEach(([x, y]) => {
      clearDecor(scene, x, y, 24);
      const im = scene.add.image(x, y, 's18_blossom').setOrigin(0.5, 0.9).setDepth(y).setVisible(false);
      M.blossoms.push(im);
    });
    [[760, 212, 0xb84a3e], [462, 480, 0x4a6f9a]].forEach(([x, y, col]) => {
      const im = scene.add.image(x, y, 's18_banner').setOrigin(0.5, 1).setTint(col).setDepth(y).setAlpha(0.55);
      scene.tweens.add({ targets: im, angle: 4, duration: 1400 + (x % 3) * 130, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      M.banners.push(im);
    });

    // --- drifting blossom petals once the forest is cleansed (spawner checks the flag live) ---
    addSpawner(scene, 1500, () => {
      if (!G.flags.boss1) return;
      const v = scene.cameras.main.worldView, x = rnd(v.x - 20, v.right + 20), y = rnd(v.y, v.bottom);
      scene.addFx({ x, y, tex: 'lf_petal', tint: Phaser.Utils.Array.GetRandom([0xffc0d8, 0xffe27a, 0xffffff]), vx: rnd(6, 16), vy: rnd(10, 20), sway: 10, swf: rnd(0.002, 0.004), life: rnd(3500, 6000), a0: 0.9, a1: 0, rot: rnd(-2.5, 2.5), d: 898 });
    });
  }

  /* ---------- 6. FOREST: canopy shade, sun shafts, glowing mushrooms, hollow log, seal, find ---------- */
  function buildForest(scene) {
    // canopy shade blobs drift slowly on the ground plane
    [[250, 260, 6.5], [700, 170, 7.5], [980, 400, 6.8], [470, 610, 7.2], [1120, 540, 6.4]].forEach(([x, y, s], i) => {
      const im = scene.add.image(x, y, 'lf_soft').setTint(0x0a2a1a).setAlpha(0.1).setScale(s).setDepth(1.6);
      scene.tweens.add({ targets: im, x: x + 24, alpha: 0.055, duration: 5200 + i * 650, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    });
    // soft sun shafts between the trunks
    [[420, 300, 0.62], [900, 200, 0.55], [760, 500, 0.6]].forEach(([x, y, w], i) => {
      const im = scene.add.image(x, y, 'lf_soft').setTint(0xdfffc0).setAlpha(0.07).setScale(w, 3.4).setDepth(4).setBlendMode(ADD);
      scene.tweens.add({ targets: im, alpha: 0.035, x: x + 12, duration: 4200 + i * 700, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    });
    // interactive glowing mushroom clusters (Stage 16 art)
    clearDecor(scene, 360, 459, 44); clearDecor(scene, 880, 613, 44);
    addReact(scene, 'shroom_a', 360, 459, 'Brush the glowing mushrooms', 2000, function () {
      riseGlow(this, 360, 449, 8, 0x9fffe0); this.ringFx(360, 452, 0x8fffe0, 20, false);
      this.toast('The mushroom caps shiver, releasing a soft cloud of glowing spores.'); Sfx.swap();
    });
    addReact(scene, 'shroom_b', 880, 613, 'Brush the glowing mushrooms', 2000, function () {
      riseGlow(this, 880, 603, 8, 0x9fffe0); this.ringFx(880, 606, 0x8fffe0, 20, false);
      this.toast('Spores drift from the caps and glow like tiny lanterns.'); Sfx.swap();
    });
    // hollow fallen log
    addReact(scene, 'log', 770, 670, 'Knock on the fallen log', 1800, function () {
      puff(this, 770, 650, 4, 0xb59a70, 0.7); this.popup(770, 632, 'HOLLOW', '#e8d8b0', 12);
      this.toast('The fallen log answers with a deep, hollow knock.'); Sfx.deny();
    });
    glowSpot(scene, 770, 652, 0xffe2a4, 0.9, 0.1, 1900, 655); // faint hollow shimmer
    // ambient: spores near the clusters (only when on screen) + low drifting mist
    addSpawner(scene, 1000, () => {
      const v = scene.cameras.main.worldView, pts = [[360, 446], [880, 600]], q = pts[Math.random() < 0.5 ? 0 : 1];
      if (q[0] < v.x - 20 || q[0] > v.right + 20) return;
      scene.addFx({ x: q[0] + rnd(-10, 10), y: q[1], tex: 'lf_glow', add: 1, tint: 0x9fffe0, vy: -rnd(8, 18), vx: rnd(-4, 4), sway: 5, life: rnd(1400, 2400), s0: 0.34, s1: 0.08, a0: 0.7, a1: 0, d: q[1] + 4 });
    });
    addSpawner(scene, 1700, () => {
      const v = scene.cameras.main.worldView, x = rnd(v.x, v.right), y = rnd(v.y, v.bottom);
      scene.addFx({ x, y, tex: 'lf_soft', tint: 0xcfe8d0, vy: -3, vx: rnd(4, 10), life: rnd(4200, 6200), s0: 1.6, s1: 3.2, a0: 0.09, a1: 0, d: 895 });
    });
  }

  /* ---------- 7. RUINS: pool and brazier interactions, mist, seal, find ---------- */
  function envReact(scene, kind, x, y) {
    const el = scene.el;
    if (kind === 'pool') {
      if (el === 'fire') { puff(scene, x, y - 4, 6, 0xdfefff, 0.95); scene.ringFx(x, y, 0xdfefff, 20, false); scene.toast('Steam hisses up from the still pool.'); Sfx.deny(); }
      else if (el === 'water') { scene.ringFx(x, y, 0x9fe8ff, 34, true); bubbles(scene, x, y - 4, 6, 0xbfe8ff); scene.toast('The still pool answers with a bright, slow ring.'); Sfx.elem('water'); }
      else if (el === 'wind') { scene.ringFx(x, y, 0xeafff5, 28, false); scene.ringFx(x, y, 0xeafff5, 14, false); scene.toast('Wind stirs the surface into tiny silver ripples.'); Sfx.elem('wind'); }
      else { puff(scene, x, y, 3, 0x6a7a6a, 0.55); scene.ringFx(x, y, 0x8fdc5c, 16, false); scene.toast('A few motes of silt drift up from the bottom.'); Sfx.elem('earth'); }
    } else if (kind === 'brazier') {
      if (el === 'fire') { riseGlow(scene, x, y - 8, 8, 0x9fdcff); riseGlow(scene, x, y - 14, 3, 0xdff8ff); scene.ringFx(x, y - 4, 0x9fe8ff, 22, false); scene.toast('The blue flame leaps higher for a breath.'); Sfx.elem('fire'); }
      else if (el === 'water') { puff(scene, x, y - 8, 5, 0xdfefff, 0.8); scene.toast('The brazier hisses softly, its flame guttering blue.'); Sfx.deny(); }
      else if (el === 'wind') { scene.ringFx(x, y - 4, 0x9fe8ff, 24, false); riseGlow(scene, x, y - 10, 3, 0x9fdcff); scene.toast('The flame bends and dances in the wind.'); Sfx.elem('wind'); }
      else { puff(scene, x, y, 4, 0x8a9080, 0.6); scene.toast('Thin ash sifts down around the bowl.'); Sfx.elem('earth'); }
    }
  }
  function buildRuins(scene) {
    const pools = [[740, 133], [290, 563]];
    pools.forEach(([x, y]) => addReact(scene, 'pool_' + x, x, y, 'Touch the still pool', 1500, function () { envReact(this, 'pool', x, y); }));
    const braziers = [[420, 304], [610, 304]];
    braziers.forEach(([x, y]) => addReact(scene, 'brazier_' + x, x, y, 'Touch the blue brazier', 1500, function () { envReact(this, 'brazier', x, y); }));
    // extra ripple ambient on the pools (cheap: one ring per 1.4 s)
    addSpawner(scene, 1400, () => {
      const v = scene.cameras.main.worldView, q = pools[Math.random() < 0.5 ? 0 : 1];
      if (q[0] < v.x - 30 || q[0] > v.right + 30) return;
      scene.addFx({ x: q[0] + rnd(-14, 14), y: q[1] + rnd(-6, 6), tex: 'lf_ring', tint: 0xbfe8ff, vy: 0, life: 1500, s0: 0.35, s1: 1.5, a0: 0.6, a1: 0, d: q[1] + 2 });
    });
    // low blue mist and slow drips from the broken spire
    addSpawner(scene, 1500, () => {
      const v = scene.cameras.main.worldView, x = rnd(v.x, v.right), y = rnd(v.y, v.bottom);
      scene.addFx({ x, y, tex: 'lf_soft', tint: 0xbfe0ff, vx: rnd(5, 12), vy: -4, life: rnd(4200, 6400), s0: 1.8, s1: 3.4, a0: 0.08, a1: 0, d: 896 });
    });
    addSpawner(scene, 1600, () => {
      const v = scene.cameras.main.worldView;
      if (850 < v.x - 20 || 850 > v.right + 20) return;
      scene.addFx({ x: 850 + rnd(-10, 10), y: 214, tex: 'lf_bubble', tint: 0xbfe8ff, vy: rnd(24, 40), vx: rnd(-3, 3), life: 900, s0: 0.5, s1: 0.8, a0: 0.8, a1: 0, d: 896 });
    });
  }

  /* ---------- 8. CAVES: lava pools, steam vent, seal, find, ash ---------- */
  function drawLavaReact(scene, x, y) {
    const el = scene.el;
    if (el === 'water') { puff(scene, x, y - 6, 8, 0xdfe8f0, 1.15); scene.ringFx(x, y, 0xdfefff, 26, false); scene.toast('Steam billows off the lava pool. The air hisses and cools.'); Sfx.deny(); }
    else if (el === 'fire') { riseGlow(scene, x, y - 8, 9, 0xffb347); scene.ringFx(x, y, 0xffb347, 26, true); scene.toast('The lava surges warmly, throwing bright sparks.'); Sfx.elem('fire'); }
    else if (el === 'earth') { puff(scene, x, y - 2, 4, 0x5a4a44, 0.7); scene.sparks(x, y - 4, 0xffb347, 6, 22); scene.toast('The dark crust cracks and pops with fresh heat.'); Sfx.elem('earth'); }
    else { riseGlow(scene, x, y - 8, 6, 0xff8a3a); scene.ringFx(x, y, 0xffd27a, 20, false); scene.toast('Sparks swirl up from the pool in a hot little cyclone.'); Sfx.elem('wind'); }
  }
  function buildCaves(scene) {
    // pick up to two existing lava pools from the base decoration and make them interactive
    const lakes = scene.children.list.filter(o => o.texture && o.texture.key === 'lava' && o.active).slice(0, 2);
    lakes.forEach((o, i) => {
      if (Phaser.Math.Distance.Between(o.x, o.y, 500, 500) < 80) return; // keep the boss arena floor clear
      if (Phaser.Math.Distance.Between(o.x, o.y, 500, 8) < 70) return;
      glowSpot(scene, o.x, o.y, 0xff7a2a, 2.1, 0.14, 1400 + i * 240, 2.6);
      addReact(scene, 'lava' + i, o.x, o.y + 2, 'Warm your hands at the lava pool', 1500, function () { drawLavaReact(this, o.x, o.y); });
    });
    // steam vent
    clearDecor(scene, 640, 240, 30);
    scene.add.image(640, 240, 's18_vent').setOrigin(0.5, 0.9).setDepth(240);
    glowSpot(scene, 654, 229, 0xff9a4a, 1.5, 0.2, 1100, 240.2);
    addReact(scene, 'vent', 640, 244, 'Touch the steam vent', 1700, function () {
      const el = this.el;
      puff(this, 654, 224, 6, 0xdfe8f0, 1.0);
      if (el === 'water') { this.toast('The vent hisses and a cool jet of steam puffs out.'); Sfx.deny(); }
      else if (el === 'fire') { riseGlow(this, 654, 224, 5, 0xffb347); this.toast('Heat swells through the fissure, warm as a hearth.'); Sfx.elem('fire'); }
      else if (el === 'wind') { this.ringFx(654, 224, 0xffd27a, 20, false); this.toast('The steam curls sideways, chasing the wind.'); Sfx.elem('wind'); }
      else { this.sparks(654, 226, 0x8a8a80, 5, 18); this.toast('Grit rattles in the crack and a jet of steam follows.'); Sfx.elem('earth'); }
    });
    // ambient: slow falling ash (pale warm specks)
    addSpawner(scene, 1400, () => {
      const v = scene.cameras.main.worldView, x = rnd(v.x, v.right), y = v.y - 6;
      scene.addFx({ x, y, tex: 'lf_soft', tint: 0x9a8a80, vx: rnd(-4, 6), vy: rnd(8, 16), sway: 6, swf: 0.002, life: rnd(3600, 5600), s0: 0.28, s1: 0.5, a0: 0.26, a1: 0, d: 897 });
    });
    // ambient: occasional ceiling drips onto stone
    addSpawner(scene, 1800, () => {
      const v = scene.cameras.main.worldView, x = rnd(v.x + 20, v.right - 20), y = rnd(v.y + 10, v.y + 40);
      scene.addFx({ x, y, tex: 'lf_bubble', tint: 0x8fa8b8, vy: rnd(90, 130), life: 620, s0: 0.42, s1: 0.5, a0: 0.7, a1: 0, d: 897 });
      scene.addFx({ x, y: y + 76, tex: 'lf_ring', tint: 0x8fa8b8, vy: 0, life: 750, s0: 0.12, s1: 0.55, a0: 0.5, a1: 0, d: 897 });
    });
  }

  /* ---------- 9. TRAINING YARD: pennants, bell, dummies, find, dust ---------- */
  function buildYard(scene) {
    // fluttering pennants on the top fence posts
    [[124, 0xb84a3e], [252, 0x4a6f9a], [316, 0xb84a3e], [508, 0x4a6f9a], [636, 0xb84a3e], [700, 0x4a6f9a]].forEach(([x, col], i) => {
      const im = scene.add.image(x, 27, 's18_banner').setOrigin(0.5, 1).setTint(col).setDepth(27.6);
      scene.tweens.add({ targets: im, angle: 5, duration: 900 + (i % 4) * 140, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    });
    // yard bell
    clearDecor(scene, 470, 98, 40);
    scene.add.image(470, 98, 's18_bell').setOrigin(0.5, 0.92).setDepth(98);
    addSolid(scene, 470, 86, 16, 24);
    addReact(scene, 'bell', 470, 108, 'Ring the yard bell', 1300, function () {
      this.ringFx(470, 84, 0xffd27a, 42, true); this.ringFx(470, 84, 0xfff0c0, 26, false);
      riseGlow(this, 470, 82, 5, 0xffe6a8);
      this.toast(questDone('trial') ? 'The bronze note rolls across the yard. Somewhere, Hask grunts approvingly.' : 'The bronze note rolls across the yard. A few heads turn toward the gate.');
      Sfx.elem('wind');
    });
    // strike-able training dummies (the far-left one already has the Stage 16 inspection POI)
    [[680, 170], [120, 420], [680, 420]].forEach(([x, y], i) => {
      clearDecor(scene, x, y + 18, 40);
      const vis = scene.children.list.find(o => o.texture && o.texture.key === 's16_dummy' && Math.abs(o.x - x) < 2 && Math.abs(o.y - y) < 2);
      addReact(scene, 'dummy' + i, x, y + 18, 'Strike the training dummy', 800, function () {
        puff(this, x, y + 6, 3, 0xd8c8a0, 0.55);
        this.ringFx(x, y, 0xffe2a4, 18, false);
        if (vis && vis.active) { this.tweens.killTweensOf(vis); vis.setAngle(0); this.tweens.add({ targets: vis, angle: x < 400 ? 9 : -9, duration: 90, yoyo: true, repeat: 1, ease: 'Sine.easeInOut', onComplete: () => { if (vis.active) vis.setAngle(0); } }); }
        this.toast('The dummy rocks on its post. Straw puffs out.');
        Sfx.hit();
      });
    });
    // ambient dust motes
    addSpawner(scene, 1000, () => {
      const v = scene.cameras.main.worldView, x = rnd(v.x, v.right), y = rnd(v.y, v.bottom);
      scene.addFx({ x, y, tex: 'lf_soft', tint: 0xd8c8a0, vx: rnd(8, 18), vy: rnd(-6, 2), sway: 8, life: rnd(2400, 3800), s0: 0.34, s1: 0.8, a0: 0.2, a1: 0, d: 897 });
    });
  }

  /* ---------- 10. SEALS (element puzzles) + FINDS ---------- */
  function addSeal(scene, d) {
    const solved = !!G.flags['s18_seal_' + d.id];
    clearDecor(scene, d.x, d.y, 44);
    scene.add.image(d.x, d.y, 's18_sealstone').setOrigin(0.5, 0.9).setDepth(d.y);
    let rune = null;
    const Pz = window.AetherfallPuzzles;
    if (!solved && Pz) rune = Pz.createRune(scene, d.x, d.y - 22, d.el, 0.9, d.y + 0.4, false);
    glowSpot(scene, d.x, d.y - 22, EL[d.el].col, 1.25, solved ? 0.12 : 0.24, 1500, d.y + 0.3);
    if (Pz) Pz.register({ id: 's18_' + d.id, kind: 's18seal', element: d.el, x: d.x, y: d.y - 22, rune, solved, runeScale: 0.9, def: d });
    scene.pois.push({ kind: 's18seal', id: d.id, def: d, x: d.x, y: d.y + 6, label: solved ? d.title + ' (sealed)' : d.label });
    addSolid(scene, d.x, d.y - 12, 34, 22);
  }
  function addFind(scene, f) {
    if (G.flags['s18_f_' + f.id]) return;
    clearDecor(scene, f.x, f.y, 36);
    const sp = scene.add.image(f.x, f.y, 's16_glint').setAlpha(0.14).setScale(0.8).setDepth(f.y + 2);
    scene.tweens.add({ targets: sp, alpha: 0.62, scale: 1.1, angle: 45, duration: 1000, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    scene.pois.push({ kind: 's18find', id: f.id, x: f.x, y: f.y, sprite: sp, hid: true, shown: false, label: f.label, title: f.title, rew: f.rew, lines: f.lines });
  }

  const AREA_BUILD = { village: buildVillage, forest: buildForest, ruins: buildRuins, caves: buildCaves, yard: buildYard };

  /* ---------- 11. NPC ROUTINES + REACTIVE DIALOGUE ---------- */
  const BASE_BARKS = new Set([
    'Ah, Ayla… the lanterns, the lanterns.', 'Mind the thorns out east, dear.', 'Hollow has weathered worse. I think.',
    'Best prices in the Hollow! Only prices!', 'Potions, tonics, dubious rumours!', 'Psst… oil is short. Prices are not.',
    'Catch me if you can!', 'Found any secrets yet?', 'Race you to the signpost!',
    'Halt! …Oh. It’s you.', 'I saw nothing. Nothing at all.', 'Keep to the path, Ayla.',
    'Fascinating… truly.', 'Mind the water. It remembers.', 'Another pearl? Marvellous.',
    'Cold… so very cold.', 'The anvil’s been silent too long.', 'Bring me embers, spark.'
  ]);
  const STATE_BARKS = {
    maren: [
      [() => G.flags.boss2, ['The forge-smoke smells sweeter since the Warden fell. Lumen Hollow sleeps soundly.', 'Two wells quiet. The lanterns have never burned steadier.']],
      [() => G.flags.boss1, ['The lanterns burn steady since the forest was cleansed. Thank you, Ayla.', 'The road east is open now. Mind the ruins, dear.']],
      [() => questDone('glow'), ['Tobin\'s market glows again. The whole square feels warmer for it.']]
    ],
    tobin: [
      [() => questDone('glow'), ['Glowleaf lanterns! Bright as noon and twice as cheap!', 'Oil is back! Prices stay exactly where they were.']],
      [() => G.flags.boss1, ['With the forest safe, my suppliers can travel again! Fresh stock soon. Mostly.']]
    ],
    pip: [
      [() => G.flags.grotto, ['You actually went behind the vines! I knew you were the bravest!']],
      [() => G.flags.boss1, ['The fireflies dance brighter now. I saw them!']]
    ],
    hask: [
      [() => questDone('trial'), ['That helm suits you. Keep it dented-side out.', 'You swing like a Wellkeeper. Now keep the road clear.']],
      [() => G.flags.boss2, ['Word is the Ashen Warden fell. The yard has a new standard to beat.']],
      [() => G.flags.boss1, ['The east gate is quiet now. Good work.']]
    ],
    sera: [
      [() => G.flags.boss2, ['The forge is warm again, the forest is calm, and the water here reflects more light than it has in years.']],
      [() => G.flags.boss1, ['The water is calmer since the forest was cleansed. Fascinating.']]
    ],
    ashe: [
      [() => G.flags.boss2, ['Warm. Truly warm. My forge sings again, thanks to you.']],
      [() => G.flags.boss1, ['The coals catch quicker since the forest cleared.']]
    ]
  };
  let barkIdx = 0;
  function stateBark(n, txt, time) {
    if (!n || !BASE_BARKS.has(txt)) return null;
    const rules = STATE_BARKS[n.id]; if (!rules) return null;
    for (let i = 0; i < rules.length; i++) {
      if (rules[i][0]()) { const arr = rules[i][1]; return arr[(barkIdx + Math.floor(time / 1000)) % arr.length]; }
    }
    return null;
  }
  const prevNpcSay = P.npcSay;
  P.npcSay = function (n, txt, time, ms) {
    const rep = stateBark(n, txt, time); if (rep) { barkIdx++; txt = rep; }
    return prevNpcSay.call(this, n, txt, time, ms);
  };

  function installLore() {
    if (typeof LORE === 'undefined') return;
    const wrap = (id, extra) => {
      const L = LORE[id]; if (!L || L.__s18) return;
      const orig = L.lines;
      L.lines = function () { const base = orig ? orig.call(L) : []; const ex = extra(); return ex ? base.concat([ex]) : base.slice(); };
      L.__s18 = true;
    };
    wrap('maren', () => G.flags.boss2 ? 'Both wells are quiet now. The Hollow\'s lanterns will burn through the night without a flicker.' : G.flags.boss1 ? 'The lanterns burn brighter since the Gloomroot fell. The Hollow remembers who cleansed it.' : questDone('glow') ? 'Tobin\'s market glows like a festival since your Glowleaves arrived.' : G.flags.wellBlessing ? 'The old Aether Well sang when you made your wish. It has not done that in my lifetime.' : null);
    wrap('tobin', () => questDone('glow') ? 'See those lanterns? Your Glowleaves are still burning. Best advertisement a peddler could ask for.' : G.flags.boss1 ? 'With the forest safe, my suppliers can travel again. Expect fresh stock and the same old prices.' : G.flags.grotto ? 'Pip says you found the grotto. That child cannot keep a secret to save her life.' : null);
    wrap('pip', () => G.flags.grotto ? 'I still cannot believe you found the grotto! Tell me again how the vines burned.' : G.flags.boss1 ? 'The forest feels different since you beat the Gloomroot. The sparkles move like they are happy.' : null);
    wrap('hask', () => questDone('trial') ? 'That helm suits you. Keep it dented-side out, Wellkeeper.' : G.flags.boss2 ? 'Word is the Ashen Warden fell to your blade. The yard has a new standard to beat.' : G.flags.boss1 ? 'The east gate is quiet now. I might even get a full night\'s watch.' : null);
    wrap('sera', () => G.flags.boss2 ? 'The forge is warm again and the water reflects more light than it has in years. The Order chose poorly.' : G.flags.boss1 ? 'The water is calmer since the forest was cleansed. It remembers more clearly now.' : null);
    wrap('ashe', () => G.flags.boss2 ? 'Warm. Truly warm. My forge sings again, and that is your doing.' : G.flags.boss1 ? 'The coals catch quicker since the forest cleared. Bring me embers when you have them.' : null);
  }
  installLore();

  const prevNpcUpdate = P.npcUpdate;
  P.npcUpdate = function (n, time, dt) {
    const R = this.s18Routine && this.s18Routine[n.id], p = this.player;
    if (R && p && n.body) {
      const d = Phaser.Math.Distance.Between(p.x, p.y, n.body.x, n.body.y);
      if (n.st === 'chat') { n.s18Going = false; n.s18Act = ''; }
      else if (n.st === 'idle' && !n.s18Going && d > 110 && time > (n.next || 0) + 300 && time > (n.s18Next || 0)) {
        n.s18Next = time + 8000 + Math.random() * 6000;
        n.s18Going = true; n.tx = R.spot[0]; n.ty = R.spot[1]; n.st = 'walk'; n.stuck = 0; n.lastX = n.body.x; n.lastY = n.body.y;
      }
    }
    prevNpcUpdate.call(this, n, time, dt);
    if (!R || !n.body) return;
    if (n.s18Going && n.st === 'idle') {
      const dd = Math.hypot(n.body.x - R.spot[0], n.body.y - R.spot[1]);
      n.s18Going = false;
      if (dd < 20) {
        n.st = 'emote'; n.next = time + 2600;
        const line = typeof R.bubble === 'function' ? R.bubble() : R.bubble;
        this.npcSay(n, line, time, 2600);
        n.s18Act = R.act; n.s18ActAt = time; n.s18ActNext = time + 500;
        this.s18RoutineDone = (this.s18RoutineDone || 0) + 1;
        if (R.act === 'forge') this.sparks(n.body.x + (n.flip ? -12 : 12), n.body.y + 14, 0xffb347, 5, 26);
        else if (R.act === 'chase') puff(this, n.body.x, n.body.y + 10, 2, 0xd8c8a0, 0.45);
      }
    }
    if (n.s18Act && n.st === 'emote' && time > (n.s18ActNext || 0)) {
      n.s18ActNext = time + 700;
      if (R.act === 'forge') this.sparks(n.body.x + (n.flip ? -12 : 12), n.body.y + 14, 0xffb347, 3, 22);
      else if (R.act === 'bench' || R.act === 'watch') riseGlow(this, n.body.x + (n.flip ? -6 : 6), n.body.y - 18, 1, 0xffe6a8);
      else if (R.act === 'study') riseGlow(this, n.body.x, n.body.y + 2, 1, 0x9fe8ff);
    }
    if (n.st !== 'emote') n.s18Act = '';
  };

  /* ---------- 12. HOOKS: CREATE, UPDATE, INTERACT ---------- */
  const prevCreate = P.create;
  P.create = function () {
    prevCreate.call(this);
    buildArt(this);
    this.s18Solids = []; this.s18React = {}; this.s18Wisp = []; this.s18MoodKey = ''; this.s18RoutineDone = 0;
    this.s18Mood = { gardens: [], lanterns: [], blossoms: [], banners: [] };
    this.s18Routine = {};
    Object.keys(ROUTINES).forEach(id => { if (ROUTINES[id].area === this.areaId) this.s18Routine[id] = ROUTINES[id]; });
    Object.keys(this.s18Routine).forEach(id => { const sp = this.s18Routine[id].spot; clearDecor(this, sp[0], sp[1], 34); }); // keep random trees off routine spots
    buildShrine(this);
    const fn = AREA_BUILD[this.areaId];
    if (fn) fn(this);
    (SEALS18[this.areaId] ? [SEALS18[this.areaId]] : []).forEach(d => addSeal(this, d));
    (FINDS18[this.areaId] || []).forEach(f => addFind(this, f));
    this.s18ApplyMood(true);
    this.s18MoodAt = 0;
  };

  P.s18ApplyMood = function (force) {
    if (this.areaId !== 'village') return;
    const M = this.s18Mood; if (!M) return;
    const b1 = !!G.flags.boss1, glow = questDone('glow');
    const key = (b1 ? '1' : '0') + (glow ? '1' : '0');
    if (!force && key === this.s18MoodKey) return;
    this.s18MoodKey = key;
    M.gardens.forEach(g => { if (g.im && g.im.active) { const want = b1 ? g.gkey : g.key; if (g.im.texture.key !== want) g.im.setTexture(want); } });
    M.blossoms.forEach(im => { if (im && im.active) im.setVisible(b1); });
    M.lanterns.forEach(im => { if (im && im.active) im.setVisible(glow); });
    M.banners.forEach(im => { if (im && im.active) im.setAlpha(b1 ? 1 : 0.55); });
  };

  P.s18Update = function (time, delta) {
    const w = this.s18Wisp;
    if (w && w.length) {
      for (let i = 0; i < w.length; i++) {
        const o = w[i], a = time / 1000 * o.sp + o.ph;
        o.im.setPosition(o.cx + Math.cos(a) * o.rx, o.cy + Math.sin(a) * o.ry + Math.sin(time / 260 + o.ph) * 2);
      }
    }
    if (this.areaId === 'village' && time > (this.s18MoodAt || 0)) { this.s18MoodAt = time + 350; this.s18ApplyMood(false); }
  };

  const prevUpdate = P.update;
  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    this.s18Update(time, delta);
  };

  P.s18CollectFind = function (o) {
    if (o.gone) return;
    o.gone = true;
    if (o.sprite && o.sprite.active) o.sprite.destroy();
    G.flags['s18_f_' + o.id] = true;
    const got = []; rewardText(this, o.rew || {}, got);
    commit();
    this.ringFx(o.x, o.y, 0xffd54a, 34, true); this.sparks(o.x, o.y, 0xffd54a, 14, 34); Sfx.swap();
    UI.say(o.title, o.lines.concat(['You found: ' + got.join(', ') + '.']));
  };

  const prevInteract = P.interact;
  P.interact = function (o) {
    if (!o) return;
    if (o.kind === 's18react') {
      const now = this.time.now; if (now < (o._next || 0)) return;
      o._next = now + (o._cd || 1500);
      const fn = this.s18React && this.s18React[o.id]; if (fn) fn.call(this, o, now);
      return;
    }
    if (o.kind === 's18seal') {
      const d = o.def, doneFlag = 's18_seal_' + d.id, Pz = window.AetherfallPuzzles;
      if (G.flags[doneFlag] || !Pz) { UI.say(d.title, ['The stone is warm and quiet. Nothing more remains inside.']); return; }
      const res = Pz.attempt('s18_' + d.id, this.el, this);
      if (res && res.solved) {
        if (!G.flags[doneFlag]) {
          G.flags[doneFlag] = true;
          const got = []; rewardText(this, d.rew || {}, got);
          commit();
          this.ringFx(o.x, o.y - 16, EL[d.el].col, 44, true); this.sparks(o.x, o.y - 16, EL[d.el].col, 16, 38); Sfx.swap();
          o.label = d.title + ' (sealed)';
          UI.say(d.title, d.lines.concat(['You found: ' + got.join(', ') + '.']));
        }
      } else {
        this.toast(d.hint); Sfx.deny();
      }
      return;
    }
    if (o.kind === 's18find') return this.s18CollectFind(o);
    if (o.kind === 's18garden' || o.kind === 's18market' || o.kind === 's18plaque') {
      const lines = typeof o.lines === 'function' ? o.lines() : o.lines;
      UI.say(o.title, lines); return;
    }
    const r = prevInteract.call(this, o);
    if (o.kind === 'shrine') {
      G.flags.s18_rests = (G.flags.s18_rests || 0) + 1; commit();
      const accent = this.s18Accent || 0x9fe8ff;
      this.ringFx(o.x, o.y - 10, accent, 46, false); this.sparks(o.x, o.y - 14, accent, 8, 28);
    }
    return r;
  };

  /* ---------- 13. INTROSPECTION (no gameplay effect) ---------- */
  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null;
        if (s && sc && sc.s18Solids) {
          const s18Pois = (sc.pois || []).filter(p => p.kind && p.kind.indexOf('s18') === 0 && !p.gone);
          const sealDefs = Object.keys(SEALS18);
          s.stage18 = {
            area: sc.areaId,
            interactables: s18Pois.length,
            reacts: s18Pois.filter(p => p.kind === 's18react').length,
            sealsSolved: sealDefs.filter(id => !!G.flags['s18_seal_' + SEALS18[id].id]).length,
            sealsTotal: sealDefs.filter(id => SEALS18[id] && sc.areaId === id).length,
            finds: Object.keys(G.flags || {}).filter(k => k.indexOf('s18_f_') === 0).length,
            restCount: G.flags.s18_rests || 0,
            solids: sc.s18Solids.length,
            routineNpcs: Object.keys(sc.s18Routine || {}),
            routineDone: sc.s18RoutineDone || 0,
            moodKey: sc.s18MoodKey || '',
            wisps: sc.s18Wisp ? sc.s18Wisp.length : 0,
            ambient: sc.fxp ? sc.fxp.length : 0,
            spawners: sc.spawners ? sc.spawners.length : 0
          };
        }
        return s;
      } });
    }
    flow.version = '1.8';
  }
  window.AetherfallStage18 = { version: '1.8', routines: ROUTINES, seals: SEALS18, finds: FINDS18, areas: Object.keys(AREA_BUILD) };
})();
