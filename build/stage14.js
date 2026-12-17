/* =====================================================================================
   AETHERFALL - STAGE 14: BOSS EVOLUTION (GLOOMROOT BENCHMARK)
   Loaded after the Aetherflow expansion. It keeps every existing system and save field.
   Gloomroot gets its own painted frame set (3 moods x 18 actions), root-burrow movement,
   five telegraphed attacks, an exposed-core vulnerability window, three phases, new arena
   decoration, readable warnings and a HUD that shows the phase. Other bosses are unchanged.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallBoss14) return; window.__aetherfallBoss14 = true;
  const P = Game.prototype, TAU = Math.PI * 2, PI = Math.PI, ADD = Phaser.BlendModes.ADD;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const rgba = (hex, a) => { const v = parseInt(hex.slice(1), 16); return 'rgba(' + ((v >> 16) & 255) + ',' + ((v >> 8) & 255) + ',' + (v & 255) + ',' + a + ')'; };

  /* ---------- 1. GLOOMROOT ART: palettes, frame counts, painter ---------- */
  const GL_PAL = {
    m1: { bd: '#241712', b: '#573927', bh: '#7d5a3c', bl: '#a9865c', md: '#173224', mm: '#265634', mh: '#437b42', ml: '#7fb356', eye: '#ffd58a', pup: '#5a2a8a', core: '#d28aff', coreHi: '#ffe3ff', rot: '#8b4bc4', rootD: '#1e1411', rootM: '#4a3022', rootH: '#6e4a31', ivy: '#4f8f4d' },
    m2: { bd: '#21141a', b: '#4c2f2a', bh: '#6d4c3d', bl: '#94745b', md: '#1b2334', mm: '#303b5a', mh: '#506882', ml: '#8aa06b', eye: '#ffc07a', pup: '#7a2bd0', core: '#e29cff', coreHi: '#fff0ff', rot: '#a956e6', rootD: '#1b1116', rootM: '#432a2b', rootH: '#634247', ivy: '#5b7f6a' },
    m3: { bd: '#1c1019', b: '#42262d', bh: '#653b49', bl: '#8e5b6d', md: '#281a3e', mm: '#462a70', mh: '#6d45a6', ml: '#a36ee0', eye: '#ff8ae8', pup: '#b02be0', core: '#ff9af2', coreHi: '#fff2ff', rot: '#ff5ad0', rootD: '#180e16', rootM: '#3a2230', rootH: '#5a3550', ivy: '#8a5ac2' }
  };
  const GL_FR = { idle: 4, move: 6, prep_sweep: 3, prep_slam: 3, prep_fan: 3, prep_erupt: 3, prep_bloom: 3, sweep: 4, slam: 4, fan: 3, erupt: 3, bloom: 4, rec: 4, hurt: 2, phase: 4, burrow: 5, emerge: 5, def: 6 };
  const GL_RATE = { idle: 4.5, move: 8, prep_sweep: 5, prep_slam: 5, prep_fan: 5, prep_erupt: 5, prep_bloom: 5, sweep: 10, slam: 10, fan: 9, erupt: 8, bloom: 9, rec: 3.5, hurt: 10, phase: 6, burrow: 8, emerge: 8, def: 6 };
  const GL_MOODS = ['m1', 'm2', 'm3'];
  const GL_ATKS = ['sweep', 'slam', 'fan', 'erupt', 'bloom'];
  const GL_WIND = { sweep: 660, slam: 820, fan: 600, erupt: 760, bloom: 840 };
  const GL_NAMES = { sweep: 'ROOT SWEEP', slam: 'GUARDIAN SLAM', fan: 'THORN FAN', erupt: 'ROOT ERUPTION', bloom: 'GLOOM BLOOM' };

  function paintGloom(x, mood, act, fi, n) {
    const Pc = GL_PAL[mood], t = n > 1 ? fi / (n - 1) : 0, i = fi;
    let sink = 0, bob = 0, rot = 0, dx = 0, stepL = 0, stepR = 0, armLy = 64, armRy = 64, spread = 0, swing = null;
    let eye = 'open', mouth = 0.15, core = 1, glow = 0.45, crown = 0, special = null, cleansed = false;

    if (act === 'idle') { bob = Math.sin(t * TAU) * 1.1; crown = Math.sin(t * TAU + 0.8) * 1.4; eye = i === 2 ? 'half' : 'open'; mouth = 0.15; }
    else if (act === 'move') { const ph = t * TAU; bob = -Math.abs(Math.sin(ph)) * 1.4; rot = Math.sin(ph) * 0.032; stepL = Math.sin(ph) * 5; stepR = -Math.sin(ph) * 5; armLy = 64 + Math.sin(ph) * 2; armRy = 64 - Math.sin(ph) * 2; crown = Math.sin(ph + 1) * 1.6; eye = 'open'; mouth = 0.25; }
    else if (act === 'prep_sweep') { armRy = 64 - 17 * t; armLy = 64 + 2 * t; dx = 2 * t; rot = -0.05 * t; eye = 'angry'; mouth = 0.35 + 0.4 * t; core = 0.98 + 0.12 * t; glow = 0.55 + 0.4 * t; crown = 1.5 * t; special = 'holdR'; }
    else if (act === 'prep_slam') { armLy = 64 - 17 * t; armRy = 64 - 17 * t; spread = 2 * t; bob = -2.5 * t; eye = 'fury'; mouth = 0.4 + 0.45 * t; core = 1 + 0.12 * t; glow = 0.6 + 0.4 * t; special = 'holdBoth'; }
    else if (act === 'prep_fan') { armLy = 64 - 8 * t; armRy = 64 - 8 * t; bob = -0.6 * t; eye = 'fury'; mouth = 0.55 + 0.35 * t; core = 1 + 0.16 * t; glow = 0.6 + 0.35 * t; crown = Math.sin(t * 11) * 1.5; special = 'fanPrep'; }
    else if (act === 'prep_erupt') { spread = 2 + 3 * t; armLy = 64 + 5 * t; armRy = 64 + 5 * t; bob = Math.sin(t * 13) * 0.8; rot = Math.sin(t * 9) * 0.02; eye = 'fury'; mouth = 0.35 + 0.3 * t; core = 1 + 0.12 * t; glow = 0.6 + 0.4 * t; special = 'eruptPrep'; }
    else if (act === 'prep_bloom') { armLy = 64 - 15 * t; armRy = 64 - 15 * t; spread = 2.5 + 2 * t; bob = -3 * t; eye = 'fury'; mouth = 0.6 + 0.4 * t; core = 1.15 + 0.25 * t; glow = 0.9 + 0.5 * t; crown = Math.sin(t * 10) * 2; special = 'bloomPrep'; }
    else if (act === 'sweep') { swing = 2.45 - 3.55 * t; rot = -0.05 + 0.1 * t; bob = 0.6; eye = 'fury'; mouth = 0.7; core = 1.05; glow = 0.8; special = 'sweep'; }
    else if (act === 'slam') { armLy = 50 + 18 * t; armRy = 50 + 18 * t; spread = 2; bob = -1 + 3 * t; eye = 'fury'; mouth = 0.85; core = 1.15; glow = 1; special = 'slamGround'; }
    else if (act === 'fan') { armLy = 56; armRy = 56; spread = 3; eye = 'fury'; mouth = 0.95; core = 1.18; glow = 0.95; special = 'fanBurst'; }
    else if (act === 'erupt') { armLy = 72; armRy = 72; spread = 2; bob = Math.sin(t * 22) * 1; eye = 'fury'; mouth = 0.7; core = 1.15; glow = 1; special = 'eruptBurst'; }
    else if (act === 'bloom') { armLy = 48; armRy = 48; spread = 6; bob = -2.5 + Math.sin(t * 14) * 0.8; eye = 'fury'; mouth = 1; core = 1.3 + 0.15 * Math.sin(t * PI); glow = 1.3; special = 'bloomBurst'; }
    else if (act === 'rec') { bob = 1 + Math.sin(t * TAU * 1.5) * 0.9; armLy = 68 + Math.sin(t * TAU * 1.5) * 1.5; armRy = 68 + Math.sin(t * TAU * 1.5 + 1) * 1.5; rot = 0.015; eye = 'half'; mouth = 0.55 - 0.35 * t; core = 1.2 + 0.08 * Math.sin(t * TAU * 2); glow = 0.85 + 0.25 * Math.sin(t * TAU * 2); special = 'exposed'; }
    else if (act === 'hurt') { dx = i ? -2 : 2; rot = i ? 0.04 : -0.04; bob = -1.2; armLy = 66; armRy = 68; eye = 'shut'; mouth = 0.55; core = 0.9; glow = 0.35; special = 'hurt'; }
    else if (act === 'phase') { const s = Math.sin(t * PI); bob = -2.5 * s; armLy = 64 - 13 * s; armRy = 64 - 13 * s; spread = 4 * s; eye = 'fury'; mouth = 0.75 + 0.3 * s; core = 1.2 + 0.25 * t; glow = 1 + 0.5 * s; crown = Math.sin(t * 15) * 2.2; special = 'phase'; }
    else if (act === 'burrow') { const k = t * t * (3 - 2 * t); sink = 46 * k; eye = t < 0.55 ? 'fury' : 'shut'; mouth = 0.5 * (1 - k); armLy = 64 - 8 * (1 - k); armRy = 64 - 8 * (1 - k); crown = Math.sin(t * 20) * 1.5; }
    else if (act === 'emerge') { const k = 1 - t * t * (3 - 2 * t); sink = 46 * k; eye = t < 0.45 ? 'shut' : 'fury'; mouth = 0.3 + 0.5 * t; armLy = 64 - 10 * t; armRy = 64 - 10 * t; glow = 0.4 + 0.6 * t; core = 1 + 0.1 * t; }
    else if (act === 'def') {
      if (t < 0.34) { const k = t / 0.34; dx = Math.sin(k * 18) * 2.4; rot = Math.sin(k * 15) * 0.05; eye = 'shut'; mouth = 0.6; core = 1.1; glow = 0.75; special = 'def'; }
      else if (t < 0.7) { const k = (t - 0.34) / 0.36; sink = 28 * k; rot = 0.11 * k; eye = 'shut'; mouth = 0.4 * (1 - k); core = 1 - 0.2 * k; glow = 0.6 * (1 - k * 0.5); armLy = 64 + 10 * k; armRy = 64 + 10 * k; spread = 3 * k; special = 'def'; }
      else { const k = (t - 0.7) / 0.3; sink = 28 + 8 * k; rot = 0.11; eye = 'shut'; mouth = 0.1; core = 0.8 - 0.3 * k; glow = 0.22 * (1 - k); armLy = 74; armRy = 74; spread = 3; cleansed = true; }
    }

    const E = (cx, cy, rx, ry, fill) => { x.fillStyle = fill; x.beginPath(); x.ellipse(cx, cy, rx, ry, 0, 0, TAU); x.fill(); };
    const curve = (x0, y0, cx, cy, x1, y1, w, col) => { x.strokeStyle = col; x.lineWidth = w; x.lineCap = 'round'; x.beginPath(); x.moveTo(x0, y0); x.quadraticCurveTo(cx, cy, x1, y1); x.stroke(); };
    const line = (pts, w, col) => { x.strokeStyle = col; x.lineWidth = w; x.lineCap = 'round'; x.lineJoin = 'round'; x.beginPath(); x.moveTo(pts[0][0], pts[0][1]); for (let k = 1; k < pts.length; k++) x.lineTo(pts[k][0], pts[k][1]); x.stroke(); };
    const flower = (fx, fy, col, cc) => { for (let k = 0; k < 4; k++) { const a = k * PI / 2 + 0.5; E(fx + Math.cos(a) * 2.3, fy + Math.sin(a) * 2.3, 2.1, 1.7, col); } E(fx, fy, 1.5, 1.5, cc); };

    x.save();
    x.beginPath(); x.rect(0, 0, 96, 96); x.clip();
    x.translate(48 + dx, 48 + bob + sink); x.rotate(rot); x.translate(-48, -48);

    // soft contact tone under the root feet (the real drop shadow is a separate ground ellipse)
    E(48, 90, 35, 5, 'rgba(8,14,10,0.26)');

    // 1) antler branches behind the canopy
    curve(35, 28, 25 + crown * 0.4, 17, 18 + crown, 4, 6.5, Pc.rootD); curve(18 + crown, 4, 12 + crown, 8, 8 + crown, 12, 4.5, Pc.rootD);
    curve(61, 28, 71 + crown * 0.4, 16, 79 + crown, 4, 6.5, Pc.rootD); curve(79 + crown, 4, 85 + crown, 9, 90 + crown, 10, 4.5, Pc.rootD);
    curve(30, 22, 27 + crown * 0.5, 13, 26 + crown, 8, 3.5, Pc.rootD); curve(66, 22, 69 + crown * 0.5, 13, 70 + crown, 8, 3.5, Pc.rootD);
    curve(35, 27, 25 + crown * 0.4, 17, 19 + crown, 6, 2.4, Pc.bh); curve(61, 27, 71 + crown * 0.4, 16, 78 + crown, 6, 2.4, Pc.bh);
    E(8 + crown, 12, 2, 2, rgba(Pc.core, 0.65 + 0.2 * Math.sin(t * TAU + 1))); E(90 + crown, 10, 2, 2, rgba(Pc.core, 0.65 + 0.2 * Math.sin(t * TAU + 2)));
    E(26 + crown, 8, 1.5, 1.5, rgba(Pc.core, 0.5)); E(70 + crown, 8, 1.5, 1.5, rgba(Pc.core, 0.5));

    // 2) back roots
    curve(38, 74, 27, 82, 17 - stepL * 0.5, 89, 11, Pc.bd); curve(38, 74, 27, 82, 17 - stepL * 0.5, 89, 6.5, Pc.rootM); curve(37, 76, 28, 82, 19 - stepL * 0.5, 88, 2.2, Pc.rootH);
    curve(58, 74, 69, 82, 79 + stepR * 0.5, 89, 11, Pc.bd); curve(58, 74, 69, 82, 79 + stepR * 0.5, 89, 6.5, Pc.rootM); curve(59, 76, 68, 82, 77 + stepR * 0.5, 88, 2.2, Pc.rootH);
    curve(25, 84, 16, 88, 8 - stepL * 0.8, 90, 6.5, Pc.bd); curve(25, 84, 16, 88, 8 - stepL * 0.8, 90, 3.5, Pc.rootM);
    curve(71, 84, 80, 88, 88 + stepR * 0.8, 90, 6.5, Pc.bd); curve(71, 84, 80, 88, 88 + stepR * 0.8, 90, 3.5, Pc.rootM);

    // 3) hanging moss / vines behind the shoulders
    curve(17 + crown, 27, 10 + crown, 34, 11 + crown, 44, 2.4, Pc.ivy); E(10 + crown, 38, 2.4, 1.6, Pc.ivy); E(12 + crown, 44, 2.2, 1.5, Pc.mm);
    curve(79 + crown, 27, 86 + crown, 34, 85 + crown, 43, 2.4, Pc.ivy); E(86 + crown, 37, 2.4, 1.6, Pc.ivy); E(84 + crown, 43, 2.2, 1.5, Pc.mm);

    // 4) trunk
    x.fillStyle = Pc.bd; x.beginPath(); x.moveTo(30, 30); x.bezierCurveTo(19, 42, 17, 64, 24, 76); x.quadraticCurveTo(48, 82, 72, 76); x.bezierCurveTo(79, 64, 77, 42, 66, 30); x.quadraticCurveTo(48, 24, 30, 30); x.closePath(); x.fill();
    x.fillStyle = Pc.b; x.beginPath(); x.moveTo(32, 33); x.bezierCurveTo(23, 44, 22, 63, 27, 73); x.quadraticCurveTo(48, 78, 69, 73); x.bezierCurveTo(74, 63, 73, 44, 64, 33); x.quadraticCurveTo(48, 28, 32, 33); x.closePath(); x.fill();
    x.fillStyle = Pc.bh; x.beginPath(); x.moveTo(34, 36); x.bezierCurveTo(28, 46, 27, 60, 30, 70); x.lineTo(35, 70); x.bezierCurveTo(32, 58, 32, 47, 37, 37); x.closePath(); x.fill();
    x.fillStyle = Pc.bl; x.fillRect(33, 44, 2, 10); x.fillRect(31, 57, 2, 7); x.fillRect(62, 41, 2, 8); x.fillRect(66, 61, 1.6, 6);
    curve(43, 34, 40, 48, 44, 67, 2, Pc.bd); curve(56, 36, 58, 50, 54, 68, 2, Pc.bd); curve(47, 45, 45, 54, 49, 61, 1.6, Pc.bh);
    curve(27, 72, 31, 70, 34, 72, 2, Pc.bd); curve(69, 72, 65, 70, 62, 72, 2, Pc.bd);
    // knots and moss on the bark
    E(31, 52, 3.2, 4.2, Pc.bd); E(31, 52, 1.6, 2.2, Pc.bh); E(65, 57, 2.8, 3.8, Pc.bd); E(65, 57, 1.3, 1.9, Pc.bh);
    E(26, 40, 5, 3, Pc.mm); E(25, 39, 3.4, 1.8, Pc.mh); E(68, 38, 4.5, 2.8, Pc.mm); E(69, 37, 3, 1.6, Pc.mh);

    // 5) face: brows, sockets, eyes, mouth
    if (eye === 'fury' || eye === 'angry') E(48, 39, 23, 8, rgba(Pc.core, 0.14));
    x.fillStyle = Pc.bd; E(38, 41, 6.6, 5.4, Pc.bd); E(58, 41, 6.6, 5.4, Pc.bd);
    x.fillStyle = Pc.bh; E(38, 43.5, 5.2, 2.2, Pc.bh); E(58, 43.5, 5.2, 2.2, Pc.bh);
    if (eye === 'shut') {
      line([[34.5, 41], [38, 42.4], [41.5, 41]], 2, Pc.bl); line([[54.5, 41], [58, 42.4], [61.5, 41]], 2, Pc.bl);
    } else if (eye === 'half') {
      x.fillStyle = Pc.eye; x.beginPath(); x.ellipse(38, 42, 3.4, 1.9, 0, 0, PI); x.fill(); x.beginPath(); x.ellipse(58, 42, 3.4, 1.9, 0, 0, PI); x.fill();
      x.fillStyle = Pc.pup; x.fillRect(37.2, 41.6, 1.8, 1.7); x.fillRect(57.2, 41.6, 1.8, 1.7);
      line([[34, 40.4], [42, 40.8]], 2, Pc.bd); line([[54, 40.8], [62, 40.4]], 2, Pc.bd);
    } else {
      const ry = eye === 'fury' ? 3.7 : 3.3;
      x.fillStyle = Pc.eye; x.beginPath(); x.ellipse(38, 41, 3.8, ry, 0, 0, TAU); x.fill(); x.beginPath(); x.ellipse(58, 41, 3.8, ry, 0, 0, TAU); x.fill();
      x.fillStyle = Pc.pup; x.fillRect(37.1, eye === 'fury' ? 39.8 : 40, 2.1, eye === 'fury' ? 3.2 : 2.5); x.fillRect(57.1, eye === 'fury' ? 39.8 : 40, 2.1, eye === 'fury' ? 3.2 : 2.5);
      x.fillStyle = '#ffffff'; x.fillRect(37, 39.5, 1, 1); x.fillRect(57, 39.5, 1, 1);
      if (eye === 'fury') { x.fillStyle = rgba(Pc.coreHi, 0.8); x.fillRect(39.6, 42, 1, 1); x.fillRect(59.6, 42, 1, 1); }
      if (eye === 'fury' || eye === 'angry') { // slanted heavy brows
        line([[31, 35.5], [44.5, 38.6]], eye === 'fury' ? 4.2 : 3.4, Pc.bd); line([[65, 35.5], [51.5, 38.6]], eye === 'fury' ? 4.2 : 3.4, Pc.bd);
        line([[32, 34.6], [43, 37]], 1.2, Pc.bh); line([[64, 34.6], [53, 37]], 1.2, Pc.bh);
      }
    }
    // mouth
    if (mouth > 0.42) {
      const mh = 1.6 + mouth * 4.2, mw = 7.2 + mouth * 2.4;
      E(48, 52.5, mw, mh, Pc.bd);
      if (mouth > 0.8) E(48, 53.4, mw * 0.55, mh * 0.62, rgba(Pc.core, 0.55));
      x.fillStyle = Pc.bl; x.beginPath(); x.moveTo(41, 52.5 - mh); x.lineTo(44, 52.5 - mh + 2.6); x.lineTo(47, 52.5 - mh); x.closePath(); x.fill();
      x.beginPath(); x.moveTo(49, 52.5 - mh); x.lineTo(52, 52.5 - mh + 2.6); x.lineTo(55, 52.5 - mh); x.closePath(); x.fill();
      x.beginPath(); x.moveTo(43, 52.5 + mh); x.lineTo(45.5, 52.5 + mh - 2.2); x.lineTo(48, 52.5 + mh); x.closePath(); x.fill();
      x.beginPath(); x.moveTo(50, 52.5 + mh); x.lineTo(52.5, 52.5 + mh - 2.2); x.lineTo(55, 52.5 + mh); x.closePath(); x.fill();
    } else {
      line([[41, 52], [44, 51], [48, 53], [52, 51], [55, 52]], 2, Pc.bd);
      x.fillStyle = Pc.bl; x.fillRect(44, 51.6, 1.6, 2.2); x.fillRect(50.4, 51.6, 1.6, 2.2);
    }

    // 6) chest cavity and core / bark shell
    E(48, 64, 12.6, 12, Pc.bd);
    curve(35, 61, 33, 66, 36, 72, 2.4, Pc.bh); curve(61, 61, 63, 66, 60, 72, 2.4, Pc.bh);
    const isOpen = act === 'rec' || act === 'phase' || act === 'def' || special === 'exposed';
    if (isOpen) {
      E(48, 64, 16 * core, 15 * core, rgba(Pc.core, 0.14));
      E(48, 64, 12 * core, 11.5 * core, rgba(Pc.core, 0.24));
      for (let k = 0; k < 8; k++) { const a = k * TAU / 8 + t * 1.4; line([[48 + Math.cos(a) * 9, 64 + Math.sin(a) * 8], [48 + Math.cos(a) * (13 + 2 * glow), 64 + Math.sin(a) * (12 + 2 * glow)]], 1.8, rgba(Pc.core, 0.55)); }
      E(48, 64, 8.2 * core, 8.2 * core, Pc.rot); E(48, 64, 6.4 * core, 6.4 * core, Pc.core); E(48, 64, 4 * core, 4 * core, Pc.coreHi);
      E(46.3, 62.2, 1.6 * core, 1.6 * core, '#ffffff'); E(50.6, 66, 1, 1, rgba(Pc.coreHi, 0.8));
      curve(34, 58, 30, 64, 34, 71, 4, Pc.bd); curve(34, 59, 31.5, 64, 34, 70, 2, Pc.bh); // peeled bark plates
      curve(62, 58, 66, 64, 62, 71, 4, Pc.bd); curve(62, 59, 64.5, 64, 62, 70, 2, Pc.bh);
    } else {
      x.fillStyle = Pc.bh; x.beginPath(); x.moveTo(36, 56); x.quadraticCurveTo(43, 54, 47, 58); x.lineTo(47, 69); x.quadraticCurveTo(42, 73, 36, 70); x.closePath(); x.fill();
      x.beginPath(); x.moveTo(60, 56); x.quadraticCurveTo(53, 54, 49, 58); x.lineTo(49, 69); x.quadraticCurveTo(54, 73, 60, 70); x.closePath(); x.fill();
      line([[36, 56], [42, 58], [47, 58]], 2, Pc.bd); line([[60, 56], [54, 58], [49, 58]], 2, Pc.bd);
      line([[39, 60], [39, 68]], 1.5, Pc.bl); line([[57, 60], [57, 68]], 1.5, Pc.bl);
      x.fillStyle = Pc.bd; x.fillRect(46.6, 57.4, 2.8, 12); // seam of the shell
      const slit = mood === 'm3' ? 2.6 : mood === 'm2' ? 2 : 1.4;
      x.fillStyle = rgba(Pc.core, mood === 'm3' ? 0.85 : mood === 'm2' ? 0.62 : 0.42); x.fillRect(48 - slit / 2, 58.4, slit, 9.6);
      if (mood === 'm3') E(48, 64, 3.6, 5, rgba(Pc.core, 0.35));
      curve(39, 56, 48, 53, 57, 56, 1.8, Pc.bd);
    }

    // 7) canopy: layered moss with a distinct silhouette
    E(48 + crown * 0.6, 19, 27, 13, Pc.md); E(27 + crown, 23, 16, 11, Pc.md); E(69 + crown, 23, 16, 11, Pc.md); E(15 + crown * 1.3, 29, 9, 7, Pc.md); E(81 + crown * 1.3, 29, 9, 7, Pc.md); E(48 + crown * 0.6, 11, 18, 9, Pc.md);
    E(44 + crown * 0.8, 15, 17, 10, Pc.mm); E(64 + crown, 20, 14, 9, Pc.mm); E(28 + crown, 21, 11, 7, Pc.mm); E(51 + crown * 0.5, 25, 14, 8, Pc.mm); E(15 + crown * 1.3, 27, 7, 5, Pc.mm); E(81 + crown * 1.3, 27, 7, 5, Pc.mm);
    E(38 + crown * 0.8, 11, 7, 4, Pc.mh); E(59 + crown, 11, 8, 4.5, Pc.mh); E(25 + crown, 19, 5, 3.5, Pc.mh); E(72 + crown, 19, 5, 3.5, Pc.mh); E(49 + crown * 0.6, 20, 6, 4, Pc.mh);
    E(36 + crown * 0.8, 9, 4, 2, Pc.ml); E(61 + crown, 9.5, 4, 2, Pc.ml); E(24 + crown, 16, 3, 2, Pc.ml); E(71 + crown, 16, 2.6, 1.8, Pc.ml);
    // leafy fringe
    [[19, 26], [29, 29], [39, 28], [57, 28], [67, 28], [77, 26]].forEach(([fx, fy], k) => E(fx + crown, fy + (k % 2 ? 1.2 : 0), 4.4, 2.3, k % 2 ? Pc.mm : Pc.mh));
    // rot patches / blossoms
    if (mood !== 'm1') { E(58 + crown, 17, 5.5, 3.8, rgba(Pc.rot, 0.55)); E(31 + crown, 23, 4.4, 3.2, rgba(Pc.rot, 0.5)); E(69 + crown * 1.2, 25, 3.6, 2.6, rgba(Pc.rot, 0.5)); }
    flower(31 + crown, 10, rgba(Pc.core, 0.8), Pc.coreHi); flower(69 + crown, 13, rgba(Pc.core, 0.8), Pc.coreHi); flower(18 + crown * 1.2, 26, rgba(Pc.core, 0.7), Pc.coreHi);

    // 8) arms (normal); the sweeping arm is drawn separately below
    const drawArm = (hx, hy, side) => {
      const sx = side < 0 ? 28 : 68, cy = 52 + (hy - 64) * 0.55;
      curve(sx, 49, side < 0 ? 14 - spread * 0.3 : 82 + spread * 0.3, cy, hx, hy, 10.5, Pc.bd);
      curve(sx, 49, side < 0 ? 14 - spread * 0.3 : 82 + spread * 0.3, cy, hx, hy, 6.2, Pc.rootM);
      curve(sx - side * 1.5, 50, side < 0 ? 15 - spread * 0.3 : 81 + spread * 0.3, cy - 1.5, hx - side * 0.5, hy - 1.5, 2, Pc.rootH);
      const fx = side < 0 ? -1 : 1;
      curve(hx, hy, hx + fx * 3, hy - 4, hx + fx * 5.6, hy - 5.2, 3.2, Pc.bd); curve(hx, hy, hx + fx * 3, hy - 4, hx + fx * 5.6, hy - 5.2, 1.5, Pc.rootH);
      curve(hx, hy, hx + fx * 4, hy, hx + fx * 6.4, hy + 1.2, 3.2, Pc.bd); curve(hx, hy, hx + fx * 4, hy, hx + fx * 6.4, hy + 1.2, 1.5, Pc.rootH);
      curve(hx, hy, hx + fx * 2.6, hy + 3.6, hx + fx * 3.6, hy + 6, 3, Pc.bd); curve(hx, hy, hx + fx * 2.6, hy + 3.6, hx + fx * 3.6, hy + 6, 1.4, Pc.rootH);
      E(hx, hy, 6.4, 5.6, Pc.bd); E(hx, hy, 4.2, 3.6, Pc.rootM); E(hx - 1, hy - 1, 1.6, 1.2, Pc.rootH);
      if (glow > 0.62) { const gr = 4.2 + 3.4 * Math.min(1, glow - 0.6); E(hx, hy, gr, gr, rgba(Pc.core, 0.24 + 0.2 * glow)); }
      return [hx, hy];
    };
    const lh = drawArm(14 - spread, armLy, -1);
    let rh = [82 + spread, armRy];
    if (special !== 'sweep') rh = drawArm(82 + spread, armRy, 1); else rh = [82, 52];

    // 9) front roots (planted after the body so the feet read on the ground line)
    curve(40, 72, 33 + stepL * 0.4, 80, 30 + stepL, 89, 11, Pc.bd); curve(40, 72, 33 + stepL * 0.4, 80, 30 + stepL, 89, 6.5, Pc.rootM); curve(39, 74, 34 + stepL * 0.4, 80, 32 + stepL, 88, 2.2, Pc.rootH);
    curve(56, 72, 63 + stepR * 0.4, 80, 66 + stepR, 89, 11, Pc.bd); curve(56, 72, 63 + stepR * 0.4, 80, 66 + stepR, 89, 6.5, Pc.rootM); curve(57, 74, 62 + stepR * 0.4, 80, 64 + stepR, 88, 2.2, Pc.rootH);
    E(30 + stepL, 89, 5.4, 2.6, Pc.rootD); E(66 + stepR, 89, 5.4, 2.6, Pc.rootD);
    E(24, 87, 4.6, 2.4, Pc.bd); E(72, 87, 4.6, 2.4, Pc.bd);
    // tiny mushrooms and shelf fungus on the body
    E(27, 70, 3.4, 1.6, Pc.bl); E(27, 68, 2.6, 2.2, rgba(Pc.core, 0.8)); E(69, 69, 3.2, 1.5, Pc.bl); E(69, 67, 2.4, 2, rgba(Pc.core, 0.75));

    // 10) cracks for the awakened phases
    if (mood !== 'm1') {
      const cr = [[[31, 36], [29, 44], [33, 50]], [[65, 35], [68, 44], [63, 51]], [[36, 57], [33, 64], [38, 70]], [[60, 57], [63, 64], [58, 71]], [[26, 22], [23, 29], [27, 35]], [[70, 22], [74, 29], [69, 36]], [[43, 31], [46, 36], [44, 40]], [[48, 73], [45, 78], [49, 82]]];
      for (let k = 0; k < cr.length; k++) {
        if (mood === 'm2' && k > 5) continue;
        const a = mood === 'm3' ? 0.62 + 0.22 * Math.sin(t * 9 + k) : 0.48;
        line(cr[k], 2, rgba(Pc.rot, a)); line(cr[k], 0.9, rgba(Pc.coreHi, a * 0.65));
      }
    }

    // 11) action-specific foreground effects
    if (special === 'holdR' || special === 'holdBoth') {
      E(82 + spread, armRy, 6 + 5 * t, 6 + 5 * t, rgba(Pc.core, 0.35)); E(82 + spread, armRy, 3 + 2 * t, 3 + 2 * t, rgba(Pc.coreHi, 0.8));
      if (special === 'holdBoth') { E(14 - spread, armLy, 6 + 5 * t, 6 + 5 * t, rgba(Pc.core, 0.35)); E(14 - spread, armLy, 3 + 2 * t, 3 + 2 * t, rgba(Pc.coreHi, 0.8)); }
    } else if (special === 'fanPrep') {
      line([[55, 52], [68, 47], [80, 43]], 2, rgba(Pc.core, 0.5 + 0.3 * t)); line([[55, 52], [70, 52], [84, 52]], 2, rgba(Pc.core, 0.55 + 0.3 * t)); line([[55, 52], [68, 57], [80, 61]], 2, rgba(Pc.core, 0.5 + 0.3 * t));
    } else if (special === 'bloomPrep' || special === 'bloomBurst') {
      x.strokeStyle = rgba(Pc.core, 0.35); x.lineWidth = 2; x.beginPath(); x.arc(48, 52, 34, 0, TAU); x.stroke();
      x.strokeStyle = rgba(Pc.coreHi, 0.4); x.lineWidth = 1.4; x.beginPath(); x.arc(48, 52, 41 + 2 * t, 0, TAU); x.stroke();
      for (let k = 0; k < 6; k++) { const a = k * TAU / 6 + t * 2; E(48 + Math.cos(a) * 38, 52 + Math.sin(a) * 34, 2.6, 2.6, rgba(Pc.core, 0.75)); }
    } else if (special === 'slamGround' || special === 'eruptBurst') {
      const a = special === 'slamGround' ? 0.35 + 0.6 * t : 0.55 + 0.35 * Math.sin(t * PI);
      E(48, 91, 30 + 8 * t, 5.5, rgba(Pc.core, 0.22 * a));
      [[20, 94], [32, 95], [42, 95], [54, 95], [64, 95], [76, 94]].forEach(([qx, qy], k) => line([[48, 91], [(qx + 48) / 2 + (k % 2 ? 2 : -2), 92], [qx, qy]], 2.2, rgba(Pc.core, a)));
    } else if (special === 'fanBurst') {
      line([[55, 52], [72, 44], [87, 39]], 2.6, rgba(Pc.rot, 0.85)); line([[55, 52], [75, 52], [90, 52]], 2.6, rgba(Pc.core, 0.9)); line([[55, 52], [72, 60], [87, 65]], 2.6, rgba(Pc.rot, 0.85));
      E(87, 39, 2.4, 2.4, Pc.coreHi); E(90, 52, 2.6, 2.6, Pc.coreHi); E(87, 65, 2.4, 2.4, Pc.coreHi);
    } else if (special === 'phase') {
      for (let k = 0; k < 10; k++) { const a = k * TAU / 10 + t * 1.4; line([[48 + Math.cos(a) * 39, 52 + Math.sin(a) * 36], [48 + Math.cos(a) * 47, 52 + Math.sin(a) * 44]], 2.2, rgba(Pc.core, 0.5)); }
    } else if (special === 'def') {
      E(dx + 30, 44, 3, 3, rgba(Pc.coreHi, 0.75)); E(dx + 68, 58, 2.4, 2.4, rgba(Pc.rot, 0.8)); E(dx + 60, 30, 2, 2, rgba(Pc.core, 0.7)); E(dx + 34, 68, 2, 2, rgba(Pc.core, 0.65));
    }
    if (cleansed) { // the cleansed heart leaves a green sprout
      E(48, 61, 12, 7, 'rgba(120,200,130,0.16)'); curve(48, 64, 47, 56, 48, 50, 2.2, '#5fa860'); E(43, 52, 5, 2.8, '#7fc66d'); E(53, 54, 4.5, 2.5, '#9ad67d'); E(48, 49, 2.2, 2.8, '#b6e88f');
    }

    // special sweeping root arm (drawn over the front of the body, with its motion trail)
    if (special === 'sweep' && swing !== null) {
      x.lineCap = 'round';
      x.strokeStyle = rgba(Pc.rot, 0.2); x.lineWidth = 14; x.beginPath(); x.arc(48, 58, 45, 2.45, swing, true); x.stroke();
      x.strokeStyle = rgba(Pc.core, 0.36); x.lineWidth = 7; x.beginPath(); x.arc(48, 58, 47, 2.45, swing, true); x.stroke();
      x.strokeStyle = rgba(Pc.coreHi, 0.62); x.lineWidth = 2; x.beginPath(); x.arc(48, 58, 50, Math.max(swing, 2.45 - 1.1), swing, true); x.stroke();
      const ex = 48 + Math.cos(swing) * 50, ey = 58 + Math.sin(swing) * 22, mx = 48 + Math.cos(swing + 0.45) * 32, my = 54 + Math.sin(swing + 0.45) * 16;
      curve(66, 48, mx, my, ex, ey, 11.5, Pc.bd); curve(66, 48, mx, my, ex, ey, 7, Pc.rootM); curve(66, 47, mx, my - 1.5, ex, ey - 1.5, 2.4, Pc.rootH);
      E(ex, ey, 7.5, 6.5, Pc.bd); E(ex, ey, 5, 4.2, Pc.bh); E(ex - 1, ey - 1, 2, 1.6, Pc.bl);
      E(ex, ey, 5, 5, rgba(Pc.core, 0.35)); E(ex, ey, 2.4, 2.4, rgba(Pc.coreHi, 0.85));
      curve(ex, ey, ex + 4, ey - 4, ex + 7, ey - 6, 3.2, Pc.bd); curve(ex, ey, ex + 4, ey - 4, ex + 7, ey - 6, 1.4, Pc.rootH);
      curve(ex, ey, ex + 5, ey + 2, ex + 8, ey + 4, 3.2, Pc.bd); curve(ex, ey, ex + 5, ey + 2, ex + 8, ey + 4, 1.4, Pc.rootH);
    }
    // faint attack glow on the body during wind-ups and strikes
    if (glow > 0.8 && special !== 'sweep') E(48, 64, 9, 9, rgba(Pc.core, 0.1 + 0.12 * (glow - 0.8)));
    if (special === 'exposed') E(48, 64, 13, 12, rgba(Pc.core, 0.12 + 0.08 * Math.sin(t * TAU * 2)));

    x.restore();
  }

  function buildGloomArt(scene) {
    const T = scene.textures;
    if (!T.exists('gl_glow')) {
      const c = T.createCanvas('gl_glow', 64, 64), g = c.getContext(), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
      gr.addColorStop(0, 'rgba(255,255,255,0.95)'); gr.addColorStop(0.35, 'rgba(255,255,255,0.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr; g.fillRect(0, 0, 64, 64); c.refresh();
    }
    GL_MOODS.forEach(m => {
      Object.keys(GL_FR).forEach(act => {
        const n = GL_FR[act];
        for (let i = 0; i < n; i++) {
          const key = 'gl_' + m + '_' + act + '_' + i;
          if (T.exists(key)) continue;
          const c = T.createCanvas(key, 96, 96), x = c.getContext();
          x.imageSmoothingEnabled = false; x.lineJoin = 'round'; x.lineCap = 'round';
          paintGloom(x, m, act, i, n); c.refresh();
        }
      });
    });
  }

  /* ---------- 2. ARENA ART AND DECORATION ---------- */
  function buildGloomArenaArt(scene) {
    const T = scene.textures;
    const cv = (key, w, h, draw) => { if (T.exists(key)) return; const c = T.createCanvas(key, w, h), x = c.getContext(); x.imageSmoothingEnabled = true; draw(x, w, h); c.refresh(); };
    cv('gl_ground', 420, 260, (x, w, h) => {
      const gr = x.createRadialGradient(210, 134, 24, 210, 134, 204);
      gr.addColorStop(0, 'rgba(42,28,50,0.86)'); gr.addColorStop(0.55, 'rgba(36,26,38,0.7)'); gr.addColorStop(0.84, 'rgba(30,24,30,0.42)'); gr.addColorStop(1, 'rgba(26,22,24,0)');
      x.fillStyle = gr; x.beginPath(); x.ellipse(210, 134, 204, 122, 0, 0, TAU); x.fill();
      // mossy banks and worn soil patches
      for (let i = 0; i < 20; i++) {
        const a = i * 2.4, r = 34 + (i * 37) % 130, px = 210 + Math.cos(a) * r * 1.35, py = 134 + Math.sin(a) * r * 0.75;
        x.fillStyle = i % 3 === 0 ? 'rgba(34,58,38,0.32)' : i % 3 === 1 ? 'rgba(50,34,44,0.3)' : 'rgba(70,52,38,0.28)';
        x.beginPath(); x.ellipse(px, py, 16 + (i * 5) % 17, 7 + (i * 3) % 8, a, 0, TAU); x.fill();
      }
      // old root veins crawling toward the centre
      x.lineCap = 'round';
      for (let i = 0; i < 10; i++) {
        const a = i * TAU / 10 + 0.25, r0 = 176 + (i % 3) * 7, r1 = 66 + (i % 2) * 12, mx = 210 + Math.cos(a + 0.16) * (r0 + r1) * 0.5, my = 134 + Math.sin(a + 0.16) * (r0 + r1) * 0.36;
        x.strokeStyle = 'rgba(27,17,16,0.6)'; x.lineWidth = 5; x.beginPath(); x.moveTo(210 + Math.cos(a) * r0 * 1.3, 134 + Math.sin(a) * r0 * 0.78); x.quadraticCurveTo(mx, my, 210 + Math.cos(a) * r1, 134 + Math.sin(a) * r1 * 0.62); x.stroke();
        x.strokeStyle = 'rgba(92,64,42,0.62)'; x.lineWidth = 2.2; x.beginPath(); x.moveTo(210 + Math.cos(a) * r0 * 1.3, 134 + Math.sin(a) * r0 * 0.78); x.quadraticCurveTo(mx, my, 210 + Math.cos(a) * r1, 134 + Math.sin(a) * r1 * 0.62); x.stroke();
      }
      // ancient rune circle: two rings, ticks and six rune marks
      x.strokeStyle = 'rgba(170,102,240,0.42)'; x.lineWidth = 2.4; x.beginPath(); x.ellipse(210, 132, 154, 86, 0, 0, TAU); x.stroke();
      x.strokeStyle = 'rgba(196,140,255,0.3)'; x.lineWidth = 1.5; x.beginPath(); x.ellipse(210, 132, 132, 73, 0, 0, TAU); x.stroke();
      for (let i = 0; i < 24; i++) {
        const a = i * TAU / 24, inner = i % 4 === 0 ? 0.84 : 0.93;
        x.strokeStyle = 'rgba(205,150,255,' + (i % 4 === 0 ? 0.55 : 0.3) + ')'; x.lineWidth = i % 4 === 0 ? 2 : 1.2;
        x.beginPath(); x.moveTo(210 + Math.cos(a) * 154 * inner, 132 + Math.sin(a) * 86 * inner); x.lineTo(210 + Math.cos(a) * 160, 132 + Math.sin(a) * 90); x.stroke();
      }
      for (let i = 0; i < 6; i++) {
        const a = i * TAU / 6 + 0.3, px = 210 + Math.cos(a) * 142, py = 132 + Math.sin(a) * 79;
        x.save(); x.translate(px, py); x.rotate(a);
        x.strokeStyle = 'rgba(224,176,255,0.55)'; x.lineWidth = 1.8; x.beginPath(); x.moveTo(-5, 4); x.lineTo(0, -5); x.lineTo(5, 4); x.moveTo(-3, 0); x.lineTo(3, 0); x.stroke(); x.restore();
      }
      // centre glow
      const cg = x.createRadialGradient(210, 132, 0, 210, 132, 68); cg.addColorStop(0, 'rgba(183,125,255,0.34)'); cg.addColorStop(0.5, 'rgba(150,90,220,0.14)'); cg.addColorStop(1, 'rgba(150,90,220,0)'); x.fillStyle = cg; x.beginPath(); x.ellipse(210, 132, 74, 42, 0, 0, TAU); x.fill();
    });
    cv('gl_root_deco', 132, 72, (x) => {
      x.fillStyle = 'rgba(8,14,10,0.34)'; x.beginPath(); x.ellipse(66, 61, 56, 8, 0, 0, TAU); x.fill();
      x.lineCap = 'round';
      const arch = (w, c) => { x.strokeStyle = c; x.lineWidth = w; x.beginPath(); x.moveTo(10, 62); x.bezierCurveTo(26, 32, 62, 22, 92, 36); x.bezierCurveTo(108, 44, 120, 56, 126, 62); x.stroke(); };
      arch(14, '#1c120f'); arch(9, '#553728'); arch(3, '#8b6544');
      const limb = (x0, y0, cx, cy, x1, y1, w, c) => { x.strokeStyle = c; x.lineWidth = w; x.beginPath(); x.moveTo(x0, y0); x.quadraticCurveTo(cx, cy, x1, y1); x.stroke(); };
      limb(58, 29, 52, 18, 38, 10, 7, '#1c120f'); limb(58, 29, 52, 18, 38, 10, 3.4, '#6b4831');
      limb(84, 33, 88, 22, 100, 14, 6, '#1c120f'); limb(84, 33, 88, 22, 100, 14, 2.8, '#6b4831');
      for (let i = 0; i < 6; i++) { const px = 30 + i * 14, py = 33 + Math.sin(i * 1.3) * 5; x.fillStyle = i % 2 ? '#3a6d43' : '#2a5637'; x.beginPath(); x.ellipse(px, py, 7, 3.6, -0.2, 0, TAU); x.fill(); x.fillStyle = 'rgba(120,168,84,0.8)'; x.beginPath(); x.ellipse(px - 1.5, py - 1.2, 3.6, 1.6, -0.2, 0, TAU); x.fill(); }
      x.fillStyle = '#1c120f'; x.beginPath(); x.arc(100, 52, 4.6, 0, TAU); x.fill(); x.fillStyle = '#a66bff'; x.beginPath(); x.ellipse(100, 50, 5, 3.2, 0, PI, TAU); x.fill(); x.fillStyle = '#ffe2ff'; x.beginPath(); x.arc(99, 50, 1.2, 0, TAU); x.fill();
    });
    cv('gl_stump', 44, 54, (x) => {
      x.fillStyle = 'rgba(8,14,10,0.34)'; x.beginPath(); x.ellipse(22, 50, 18, 5, 0, 0, TAU); x.fill();
      x.fillStyle = '#1c120f'; x.beginPath(); x.moveTo(10, 22); x.lineTo(34, 22); x.lineTo(38, 47); x.lineTo(31, 50); x.lineTo(27, 46); x.lineTo(20, 51); x.lineTo(13, 46); x.lineTo(6, 47); x.closePath(); x.fill();
      x.fillStyle = '#573927'; x.beginPath(); x.moveTo(12, 23); x.lineTo(32, 23); x.lineTo(35, 45); x.lineTo(30, 48); x.lineTo(26, 44); x.lineTo(20, 48); x.lineTo(14, 44); x.lineTo(8, 45); x.closePath(); x.fill();
      x.fillStyle = '#7d5a3c'; x.fillRect(14, 26, 3, 15); x.fillRect(29, 27, 2.5, 13);
      x.fillStyle = '#b08d61'; x.beginPath(); x.ellipse(22, 22, 13, 5, 0, 0, TAU); x.fill(); x.strokeStyle = '#75553a'; x.lineWidth = 1.4; x.beginPath(); x.ellipse(22, 22, 8.5, 3.2, 0, 0, TAU); x.stroke(); x.beginPath(); x.ellipse(22, 22, 4, 1.5, 0, 0, TAU); x.stroke();
      x.fillStyle = '#3a6d43'; x.beginPath(); x.ellipse(15, 36, 6, 3.4, -0.3, 0, TAU); x.fill(); x.beginPath(); x.ellipse(30, 40, 5, 2.8, 0.2, 0, TAU); x.fill();
    });
    cv('gl_fungus', 22, 26, (x) => {
      x.fillStyle = 'rgba(8,14,10,0.3)'; x.beginPath(); x.ellipse(11, 23, 9, 2.5, 0, 0, TAU); x.fill();
      [[7, 17, 5, 2.4], [13, 20, 5.5, 2.8], [15, 13, 4, 2.2]].forEach(([px, py, rx, ry], k) => {
        x.fillStyle = '#c7b6d8'; x.fillRect(px - 1.2, py, 2.4, 6); x.fillStyle = k === 1 ? '#9a5ee0' : '#b77dff'; x.beginPath(); x.ellipse(px, py, rx, ry, 0, PI, TAU); x.fill();
        x.fillStyle = 'rgba(255,235,255,0.8)'; x.beginPath(); x.arc(px - 1.4, py - 1, 1.1, 0, TAU); x.fill();
      });
    });
  }

  function addGloomArena(scene) {
    if (scene.areaId !== 'forest') return;
    buildGloomArenaArt(scene);
    const A = scene.area; if (!A.boss) return;
    const cx = A.boss[0], cy = A.boss[1], corrupt = !G.flags[A.bossFlag || 'boss1'];
    // clear random trees that would crowd the arena floor; the rest of Whisperwood is untouched
    (scene.treeL || []).forEach(tr => { if (Phaser.Math.Distance.Between(tr.t.x, tr.t.y, cx, cy - 10) < 205) { scene.trees.remove(tr.t, true, true); tr.dead = true; } });
    scene.treeL = (scene.treeL || []).filter(tr => !tr.dead);
    scene.glArenaGlows = [];
    scene.add.image(cx - 6, cy - 8, 'gl_ground').setDepth(1.55).setAlpha(corrupt ? 0.95 : 0.72);
    const put = (x, y, tex, flip, sc) => scene.add.image(x, y, tex).setOrigin(0.5, 0.86).setFlipX(!!flip).setScale(sc || 1).setDepth(y);
    [[cx - 190, cy - 105, false, 1], [cx + 178, cy - 132, true, 1], [cx - 205, cy + 92, false, 0.93], [cx + 186, cy + 104, true, 0.95], [cx - 78, cy - 196, false, 0.82], [cx + 58, cy + 185, false, 0.86]].forEach(r => put(r[0], r[1], 'gl_root_deco', r[2], r[3]));
    [[cx - 255, cy + 18, true], [cx + 252, cy - 78, false], [cx + 60, cy - 190, true]].forEach(r => put(r[0], r[1], 'gl_stump', r[2], 1));
    [[cx - 220, cy - 158], [cx + 222, cy + 36], [cx - 22, cy + 176], [cx + 128, cy - 182]].forEach(q => {
      put(q[0], q[1], 'gl_fungus', false, 1.1);
      if (corrupt) { const gl = scene.add.image(q[0], q[1] - 14, 'gl_glow').setBlendMode(ADD).setTint(0xb672ff).setScale(0.75).setAlpha(0.3).setDepth(q[1] + 0.2); gl.setData('base', 0.28); scene.glArenaGlows.push(gl); }
    });
    if (!corrupt) return;
    [[cx - 150, cy + 22, 0x9b6bff, 1.7, 0.24], [cx + 142, cy - 42, 0xd28aff, 1.5, 0.22], [cx + 24, cy + 132, 0x7fe8b8, 1.3, 0.2]].forEach(([x, y, tint, sc, al], i) => {
      const glow = scene.add.image(x, y, 'gl_glow').setBlendMode(ADD).setTint(tint).setScale(sc).setAlpha(al).setDepth(2.2); glow.setData('base', al + i * 0.02); scene.glArenaGlows.push(glow);
    });
    scene.time.addEvent({ delay: 420, loop: true, callback: () => {
      if (scene.areaId !== 'forest' || !scene.sys.isActive()) return;
      const b = scene.boss; if (!b || !b.active || b.dying) return;
      const x = cx + Phaser.Math.Between(-170, 170), y = cy + Phaser.Math.Between(-135, 110);
      if (scene.fxPart) scene.fxPart({ tex: 'emb_dot', x, y, vx: Phaser.Math.FloatBetween(-8, 8), vy: -Phaser.Math.FloatBetween(8, 20), life: 1500 + Math.random() * 900, sz0: 5, sz1: 1, col: Math.random() < 0.6 ? 0xb77dff : 0x9fe0a0, a0: 0.6, dep: 896 });
    } });
  }

  /* ---------- 3. ANIMATION SETUP AND BOSS INITIALISATION ---------- */
  function setupGloomAnims(scene) {
    const oldKeys = ['idle', 'move', 'run', 'prep', 'atk', 'rec', 'hurt', 'def'].map(k => 'gloomroot-' + k);
    oldKeys.forEach(k => { if (scene.anims.exists(k)) { try { scene.anims.remove(k); } catch (e) {} } });
    const ensure = (key, mood, act, repeat) => {
      if (scene.anims.exists(key)) return;
      scene.anims.create({ key, frames: Array.from({ length: GL_FR[act] }, (_, i) => ({ key: 'gl_' + mood + '_' + act + '_' + i })), frameRate: GL_RATE[act], repeat });
    };
    GL_MOODS.forEach(m => Object.keys(GL_FR).forEach(act => ensure('gloomroot-' + m + '-' + act, m, act, act === 'def' ? 0 : -1)));
    ensure('gloomroot-def', 'm3', 'def', 0); // legacy key used by the shared defeat handler (we swap it right after)
    EN_FR.gloomroot.def = GL_FR.def; EN_RATE.gloomroot.def = GL_RATE.def;
  }

  P.initGloomBoss = function (b) {
    b = b || this.boss;
    if (!b || b.type !== 'gloomroot' || b.glReady || b.dying) return;
    b.glReady = true; b.base = 1; b.r = 29; b.glFoot = 42;
    b.setScale(1); if (b.body) b.body.setCircle(26, 22, 26);
    if (this.textures.exists('gl_m1_idle_0')) b.setTexture('gl_m1_idle_0');
    b.glPatDone = 0; b.glLastPat = ''; b.glPix = 0; b.glHurtUntil = 0; b.glNextBurrow = 0; b.glAnimKey = null; b.coreOpen = false;
    if (b.glShadow && b.glShadow.active) b.glShadow.destroy();
    b.glShadow = this.add.ellipse(b.x, b.y + b.glFoot, 78, 20, 0x0b1410, 0.5).setDepth(b.y - 0.6);
    if (b.glCoreGlow && b.glCoreGlow.active) b.glCoreGlow.destroy();
    b.glCoreGlow = this.add.image(b.x, b.y + 15, 'gl_glow').setBlendMode(ADD).setTint(0xb86aff).setScale(1.4).setAlpha(0.2).setDepth(b.y + 0.3);
  };

  /* ---------- 4. GLOOMROOT FIGHT DIRECTOR ---------- */
  P.gloomPick = function (e, d) {
    let list;
    if (e.p3) list = d < 125 ? ['sweep', 'slam', 'bloom', 'erupt'] : d < 250 ? ['erupt', 'bloom', 'fan', 'sweep'] : ['bloom', 'erupt', 'fan'];
    else if (e.p2) list = d < 125 ? ['sweep', 'slam', 'fan', 'erupt'] : ['erupt', 'fan', 'erupt', 'sweep'];
    else list = d < 120 ? ['sweep', 'slam', 'sweep', 'erupt'] : ['erupt', 'fan', 'erupt'];
    let n = list[e.glPix++ % list.length];
    if (n === e.glLastPat) n = list[e.glPix++ % list.length];
    e.glLastPat = n; return n;
  };

  P.gloomHazard = function (x, y, t0, tele, r, dmg, life, kind) {
    this.addHazard({ t0, x: clamp(x, 26, WORLD_W - 26), y: clamp(y, 26, WORLD_H - 26), tele, r, dmg, el: 'earth', life, kind: kind || 'root' });
  };

  P.gloomPhase = function (e, time, n, stop) {
    if (e.body && !e.body.enable) { e.body.enable = true; e.body.reset(e.x, e.y); }
    e.state = 'phase'; e.until = time + 1100; e.atk = null; e.coreOpen = true; e.glPatDone = 0; e.glSweepHit = true; e.glAnimKey = null; e.clearTint();
    if (stop) stop(true); else e.setVelocity(0, 0);
    if (n === 2 && !e.p2) { e.p2 = true; e.spd *= 1.25; }
    if (n === 3 && !e.p3) { e.p3 = true; e.spd *= 1.28; }
    const fxCol = n === 3 ? 0xff7ae0 : 0xd28aff;
    this.ringFx(e.x, e.y, fxCol, 150, true); this.ringFx(e.x, e.y, 0xf0d0ff, 92, false);
    this.cameras.main.shake(380, 0.01); this.cameras.main.flash(200, n === 3 ? 180 : 120, 80, 220);
    this.popup(e.x, e.y - 72, n === 3 ? 'HEART OF ROT!' : 'THE GROVE ROTS!', n === 3 ? '#ff9ae8' : '#e0a0ff', 18);
    this.sparks(e.x, e.y, fxCol, 26, 54); Sfx.surge();
    this.toast(n === 3 ? 'Phase 3: the Heart of Rot! New root bloom attacks. Strike the core when it opens.' : 'Phase 2: the roots turn aggressive. Strike the core when it opens after each attack.');
    const cnt = n === 3 ? 8 : 6, rr = n === 3 ? 128 : 100;
    for (let i = 0; i < cnt; i++) { const ang = i * TAU / cnt + (n === 3 ? 0.25 : 0); this.gloomHazard(e.x + Math.cos(ang) * rr, e.y + 8 + Math.sin(ang) * rr, time + 720 + i * 30, 600, 32, Math.round(e.dmg * 0.5), 520); }
  };

  P.gloomSlam = function (e, time) {
    const p = this.player, R = 88;
    this.ringFx(e.x, e.y + 8, EL.earth.col, R, true); this.cameras.main.shake(e.p2 ? 160 : 130, 0.006); Sfx.hit();
    const can = time > this.invulUntil && time >= this.dodgeUntil && !(time < this.jumpUntil && this.jumpLift > 8);
    if (can && Phaser.Math.Distance.Between(e.x, e.y + 8, p.x, p.y) < R + 6) this.hurtPlayer(time, e, e.dmg);
    const waves = e.p3 ? 3 : e.p2 ? 2 : 1;
    for (let k = 1; k <= waves; k++) for (let j = -1; j <= 1; j++) {
      const ang = e.aim + j * (e.p3 ? 0.5 : e.p2 ? 0.46 : 0.4), dist = 56 + k * 52;
      this.gloomHazard(e.x + Math.cos(ang) * dist, e.y + 8 + Math.sin(ang) * dist, time + 160 + k * 310, 520 + k * 150, e.p3 ? 28 : 31, Math.round(e.dmg * 0.46), 470);
    }
    this.sparks(e.x, e.y + 18, 0xc8a15a, 12, 40); if (this.dustBurst) this.dustBurst(e.x, e.y + 30, 0xa5885e, 8);
  };

  P.gloomErupt = function (e, time) {
    const p = this.player, dmgS = e.p3 ? 0.6 : 0.58;
    const at = (x, y, t0, tele, r, mul, life) => this.gloomHazard(x, y, t0, tele, r, Math.round(e.dmg * mul), life);
    at(p.x, p.y, time, 660, 38, dmgS, 560);
    const off = e.glPix * 0.37;
    for (let i = 0; i < 6; i++) { const ang = i * TAU / 6 + off; at(e.x + Math.cos(ang) * 96, e.y + 8 + Math.sin(ang) * 96, time + 120 + i * 60, 680, 30, dmgS * 0.85, 520); }
    if (e.p2) [[-64, -20], [64, 20], [0, 60]].forEach((q, i) => at(p.x + q[0], p.y + q[1], time + 400 + i * 100, 660, 32, dmgS * 0.85, 520));
    if (e.p3) for (let i = 0; i < 8; i++) { const ang = i * TAU / 8 + off + 0.4; at(e.x + Math.cos(ang) * 160, e.y + 8 + Math.sin(ang) * 160, time + 600 + i * 35, 680, 32, dmgS * 0.8, 520); }
    this.sparks(e.x, e.y, EL.earth.col, 18, 46); this.sparks(e.x, e.y, 0xd28aff, 8, 32); this.cameras.main.shake(160, 0.0045);
  };

  P.gloomBloom = function (e, time) {
    const p = this.player, dmgS = 0.5;
    const at = (x, y, t0, tele, r, mul, life) => this.gloomHazard(x, y, t0, tele, r, Math.round(e.dmg * mul), life);
    at(p.x, p.y, time + 100, 660, 38, 0.58, 560);
    const radii = [72, 124, 176];
    for (let ring = 0; ring < radii.length; ring++) for (let i = 0; i < 6; i++) {
      const ang = i * TAU / 6 + ring * 0.55 + 0.2;
      at(e.x + Math.cos(ang) * radii[ring], e.y + 8 + Math.sin(ang) * radii[ring], time + ring * 300 + i * 42, 640, 30, dmgS, 480);
    }
    this.ringFx(e.x, e.y, 0xff8ae8, 120, false); this.ringFx(e.x, e.y, 0xd28aff, 190, false);
    this.sparks(e.x, e.y, 0xff9af2, 22, 54); this.cameras.main.shake(220, 0.006);
  };

  P.gloomRecover = function (e, time, atk) {
    e.state = 'recover'; e.coreOpen = true; e.glSweepHit = true;
    const dur = e.p3 ? (atk === 'bloom' ? 700 : atk === 'slam' ? 680 : 660) : e.p2 ? (atk === 'slam' ? 820 : 800) : (atk === 'slam' ? 980 : atk === 'erupt' ? 1000 : 900);
    e.until = time + dur; e.cd = e.until + (e.p3 ? 760 : e.p2 ? 980 : 1350);
    e.glPatDone = (e.glPatDone || 0) + 1;
    this.popup(e.x, e.y - 68, 'CORE EXPOSED!', '#e6a8ff', 13); this.ringFx(e.x, e.y, 0xd28aff, 46, false); Sfx.react();
  };

  P.gloomExecute = function (e, time, stop) {
    e.clearTint(); e.glAtkAt = time; e.coreOpen = false; e.glSweepHit = false;
    const aim = e.aim, el = 'earth';
    if (e.atk === 'sweep') {
      e.state = 'sweep'; e.until = time + 380; stop(true); Sfx.elem(el); this.cameras.main.shake(90, 0.003);
      this.sparks(e.x + Math.cos(aim) * 34, e.y + 8 + Math.sin(aim) * 34, 0xd28aff, 7, 28);
    } else if (e.atk === 'slam') {
      e.state = 'slam'; e.until = time + 360; stop(true); this.gloomSlam(e, time);
    } else if (e.atk === 'fan') {
      e.state = 'fan'; e.until = time + 300; stop(true);
      const n = e.p3 ? 9 : e.p2 ? 7 : 5, spread = e.p3 ? 1.25 : e.p2 ? 1.05 : 0.85, sp = e.p3 ? 148 : e.p2 ? 138 : 128, dmg = Math.round(e.dmg * (e.p3 ? 0.5 : e.p2 ? 0.48 : 0.46));
      const ox = e.x + Math.cos(aim) * 18, oy = e.y + 6 + Math.sin(aim) * 14;
      for (let i = 0; i < n; i++) { const ang = aim + (i - (n - 1) / 2) * (spread / (n - 1)); this.spawnShot(ox, oy, ang, sp, 2400, dmg, el, { boss: 1 }, 0); }
      this.sparks(ox, oy, 0xd98cff, 10, 34); Sfx.elem(el);
    } else if (e.atk === 'erupt') {
      e.state = 'erupt'; e.until = time + 380; stop(true); this.gloomErupt(e, time);
    } else {
      e.state = 'bloom'; e.until = time + 460; stop(true); this.gloomBloom(e, time);
    }
  };

  P.gloomEmergePoint = function (e) {
    const p = this.player, base = Math.random() * TAU;
    for (let k = 0; k < 16; k++) {
      const ang = base + k * 1.9, dist = 140 + Math.random() * 35;
      const x = clamp(p.x + Math.cos(ang) * dist, 110, WORLD_W - 110), y = clamp(p.y + Math.sin(ang) * dist * 0.85, 150, WORLD_H - 100);
      if (Math.hypot(x - p.x, y - p.y) < 115) continue;
      let blocked = false;
      for (const tr of this.trees.getChildren()) { if (tr.active && Phaser.Math.Distance.Between(x, y, tr.x, tr.y) < 58) { blocked = true; break; } }
      if (!blocked) return { x, y };
    }
    return { x: clamp(p.x + 150, 110, WORLD_W - 110), y: clamp(p.y + 20, 150, WORLD_H - 100) };
  };

  P.gloomBurrow = function (e, time, stop) {
    e.state = 'burrow'; e.coreOpen = false; e.atk = null; e.clearTint(); e.glSweepHit = true;
    e.until = time + (e.p3 ? 440 : 520);
    e.glBurrowTo = this.gloomEmergePoint(e);
    e.glAnimKey = null;
    if (stop) stop(true); else e.setVelocity(0, 0);
    if (e.body) e.body.enable = false;
    if (this.dustBurst) this.dustBurst(e.x, e.y + 30, 0x9b7a52, 10);
    this.ringFx(e.x, e.y + 8, 0xb77dff, 46, false); Sfx.cast();
  };

  P.gloomrootAI = function (e, time, d, a, go, stop, vuln, spd) {
    const T = TYPES[e.type], p = this.player;
    if (!e.glReady) this.initGloomBoss(e);
    if (e.glPatDone === undefined) { e.glPatDone = 0; e.glLastPat = ''; e.glPix = 0; e.glHurtUntil = 0; e.glNextBurrow = 0; }
    const hpR = e.hp / e.maxHp;
    if (e.state !== 'phase' && e.state !== 'burrow' && e.state !== 'emerge') {
      if (!e.p2 && hpR <= 0.64) this.gloomPhase(e, time, 2, stop);
      else if (e.p2 && !e.p3 && hpR <= 0.32) this.gloomPhase(e, time, 3, stop);
    }
    switch (e.state) {
      case 'idle':
        e.coreOpen = false; stop(true);
        if (d < T.detect) { e.state = 'chase'; e.cd = time + 900; this.toast('The Gloomroot awakens. Wind cuts rot! Strike its core when it opens.'); this.ringFx(e.x, e.y, 0x9b59d0, 120, true); Sfx.warn(); }
        break;
      case 'phase':
        stop(true); e.coreOpen = true;
        if (time >= e.until) { e.coreOpen = false; e.state = 'chase'; e.cd = time + 720; e.glPatDone = 0; this.ringFx(e.x, e.y, e.p3 ? 0xff7ae0 : 0xd28aff, 110, true); this.sparks(e.x, e.y, e.p3 ? 0xff7ae0 : 0xd28aff, 18, 46); }
        break;
      case 'chase': {
        e.coreOpen = false;
        if (d > 340 && time > (e.glNextBurrow || 0)) { e.glNextBurrow = time + 5200; this.gloomBurrow(e, time, stop); break; }
        if (d > 100) go(a, spd); else if (d < 64) go(a + PI, spd * 0.5); else go(a + PI / 2 * (e.dir || 1), spd * 0.45);
        if (d < e.r + 8 && vuln) this.hurtPlayer(time, e, e.touch);
        if (time > e.cd) {
          const pat = this.gloomPick(e, d);
          e.atk = pat; e.aim = a; e.castAngle = a; e.state = 'windup';
          e.until = time + (GL_WIND[pat] || 680); e.glSweepHit = false; e.glAnimKey = null;
          stop(true); Sfx.warn();
          this.bossCast(e, GL_NAMES[pat], e.p3 ? '#ff8ae6' : '#d98cff');
        }
        break;
      }
      case 'windup':
        stop(true); e.coreOpen = false;
        if (time < e.until - 200) { e.aim = a; e.castAngle = a; }
        e.setTint(e.p3 ? 0xff9ae8 : e.p2 ? 0xd59aff : 0xd98cff);
        if (time >= e.until) this.gloomExecute(e, time, stop);
        break;
      case 'sweep': {
        stop(true);
        const k = clamp((time - e.glAtkAt) / 380, 0, 1);
        if (!e.glSweepHit && k >= 0.22 && k <= 0.78) {
          const ox = e.x, oy = e.y + 8, dx = p.x - ox, dy = p.y - oy, pd = Math.hypot(dx, dy);
          const R = e.p3 ? 148 : e.p2 ? 138 : 128, half = e.p3 ? 1.42 : e.p2 ? 1.32 : 1.2;
          const diff = Math.abs(Phaser.Math.Angle.Wrap(Math.atan2(dy, dx) - e.aim));
          if (pd < R + 8 && diff < half && vuln && !(time < this.jumpUntil && this.jumpLift > 8)) { e.glSweepHit = true; this.hurtPlayer(time, e, Math.round(e.dmg * 0.85)); }
        }
        if (time >= e.until) {
          if (e.p2) { // lingering root cracks along the swept arc
            const R = e.p3 ? 108 : 100, half = e.p3 ? 1.3 : 1.12, n = e.p3 ? 5 : 3;
            for (let i = 0; i < n; i++) { const ang = e.aim + (i - (n - 1) / 2) * (half * 1.5 / Math.max(1, n - 1)); this.gloomHazard(e.x + Math.cos(ang) * R, e.y + 8 + Math.sin(ang) * R, time + 60 + i * 55, 430, 25, Math.round(e.dmg * 0.4), 380); }
          }
          this.gloomRecover(e, time, 'sweep');
        }
        break;
      }
      case 'slam': case 'fan': case 'erupt': case 'bloom':
        stop(true);
        if (time >= e.until) this.gloomRecover(e, time, e.atk);
        break;
      case 'recover':
        stop(true); e.coreOpen = true;
        if (time >= e.until) {
          e.coreOpen = false;
          if (e.hp <= 0) break;
          if (e.glPatDone >= (e.p3 ? 2 : 3)) { e.glPatDone = 0; e.glNextBurrow = time + 4500; this.gloomBurrow(e, time, stop); }
          else { e.state = 'chase'; e.cd = time + (e.p3 ? 760 : e.p2 ? 980 : 1350); }
        }
        break;
      case 'burrow':
        stop(true); e.coreOpen = false;
        if (time >= e.until) {
          const dst = e.glBurrowTo || { x: e.x, y: e.y };
          e.x = dst.x; e.y = dst.y; e.setVelocity(0, 0);
          const em = e.p3 ? 620 : 760;
          e.state = 'emerge'; e.until = time + em; e.glAnimKey = null;
          this.addHazard({ t0: time, x: e.x, y: e.y + 8, tele: em - 90, dmgDur: 200, life: 300, r: 56, dmg: Math.round(e.dmg * 0.5), el: 'earth', kind: 'emerge' });
          if (this.dustBurst) this.dustBurst(e.x, e.y + 26, 0x9b7a52, 7); Sfx.cast();
        }
        break;
      case 'emerge':
        stop(true); e.coreOpen = false;
        if (time >= e.until) {
          if (e.body) { e.body.enable = true; e.body.reset(e.x, e.y); }
          e.setVelocity(0, 0);
          e.state = 'recover'; e.until = time + (e.p3 ? 720 : 900); e.coreOpen = true; e.glAnimKey = null;
          e.cd = e.until + (e.p3 ? 760 : e.p2 ? 980 : 1300); e.glPatDone = 0;
          this.ringFx(e.x, e.y, 0xd28aff, 72, false);
          this.popup(e.x, e.y - 66, 'CORE EXPOSED!', '#e6a8ff', 14); Sfx.react();
        }
        break;
      default: e.state = 'chase';
    }
  };

  /* ---------- 5. PRESENTATION: FRAME CHOICE, SHADOWS, CORE GLOW ---------- */
  P.gloomrootAnim = function (e, time) {
    if (!e.active || !e.anims) return;
    const mood = e.p3 ? 'm3' : e.p2 ? 'm2' : 'm1', st = e.state;
    let act = 'idle';
    if (st === 'phase') act = 'phase';
    else if (st === 'burrow') act = 'burrow';
    else if (st === 'emerge') act = 'emerge';
    else if (time < e.stun || (time < (e.glHurtUntil || 0) && st !== 'windup')) act = 'hurt';
    else if (st === 'windup') act = 'prep_' + (GL_WIND[e.atk] ? e.atk : 'sweep');
    else if (st === 'sweep' || st === 'slam' || st === 'fan' || st === 'erupt' || st === 'bloom') act = st;
    else if (st === 'recover') act = 'rec';
    else if (st === 'idle') act = 'idle';
    else { const sp = e.body ? Math.hypot(e.body.velocity.x, e.body.velocity.y) : 0; act = sp > 8 ? 'move' : 'idle'; }
    const key = 'gloomroot-' + mood + '-' + act, a = e.anims;
    if (e.glAnimKey !== key || !a.isPlaying || !a.currentAnim || a.currentAnim.key !== key) { e.glAnimKey = key; a.play(key, true); }
    let ts = 1;
    if (act === 'move') ts = clamp((e.body ? Math.hypot(e.body.velocity.x, e.body.velocity.y) : 0) / Math.max(1, TYPES.gloomroot.spd), 0.6, 1.35);
    else if (GL_ATKS.indexOf(act) >= 0) { const dur = Math.max(160, e.until - (e.glAtkAt || time)); ts = clamp((GL_FR[act] / GL_RATE[act] * 1000) / dur, 0.65, 1.9); }
    a.timeScale = ts;
    let fx = e.faceX || 1;
    if ((act.indexOf('prep_') === 0) || GL_ATKS.indexOf(act) >= 0) fx = Math.cos(e.aim || 0) < 0 ? -1 : 1;
    else if (act === 'move' && e.body && Math.abs(e.body.velocity.x) > 3) fx = e.body.velocity.x < 0 ? -1 : 1;
    e.faceX = fx; e.setFlipX(fx < 0);
    if (e.angle !== 0) e.angle = 0;
    if (e.scaleX !== e.base || e.scaleY !== e.base) e.setScale(e.base);
    const sh = e.glShadow;
    if (sh && sh.active) {
      let sx = 1, al = 0.5;
      if (act === 'burrow') { const k = clamp((e.until - time) / (e.p3 ? 440 : 520), 0, 1); sx = 0.55 + 0.45 * k; al = 0.2 + 0.3 * k; }
      else if (act === 'emerge') { const k = clamp(1 - (e.until - time) / (e.p3 ? 620 : 760), 0, 1); sx = 0.55 + 0.45 * k; al = 0.2 + 0.3 * k; }
      else if (act === 'move') sx = 1 + Math.sin(time * 0.012) * 0.03;
      sh.setPosition(e.x, e.y + e.glFoot).setScale(sx, 1).setAlpha(al).setDepth(e.y - 0.6);
    }
    const gl = e.glCoreGlow;
    if (gl && gl.active) {
      const pulse = 0.5 + 0.5 * Math.sin(time / (e.p3 ? 150 : 220));
      let al = e.p3 ? 0.34 + 0.2 * pulse : e.p2 ? 0.24 + 0.12 * pulse : 0.15;
      if (e.coreOpen) al = 0.55 + 0.35 * pulse;
      const sc = e.coreOpen ? 2.2 + 0.25 * pulse : (e.p3 ? 1.75 : 1.35) + 0.12 * pulse;
      gl.setPosition(e.x, e.y + 15).setAlpha(al).setScale(sc).setTint(e.p3 ? 0xff8ae8 : e.coreOpen ? 0xd28aff : 0xb86aff).setDepth(e.y + 0.3);
    }
  };

  P.drawGloomWarn = function (time) {
    const g = this.glWarnG; if (!g) return; g.clear();
    if (this.dead || UI.open) return; // no warnings, glow pulse or spores while paused or after defeat
    const glows = this.glArenaGlows || [], b = this.boss, live = b && b.active && !b.dying && b.glReady;
    if (live) for (let i = 0; i < glows.length; i++) {
      const o = glows[i]; if (!o.active) continue;
      const base = o.getData('base') || 0.22, boost = b.p3 ? 1.7 : b.p2 ? 1.35 : 1;
      o.setAlpha(base * boost * (0.8 + 0.25 * Math.sin(time / 620 + i * 1.7)));
    }
    if (!live || b.state === 'idle') return;
    const e = b, col = e.p3 ? 0xff7ae0 : e.p2 ? 0xd28aff : 0xb77dff, bright = 0xffe6ff, ox = e.x, oy = e.y + 8;
    if (e.coreOpen) {
      const rr = 42 + 3 * Math.sin(time / 180);
      g.lineStyle(2.6, col, 0.62 + 0.25 * Math.sin(time / 120));
      for (let k = 0; k < 4; k++) { const a0 = time / 900 + k * TAU / 4; g.beginPath(); g.arc(e.x, oy, rr, a0, a0 + 0.85); g.strokePath(); }
      g.lineStyle(1.4, bright, 0.5); g.strokeCircle(e.x, oy, rr + 7);
    }
    if (e.state === 'windup') {
      const k = clamp(1 - (e.until - time) / ((GL_WIND[e.atk] || 680) * 0.9), 0, 1), pulse = 0.55 + 0.3 * Math.sin(time / 65);
      if (e.atk === 'sweep') {
        const R = e.p3 ? 148 : e.p2 ? 138 : 128, half = e.p3 ? 1.42 : e.p2 ? 1.32 : 1.2;
        g.fillStyle(col, 0.08 + 0.12 * k); g.slice(ox, oy, R, e.aim - half, e.aim + half, false); g.fillPath();
        g.lineStyle(2.6, col, 0.85).beginPath(); g.arc(ox, oy, R, e.aim - half, e.aim + half, false); g.strokePath();
        g.lineStyle(1.5, bright, 0.5).beginPath(); g.arc(ox, oy, R * 0.62, e.aim - half * 0.85, e.aim + half * 0.85, false); g.strokePath();
        g.lineStyle(1.2, bright, 0.35).lineBetween(ox, oy, ox + Math.cos(e.aim - half) * R, oy + Math.sin(e.aim - half) * R).lineBetween(ox, oy, ox + Math.cos(e.aim + half) * R, oy + Math.sin(e.aim + half) * R);
      } else if (e.atk === 'slam') {
        const R = 88; g.fillStyle(col, 0.07 + 0.12 * k).fillCircle(ox, oy, R);
        g.lineStyle(2.6, col, pulse + 0.2).strokeCircle(ox, oy, R);
        g.lineStyle(2, bright, 0.7).strokeCircle(ox, oy, Math.max(4, R * (1 - k)));
        for (let j = 0; j < 8; j++) { const a = j * TAU / 8 + k * 1.4; g.lineStyle(1.6, col, 0.6).lineBetween(ox + Math.cos(a) * R * 0.8, oy + Math.sin(a) * R * 0.8, ox + Math.cos(a) * R, oy + Math.sin(a) * R); }
      } else if (e.atk === 'fan') {
        const R = 168, half = (e.p3 ? 1.25 : e.p2 ? 1.05 : 0.85) * 0.5;
        g.fillStyle(col, 0.06 + 0.1 * k); g.slice(ox, e.y + 6, R, e.aim - half, e.aim + half, false); g.fillPath();
        g.lineStyle(2, col, 0.75).beginPath(); g.arc(ox, e.y + 6, R, e.aim - half, e.aim + half, false); g.strokePath();
        for (let j = -1; j <= 1; j++) { const a = e.aim + j * half * 0.8; g.lineStyle(1.4, bright, 0.4).lineBetween(ox, e.y + 6, ox + Math.cos(a) * R * 0.82, e.y + 6 + Math.sin(a) * R * 0.82); }
      } else if (e.atk === 'erupt') {
        g.fillStyle(col, 0.06 + 0.08 * k).fillCircle(ox, oy, 62);
        g.lineStyle(2.4, col, pulse).strokeCircle(ox, oy, 62); g.lineStyle(1.5, bright, 0.5).strokeCircle(ox, oy, 44 + 8 * Math.sin(time / 120));
        for (let j = 0; j < 6; j++) { const a = j * TAU / 6 + time / 480; g.beginPath(); g.arc(ox, oy, 78, a, a + 0.42); g.strokePath(); }
        g.lineStyle(1.2, col, 0.4).lineBetween(e.x, oy, this.player.x, this.player.y);
      } else { // bloom
        [72, 124, 176].forEach((R, j) => { g.lineStyle(2.2, col, 0.4 + 0.22 * Math.sin(time / 110 + j)); g.strokeCircle(ox, oy, R); g.lineStyle(1.2, bright, 0.24); g.strokeCircle(ox, oy, R * 0.72); });
        g.lineStyle(1.2, col, 0.35);
        for (let j = 0; j < 6; j++) { const a = j * TAU / 6 + 0.2 + time / 900; g.lineBetween(ox + Math.cos(a) * 24, oy + Math.sin(a) * 24, ox + Math.cos(a) * 184, oy + Math.sin(a) * 184); }
      }
    } else if (e.state === 'sweep') {
      const R = e.p3 ? 148 : e.p2 ? 138 : 128, half = e.p3 ? 1.42 : e.p2 ? 1.32 : 1.2, k = clamp((time - e.glAtkAt) / 380, 0, 1), a1 = e.aim - half + 2 * half * k;
      g.fillStyle(col, 0.2 * (1 - k * 0.5)); g.slice(ox, oy, R, e.aim - half, a1, false); g.fillPath();
      g.lineStyle(3.4, bright, 0.85 * (1 - k * 0.6)); g.beginPath(); g.arc(ox, oy, R - 4, e.aim - half, a1, false); g.strokePath();
      g.lineStyle(2, col, 0.7).beginPath(); g.arc(ox, oy, R - 13, e.aim - half, a1, false); g.strokePath();
    } else if (e.state === 'slam' || e.state === 'erupt' || e.state === 'bloom') {
      const k = clamp((time - e.glAtkAt) / Math.max(160, e.until - e.glAtkAt), 0, 1), R = 88 + 44 * k;
      g.lineStyle(3, col, 0.65 * (1 - k)).strokeCircle(ox, oy, R);
      g.lineStyle(1.6, bright, 0.4 * (1 - k)).strokeCircle(ox, oy, R * 0.75);
    } else if (e.state === 'burrow') {
      const dst = e.glBurrowTo;
      if (dst) {
        const dx = dst.x, dy = dst.y + 8, rr = 56 + 4 * Math.sin(time / 90);
        g.fillStyle(0x2a1638, 0.17).fillCircle(dx, dy, 58);
        g.lineStyle(2.6, col, 0.78).strokeCircle(dx, dy, rr); g.lineStyle(1.6, bright, 0.5).strokeCircle(dx, dy, rr * 0.62);
        for (let j = 0; j < 7; j++) { const a = j * TAU / 7 + time / 420; g.lineStyle(2.2, col, 0.6).lineBetween(dx + Math.cos(a) * 30, dy + Math.sin(a) * 30, dx + Math.cos(a) * 52, dy + Math.sin(a) * 52); }
      }
    } else if (e.state === 'emerge') {
      const k = clamp(1 - (e.until - time) / (e.p3 ? 620 : 760), 0, 1), rr = 56 + 3 * Math.sin(time / 80);
      g.lineStyle(2.4, col, 0.7).strokeCircle(ox, oy, rr);
      g.lineStyle(1.6, bright, 0.6).strokeCircle(ox, oy, Math.max(4, rr * (1 - k)));
    }
    // drifting spores from the crown, stronger in later phases
    if (this.fxPart && time > (this.glMoteAt || 0)) {
      this.glMoteAt = time + (e.p3 ? 85 : e.p2 ? 140 : 240);
      const c = e.p3 ? (Math.random() < 0.6 ? 0xff8ae8 : 0xc07dff) : e.p2 ? 0xc887ff : 0xb6e08a;
      this.fxPart({ tex: 'emb_dot', x: e.x + Phaser.Math.Between(-22, 22), y: e.y - 26 + Phaser.Math.Between(-10, 6), vx: Phaser.Math.FloatBetween(-10, 10), vy: -Phaser.Math.FloatBetween(10, 24), life: 900 + Math.random() * 600, sz0: e.p3 ? 6.5 : 5, sz1: 1, col: c, a0: 0.7, dep: 896 });
    }
  };

  /* ---------- 6. HOOKS INTO THE EXISTING GAME ---------- */
  const prevBossAI = P.bossAI;
  P.bossAI = function (e, time, d, a, go, stop, vuln, spd) {
    if (e.type === 'gloomroot') return this.gloomrootAI(e, time, d, a, go, stop, vuln, spd);
    return prevBossAI.call(this, e, time, d, a, go, stop, vuln, spd);
  };

  const prevCreate = P.create;
  P.create = function () {
    prevCreate.call(this);
    this.glArenaGlows = [];
    buildGloomArt(this);
    addGloomArena(this);
    setupGloomAnims(this);
    this.glWarnG = this.add.graphics().setDepth(4.35);
    this.glMoteAt = 0;
    this.initGloomBoss(this.boss);
  };

  const prevUpdate = P.update;
  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    this.drawGloomWarn(time);
  };

  const prevEnemyAnim = P.updateEnemyAnim;
  P.updateEnemyAnim = function (e, time) {
    if (e && e.type === 'gloomroot' && e.glReady && !e.dying) return this.gloomrootAnim(e, time);
    return prevEnemyAnim.call(this, e, time);
  };

  const prevHitEnemy = P.hitEnemy;
  P.hitEnemy = function (e, a, dmg, time, big, el, o) {
    if (!e || e.type !== 'gloomroot' || e.dying) return prevHitEnemy.call(this, e, a, dmg, time, big, el, o);
    if (!e.glReady) this.initGloomBoss(e);
    if (e.state === 'burrow' || e.state === 'emerge') { // underground: nothing to hit
      if (time > (e.glMissAt || 0)) { e.glMissAt = time + 380; this.popup(e.x, e.y - 58, 'BURROWED', '#bfa8d8', 11); }
      return;
    }
    const open = !!e.coreOpen, prevState = e.state, prevUntil = e.until, prevCd = e.cd, prevAtk = e.atk, prevStun = e.stun || 0;
    const oo = Object.assign({}, o || {});
    if (!open) oo.kb = (oo.kb || 0) * 0.3;
    prevHitEnemy.call(this, e, a, dmg * (open ? (el === 'wind' ? 1.25 : 1.05) : 0.55), time, big, el, oo);
    if (!e.active || e.dying) return;
    // Gloomroot is never stun-locked out of its recovery window and its wind-ups are not cancelled by hits
    e.state = prevState; e.until = prevUntil; e.cd = prevCd; e.atk = prevAtk; e.coreOpen = open;
    if (open) {
      if (prevState === 'phase') e.stun = prevStun; // a phase change cannot be interrupted
      else {
        e.stun = Math.min(Math.max(prevStun, time + (el === 'wind' ? 90 : 65)), time + 420);
        e.glHurtUntil = time + (el === 'wind' ? 130 : 80);
      }
      if (time > (e.glCoreMsgAt || 0)) { e.glCoreMsgAt = time + 700; this.popup(e.x, e.y - 86, el === 'wind' ? 'CORE STRUCK!' : 'CORE HIT!', '#f0d0ff', 12); }
      this.ringFx(e.x, e.y + 12, el === 'wind' ? 0xaef0c8 : 0xd28aff, 26, false);
    } else e.stun = 0;
  };

  const prevKillEnemy = P.killEnemy;
  P.killEnemy = function (e) {
    if (!e || e.type !== 'gloomroot' || e.dying) return prevKillEnemy.call(this, e);
    const mood = e.p3 ? 'm3' : e.p2 ? 'm2' : 'm1';
    prevKillEnemy.call(this, e);
    if (e.active && e.anims) { try { e.anims.stop(); e.anims.play('gloomroot-' + mood + '-def', true); } catch (err) {} }
    if (e.glCoreGlow && e.glCoreGlow.active) { const gl = e.glCoreGlow; this.tweens.add({ targets: gl, alpha: 0, duration: 240, onComplete: () => { if (gl.active) gl.destroy(); } }); }
    const deathMs = enemyAnimMs('gloomroot', 'def');
    if (e.glShadow && e.glShadow.active) { const sh = e.glShadow; this.tweens.add({ targets: sh, alpha: 0, scaleX: 0.6, duration: Math.max(200, deathMs - 220), delay: 120, onComplete: () => { if (sh.active) sh.destroy(); } }); }
    this.popup(e.x, e.y - 76, 'GLOOMROOT CLEANSED', '#e6d6ff', 18);
    this.cameras.main.flash(180, 150, 110, 220); this.cameras.main.shake(420, 0.008); Sfx.surge();
    const col = e.p3 ? 0xff8ae8 : 0xd28aff, ex = e.x, ey = e.y;
    this.time.delayedCall(140, () => { if (!this.sys.isActive()) return; this.ringFx(ex, ey, col, 140, true); this.sparks(ex, ey, 0x9fe0a0, 24, 52); this.sparks(ex, ey, 0xd28aff, 14, 40); });
    this.time.delayedCall(380, () => { if (!this.sys.isActive()) return; this.ringFx(ex, ey, 0xb6ff9a, 100, false); });
    (this.glArenaGlows || []).forEach(g => this.tweens.add({ targets: g, alpha: 0, duration: 1600 }));
  };

  const prevDrawBossBar = P.drawBossBar;
  P.drawBossBar = function (u, B) {
    if (!B || B.type !== 'gloomroot') return prevDrawBossBar.call(this, u, B);
    const L = this.L, x = L.bossX, y = L.bossY, w = L.bossW, r = Math.max(0, B.hp / B.maxHp);
    const p3 = !!B.p3, p2 = !!B.p2, col = p3 ? 0xff6ad5 : p2 ? 0xb77dff : 0x8fd36b, edge = p3 ? 0xffb8f0 : p2 ? 0xe2c0ff : 0xd8cf9a;
    u.fillStyle(0x090a14, 0.9).fillRoundedRect(x - 3, y - 3, w + 6, 14, 6);
    u.fillStyle(0x1a1024, 1).fillRoundedRect(x, y, w, 8, 3.5);
    if (r > 0.02) {
      u.fillStyle(col, 1).fillRoundedRect(x, y, Math.max(3, w * r), 8, 3.5);
      u.fillStyle(0xffffff, 0.3).fillRoundedRect(x + 1, y + 1, Math.max(0, w * r - 2), 2.5, 1.2);
      if (B.coreOpen) u.fillStyle(0xffffff, 0.22 + 0.2 * Math.sin(this.time.now / 90)).fillRoundedRect(x + 1, y + 1, Math.max(0, w * r - 2), 6, 2);
    }
    u.lineStyle(1.2, 0xf4e8ff, 0.5).lineBetween(x + w * 0.64, y + 1, x + w * 0.64, y + 7).lineBetween(x + w * 0.32, y + 1, x + w * 0.32, y + 7);
    u.lineStyle(1.5, edge, 0.9).strokeRoundedRect(x - 3, y - 3, w + 6, 14, 6);
  };

  // extend the existing test/introspection hook with the new boss fields (no gameplay effect)
  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null;
        if (s && s.boss && sc && sc.boss) { const b = sc.boss; s.boss.p3 = !!b.p3; s.boss.coreOpen = !!b.coreOpen; s.boss.atk = b.atk || null; s.boss.patDone = b.glPatDone || 0; s.boss.mood = b.p3 ? 'm3' : b.p2 ? 'm2' : 'm1'; }
        return s;
      } });
    }
    flow.version = '1.41';
  }
})();
