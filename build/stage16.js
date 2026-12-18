/* =====================================================================================
   AETHERFALL - STAGE 16: REGIONAL WORLD POLISH
   Loaded after Stage 15. It adds village, exploration, shrine/puzzle and monster polish.
   It does not add maps or bosses. Existing quests, NPCs, enemies, saves and boss logic
   stay in place. New optional progress is stored in G.flags with an "s16_" prefix.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallStage16) return; window.__aetherfallStage16 = true;
  const P = Game.prototype, TAU = Math.PI * 2, ADD = Phaser.BlendModes.ADD;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const donut = (x, cx, cy, r, fill) => { x.fillStyle = fill; x.beginPath(); x.arc(cx, cy, r, 0, TAU); x.fill(); };
  const rgba = (r, g, b, a) => 'rgba(' + r + ',' + g + ',' + b + ',' + a + ')';

  /* =====================================================================================
     1. STAGE 16 ART (all canvas textures are cached and built once)
     ===================================================================================== */
  function mkTex(scene, key, w, h, draw) {
    const T = scene.textures; if (T.exists(key)) return;
    const c = T.createCanvas(key, w, h), x = c.getContext();
    x.imageSmoothingEnabled = true; x.lineJoin = 'round'; x.lineCap = 'round';
    draw(x, w, h); c.refresh();
  }

  /* ---------- 1a. Village cottages: same 96x78 footprint as the base houses ---------- */
  const HOUSE16 = [
    { wall: '#e8d8b7', wallShade: '#cdb68a', roof: '#a84f3e', roofDark: '#7b352b', roofHi: '#d78368', trim: '#5e3f2c', trimHi: '#946b48', door: '#70432b', doorHi: '#9a643e', shutter: '#7a3a30', flower: '#ffd36a' },
    { wall: '#d8c9a4', wallShade: '#bda980', roof: '#4e6873', roofDark: '#354b55', roofHi: '#83a6b0', trim: '#544233', trimHi: '#8a6e56', door: '#62402f', doorHi: '#8d6248', shutter: '#37525c', flower: '#ffb8d1' },
    { wall: '#e7c99e', wallShade: '#c8a97d', roof: '#5f7540', roofDark: '#40522c', roofHi: '#94b06e', trim: '#694832', trimHi: '#9c7350', door: '#7c4d31', doorHi: '#a8734a', shutter: '#566b36', flower: '#ffe08a' }
  ];
  function drawHouse16(x, p) {
    const R = (cx, cy, w, h, r, fill) => { x.fillStyle = fill; x.beginPath(); if (x.roundRect) x.roundRect(cx - w / 2, cy - h / 2, w, h, r); else x.rect(cx - w / 2, cy - h / 2, w, h); x.fill(); };
    // shadow + stone footing
    x.fillStyle = 'rgba(16,24,18,.30)'; x.beginPath(); x.ellipse(48, 70.5, 43, 5.5, 0, 0, TAU); x.fill();
    R(48, 63, 82, 18, 3, '#554332'); R(48, 62, 78, 15, 2, '#9a8767');
    for (let i = 0; i < 7; i++) { x.fillStyle = i % 2 ? '#84735d' : '#746552'; x.fillRect(10 + i * 10.6, 58 + (i % 2) * 3, 9.4, 3.6); }
    x.fillStyle = '#c6ae80'; x.fillRect(10, 56, 76, 2);
    // plaster wall + shading
    x.fillStyle = p.wall; x.fillRect(12, 25, 72, 40);
    x.fillStyle = p.wallShade; x.fillRect(12, 60, 72, 5);
    x.fillStyle = 'rgba(255,255,255,.12)'; x.fillRect(18, 30, 20, 1.8); x.fillRect(58, 54, 15, 1.6); x.fillRect(20, 53, 11, 1.4);
    // timber frame and braces
    x.fillStyle = p.trim; x.fillRect(12, 25, 72, 4); x.fillRect(12, 25, 4, 40); x.fillRect(80, 25, 4, 40); x.fillRect(44, 29, 3, 39); x.fillRect(66, 29, 3, 25);
    x.fillStyle = p.trimHi; x.fillRect(13, 26, 70, 1.2);
    x.strokeStyle = p.trim; x.lineWidth = 2.4; x.beginPath(); x.moveTo(16, 30); x.lineTo(27, 41); x.moveTo(80, 30); x.lineTo(71, 39); x.moveTo(16, 64); x.lineTo(25, 54); x.stroke();
    // deep roof with clipped shingle rows
    x.fillStyle = '#33241f'; x.beginPath(); x.moveTo(1, 30); x.lineTo(48, 2); x.lineTo(95, 30); x.closePath(); x.fill();
    x.fillStyle = p.roof; x.beginPath(); x.moveTo(5, 27); x.lineTo(48, 5); x.lineTo(91, 27); x.closePath(); x.fill();
    x.fillStyle = 'rgba(0,0,0,.14)'; x.beginPath(); x.moveTo(48, 5); x.lineTo(91, 27); x.lineTo(48, 27); x.closePath(); x.fill();
    x.save(); x.beginPath(); x.moveTo(5, 27); x.lineTo(48, 5); x.lineTo(91, 27); x.closePath(); x.clip();
    x.strokeStyle = 'rgba(0,0,0,.26)'; x.lineWidth = 0.9;
    for (let row = 0; row < 4; row++) {
      const yy = 10.5 + row * 4.3, hw = 43 * (yy - 5) / 22;
      x.beginPath(); x.moveTo(48 - hw - 2, yy); x.lineTo(48 + hw + 2, yy); x.stroke();
      for (let sx = 48 - hw + (row % 2 ? 3 : 0); sx < 48 + hw; sx += 6) { x.beginPath(); x.moveTo(sx, yy); x.lineTo(sx, yy + 4); x.stroke(); }
    }
    x.strokeStyle = 'rgba(255,255,255,.14)'; x.lineWidth = 1.1; x.beginPath(); x.moveTo(9, 25); x.lineTo(47, 7); x.stroke();
    x.restore();
    x.strokeStyle = p.roofHi; x.lineWidth = 1.6; x.beginPath(); x.moveTo(48, 5); x.lineTo(91, 27); x.stroke();
    x.strokeStyle = '#3e2a23'; x.lineWidth = 2.2; x.beginPath(); x.moveTo(1, 30); x.lineTo(48, 2); x.lineTo(95, 30); x.stroke();
    x.fillStyle = p.roofDark; x.fillRect(3, 27, 90, 3.2);
    // chimney with stone courses and cap
    x.fillStyle = '#5e3d32'; x.fillRect(67, 3, 11, 21); x.fillStyle = '#8a5a45'; x.fillRect(68, 4, 3, 18); x.fillStyle = 'rgba(0,0,0,.22)'; x.fillRect(75, 4, 3, 18);
    x.fillStyle = '#3a2a25'; x.fillRect(65, 2, 15, 3); x.fillStyle = '#c58a69'; x.fillRect(67, 6, 1.5, 1.5); x.fillRect(73, 11, 1.5, 1.5); x.fillRect(69, 16, 1.5, 1.5);
    // windows: shutters, panes, sill and flower box
    const windowAt = (wx, wy) => {
      x.fillStyle = p.shutter; x.fillRect(wx - 5, wy, 4, 13); x.fillRect(wx + 13, wy, 4, 13);
      x.fillStyle = 'rgba(0,0,0,.25)'; x.fillRect(wx - 5, wy + 10, 4, 1.2); x.fillRect(wx + 13, wy + 10, 4, 1.2);
      x.fillStyle = p.trim; x.fillRect(wx - 2, wy - 2, 16, 16);
      const gr = x.createLinearGradient(wx, wy, wx + 12, wy + 12); gr.addColorStop(0, '#fff3c2'); gr.addColorStop(0.55, '#f2c66f'); gr.addColorStop(1, '#c98f4f');
      x.fillStyle = gr; x.fillRect(wx, wy, 12, 12);
      x.fillStyle = 'rgba(170,220,230,.5)'; x.fillRect(wx + 1, wy + 1, 4, 5);
      x.fillStyle = p.trim; x.fillRect(wx + 5.2, wy, 1.6, 12); x.fillRect(wx, wy + 5.2, 12, 1.6);
      x.fillStyle = p.trimHi; x.fillRect(wx - 3, wy + 12, 18, 2.2);
      x.fillStyle = '#5a3b2b'; x.fillRect(wx - 4, wy + 17, 20, 4);
      x.fillStyle = '#3f8a4f'; x.beginPath(); x.arc(wx - 1, wy + 16, 2.2, 0, TAU); x.arc(wx + 5, wy + 15.5, 2.4, 0, TAU); x.arc(wx + 11, wy + 16, 2.2, 0, TAU); x.arc(wx + 15, wy + 16.5, 1.8, 0, TAU); x.fill();
      x.fillStyle = p.flower; x.beginPath(); x.arc(wx - 2, wy + 14.5, 1.2, 0, TAU); x.arc(wx + 4, wy + 14, 1.3, 0, TAU); x.arc(wx + 10, wy + 14.4, 1.2, 0, TAU); x.fill();
    };
    windowAt(20, 45); windowAt(64, 45);
    // little porch canopy over a recessed plank door
    x.fillStyle = p.roofDark; x.beginPath(); x.moveTo(34, 43); x.lineTo(48, 33); x.lineTo(62, 43); x.closePath(); x.fill();
    x.fillStyle = p.roof; x.beginPath(); x.moveTo(36, 42); x.lineTo(48, 35); x.lineTo(60, 42); x.closePath(); x.fill();
    x.strokeStyle = p.roofHi; x.lineWidth = 1.1; x.beginPath(); x.moveTo(48, 35); x.lineTo(60, 42); x.stroke();
    x.fillStyle = p.trim; x.fillRect(34, 41, 2.5, 8); x.fillRect(59.5, 41, 2.5, 8);
    x.fillStyle = '#3c2b23'; x.fillRect(40, 42, 16, 27);
    x.fillStyle = p.door; x.fillRect(42, 44, 12, 25); x.fillStyle = p.doorHi; x.fillRect(43, 45, 2, 23);
    x.fillStyle = 'rgba(0,0,0,.20)'; x.fillRect(47, 44, 1, 25); x.fillRect(51, 44, 1.2, 25);
    x.fillStyle = '#2f2520'; x.fillRect(42, 49, 12, 1.6); x.fillRect(42, 60, 12, 1.6);
    x.fillStyle = '#e8c274'; x.beginPath(); x.arc(52, 56, 1.5, 0, TAU); x.fill();
    x.fillStyle = '#ffe8ad'; x.beginPath(); x.arc(51.6, 55.6, 0.6, 0, TAU); x.fill();
    x.fillStyle = p.trim; x.fillRect(38, 40, 20, 3);
    x.fillStyle = '#bfa77d'; x.fillRect(36, 68, 24, 3.2); x.fillStyle = '#e1cba0'; x.fillRect(37, 68, 22, 1.1);
    x.fillStyle = '#5a4735'; x.fillRect(34, 71, 28, 2);
    // wall lantern, house plaque and ivy
    x.fillStyle = '#4b3528'; x.fillRect(58, 45, 4, 2); x.fillStyle = '#ffd77b'; x.fillRect(59, 47, 3, 5); x.fillStyle = '#fff3c4'; x.fillRect(60, 48, 1.3, 2.5);
    x.strokeStyle = '#4b3528'; x.lineWidth = 0.8; x.strokeRect(59, 47, 3, 5);
    R(23, 64, 7, 5, 1, p.trim); x.fillStyle = '#f1d18a'; x.fillRect(21, 63, 4, 1); x.fillRect(21, 65, 4, 1);
    x.strokeStyle = '#356d43'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(13, 64); x.quadraticCurveTo(17, 52, 14, 40); x.stroke();
    x.fillStyle = '#4b8a52'; [[15, 60], [14, 55], [16, 50], [14, 45], [16, 41]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 2.2, 1.3, 0.5, 0, TAU); x.fill(); });
  }

  /* ---------- 1b. Path tiles, shrine, seal rune and gate pieces ---------- */
  function drawPathTiles(scene) {
    mkTex(scene, 's16_path_v', 32, 32, (x) => { // warm village cobbles
      x.fillStyle = '#a99772'; x.fillRect(0, 0, 32, 32);
      const cols = ['#c2b08a', '#b7a37d', '#cbb993', '#ab9872'];
      for (let r = 0; r < 4; r++) for (let c = -1; c < 4; c++) {
        const px = c * 10 + (r % 2 ? 5 : 0) + 3, py = 4 + r * 8;
        x.fillStyle = cols[(r * 3 + c + 8) % 4]; x.beginPath(); x.ellipse(px, py, 4.4, 3.1, 0, 0, TAU); x.fill();
        x.fillStyle = 'rgba(255,255,255,.16)'; x.beginPath(); x.ellipse(px - 1, py - 0.9, 2.2, 1.1, 0, 0, TAU); x.fill();
      }
      x.fillStyle = 'rgba(80,64,45,.28)'; [[6, 13], [25, 21], [15, 5], [9, 29]].forEach(([px, py]) => x.fillRect(px, py, 2, 1.2));
    });
    mkTex(scene, 's16_path_f', 32, 32, (x) => { // forest dirt with leaves
      x.fillStyle = '#6c573a'; x.fillRect(0, 0, 32, 32);
      x.fillStyle = '#7c6544'; x.beginPath(); x.ellipse(8, 8, 9, 5, -0.3, 0, TAU); x.ellipse(25, 24, 10, 6, 0.25, 0, TAU); x.fill();
      x.fillStyle = '#5a4830'; x.beginPath(); x.ellipse(24, 6, 8, 4, 0.2, 0, TAU); x.ellipse(7, 25, 7, 4, -0.2, 0, TAU); x.fill();
      x.fillStyle = '#8a6d45'; [[5, 14], [16, 11], [27, 17], [13, 26]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 2.4, 1.4, 0.5, 0, TAU); x.fill(); });
      x.fillStyle = '#86a84a'; [[22, 13], [4, 22], [18, 29]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 2.2, 1.1, -0.4, 0, TAU); x.fill(); });
      x.fillStyle = '#c18a45'; [[11, 4], [29, 28]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 2, 1, 0.3, 0, TAU); x.fill(); });
    });
    mkTex(scene, 's16_path_r', 32, 32, (x) => { // drowned blue-grey flagstones
      x.fillStyle = '#526670'; x.fillRect(0, 0, 32, 32);
      x.fillStyle = '#667c86'; x.fillRect(1, 1, 14, 9); x.fillRect(17, 1, 14, 9); x.fillRect(1, 12, 9, 8); x.fillRect(12, 12, 19, 8); x.fillRect(1, 22, 18, 9); x.fillRect(21, 22, 10, 9);
      x.fillStyle = 'rgba(255,255,255,.12)'; x.fillRect(2, 2, 12, 1.5); x.fillRect(18, 2, 12, 1.5); x.fillRect(13, 13, 17, 1.4); x.fillRect(2, 23, 16, 1.4);
      x.strokeStyle = 'rgba(25,40,48,.65)'; x.lineWidth = 1; x.strokeRect(1, 1, 14, 9); x.strokeRect(17, 1, 14, 9); x.strokeRect(1, 12, 9, 8); x.strokeRect(12, 12, 19,8); x.strokeRect(1, 22, 18, 9); x.strokeRect(21, 22, 10, 9);
      x.fillStyle = '#5c9179'; [[4, 10], [29, 12], [18, 21], [8, 31]].forEach(([px, py]) => x.fillRect(px, py, 2.4, 1.6));
    });
    mkTex(scene, 's16_path_c', 32, 32, (x) => { // cave ash gravel with embers
      x.fillStyle = '#3b3333'; x.fillRect(0, 0, 32, 32);
      x.fillStyle = '#473d3c'; x.beginPath(); x.ellipse(9, 9, 8, 5, 0.2, 0, TAU); x.ellipse(24, 23, 9, 5, -0.2, 0, TAU); x.fill();
      x.fillStyle = '#2c2729'; x.beginPath(); x.ellipse(23, 7, 7, 4, -0.3, 0, TAU); x.ellipse(8, 26, 7, 4, 0.3, 0, TAU); x.fill();
      x.fillStyle = '#5e504c'; [[5, 15], [15, 11], [28, 17], [14, 28], [22, 30]].forEach(([px, py]) => x.fillRect(px, py, 2.2, 1.4));
      x.fillStyle = '#c96a3a'; [[18, 5], [4, 22]].forEach(([px, py]) => x.fillRect(px, py, 1.8, 1.8));
      x.fillStyle = '#ffb066'; [[18.5, 5.5], [4.5, 22.5]].forEach(([px, py]) => x.fillRect(px, py, 0.9, 0.9));
    });
    mkTex(scene, 's16_path_y', 32, 32, (x) => { // packed training-yard sand
      x.fillStyle = '#ab9262'; x.fillRect(0, 0, 32, 32);
      x.fillStyle = '#bda572'; x.beginPath(); x.ellipse(8, 9, 9, 5, -0.2, 0, TAU); x.ellipse(25, 23, 9, 5, 0.2, 0, TAU); x.fill();
      x.fillStyle = '#967e52'; x.beginPath(); x.ellipse(24, 7, 8, 4, 0.3, 0, TAU); x.ellipse(7, 26, 8, 4, -0.3, 0, TAU); x.fill();
      x.fillStyle = 'rgba(255,255,255,.10)'; x.fillRect(3, 15, 12, 1.4); x.fillRect(18, 18, 9, 1.2);
      x.fillStyle = '#7c6b48'; [[13, 26], [27, 12], [6, 6]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 2.2, 1.4, 0, 0, TAU); x.fill(); });
    });
  }

  function drawShrineArt(scene) {
    mkTex(scene, 's16_shrine', 48, 64, (x) => {
      x.fillStyle = 'rgba(10,20,24,.32)'; x.beginPath(); x.ellipse(24, 58, 20, 5, 0, 0, TAU); x.fill();
      // stepped plinth
      x.fillStyle = '#52616a'; x.fillRect(10, 54, 28, 7); x.fillStyle = '#7d939d'; x.fillRect(12, 53, 24, 3); x.fillStyle = '#a9c0c7'; x.fillRect(13, 53, 22, 1);
      x.fillStyle = '#3d4a52'; x.fillRect(17, 22, 14, 32); x.fillStyle = '#5f747e'; x.fillRect(19, 23, 5, 30); x.fillStyle = '#8ea7b1'; x.fillRect(20, 24, 1.5, 28);
      x.fillStyle = '#3a464e'; x.fillRect(18, 36, 3, 1.2); x.fillRect(18, 44, 3, 1.2);
      // capital and side prongs
      x.fillStyle = '#40505a'; x.fillRect(13, 17, 22, 6); x.fillStyle = '#7b939e'; x.fillRect(14, 17, 20, 2); x.fillStyle = '#2f3c45'; x.fillRect(12, 22, 24, 2);
      x.fillStyle = '#556873'; x.fillRect(11, 27, 3, 7); x.fillRect(34, 27, 3, 7);
      // glowing crown crystal and halo
      const gr = x.createRadialGradient(24, 10, 0, 24, 10, 15); gr.addColorStop(0, 'rgba(220,250,255,.95)'); gr.addColorStop(0.35, 'rgba(127,232,255,.55)'); gr.addColorStop(1, 'rgba(127,232,255,0)');
      x.fillStyle = gr; x.beginPath(); x.arc(24, 10, 15, 0, TAU); x.fill();
      x.fillStyle = '#bff6ff'; x.beginPath(); x.moveTo(24, 1); x.lineTo(29, 10); x.lineTo(24, 19); x.lineTo(19, 10); x.closePath(); x.fill();
      x.fillStyle = '#ffffff'; x.beginPath(); x.moveTo(24, 4); x.lineTo(26.5, 10); x.lineTo(24, 14); x.lineTo(21.8, 10); x.closePath(); x.fill();
      x.strokeStyle = 'rgba(127,232,255,.9)'; x.lineWidth = 1.2; x.beginPath(); x.ellipse(24, 10, 8, 3, -0.35, 0, TAU); x.stroke();
      // carved runes on the shaft
      x.strokeStyle = 'rgba(127,232,255,.85)'; x.lineWidth = 1.3; x.beginPath(); x.moveTo(24, 27); x.lineTo(27, 31); x.lineTo(24, 35); x.lineTo(21, 31); x.closePath(); x.stroke(); x.beginPath(); x.moveTo(24, 39); x.lineTo(24, 49); x.moveTo(21, 43); x.lineTo(27, 43); x.stroke();
      x.fillStyle = '#9fe8ff'; x.fillRect(22, 29, 1.5, 1.5); x.fillRect(25, 32, 1.5, 1.5); x.fillRect(22, 41, 1.5, 1.5);
    });
    mkTex(scene, 's16_dais', 72, 30, (x) => {
      x.fillStyle = 'rgba(8,16,20,.34)'; x.beginPath(); x.ellipse(36, 17, 34, 11, 0, 0, TAU); x.fill();
      x.fillStyle = '#46545d'; x.beginPath(); x.ellipse(36, 16, 32, 9.5, 0, 0, TAU); x.fill();
      x.fillStyle = '#6c828c'; x.beginPath(); x.ellipse(36, 14, 29, 8, 0, 0, TAU); x.fill();
      x.fillStyle = '#8fa9b2'; x.beginPath(); x.ellipse(36, 13, 25, 6, 0, 0, TAU); x.fill();
      x.fillStyle = '#556a74'; x.beginPath(); x.ellipse(36, 14, 18, 4, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(160,240,255,.55)'; x.lineWidth = 1.2; x.beginPath(); x.ellipse(36, 14, 24, 6, 0, 0, TAU); x.stroke();
      for (let i = 0; i < 8; i++) { const a = i * TAU / 8; x.fillStyle = i % 2 ? '#a9d6e0' : '#6d8b95'; x.beginPath(); x.ellipse(36 + Math.cos(a) * 27, 14 + Math.sin(a) * 7, 2.2, 1.2, a, 0, TAU); x.fill(); }
    });
    mkTex(scene, 's16_rune_ring', 90, 50, (x) => {
      x.strokeStyle = 'rgba(255,255,255,.75)'; x.lineWidth = 1.4; x.beginPath(); x.ellipse(45, 25, 40, 19, 0, 0, TAU); x.stroke();
      x.strokeStyle = 'rgba(255,255,255,.45)'; x.lineWidth = 1; x.beginPath(); x.ellipse(45, 25, 31, 14, 0, 0, TAU); x.stroke();
      for (let i = 0; i < 10; i++) { const a = i * TAU / 10 + 0.25, px = 45 + Math.cos(a) * 40, py = 25 + Math.sin(a) * 19; x.save(); x.translate(px, py); x.rotate(a); x.fillStyle = 'rgba(255,255,255,.85)'; x.beginPath(); x.moveTo(0, -3); x.lineTo(2.6, 0); x.lineTo(0, 3); x.lineTo(-2.6, 0); x.closePath(); x.fill(); x.restore(); }
    });
    mkTex(scene, 's16_rune', 20, 20, (x) => {
      x.strokeStyle = 'rgba(255,255,255,.95)'; x.lineWidth = 2; x.beginPath(); x.moveTo(10, 1.5); x.lineTo(18, 10); x.lineTo(10, 18.5); x.lineTo(2, 10); x.closePath(); x.stroke();
      x.fillStyle = 'rgba(255,255,255,.92)'; x.beginPath(); x.arc(10, 10, 2.5, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(255,255,255,.55)'; x.lineWidth = 1; x.beginPath(); x.moveTo(10, 4.5); x.lineTo(10, 7); x.moveTo(10, 13); x.lineTo(10, 15.5); x.moveTo(4.5, 10); x.lineTo(7, 10); x.moveTo(13, 10); x.lineTo(15.5, 10); x.stroke();
    });
    mkTex(scene, 's16_glint', 22, 22, (x) => {
      const gr = x.createRadialGradient(11, 11, 0, 11, 11, 11); gr.addColorStop(0, 'rgba(255,240,180,.85)'); gr.addColorStop(0.45, 'rgba(255,212,110,.35)'); gr.addColorStop(1, 'rgba(255,212,110,0)');
      x.fillStyle = gr; x.fillRect(0, 0, 22, 22);
      x.fillStyle = '#fff6d0'; x.beginPath(); x.moveTo(11, 2); x.lineTo(13.2, 8.8); x.lineTo(20, 11); x.lineTo(13.2, 13.2); x.lineTo(11, 20); x.lineTo(8.8, 13.2); x.lineTo(2, 11); x.lineTo(8.8, 8.8); x.closePath(); x.fill();
    });
  }

  function drawPropArt(scene) {
    mkTex(scene, 's16_gatepost', 16, 42, (x) => {
      x.fillStyle = 'rgba(8,12,14,.32)'; x.beginPath(); x.ellipse(8, 39, 7, 2.4, 0, 0, TAU); x.fill();
      x.fillStyle = '#34353f'; x.fillRect(3, 36, 10, 4); x.fillStyle = '#555c69'; x.fillRect(5, 15, 6, 22); x.fillStyle = '#858f9f'; x.fillRect(5.5, 16, 1.4, 20);
      x.fillStyle = '#2c2d36'; x.fillRect(4, 12, 8, 3); x.fillStyle = '#6c7484'; x.fillRect(5, 12.5, 6, 1);
      x.fillStyle = 'rgba(255,202,104,.35)'; x.beginPath(); x.arc(8, 7.5, 5.4, 0, TAU); x.fill();
      x.fillStyle = '#2b2c35'; x.fillRect(5.5, 3, 5, 9); x.fillStyle = '#ffd77b'; x.fillRect(6.5, 4.2, 3, 6.6); x.fillStyle = '#fff6d4'; x.fillRect(7.4, 5.2, 1.3, 4);
      x.strokeStyle = '#3b3d49'; x.lineWidth = 1; x.strokeRect(5.5, 3, 5, 9); x.beginPath(); x.moveTo(8, 3); x.lineTo(8, 12); x.stroke();
      x.fillStyle = '#3b3d49'; x.beginPath(); x.moveTo(4.5, 3); x.lineTo(8, 0.5); x.lineTo(11.5, 3); x.closePath(); x.fill();
    });
    mkTex(scene, 's16_threshold', 64, 20, (x) => {
      x.fillStyle = 'rgba(20,18,18,.25)'; x.beginPath(); x.ellipse(32, 12, 30, 7, 0, 0, TAU); x.fill();
      x.fillStyle = '#7b7a76'; x.beginPath(); x.ellipse(32, 10, 29, 7.5, 0, 0, TAU); x.fill();
      x.fillStyle = '#a29f95'; x.beginPath(); x.ellipse(32, 8.6, 26, 6, 0, 0, TAU); x.fill();
      x.fillStyle = '#c3beaf'; x.beginPath(); x.ellipse(30, 7.5, 17, 2.6, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(70,66,58,.55)'; x.lineWidth = 1; x.beginPath(); x.moveTo(15, 8); x.lineTo(22, 11); x.lineTo(29, 9.5); x.moveTo(38, 6.5); x.lineTo(45, 9); x.lineTo(51, 7.5); x.stroke();
    });
    mkTex(scene, 's16_planter', 30, 20, (x) => {
      x.fillStyle = 'rgba(12,22,16,.28)'; x.beginPath(); x.ellipse(15, 17, 13, 2.8, 0, 0, TAU); x.fill();
      x.fillStyle = '#5a3b29'; x.fillRect(2, 10, 26, 8); x.fillStyle = '#8a5c3d'; x.fillRect(2, 10, 26, 2.2); x.fillStyle = '#3d2c21'; x.fillRect(4, 13, 22, 0.9);
      x.fillStyle = '#3b3327'; x.fillRect(4, 9, 22, 2);
      x.fillStyle = '#3f8a4f'; [[6, 8], [11, 7], [16, 8], [21, 7], [25, 8]].forEach(([px, py], i) => { x.beginPath(); x.arc(px, py, 2.6, 0, TAU); x.fill(); x.fillStyle = i % 2 ? '#5dae62' : '#3f8a4f'; });
      x.fillStyle = '#ffd36a'; [[7, 5.5], [14, 4.8], [21, 5.4]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 1.7, 0, TAU); x.fill(); });
      x.fillStyle = '#ff9ab8'; [[10, 5], [18, 5.8], [25, 5.6]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 1.4, 0, TAU); x.fill(); });
    });
    mkTex(scene, 's16_bench', 36, 22, (x) => {
      x.fillStyle = 'rgba(12,22,16,.28)'; x.beginPath(); x.ellipse(18, 19, 16, 2.8, 0, 0, TAU); x.fill();
      x.fillStyle = '#4c3425'; x.fillRect(4, 14, 3, 6); x.fillRect(29, 14, 3, 6);
      x.fillStyle = '#6b4a32'; x.fillRect(3, 15, 30, 2.6); x.fillStyle = '#8b6342'; x.fillRect(2, 8, 32, 6); x.fillStyle = '#b38457'; x.fillRect(3, 8.4, 30, 1.4);
      x.fillStyle = '#4c3425'; x.fillRect(8, 10, 2, 3); x.fillRect(17, 10, 2, 3); x.fillRect(26, 10, 2, 3);
    });
    mkTex(scene, 's16_fence', 64, 22, (x) => {
      x.fillStyle = 'rgba(12,20,14,.22)'; x.fillRect(2, 18, 60, 3);
      x.fillStyle = '#7d593a'; x.fillRect(0, 8, 64, 3); x.fillRect(0, 14, 64, 2.6);
      [5, 27, 49].forEach(px => { x.fillStyle = '#a2744b'; x.fillRect(px, 3, 4.5, 16); x.fillStyle = '#d0a16c'; x.fillRect(px, 3, 1.3, 16); x.fillStyle = '#6b4a30'; x.fillRect(px, 12, 4.5, 1); });
    });
    // forest landmarks and flora
    mkTex(scene, 's16_waystone', 40, 58, (x) => {
      x.fillStyle = 'rgba(12,20,16,.32)'; x.beginPath(); x.ellipse(20, 54, 17, 4, 0, 0, TAU); x.fill();
      x.fillStyle = '#4f5a54'; x.beginPath(); x.moveTo(10, 53); x.lineTo(8, 28); x.lineTo(14, 13); x.lineTo(21, 9); x.lineTo(29, 16); x.lineTo(32, 34); x.lineTo(30, 53); x.closePath(); x.fill();
      x.fillStyle = '#6f7d74'; x.beginPath(); x.moveTo(13, 51); x.lineTo(12, 29); x.lineTo(17, 16); x.lineTo(21, 13); x.lineTo(27, 19); x.lineTo(29, 35); x.lineTo(27, 51); x.closePath(); x.fill();
      x.fillStyle = '#8e9d90'; x.beginPath(); x.moveTo(15, 44); x.lineTo(15, 29); x.lineTo(19, 19); x.lineTo(18, 35); x.lineTo(18, 44); x.closePath(); x.fill();
      x.fillStyle = '#4f8a56'; [[11, 35, 4, 2.5], [12, 45, 4.5, 2.5], [27, 42, 4, 2.2], [24, 17, 3.5, 2], [16, 20, 3.5, 2]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.3, 0, TAU); x.fill(); });
      x.strokeStyle = 'rgba(255,196,106,.85)'; x.lineWidth = 1.6; x.beginPath(); x.arc(20, 30, 5, 0, 4.6); x.stroke(); x.beginPath(); x.moveTo(20, 30); x.lineTo(23, 34); x.stroke();
      x.fillStyle = '#ffe2a4'; x.beginPath(); x.arc(20, 30, 1.4, 0, TAU); x.fill();
      x.fillStyle = '#3d4a44'; [[6, 52, 5], [32, 52, 5], [24, 55, 4]].forEach(([px, py, r]) => { x.beginPath(); x.ellipse(px, py, r, 2.8, 0, 0, TAU); x.fill(); });
    });
    mkTex(scene, 's16_menhir', 58, 84, (x) => {
      x.fillStyle = 'rgba(10,20,14,.34)'; x.beginPath(); x.ellipse(29, 78, 24, 6, 0, 0, TAU); x.fill();
      // base stones
      x.fillStyle = '#414e48'; [[10, 77, 9, 4], [49, 76, 10, 4], [26, 80, 12, 4]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0, 0, TAU); x.fill(); });
      x.fillStyle = '#35453f'; x.beginPath(); x.moveTo(14, 76); x.lineTo(12, 42); x.lineTo(19, 18); x.lineTo(29, 7); x.lineTo(40, 16); x.lineTo(46, 40); x.lineTo(45, 76); x.closePath(); x.fill();
      x.fillStyle = '#52665d'; x.beginPath(); x.moveTo(18, 74); x.lineTo(17, 43); x.lineTo(22, 22); x.lineTo(29, 12); x.lineTo(37, 20); x.lineTo(41, 42); x.lineTo(40, 74); x.closePath(); x.fill();
      x.fillStyle = '#778d81'; x.beginPath(); x.moveTo(21, 68); x.lineTo(21, 44); x.lineTo(25, 25); x.lineTo(25, 45); x.lineTo(24, 68); x.closePath(); x.fill();
      // moss and vines
      x.fillStyle = '#3f7a4a'; [[17, 44, 6, 4], [20, 60, 7, 4], [40, 50, 6, 4], [37, 68, 7, 4.5], [26, 17, 6, 3.5], [34, 22, 5, 3]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.3, 0, TAU); x.fill(); });
      x.fillStyle = '#68a85f'; [[19, 42, 3, 2], [22, 58, 3.5, 2], [38, 48, 3, 2], [35, 65, 3, 2], [26, 15, 2.5, 1.5]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.2, 0, TAU); x.fill(); });
      x.strokeStyle = '#2f6a42'; x.lineWidth = 1.6; x.beginPath(); x.moveTo(19, 76); x.quadraticCurveTo(14, 55, 22, 34); x.quadraticCurveTo(27, 20, 37, 15); x.stroke();
      x.fillStyle = '#6fb46b'; [[16, 63], [16.5, 55], [19, 46], [22.5, 36], [27, 26], [33, 18]].forEach(([px, py]) => { x.beginPath(); x.ellipse(px, py, 2.8, 1.6, 0.6, 0, TAU); x.fill(); });
      // glowing spiral rune
      const gr = x.createRadialGradient(30, 44, 0, 30, 44, 15); gr.addColorStop(0, 'rgba(160,255,190,.5)'); gr.addColorStop(1, 'rgba(160,255,190,0)'); x.fillStyle = gr; x.beginPath(); x.arc(30, 44, 15, 0, TAU); x.fill();
      x.strokeStyle = '#b8ffd0'; x.lineWidth = 2; x.beginPath(); for (let i = 0; i <= 50; i++) { const a = i / 50 * TAU * 1.7, r = 1 + i / 50 * 8.5; const px = 30 + Math.cos(a) * r, py = 44 + Math.sin(a) * r; if (i) x.lineTo(px, py); else x.moveTo(px, py); } x.stroke();
      x.fillStyle = '#e6ffee'; x.beginPath(); x.arc(30, 44, 1.6, 0, TAU); x.fill();
      // tiny mushrooms at base
      x.fillStyle = '#9fe0d0'; [[11, 70], [48, 68], [40, 75]].forEach(([px, py]) => { x.fillRect(px - 0.6, py, 1.2, 4); x.beginPath(); x.arc(px, py, 2.6, Math.PI, 0); x.fill(); });
    });
    mkTex(scene, 's16_fallenlog', 84, 34, (x) => {
      x.fillStyle = 'rgba(10,20,14,.3)'; x.beginPath(); x.ellipse(42, 28, 38, 5, 0, 0, TAU); x.fill();
      x.fillStyle = '#4a3626'; x.beginPath(); x.ellipse(42, 19, 38, 11, 0, 0, TAU); x.fill();
      x.fillStyle = '#6e5038'; x.beginPath(); x.ellipse(42, 16, 37, 9, 0, 0, TAU); x.fill();
      x.fillStyle = '#8d6a4a'; x.beginPath(); x.ellipse(40, 13, 30, 4.5, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(45,30,20,.6)'; x.lineWidth = 1.3; x.beginPath(); x.moveTo(18, 14); x.lineTo(29, 17); x.lineTo(20, 21); x.moveTo(38, 11); x.lineTo(51, 15); x.moveTo(56, 19); x.lineTo(67, 15); x.stroke();
      x.fillStyle = '#3a2b20'; x.beginPath(); x.ellipse(78, 17, 6, 9, 0, 0, TAU); x.fill();
      x.fillStyle = '#a88360'; x.beginPath(); x.ellipse(78, 17, 4, 6.5, 0, 0, TAU); x.fill();
      x.strokeStyle = '#6f523a'; x.lineWidth = 1; x.beginPath(); x.arc(78, 17, 2.8, 0, TAU); x.stroke();
      x.fillStyle = '#4a8b50'; [[22, 8, 6, 2.6], [46, 8, 7, 2.4], [61, 12, 5, 2]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0, 0, TAU); x.fill(); });
      x.fillStyle = '#8fd06a'; [[24, 7, 3, 1.4], [48, 7.5, 3.5, 1.3]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0, 0, TAU); x.fill(); });
      x.fillStyle = '#9fe0d0'; [[13, 13], [68, 24]].forEach(([px, py]) => { x.fillRect(px - 0.5, py, 1.2, 3.5); x.beginPath(); x.arc(px, py, 2.2, Math.PI, 0); x.fill(); });
    });
    mkTex(scene, 's16_glowshroom', 32, 24, (x) => {
      x.fillStyle = 'rgba(10,24,18,.25)'; x.beginPath(); x.ellipse(16, 21, 13, 3, 0, 0, TAU); x.fill();
      [[8, 13, 5.5, 5], [17, 9, 6.5, 6], [25, 14, 4.8, 4.4]].forEach(([px, py, r, h], i) => {
        const gr = x.createRadialGradient(px, py, 0, px, py, r * 2); gr.addColorStop(0, 'rgba(140,255,220,.38)'); gr.addColorStop(1, 'rgba(140,255,220,0)'); x.fillStyle = gr; x.beginPath(); x.arc(px, py, r * 2, 0, TAU); x.fill();
        x.fillStyle = '#d8efe2'; x.fillRect(px - 1, py, 2, 9);
        x.fillStyle = i === 1 ? '#7fe8d0' : '#63cfd6'; x.beginPath(); x.arc(px, py, r, Math.PI, 0); x.closePath(); x.fill();
        x.fillStyle = 'rgba(255,255,255,.75)'; x.beginPath(); x.arc(px - r * 0.3, py - r * 0.4, 1.2, 0, TAU); x.fill();
      });
    });
    mkTex(scene, 's16_mosslamp', 20, 46, (x) => {
      x.fillStyle = 'rgba(8,16,14,.3)'; x.beginPath(); x.ellipse(10, 42, 8, 2.5, 0, 0, TAU); x.fill();
      x.fillStyle = '#3f4a44'; x.fillRect(4, 38, 12, 4); x.fillStyle = '#5c4b37'; x.fillRect(8, 14, 4, 25); x.fillStyle = '#8a7050'; x.fillRect(9, 15, 1.2, 22);
      x.strokeStyle = '#45564c'; x.lineWidth = 2; x.beginPath(); x.moveTo(10, 16); x.quadraticCurveTo(17, 12, 16, 20); x.stroke();
      x.fillStyle = 'rgba(140,255,220,.35)'; x.beginPath(); x.arc(15.5, 24, 7, 0, TAU); x.fill();
      x.fillStyle = '#33423b'; x.fillRect(13, 19, 5, 10); x.fillStyle = '#9ff2d8'; x.fillRect(14, 20.4, 3, 7.2); x.fillStyle = '#e6fff4'; x.fillRect(14.8, 21.4, 1.3, 4);
      x.strokeStyle = '#3f5249'; x.lineWidth = 1; x.strokeRect(13, 19, 5, 10); x.beginPath(); x.moveTo(15.5, 14); x.lineTo(15.5, 19); x.stroke();
      x.fillStyle = '#4f8a56'; [[8, 30, 3, 2], [9, 25, 2.5, 1.8]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.4, 0, TAU); x.fill(); });
    });
    // ruins landmarks
    mkTex(scene, 's16_ruinspire', 52, 114, (x) => {
      x.fillStyle = 'rgba(6,16,22,.34)'; x.beginPath(); x.ellipse(26, 108, 22, 5.5, 0, 0, TAU); x.fill();
      x.fillStyle = '#3e5059'; x.fillRect(9, 99, 34, 9); x.fillStyle = '#607783'; x.fillRect(11, 97, 30, 4); x.fillStyle = '#8fa9b4'; x.fillRect(12, 97, 28, 1.4);
      x.fillStyle = '#394b55'; x.beginPath(); x.moveTo(15, 98); x.lineTo(17, 28); x.lineTo(22, 12); x.lineTo(30, 9); x.lineTo(36, 20); x.lineTo(38, 46); x.lineTo(37, 98); x.closePath(); x.fill();
      x.fillStyle = '#5b727e'; x.beginPath(); x.moveTo(19, 96); x.lineTo(20, 30); x.lineTo(24, 16); x.lineTo(30, 13); x.lineTo(33, 23); x.lineTo(34, 46); x.lineTo(33, 96); x.closePath(); x.fill();
      x.fillStyle = '#819ba6'; x.beginPath(); x.moveTo(22, 88); x.lineTo(22, 31); x.lineTo(25, 19); x.lineTo(25, 46); x.lineTo(25, 88); x.closePath(); x.fill();
      x.strokeStyle = 'rgba(20,34,42,.65)'; x.lineWidth = 1.3; x.beginPath(); x.moveTo(20, 41); x.lineTo(33, 44); x.moveTo(21, 72); x.lineTo(34, 69); x.stroke();
      x.fillStyle = '#5a9485'; [[18, 58, 5, 3], [19, 82, 6, 3], [34, 60, 4.5, 3], [31, 24, 4, 2.5], [27, 98, 12, 3]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.2, 0, TAU); x.fill(); });
      x.fillStyle = '#8fd0b8'; [[20, 56, 2.2, 1.2], [33, 58, 2, 1.2], [30, 22, 2, 1.2]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0, 0, TAU); x.fill(); });
      const gr = x.createRadialGradient(27, 52, 0, 27, 52, 14); gr.addColorStop(0, 'rgba(140,230,255,.45)'); gr.addColorStop(1, 'rgba(140,230,255,0)'); x.fillStyle = gr; x.beginPath(); x.arc(27, 52, 14, 0, TAU); x.fill();
      x.strokeStyle = '#bff4ff'; x.lineWidth = 1.7; x.beginPath(); x.moveTo(27, 43); x.lineTo(32, 51); x.lineTo(27, 60); x.lineTo(22, 51); x.closePath(); x.stroke(); x.beginPath(); x.moveTo(27, 47); x.lineTo(27, 56); x.moveTo(24, 51); x.lineTo(30, 51); x.stroke();
      // broken top chunk at the base
      x.fillStyle = '#4a5e68'; x.beginPath(); x.moveTo(37, 105); x.lineTo(43, 95); x.lineTo(49, 102); x.lineTo(46, 107); x.closePath(); x.fill();
      x.fillStyle = '#718a96'; x.beginPath(); x.moveTo(39, 103); x.lineTo(43, 97); x.lineTo(46, 102); x.closePath(); x.fill();
    });
    mkTex(scene, 's16_brazier', 26, 44, (x) => {
      x.fillStyle = 'rgba(6,14,22,.32)'; x.beginPath(); x.ellipse(13, 40, 10, 3.4, 0, 0, TAU); x.fill();
      x.fillStyle = '#3f505a'; x.fillRect(7, 35, 12, 5); x.fillStyle = '#627983'; x.fillRect(9, 20, 8, 16); x.fillStyle = '#8ca6b0'; x.fillRect(10, 21, 1.5, 14);
      x.fillStyle = '#2f3e47'; x.fillRect(5, 17, 16, 4); x.fillStyle = '#6f8a96'; x.fillRect(6, 17, 14, 1.3);
      const gr = x.createRadialGradient(13, 10, 0, 13, 10, 13); gr.addColorStop(0, 'rgba(200,250,255,.9)'); gr.addColorStop(0.4, 'rgba(110,210,255,.5)'); gr.addColorStop(1, 'rgba(110,210,255,0)'); x.fillStyle = gr; x.beginPath(); x.arc(13, 10, 13, 0, TAU); x.fill();
      x.fillStyle = '#4fb8ff'; x.beginPath(); x.moveTo(13, 1); x.quadraticCurveTo(20, 10, 17, 17); x.quadraticCurveTo(14, 20, 13, 18); x.quadraticCurveTo(9, 20, 7, 15); x.quadraticCurveTo(6, 8, 13, 1); x.fill();
      x.fillStyle = '#bff4ff'; x.beginPath(); x.moveTo(13, 6); x.quadraticCurveTo(17, 12, 15, 16.5); x.quadraticCurveTo(13, 18, 11, 16.5); x.quadraticCurveTo(10, 11, 13, 6); x.fill();
      x.fillStyle = '#ffffff'; x.beginPath(); x.ellipse(13, 14, 1.7, 3, 0, 0, TAU); x.fill();
    });
    mkTex(scene, 's16_pool', 64, 30, (x) => {
      x.fillStyle = 'rgba(8,18,24,.3)'; x.beginPath(); x.ellipse(32, 19, 30, 9, 0, 0, TAU); x.fill();
      x.fillStyle = '#46545a'; x.beginPath(); x.ellipse(32, 17, 30, 9, 0, 0, TAU); x.fill();
      x.fillStyle = '#6f868c'; x.beginPath(); x.ellipse(32, 15, 27, 7.2, 0, 0, TAU); x.fill();
      const gr = x.createRadialGradient(28, 13, 2, 32, 15, 26); gr.addColorStop(0, '#8fdcf2'); gr.addColorStop(0.45, '#3b91b8'); gr.addColorStop(1, '#1f4f7c'); x.fillStyle = gr; x.beginPath(); x.ellipse(32, 15, 24, 5.8, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(220,248,255,.55)'; x.lineWidth = 1.1; x.beginPath(); x.ellipse(23, 13, 8, 1.8, 0, 0.1, 2.7); x.stroke(); x.beginPath(); x.ellipse(42, 17, 7, 1.4, 0, 0.1, 2.5); x.stroke();
      x.fillStyle = 'rgba(255,255,255,.35)'; x.beginPath(); x.ellipse(22, 11.5, 8, 1.5, -0.1, 0, TAU); x.fill();
      x.fillStyle = '#6f9a84'; [[7, 19, 5, 2.4], [57, 21, 4.5, 2.2], [46, 23, 4, 2]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.2, 0, TAU); x.fill(); });
      x.strokeStyle = '#3f7a5a'; x.lineWidth = 1.3; [[10, 16], [53, 16], [50, 19]].forEach(([px, py]) => { x.beginPath(); x.moveTo(px, py); x.quadraticCurveTo(px + 2, py - 6, px + (px < 32 ? -2 : 3), py - 11); x.stroke(); });
    });
    // caves landmark
    mkTex(scene, 's16_cavearch', 96, 90, (x) => {
      x.fillStyle = 'rgba(4,4,8,.38)'; x.beginPath(); x.ellipse(48, 84, 42, 6, 0, 0, TAU); x.fill();
      // side pillars
      x.fillStyle = '#17151c'; x.beginPath(); x.moveTo(6, 84); x.lineTo(10, 38); x.lineTo(22, 22); x.lineTo(30, 36); x.lineTo(30, 84); x.closePath(); x.fill();
      x.fillStyle = '#302b38'; x.beginPath(); x.moveTo(10, 82); x.lineTo(13, 40); x.lineTo(22, 28); x.lineTo(26, 38); x.lineTo(26, 82); x.closePath(); x.fill();
      x.fillStyle = '#544a5c'; x.beginPath(); x.moveTo(14, 72); x.lineTo(16, 44); x.lineTo(21, 34); x.lineTo(20, 46); x.lineTo(19, 72); x.closePath(); x.fill();
      x.fillStyle = '#17151c'; x.beginPath(); x.moveTo(90, 84); x.lineTo(86, 36); x.lineTo(74, 20); x.lineTo(66, 36); x.lineTo(66, 84); x.closePath(); x.fill();
      x.fillStyle = '#302b38'; x.beginPath(); x.moveTo(86, 82); x.lineTo(83, 38); x.lineTo(74, 26); x.lineTo(70, 38); x.lineTo(70, 82); x.closePath(); x.fill();
      x.fillStyle = '#544a5c'; x.beginPath(); x.moveTo(82, 72); x.lineTo(80, 42); x.lineTo(75, 33); x.lineTo(76, 46); x.lineTo(77, 72); x.closePath(); x.fill();
      // top span
      x.fillStyle = '#15131a'; x.beginPath(); x.moveTo(12, 32); x.lineTo(22, 8); x.lineTo(48, 2); x.lineTo(74, 8); x.lineTo(84, 32); x.lineTo(70, 34); x.lineTo(62, 18); x.lineTo(34, 18); x.lineTo(26, 34); x.closePath(); x.fill();
      x.fillStyle = '#332d3b'; x.beginPath(); x.moveTo(17, 29); x.lineTo(25, 11); x.lineTo(48, 6); x.lineTo(71, 11); x.lineTo(79, 29); x.lineTo(68, 29); x.lineTo(61, 15); x.lineTo(35, 15); x.lineTo(28, 29); x.closePath(); x.fill();
      x.fillStyle = '#5a4f63'; x.beginPath(); x.moveTo(24, 13); x.lineTo(46, 7); x.lineTo(48, 10); x.lineTo(27, 15); x.closePath(); x.fill();
      // hanging basalt teeth
      x.fillStyle = '#28232e'; [[34, 18, 4, 11], [44, 18, 5, 15], [55, 18, 4, 9], [62, 18, 3, 7]].forEach(([px, py, hw, len]) => { x.beginPath(); x.moveTo(px - hw, py); x.lineTo(px, py + len); x.lineTo(px + hw, py); x.closePath(); x.fill(); });
      // emberglass cracks
      const crack = (pts, w, col) => { x.strokeStyle = col; x.lineWidth = w; x.beginPath(); x.moveTo(pts[0][0], pts[0][1]); for (let i = 1; i < pts.length; i++) x.lineTo(pts[i][0], pts[i][1]); x.stroke(); };
      crack([[48, 5], [45, 9], [49, 12], [46, 15]], 3.2, 'rgba(255,120,40,.35)'); crack([[48, 5], [45, 9], [49, 12], [46, 15]], 1.5, '#ffb347');
      crack([[24, 26], [21, 38], [24, 48], [20, 62]], 3, 'rgba(255,120,40,.32)'); crack([[24, 26], [21, 38], [24, 48], [20, 62]], 1.4, '#ff8a3a');
      crack([[72, 30], [76, 42], [73, 54], [77, 66]], 3, 'rgba(255,120,40,.32)'); crack([[72, 30], [76, 42], [73, 54], [77, 66]], 1.4, '#ff8a3a');
      crack([[39, 8], [42, 10]], 1.4, '#ffd27a'); crack([[58, 9], [55, 12]], 1.4, '#ffd27a');
      x.fillStyle = '#ffd27a'; [[21, 38], [76, 42], [46, 15], [24, 48], [73, 54]].forEach(([px, py]) => x.fillRect(px - 1, py - 1, 2, 2));
    });
    mkTex(scene, 's16_crystal', 34, 28, (x) => {
      x.fillStyle = 'rgba(6,4,6,.35)'; x.beginPath(); x.ellipse(17, 24, 13, 3.4, 0, 0, TAU); x.fill();
      const gr = x.createRadialGradient(17, 14, 0, 17, 14, 16); gr.addColorStop(0, 'rgba(255,170,90,.42)'); gr.addColorStop(1, 'rgba(255,120,50,0)'); x.fillStyle = gr; x.beginPath(); x.arc(17, 14, 16, 0, TAU); x.fill();
      x.fillStyle = '#2c2228'; x.beginPath(); x.moveTo(4, 24); x.lineTo(9, 18); x.lineTo(24, 18); x.lineTo(30, 24); x.closePath(); x.fill();
      x.fillStyle = '#ff7a2a'; x.beginPath(); x.moveTo(11, 20); x.lineTo(13, 6); x.lineTo(17, 13); x.lineTo(16, 22); x.closePath(); x.fill();
      x.fillStyle = '#ffb347'; x.beginPath(); x.moveTo(13, 6); x.lineTo(15.5, 12); x.lineTo(14, 20); x.lineTo(12, 20); x.closePath(); x.fill();
      x.fillStyle = '#ff8a3a'; x.beginPath(); x.moveTo(18, 21); x.lineTo(22, 9); x.lineTo(25, 21); x.closePath(); x.fill();
      x.fillStyle = '#ffd27a'; x.beginPath(); x.moveTo(22, 9); x.lineTo(23, 20); x.lineTo(21, 20); x.closePath(); x.fill();
      x.fillStyle = '#ffb866'; x.beginPath(); x.moveTo(6, 22); x.lineTo(8, 15); x.lineTo(11, 22); x.closePath(); x.fill();
      x.fillStyle = '#fff6d8'; x.beginPath(); x.arc(13.5, 11, 1.1, 0, TAU); x.fill();
    });
    // training yard props
    mkTex(scene, 's16_dummy', 32, 54, (x) => {
      x.fillStyle = 'rgba(12,20,14,.3)'; x.beginPath(); x.ellipse(16, 50, 12, 3, 0, 0, TAU); x.fill();
      x.fillStyle = '#4a3525'; x.fillRect(14, 32, 4, 17); x.fillStyle = '#7d5a3c'; x.fillRect(15, 33, 1.3, 15);
      x.fillStyle = '#4a3525'; x.fillRect(6, 44, 20, 3); x.fillStyle = '#6b4a31'; x.fillRect(4, 40, 24, 5);
      x.fillStyle = '#5a3f2b'; x.fillRect(4, 21, 24, 4); x.fillStyle = '#8a6546'; x.fillRect(5, 21.5, 22, 1.2);
      x.fillStyle = '#b99a68'; x.beginPath(); x.ellipse(16, 24, 9, 11, 0, 0, TAU); x.fill();
      x.fillStyle = '#dcc18a'; x.beginPath(); x.ellipse(14, 21, 5, 6, -0.2, 0, TAU); x.fill();
      x.strokeStyle = '#8a6a42'; x.lineWidth = 1.1; x.beginPath(); x.ellipse(16, 24, 9, 11, 0, 0, TAU); x.stroke(); x.beginPath(); x.moveTo(8, 22); x.lineTo(24, 26); x.moveTo(8, 27); x.lineTo(24, 23); x.stroke();
      x.fillStyle = '#c84a3e'; x.beginPath(); x.arc(16, 24, 4, 0, TAU); x.fill(); x.fillStyle = '#f2dca8'; x.beginPath(); x.arc(16, 24, 2.2, 0, TAU); x.fill(); x.fillStyle = '#c84a3e'; x.beginPath(); x.arc(16, 24, 1, 0, TAU); x.fill();
      x.fillStyle = '#d2b37a'; x.beginPath(); x.arc(16, 10, 6.5, 0, TAU); x.fill();
      x.fillStyle = '#e8cf9c'; x.beginPath(); x.arc(14, 8.5, 3, 0, TAU); x.fill();
      x.strokeStyle = '#a17c4e'; x.lineWidth = 1.2; x.beginPath(); x.moveTo(11, 14); x.lineTo(13, 16); x.moveTo(21, 14); x.lineTo(19, 16); x.stroke();
      x.fillStyle = '#7d5a3c'; x.fillRect(12, 3, 8, 2.4); x.fillStyle = '#c84a3e'; x.fillRect(15.5, 15, 1.2, 1.2);
      x.fillStyle = '#d2b37a'; [[5, 34, 2.2, 4], [25, 35, 2, 3.6], [8, 26, 2.4, 3]].forEach(([px, py, rx, ry]) => { x.beginPath(); x.ellipse(px, py, rx, ry, 0.3, 0, TAU); x.fill(); });
    });
    mkTex(scene, 's16_rack', 40, 36, (x) => {
      x.fillStyle = 'rgba(12,20,14,.3)'; x.beginPath(); x.ellipse(20, 33, 16, 3.2, 0, 0, TAU); x.fill();
      x.fillStyle = '#4a3525'; x.fillRect(4, 30, 32, 3.4); x.fillStyle = '#7a583a'; x.fillRect(6, 8, 3.5, 23); x.fillRect(30, 8, 3.5, 23);
      x.fillStyle = '#8a6546'; x.fillRect(6, 12, 27, 2.6); x.fillRect(6, 24, 27, 2.4);
      x.strokeStyle = '#aebbc4'; x.lineWidth = 2; x.beginPath(); x.moveTo(12, 31); x.lineTo(14, 4); x.stroke();
      x.fillStyle = '#d8e3e8'; x.beginPath(); x.moveTo(14, 2); x.lineTo(17, 7); x.lineTo(14, 9); x.lineTo(11, 7); x.closePath(); x.fill();
      x.fillStyle = '#7a583a'; x.fillRect(11, 28, 6, 2.4);
      x.strokeStyle = '#c9b089'; x.lineWidth = 2.2; x.beginPath(); x.moveTo(22, 31); x.lineTo(25, 6); x.stroke();
      x.fillStyle = '#efe0bc'; x.beginPath(); x.moveTo(25, 5); x.lineTo(28, 10); x.lineTo(24, 11); x.closePath(); x.fill();
      x.fillStyle = '#8a6546'; x.fillRect(21, 28, 7, 2.4);
      x.strokeStyle = '#b9854f'; x.lineWidth = 2; x.beginPath(); x.moveTo(32, 30); x.lineTo(35, 11); x.stroke();
      x.fillStyle = '#6f8a56'; x.beginPath(); x.moveTo(26, 2); x.lineTo(30, 5); x.lineTo(27, 7); x.closePath(); x.fill();
    });
  }

  /* =====================================================================================
     2. REUSABLE ELEMENTAL PUZZLE FOUNDATION
     Existing rune-sealed chests use this layer. Future shrines or puzzles can call:
       AetherfallPuzzles.register({ id, element, x, y, onSolve })
       AetherfallPuzzles.attempt(id, activeElement, scene)
     ===================================================================================== */
  const Puzzles = {
    seals: new Map(),
    register(def) {
      if (!def || !def.id) return null;
      this.seals.set(def.id, def);
      return def;
    },
    get(id) { return this.seals.get(id) || null; },
    createRune(scene, x, y, element, scale, depth, hidden) {
      if (!scene.textures.exists('s16_rune')) return null;
      const s = scale || 0.8;
      const rune = scene.add.image(x, y, 's16_rune').setTint(EL[element].col).setBlendMode(ADD).setScale(s).setDepth(depth === undefined ? y : depth).setAlpha(hidden ? 0 : 0.92);
      if (!hidden) this.pulseRune(scene, rune, s);
      return rune;
    },
    pulseRune(scene, rune, scale) {
      if (!rune || !rune.active) return;
      const s = scale || 0.8;
      scene.tweens.add({ targets: rune, alpha: 0.5, scaleX: s * 1.12, scaleY: s * 1.12, duration: 1100, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    },
    attempt(id, element, scene) {
      const d = this.seals.get(id);
      if (!d) return { handled: false, solved: false };
      if (d.solved) return { handled: true, solved: true, already: true };
      if (element !== d.element) { this.deny(d, scene); return { handled: true, solved: false }; }
      d.solved = true; this.solve(d, scene);
      if (typeof d.onSolve === 'function') d.onSolve(scene, d);
      return { handled: true, solved: true };
    },
    deny(d, scene) {
      const rune = d.rune;
      if (rune && rune.active) {
        scene.tweens.killTweensOf(rune);
        rune.setTint(0xff6a6a);
        scene.tweens.add({ targets: rune, x: rune.x + 3, duration: 45, yoyo: true, repeat: 3, onComplete: () => { if (rune.active) { rune.setTint(EL[d.element].col).setX(d.x).setAlpha(0.75); scene.tweens.add({ targets: rune, alpha: 0.45, scaleX: 0.95, scaleY: 0.95, duration: 1100, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' }); } } });
      }
      if (scene.ringFx) scene.ringFx(d.x, d.y, 0xff6a6a, 24, false);
      if (scene.popup) scene.popup(d.x, d.y - 34, 'SEAL RESISTS', '#ff9a9a', 11);
    },
    solve(d, scene) {
      const rune = d.rune;
      if (rune && rune.active) {
        scene.tweens.killTweensOf(rune);
        if (scene.ringFx) scene.ringFx(d.x, d.y + 16, EL[d.element].col, 38, true);
        scene.tweens.add({ targets: rune, alpha: 0, scaleX: 1.7, scaleY: 1.7, duration: 320, onComplete: () => { if (rune.active) rune.destroy(); } });
      }
    },
    clear() { this.seals.clear(); }
  };
  window.AetherfallPuzzles = Puzzles;

  /* =====================================================================================
     3. AREA POLISH HELPERS
     ===================================================================================== */
  const PATH_KEY = { village: 's16_path_v', forest: 's16_path_f', ruins: 's16_path_r', caves: 's16_path_c', yard: 's16_path_y' };
  const EXTRA_PATHS = {
    village: [[200, 227, 28, 72], [620, 216, 28, 96], [285, 420, 230, 28]],
    forest: [[40, 362, 64, 28], [608, 362, 40, 28]],
    ruins: [[200, 360, 28, 56]],
    caves: [[500, 41, 30, 72], [560, 237, 26, 160]],
    yard: [[400, 245, 34, 450]]
  };
  const PATH_THEME = {
    village: { border: 0x7d6a4e, edge: 0xcdbb95 },
    forest: { border: 0x44351f, edge: 0x90774f },
    ruins: { border: 0x2e414b, edge: 0x8aa7b2 },
    caves: { border: 0x1f1a1c, edge: 0x6b5952 },
    yard: { border: 0x7f6a45, edge: 0xd0b986 }
  };
  const FINDS = {
    village: [{ id: 'village_nook', x: 125, y: 112, name: 'Cottage Stash', label: 'Search behind the old cottage', rew: { gold: 25, items: { potion: 1 } }, lines: ['Behind the old cottage, a small lantern case sits under a loose board.', 'Inside: a sealed potion and 25 gold. Someone hid this for a rainy night.'] }],
    forest: [{ id: 'forest_nook', x: 220, y: 80, name: 'Mossy Hollow Cache', label: 'Search the mossy hollow', rew: { gold: 35, items: { tonic: 1 } }, lines: ['A hollow beneath the roots holds a waxed bundle.', 'Inside: a tonic and 35 gold, still dry after many seasons.'] }],
    ruins: [{ id: 'ruins_nook', x: 930, y: 430, name: 'Drowned Offering', label: 'Inspect the drowned offering', rew: { gold: 45, items: { potion: 1 } }, lines: ['A small stone bowl rests in the wet grass, half sunk in the mud.', 'Under it: a sealed potion and 45 gold left as an offering to the Water Well.'] }],
    caves: [{ id: 'caves_nook', x: 80, y: 430, name: 'Ash-Sealed Nook', label: 'Search the ash-sealed nook', rew: { gold: 50, items: { tonic: 1 } }, lines: ['A narrow crack in the basalt wall hides a wrapped bundle.', 'Inside: a tonic and 50 gold, warm from the nearby vents.'] }],
    yard: [{ id: 'yard_nook', x: 750, y: 470, name: 'Whetstone Stash', label: 'Open the whetstone box', rew: { gold: 20, items: { potion: 1 } }, lines: ['A small wooden box sits behind the last fence post.', 'Inside: a whetstone, a potion, and 20 gold in old coins.'] }]
  };

  const distRect = (x, y, q) => { const dx = Math.max(Math.abs(x - q[0]) - q[2] / 2, 0), dy = Math.max(Math.abs(y - q[1]) - q[3] / 2, 0); return Math.hypot(dx, dy); };

  function clearTrees(scene, test) {
    if (!scene.trees) return;
    const removed = new Set();
    scene.trees.getChildren().slice().forEach(t => { if (test(t.x, t.y)) { scene.trees.remove(t, true, true); removed.add(t); } });
    if (scene.treeL) scene.treeL = scene.treeL.filter(tr => !removed.has(tr.t));
  }
  function clearDecorNear(scene, x, y, r) {
    clearTrees(scene, (tx, ty) => Phaser.Math.Distance.Between(tx, ty, x, y) < r);
    if (scene.tufts) for (let i = scene.tufts.length - 1; i >= 0; i--) { const u = scene.tufts[i]; if (Phaser.Math.Distance.Between(u.x, u.y, x, y) < r * 0.65) { if (u.im && u.im.active) u.im.destroy(); scene.tufts.splice(i, 1); } }
    if (scene.crit) for (let i = scene.crit.length - 1; i >= 0; i--) { const c = scene.crit[i]; if (Phaser.Math.Distance.Between(c.x, c.y, x, y) < r * 0.55) { if (c.im && c.im.active) c.im.destroy(); if (c.sh && c.sh.active) c.sh.destroy(); scene.crit.splice(i, 1); } }
  }
  function pulseGlow(scene, x, y, tint, scale, a0, dur, depth) {
    const gl = scene.add.image(x, y, 'lf_glow').setBlendMode(ADD).setTint(tint).setScale(scale).setAlpha(a0).setDepth(depth === undefined ? y : depth);
    scene.tweens.add({ targets: gl, alpha: Math.min(1, a0 * 1.45), scale: scale * 1.12, duration: dur || 1300, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    return gl;
  }
  function solidRect(scene, x, y, w, h) {
    const r = scene.add.rectangle(x, y, w, h, 0x000000, 0).setVisible(false);
    scene.physics.add.existing(r, true);
    scene.s16SolidG.add(r);
    // one collider per body: reliable for player, enemies and NPCs
    [scene.player, scene.enemies, scene.npcs].forEach(grp => { if (grp) scene.physics.add.collider(grp, r); });
    return r;
  }
  function addMark(scene, o) {
    const img = scene.add.image(o.x, o.y, o.tex).setOrigin(0.5, o.originY === undefined ? 0.92 : o.originY).setDepth(o.y).setScale(o.scale || 1);
    if (o.flip) img.setFlipX(true);
    if (o.solid) solidRect(scene, o.x + (o.solidX || 0), o.y - (o.solidY === undefined ? 8 : o.solidY), o.solid[0], o.solid[1]);
    if (o.glow) pulseGlow(scene, o.x + (o.glow[0] || 0), o.y + (o.glow[1] || 0), o.glow[2], o.glow[3], o.glow[4], o.glow[5], o.glow[6]);
    if (o.poi) scene.pois.push({ kind: 's16mark', x: o.poi[0], y: o.poi[1], label: o.label || o.poi[2], title: o.title, lines: o.lines });
    clearDecorNear(scene, o.x, o.y - 8, o.clear || 46);
    return img;
  }

  function polishPaths(scene) {
    const id = scene.areaId, A = scene.area, key = PATH_KEY[id]; if (!key) return;
    const base = A.paths || [], extra = EXTRA_PATHS[id] || [], all = base.concat(extra), theme = PATH_THEME[id];
    all.forEach(q => scene.add.tileSprite(q[0], q[1], q[2], q[3], key).setDepth(1.06).setAlpha(0.95));
    const g = scene.add.graphics().setDepth(1.08);
    all.forEach((q, qi) => {
      const horizontal = q[2] >= q[3], x0 = q[0] - q[2] / 2, y0 = q[1] - q[3] / 2;
      if (horizontal) {
        g.lineStyle(2, theme.border, 0.7).lineBetween(x0 + 2, y0 + 1, x0 + q[2] - 2, y0 + 1).lineBetween(x0 + 2, y0 + q[3] - 1, x0 + q[2] - 2, y0 + q[3] - 1);
        for (let px = x0 + 9; px < x0 + q[2] - 8; px += 27) {
          g.fillStyle(theme.edge, 0.6).fillEllipse(px, y0 - 2 + ((px + qi * 3) % 5), 5.5, 2.8);
          g.fillStyle(theme.border, 0.45).fillEllipse(px + 11, y0 + q[3] + 2 - ((px + qi) % 4), 4.5, 2.4);
        }
      } else {
        g.lineStyle(2, theme.border, 0.7).lineBetween(x0 + 1, y0 + 2, x0 + 1, y0 + q[3] - 2).lineBetween(x0 + q[2] - 1, y0 + 2, x0 + q[2] - 1, y0 + q[3] - 2);
        for (let py = y0 + 9; py < y0 + q[3] - 8; py += 27) {
          g.fillStyle(theme.edge, 0.6).fillEllipse(x0 - 2 + ((py + qi * 3) % 5), py, 2.8, 5.5);
          g.fillStyle(theme.border, 0.45).fillEllipse(x0 + q[2] + 2 - ((py + qi) % 4), py + 11, 2.4, 4.5);
        }
      }
    });
    // clear trees, tufts and critters from paths and path extensions
    clearTrees(scene, (x, y) => all.some(q => distRect(x, y, q) < 17));
    if (scene.tufts) for (let i = scene.tufts.length - 1; i >= 0; i--) {
      const u = scene.tufts[i]; if (extra.some(q => distRect(u.x, u.y, q) < 2)) { if (u.im && u.im.active) u.im.destroy(); scene.tufts.splice(i, 1); }
    }
    if (scene.crit) for (let i = scene.crit.length - 1; i >= 0; i--) {
      const c = scene.crit[i]; if (extra.some(q => distRect(c.x, c.y, q) < 2)) { if (c.im && c.im.active) c.im.destroy(); if (c.sh && c.sh.active) c.sh.destroy(); scene.crit.splice(i, 1); }
    }
  }

  function polishDoors(scene) {
    const A = scene.area, W = WORLD_W, H = WORLD_H;
    const colFor = { village: 0xffd27a, forest: 0xaef0c2, ruins: 0x8fdcff, caves: 0xffb36a, yard: 0xffe4a0 }[scene.areaId] || 0x9fe8ff;
    (A.doors || []).forEach((d, di) => {
      const locked = d.req && !G.flags[d.req], col = locked ? 0xff6a6a : colFor;
      const post = (px, py) => {
        if (px < 6 || px > W - 6 || py < 8 || py > H - 4) return;
        scene.add.image(px, py, 's16_gatepost').setOrigin(0.5, 0.92).setDepth(py);
        const gl = scene.add.image(px, py - 34, 'lf_glow').setBlendMode(ADD).setTint(col).setScale(1.5).setAlpha(0.3).setDepth(py + 0.1);
        scene.tweens.add({ targets: gl, alpha: 0.5, scale: 1.85, duration: 1050 + (di % 3) * 220, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      };
      if (d.x < 24 || d.x > W - 24) {
        const px = d.x < 24 ? 26 : W - 26; post(px, d.y - d.h / 2 - 14); post(px, d.y + d.h / 2 + 14);
      } else {
        const py = d.y < 24 ? 48 : H - 26; post(d.x - d.w / 2 - 14, py); post(d.x + d.w / 2 + 14, py);
      }
      let tx = d.x, ty = d.y;
      if (d.x < 24) tx = 29; else if (d.x > W - 24) tx = W - 29;
      if (d.y < 24) ty = 34; else if (d.y > H - 24) ty = H - 30;
      const th = scene.add.image(tx, ty, 's16_threshold').setDepth(1.24).setAlpha(0.92);
      if (d.x < 24 || d.x > W - 24) th.setAngle(90).setScale(0.9, 1);
    });
  }

  function polishShrine(scene) {
    const A = scene.area; if (!A.shrine) return;
    const sx = A.shrine[0], sy = A.shrine[1];
    const old = scene.children.list.find(o => o.texture && o.texture.key === 'shrine');
    if (old) old.setTexture('s16_shrine').setOrigin(0.5, 0.9).setPosition(sx, sy + 8).setDepth(sy + 8).clearTint().setAlpha(1);
    else scene.add.image(sx, sy + 8, 's16_shrine').setOrigin(0.5, 0.9).setDepth(sy + 8);
    scene.add.image(sx, sy + 10, 's16_dais').setDepth(sy + 2).setAlpha(0.97);
    const ring = scene.add.image(sx, sy + 10, 's16_rune_ring').setDepth(sy + 2.2).setAlpha(0.55).setTint(0x7fe8ff).setBlendMode(ADD);
    scene.tweens.add({ targets: ring, alpha: 0.3, scaleX: 1.04, scaleY: 1.04, duration: 1900, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    const gl = scene.add.image(sx, sy - 8, 'lf_glow').setBlendMode(ADD).setTint(0x7fe8ff).setScale(2.7).setAlpha(0.3).setDepth(sy + 8.5);
    scene.tweens.add({ targets: gl, alpha: 0.46, scale: 3.1, duration: 1600, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    [[-19, -17], [19, -17], [0, -29]].forEach(([ox, oy], i) => {
      const r = scene.add.image(sx + ox, sy + oy, 's16_rune').setTint(i === 2 ? 0xbff4ff : 0x7fe8ff).setBlendMode(ADD).setScale(0.72).setAlpha(0.9).setDepth(sy + 9);
      scene.tweens.add({ targets: r, y: sy + oy - 4, alpha: 0.55, angle: i === 1 ? -12 : 12, duration: 1300 + i * 260, yoyo: true, repeat: -1, ease: 'Sine.easeInOut', delay: i * 180 });
    });
  }

  function addFinds(scene) {
    (FINDS[scene.areaId] || []).forEach(f => {
      if (G.flags['s16_' + f.id]) return;
      const sp = scene.add.image(f.x, f.y, 's16_glint').setAlpha(0.14).setScale(0.85).setDepth(f.y + 2);
      scene.tweens.add({ targets: sp, alpha: 0.62, scale: 1.15, angle: 45, duration: 950, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      scene.pois.push({ kind: 's16find', id: f.id, x: f.x, y: f.y, sprite: sp, hid: true, shown: false, label: f.label, name: f.name, rew: f.rew, lines: f.lines });
      clearDecorNear(scene, f.x, f.y, 34);
    });
  }

  function registerChestSeals(scene) {
    const A = scene.area;
    (A.chests || []).forEach(c => {
      if (!c.lock) return;
      const solved = !!G.opened[c.id];
      let rune = null;
      if (!solved) rune = Puzzles.createRune(scene, c.x, c.y - 18, c.lock.el, 0.85, c.y + 0.3, !!c.hidden);
      const poi = scene.pois.find(p => p.kind === 'chest2' && p.c === c) || null;
      Puzzles.register({ id: 'chest_' + c.id, kind: 'chest', element: c.lock.el, x: c.x, y: c.y - 18, rune, solved, runeHidden: !!(c.hidden && !solved), runeScale: 0.85, poi });
    });
  }

  /* =====================================================================================
     4. PER-AREA POLISH
     ===================================================================================== */
  function polishVillage(scene) {
    const A = scene.area;
    // richer cottage textures, same size so colliders stay valid
    (scene.houses ? scene.houses.getChildren().slice() : []).forEach((h, i) => {
      if (!h.texture || h.texture.key.indexOf('house') !== 0) return;
      h.setTexture('s16_house_' + (i % 3)).setDepth((A.houses[i] ? A.houses[i][1] : h.y) + 1);
    });
    // door-side planters, lit windows and path spurs to every cottage entrance
    [[200, 207, 170, 230], [620, 190, 590, 650]].forEach(([dx, dy, lx, rx]) => {
      scene.add.image(lx, dy, 's16_planter').setOrigin(0.5, 0.9).setDepth(dy);
      scene.add.image(rx, dy, 's16_planter').setOrigin(0.5, 0.9).setDepth(dy);
    });
    scene.add.image(140, 432, 's16_planter').setOrigin(0.5, 0.9).setDepth(432);
    scene.add.image(228, 452, 's16_planter').setOrigin(0.5, 0.9).setDepth(452);
    (A.houses || []).forEach((h, i) => {
      const gl = pulseGlow(scene, h[0] + 11, h[1] + 9, 0xffd27a, 2.1, 0.22, 1400 + i * 170, h[1] + 1.5);
      gl.setPosition(h[0] + 11, h[1] + 9);
    });
    // benches and path planters stay off the walkway and never block a door
    [[332, 300], [470, 300]].forEach(([bx, by]) => scene.add.image(bx, by, 's16_bench').setOrigin(0.5, 0.9).setDepth(by));
    [[280, 297], [520, 297]].forEach(([px, py]) => scene.add.image(px, py, 's16_planter').setOrigin(0.5, 0.9).setDepth(py));
    // landmark: the Hollow Waystone
    addMark(scene, {
      x: 744, y: 405, tex: 's16_waystone', originY: 0.93, solid: [28, 26], solidY: 8, clear: 42,
      glow: [0, -28, 0xffc46a, 1.5, 0.2, 1500, 406], title: 'Hollow Waystone', poi: [744, 423], label: 'Read the Hollow Waystone',
      lines: ['Four rings are cut into the stone, one for each Aether Well.', 'Fresh flowers rest at its base. The people of Lumen Hollow still keep watch.']
    });
  }

  function polishForest(scene) {
    addMark(scene, {
      x: 430, y: 130, tex: 's16_menhir', originY: 0.93, solid: [36, 28], solidY: 8, clear: 66,
      glow: [0, -40, 0xa8ffc0, 2.3, 0.2, 1700, 131], title: 'Elder Rootstone', poi: [430, 152], label: 'Inspect the Elder Rootstone',
      lines: ['Moss covers a spiral cut into the stone. The forest grew around it, not over it.', 'A slow warmth rises through your boots, like a heartbeat under the roots.']
    });
    // fallen log landmark and collision boundary
    addMark(scene, { x: 770, y: 660, tex: 's16_fallenlog', originY: 0.86, solid: [74, 26], solidY: 10, clear: 56 });
    // glowing mushroom clusters
    [[360, 455], [880, 610]].forEach(([x, y]) => {
      scene.add.image(x, y, 's16_glowshroom').setOrigin(0.5, 0.86).setDepth(y);
      pulseGlow(scene, x, y - 12, 0x8fffe0, 1.3, 0.18, 1500, y + 0.1);
      clearDecorNear(scene, x, y, 26);
    });
    // moss lanterns at the path bend
    [[604, 340], [668, 390]].forEach(([x, y]) => {
      scene.add.image(x, y, 's16_mosslamp').setOrigin(0.5, 0.92).setDepth(y);
      pulseGlow(scene, x + 5, y - 22, 0x9fffe0, 1.3, 0.24, 1200, y + 0.1);
      clearDecorNear(scene, x, y, 22);
    });
  }

  function polishRuins(scene) {
    addMark(scene, {
      x: 850, y: 260, tex: 's16_ruinspire', originY: 0.93, solid: [28, 30], solidY: 9, clear: 58,
      glow: [0, -58, 0x8fdcff, 2.1, 0.2, 1700, 261], title: "Tide Observers' Spire", poi: [850, 283], label: 'Inspect the ruined spire',
      lines: ['The spire leans toward the drowned gate. Salt has worn its runes smooth.', 'For a moment, you hear water moving where no water lies.']
    });
    // blue-flame braziers beside the processional path
    [[420, 296], [610, 296]].forEach(([x, y]) => {
      const br = scene.add.image(x, y, 's16_brazier').setOrigin(0.5, 0.92).setDepth(y);
      pulseGlow(scene, x, y - 29, 0x6ec6ff, 1.7, 0.24, 1000, y + 0.2);
      scene.add.image(x, y - 29, 'lf_glow').setBlendMode(ADD).setTint(0xdff8ff).setScale(0.85).setAlpha(0.5).setDepth(y + 0.3);
      clearDecorNear(scene, x, y, 22);
    });
    // still pools with gentle ripple loops
    [[740, 125], [290, 555]].forEach(([x, y]) => {
      scene.add.image(x, y, 's16_pool').setOrigin(0.5, 0.82).setDepth(2.4);
      const rip = scene.add.image(x, y - 4, 'lf_ring').setTint(0xbfe8ff).setAlpha(0.55).setScale(1.3).setDepth(2.5);
      scene.tweens.add({ targets: rip, scaleX: 2.7, scaleY: 2.7, alpha: 0, duration: 2400, repeat: -1, ease: 'Sine.easeOut' });
      clearDecorNear(scene, x, y, 32);
    });
  }

  function polishCaves(scene) {
    addMark(scene, {
      x: 880, y: 285, tex: 's16_cavearch', originY: 0.93, solid: [64, 30], solidY: 9, clear: 62,
      glow: [0, -44, 0xff8a3a, 2.2, 0.18, 1500, 286], title: 'Emberglass Arch', poi: [880, 309], label: 'Inspect the Emberglass Arch',
      lines: ['Basalt frames a seam of glowing emberglass. The heat pulses in a slow rhythm.', 'Hammer marks dot the stone where the arch was cut.']
    });
    [[80, 190], [930, 70]].forEach(([x, y]) => {
      scene.add.image(x, y, 's16_crystal').setOrigin(0.5, 0.86).setDepth(y);
      pulseGlow(scene, x, y - 11, 0xff9a4a, 1.45, 0.22, 1250, y + 0.1);
      clearDecorNear(scene, x, y, 28);
    });
    // warm glow on the Cold Forge anvil
    pulseGlow(scene, 440, 240, 0xff8a3a, 1.7, 0.14, 1600, 238);
  }

  function polishYard(scene) {
    // fence line around the training ground (visual boundary only)
    for (let x = 60; x <= 740; x += 64) { if (x < 334 || x > 466) scene.add.image(x, 27, 's16_fence').setDepth(27); scene.add.image(x, 498, 's16_fence').setDepth(498); }
    // training dummies in the corners, with solid footprints
    [[120, 170], [680, 170], [120, 420], [680, 420]].forEach(([x, y]) => {
      scene.add.image(x, y, 's16_dummy').setOrigin(0.5, 0.9).setDepth(y);
      solidRect(scene, x, y - 3, 20, 22);
      clearDecorNear(scene, x, y, 34);
    });
    scene.add.image(650, 105, 's16_rack').setOrigin(0.5, 0.9).setDepth(105);
    solidRect(scene, 650, 101, 34, 22);
    clearDecorNear(scene, 650, 105, 30);
    scene.pois.push({ kind: 's16mark', x: 120, y: 188, label: 'Inspect the training post', title: 'Training Yard', lines: ["Hask's training posts are patched and re-patched.", 'The straw still smells of last season\'s harvest.'] });
  }

  const AREA_POLISH = { village: polishVillage, forest: polishForest, ruins: polishRuins, caves: polishCaves, yard: polishYard };

  /* =====================================================================================
     5. HOOKS: CREATE, UPDATE, INTERACTION, RESET
     ===================================================================================== */
  const prevCreate = P.create;
  P.create = function () {
    prevCreate.call(this);
    if (!this.textures.exists('s16_house_0')) {
      HOUSE16.forEach((p, i) => mkTex(this, 's16_house_' + i, 96, 78, (x) => drawHouse16(x, p)));
      drawPathTiles(this); drawShrineArt(this); drawPropArt(this);
    }
    this.s16SolidG = this.add.group(); // plain group: children own their static bodies
    this.s16WarnG = this.add.graphics().setDepth(4.55);
    this.s16ShrineAt = 0;
    // area polish
    polishShrine(this);
    const fn = AREA_POLISH[this.areaId];
    if (fn) fn(this);
    polishPaths(this);
    polishDoors(this);
    addFinds(this);
    registerChestSeals(this);
  };

  /* ---------- monster polish: species motion, shadows, stepping effects and attack telegraphs ---------- */
  function polishEnemy(e, scene, time, kind, moving) {
    const T = TYPES[e.type]; if (!T || T.boss || !e.active || e.dying) return;
    const t = time / 1000, sp = e.body ? Math.hypot(e.body.velocity.x, e.body.velocity.y) : 0;
    let sx = 1, sy = 1, rot = 0, dir = e.flipX ? -1 : 1;
    if (e.type === 'slime') {
      if (kind === 'prep') { sx = 0.88; sy = 1.14; rot = Math.sin(t * 18 + e.ph) * 0.02; }
      else if (kind === 'atk') { sx = 1.14; sy = 0.86; }
      else if (kind === 'hurt') { sx = 1.07; sy = 0.94; }
      else if (moving) { const k = Math.sin(t * 12 + e.ph); sx = 1 + 0.08 * k; sy = 1 - 0.07 * k; }
      else { const k = Math.sin(t * 3.2 + e.ph); sx = 1 + 0.055 * k; sy = 1 - 0.06 * k; }
    } else if (e.type === 'spitter') {
      if (kind === 'prep') { sx = 0.92; sy = 1.12; rot = Math.sin(t * 20 + e.ph) * 0.05; }
      else if (kind === 'atk') { sx = 1.1; sy = 0.9; rot = -dir * 0.08; }
      else if (kind === 'hurt') { sx = 1.06; sy = 0.95; rot = dir * 0.08; }
      else if (moving) { rot = dir * 0.06 * Math.sin(t * 9 + e.ph); sy = 1 + 0.04 * Math.sin(t * 18 + e.ph); }
      else { const k = Math.sin(t * 2.4 + e.ph); sy = 1 + 0.04 * k; sx = 1 - 0.025 * k; rot = 0.03 * Math.sin(t * 1.7 + e.ph); }
    } else if (e.type === 'dasher') {
      if (kind === 'prep') { sx = 1.1; sy = 0.86; rot = -dir * 0.08; }
      else if (kind === 'atk' || e.state === 'lunge') { sx = 1.14; sy = 0.9; rot = dir * 0.16; }
      else if (kind === 'hurt') { sx = 1.05; sy = 0.95; rot = -dir * 0.12; }
      else if (kind === 'run' || e.state === 'dash' || moving) { const lean = clamp(sp / 170, 0, 1); rot = dir * (0.08 + 0.08 * lean); sy = 1 + 0.03 * Math.sin(t * 16 + e.ph); }
      else { sy = 1 + 0.03 * Math.sin(t * 5 + e.ph); rot = dir * 0.02 * Math.sin(t * 2.3 + e.ph); }
    } else if (e.type === 'brute') {
      if (kind === 'prep') { sx = 0.94; sy = 1.1; }
      else if (kind === 'atk') { sx = 1.12; sy = 0.88; }
      else if (kind === 'hurt') { sx = 1.05; sy = 0.95; }
      else if (moving) { const k = Math.abs(Math.sin(t * 5.2 + e.ph)); sx = 1 + 0.04 * k; sy = 1 - 0.05 * k; rot = 0.035 * Math.sin(t * 2.6 + e.ph); }
      else { const k = Math.sin(t * 1.9 + e.ph); sy = 1 + 0.045 * k; sx = 1 - 0.025 * k; }
    }
    e.setScale(e.base * sx, e.base * sy).setRotation(rot);
    // soft ground shadow follows the body and fades on defeat
    if (!e.s16Shadow || !e.s16Shadow.active) {
      e.s16Shadow = scene.add.ellipse(e.x, e.y + 9, T.r * 2.3, T.r * 0.95, 0x000000, 0.26).setDepth(e.y - 0.6);
    }
    e.s16Shadow.setPosition(e.x, e.y + (e.type === 'brute' ? 11 : 9)).setDepth(e.y - 0.6).setAlpha(e.elite ? 0.36 : 0.26).setScale(e.type === 'brute' ? 1.12 : 1);
    // light footstep and movement accents
    if (time > (e.s16FxAt || 0) && scene.fxPart) {
      if (e.type === 'slime' && moving) {
        e.s16FxAt = time + 260;
        scene.fxPart({ tex: 'emb_dot', add: false, x: e.x + Phaser.Math.Between(-4, 4), y: e.y + 8, vx: Phaser.Math.Between(-8, 8), vy: -8, drag: 2.2, life: 280, sz0: 7, sz1: 2, col: EL[e.el].col, a0: 0.45, dep: 924 });
      } else if (e.type === 'spitter' && moving) {
        e.s16FxAt = time + 380;
        scene.fxPart({ tex: 'emb_dot', add: false, x: e.x + dir * 6, y: e.y + 8, vx: -dir * 8, vy: -6, drag: 2, life: 300, sz0: 5, sz1: 1.5, col: EL[e.el].col, a0: 0.42, dep: 924 });
      } else if (e.type === 'dasher' && (moving || kind === 'run' || e.state === 'dash')) {
        e.s16FxAt = time + 80;
        scene.fxPart({ tex: 'emb_streak', x: e.x - dir * 9, y: e.y + 4, vx: -dir * 52, vy: 0, drag: 2.2, rot: dir > 0 ? 0 : Math.PI, life: 170, sz0: 16, sz1: 25, col: EL[e.el].col, a0: 0.34, dep: 924 });
      } else if (e.type === 'brute' && moving) {
        e.s16FxAt = time + 420;
        scene.fxPart({ tex: 'lf_soft', add: false, x: e.x + Phaser.Math.Between(-7, 7), y: e.y + 14, vx: Phaser.Math.Between(-12, 12), vy: -4, drag: 2, life: 480, sz0: 0.4, sz1: 1.15, col: 0x8a7a6a, a0: 0.34, dep: 923 });
      }
    }
  }

  const prevEnemyAnim = P.updateEnemyAnim;
  P.updateEnemyAnim = function (e, time) {
    if (e && e.active && !e.dying && e.type && TYPES[e.type] && !TYPES[e.type].boss) {
      const kind = e.animKind || 'idle', moving = e.body ? Math.hypot(e.body.velocity.x, e.body.velocity.y) > 8 : false;
      prevEnemyAnim.call(this, e, time);
      if (e.active) polishEnemy(e, this, time, e.animKind || kind, moving);
      return;
    }
    return prevEnemyAnim.call(this, e, time);
  };

  const prevKillEnemy = P.killEnemy;
  P.killEnemy = function (e) {
    if (e && e.s16Shadow && e.s16Shadow.active) {
      const sh = e.s16Shadow; e.s16Shadow = null;
      this.tweens.add({ targets: sh, alpha: 0, duration: 220, onComplete: () => { if (sh.active) sh.destroy(); } });
    }
    return prevKillEnemy.call(this, e);
  };

  P.s16DrawWarn = function (time) {
    const g = this.s16WarnG; if (!g) return;
    g.clear();
    if (!this.enemies || this.dead) return;
    this.enemies.getChildren().forEach(e => {
      if (!e.active || e.dying || !e.type || !TYPES[e.type] || TYPES[e.type].boss) return;
      const T = TYPES[e.type]; if (e.state !== 'windup') return;
      const k = clamp(1 - (e.until - time) / Math.max(1, T.wind), 0, 1), col = EL[e.el].col;
      if (T.ranged) {
        const len = 92 + 34 * k, ex = e.x + Math.cos(e.aim) * len, ey = e.y + Math.sin(e.aim) * len;
        g.lineStyle(5, col, 0.16 + 0.12 * k).lineBetween(e.x, e.y, ex, ey);
        g.lineStyle(2, 0xffc0a0, 0.55 + 0.35 * k).lineBetween(e.x, e.y, ex, ey);
        g.fillStyle(0xffe0c0, 0.75 + 0.2 * k).fillCircle(ex, ey, 3.2);
      } else if (T.slam) {
        g.fillStyle(0xff5a4a, 0.06 + 0.08 * k).fillCircle(e.x, e.y + 6, T.slam);
        g.lineStyle(2.6, 0xff8a6a, 0.5 + 0.4 * k).strokeCircle(e.x, e.y + 6, T.slam);
        g.lineStyle(1.6, 0xffe0b0, 0.55).strokeCircle(e.x, e.y + 6, Math.max(5, T.slam * (0.25 + 0.7 * k)));
      } else {
        // melee lunge: show the danger cone in front of the enemy, not a full circle
        const len = Math.min(T.trig || 70, (T.lspd || 30) * (T.ms || 200) / 1000 + 16), half = 0.42;
        g.fillStyle(0xff5a4a, 0.06 + 0.1 * k);
        g.beginPath(); g.moveTo(e.x, e.y + 4); g.arc(e.x, e.y + 4, len, e.aim - half, e.aim + half); g.closePath(); g.fillPath();
        g.lineStyle(1.6, 0xffa07a, 0.36 + 0.34 * k);
        g.beginPath(); g.moveTo(e.x, e.y + 4); g.arc(e.x, e.y + 4, len, e.aim - half, e.aim + half); g.closePath(); g.strokePath();
      }
    });
  };

  P.s16Update = function (time, delta) {
    if (this.dead || UI.open) { if (this.s16WarnG) this.s16WarnG.clear(); return; }
    this.s16DrawWarn(time);
    // hidden chests keep their seal rune hidden until the chest itself is revealed
    Puzzles.seals.forEach(d => {
      if (d.solved || !d.runeHidden || !d.poi || !d.poi.shown) return;
      const rune = d.rune; if (!rune || !rune.active) return;
      d.runeHidden = false;
      rune.setAlpha(0.92).setScale(d.runeScale || 0.85);
      Puzzles.pulseRune(this, rune, d.runeScale || 0.85);
    });
    // a soft mote now and then above the shrine
    if (this.area && this.area.shrine && time > (this.s16ShrineAt || 0) && this.fxPart) {
      this.s16ShrineAt = time + 520;
      const sx = this.area.shrine[0], sy = this.area.shrine[1];
      this.fxPart({ tex: 'emb_dot', x: sx + Phaser.Math.Between(-13, 13), y: sy - 22, vx: Phaser.Math.Between(-5, 5), vy: -Phaser.Math.Between(10, 20), drag: 0.8, life: 1400, sz0: 5, sz1: 1, col: 0x9ff2ff, a0: 0.7, dep: 900 });
    }
  };

  const prevUpdate = P.update;
  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    this.s16Update(time, delta);
  };

  /* ---------- puzzle seals on existing locked chests ---------- */
  const prevOpenChest = P.openChest;
  P.openChest = function (o) {
    const c = o && o.c;
    if (c && c.lock) Puzzles.attempt('chest_' + c.id, this.el, this);
    return prevOpenChest.call(this, o);
  };

  /* ---------- interaction: finds, landmarks and shrine feedback ---------- */
  const prevInteract = P.interact;
  P.interact = function (o) {
    if (o && o.kind === 's16find') return this.s16CollectFind(o);
    if (o && o.kind === 's16mark') { UI.say(o.title, o.lines); return; }
    const r = prevInteract.call(this, o);
    if (o && o.kind === 'shrine') {
      this.ringFx(o.x, o.y - 10, 0x9ff2ff, 54, false);
      this.popup(this.player.x, this.player.y - 34, 'SHRINE BLESSED', '#bff4ff', 12);
    }
    return r;
  };
  P.s16CollectFind = function (o) {
    if (o.gone) return;
    o.gone = true;
    if (o.sprite && o.sprite.active) o.sprite.destroy();
    G.flags['s16_' + o.id] = true;
    const rew = o.rew || {}, got = [];
    if (rew.gold) { G.gold += rew.gold; got.push(rew.gold + ' gold'); }
    Object.keys(rew.items || {}).forEach(k => { G.items[k] = (G.items[k] || 0) + rew.items[k]; got.push(rew.items[k] + 'x ' + ITEMS[k].n); });
    commit();
    this.ringFx(o.x, o.y, 0xffd54a, 34, true); this.sparks(o.x, o.y, 0xffd54a, 14, 34); Sfx.swap();
    UI.say(o.name, o.lines.concat(['You found: ' + got.join(', ') + '.']));
  };

  /* ---------- reset: keep a backup of the previous save ---------- */
  P.confirmReset = function () {
    UI.choose('Reset progress', 'This starts a new game: items, quests, gold and defeated bosses are cleared. A backup of your previous progress stays in this browser. An existing backup is never overwritten, so repeated resets cannot erase it.', [
      ['Reset game (keep backup)', () => {
        try {
          const prev = localStorage.getItem(Save.key);
          // keep the first backup safe: a later reset of a new game must not overwrite it
          if (prev && !localStorage.getItem(Save.key + '-backup')) localStorage.setItem(Save.key + '-backup', prev);
          localStorage.removeItem(Save.key);
        } catch (e) { /* storage unavailable */ }
        location.reload();
      }],
      ['Cancel', () => this.openInv()]
    ]);
  };

  /* ---------- introspection hook (no gameplay effect) ---------- */
  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null;
        if (s && sc) {
          s.stage16 = {
            area: sc.areaId,
            finds: Object.keys(G.flags || {}).filter(k => k.indexOf('s16_') === 0).length,
            sealsSolved: Array.from(Puzzles.seals.values()).filter(d => d.solved).length,
            solids: sc.s16SolidG ? sc.s16SolidG.getLength() : 0,
            warningLayer: !!sc.s16WarnG
          };
        }
        return s;
      } });
    }
    flow.version = '1.6.1';
  }
  window.AetherfallStage16 = { version: '1.6.1', puzzles: Puzzles, areas: Object.keys(AREA_POLISH), finds: FINDS };
})();
