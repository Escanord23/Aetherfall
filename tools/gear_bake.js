// Stage 23 equipment overlay baker.
// Loaded into the reference Aetherfall.html page (Phaser build). It uses the
// reference's own hero frame generator (window.HERO_ALL / window.makeHeroFrame)
// so every helmet and accessory keeps its original procedural design and
// follows the same pose data as Ayla's body frames.
//
// For each item:
//   base   = hero frames of the same armor with no helmet/accessory (sword)
//   full   = hero frames with the item equipped
//   overlay = pixels that differ between base and full
//   atlas   = all 168 overlay frames cropped to the union bounding box, packed
//             in a padded grid (14 columns), same frame order as
//             Data.gear_frame_keys() in the Godot project.
// The atlas PNG is POSTed to /__save?path=godot/assets/tex/gear/<id>.png and
// the metadata is POSTed to /__save?path=godot/data/gear.json.
(() => {
  const DIRS = ['down', 'up', 'left', 'right'];
  const ANIMS = [['walk', 8, 'ayla_%D%_%I%'], ['idle', 12, 'ayla_idle_%D%_%I%'],
    ['run', 8, 'ayla_run_%D%_%I%'], ['attack', 4, 'ayla_attack_%D%_%I%'],
    ['dodge', 4, 'ayla_dodge_%D%_%I%'], ['jump', 4, 'ayla_jump_%D%_%I%'],
    ['hurt', 2, 'ayla_hurt_%D%_%I%']];
  const KEYS = [];
  for (const d of DIRS) for (const [an, n, pat] of ANIMS) for (let i = 0; i < n; i++) {
    KEYS.push(pat.replace('%D%', d).replace('%I%', String(i)));
  }
  const W = 128, H = 160, PAD = 2, COLS = 14;
  const ROWS = Math.ceil(KEYS.length / COLS);
  const scene = GAME.scene.getScene('Game');
  const gg = scene.make.graphics({ add: false });
  const hf = window.makeHeroFrame(gg);
  const cache = {};

  async function log(s) {
    await fetch('/__log', { method: 'POST', body: String(s) });
  }
  async function save(path, blob) {
    const r = await fetch('/__save?path=' + encodeURIComponent(path), { method: 'POST', body: blob });
    return await r.text();
  }
  async function saveMeta(armor, id, meta) {
    const r = await fetch('/__item?armor=' + encodeURIComponent(armor) + '&id=' + encodeURIComponent(id), { method: 'POST', body: JSON.stringify(meta) });
    return await r.text();
  }

  function frames(armor, helmet, acc, weapon) {
    window.HERO_ALL(hf, armor, helmet || '', acc || '', weapon || 'sword');
    const out = [];
    for (const k of KEYS) {
      const im = GAME.textures.get(k).getSourceImage();
      out.push(im.getContext('2d').getImageData(0, 0, W, H).data);
    }
    return out;
  }
  function base(armor) {
    if (!cache['b:' + armor]) cache['b:' + armor] = frames(armor, '', '', 'sword');
    return cache['b:' + armor];
  }

  // Extract the overlay layer as the set of pixels that change when the item is worn.
  function extract(baseFrames, fullFrames) {
    const ovs = [];
    let minx = W, miny = H, maxx = -1, maxy = -1;
    for (let f = 0; f < KEYS.length; f++) {
      const b = baseFrames[f], fu = fullFrames[f];
      const ov = new Uint8ClampedArray(W * H * 4);
      for (let p = 0; p < W * H; p++) {
        const o = p * 4;
        if (fu[o] !== b[o] || fu[o + 1] !== b[o + 1] || fu[o + 2] !== b[o + 2] || fu[o + 3] !== b[o + 3]) {
          var rr = 0, rg = 0, rb = 0, ra = 0;
          if (b[o + 3] === 0) {
            // gear over empty background: the reference pixel is the gear pixel.
            // Skip sub-pixel antialias fringes (alpha 1-2/255) - they are invisible
            // and would leave a fringe artefact when composited over other armors.
            rr = fu[o]; rg = fu[o + 1]; rb = fu[o + 2]; ra = fu[o + 3] >= 3 ? fu[o + 3] : 0;
          } else if (b[o + 3] === 255 || fu[o + 3] === 255) {
            // opaque body pixel: the gear pixel composites to the reference pixel.
            // Ignore rounding-size differences (<= 3/255) from antialias fringes.
            var dm = Math.max(Math.abs(fu[o] - b[o]), Math.abs(fu[o + 1] - b[o + 1]), Math.abs(fu[o + 2] - b[o + 2]), Math.abs(fu[o + 3] - b[o + 3]));
            if (dm > 3) { rr = fu[o]; rg = fu[o + 1]; rb = fu[o + 2]; ra = 255; }
          } else {
            // semi-transparent body pixel (hair outline, soft edge): un-blend the
            // gear layer so that overlay-over-base reproduces the reference pixel
            var ba = b[o + 3] / 255, fa = fu[o + 3] / 255;
            if (fa - ba >= 0.02) {
              var oa = (fa - ba) / (1 - ba);
              rr = Math.max(0, Math.min(255, Math.round((fu[o] * fa - b[o] * ba * (1 - oa)) / oa)));
              rg = Math.max(0, Math.min(255, Math.round((fu[o + 1] * fa - b[o + 1] * ba * (1 - oa)) / oa)));
              rb = Math.max(0, Math.min(255, Math.round((fu[o + 2] * fa - b[o + 2] * ba * (1 - oa)) / oa)));
              ra = Math.round(oa * 255);
            }
          }
          if (ra === 0) continue;
          ov[o] = rr; ov[o + 1] = rg; ov[o + 2] = rb; ov[o + 3] = ra;
          const x = p % W, y = (p / W) | 0;
          if (x < minx) minx = x; if (x > maxx) maxx = x;
          if (y < miny) miny = y; if (y > maxy) maxy = y;
        }
      }
      ovs.push(ov);
    }
    return { ovs, minx, miny, maxx, maxy };
  }

  function makeAtlas(ovs, minx, miny, maxx, maxy) {
    const fw = maxx - minx + 1, fh = maxy - miny + 1, cw = fw + PAD, ch = fh + PAD;
    const c = document.createElement('canvas');
    c.width = COLS * cw; c.height = ROWS * ch;
    const ctx = c.getContext('2d');
    const img = ctx.createImageData(c.width, c.height);
    const cover = [];
    ovs.forEach((ov, i) => {
      const rx = (i % COLS) * cw, ry = ((i / COLS) | 0) * ch;
      let n = 0;
      for (let y = 0; y < fh; y++) for (let x = 0; x < fw; x++) {
        const s = ((y + miny) * W + (x + minx)) * 4;
        if (ov[s + 3] === 0) continue;
        n++;
        const d = ((ry + y) * c.width + (rx + x)) * 4;
        img.data[d] = ov[s]; img.data[d + 1] = ov[s + 1]; img.data[d + 2] = ov[s + 2]; img.data[d + 3] = ov[s + 3];
      }
      cover.push(n);
    });
    ctx.putImageData(img, 0, 0);
    return { canvas: c, fw, fh, cover };
  }

  // Composite the extracted overlay over an armor's base frames and compare to
  // the reference frames with the item worn. Returns mismatch pixel count.
  function verify(armor, helmet, acc, ovs, minx, miny) {
    const b = base(armor);
    const fu = frames(armor, helmet, acc, 'sword');
    let bad = 0, maxd = 0;
    for (let f = 0; f < KEYS.length; f++) {
      const bf = b[f], ff = fu[f], ov = ovs[f];
      for (let p = 0; p < W * H; p++) {
        const o = p * 4;
        // ov is a full-frame overlay (same 128x160 layout as the hero frames)
        const oa = ov[o + 3] / 255;
        if (oa === 0) {
          for (let k = 0; k < 4; k++) { const dd = Math.abs(bf[o + k] - ff[o + k]); if (dd > 1) { bad++; break; } }
          continue;
        }
        or = ov[o]; og = ov[o + 1]; ob = ov[o + 2];
        const ba = bf[o + 3] / 255;
        const ra = oa + ba * (1 - oa);
        let rr, rg, rb;
        if (ra === 0) { rr = rg = rb = 0; } else {
          rr = (or * oa + bf[o] * ba * (1 - oa)) / ra;
          rg = (og * oa + bf[o + 1] * ba * (1 - oa)) / ra;
          rb = (ob * oa + bf[o + 2] * ba * (1 - oa)) / ra;
        }
        const da = Math.abs(ra * 255 - ff[o + 3]);
        const d = Math.max(da, Math.abs(rr - ff[o]), Math.abs(rg - ff[o + 1]), Math.abs(rb - ff[o + 2]));
        if (d > 2) { bad++; if (d > maxd) maxd = d; }
      }
    }
    return { bad, maxd };
  }

  // ---------------------------------------------------------------- custom art
  // Warden Heart (Stage 22 legendary accessory) has no art in the reference.
  // It is drawn here on transparent overlay canvases in the reference style:
  // a dark iron ember-cage amulet with a molten core and a small flame crown,
  // anchored at the same neck/chest points as the reference pendant.
  const OL = '#2e1f1c';
  function drawHeart(key) {
    const ph = window.HERO_POSE[key] || { ub: 0, lean: 0, side: false, mir: false };
    const c = document.createElement('canvas');
    c.width = W; c.height = H;
    const ctx = c.getContext('2d');
    const S = 4, side = !!ph.side, mir = !!ph.mir, ub = ph.ub || 0, lean = ph.lean || 0;
    const sx = (x, y) => x + (side ? lean * Math.max(0, Math.min(1.5, (28.5 - y) / 10)) : 0);
    const P = (x, y) => [(mir ? 32 - sx(x, y) : sx(x, y)) * S, (y + ub) * S];
    const poly = (col, pts, a) => {
      ctx.globalAlpha = a === undefined ? 1 : a; ctx.fillStyle = col; ctx.beginPath();
      pts.forEach((p, i) => { const q = P(p[0], p[1]); if (i) ctx.lineTo(q[0], q[1]); else ctx.moveTo(q[0], q[1]); });
      ctx.closePath(); ctx.fill(); ctx.globalAlpha = 1;
    };
    const circ = (col, x, y, r, a) => {
      ctx.globalAlpha = a === undefined ? 1 : a; ctx.fillStyle = col;
      const q = P(x, y); ctx.beginPath(); ctx.arc(q[0], q[1], r * S, 0, Math.PI * 2); ctx.fill(); ctx.globalAlpha = 1;
    };
    const line = (col, x1, y1, x2, y2, w, a) => {
      ctx.globalAlpha = a === undefined ? 1 : a; ctx.strokeStyle = col; ctx.lineWidth = w * S; ctx.lineCap = 'round';
      const q1 = P(x1, y1), q2 = P(x2, y2); ctx.beginPath(); ctx.moveTo(q1[0], q1[1]); ctx.lineTo(q2[0], q2[1]); ctx.stroke(); ctx.globalAlpha = 1;
    };
    const IRON = '#5a4a44', IRON_HI = '#a8968c', EMBER = '#ff7a2e', EMBER_MID = '#ffb347', EMBER_HOT = '#fff0b8';
    const dirn = ph.dir || 'down';
    if (dirn === 'down') {
      // iron chain
      line('#3e2f2a', 13.2, 17.9, 16, 20.4, 0.62, 0.95); line('#3e2f2a', 18.8, 17.9, 16, 20.4, 0.62, 0.95);
      line('#6a5850', 13.4, 18.0, 15.9, 20.2, 0.28, 0.7);
      // flame crown above the cage
      poly(EMBER, [[15.0, 20.2], [16.0, 18.3], [17.0, 20.2]], 1);
      poly(EMBER_MID, [[15.5, 20.0], [16.0, 19.0], [16.5, 20.0]], 1);
      // iron cage
      circ(OL, 16, 21.6, 2.95, 0.95); circ(IRON, 16, 21.6, 2.6, 1); circ('#3b2e2a', 16, 21.6, 2.05, 1);
      // molten core
      circ(EMBER, 16, 21.6, 1.75, 1); circ(EMBER_MID, 16, 21.8, 1.25, 1); circ(EMBER_HOT, 15.8, 21.4, 0.62, 1);
      // cage claws + highlight
      line(IRON_HI, 13.7, 20.1, 14.6, 19.8, 0.5, 0.85); line(IRON_HI, 17.4, 19.8, 18.3, 20.1, 0.5, 0.85);
      line('#3b2e2a', 14.4, 21.0, 14.9, 22.6, 0.42, 0.9);
      line(EMBER_MID, 16, 23.2, 16, 23.9, 0.5, 0.85);
      circ('#ffe0a8', 14.1, 23.0, 0.3, 0.8); circ('#ffd27a', 18.0, 20.2, 0.3, 0.8);
    } else if (dirn === 'up') {
      line('#3e2f2a', 14.6, 17.9, 16, 18.9, 0.55, 0.9); line('#3e2f2a', 17.4, 17.9, 16, 18.9, 0.55, 0.9);
      circ(OL, 16, 19.8, 2.4, 0.9); circ(IRON, 16, 19.8, 2.05, 1); circ('#3b2e2a', 16, 19.8, 1.5, 1);
      circ('#e8642a', 16, 19.8, 1.15, 1); circ(EMBER_MID, 16, 19.9, 0.7, 1); circ(EMBER_HOT, 15.8, 19.6, 0.35, 1);
      line(IRON_HI, 14.3, 18.6, 15.0, 18.4, 0.45, 0.8);
    } else {
      // side facing right; mirrored automatically for left
      line('#3e2f2a', 15.6, 18.0, 18.0, 20.4, 0.6, 0.95);
      line('#6a5850', 15.9, 18.2, 17.8, 20.1, 0.26, 0.7);
      poly(EMBER, [[17.2, 20.2], [18.2, 18.5], [19.2, 20.2]], 1);
      poly(EMBER_MID, [[17.6, 20.0], [18.2, 19.1], [18.8, 20.0]], 1);
      circ(OL, 18.4, 21.6, 2.75, 0.95); circ(IRON, 18.4, 21.6, 2.4, 1); circ('#3b2e2a', 18.4, 21.6, 1.9, 1);
      circ(EMBER, 18.4, 21.6, 1.6, 1); circ(EMBER_MID, 18.4, 21.8, 1.15, 1); circ(EMBER_HOT, 18.2, 21.4, 0.58, 1);
      line(IRON_HI, 16.4, 20.1, 17.2, 19.8, 0.48, 0.85); line('#3b2e2a', 17.0, 21.0, 17.5, 22.5, 0.4, 0.9);
      circ('#ffe0a8', 20.6, 23.0, 0.28, 0.8);
    }
    return c.getContext('2d').getImageData(0, 0, W, H).data;
  }

  // ---------------------------------------------------------------- main entry
  window.__gear = {
    keys: KEYS,
    // Bake one reference item for one armor and save its atlas + meta entry.
    async bakeArmor(id, slot, armor) {
      const helmet = slot === 'helmet' ? id : '', acc = slot === 'accessory' ? id : '';
      const ex = extract(base(armor), frames(armor, helmet, acc, 'sword'));
      const at = makeAtlas(ex.ovs, ex.minx, ex.miny, ex.maxx, ex.maxy);
      let zero = 0, mn = 1e9, mx = 0;
      for (const n of at.cover) { if (n === 0) zero++; if (n < mn) mn = n; if (n > mx) mx = n; }
      const blob = await new Promise(res => at.canvas.toBlob(res, 'image/png'));
      const saved = await save('godot/assets/tex/gear/' + armor + '/' + id + '.png', blob);
      const meta = { fw: at.fw, fh: at.fh, ox: ex.minx, oy: ex.miny, cols: COLS, rows: ROWS, pad: PAD, count: KEYS.length, source: 'reference' };
      await saveMeta(armor, id, meta);
      const r = verify(armor, helmet, acc, ex.ovs, ex.minx, ex.miny);
      const msg = armor + '/' + id + ' bbox ' + at.fw + 'x' + at.fh + '@' + ex.minx + ',' + ex.miny + ' cover ' + mn + '-' + mx + ' zero ' + zero + ' verify ' + r.bad + '/' + Math.round(r.maxd) + ' -> ' + saved;
      await log('BAKE ' + msg);
      return msg;
    },

    // Bake one reference item for every armor. Returns the status lines.
    async bake(id, slot) {
      const out = [];
      for (const a of ['tunic', 'leather', 'barkmail', 'tidal_mail']) out.push(await this.bakeArmor(id, slot, a));
      return out;
    },

    // Bake the custom Warden Heart overlay from transparent canvases.
    async bakeHeart() {
      const ovs = []; let minx = W, miny = H, maxx = -1, maxy = -1;
      for (const k of KEYS) {
        const ov = drawHeart(k);
        for (let p = 0; p < W * H; p++) {
          if (ov[p * 4 + 3] === 0) continue;
          const x = p % W, y = (p / W) | 0;
          if (x < minx) minx = x; if (x > maxx) maxx = x; if (y < miny) miny = y; if (y > maxy) maxy = y;
        }
        ovs.push(ov);
      }
      const at = makeAtlas(ovs, minx, miny, maxx, maxy);
      let zero = 0, mn = 1e9, mx = 0;
      for (const n of at.cover) { if (n === 0) zero++; if (n < mn) mn = n; if (n > mx) mx = n; }
      const blob = await new Promise(res => at.canvas.toBlob(res, 'image/png'));
      const saved = await save('godot/assets/tex/gear/common/warden_heart.png', blob);
      const meta = { fw: at.fw, fh: at.fh, ox: minx, oy: miny, cols: COLS, rows: ROWS, pad: PAD, count: KEYS.length, source: 'custom' };
      await saveMeta('common', 'warden_heart', meta);
      const msg = 'warden_heart ' + JSON.stringify(meta) + ' size ' + at.canvas.width + 'x' + at.canvas.height + ' cover min ' + mn + ' max ' + mx + ' zero ' + zero + ' -> ' + saved;
      await log('BAKE ' + msg);
      return { meta, msg };
    },
  };
  return 'gear baker ready: ' + KEYS.length + ' keys';
})();
