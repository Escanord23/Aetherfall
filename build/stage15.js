/* =====================================================================================
   AETHERFALL - STAGE 15: ASHEN WARDEN BOSS EVOLUTION
   Loaded after Stage 14. It changes only the Ashen Warden and the Cinder Caverns arena.
   Gloomroot, saves, rewards, controls and mobile layout are preserved. Also adds the
   inventory "Reset progress" button and confirmation dialog.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallBoss15) return; window.__aetherfallBoss15 = true;
  const P = Game.prototype, TAU = Math.PI * 2, PI = Math.PI, ADD = Phaser.BlendModes.ADD;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const rgba = (hex, a) => { const v = parseInt(hex.slice(1), 16); return 'rgba(' + ((v >> 16) & 255) + ',' + ((v >> 8) & 255) + ',' + (v & 255) + ',' + a + ')'; };
  const WD_VENTS = [[330, 380], [670, 380], [340, 570], [660, 570]];

  /* ---------- 1. ASHEN WARDEN ART ---------- */
  const WD_PAL = {
    m1: { edge: '#0b0c10', dark: '#1a1c22', mid: '#333844', light: '#5b6372', hi: '#8f9aaa', wood: '#3a2418', brass: '#b8894a', brassHi: '#f0d08a', cloth: '#7a2a22', clothD: '#351411', clothHi: '#b85a3a', cape: '#401a16', capeD: '#1f0c0b', molten: '#ff6a24', moltenHi: '#ffd27a', core: '#ff7a2a', coreHi: '#fff0c0', coreBlue: '#7fdcff', steam: '#bfe8ff', visor: '#ffb347', visorFury: '#fff0c0', visorHalf: '#c97a3a', visorOff: '#5a2a1a' },
    m2: { edge: '#09090c', dark: '#18171d', mid: '#302c36', light: '#5e5662', hi: '#a0918e', wood: '#3d2016', brass: '#c99650', brassHi: '#ffe3a0', cloth: '#7a1e18', clothD: '#300e0c', clothHi: '#d86432', cape: '#4a1712', capeD: '#210a09', molten: '#ff7a24', moltenHi: '#ffe0a0', core: '#ff8a2a', coreHi: '#fff6d8', coreBlue: '#8fe4ff', steam: '#d4f2ff', visor: '#ffbf5a', visorFury: '#fff6d8', visorHalf: '#d8843a', visorOff: '#6a301a' },
    m3: { edge: '#07070a', dark: '#14131a', mid: '#2a252f', light: '#5a4c56', hi: '#b09a96', wood: '#4a2416', brass: '#e0aa5c', brassHi: '#fff4c4', cloth: '#8a1e16', clothD: '#3a0d0b', clothHi: '#ff7a3a', cape: '#5a1a12', capeD: '#260a08', molten: '#ff9a2a', moltenHi: '#ffffff', core: '#ffb347', coreHi: '#ffffff', coreBlue: '#9fecff', steam: '#e8f8ff', visor: '#ffd27a', visorFury: '#ffffff', visorHalf: '#ffb347', visorOff: '#7a3a1a' }
  };
  const WD_FR = { idle: 6, move: 8, prep_slam: 4, prep_fan: 4, prep_rain: 4, prep_rush: 4, prep_cataclysm: 5, slam: 5, fan: 4, rain: 4, rush: 6, cataclysm: 6, rec: 4, rec_open: 4, stagger: 4, hurt: 2, phase: 6, def: 6 };
  const WD_RATE = { idle: 5, move: 8, prep_slam: 5, prep_fan: 5, prep_rain: 5, prep_rush: 5, prep_cataclysm: 4.5, slam: 11, fan: 10, rain: 9, rush: 12, cataclysm: 8, rec: 3.5, rec_open: 3.5, stagger: 4, hurt: 10, phase: 6, def: 5 };
  const WD_MOODS = ['m1', 'm2', 'm3'];
  const WD_ATKS = ['slam', 'fan', 'rain', 'rush', 'cataclysm'];
  const WD_WIND = { slam: 760, fan: 680, rain: 820, rush: 760, cataclysm: 1120 };
  const WD_NAMES = { slam: 'MAGMA SLAM', fan: 'EMBER FAN', rain: 'CINDER RAIN', rush: 'FURNACE RUSH', cataclysm: 'MOLTEN CATACLYSM' };

  function paintWarden(x, mood, act, fi, n) {
    const C = WD_PAL[mood], t = n > 1 ? fi / (n - 1) : 0, i = fi;
    let bob = 0, sink = 0, dx = 0, rot = 0, stepL = 0, stepR = 0, liftL = 0, liftR = 0, armL = [38, 82], armR = [86, 76], maulA = 1.35, cape = 0, headBob = 0, headTilt = 0, glow = 0.5, core = 1, visor = 'idle', special = null, open = false, crackMul = 1;
    const mix = (a, b, k) => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];

    if (act === 'idle') { bob = Math.sin(t * TAU) * 1.4; headBob = Math.sin(t * TAU + 0.7) * 0.8; cape = Math.sin(t * TAU + 0.5) * 1.4; glow = 0.46 + 0.1 * Math.sin(t * TAU); core = 1 + 0.06 * Math.sin(t * TAU); }
    else if (act === 'move') { const ph = t * TAU; bob = -Math.abs(Math.sin(ph)) * 2.6; rot = Math.sin(ph) * 0.035; stepL = Math.sin(ph) * 8; stepR = -Math.sin(ph) * 8; liftL = Math.max(0, Math.sin(ph)) * 4.5; liftR = Math.max(0, -Math.sin(ph)) * 4.5; armL = [38, 82 + Math.sin(ph) * 3]; armR = [86, 76 + Math.sin(ph) * 2]; maulA = 1.35 + Math.sin(ph) * 0.07; cape = Math.sin(ph + 0.8) * 3; glow = 0.5; }
    else if (act === 'prep_slam') { armR = mix([86, 76], [80, 44], t); armL = mix([38, 82], [70, 48], t); maulA = 1.35 - 3.15 * t; bob = -2 * t; rot = -0.06 * t; glow = 0.65 + 0.45 * t; core = 1 + 0.12 * t; visor = 'fury'; cape = -4 * t; headTilt = -0.03 * t; }
    else if (act === 'slam') { armR = mix([80, 44], [88, 82], t); armL = mix([70, 48], [74, 80], t); maulA = -1.8 + 2.7 * t; bob = -2 + 4 * t; rot = -0.06 + 0.14 * t; glow = 1; core = 1.15; visor = 'fury'; cape = -4 + 11 * t; special = 'slam'; }
    else if (act === 'prep_fan') { armR = mix([86, 76], [54, 62], t); armL = mix([38, 82], [44, 68], t); maulA = 1.35 + 1.45 * t; bob = -2 * t; rot = -0.05 * t; glow = 0.65 + 0.4 * t; core = 1 + 0.14 * t; visor = 'fury'; cape = -5 * t; special = 'fanPrep'; }
    else if (act === 'fan') { armR = mix([54, 62], [80, 70], t); armL = mix([44, 68], [66, 74], t); maulA = 2.8 - 2.6 * t; bob = -2 + 3 * t; rot = -0.05 + 0.1 * t; glow = 1; core = 1.2; visor = 'fury'; cape = -5 + 12 * t; special = 'fan'; }
    else if (act === 'prep_rain') { armR = mix([86, 76], [82, 44], t); armL = mix([38, 82], [70, 48], t); maulA = 1.35 - 2.85 * t; bob = -2.5 * t; rot = -0.03 * t; glow = 0.65 + 0.45 * t; core = 1.1 + 0.15 * t; visor = 'fury'; cape = -3 * t; special = 'rainPrep'; }
    else if (act === 'rain') { armR = [82, 44]; armL = [70, 48]; maulA = -1.5 + 0.12 * Math.sin(t * PI * 2); bob = -2.5 + Math.sin(t * PI) * 1.2; rot = 0.02 * Math.sin(t * PI * 2); glow = 1.1; core = 1.25; visor = 'fury'; cape = 5 + 2 * Math.sin(t * PI); special = 'rain'; }
    else if (act === 'prep_rush') { armR = mix([86, 76], [80, 78], t); armL = mix([38, 82], [68, 82], t); maulA = 1.35 - 1.25 * t; bob = 3 * t; rot = 0.12 * t; stepL = -4 * t; stepR = 4 * t; glow = 0.7 + 0.35 * t; core = 1.1 + 0.1 * t; visor = 'fury'; cape = -6 * t; special = 'rushPrep'; }
    else if (act === 'rush') { const ph = t * TAU * 2; armR = [82, 76]; armL = [72, 80]; maulA = 0.08 + 0.04 * Math.sin(ph); bob = 2 + Math.abs(Math.sin(ph)) * 1.4; rot = 0.18; stepL = Math.sin(ph) * 8; stepR = -Math.sin(ph) * 8; liftL = Math.max(0, Math.sin(ph)) * 4; liftR = Math.max(0, -Math.sin(ph)) * 4; glow = 1.15; core = 1.25; visor = 'fury'; cape = -12 - 4 * Math.sin(ph); special = 'rush'; }
    else if (act === 'prep_cataclysm') { armR = mix([86, 76], [84, 42], t); armL = mix([38, 82], [68, 48], t); maulA = 1.35 - 3.0 * t; bob = -3 * t; stepL = -3 * t; stepR = 3 * t; glow = 0.75 + 0.55 * t; core = 1.2 + 0.25 * t; visor = 'fury'; cape = -2 - 4 * t; special = 'catPrep'; }
    else if (act === 'cataclysm') { const s = Math.sin(t * PI * 2); armR = [84 + 4 * s, 42 - 2 * s]; armL = [68, 48]; maulA = -1.65 + 0.18 * s; bob = -3 + 2 * Math.sin(t * PI); rot = 0.03 * s; glow = 1.3; core = 1.4; visor = 'fury'; stepL = -3; stepR = 3; special = 'cataclysm'; cape = 8 * Math.sin(t * PI) + 2; }
    else if (act === 'rec' || act === 'rec_open') { open = act === 'rec_open'; armR = [86, 78 + Math.sin(t * TAU * 1.5) * 1.2]; armL = [38, 82 + Math.sin(t * TAU * 1.5 + 1) * 1.2]; bob = 2 + Math.sin(t * TAU * 1.5) * 1.2; rot = 0.025; glow = open ? 0.68 + 0.16 * Math.sin(t * TAU * 2) : 0.34 + 0.12 * Math.sin(t * TAU * 2); core = open ? 1.08 : 0.94 + 0.05 * Math.sin(t * TAU * 2); visor = open ? 'half' : 'half'; cape = 2 + Math.sin(t * TAU) * 2; special = open ? 'exposed' : 'rec'; }
    else if (act === 'stagger') { armR = [84, 78]; armL = [38, 86]; maulA = 1.4; sink = 8 + Math.sin(t * PI) * 1.0; rot = 0.04; stepL = -5; stepR = 5; glow = 0.1; core = 1.15; visor = 'shut'; open = true; crackMul = 0.35; special = 'stagger'; cape = 2; headTilt = 0.12; }
    else if (act === 'hurt') { dx = i ? -3 : 3; rot = i ? 0.05 : -0.05; bob = -1; armL = [36, 80]; armR = [86, 74]; maulA = 1.3; visor = 'shut'; glow = 0.25; core = 0.9; special = 'hurt'; headTilt = i ? 0.08 : -0.08; }
    else if (act === 'phase') { const s = Math.sin(t * PI); bob = -3.2 * s; rot = 0.04 * Math.sin(t * PI * 2); armR = mix([86, 76], [80, 42], s); armL = mix([38, 82], [42, 46], s); maulA = 1.35 - 2.8 * s; stepL = -3 * s; stepR = 3 * s; glow = 1.0 + 0.5 * s; core = 1.2 + 0.35 * s; visor = 'fury'; crackMul = 1.4; special = 'phase'; cape = -6 * s + 3 * Math.sin(t * TAU * 2); headTilt = -0.06 * s; }
    else if (act === 'def') {
      if (t < 0.28) { const k = t / 0.28; dx = Math.sin(k * 18) * 3; rot = Math.sin(k * 15) * 0.06; sink = 2; armR = [86, 80]; armL = [38, 84]; maulA = 1.25; visor = 'shut'; glow = 0.4; core = 1.05; special = 'def'; }
      else if (t < 0.6) { const k = (t - 0.28) / 0.32; sink = 8 + 8 * k; rot = 0.07 * k; armR = [84, 78 + 4 * k]; armL = [38, 86 + 2 * k]; maulA = 1.4; visor = 'shut'; glow = 0.3 * (1 - k); core = 1 - 0.15 * k; crackMul = 0.6; special = 'def'; headTilt = 0.14 * k; }
      else if (t < 0.82) { const k = (t - 0.6) / 0.22; sink = 16 + 14 * k; rot = 0.07 + 0.3 * k; armR = [84 - 10 * k, 82 + 6 * k]; armL = [38 + 8 * k, 88 + 10 * k]; maulA = 1.4 + 0.4 * k; visor = 'shut'; glow = 0.15 * (1 - k); core = 0.85 - 0.35 * k; crackMul = 0.35; special = 'def'; headTilt = 0.14 + 0.2 * k; }
      else { const k = (t - 0.82) / 0.18; sink = 30 + 4 * k; rot = 0.37 + 0.12 * k; armR = [74, 92 + 4 * k]; armL = [46, 98 + 4 * k]; maulA = 2.2; visor = 'shut'; glow = 0; core = 0.5 - 0.3 * k; crackMul = 0.12; special = 'ash'; headTilt = 0.34; cape = 6; }
    }

    const quenched = act === 'stagger' || act === 'rec_open';
    const molten = quenched ? C.steam : C.molten, moltenHi = quenched ? '#ffffff' : C.moltenHi;
    const coreCol = quenched ? C.coreBlue : C.core, coreHi = quenched ? '#ffffff' : C.coreHi;
    const visCol = quenched ? C.coreBlue : (visor === 'fury' ? C.visorFury : visor === 'half' ? C.visorHalf : visor === 'shut' ? C.visorOff : C.visor);
    const ca = clamp(crackMul * (0.55 + 0.35 * glow + 0.1 * Math.sin(t * TAU * 2)), 0.08, 1);

    const E = (cx, cy, rx, ry, fill) => { x.fillStyle = fill; x.beginPath(); x.ellipse(cx, cy, rx, ry, 0, 0, TAU); x.fill(); };
    const poly = (pts, fill) => { x.fillStyle = fill; x.beginPath(); x.moveTo(pts[0][0], pts[0][1]); for (let k = 1; k < pts.length; k++) x.lineTo(pts[k][0], pts[k][1]); x.closePath(); x.fill(); };
    const rr = (cx, cy, w, h, r, fill) => { const l = cx - w / 2, tp = cy - h / 2, q = Math.min(r, w / 2, h / 2); x.fillStyle = fill; x.beginPath(); x.moveTo(l + q, tp); x.lineTo(l + w - q, tp); x.quadraticCurveTo(l + w, tp, l + w, tp + q); x.lineTo(l + w, tp + h - q); x.quadraticCurveTo(l + w, tp + h, l + w - q, tp + h); x.lineTo(l + q, tp + h); x.quadraticCurveTo(l, tp + h, l, tp + h - q); x.lineTo(l, tp + q); x.quadraticCurveTo(l, tp, l + q, tp); x.closePath(); x.fill(); };
    const line = (pts, w, col) => { x.strokeStyle = col; x.lineWidth = w; x.lineCap = 'round'; x.lineJoin = 'round'; x.beginPath(); x.moveTo(pts[0][0], pts[0][1]); for (let k = 1; k < pts.length; k++) x.lineTo(pts[k][0], pts[k][1]); x.stroke(); };
    const curve = (x0, y0, cx, cy, x1, y1, w, col) => { x.strokeStyle = col; x.lineWidth = w; x.lineCap = 'round'; x.beginPath(); x.moveTo(x0, y0); x.quadraticCurveTo(cx, cy, x1, y1); x.stroke(); };
    const halo = (cx, cy, r, col, a) => { if (a <= 0.01) return; const gr = x.createRadialGradient(cx, cy, 0, cx, cy, Math.max(1, r)); gr.addColorStop(0, rgba(col, Math.min(1, a))); gr.addColorStop(0.5, rgba(col, Math.min(1, a * 0.36))); gr.addColorStop(1, rgba(col, 0)); x.fillStyle = gr; x.beginPath(); x.arc(cx, cy, Math.max(1, r), 0, TAU); x.fill(); };
    const crack = (pts, w, a) => { const aa = a === undefined ? ca : a; line(pts, w * 2.8, rgba(molten, 0.17 * aa)); line(pts, w, rgba(moltenHi, 0.72 * aa)); };

    x.save(); x.beginPath(); x.rect(0, 0, 128, 128); x.clip();
    const gy = 112 - bob - sink;
    x.translate(64 + dx, 64 + bob + sink); x.rotate(rot); x.translate(-64, -64);

    // cape / furnace mantle behind the body
    x.fillStyle = C.capeD; x.beginPath(); x.moveTo(44, 47); x.quadraticCurveTo(20 + cape, 68, 24 + cape, 104); x.lineTo(34 + cape * 0.8, 95); x.lineTo(42 + cape * 0.6, 106); x.lineTo(52 + cape * 0.3, 97); x.lineTo(64, 108); x.lineTo(76 + cape * 0.3, 97); x.lineTo(86 + cape * 0.6, 106); x.lineTo(94 + cape * 0.8, 95); x.lineTo(104 + cape, 104); x.quadraticCurveTo(108 + cape, 68, 84, 47); x.closePath(); x.fill();
    x.fillStyle = C.cape; x.beginPath(); x.moveTo(46, 49); x.quadraticCurveTo(27 + cape * 0.8, 68, 31 + cape * 0.8, 96); x.lineTo(40 + cape * 0.5, 88); x.lineTo(48 + cape * 0.3, 98); x.lineTo(64, 92); x.lineTo(80 + cape * 0.3, 98); x.lineTo(88 + cape * 0.5, 88); x.lineTo(97 + cape * 0.8, 96); x.quadraticCurveTo(101 + cape * 0.8, 68, 82, 49); x.closePath(); x.fill();
    line([[48 + cape * 0.4, 58], [40 + cape * 0.6, 86]], 1.2, rgba(C.brass, 0.35)); line([[80 + cape * 0.4, 58], [88 + cape * 0.6, 86]], 1.2, rgba(C.brass, 0.35));
    if (mood === 'm3') { line([[34 + cape * 0.8, 94], [42 + cape * 0.6, 103], [52 + cape * 0.3, 96]], 1.3, rgba(molten, 0.55)); line([[76 + cape * 0.3, 96], [86 + cape * 0.6, 103], [94 + cape * 0.8, 94]], 1.3, rgba(molten, 0.55)); }

    // legs
    const drawLeg = (hipX, footX, lift, side) => {
      const footY = gy - lift, kneeX = (hipX + footX) / 2 + side * 2, kneeY = (82 + footY) / 2 - 3;
      line([[hipX, 82], [kneeX, kneeY], [footX, footY]], 13, C.edge);
      line([[hipX, 82], [kneeX, kneeY], [footX, footY]], 9, C.mid);
      line([[hipX - 1, 83], [kneeX - 1, kneeY - 1]], 3, C.light);
      poly([[hipX - 6, 80], [hipX + 6, 80], [kneeX + 5, kneeY - 2], [kneeX - 5, kneeY - 2]], C.dark);
      poly([[hipX - 4, 80], [hipX + 3, 80], [kneeX + 2, kneeY - 4], [kneeX - 4, kneeY - 4]], C.mid);
      E(kneeX, kneeY, 7, 6, C.edge); E(kneeX, kneeY, 5, 4, C.light); E(kneeX - 1.5, kneeY - 1.5, 2, 1.4, C.hi);
      poly([[kneeX - 5, kneeY + 3], [kneeX + 5, kneeY + 3], [footX + 5, footY - 4], [footX - 5, footY - 4]], C.dark);
      poly([[kneeX - 3, kneeY + 4], [kneeX + 3, kneeY + 4], [footX + 3, footY - 5], [footX - 3, footY - 5]], C.mid);
      poly([[footX - 7, footY - 4], [footX + 7, footY - 4], [footX + 10, footY + 2], [footX - 9, footY + 2]], C.edge);
      poly([[footX - 5, footY - 4], [footX + 6, footY - 4], [footX + 8, footY], [footX - 7, footY]], C.light);
      E(footX + 2, footY - 2, 3, 1.5, C.hi);
      crack([[kneeX + 1, kneeY + 4], [kneeX - 1, kneeY + 8], [kneeX + 2, kneeY + 11]], 1.1);
      crack([[footX - 2, footY - 4], [footX + 1, footY - 1]], 1.0);
    };
    drawLeg(52, 50 + stepL, liftL, -1); drawLeg(78, 80 + stepR, liftR, 1);

    // tabard
    x.fillStyle = C.clothD; x.beginPath(); x.moveTo(54, 82); x.lineTo(76, 82); x.lineTo(82 + cape * 0.2, 100); x.lineTo(70 + cape * 0.15, 109); x.lineTo(64, 100); x.lineTo(58 + cape * 0.15, 109); x.lineTo(46 + cape * 0.2, 100); x.closePath(); x.fill();
    x.fillStyle = C.cloth; x.beginPath(); x.moveTo(57, 83); x.lineTo(73, 83); x.lineTo(77 + cape * 0.15, 98); x.lineTo(68 + cape * 0.1, 104); x.lineTo(64, 97); x.lineTo(60 + cape * 0.1, 104); x.lineTo(51 + cape * 0.15, 98); x.closePath(); x.fill();
    line([[64, 86], [64, 99]], 1.2, C.clothHi);
    if (mood !== 'm1') line([[54 + cape * 0.1, 101], [57 + cape * 0.12, 106]], 1.1, rgba(molten, 0.55));

    // waist + belt
    rr(64, 82, 38, 14, 5, C.edge); rr(64, 81, 34, 10, 4, C.mid); rr(64, 80, 28, 5, 2, C.light);
    rr(64, 84, 40, 7, 3, C.edge); rr(64, 84, 36, 5, 2, C.brass); rr(64, 83, 30, 1.5, 0.7, C.brassHi);
    E(64, 84, 5.5, 5.5, C.edge); E(64, 84, 3.8, 3.8, molten); E(64, 84, 1.8, 1.8, moltenHi);

    // torso
    x.fillStyle = C.edge; x.beginPath(); x.moveTo(42, 46); x.quadraticCurveTo(38, 62, 44, 82); x.lineTo(84, 82); x.quadraticCurveTo(90, 62, 86, 46); x.quadraticCurveTo(64, 38, 42, 46); x.closePath(); x.fill();
    x.fillStyle = C.dark; x.beginPath(); x.moveTo(45, 48); x.quadraticCurveTo(42, 62, 47, 79); x.lineTo(81, 79); x.quadraticCurveTo(86, 62, 83, 48); x.quadraticCurveTo(64, 42, 45, 48); x.closePath(); x.fill();
    poly([[44, 48], [62, 44], [62, 58], [46, 60]], C.mid); poly([[84, 48], [66, 44], [66, 58], [82, 60]], C.mid);
    line([[46, 49], [60, 46]], 2, C.light); line([[82, 49], [68, 46]], 2, C.light);
    line([[48, 53], [60, 50]], 1.1, C.hi); line([[80, 53], [68, 50]], 1.1, C.hi);
    for (let k = 0; k < 3; k++) { const yy = 64 + k * 5.6; rr(64, yy, 24 - k * 2, 5, 2, C.mid); line([[54 + k, yy - 1.5], [74 - k, yy - 1.5]], 1.2, C.light); }
    poly([[42, 58], [48, 60], [46, 78], [42, 76]], C.light); poly([[86, 58], [80, 60], [82, 78], [86, 76]], C.light);
    // chain across the breastplate
    curve(46, 54, 55, 62, 62, 58, 2, C.edge); curve(46, 53, 55, 61, 62, 57, 1, C.brassHi);
    crack([[45, 50], [51, 55], [48, 61]], 1.3); crack([[83, 50], [77, 55], [80, 61]], 1.3); crack([[50, 66], [54, 70], [52, 75]], 1.1); crack([[78, 66], [74, 70], [76, 75]], 1.1);
    if (mood !== 'm1') { crack([[58, 46], [60, 52]], 1.1); crack([[70, 46], [68, 52]], 1.1); }
    if (mood === 'm3') { crack([[42, 70], [46, 73], [44, 78]], 1.1); crack([[86, 70], [82, 73], [84, 78]], 1.1); }

    // furnace core
    halo(64, 66, 30 * core, coreCol, 0.42 * Math.max(0.25, glow));
    E(64, 66, 14, 15, C.edge); E(64, 66, 11.5, 12.5, '#160b08');
    if (open) {
      E(64, 66, 12 * core, 12 * core, rgba(coreCol, 0.32)); E(64, 66, 9 * core, 9 * core, coreCol); E(64, 66, 5 * core, 5 * core, coreHi); E(62.4, 64.2, 1.9, 1.9, '#ffffff');
      line([[52, 58], [56, 63]], 2.2, C.brass); line([[76, 58], [72, 63]], 2.2, C.brass); line([[52, 74], [56, 69]], 2.2, C.brass); line([[76, 74], [72, 69]], 2.2, C.brass);
      for (let k = 0; k < 8; k++) { const a = k * TAU / 8 + t * 1.2; line([[64 + Math.cos(a) * 10, 66 + Math.sin(a) * 10], [64 + Math.cos(a) * (16 + 3 * glow), 66 + Math.sin(a) * (16 + 3 * glow)]], 1.4, rgba(coreHi, 0.55)); }
    } else {
      E(64, 66, 9.5 * core, 9.5 * core, coreCol); E(64, 66, 5.8 * core, 5.8 * core, coreHi); E(62.4, 64.2, 1.9 * core, 1.9 * core, '#ffffff');
      line([[56, 57], [56, 75]], 2.2, C.edge); line([[64, 56], [64, 76]], 2.2, C.brass); line([[72, 57], [72, 75]], 2.2, C.edge);
      line([[56, 57], [56, 75]], 1, C.brassHi); line([[72, 57], [72, 75]], 1, C.brassHi);
    }
    x.strokeStyle = C.edge; x.lineWidth = 2.4; x.beginPath(); x.arc(64, 66, 13.5, 0, TAU); x.stroke();
    x.strokeStyle = C.brass; x.lineWidth = 1.1; x.beginPath(); x.arc(64, 66, 12.4, 0.2, 2.9); x.stroke();

    // tassets
    poly([[44, 88], [54, 86], [52, 100], [42, 98]], C.dark); poly([[44, 88], [52, 87], [50, 97], [43, 96]], C.mid); line([[45, 89], [50, 88]], 1.2, C.brass);
    poly([[84, 88], [74, 86], [76, 100], [86, 98]], C.dark); poly([[84, 88], [76, 87], [78, 97], [85, 96]], C.mid); line([[83, 89], [78, 88]], 1.2, C.brass);
    poly([[58, 88], [70, 88], [72, 96], [64, 100], [56, 96]], C.mid); line([[58, 89], [70, 89]], 1.2, C.brass);
    E(46, 92, 1.2, 1.2, C.brassHi); E(82, 92, 1.2, 1.2, C.brassHi);

    // maul (handle + head) attached to the right hand
    x.save(); x.translate(armR[0], armR[1]); x.rotate(maulA);
    line([[-6, 0], [32, 0]], 7, C.edge); line([[-5, 0], [31, 0]], 4.2, C.wood); line([[-3, -1.4], [29, -1.4]], 1.2, C.hi);
    [8, 18, 28].forEach(bx => { x.fillStyle = C.brass; x.fillRect(bx - 1.5, -4.6, 3, 9.2); x.fillStyle = C.brassHi; x.fillRect(bx - 1.5, -4.6, 3, 1.5); });
    poly([[-7, 0], [-1, -4], [-1, 4]], C.light);
    rr(35, 0, 16, 26, 3, C.edge); rr(35, 0, 12, 21, 2, C.dark); rr(34, -5, 9, 7, 1.5, C.mid); rr(34, 5, 9, 7, 1.5, C.mid);
    line([[28, -11], [42, -11]], 1.5, C.light); line([[30, -9], [32, 9]], 1.3, C.hi);
    crack([[35, -8], [38, -3], [34, 1], [38, 6], [35, 10]], 1.5, 0.8);
    poly([[27, -13], [21, -18], [30, -8]], C.light); poly([[27, 13], [21, 18], [30, 8]], C.light); poly([[43, -13], [49, -18], [40, -8]], C.light); poly([[43, 13], [49, 18], [40, 8]], C.light);
    halo(35, 0, 17, coreCol, 0.4 * glow); E(35, 0, 3.4 * core, 3.4 * core, rgba(moltenHi, 0.85));
    x.restore();

    // arms with attached gauntlets (hands drawn over the haft)
    const drawArm = (sx, sy, hx, hy, side) => {
      const ex = (sx + hx) / 2 + side * 4, ey = (sy + hy) / 2 + 5;
      line([[sx, sy], [ex, ey], [hx, hy]], 14, C.edge); line([[sx, sy], [ex, ey], [hx, hy]], 10, C.mid); line([[sx - 1, sy + 1], [ex - 1, ey], [hx - 1, hy]], 3, C.light);
      E(ex, ey, 6.5, 5.5, C.edge); E(ex, ey, 4.5, 3.8, C.light); E(ex - 1, ey - 1, 1.8, 1.2, C.hi);
      crack([[ex + side, ey + 3], [ex - side, ey + 8], [hx - 2, hy - 2]], 1.0);
      E(hx, hy, 7.6, 7.1, C.edge); E(hx, hy, 5.6, 5.1, C.dark); E(hx - 1, hy - 1.5, 3.2, 2.6, C.light);
      for (let k = -1; k <= 1; k++) E(hx + k * 3.1, hy + 3.2, 1.5, 1.6, C.brass);
      E(hx + side * 2.6, hy + 1, 2.2, 2.2, rgba(molten, 0.55 * glow));
    };
    drawArm(44, 52, armL[0], armL[1], -1); drawArm(84, 52, armR[0], armR[1], 1);

    // pauldrons (asymmetric: left has the furnace stack, right is layered)
    const drawPauldron = (side, big) => {
      const cx = side < 0 ? 42 : 86, cy = 50, w = big ? 26 : 22, h = big ? 18 : 15;
      x.fillStyle = C.edge; x.beginPath(); x.ellipse(cx + side * 2, cy, w, h, side * 0.25, 0, TAU); x.fill();
      x.fillStyle = C.dark; x.beginPath(); x.ellipse(cx + side * 2, cy, w - 3, h - 3, side * 0.25, 0, TAU); x.fill();
      x.fillStyle = C.light; x.beginPath(); x.ellipse(cx + side * 2 - 2, cy - 4, w - 8, h - 8, side * 0.25, 0, TAU); x.fill();
      x.fillStyle = C.mid; x.beginPath(); x.ellipse(cx + side * 3, cy + 6, w - 5, h - 7, side * 0.25, 0, TAU); x.fill();
      x.strokeStyle = C.edge; x.lineWidth = 2.2; x.beginPath(); x.ellipse(cx + side * 2, cy, w, h, side * 0.25, 0, TAU); x.stroke();
      x.strokeStyle = C.brass; x.lineWidth = 1.3; x.beginPath(); x.ellipse(cx + side * 2, cy, w - 4, h - 4, side * 0.25, 0, TAU); x.stroke();
      const sp = big ? 3 : 2;
      for (let k = 0; k < sp; k++) { const bx = cx + side * (4 + k * 5), by = cy - h + 3 + k * 2; poly([[bx - 3, by + 4], [bx + side * 2, by - 6], [bx + 3, by + 4]], C.light); poly([[bx - 1, by + 3], [bx + side * 1.5, by - 3], [bx + 1, by + 3]], C.hi); }
      E(cx + side * 8, cy + 2, 1.4, 1.4, C.brassHi); E(cx + side * 14, cy + 4, 1.2, 1.2, C.brass);
      crack([[cx - side * 4, cy - 4], [cx + side * 2, cy + 1], [cx - side * 1, cy + 7]], 1.2);
      if (mood === 'm3') { halo(cx + side * 6, cy - 6, 15, C.molten, 0.25 + 0.15 * Math.sin(t * TAU)); poly([[cx + side * 5 - 4, cy - 8], [cx + side * 5, cy - 20], [cx + side * 5 + 4, cy - 8]], rgba(C.molten, 0.75)); poly([[cx + side * 5 - 2, cy - 8], [cx + side * 5, cy - 15], [cx + side * 5 + 2, cy - 8]], C.moltenHi); }
    };
    drawPauldron(-1, true); drawPauldron(1, false);

    // helm, visor, furnace crest and horns
    x.save(); x.translate(64, 42); x.rotate(headTilt); x.translate(-64, -42 + headBob);
    rr(64, 43, 26, 10, 4, C.edge); rr(64, 42, 22, 7, 3, C.mid); line([[54, 41], [74, 41]], 1.5, C.hi);
    rr(64, 37, 14, 10, 3, C.dark);
    x.fillStyle = C.edge; x.beginPath(); x.moveTo(50, 34); x.quadraticCurveTo(46, 22, 52, 17); x.lineTo(64, 13); x.lineTo(76, 17); x.quadraticCurveTo(82, 22, 78, 34); x.lineTo(74, 41); x.lineTo(54, 41); x.closePath(); x.fill();
    x.fillStyle = C.mid; x.beginPath(); x.moveTo(52, 33); x.quadraticCurveTo(49, 23, 54, 19); x.lineTo(64, 16); x.lineTo(74, 19); x.quadraticCurveTo(79, 23, 76, 33); x.lineTo(72, 39); x.lineTo(56, 39); x.closePath(); x.fill();
    poly([[53, 29], [61, 29], [60, 40], [54, 38]], C.dark); poly([[75, 29], [67, 29], [68, 40], [74, 38]], C.dark);
    poly([[50, 25], [64, 21], [78, 25], [76, 29], [64, 25], [52, 29]], C.light);
    x.fillStyle = '#120806'; x.beginPath(); x.moveTo(54, 27); x.lineTo(64, 29.5); x.lineTo(74, 27); x.lineTo(74, 33); x.lineTo(64, 35); x.lineTo(54, 33); x.closePath(); x.fill();
    halo(64, 31, 15, visCol, visor === 'shut' ? 0.12 : 0.32 * glow);
    x.fillStyle = visCol; x.beginPath(); x.ellipse(59, 31, 3.2, visor === 'shut' ? 1.0 : 2.2, 0.1, 0, TAU); x.fill(); x.beginPath(); x.ellipse(69, 31, 3.2, visor === 'shut' ? 1.0 : 2.2, -0.1, 0, TAU); x.fill();
    if (visor === 'fury') { x.fillStyle = rgba(coreHi, 0.9); x.fillRect(58, 30, 2, 1.4); x.fillRect(68, 30, 2, 1.4); }
    rr(64, 15, 10, 8, 2, C.edge); rr(64, 14, 7, 5, 1.5, C.dark); line([[60, 13], [68, 13]], 1.2, C.brass);
    E(64, 12, 2.4, 2.4, rgba(molten, 0.9)); halo(64, 12, 10, molten, 0.4 * glow);
    const horn = (dir) => {
      x.strokeStyle = C.edge; x.lineWidth = 8; x.lineCap = 'round'; x.beginPath(); x.moveTo(64 + dir * 12, 22); x.quadraticCurveTo(64 + dir * 25, 19, 64 + dir * 29, 10); x.quadraticCurveTo(64 + dir * 34, 4, 64 + dir * 36, 14); x.stroke();
      x.strokeStyle = C.light; x.lineWidth = 4.4; x.beginPath(); x.moveTo(64 + dir * 12, 22); x.quadraticCurveTo(64 + dir * 25, 19, 64 + dir * 29, 10); x.quadraticCurveTo(64 + dir * 34, 4, 64 + dir * 36, 14); x.stroke();
      x.strokeStyle = C.hi; x.lineWidth = 1.4; x.beginPath(); x.moveTo(64 + dir * 14, 20); x.quadraticCurveTo(64 + dir * 24, 17, 64 + dir * 28, 10); x.stroke();
      x.fillStyle = C.brass; x.beginPath(); x.arc(64 + dir * 19, 20, 2.2, 0, TAU); x.fill();
    };
    horn(-1); horn(1);
    if (mood === 'm3') { for (let k = 0; k < 3; k++) { const fx = 64 + (k - 1) * 9, fy = 8 - (k % 2) * 3; poly([[fx - 3, fy + 5], [fx, fy - 7], [fx + 3, fy + 5]], rgba(C.molten, 0.68 + 0.2 * Math.sin(t * TAU + k))); poly([[fx - 1.5, fy + 4], [fx, fy - 3], [fx + 1.5, fy + 4]], C.moltenHi); } }
    crack([[56, 25], [58, 29]], 1.0); crack([[72, 25], [70, 29]], 1.0);
    x.restore();

    // foreground action effects
    if (special === 'slam') {
      const k = clamp(t, 0, 1);
      halo(106, 108, 24, C.molten, 0.45 * k); line([[104, 110], [84, 106]], 3 * k, rgba(molten, 0.75)); line([[104, 110], [96, 92]], 2.6 * k, rgba(molten, 0.75)); line([[104, 110], [120, 94]], 2.6 * k, rgba(molten, 0.75)); line([[104, 110], [120, 112]], 2.2 * k, rgba(molten, 0.6));
      E(100, 101, 2.4, 2.4, rgba(C.moltenHi, 0.85)); E(112, 99, 2, 2, rgba(C.moltenHi, 0.7));
    } else if (special === 'fan' || special === 'fanPrep') {
      const k = special === 'fan' ? t : 0.25 + 0.3 * t;
      for (let j = -2; j <= 2; j++) { const a = 0.42 + j * 0.22; const x0 = 104, y0 = 70, x1 = 104 + Math.cos(a) * 24, y1 = 70 + Math.sin(a) * 24; line([[x0, y0], [x1, y1]], 2.2, rgba(molten, 0.55 * k)); E(x1, y1, 2.2, 2.2, rgba(C.moltenHi, 0.9 * k)); }
      halo(108, 70, 18, C.molten, 0.35 * k);
    } else if (special === 'rain' || special === 'rainPrep' || special === 'catPrep') {
      const mx = 86, my = 8; halo(mx, my, 26, C.molten, 0.45 * glow); line([[mx, my + 2], [mx - 2, 0]], 2.4, rgba(C.moltenHi, 0.8)); line([[mx, my + 2], [mx + 3, 0]], 2.4, rgba(C.moltenHi, 0.8));
      for (let k = 0; k < 5; k++) { const ex = 76 + k * 6, ey = 12 - ((t * 26 + k * 7) % 14); E(ex, ey, 1.6, 1.6, rgba(C.moltenHi, 0.75)); }
    } else if (special === 'rush' || special === 'rushPrep') {
      const k = special === 'rush' ? 1 : 0.4 + 0.5 * t;
      for (let j = 0; j < 4; j++) { const yy = 52 + j * 13; line([[6 + j * 3, yy], [30 + j * 2, yy]], 2.6, rgba(molten, 0.42 * k)); line([[2 + j * 4, yy + 5], [18 + j * 3, yy + 5]], 1.8, rgba(C.hi, 0.4 * k)); }
      if (special === 'rush') { for (let j = 0; j < 3; j++) { E(22 + j * 9, 108 - j * 2, 2.2, 2.2, rgba(C.moltenHi, 0.6 * Math.max(0, 1 - j * 0.25))); } }
    } else if (special === 'cataclysm' || special === 'phase') {
      const s = Math.sin(t * PI);
      halo(64, 68, 56, C.molten, 0.3 * s); x.strokeStyle = rgba(molten, 0.55 * s); x.lineWidth = 2.4; x.beginPath(); x.arc(64, 70, 46 + 8 * S(t), 0.2, 1.6); x.stroke(); x.beginPath(); x.arc(64, 70, 46 + 8 * S(t), 2.4, 3.8); x.stroke(); x.beginPath(); x.arc(64, 70, 58 + 6 * s, -0.4, 0.9); x.stroke(); x.beginPath(); x.arc(64, 70, 58 + 6 * s, 2.5, 3.7); x.stroke();
      if (mood === 'm3') { curve(48, 52, 26, 24, 12, 8, 8, rgba(C.molten, 0.35 * s)); curve(48, 52, 26, 24, 12, 8, 3.4, rgba(C.moltenHi, 0.7 * s)); curve(80, 52, 102, 24, 116, 8, 8, rgba(C.molten, 0.35 * s)); curve(80, 52, 102, 24, 116, 8, 3.4, rgba(C.moltenHi, 0.7 * s)); }
    } else if (special === 'stagger' || special === 'exposed') {
      E(42, 47, 9, 6, rgba(C.steam, 0.22)); E(88, 46, 8, 6, rgba(C.steam, 0.2)); E(36, 42, 5, 4, rgba(C.steam, 0.18)); E(94, 41, 5, 4, rgba(C.steam, 0.18));
      halo(64, 66, 24, C.coreBlue, 0.35); for (let k = 0; k < 4; k++) { const a = k * TAU / 4 + t * 1.5; line([[64 + Math.cos(a) * 15, 66 + Math.sin(a) * 15], [64 + Math.cos(a) * 21, 66 + Math.sin(a) * 21]], 1.6, rgba('#ffffff', 0.5)); }
    } else if (special === 'hurt') {
      E(46, 62, 2, 2, rgba(C.moltenHi, 0.8)); E(84, 70, 2.2, 2.2, rgba(C.molten, 0.8)); E(58, 48, 1.6, 1.6, rgba(C.moltenHi, 0.7));
    } else if (special === 'def' || special === 'ash') {
      E(40 + t * 8, 48 + t * 10, 2, 2, rgba(C.hi, 0.5)); E(86 - t * 8, 60 - t * 6, 1.8, 1.8, rgba(C.hi, 0.45)); E(62, 40 + t * 8, 2.2, 2.2, rgba(C.molten, 0.4 * (1 - t)));
      if (special === 'ash') { E(64, 110, 34, 5, rgba(C.hi, 0.18)); E(50, 108, 8, 2, rgba(C.mid, 0.6)); E(80, 108, 9, 2, rgba(C.dark, 0.6)); }
    }
    x.restore();
  }
  const S = v => Math.sin(v * PI);

  function wdCanvas(T, key, w, h, draw) {
    if (T.exists(key)) return;
    const c = T.createCanvas(key, w, h), x = c.getContext();
    x.imageSmoothingEnabled = true; x.lineJoin = 'round'; x.lineCap = 'round'; draw(x, w, h); c.refresh();
  }

  // Warden art is built as a lazy sequence: static arena pieces first, then animation frames
  // one at a time. Gameplay steps it in small batches, and the Caves entry can finish the
  // remaining steps synchronously as a safe fallback before the arena or boss uses the art.
  const WD_ART = { steps: null, started: false, complete: false, startAt: 0 };
  const WD_ART_BATCH = 1, WD_ART_BUDGET = 3, WD_ART_DELAY = 1000; // one frame per update, ~3 ms budget, 1 s after the area loads

  function* wardenArtSteps(T) {
    if (!T.exists('wd_glow')) {
      const c = T.createCanvas('wd_glow', 64, 64), g = c.getContext(), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
      gr.addColorStop(0, 'rgba(255,255,255,0.95)'); gr.addColorStop(0.35, 'rgba(255,255,255,0.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr; g.fillRect(0, 0, 64, 64); c.refresh();
    }
    yield;
    for (const m of WD_MOODS) for (const act of Object.keys(WD_FR)) {
      const n = WD_FR[act];
      for (let i = 0; i < n; i++) {
        const key = 'wd_' + m + '_' + act + '_' + i; if (T.exists(key)) continue;
        const c = T.createCanvas(key, 128, 128), x = c.getContext(); x.imageSmoothingEnabled = true; x.lineJoin = 'round'; x.lineCap = 'round';
        paintWarden(x, m, act, i, n); c.refresh();
        yield;
      }
    }
    wdCanvas(T, 'wd_meteor', 26, 30, (x) => {
      x.fillStyle = 'rgba(255,140,40,0.28)'; x.beginPath(); x.ellipse(14, 17, 12, 12, 0, 0, TAU); x.fill();
      x.fillStyle = '#ffffff'; x.beginPath(); x.moveTo(6, 8); x.quadraticCurveTo(12, -2, 20, 8); x.quadraticCurveTo(15, 6, 14, 14); x.quadraticCurveTo(11, 8, 6, 8); x.closePath(); x.fill();
      x.fillStyle = '#ffb347'; x.beginPath(); x.arc(14, 18, 9, 0, TAU); x.fill(); x.fillStyle = '#4a2a20'; x.beginPath(); x.arc(14, 18, 7.5, 0, TAU); x.fill();
      x.strokeStyle = '#ff6a24'; x.lineWidth = 2; x.beginPath(); x.moveTo(9, 16); x.lineTo(14, 19); x.lineTo(18, 15); x.stroke(); x.fillStyle = '#ffe0a0'; x.beginPath(); x.arc(12, 17, 1.8, 0, TAU); x.fill();
    });
    yield;
    wdCanvas(T, 'wd_arena_floor', 660, 330, (x, w, h) => {
      const gr = x.createRadialGradient(330, 168, 30, 330, 168, 320); gr.addColorStop(0, 'rgba(34,24,26,0.96)'); gr.addColorStop(0.6, 'rgba(26,20,22,0.9)'); gr.addColorStop(0.88, 'rgba(20,18,20,0.5)'); gr.addColorStop(1, 'rgba(20,18,20,0)');
      x.fillStyle = gr; x.beginPath(); x.ellipse(330, 168, 330, 165, 0, 0, TAU); x.fill();
      for (let i = 0; i < 26; i++) { const a = i * 2.4, r = 40 + (i * 37) % 250, px = 330 + Math.cos(a) * r * 0.95, py = 168 + Math.sin(a) * r * 0.48; x.fillStyle = i % 3 === 0 ? 'rgba(70,58,60,0.32)' : i % 3 === 1 ? 'rgba(22,18,20,0.42)' : 'rgba(88,62,50,0.22)'; x.beginPath(); x.ellipse(px, py, 22 + (i * 7) % 30, 9 + (i * 3) % 10, a, 0, TAU); x.fill(); }
      x.strokeStyle = 'rgba(10,8,10,0.7)'; x.lineWidth = 2;
      for (let i = 0; i < 12; i++) { const a = i * TAU / 12 + 0.2; x.beginPath(); x.moveTo(330 + Math.cos(a) * 62, 168 + Math.sin(a) * 34); x.lineTo(330 + Math.cos(a + 0.15) * 150, 168 + Math.sin(a + 0.15) * 78); x.lineTo(330 + Math.cos(a + 0.1) * 235, 168 + Math.sin(a + 0.1) * 120); x.stroke(); }
      // forge circle
      x.strokeStyle = 'rgba(255,110,50,0.42)'; x.lineWidth = 2.6; x.beginPath(); x.ellipse(330, 170, 176, 92, 0, 0, TAU); x.stroke();
      x.strokeStyle = 'rgba(255,160,90,0.3)'; x.lineWidth = 1.6; x.beginPath(); x.ellipse(330, 170, 148, 77, 0, 0, TAU); x.stroke();
      x.strokeStyle = 'rgba(255,190,120,0.36)'; x.lineWidth = 1.6; x.beginPath(); x.ellipse(330, 170, 92, 48, 0, 0, TAU); x.stroke();
      for (let i = 0; i < 18; i++) { const a = i * TAU / 18, r0 = i % 3 === 0 ? 0.82 : 0.9; x.strokeStyle = 'rgba(255,160,90,' + (i % 3 === 0 ? 0.55 : 0.28) + ')'; x.lineWidth = i % 3 === 0 ? 2.2 : 1.2; x.beginPath(); x.moveTo(330 + Math.cos(a) * 176 * r0, 170 + Math.sin(a) * 92 * r0); x.lineTo(330 + Math.cos(a) * 182, 170 + Math.sin(a) * 95); x.stroke(); }
      for (let i = 0; i < 6; i++) { const a = i * TAU / 6 + 0.32, px = 330 + Math.cos(a) * 160, py = 170 + Math.sin(a) * 84; x.save(); x.translate(px, py); x.rotate(a); x.strokeStyle = 'rgba(255,200,140,0.55)'; x.lineWidth = 2; x.beginPath(); x.moveTo(-6, 5); x.lineTo(0, -6); x.lineTo(6, 5); x.moveTo(-3, 0); x.lineTo(3, 0); x.stroke(); x.restore(); }
      // molten fissures
      const fis = [[[60, 230], [110, 210], [150, 236], [190, 222]], [[470, 258], [510, 230], [555, 246], [600, 220]], [[250, 290], [292, 268], [330, 286]], [[330, 52], [360, 76], [402, 62]]];
      fis.forEach((pts, k) => { x.strokeStyle = 'rgba(255,110,40,0.2)'; x.lineWidth = 8; x.beginPath(); x.moveTo(pts[0][0], pts[0][1]); for (let j = 1; j < pts.length; j++) x.lineTo(pts[j][0], pts[j][1]); x.stroke(); x.strokeStyle = k % 2 ? 'rgba(255,190,110,0.85)' : 'rgba(255,130,50,0.9)'; x.lineWidth = 2.4; x.beginPath(); x.moveTo(pts[0][0], pts[0][1]); for (let j = 1; j < pts.length; j++) x.lineTo(pts[j][0], pts[j][1]); x.stroke(); });
      // vent sockets (fixed arena vents)
      [[160, 75], [500, 75], [170, 265], [490, 265]].forEach(([vx, vy]) => { x.fillStyle = 'rgba(10,8,10,0.85)'; x.beginPath(); x.ellipse(vx, vy, 30, 15, 0, 0, TAU); x.fill(); x.strokeStyle = 'rgba(255,140,60,0.7)'; x.lineWidth = 2; x.beginPath(); x.ellipse(vx, vy, 24, 11, 0, 0, TAU); x.stroke(); x.fillStyle = 'rgba(255,120,40,0.35)'; x.beginPath(); x.ellipse(vx, vy, 12, 5, 0, 0, TAU); x.fill(); });
    });
    yield;
    wdCanvas(T, 'wd_basalt_pillar', 68, 128, (x) => {
      x.fillStyle = 'rgba(8,6,8,0.4)'; x.beginPath(); x.ellipse(34, 121, 30, 6, 0, 0, TAU); x.fill();
      x.fillStyle = '#17161b'; x.beginPath(); x.moveTo(12, 119); x.lineTo(18, 40); x.lineTo(26, 20); x.lineTo(34, 10); x.lineTo(44, 22); x.lineTo(54, 48); x.lineTo(58, 119); x.closePath(); x.fill();
      x.fillStyle = '#33303a'; x.beginPath(); x.moveTo(18, 117); x.lineTo(23, 44); x.lineTo(30, 24); x.lineTo(36, 16); x.lineTo(43, 28); x.lineTo(49, 52); x.lineTo(52, 117); x.closePath(); x.fill();
      x.fillStyle = '#514a55'; x.beginPath(); x.moveTo(23, 110); x.lineTo(26, 48); x.lineTo(32, 28); x.lineTo(35, 30); x.lineTo(31, 56); x.lineTo(29, 110); x.closePath(); x.fill();
      x.strokeStyle = 'rgba(255,120,50,0.8)'; x.lineWidth = 2; x.beginPath(); x.moveTo(28, 46); x.lineTo(35, 58); x.lineTo(30, 70); x.lineTo(38, 84); x.stroke(); x.beginPath(); x.moveTo(44, 76); x.lineTo(40, 88); x.lineTo(46, 100); x.stroke();
      x.strokeStyle = 'rgba(255,190,120,0.75)'; x.lineWidth = 1.2; x.beginPath(); x.moveTo(28, 46); x.lineTo(35, 58); x.lineTo(30, 70); x.lineTo(38, 84); x.stroke();
      x.fillStyle = '#b8894a'; x.fillRect(19, 70, 34, 5); x.fillStyle = '#f0d08a'; x.fillRect(19, 70, 34, 1.5); x.fillStyle = '#1b181d'; x.fillRect(19, 75, 34, 2);
      x.fillStyle = '#3a343d'; for (let k = 0; k < 5; k++) { x.beginPath(); x.ellipse(12 + k * 11, 119 - (k % 2) * 3, 9, 4, 0, 0, TAU); x.fill(); }
    });
    yield;
    wdCanvas(T, 'wd_basalt_spire', 42, 82, (x) => {
      x.fillStyle = 'rgba(8,6,8,0.38)'; x.beginPath(); x.ellipse(21, 77, 18, 4, 0, 0, TAU); x.fill();
      x.fillStyle = '#15141a'; x.beginPath(); x.moveTo(8, 76); x.lineTo(12, 34); x.lineTo(20, 8); x.lineTo(28, 30); x.lineTo(34, 70); x.lineTo(31, 77); x.closePath(); x.fill();
      x.fillStyle = '#3a3540'; x.beginPath(); x.moveTo(12, 74); x.lineTo(16, 36); x.lineTo(21, 15); x.lineTo(26, 35); x.lineTo(29, 72); x.closePath(); x.fill();
      x.strokeStyle = 'rgba(255,130,50,0.8)'; x.lineWidth = 1.8; x.beginPath(); x.moveTo(20, 30); x.lineTo(24, 42); x.lineTo(19, 54); x.lineTo(24, 64); x.stroke();
    });
    yield;
    wdCanvas(T, 'wd_lava_pool', 136, 56, (x) => {
      x.fillStyle = '#17141a'; x.beginPath(); x.ellipse(68, 30, 65, 24, 0, 0, TAU); x.fill();
      x.fillStyle = '#2c252b'; x.beginPath(); x.ellipse(68, 29, 60, 21, 0, 0, TAU); x.fill();
      const gr = x.createRadialGradient(68, 29, 3, 68, 29, 58); gr.addColorStop(0, '#fff0b0'); gr.addColorStop(0.25, '#ffb347'); gr.addColorStop(0.6, '#ff5a1f'); gr.addColorStop(1, 'rgba(90,20,10,0.9)'); x.fillStyle = gr; x.beginPath(); x.ellipse(68, 29, 50, 15, 0, 0, TAU); x.fill();
      x.fillStyle = '#221a1e'; [[26, 26], [48, 36], [90, 34], [112, 28], [72, 20]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 9, 3.5, 0.2, 0, TAU); x.fill(); });
      x.fillStyle = 'rgba(255,240,190,0.8)'; x.beginPath(); x.ellipse(58, 25, 14, 3, 0, 0, TAU); x.fill();
    });
    yield;
    wdCanvas(T, 'wd_fissure', 104, 38, (x) => {
      x.strokeStyle = 'rgba(255,100,35,0.25)'; x.lineWidth = 12; x.lineCap = 'round'; x.beginPath(); x.moveTo(4, 24); x.lineTo(24, 14); x.lineTo(44, 22); x.lineTo(64, 12); x.lineTo(86, 20); x.lineTo(100, 12); x.stroke();
      x.strokeStyle = '#ff7a2a'; x.lineWidth = 4; x.beginPath(); x.moveTo(4, 24); x.lineTo(24, 14); x.lineTo(44, 22); x.lineTo(64, 12); x.lineTo(86, 20); x.lineTo(100, 12); x.stroke();
      x.strokeStyle = '#ffe0a0'; x.lineWidth = 1.5; x.beginPath(); x.moveTo(6, 23); x.lineTo(24, 14); x.lineTo(44, 22); x.lineTo(64, 12); x.lineTo(86, 20); x.stroke();
      x.strokeStyle = '#17141a'; x.lineWidth = 2.2; x.beginPath(); x.moveTo(30, 18); x.lineTo(36, 28); x.moveTo(70, 16); x.lineTo(76, 26); x.stroke();
    });
    yield;
    wdCanvas(T, 'wd_vent', 52, 30, (x) => {
      x.fillStyle = '#131217'; x.beginPath(); x.ellipse(26, 18, 24, 11, 0, 0, TAU); x.fill();
      x.fillStyle = '#3b3540'; x.beginPath(); x.ellipse(26, 15, 22, 9, 0, 0, TAU); x.fill();
      x.strokeStyle = '#0b0a0e'; x.lineWidth = 3; x.beginPath(); x.ellipse(26, 15, 17, 6.5, 0, 0, TAU); x.stroke();
      x.fillStyle = '#ff6a24'; x.beginPath(); x.ellipse(26, 15, 12, 4.2, 0, 0, TAU); x.fill(); x.fillStyle = '#ffe0a0'; x.beginPath(); x.ellipse(26, 15, 5, 1.8, 0, 0, TAU); x.fill();
      x.strokeStyle = '#6a5a52'; x.lineWidth = 2; x.beginPath(); x.moveTo(14, 15); x.lineTo(38, 15); x.moveTo(20, 12); x.lineTo(20, 18); x.moveTo(32, 12); x.lineTo(32, 18); x.stroke();
    });
    yield;
  }

  function finishWardenArt(T) {
    if (WD_ART.complete) return;
    if (!WD_ART.steps) WD_ART.steps = wardenArtSteps(T);
    while (!WD_ART.steps.next().done) {} // safe fallback: finish any missing art before the arena or Warden uses it
    WD_ART.steps = null; WD_ART.complete = true;
  }

  function buildWardenArt(scene) { finishWardenArt(scene.textures); }

  function startWardenArtPrep(scene) {
    if (WD_ART.complete || WD_ART.started) return;
    WD_ART.started = true; WD_ART.startAt = performance.now() + WD_ART_DELAY; WD_ART.steps = wardenArtSteps(scene.textures);
  }

  function stepWardenArtPrep(scene) {
    if (!WD_ART.started || WD_ART.complete || !WD_ART.steps || performance.now() < WD_ART.startAt) return;
    const t0 = performance.now(); let count = 0;
    do {
      count++;
      const r = WD_ART.steps.next();
      if (r.done) { WD_ART.complete = true; WD_ART.steps = null; break; }
      if (performance.now() - t0 >= WD_ART_BUDGET) break;
    } while (count < WD_ART_BATCH);
  }

  function addWardenArena(scene) {
    if (scene.areaId !== 'caves') return;
    buildWardenArt(scene);
    const A = scene.area; if (!A.boss) return;
    const cx = 500, cy = 470, corrupt = !G.flags.boss2;
    (scene.houses ? scene.houses.getChildren().slice() : []).forEach(o => { if (o.texture && o.texture.key === 'rock' && Phaser.Math.Distance.Between(o.x, o.y, cx, cy) < 235) scene.houses.remove(o, true, true); });
    scene.wdArena = { cx, cy, vents: WD_VENTS.slice(), glows: [], ventGlows: [], corrupt };
    scene.add.image(cx, cy, 'wd_arena_floor').setDepth(1.55).setAlpha(0.96);
    [[250, 340, 1.0], [750, 340, 1.0], [500, 612, 1.12]].forEach(([x, y, s], i) => {
      scene.add.image(x, y, 'wd_lava_pool').setDepth(1.62).setScale(s);
      const gl = scene.add.image(x, y - 6, 'wd_glow').setBlendMode(ADD).setTint(0xff6a24).setScale(2.7 * s).setAlpha(0.16).setDepth(1.63); gl.setData('base', 0.15 + i * 0.02); scene.wdArena.glows.push(gl);
    });
    [[390, 520, 0.5], [610, 520, -0.5], [500, 360, 0]].forEach(([x, y, r]) => {
      scene.add.image(x, y, 'wd_fissure').setDepth(1.64).setRotation(r).setAlpha(0.9);
      const gl = scene.add.image(x, y, 'wd_glow').setBlendMode(ADD).setTint(0xff7a2a).setScale(1.6).setAlpha(0.12).setDepth(1.65); gl.setData('base', 0.11); scene.wdArena.glows.push(gl);
    });
    WD_VENTS.forEach(([x, y]) => {
      scene.add.image(x, y, 'wd_vent').setOrigin(0.5, 0.72).setDepth(y - 2);
      const gl = scene.add.image(x, y - 4, 'wd_glow').setBlendMode(ADD).setTint(0xff6a24).setScale(1.15).setAlpha(0.11).setDepth(y - 1.9); gl.setData('base', 0.1); scene.wdArena.ventGlows.push(gl);
    });
    [[255, 350, 1.0, false], [745, 350, 1.0, true], [238, 592, 1.05, true], [762, 592, 1.05, false]].forEach(([x, y, s, fl]) => scene.add.image(x, y, 'wd_basalt_pillar').setOrigin(0.5, 0.9).setScale(s).setFlipX(fl).setDepth(y));
    [[300, 292, 0.9, false], [700, 292, 0.9, true], [208, 458, 0.8, true], [792, 458, 0.8, false]].forEach(([x, y, s, fl]) => scene.add.image(x, y, 'wd_basalt_spire').setOrigin(0.5, 0.92).setScale(s).setFlipX(fl).setDepth(y));
    if (corrupt) {
      scene.time.addEvent({ delay: 230, loop: true, callback: () => {
        if (scene.areaId !== 'caves' || !scene.sys.isActive() || scene.dead || UI.open) return;
        const b = scene.boss, boost = b && b.active && !b.dying ? (b.p3 ? 2.2 : b.p2 ? 1.5 : 1) : 0.75; if (Math.random() > 0.55 * boost) return;
        const x = cx + Phaser.Math.Between(-190, 190), y = cy + Phaser.Math.Between(-120, 120);
        if (scene.fxPart) scene.fxPart({ tex: 'emb_dot', x, y, vx: Phaser.Math.FloatBetween(-10, 10), vy: -Phaser.Math.FloatBetween(8, 26) * boost, life: 1200 + Math.random() * 900, sz0: 5 + Math.random() * 2, sz1: 1, col: Math.random() < 0.5 ? 0xff8a2a : 0xffc06a, a0: 0.75, fl: 1, dep: 896 });
      } });
      scene.time.addEvent({ delay: 1500, loop: true, callback: () => {
        if (scene.areaId !== 'caves' || !scene.sys.isActive() || scene.dead) return;
        const p = Phaser.Utils.Array.GetRandom([[250, 334], [750, 334], [500, 606]]);
        if (scene.fxPart) scene.fxPart({ tex: 'lf_soft', x: p[0] + Phaser.Math.Between(-20, 20), y: p[1] - 10, vx: Phaser.Math.FloatBetween(-5, 5), vy: -Phaser.Math.FloatBetween(10, 20), life: 2400, sz0: 14, sz1: 48, col: 0x3a2a24, a0: 0.24, dep: 897 });
      } });
    }
  }

  /* ---------- 2. ANIMATION SETUP AND BOSS INITIALISATION ---------- */
  function setupWardenAnims(scene) {
    const ensure = (key, mood, act, repeat) => {
      const old = scene.anims.get(key);
      if (old) {
        const ok = old.frames && old.frames.length === WD_FR[act] && old.frames.every(f => f && f.textureKey && scene.textures.exists(f.textureKey));
        if (ok) return;
        scene.anims.remove(key);
      }
      scene.anims.create({ key, frames: Array.from({ length: WD_FR[act] }, (_, i) => ({ key: 'wd_' + mood + '_' + act + '_' + i })), frameRate: WD_RATE[act], repeat });
    };
    WD_MOODS.forEach(m => Object.keys(WD_FR).forEach(act => ensure('wd_' + m + '_' + act, m, act, act === 'def' ? 0 : -1)));
    EN_FR.ashenwarden.def = WD_FR.def; EN_RATE.ashenwarden.def = WD_RATE.def;
  }

  P.initWardenBoss = function (b) {
    b = b || this.boss; if (!b || b.type !== 'ashenwarden' || b.wdReady || b.dying) return;
    b.wdReady = true; b.base = 1.35; b.r = 36; b.wdFoot = 58;
    b.setScale(b.base); if (b.body) b.body.setCircle(32, 32, 32);
    if (this.textures.exists('wd_m1_idle_0')) b.setTexture('wd_m1_idle_0');
    Object.assign(b, { wdPix: 0, wdLastAtk: '', wdHurtUntil: 0, wdAnimKey: null, wdVentAt: 0, wdQuench: 0, wdQuenchHoldUntil: 0, wdPhase: 1, wdCatCountdown: 0, wdExposed: false, coreOpen: false, wdTurnUntil: 0, wdTurnAt: 0, wdTurnFrom: 1, wdTurnTo: 1, wdRushHit: false, wdLastTime: 0 });
    if (b.wdShadow && b.wdShadow.active) b.wdShadow.destroy();
    b.wdShadow = this.add.ellipse(b.x, b.y + b.wdFoot, 118, 26, 0x080606, 0.55).setDepth(b.y - 0.6);
    if (b.wdCoreGlow && b.wdCoreGlow.active) b.wdCoreGlow.destroy();
    b.wdCoreGlow = this.add.image(b.x, b.y + 8, 'wd_glow').setBlendMode(ADD).setTint(0xff6a24).setScale(1.8).setAlpha(0.22).setDepth(b.y + 0.3);
  };

  /* ---------- 3. COMBAT HELPERS ---------- */
  P.wdHaz = function (x, y, o) {
    this.addHazard(Object.assign({ x: clamp(x, 26, WORLD_W - 26), y: clamp(y, 26, WORLD_H - 26), tele: 700, life: 520, r: 34, dmg: 12, el: 'fire', wd: 'slam' }, o));
  };
  P.wdBurst = function (x, y, size, col) {
    col = col || 0xff7a2a;
    if (this.fxAnim) {
      this.fxAnim(this.time.now, { tex: 'fx_ring_soft', tint: col, add: true, depth: 3.4, x, y, sx0: 0.15, sx1: 0.55 * (size || 1), a: 0.85, dur: 340, fin: 0.08 });
      this.fxAnim(this.time.now, { tex: 'fx_ring_soft', tint: 0xfff0c0, add: true, depth: 3.45, x, y, sx0: 0.1, sx1: 0.35 * (size || 1), a: 0.6, dur: 280, delay: 50, fin: 0.08 });
    }
    if (this.fxPart) for (let i = 0; i < 10; i++) { const a = Math.random() * TAU, v = 40 + Math.random() * 70; this.fxPart({ tex: 'emb_dot', x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 20, drag: 2.2, life: 380 + Math.random() * 260, sz0: 7 + Math.random() * 3, sz1: 1.2, col: Math.random() < 0.5 ? 0xff8a2a : 0xffd27a, a0: 0.95, fl: 1, dep: 926 }); }
    if (this.dustBurst) this.dustBurst(x, y, 0x6a4a3a, 6);
  };
  P.wdMeteor = function (x, y, tele) {
    if (!this.textures.exists('wd_meteor')) return;
    const im = this.add.image(x + Phaser.Math.Between(-3, 3), y - 200, 'wd_meteor').setDepth(928).setScale(1.1).setAlpha(0.95);
    this.tweens.add({ targets: im, x, y: y - 4, angle: 360 + Phaser.Math.Between(-40, 40), duration: Math.max(220, tele), ease: 'Quad.easeIn', onComplete: () => { if (im.active) im.destroy(); } });
  };

  /* ---------- 4. ASHEN WARDEN FIGHT DIRECTOR ---------- */
  P.wardenPick = function (e, d) {
    const p3 = !!e.p3, p2 = !!e.p2;
    if (p3) { if (e.wdCatCountdown <= 0) { e.wdCatCountdown = 3; e.wdLastAtk = 'cataclysm'; return 'cataclysm'; } e.wdCatCountdown--; }
    let list;
    if (p3) list = d < 130 ? ['slam', 'fan', 'rush', 'rain', 'slam', 'fan'] : d < 240 ? ['fan', 'rush', 'rain', 'slam', 'fan', 'rush'] : ['rush', 'rain', 'fan', 'slam', 'rush', 'fan'];
    else if (p2) list = d < 130 ? ['slam', 'fan', 'rush', 'rain', 'slam', 'fan'] : d < 240 ? ['fan', 'slam', 'rush', 'rain', 'fan', 'slam'] : ['rush', 'rain', 'fan', 'slam', 'rush', 'fan'];
    else list = d < 130 ? ['slam', 'fan', 'rain', 'rush', 'slam', 'fan'] : d < 230 ? ['fan', 'rain', 'slam', 'rush', 'fan', 'rain'] : ['rush', 'rain', 'fan', 'slam', 'rush', 'rain'];
    let n = list[e.wdPix++ % list.length]; if (n === e.wdLastAtk) n = list[e.wdPix++ % list.length];
    e.wdLastAtk = n; return n;
  };

  P.wardenPhase = function (e, time, n, stop) {
    e.state = 'phase'; e.until = time + (n === 3 ? 1700 : 1400); e.atk = null; e.coreOpen = false; e.wdQuench = 0; e.wdCatCountdown = 0; e.wdAnimKey = null; e.clearTint();
    if (stop) stop(true); else e.setVelocity(0, 0);
    if (n === 2 && !e.p2) { e.p2 = true; e.wdPhase = 2; e.spd *= 1.22; }
    if (n === 3 && !e.p3) { e.p3 = true; e.wdPhase = 3; e.spd *= 1.25; }
    if (this.hazards) this.hazards = this.hazards.filter(h => !h.wd);
    const fxCol = n === 3 ? 0xffd27a : 0xff8a3a;
    this.ringFx(e.x, e.y + 8, fxCol, 170 + n * 20, true); this.ringFx(e.x, e.y + 8, 0xfff0c0, 104, false);
    this.cameras.main.shake(n === 3 ? 520 : 360, n === 3 ? 0.014 : 0.009);
    this.cameras.main.flash(n === 3 ? 260 : 180, n === 3 ? 255 : 220, n === 3 ? 190 : 120, n === 3 ? 90 : 40);
    this.popup(e.x, e.y - 100, n === 3 ? 'MOLTEN ASCENDANT!' : 'FORGE STOKED!', n === 3 ? '#ffe0a0' : '#ffb36a', 19);
    this.sparks(e.x, e.y + 4, fxCol, 30, 62); this.sparks(e.x, e.y + 4, 0xfff0c0, 18, 44); Sfx.surge();
    this.toast(n === 3 ? 'Phase 3: the Warden becomes Molten Ascendant. Water still quenches its core.' : 'Phase 2: the forge is stoked. Watch the vents and the Warden\'s combos.');
    if (this.fxAnim) this.fxAnim(time, { tex: 'fx_pillar', tint: fxCol, add: true, x: e.x, y: e.y + 46, ogx: 0.5, ogy: 1, sx0: 1.2, sx1: 0.8, sy0: 0.5, sy1: 1.25, a: 0.75, dur: 700, fin: 0.15 });
    const cnt = n === 3 ? 12 : 8, rr = n === 3 ? 150 : 120;
    for (let i = 0; i < cnt; i++) { const a = i * TAU / cnt + (n === 3 ? 0.2 : 0); this.wdHaz(e.x + Math.cos(a) * rr, e.y + 8 + Math.sin(a) * rr, { t0: time + (n === 3 ? 1250 : 1000), tele: 720, r: 32, dmg: Math.round(e.dmg * 0.45), life: 520, wd: 'ring' }); }
  };

  P.wardenQuench = function (e, time, stop) {
    if (e.state === 'quench' || e.state === 'phase' || e.dying) return;
    if (stop) stop(true); else e.setVelocity(0, 0);
    e.state = 'quench'; e.until = time + (e.p3 ? 3600 : e.p2 ? 3900 : 4200); e.atk = null; e.coreOpen = true; e.wdQuench = 100; e.wdExposed = true; e.wdAnimKey = null; e.clearTint();
    this.ringFx(e.x, e.y + 8, 0x8fe0ff, 150, true); this.ringFx(e.x, e.y + 8, 0xffffff, 100, false);
    this.cameras.main.shake(260, 0.007); this.cameras.main.flash(140, 120, 190, 255);
    this.popup(e.x, e.y - 100, 'QUENCHED!', '#9fe8ff', 19); this.popup(e.x, e.y - 74, 'CORE EXPOSED', '#ffffff', 13);
    this.toast('Quenched! The Warden overheats and its core is exposed. Strike now!');
    this.sparks(e.x, e.y + 2, 0x9fe8ff, 24, 52); this.sparks(e.x, e.y + 2, 0xffffff, 14, 38); Sfx.react(); Sfx.surge();
  };

  P.wardenSlam = function (e, time) {
    const p = this.player, ix = e.x + Math.cos(e.aim) * 38, iy = e.y + 10 + Math.sin(e.aim) * 38, R = 98;
    this.ringFx(ix, iy, 0xff7a2a, R, true); this.ringFx(ix, iy, 0xfff0c0, R * 0.55, false);
    this.cameras.main.shake(e.p3 ? 220 : 170, e.p3 ? 0.009 : 0.007); Sfx.hit();
    const can = time > this.invulUntil && time >= this.dodgeUntil && !(time < this.jumpUntil && this.jumpLift > 8);
    if (can && Phaser.Math.Distance.Between(ix, iy, p.x, p.y) < R + 6) this.hurtPlayer(time, e, Math.round(e.dmg * 0.9));
    this.wdBurst(ix, iy, 1.4, 0xff7a2a);
    const rows = e.p3 ? [90, 150, 210, 270] : e.p2 ? [95, 165, 235] : [95, 165];
    for (let k = 0; k < rows.length; k++) for (let j = -1; j <= 1; j++) { const ang = e.aim + j * (e.p3 ? 0.42 : 0.38); this.wdHaz(ix + Math.cos(ang) * rows[k], iy + Math.sin(ang) * rows[k], { t0: time + 160 + k * 230 + j * 20, tele: 520 + k * 80, r: 32, dmg: Math.round(e.dmg * 0.42), life: e.p2 ? 760 : 520, wd: 'slam' }); }
    if (e.p2) for (let j = -1; j <= 1; j += 2) { const ang = e.aim + j * 1.1; this.wdHaz(ix + Math.cos(ang) * 80, iy + Math.sin(ang) * 80, { t0: time + 220, tele: 620, r: 30, dmg: Math.round(e.dmg * 0.4), life: 820, wd: 'fissure' }); }
    if (e.p3) for (let j = 0; j < 8; j++) { const a = j * TAU / 8 + 0.3; this.wdHaz(ix + Math.cos(a) * 125, iy + Math.sin(a) * 125, { t0: time + 520, tele: 700, r: 30, dmg: Math.round(e.dmg * 0.4), life: 620, wd: 'slam' }); }
  };

  P.wardenFan = function (e, time) {
    const aim = e.aim, self = this;
    const shoot = (angle, n, spread, sp, dmgMul) => {
      const ox = e.x + Math.cos(angle) * 26, oy = e.y + 6 + Math.sin(angle) * 18;
      for (let i = 0; i < n; i++) { const ang = angle + (i - (n - 1) / 2) * (spread / Math.max(1, n - 1)); self.spawnShot(ox, oy, ang, sp, 2600, Math.round(e.dmg * dmgMul), 'fire', { boss: 1, wd: 1 }, 0); }
      self.sparks(ox, oy, 0xffd27a, 8 + Math.floor(n / 2), 34);
    };
    const n = e.p3 ? 9 : e.p2 ? 7 : 5, spread = e.p3 ? 1.25 : e.p2 ? 1.05 : 0.9, sp = e.p3 ? 175 : e.p2 ? 165 : 155;
    shoot(aim, n, spread, sp, e.p3 ? 0.42 : e.p2 ? 0.44 : 0.45);
    if (e.p2) this.time.delayedCall(210, () => { if (self.sys.isActive() && e.active && !e.dying && self.areaId === 'caves') shoot(aim, e.p3 ? 5 : 5, e.p3 ? 0.95 : 0.75, sp, 0.4); });
    if (e.p3) this.time.delayedCall(420, () => { if (self.sys.isActive() && e.active && !e.dying && self.areaId === 'caves') shoot(aim - 0.18, 5, 0.75, sp, 0.4); });
    Sfx.elem('fire'); this.wdBurst(e.x + Math.cos(aim) * 20, e.y + 8 + Math.sin(aim) * 12, 0.8, 0xffb347);
  };

  P.wardenRain = function (e, time) {
    const self = this;
    const wave = (n, radius, dmgMul, tele) => {
      const p = self.player, offs = [[0, 0], [-70, -20], [70, 20], [-55, 55], [55, -55], [-100, 10], [100, -10]];
      for (let i = 0; i < n; i++) { const o = offs[i % offs.length], x = clamp(p.x + o[0] + Phaser.Math.Between(-10, 10), 30, WORLD_W - 30), y = clamp(p.y + o[1] + Phaser.Math.Between(-10, 10), 30, WORLD_H - 30); self.wdHaz(x, y, { t0: self.time.now, tele, r: radius, dmg: Math.round(e.dmg * dmgMul), life: 460, wd: 'rain' }); self.wdMeteor(x, y, tele); }
    };
    const tele = e.p3 ? 690 : 760;
    wave(e.p3 ? 7 : e.p2 ? 6 : 5, 34, 0.46, tele);
    if (e.p2) this.time.delayedCall(430, () => { if (self.sys.isActive() && e.active && !e.dying && self.areaId === 'caves') wave(e.p3 ? 7 : 5, 33, 0.44, 720); });
    if (e.p3) this.time.delayedCall(860, () => { if (self.sys.isActive() && e.active && !e.dying && self.areaId === 'caves') wave(6, 32, 0.42, 680); });
    this.ringFx(e.x, e.y - 40, 0xff8a2a, 90, false); this.cameras.main.shake(e.p3 ? 200 : 150, 0.0045); Sfx.cast();
  };

  P.wardenCataclysm = function (e, time) {
    const self = this, ox = e.x, oy = e.y + 8, base = e.aim, n = 14;
    const delays = [260, 620, 980], radii = [125, 205, 285], gaps = [base, base + 1.3, base + 2.6];
    const plan = [];
    for (let ri = 0; ri < 3; ri++) {
      const g = ((Math.round((((gaps[ri] % TAU) + TAU) % TAU) / TAU * n) % n) + n) % n;
      const pl = { t0: time + delays[ri], R: radii[ri], g, gapCenter: (g + 0.5) * TAU / n, gapHalf: 1.6 * TAU / n, ri }; plan.push(pl);
      for (let i = 0; i < n; i++) { if (i === g || i === (g + 1) % n) continue; const a = i * TAU / n; self.wdHaz(ox + Math.cos(a) * radii[ri], oy + Math.sin(a) * radii[ri], { t0: pl.t0, tele: 760, r: 31, dmg: Math.round(e.dmg * (ri === 0 ? 0.55 : 0.5)), life: 560, wd: 'cataclysm', ring: ri }); }
      this.time.delayedCall(delays[ri], () => {
        if (!self.sys.isActive() || self.areaId !== 'caves') return;
        if (self.fxAnim) for (let k = 0; k < 8; k++) { const a = k * TAU / 8 + ri * 0.4; self.fxAnim(self.time.now, { tex: 'fx_pillar', tint: ri === 2 ? 0xffd27a : 0xff7a2a, add: true, x: clamp(ox + Math.cos(a) * radii[ri], 28, WORLD_W - 28), y: clamp(oy + Math.sin(a) * radii[ri], 28, WORLD_H - 28), ogx: 0.5, ogy: 1, sx0: 0.55, sx1: 0.38, sy0: 0.5, sy1: 1.1, a: 0.85, dur: 540, fin: 0.12, fp: 1.2 }); }
        self.cameras.main.shake(180, 0.006);
      });
    }
    e.wdCatPlan = plan;
    this.ringFx(ox, oy, 0xff7a2a, 150, true); this.ringFx(ox, oy, 0xfff0c0, 96, false); this.cameras.main.shake(420, 0.01); this.cameras.main.flash(160, 255, 150, 60); Sfx.warn(); Sfx.elem('fire');
    [420, 860, 1300].forEach(delay => {
      this.time.delayedCall(delay, () => {
        if (!self.sys.isActive() || !e.active || e.dying || self.areaId !== 'caves') return;
        const p = self.player, offs = [[0, 0], [-62, -18], [62, 18]];
        for (let i = 0; i < 3; i++) { const x = clamp(p.x + offs[i][0] + Phaser.Math.Between(-8, 8), 30, WORLD_W - 30), y = clamp(p.y + offs[i][1] + Phaser.Math.Between(-8, 8), 30, WORLD_H - 30); self.wdHaz(x, y, { t0: self.time.now, tele: 700, r: 31, dmg: Math.round(e.dmg * 0.44), life: 460, wd: 'rain' }); self.wdMeteor(x, y, 700); }
      });
    });
  };

  P.wardenExecute = function (e, time, stop) {
    e.clearTint(); e.wdAtkAt = time; e.wdRushHit = false;
    const aim = e.aim;
    if (e.atk === 'slam') { e.state = 'slam'; e.until = time + 640; stop(true); this.wardenSlam(e, time); }
    else if (e.atk === 'fan') { e.state = 'fan'; e.until = time + 520; stop(true); this.wardenFan(e, time); }
    else if (e.atk === 'rain') { e.state = 'rain'; e.until = time + 620; stop(true); this.wardenRain(e, time); }
    else if (e.atk === 'rush') {
      e.state = 'rush'; e.until = time + (e.p3 ? 470 : e.p2 ? 440 : 410); e.wdDashAt = time; e.wdDashAim = aim;
      const sp = e.p3 ? 450 : e.p2 ? 410 : 370; e.setVelocity(Math.cos(aim) * sp, Math.sin(aim) * sp);
      this.cameras.main.shake(130, 0.005); Sfx.elem('fire'); this.popup(e.x, e.y - 100, 'FURNACE RUSH', '#ffb36a', 13); this.sparks(e.x, e.y + 20, 0xff8a2a, 12, 40); if (this.dustBurst) this.dustBurst(e.x, e.y + 40, 0x6a4a3a, 10);
    } else { e.state = 'cataclysm'; e.until = time + 1500; stop(true); this.wardenCataclysm(e, time); }
  };

  P.wardenRecover = function (e, time, atk) {
    e.state = 'recover'; e.wdAtkEnd = time;
    const open = atk === 'rush' || atk === 'cataclysm'; e.coreOpen = open; e.wdExposed = open;
    const dur = atk === 'cataclysm' ? (e.p3 ? 2100 : 2300) : atk === 'rush' ? (e.p3 ? 900 : e.p2 ? 980 : 1100) : (e.p3 ? 760 : e.p2 ? 820 : 920);
    e.until = time + dur; e.cd = e.until + (e.p3 ? 700 : e.p2 ? 900 : 1250); e.wdAnimKey = null;
    if (open) { this.popup(e.x, e.y - 96, 'CORE EXPOSED!', '#ffd27a', 14); this.ringFx(e.x, e.y + 8, 0xffb347, 54, false); Sfx.react(); }
  };

  P.wardenAI = function (e, time, d, a, go, stop, vuln, spd) {
    const T = TYPES[e.type], p = this.player;
    if (!e.wdReady) this.initWardenBoss(e);
    const dt = Math.min(50, Math.max(0, time - (e.wdLastTime || time))); e.wdLastTime = time;
    if (e.state !== 'quench' && e.wdQuench > 0 && time > (e.wdQuenchHoldUntil || 0)) e.wdQuench = Math.max(0, e.wdQuench - 0.0024 * dt);
    const hpR = e.hp / e.maxHp;
    if (e.state !== 'phase' && e.state !== 'quench') {
      if (!e.p2 && hpR <= 0.66) { this.wardenPhase(e, time, 2, stop); return; }
      if (e.p2 && !e.p3 && hpR <= 0.33) { this.wardenPhase(e, time, 3, stop); return; }
    }
    if (e.wdQuench >= 100 && e.state !== 'phase' && e.state !== 'quench' && e.state !== 'cataclysm') { this.wardenQuench(e, time, stop); return; }
    if (e.p2 && e.state !== 'phase' && e.state !== 'quench' && e.state !== 'idle' && time > (e.wdVentAt || 0)) {
      e.wdVentAt = time + (e.p3 ? 5000 : 6500);
      const vents = (this.wdArena && this.wdArena.vents) || WD_VENTS;
      const sorted = vents.slice().sort((v1, v2) => Phaser.Math.Distance.Between(v1[0], v1[1], p.x, p.y) - Phaser.Math.Distance.Between(v2[0], v2[1], p.x, p.y));
      const count = e.p3 ? 2 : 1;
      for (let i = 0; i < count; i++) { const v = sorted[i % sorted.length]; this.wdHaz(v[0], v[1], { t0: time + 80, tele: 980, r: 42, dmg: Math.round(e.dmg * 0.4), life: 520, wd: 'vent' }); }
    }
    switch (e.state) {
      case 'idle':
        e.coreOpen = false; stop(true);
        if (d < T.detect) { e.state = 'chase'; e.cd = time + 900; e.wdVentAt = time + 6000; this.toast('The Ashen Warden awakens. Water cools its flame - fill the Quench gauge to overheat it.'); this.ringFx(e.x, e.y + 8, 0xff7a2a, 150, true); Sfx.warn(); }
        break;
      case 'phase':
        stop(true); e.coreOpen = false;
        if (time >= e.until) { e.state = 'chase'; e.cd = time + 700; e.wdVentAt = time + 3600; e.wdCatCountdown = 0; e.wdAnimKey = null; this.ringFx(e.x, e.y + 8, e.p3 ? 0xffd27a : 0xff8a3a, 120, true); this.sparks(e.x, e.y + 4, e.p3 ? 0xffd27a : 0xff8a3a, 18, 46); }
        break;
      case 'quench':
        stop(true); e.coreOpen = true;
        if (time >= e.until) { e.coreOpen = false; e.wdExposed = false; e.wdQuench = 0; e.wdQuenchHoldUntil = 0; if (e.hp <= 0) break; e.state = 'chase'; e.cd = time + 900; e.wdVentAt = Math.max(e.wdVentAt || 0, time + 2800); e.wdAnimKey = null; this.ringFx(e.x, e.y + 8, 0xffb347, 80, false); }
        break;
      case 'chase': {
        e.coreOpen = false; e.wdExposed = false;
        if (d > 95) go(a, spd); else if (d < 68) go(a + PI, spd * 0.45); else go(a + (PI / 2) * (e.dir || 1), spd * 0.35);
        if (d < e.r + 12 && vuln) this.hurtPlayer(time, e, e.touch);
        if (time > e.cd) {
          const pat = this.wardenPick(e, d); e.atk = pat; e.aim = a; e.castAngle = a; e.state = 'windup';
          e.until = time + (WD_WIND[pat] || 760) * (e.p3 ? 0.92 : e.p2 ? 0.96 : 1); e.wdAnimKey = null; e.wdRushHit = false; stop(true); Sfx.warn();
          this.bossCast(e, WD_NAMES[pat] || 'ASHEN STRIKE', e.p3 ? '#ffe0a0' : e.p2 ? '#ff9a4a' : '#ffb36a');
        }
        break;
      }
      case 'windup':
        stop(true); e.coreOpen = false;
        if (time < e.until - 170) { e.aim = a; e.castAngle = a; }
        e.setTint(e.p3 ? 0xffd9a0 : e.p2 ? 0xffb070 : 0xffc27a);
        if (time >= e.until) this.wardenExecute(e, time, stop);
        break;
      case 'slam': case 'fan': case 'rain':
        stop(true); if (time >= e.until) this.wardenRecover(e, time, e.atk); break;
      case 'rush': {
        const sp = e.p3 ? 450 : e.p2 ? 410 : 370; e.setVelocity(Math.cos(e.wdDashAim) * sp, Math.sin(e.wdDashAim) * sp);
        if (time > (e.wdTrailAt || 0) && e.p2) { e.wdTrailAt = time + 90; const tx = e.x - Math.cos(e.wdDashAim) * 34, ty = e.y + 8 - Math.sin(e.wdDashAim) * 34; this.wdHaz(tx, ty, { t0: time, tele: 0, dmgDur: 160, r: 26, dmg: Math.round(e.dmg * 0.34), life: e.p3 ? 780 : 620, wd: 'trail' }); }
        if (!e.wdRushHit && Phaser.Math.Distance.Between(e.x, e.y, p.x, p.y) < e.r + 22 && vuln) { e.wdRushHit = true; this.hurtPlayer(time, e, Math.round(e.dmg * 0.95)); this.wdBurst(p.x, p.y, 0.8, 0xffb347); }
        if (time > (e.wdDustAt || 0)) { e.wdDustAt = time + 80; if (this.dustBurst) this.dustBurst(e.x, e.y + 42, 0x6a4a3a, 4); this.sparks(e.x - Math.cos(e.wdDashAim) * 20, e.y + 18, 0xff8a2a, 3, 26); }
        if (time >= e.until) { e.setVelocity(0, 0); this.wardenRecover(e, time, 'rush'); }
        break;
      }
      case 'cataclysm':
        stop(true); if (time >= e.until) this.wardenRecover(e, time, 'cataclysm'); break;
      case 'recover':
        stop(true);
        if (time >= e.until) { e.coreOpen = false; e.wdExposed = false; e.wdCatPlan = null; if (e.hp <= 0) break; e.state = 'chase'; e.cd = time + (e.p3 ? 700 : e.p2 ? 900 : 1250); e.wdAnimKey = null; }
        break;
      default: e.state = 'chase';
    }
  };

  /* ---------- 5. PRESENTATION: FRAMES, SHADOWS, WARNINGS ---------- */
  P.wardenAnim = function (e, time) {
    if (!e.active || !e.anims) return;
    const mood = e.p3 ? 'm3' : e.p2 ? 'm2' : 'm1', st = e.state;
    let act = 'idle';
    if (st === 'phase') act = 'phase';
    else if (st === 'quench') act = 'stagger';
    else if (time < (e.wdHurtUntil || 0) && st !== 'windup' && st !== 'rush' && st !== 'cataclysm') act = 'hurt';
    else if (st === 'windup') act = 'prep_' + (WD_WIND[e.atk] ? e.atk : 'slam');
    else if (st === 'slam' || st === 'fan' || st === 'rain' || st === 'rush' || st === 'cataclysm') act = st;
    else if (st === 'recover') act = e.coreOpen ? 'rec_open' : 'rec';
    else if (st === 'idle') act = 'idle';
    else { const sp = e.body ? Math.hypot(e.body.velocity.x, e.body.velocity.y) : 0; act = sp > 8 ? 'move' : 'idle'; }
    const key = 'wd_' + mood + '_' + act, a = e.anims;
    if (e.wdAnimKey !== key || !a.isPlaying || !a.currentAnim || a.currentAnim.key !== key) { e.wdAnimKey = key; a.play(key, true); }
    let ts = 1;
    if (act === 'move') { const sp = e.body ? Math.hypot(e.body.velocity.x, e.body.velocity.y) : 0; ts = clamp(sp / Math.max(1, TYPES.ashenwarden.spd), 0.6, 1.35); }
    else if (WD_ATKS.indexOf(act) >= 0) { const dur = Math.max(180, e.until - (e.wdAtkAt || time)); ts = clamp((WD_FR[act] / WD_RATE[act] * 1000) / dur, 0.65, 1.9); }
    else if (act === 'rec' || act === 'rec_open') { const dur = Math.max(220, e.until - (e.wdAtkEnd || time)); ts = clamp((WD_FR[act] / WD_RATE[act] * 1000) / dur, 0.7, 1.8); }
    else if (act === 'stagger') ts = 0.9;
    a.timeScale = ts;
    let fx = e.faceX || 1;
    if (act.indexOf('prep_') === 0 || WD_ATKS.indexOf(act) >= 0) fx = Math.cos(e.aim || 0) < 0 ? -1 : 1;
    else if (act === 'move' && e.body && Math.abs(e.body.velocity.x) > 3) fx = e.body.velocity.x < 0 ? -1 : 1;
    if (act === 'move' && fx !== (e.faceX || 1)) { e.wdTurnFrom = e.faceX || 1; e.wdTurnTo = fx; e.wdTurnAt = time; e.wdTurnUntil = time + 190; }
    e.faceX = fx;
    if (time < (e.wdTurnUntil || 0) && e.wdTurnFrom) { const k = clamp((time - e.wdTurnAt) / 190, 0, 1); e.setFlipX(e.wdTurnFrom < 0); e.setScale(e.base * Math.max(0.14, Math.abs(Math.cos(PI * k))), e.base); }
    else { e.setFlipX(fx < 0); e.setScale(e.base); }
    if (e.angle !== 0) e.angle = 0;
    const sh = e.wdShadow;
    if (sh && sh.active) { let sx = 1, al = 0.55; if (act === 'rush') { sx = 1.12; al = 0.45; } else if (act === 'move') sx = 1 + Math.sin(time * 0.012) * 0.03; else if (act === 'phase') sx = 1.08; else if (act === 'stagger') { sx = 1.05; al = 0.6; } sh.setPosition(e.x, e.y + e.wdFoot).setScale(sx, 1).setAlpha(al).setDepth(e.y - 0.6); }
    const gl = e.wdCoreGlow;
    if (gl && gl.active) {
      const pulse = 0.5 + 0.5 * Math.sin(time / (e.p3 ? 140 : 210)); let al = e.p3 ? 0.38 + 0.2 * pulse : e.p2 ? 0.28 + 0.14 * pulse : 0.18 + 0.06 * pulse;
      if (e.state === 'quench') al = 0.5 + 0.25 * pulse; else if (e.coreOpen) al = 0.55 + 0.3 * pulse; else if (e.state === 'windup') al = 0.45 + 0.2 * pulse;
      const sc = e.state === 'quench' ? 2.4 + 0.25 * pulse : e.coreOpen ? 2.2 + 0.2 * pulse : (e.p3 ? 2.0 : 1.7) + 0.12 * pulse;
      gl.setPosition(e.x, e.y + 8).setAlpha(al).setScale(sc).setTint(e.state === 'quench' ? 0x8fe0ff : e.p3 ? 0xffc45a : e.p2 ? 0xff8a2a : 0xff6a24).setDepth(e.y + 0.3);
    }
  };

  P.drawWardenWarn = function (time) {
    const g = this.wdWarnG; if (!g) return; g.clear();
    if (this.areaId !== 'caves') return;
    const arena = this.wdArena, b = this.boss;
    if (arena) {
      const live = b && b.active && !b.dying, heat = live ? (b.p3 ? 1.55 : b.p2 ? 1.25 : 1) : (arena.corrupt ? 0.8 : 0.5);
      for (let i = 0; i < arena.glows.length; i++) { const o = arena.glows[i]; if (o.active) o.setAlpha(o.getData('base') * heat * (0.8 + 0.25 * Math.sin(time / 620 + i * 1.7))); }
      for (let i = 0; i < arena.ventGlows.length; i++) {
        const o = arena.ventGlows[i]; if (!o.active) continue; let active = false;
        if (this.hazards) for (let j = 0; j < this.hazards.length; j++) { const h = this.hazards[j]; if (h.wd === 'vent' && Phaser.Math.Distance.Between(h.x, h.y, arena.vents[i][0], arena.vents[i][1]) < 8) { active = true; break; } }
        const base = o.getData('base') || 0.1; o.setAlpha(active ? 0.55 + 0.25 * Math.sin(time / 70) : base * (live && b.p2 ? 1.5 : 1) * (0.85 + 0.2 * Math.sin(time / 500 + i))).setScale(active ? 2.0 : 1.15 + (live && b.p2 ? 0.15 : 0));
      }
    }
    if (!b || !b.active || b.dying || !b.wdReady || this.dead || UI.open) return;
    const e = b, p = this.player, p3 = !!e.p3, p2 = !!e.p2, col = p3 ? 0xffd27a : p2 ? 0xff8a3a : 0xff9a4a, bright = 0xfff6e0, ox = e.x, oy = e.y + 8;

    // hazard overlays for Warden attacks
    if (this.hazards) for (let hi = 0; hi < this.hazards.length; hi++) {
      const h = this.hazards[hi]; if (!h.wd) continue; const age = time - h.t0; if (age > h.tele + h.life) continue; const k = clamp(age / h.tele, 0, 1);
      if (h.wd === 'rain' && age >= 0 && age < h.tele) { const rr = h.r + 4; g.lineStyle(2.2, 0xffd27a, 0.75 + 0.2 * Math.sin(time / 60)).strokeCircle(h.x, h.y, rr); g.lineStyle(1.6, 0xffffff, 0.7).lineBetween(h.x - rr - 6, h.y, h.x + rr + 6, h.y).lineBetween(h.x, h.y - rr - 6, h.x, h.y + rr + 6); g.lineStyle(1.4, 0xffb347, 0.5).strokeCircle(h.x, h.y, Math.max(3, rr * (1 - k))); }
      else if (h.wd === 'vent' && age >= 0 && age < h.tele) { g.lineStyle(3, 0xff8a3a, 0.6 + 0.3 * Math.sin(time / 55)).strokeCircle(h.x, h.y, h.r + 6); for (let j = 0; j < 6; j++) { const a = j * TAU / 6 + time / 600; g.lineStyle(1.8, 0xffe0a0, 0.45 + 0.25 * k).lineBetween(h.x + Math.cos(a) * 12, h.y + Math.sin(a) * 12, h.x + Math.cos(a) * (h.r + 2), h.y + Math.sin(a) * (h.r + 2)); } }
      else if (h.wd === 'fissure' && age >= 0 && age < h.tele) { g.lineStyle(1.8, 0xffb347, 0.5 + 0.3 * k).lineBetween(h.x - h.r, h.y - h.r * 0.4, h.x - 4, h.y).lineBetween(h.x - 4, h.y, h.x + h.r * 0.6, h.y - h.r * 0.5).lineBetween(h.x - 4, h.y, h.x + h.r * 0.7, h.y + h.r * 0.4); }
    }

    if (e.coreOpen) {
      const cc = e.state === 'quench' ? 0x8fe0ff : 0xffd27a, rr = 50 + 3 * Math.sin(time / 180);
      g.lineStyle(2.6, cc, 0.62 + 0.25 * Math.sin(time / 120));
      for (let k = 0; k < 4; k++) { const a0 = time / 900 + k * TAU / 4; g.beginPath(); g.arc(ox, oy, rr, a0, a0 + 0.85); g.strokePath(); }
      g.lineStyle(1.4, 0xffffff, 0.45); g.strokeCircle(ox, oy, rr + 7);
    }
    if (e.state === 'windup') {
      const wind = (WD_WIND[e.atk] || 760) * (p3 ? 0.92 : p2 ? 0.96 : 1), k = clamp(1 - (e.until - time) / wind, 0, 1), pulse = 0.55 + 0.3 * Math.sin(time / 65);
      if (e.atk === 'slam') {
        const ix = ox + Math.cos(e.aim) * 38, iy = oy + Math.sin(e.aim) * 38, R = 98;
        g.fillStyle(col, 0.06 + 0.12 * k).fillCircle(ix, iy, R); g.lineStyle(2.8, col, pulse + 0.15).strokeCircle(ix, iy, R); g.lineStyle(2, bright, 0.7).strokeCircle(ix, iy, Math.max(5, R * (1 - k)));
        for (let j = 0; j < 8; j++) { const a = j * TAU / 8 + k * 1.4; g.lineStyle(1.6, col, 0.55).lineBetween(ix + Math.cos(a) * R * 0.82, iy + Math.sin(a) * R * 0.82, ix + Math.cos(a) * R, iy + Math.sin(a) * R); }
        for (let j = -1; j <= 1; j++) { const a = e.aim + j * 0.38; g.lineStyle(1.6, col, 0.35 + 0.15 * k).lineBetween(ix, iy, ix + Math.cos(a) * 270, iy + Math.sin(a) * 270); }
      } else if (e.atk === 'fan') {
        const half = (p3 ? 1.25 : p2 ? 1.05 : 0.9) * 0.5, R = 205;
        g.fillStyle(col, 0.06 + 0.11 * k); g.slice(ox, oy, R, e.aim - half, e.aim + half, false); g.fillPath();
        g.lineStyle(2.4, col, 0.75).beginPath(); g.arc(ox, oy, R, e.aim - half, e.aim + half, false); g.strokePath();
        for (let j = -2; j <= 2; j++) { const a = e.aim + j * half * 0.42; g.lineStyle(1.4, bright, 0.35 + 0.2 * k).lineBetween(ox, oy, ox + Math.cos(a) * R * 0.9, oy + Math.sin(a) * R * 0.9); }
      } else if (e.atk === 'rain') {
        const rr = 42 + 3 * Math.sin(time / 100);
        g.lineStyle(2.4, col, pulse).strokeCircle(p.x, p.y, rr); g.lineStyle(1.5, bright, 0.65).strokeCircle(p.x, p.y, Math.max(4, rr * (1 - k)));
        g.lineStyle(1.8, col, 0.55).lineBetween(p.x - rr - 8, p.y, p.x + rr + 8, p.y).lineBetween(p.x, p.y - rr - 8, p.x, p.y + rr + 8);
        g.lineStyle(2.2, col, 0.55 + 0.25 * Math.sin(time / 80)).strokeCircle(ox, oy, 68 + 4 * Math.sin(time / 110)); g.beginPath(); g.arc(ox, oy, 88, time / 500, time / 500 + 1.1); g.strokePath(); g.beginPath(); g.arc(ox, oy, 88, time / 500 + PI, time / 500 + PI + 1.1); g.strokePath();
      } else if (e.atk === 'rush') {
        const len = 310, hw = 34, ca = Math.cos(e.aim), sa = Math.sin(e.aim), px = -sa, py = ca, x0 = ox + ca * 20, y0 = oy + sa * 20, x1 = ox + ca * len, y1 = oy + sa * len;
        const pts = [[x0 + px * hw, y0 + py * hw], [x1 + px * hw, y1 + py * hw], [x1 - px * hw, y1 - py * hw], [x0 - px * hw, y0 - py * hw]];
        g.fillStyle(col, 0.07 + 0.12 * k).fillPoints(pts.map(q => ({ x: q[0], y: q[1] })), true);
        g.lineStyle(2.6, col, 0.8).lineBetween(x0 + px * hw, y0 + py * hw, x1 + px * hw, y1 + py * hw).lineBetween(x0 - px * hw, y0 - py * hw, x1 - px * hw, y1 - py * hw);
        g.lineStyle(1.5, bright, 0.45 + 0.25 * Math.sin(time / 65));
        for (let j = 1; j <= 5; j++) { const dd = j * 55, cx = x0 + ca * dd, cy = y0 + sa * dd; g.lineBetween(cx + px * (hw - 6), cy + py * (hw - 6), cx + ca * 16, cy + sa * 16).lineBetween(cx - px * (hw - 6), cy - py * (hw - 6), cx + ca * 16, cy + sa * 16); }
      } else if (e.atk === 'cataclysm') {
        [125, 205, 285].forEach((R, j) => { g.lineStyle(2.4, col, 0.42 + 0.22 * Math.sin(time / 110 + j)).strokeCircle(ox, oy, R); g.lineStyle(1.2, bright, 0.25).strokeCircle(ox, oy, R * 0.86); });
        for (let j = 0; j < 10; j++) { const a = j * TAU / 10 + time / 800; g.lineStyle(1.6, col, 0.4).lineBetween(ox + Math.cos(a) * 30, oy + Math.sin(a) * 30, ox + Math.cos(a) * 300, oy + Math.sin(a) * 300); }
      }
    } else if (e.state === 'slam') {
      const k = clamp((time - e.wdAtkAt) / 640, 0, 1), ix = ox + Math.cos(e.aim) * 38, iy = oy + Math.sin(e.aim) * 38, R = 98 + 46 * k;
      g.lineStyle(3, col, 0.65 * (1 - k)).strokeCircle(ix, iy, R); g.lineStyle(1.6, bright, 0.4 * (1 - k)).strokeCircle(ix, iy, R * 0.75);
    } else if (e.state === 'fan') { const k = clamp((time - e.wdAtkAt) / 520, 0, 1), half = (p3 ? 1.25 : p2 ? 1.05 : 0.9) * 0.5; g.fillStyle(col, 0.12 * (1 - k)); g.slice(ox, oy, 180, e.aim - half, e.aim + half, false); g.fillPath(); }
    else if (e.state === 'rush') {
      const ca = Math.cos(e.wdDashAim), sa = Math.sin(e.wdDashAim), px = -sa, py = ca; g.lineStyle(3, col, 0.55 + 0.25 * Math.sin(time / 55)); for (let j = -1; j <= 1; j += 2) { const tx = ox + px * j * 36, ty = oy + py * j * 36; g.lineBetween(tx - ca * 46, ty - sa * 46, tx - ca * 110, ty - sa * 110); }
    } else if (e.state === 'cataclysm' && e.wdCatPlan) {
      for (let pi = 0; pi < e.wdCatPlan.length; pi++) {
        const pl = e.wdCatPlan[pi], age = pl.t0 - time; if (age > 820 || age < -600) continue; const k = clamp(1 - age / 760, 0, 1), a0 = pl.gapCenter + pl.gapHalf, a1 = pl.gapCenter + TAU - pl.gapHalf;
        g.lineStyle(3.4, col, 0.45 + 0.35 * Math.sin(time / 80 + pi)).beginPath(); g.arc(ox, oy, pl.R, a0, a1, false); g.strokePath();
        g.lineStyle(1.6, bright, 0.35).beginPath(); g.arc(ox, oy, pl.R * 0.9, a0, a1, false); g.strokePath();
        g.lineStyle(2, 0x9fe8ff, 0.5 + 0.2 * Math.sin(time / 90)); g.lineBetween(ox + Math.cos(pl.gapCenter - pl.gapHalf) * pl.R * 0.82, oy + Math.sin(pl.gapCenter - pl.gapHalf) * pl.R * 0.82, ox + Math.cos(pl.gapCenter - pl.gapHalf) * pl.R * 1.08, oy + Math.sin(pl.gapCenter - pl.gapHalf) * pl.R * 1.08); g.lineBetween(ox + Math.cos(pl.gapCenter + pl.gapHalf) * pl.R * 0.82, oy + Math.sin(pl.gapCenter + pl.gapHalf) * pl.R * 0.82, ox + Math.cos(pl.gapCenter + pl.gapHalf) * pl.R * 1.08, oy + Math.sin(pl.gapCenter + pl.gapHalf) * pl.R * 1.08);
      }
    } else if (e.state === 'phase') { const k = clamp((e.until - time) / 1700, 0, 1); g.lineStyle(3, col, 0.55 * k).strokeCircle(ox, oy, 60 + 130 * (1 - k)); }
    else if (e.state === 'quench') { const rr = 46 + 3 * Math.sin(time / 100); g.lineStyle(2.6, 0x8fe0ff, 0.6 + 0.25 * Math.sin(time / 90)).strokeCircle(ox, oy, rr); for (let j = 0; j < 6; j++) { const a = j * TAU / 6 + time / 700; g.lineStyle(1.6, 0xffffff, 0.45).lineBetween(ox + Math.cos(a) * 24, oy + Math.sin(a) * 24, ox + Math.cos(a) * 56, oy + Math.sin(a) * 56); } }

    // drifting embers / steam
    if (this.fxPart && time > (e.wdMoteAt || 0) && e.state !== 'idle') {
      e.wdMoteAt = time + (e.p3 ? 75 : e.p2 ? 120 : 190);
      if (e.state === 'quench' || e.state === 'recover') { this.fxPart({ tex: 'lf_soft', x: e.x + Phaser.Math.Between(-26, 26), y: e.y + Phaser.Math.Between(-20, 6), vx: Phaser.Math.FloatBetween(-8, 8), vy: -Phaser.Math.FloatBetween(16, 30), life: 900 + Math.random() * 500, sz0: 12, sz1: 40, col: e.state === 'quench' ? 0xbfe8ff : 0xd8c0b0, a0: 0.34, dep: 896 }); }
      if (e.state !== 'quench') this.fxPart({ tex: 'emb_dot', x: e.x + Phaser.Math.Between(-26, 26), y: e.y - 26 + Phaser.Math.Between(-16, 8), vx: Phaser.Math.FloatBetween(-12, 12), vy: -Phaser.Math.FloatBetween(10, 28), life: 800 + Math.random() * 700, sz0: e.p3 ? 7 : 5.5, sz1: 1, col: e.p3 ? (Math.random() < 0.5 ? 0xffffff : 0xffb347) : e.p2 ? 0xff9a3a : 0xff7a2a, a0: 0.8, fl: 1, dep: 896 });
    }
  };

  /* ---------- 6. HOOKS INTO THE EXISTING GAME ---------- */
  const prevBossAI = P.bossAI;
  P.bossAI = function (e, time, d, a, go, stop, vuln, spd) {
    if (e.type === 'ashenwarden') return this.wardenAI(e, time, d, a, go, stop, vuln, spd);
    return prevBossAI.call(this, e, time, d, a, go, stop, vuln, spd);
  };

  const prevCreate = P.create;
  P.create = function () {
    prevCreate.call(this);
    this.wdWarnG = this.add.graphics().setDepth(4.45);
    if (this.areaId === 'caves') {
      addWardenArena(this);
      setupWardenAnims(this);
      this.initWardenBoss(this.boss);
    } else {
      startWardenArtPrep(this); // begin preparing the Warden art only after the current area has loaded
    }
  };

  const prevUpdate = P.update;
  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    this.drawWardenWarn(time);
    if (!this.dead && !UI.open) stepWardenArtPrep(this); // a small batch per normal gameplay update
  };

  const prevEnemyAnim = P.updateEnemyAnim;
  P.updateEnemyAnim = function (e, time) {
    if (e && e.type === 'ashenwarden' && e.wdReady && !e.dying) return this.wardenAnim(e, time);
    return prevEnemyAnim.call(this, e, time);
  };

  const prevHitEnemy = P.hitEnemy;
  P.hitEnemy = function (e, a, dmg, time, big, el, o) {
    if (!e || e.type !== 'ashenwarden' || e.dying) return prevHitEnemy.call(this, e, a, dmg, time, big, el, o);
    if (!e.wdReady) this.initWardenBoss(e);
    if (e.state === 'phase') { if (time > (e.wdPhaseMsgAt || 0)) { e.wdPhaseMsgAt = time + 500; this.popup(e.x, e.y - 84, 'IMMOVABLE', '#ffd27a', 12); } return; }
    const open = !!e.coreOpen, quench = e.state === 'quench', prevState = e.state, prevUntil = e.until, prevCd = e.cd, prevAtk = e.atk, prevStun = e.stun || 0;
    const oo = Object.assign({}, o || {}); if (!open) oo.kb = (oo.kb || 0) * 0.25;
    const mul = open ? (el === 'water' ? (quench ? 1.35 : 1.25) : 1.1) : 1;
    prevHitEnemy.call(this, e, a, dmg * mul, time, big, el, oo);
    if (!e.active || e.dying) return;
    e.state = prevState; e.until = prevUntil; e.cd = prevCd; e.atk = prevAtk; e.coreOpen = open; e.stun = 0;
    e.wdHurtUntil = Math.max(e.wdHurtUntil || 0, time + (el === 'water' ? 120 : 70));
    if (prevState !== 'phase' && prevState !== 'quench') {
      if (el === 'water') {
        const add = (open ? 22 : 16) + (big ? 4 : 0); e.wdQuench = Math.min(100, (e.wdQuench || 0) + add); e.wdQuenchHoldUntil = time + 3200;
        if (time > (e.wdQuenchMsgAt || 0) && e.wdQuench < 100) { e.wdQuenchMsgAt = time + 450; this.popup(e.x + Phaser.Math.Between(-18, 18), e.y - 78, 'QUENCH ' + Math.round(e.wdQuench) + '%', '#9fe8ff', 11); }
        this.ringFx(e.x, e.y + 8, 0x8fe0ff, 28, false);
      }
      if (open) { if (time > (e.wdCoreMsgAt || 0)) { e.wdCoreMsgAt = time + 650; this.popup(e.x, e.y - 96, el === 'water' ? 'CORE FLOODED!' : 'CORE STRUCK!', '#fff0c0', 12); } this.ringFx(e.x, e.y + 8, el === 'water' ? 0x8fe0ff : 0xffb347, 34, false); }
    }
  };

  const prevKillEnemy = P.killEnemy;
  P.killEnemy = function (e) {
    if (!e || e.type !== 'ashenwarden' || e.dying) return prevKillEnemy.call(this, e);
    const mood = e.p3 ? 'm3' : e.p2 ? 'm2' : 'm1';
    prevKillEnemy.call(this, e);
    if (e.active && e.anims) { try { e.anims.stop(); e.anims.play('wd_' + mood + '_def', true); } catch (err) {} }
    if (e.wdCoreGlow && e.wdCoreGlow.active) { const gl = e.wdCoreGlow; this.tweens.add({ targets: gl, alpha: 0, duration: 300, onComplete: () => { if (gl.active) gl.destroy(); } }); }
    const deathMs = enemyAnimMs('ashenwarden', 'def');
    if (e.wdShadow && e.wdShadow.active) { const sh = e.wdShadow; this.tweens.add({ targets: sh, alpha: 0, scaleX: 0.6, duration: Math.max(220, deathMs - 240), delay: 160, onComplete: () => { if (sh.active) sh.destroy(); } }); }
    if (this.hazards) for (let i = this.hazards.length - 1; i >= 0; i--) if (this.hazards[i].wd) this.hazards.splice(i, 1);
    this.popup(e.x, e.y - 104, 'ASHEN WARDEN FELLED', '#ffe0a0', 18);
    this.cameras.main.flash(200, 255, 170, 90); this.cameras.main.shake(460, 0.01); Sfx.surge();
    const ex = e.x, ey = e.y;
    this.time.delayedCall(150, () => { if (!this.sys.isActive()) return; this.ringFx(ex, ey + 8, 0xffb347, 160, true); this.sparks(ex, ey, 0xffd27a, 28, 56); this.sparks(ex, ey, 0xffffff, 14, 42); this.wdBurst(ex, ey + 8, 1.6, 0xffb347); });
    this.time.delayedCall(420, () => { if (!this.sys.isActive()) return; this.ringFx(ex, ey + 8, 0xfff0c0, 110, false); });
    if (this.wdArena && this.wdArena.glows) this.wdArena.glows.forEach(g => this.tweens.add({ targets: g, alpha: 0.1, duration: 1600 }));
  };

  const prevDrawBossBar = P.drawBossBar;
  P.drawBossBar = function (u, B) {
    if (!B || B.type !== 'ashenwarden') return prevDrawBossBar.call(this, u, B);
    const L = this.L, x = L.bossX, y = L.bossY, w = L.bossW, r = clamp(B.hp / B.maxHp, 0, 1), p3 = !!B.p3, p2 = !!B.p2;
    const col = p3 ? 0xffc45a : p2 ? 0xff6a2a : 0xff8a3a, col2 = p3 ? 0xfff0c0 : p2 ? 0xffb070 : 0xffc27a, edge = p3 ? 0xfff0c0 : p2 ? 0xffb36a : 0xd8c09a;
    u.fillStyle(0x090a14, 0.92).fillRoundedRect(x - 3, y - 3, w + 6, 14, 6);
    u.fillStyle(0x1a0e0c, 1).fillRoundedRect(x, y, w, 8, 3.5);
    if (r > 0.02) { u.fillStyle(col, 1).fillRoundedRect(x, y, Math.max(3, w * r), 8, 3.5); u.fillStyle(col2, 0.55).fillRoundedRect(x + 1, y + 1, Math.max(0, w * r - 2), 3, 1.5); if (B.coreOpen) u.fillStyle(0xffffff, 0.2 + 0.2 * Math.sin(this.time.now / 90)).fillRoundedRect(x + 1, y + 1, Math.max(0, w * r - 2), 6, 2); }
    // phase thresholds at 66% and 33% and three phase pips
    u.lineStyle(1.5, 0xfff0c0, 0.55).lineBetween(x + w * 0.66, y, x + w * 0.66, y + 8).lineBetween(x + w * 0.33, y, x + w * 0.33, y + 8);
    for (let i = 0; i < 3; i++) { const px = x + w * (i + 0.5) / 3, py = y + 4, on = i === (p3 ? 2 : p2 ? 1 : 0); u.fillStyle(on ? 0xffffff : 0x2a2220, on ? 0.95 : 0.85).fillCircle(px, py, on ? 2.2 : 1.8); if (on) u.lineStyle(1, p3 ? 0xffd27a : 0x1a0e0c, 0.9).strokeCircle(px, py, 3.5); }
    // Quench gauge (blue) along the bottom of the bar
    const q = clamp((B.wdQuench || 0) / 100, 0, 1);
    if (q > 0) { const qc = B.wdQuench >= 100 ? (Math.floor(this.time.now / 110) % 2 ? 0xffffff : 0x8fe0ff) : 0x8fe0ff; u.fillStyle(qc, 0.95).fillRoundedRect(x, y + 6, Math.max(2, w * q), 2.4, 1); }
    // water-drop weakness marker left of the bar
    u.fillStyle(0x4aa8ff, 0.95).fillTriangle(x - 9, y + 5, x - 5, y - 1, x - 1, y + 5); u.fillStyle(0x8fe0ff, 0.9).fillCircle(x - 5, y + 5, 2.2);
    u.lineStyle(1.3, edge, 0.9).strokeRoundedRect(x - 3, y - 3, w + 6, 14, 6);
  };

  /* ---------- 7. RESET PROGRESS (inventory footer) ---------- */
  const prevOpenInv = P.openInv;
  P.openInv = function (tab, sel) {
    prevOpenInv.call(this, tab, sel);
    const foot = UI.el && UI.el.querySelector('.inv-foot'); if (!foot) return;
    const btn = document.createElement('button'); btn.type = 'button'; btn.className = 'inv-reset'; btn.textContent = 'Reset progress';
    btn.onclick = e => { e.stopPropagation(); this.confirmReset(); };
    foot.insertBefore(btn, foot.firstChild);
  };
  P.confirmReset = function () {
    UI.choose('Reset progress', 'This erases all saved progress: items, quests, gold, and defeated bosses. This cannot be undone.', [
      ['Reset everything', () => { try { localStorage.removeItem(Save.key); } catch (e) {} location.reload(); }],
      ['Cancel', () => this.openInv()]
    ]);
  };

  /* ---------- 8. INTROSPECTION HOOK (no gameplay effect) ---------- */
  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null;
        if (s && s.boss && sc && sc.boss && sc.boss.type === 'ashenwarden') { const b = sc.boss; s.boss.p3 = !!b.p3; s.boss.coreOpen = !!b.coreOpen; s.boss.atk = b.atk || null; s.boss.quench = Math.round(b.wdQuench || 0); s.boss.mood = b.p3 ? 'm3' : b.p2 ? 'm2' : 'm1'; s.boss.phase = b.p3 ? 3 : b.p2 ? 2 : 1; }
        return s;
      } });
    }
    flow.version = '1.5';
  }
})();
