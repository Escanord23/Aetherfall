/* =====================================================================================
   AETHERFALL - STAGE 17: BOSS & MONSTER IDENTITY UPGRADE
   Loaded after Stage 16. It polishes the existing monsters and both existing bosses.
   No new region, boss, quest, map, save field or progression track is added.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallStage17) return; window.__aetherfallStage17 = true;
  const P = Game.prototype, TAU = Math.PI * 2, PI = Math.PI, ADD = Phaser.BlendModes.ADD;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

  const prevCreate = P.create;
  const prevUpdate = P.update;
  const prevUpdateEnemy = P.updateEnemy;
  const prevUpdateEnemyAnim = P.updateEnemyAnim;
  const prevAttack = P.attack;
  const prevHitEnemy = P.hitEnemy;
  const prevKillEnemy = P.killEnemy;
  const prevGloomPhase = P.gloomPhase;
  const prevGloomSlam = P.gloomSlam;
  const prevGloomBloom = P.gloomBloom;
  const prevWardenPhase = P.wardenPhase;
  const prevWardenSlam = P.wardenSlam;
  const prevElemImpact = P.elemImpact;
  const prevSpawnShot = P.spawnShot;

  /* ---------- 1. SHARED COMBAT / VISUAL HELPERS ---------- */
  // Light steering separation: keeps pack enemies readable and stops them stacking into one blob.
  function s17Steer(scene, e, ang, speed) {
    let vx = Math.cos(ang) * speed, vy = Math.sin(ang) * speed;
    const es = scene.enemies ? scene.enemies.getChildren() : null;
    if (es && es.length > 1) {
      for (let i = 0; i < es.length; i++) {
        const o = es[i]; if (o === e || !o.active || o.dying) continue;
        const dx = e.x - o.x, dy = e.y - o.y, dd = Math.hypot(dx, dy), min = (e.r || 10) + (o.r || 10) + 9;
        if (dd > 0.01 && dd < min) { const k = (min - dd) / min; vx += dx / dd * k * speed * 1.5; vy += dy / dd * k * speed * 1.5; }
      }
      const m = Math.hypot(vx, vy), max = speed * 1.2;
      if (m > max) { vx *= max / m; vy *= max / m; }
    }
    return [vx, vy];
  }

  P.s17Impact = function (x, y, col, size, time) {
    size = size || 1; const t = time || this.time.now;
    if (this.fxAnim) {
      this.fxAnim(t, { tex: 'fx_ring_soft', tint: col, add: true, depth: 3.35, x, y, sx0: 0.12 * size, sx1: 0.62 * size, a: 0.56, dur: 320, fin: 0.24, fp: 1.3 });
      this.fxAnim(t, { tex: 'fx_ring_soft', tint: 0xffffff, add: true, depth: 3.36, x, y, sx0: 0.06 * size, sx1: 0.28 * size, a: 0.4, dur: 220, delay: 35, fin: 0.3, fp: 1.3 });
    }
    if (this.fxPart) {
      const n = Math.round(5 * size);
      for (let i = 0; i < n; i++) {
        const a = Math.random() * TAU, v = 34 + Math.random() * 48;
        this.fxPart({ tex: 'emb_dot', x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 14, drag: 2.4, life: 280 + Math.random() * 200, sz0: 5 + Math.random() * 2, sz1: 1, col, a0: 0.68, dep: 926 });
      }
    }
  };

  P.s17EnemyFx = function (e, time) {
    const T = TYPES[e.type]; if (!T || T.boss || !e.active || e.dying) return;
    const dir = e.flipX ? -1 : 1;
    // Impact dust at the start of every lunge/dash.
    if (e.state === 'lunge' && e.s17LungeFx !== e.s17LungeAt) {
      e.s17LungeFx = e.s17LungeAt || 0;
      if (this.dustBurst) this.dustBurst(e.x - dir * 5, e.y + T.r * 0.72, e.el === 'wind' ? 0xbfe8d0 : 0x9b8a6a, 4);
    }
    // Small recoil puff when a spitter fires.
    if (e.s17ShotAt && e.s17ShotFx !== e.s17ShotAt) {
      e.s17ShotFx = e.s17ShotAt;
      if (this.dustBurst) this.dustBurst(e.x + dir * 7, e.y + 4, 0x9b8a6a, 2);
    }
  };

  /* ---------- 2. REGULAR MONSTER AI: FOUR DISTINCT ROLES ---------- */
  // Keeps every stat, damage number, cooldown window, hitbox and drop from TYPES.
  P.updateEnemy = function (e, time) {
    const T = TYPES[e.type];
    if (!T || T.boss || e.dying) return prevUpdateEnemy.call(this, e, time);
    const p = this.player;
    if (time >= e.thinkAt) {
      e.thinkAt = time + 60 + ((e.ph * 7) | 0) % 40;
      e.d = Phaser.Math.Distance.Between(e.x, e.y, p.x, p.y); e.a = Phaser.Math.Angle.Between(e.x, e.y, p.x, p.y);
    }
    const d = e.d, a = e.a;
    if (time < e.stun) return;
    const vuln = time > this.invulUntil && time >= this.dodgeUntil;
    const spd = e.spd * (time < e.slowUntil ? 0.5 : 1) * (e.el === 'wind' ? 1.1 : 1);
    const go = (ang, s) => { const v = s17Steer(this, e, ang, s); e.setVelocity(v[0], v[1]); };
    const stop = () => { e.setVelocity(0, 0); };
    const startWindup = () => {
      e.state = 'windup'; e.until = time + T.wind; e.aim = a; stop(); Sfx.warn();
      e.s17WAt = time; e.s17WDur = T.wind;
      this.popup(e.x, e.y - e.r - 14, '!', '#ff4040', 18);
    };
    switch (e.state) {
      case 'idle': {
        if (d < T.detect) {
          e.state = 'chase'; e.s17StrafeAt = time + 500 + Math.random() * 900; e.s17FeintAt = time + 1400 + Math.random() * 1200;
          if (!e.seen) { e.seen = true; this.popup(e.x, e.y - e.r - 14, '!', '#ffd54a', 14); }
          break;
        }
        if (time > (e.until || 0)) {
          const w = Math.random() < 0.5, r = Math.random() * TAU;
          e.wx = w ? Math.cos(r) * 14 : 0; e.wy = w ? Math.sin(r) * 14 : 0; e.until = time + Phaser.Math.Between(900, 1800);
        }
        e.setVelocity(e.wx || 0, e.wy || 0);
        break;
      }
      case 'chase': {
        if (d > T.detect + 80) { e.state = 'idle'; e.until = time + 500; break; }
        if (e.type === 'slime') {
          /* Slime: rhythmic hop-settle pursuit. It moves in short bounds, never a constant glide. */
          if (d < T.trig && time > e.cd) { startWindup(); break; }
          const cyc = ((time + (e.ph || 0) * 900) % 620) / 620, hop = cyc < 0.42;
          e.s17Hop = hop;
          go(a, spd * (hop ? 1.85 : 0.1));
          if (d < e.r + 8 && vuln) this.hurtPlayer(time, e, e.touch);
        } else if (e.type === 'spitter') {
          /* Spitter: keeps its lane, strafes at range, backpedals when crowded and scoots after firing. */
          if (time > (e.s17StrafeAt || 0)) { e.s17StrafeAt = time + 1200 + Math.random() * 1000; e.dir = Math.random() < 0.5 ? -1 : 1; }
          if (time > e.cd && d < T.keepMax + 40) { startWindup(); break; }
          let ang = a, mul = 1;
          if (d < T.keepMin + 20) { ang = a + PI + (e.dir || 1) * 0.38; mul = 1.08; }
          else if (d > T.keepMax) { ang = a; mul = 1; }
          else { ang = a + (e.dir || 1) * 1.42; mul = 0.72; }
          go(ang, spd * mul);
          if (d < e.r + 8 && vuln) this.hurtPlayer(time, e, e.touch);
        } else if (e.type === 'dasher') {
          /* Dasher: wide flanking orbit, a sideways feint, then a short spring lunge and a hit-and-run retreat. */
          if (time > (e.s17StrafeAt || 0)) { e.s17StrafeAt = time + 1300 + Math.random() * 1000; e.dir = Math.random() < 0.5 ? -1 : 1; }
          if (d < T.trig && time > e.cd) { startWindup(); break; }
          if (time > (e.s17FeintAt || 0) && d > 125 && d < 215 && time > e.cd - 550) {
            e.state = 'feint'; e.until = time + 230; e.s17FeintAim = a + (e.dir || 1) * 1.65; e.s17FeintAt = time + 2300 + Math.random() * 1700;
            const sp = spd * 1.65; e.setVelocity(Math.cos(e.s17FeintAim) * sp, Math.sin(e.s17FeintAim) * sp); break;
          }
          if (d > 215) go(a, spd);
          else if (d < 95) go(a + PI * 0.8 * (e.dir || 1), spd * 0.92);
          else go(a + (e.dir || 1) * clamp((d - 115) / 90, 0.35, 1.2), spd);
          if (d < e.r + 8 && vuln) this.hurtPlayer(time, e, e.touch);
        } else {
          /* Brute: steady, heavy approach with a deliberate stop before each ground slam. */
          if (d < T.trig && time > e.cd) { startWindup(); break; }
          if (d < e.r + 8 && vuln) this.hurtPlayer(time, e, e.touch);
          go(a, spd);
        }
        break;
      }
      case 'feint':
        if (time >= e.until) { e.state = 'chase'; e.cd = Math.max(e.cd, time + 220); e.s17StrafeAt = time + 650; }
        break;
      case 'windup': {
        stop();
        if (time < e.until - 150) e.aim = a;
        e.setTint(0xff6a5a);
        if (time >= e.until) {
          e.clearTint(); e.s17AtkAt = time;
          if (T.ranged) { this.shoot(e); e.state = 'recover'; e.until = time + T.rec; e.cd = time + T.fireCd + Math.random() * 400; e.s17ShotAt = time; }
          else if (T.slam) { this.slam(e, time); e.state = 'recover'; e.until = time + T.rec; }
          else { e.state = 'lunge'; e.until = time + T.ms; e.s17LungeAt = time; e.setVelocity(Math.cos(e.aim) * T.lspd, Math.sin(e.aim) * T.lspd); }
        }
        break;
      }
      case 'lunge':
        if (d < e.r + 12 && vuln) this.hurtPlayer(time, e, e.dmg);
        if (time >= e.until) { e.state = 'recover'; e.until = time + T.rec; e.setVelocity(0, 0); }
        break;
      case 'recover':
        stop();
        if (time >= e.until) {
          e.cd = time + 400; // same end-of-recovery cooldown as the original enemy loop
          if (e.type === 'dasher') { e.state = 'retreat'; e.until = time + 500; }
          else if (e.type === 'spitter' && d < 120) { e.state = 'retreat'; e.until = time + 260; }
          else { e.state = 'chase'; e.until = time + 500; }
        }
        break;
      case 'retreat':
        if (e.type === 'spitter' && time > (e.s17StrafeAt || 0)) { e.s17StrafeAt = time + 900 + Math.random() * 700; e.dir = Math.random() < 0.5 ? -1 : 1; }
        go(a + PI + (e.type === 'spitter' ? (e.dir || 1) * 0.35 : 0), spd * 1.15);
        if (time >= e.until) { e.state = 'chase'; e.until = time + 500; }
        break;
      default: e.state = 'chase';
    }
  };

  /* ---------- 3. REGULAR MONSTER REACTIONS + HIT / DEATH POLISH ---------- */
  P.updateEnemyAnim = function (e, time) {
    if (!e || !e.active || e.dying || !e.type || !TYPES[e.type] || TYPES[e.type].boss) return prevUpdateEnemyAnim.call(this, e, time);
    prevUpdateEnemyAnim.call(this, e, time);
    if (e.active) this.s17EnemyFx(e, time);
  };

  P.hitEnemy = function (e, a, dmg, time, big, el, o) {
    // Both bosses cannot be damaged while changing phase: the transition is a readable, fair beat.
    if (e && e.type === 'gloomroot' && e.state === 'phase') {
      if (time > (e.s17PhaseMsgAt || 0)) { e.s17PhaseMsgAt = time + 500; this.popup(e.x, e.y - 86, 'IMMOVABLE', '#e6d6ff', 12); }
      return;
    }
    const nonBoss = e && e.type && TYPES[e.type] && !TYPES[e.type].boss && !e.dying;
    const r = prevHitEnemy.apply(this, arguments);
    if (nonBoss && e.active && !e.dying && big && time > (e.s17HitFxAt || 0)) {
      e.s17HitFxAt = time + 120;
      if (this.fxPart) this.fxPart({ tex: 'emb_streak', x: e.x, y: e.y, vx: Math.cos(a) * 72, vy: Math.sin(a) * 72, drag: 3, rot: a, life: 150, sz0: 15, sz1: 23, col: EL[el].col, a0: 0.52, dep: 926 });
    }
    return r;
  };

  P.killEnemy = function (e) {
    const nonBoss = e && e.type && TYPES[e.type] && !TYPES[e.type].boss && !e.dying;
    const r = prevKillEnemy.call(this, e);
    if (nonBoss && e.active && this.dustBurst) this.dustBurst(e.x, e.y + 6, 0x9b8a6a, e.type === 'brute' ? 7 : 3);
    return r;
  };

  /* ---------- 4. BOSS TELEGRAPHS, PHASE TRANSITIONS AND IMPACT EFFECTS ---------- */
  P.gloomPhase = function (e, time, n, stop) {
    // Clear old earth hazards before the new phase ring is created, so the transition is safe and readable.
    if (this.hazards) for (let i = this.hazards.length - 1; i >= 0; i--) { const h = this.hazards[i]; if (h.el === 'earth' && !h.wd) this.hazards.splice(i, 1); }
    prevGloomPhase.call(this, e, time, n, stop);
    e.s17PhaseAt = time; e.s17PhaseN = n;
    this.s17Impact(e.x, e.y + 8, n === 3 ? 0xff7ae0 : 0xd28aff, 1.5, time);
  };

  P.gloomSlam = function (e, time) {
    prevGloomSlam.call(this, e, time);
    this.s17Impact(e.x, e.y + 8, e.p3 ? 0xff8ae8 : e.p2 ? 0xd59aff : 0xd28aff, 1.15, time);
  };

  P.gloomBloom = function (e, time) {
    prevGloomBloom.call(this, e, time);
    this.s17Impact(e.x, e.y + 8, 0xff9af2, 1.45, time);
  };

  P.wardenPhase = function (e, time, n, stop) {
    prevWardenPhase.call(this, e, time, n, stop);
    e.s17PhaseAt = time; e.s17PhaseN = n;
    this.s17Impact(e.x, e.y + 8, n === 3 ? 0xffd27a : 0xff8a3a, 1.55, time);
  };

  P.wardenSlam = function (e, time) {
    prevWardenSlam.call(this, e, time);
    const ix = e.x + Math.cos(e.aim) * 38, iy = e.y + 10 + Math.sin(e.aim) * 38;
    this.s17Impact(ix, iy, e.p3 ? 0xffd27a : 0xff7a2a, 1.3, time);
  };

  // Crisp muzzle flash on every projectile (short and small so dense patterns stay readable).
  P.spawnShot = function (x, y, ang, sp, life, dmg, el, extra, off) {
    const s = prevSpawnShot.apply(this, arguments);
    if (s && this.fxAnim) {
      const col = EL[el] ? EL[el].col : 0xffffff, boss = !!(extra && extra.boss);
      this.fxAnim(this.time.now, { tex: 'fx_ring_soft', tint: col, add: el !== 'earth', depth: 924, x: s.x, y: s.y, sx0: 0.05, sx1: boss ? 0.22 : 0.15, a: 0.46, dur: 130, fin: 0.38, fp: 1.3 });
    }
    return s;
  };

  // Strong-hit elemental impacts get one extra white core flash for weight, without flooding the screen.
  P.elemImpact = function (x, y, el, power, ang) {
    prevElemImpact.apply(this, arguments);
    if (power > 1.1 && this.fxAnim) this.fxAnim(this.time.now, { tex: 'fx_ring_soft', tint: 0xffffff, add: true, depth: 929, x, y: y - 6, sx0: 0.05, sx1: 0.16, a: 0.42, dur: 120, fin: 0.4, fp: 1.4 });
  };

  /* ---------- 5. ON-FRAME PRESENTATION: COUNTDOWN ARCS, PHASE RINGS, BOSS TRAILS ---------- */
  P.s17DrawWarn = function (time) {
    const g = this.s17G; if (!g) return;
    const es = this.enemies ? this.enemies.getChildren() : null; if (!es) return;
    for (let i = 0; i < es.length; i++) {
      const e = es[i]; if (!e.active || e.dying || !e.type) continue;
      const T = TYPES[e.type]; if (!T) continue;
      const isBoss = !!T.boss;
      if (e.state === 'windup') {
        const dur = Math.max(1, e.s17WDur || (e.until - time) || T.wind || 600);
        const k = clamp((time - (e.s17WAt || time)) / dur, 0, 1);
        const col = k < 0.55 ? 0xffe08a : k < 0.82 ? 0xffb05a : 0xff6a4a;
        const rad = e.r + (isBoss ? 23 : 9) + 2 * Math.sin(time / 70);
        g.lineStyle(isBoss ? 3 : 2, col, 0.32 + 0.48 * k);
        g.beginPath(); g.arc(e.x, e.y + (isBoss ? 8 : 2), rad, -PI / 2, -PI / 2 + TAU * (1 - k * 0.94), false); g.strokePath();
        if (isBoss) {
          g.lineStyle(1.4, 0xfff0d0, 0.18 + 0.3 * k).strokeCircle(e.x, e.y + 8, rad + 7 + 2 * Math.sin(time / 90));
          g.fillStyle(col, 0.7).fillCircle(e.x + Math.cos(-PI / 2 + TAU * (1 - k * 0.94)) * rad, e.y + 8 + Math.sin(-PI / 2 + TAU * (1 - k * 0.94)) * rad, isBoss ? 3.3 : 2.2);
        }
      }
    }
  };

  P.s17Update = function (time, delta) {
    const g = this.s17G; if (!g) return; g.clear();
    if (this.dead || UI.open) return;
    if (this.enemies) {
      const es = this.enemies.getChildren();
      for (let i = 0; i < es.length; i++) {
        const e = es[i]; if (!e.active || e.dying) continue;
        if (e.state === 'windup' && e.s17WState !== 'windup') { e.s17WAt = time; e.s17WDur = Math.max(1, e.until - time); }
        e.s17WState = e.state === 'windup' ? 'windup' : '';
      }
    }
    this.s17DrawWarn(time);
    const b = this.boss;
    if (!b || !b.active || b.dying) return;
    // Boss turn/chase dust keeps large bodies grounded on every step.
    if ((b.state === 'chase' || b.state === 'emerge') && time > (b.s17StepAt || 0)) {
      const sp = b.body ? Math.hypot(b.body.velocity.x, b.body.velocity.y) : 0;
      if (sp > 6) {
        b.s17StepAt = time + (b.type === 'ashenwarden' ? 170 : 240);
        if (this.fxPart) this.fxPart({ tex: 'lf_soft', add: false, x: b.x + Phaser.Math.Between(-8, 8), y: b.y + (b.type === 'ashenwarden' ? 52 : 40), vx: Phaser.Math.Between(-10, 10), vy: -5, drag: 2, life: 420, sz0: 0.35, sz1: 0.95, col: b.type === 'ashenwarden' ? 0x6a4a3a : 0x8a7a5a, a0: 0.26, dep: 923 });
      }
    }
    // Smooth phase change: three soft expanding rings and a few motes over the first second.
    if (b.s17PhaseAt && time >= b.s17PhaseAt && time - b.s17PhaseAt < 1100) {
      if (time > (b.s17PhaseFxAt || 0)) {
        b.s17PhaseFxAt = time + 280;
        const pn = b.s17PhaseN || (b.p3 ? 3 : 2);
        const col = b.type === 'ashenwarden' ? (pn === 3 ? 0xffd27a : 0xff8a3a) : (pn === 3 ? 0xff7ae0 : 0xd28aff);
        if (this.fxAnim) this.fxAnim(time, { tex: 'fx_ring_soft', tint: col, add: true, depth: 3.3, x: b.x, y: b.y + 8, sx0: 0.35, sx1: 1.3, a: 0.46, dur: 420, fin: 0.25 });
        if (this.fxPart) for (let i = 0; i < 4; i++) { const a = Math.random() * TAU; this.fxPart({ tex: 'emb_dot', x: b.x + Math.cos(a) * 20, y: b.y + 8 + Math.sin(a) * 14, vx: Math.cos(a) * 42, vy: Math.sin(a) * 28 - 12, drag: 2, life: 420, sz0: 5, sz1: 1, col, a0: 0.68, dep: 926 }); }
      }
    }
    // Ashen Warden rush: a short trail of fading furnace afterimages.
    if (b.type === 'ashenwarden' && b.wdReady && b.state === 'rush' && time > (b.s17TrailAt || 0)) {
      b.s17TrailAt = time + 52;
      const im = this.add.image(b.x, b.y, b.texture.key).setScale(b.scaleX, b.scaleY).setFlipX(b.flipX).setAlpha(0.28).setTint(0xff8a2a).setDepth(b.y - 0.4);
      this.tweens.add({ targets: im, alpha: 0, duration: 210, onComplete: () => { if (im.active) im.destroy(); } });
    }
    // Gloomroot burrow/emerge: soil puffs at the hole so the travel read is clear.
    if (b.type === 'gloomroot' && b.glReady && (b.state === 'burrow' || b.state === 'emerge') && time > (b.s17SoilAt || 0)) {
      b.s17SoilAt = time + 90;
      const tx = b.state === 'burrow' && b.glBurrowTo ? b.glBurrowTo.x : b.x, ty = b.state === 'burrow' && b.glBurrowTo ? b.glBurrowTo.y + 8 : b.y + 8;
      if (this.fxPart) this.fxPart({ tex: 'lf_soft', add: false, x: tx + Phaser.Math.Between(-14, 14), y: ty + Phaser.Math.Between(-4, 4), vx: Phaser.Math.Between(-14, 14), vy: -Phaser.Math.FloatBetween(8, 22), drag: 2, life: 420, sz0: 0.35, sz1: 1.05, col: 0x8a6a48, a0: 0.38, dep: 923 });
    }
  };

  /* ---------- 6. HOOKS INTO CREATE / UPDATE ---------- */
  // Register the faint weapon swing ghost so it is re-anchored after the animation frame advances, exactly like the worn weapon.
  P.attack = function (time) {
    prevAttack.call(this, time);
    const wk = this.wpKey(); if (wk === 'sword') return;
    const sws = this.children.list.filter(o => o.active && o.texture && o.texture.key === wk && Math.abs(o.alpha - 0.45) < 0.01 && !o.getData('s17Swing'));
    for (let i = 0; i < sws.length; i++) { sws[i].setData('s17Swing', 1); this.s17Swings.push(sws[i]); }
  };

  P.s17Post = function () {
    const arr = this.s17Swings; if (!arr || !arr.length) return;
    const p = this.player, hp = window.HERO_POSE || {};
    for (let i = arr.length - 1; i >= 0; i--) {
      const sw = arr[i];
      if (!sw.active) { arr.splice(i, 1); continue; }
      const ph = hp[p.texture.key];
      if (ph && ph.gripX !== undefined) sw.setPosition(p.x + (ph.gripX * 4 - p.displayOriginX) * p.scaleX, p.y + (ph.gripY * 4 - p.displayOriginY) * p.scaleY).setDepth(p.y + 2);
    }
  };

  P.create = function () {
    prevCreate.call(this);
    this.s17G = this.add.graphics().setDepth(4.6);
    this.s17After = []; this.s17Swings = [];
    this.events.on('postupdate', this.s17Post);
    this.events.once('shutdown', () => { this.events.off('postupdate', this.s17Post); this.s17Swings = []; });
  };

  P.update = function (time, delta) {
    prevUpdate.call(this, time, delta);
    this.s17Update(time, delta);
    this.s17Post(); // keep the swing ghost on the hand even before the render step
  };

  /* ---------- 7. INTROSPECTION (no gameplay effect) ---------- */
  const flow = window.AetherfallFlow;
  if (flow) {
    const desc = Object.getOwnPropertyDescriptor(flow, 'state');
    if (desc && desc.get) {
      Object.defineProperty(flow, 'state', { configurable: true, get() {
        const s = desc.get.call(flow), sc = GAME && GAME.scene ? GAME.scene.getScene('Game') : null;
        if (s && sc) {
          const es = sc.enemies ? sc.enemies.getChildren().filter(e => e.active && !e.dying && e.type) : [];
          s.stage17 = {
            monsters: es.filter(e => !TYPES[e.type].boss).map(e => ({ type: e.type, state: e.state, anim: e.animKind || '', hp: e.hp, maxHp: e.maxHp, x: Math.round(e.x), y: Math.round(e.y), shadow: !!(e.s16Shadow && e.s16Shadow.active) })),
            bossPhaseFx: sc.boss && sc.boss.s17PhaseAt ? sc.boss.s17PhaseAt : 0,
            warnLayer: !!sc.s17G
          };
        }
        return s;
      } });
    }
    flow.version = '1.7';
  }
  window.AetherfallStage17 = { version: '1.7' };
})();
