/* =====================================================================================
   AETHERFALL - AETHERFLOW EXPANSION
   Loaded after the original game. It extends the existing classes and never replaces
   saved progress. All new state is optional and stored in the same save object.
   ===================================================================================== */
(function () {
  'use strict';
  if (window.__aetherfallFlow) return; window.__aetherfallFlow = true;
  const P = Game.prototype, TAU = Math.PI * 2, ADD = Phaser.BlendModes.ADD;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const buzz = ms => { try { if (navigator.vibrate && isTouch()) navigator.vibrate(ms); } catch (e) {} };

  /* ---------- new sounds, built on the existing synthesizer ---------- */
  Object.assign(Sfx, {
    jump() { this.tone(360, 720, 0.16, 'triangle', 0.05); },
    land() { this.tone(150, 70, 0.10, 'triangle', 0.055); },
    surge() { this.tone(880, 1320, 0.20, 'sine', 0.065); setTimeout(() => this.tone(660, 990, 0.24, 'triangle', 0.04), 70); },
    react() { this.tone(520, 1160, 0.18, 'triangle', 0.065); },
    cast() { this.tone(190, 95, 0.22, 'sawtooth', 0.05); }
  });

  /* ====================== 1. JUMP, AIR CONTROL, AERIAL SLAM ====================== */
  P.tryJump = function (time, vx, vy) {
    const p = this.player;
    if (!p || !p.active || this.dead || UI.open || time < this.nextJumpAt || time < this.dodgeUntil || time < this.jumpUntil || time < this.hitStun) return;
    const m = Math.hypot(vx, vy), dx = m > 0.2 ? vx / m : Math.cos(this.face), dy = m > 0.2 ? vy / m : Math.sin(this.face);
    this.jumpDur = 410; this.jumpH = 28; this.jumpAt = time; this.jumpUntil = time + this.jumpDur; this.nextJumpAt = time + 730;
    this.jumpV = { x: dx * 155, y: dy * 155 }; this.jumpLift = 0; this.airAtk = false; this.airAtkUntil = 0;
    if (!this.jumpShadow) this.jumpShadow = this.add.image(p.x, p.y + 13, 'lf_soft').setTint(0x08120d).setAlpha(0.55).setDepth(5.5);
    this.dustBurst(p.x, p.y + 12, 0xd8c8a0, 5);
    Sfx.jump(); buzz(8);
  };

  P.updJump = function (time) {
    if (!this.jumpUntil) return;
    const p = this.player;
    if (time >= this.jumpUntil) { this.landJump(time); return; }
    const k = clamp((time - this.jumpAt) / this.jumpDur, 0, 1), lift = Math.sin(Math.PI * k) * this.jumpH;
    this.jumpLift = lift;
    // Render-only lift: the physics body stays on the ground plane, so doors, pickups and collisions stay stable.
    p.setDisplayOrigin(p.width * 0.5, p.height * 0.5 + lift / (p.scaleY || 0.25)); // source pixels: keeps the body grounded and lifts only the art
    if (this.jumpShadow) this.jumpShadow.setPosition(p.x, p.y + 13).setScale(0.36 - 0.14 * k).setAlpha(0.5 - 0.24 * k);
  };

  P.endJump = function () {
    const p = this.player;
    if (p && p.active) p.setOrigin(0.5, 0.5); // restores the default display origin (64, 80) of the 128x160 hero frame
    if (this.jumpShadow) { this.jumpShadow.destroy(); this.jumpShadow = null; }
    this.jumpUntil = 0; this.jumpLift = 0; this.airAtk = false;
    if (p && p.anims) p.anims.timeScale = 1;
  };

  P.landJump = function (time) {
    const p = this.player, plunge = time < this.airAtkUntil && !this.dead;
    this.endJump(); this.nextJumpAt = Math.max(this.nextJumpAt, time + 160);
    this.dustBurst(p.x, p.y + 12, 0xd8c8a0, 8); Sfx.land(); buzz(5);
    if (!plunge) return;
    this.airAtkUntil = 0;
    const el = this.el, E = EL[el], R = 64, dmg = 7 * this.stat.mul;
    this.fxAnim(time, { tex: 'fx_ring_soft', tint: E.col, add: true, depth: 3.2, x: p.x, y: p.y + 4, sx0: 0.25, sx1: 0.8, a: 0.85, dur: 320, fin: 0.06 });
    this.fxPart({ tex: 'emb_star', x: p.x, y: p.y, vx: 0, vy: 0, life: 220, sz0: 12, sz1: 34, col: E.col, a0: 0.9, dep: 925 });
    this.sparks(p.x, p.y + 4, E.col, 12, 44);
    this.cameras.main.shake(95, 0.0045);
    this.enemies.getChildren().slice().forEach(e => {
      if (e.active && !e.dying && Phaser.Math.Distance.Between(p.x, p.y, e.x, e.y) - e.r < R) this.hitEnemy(e, Phaser.Math.Angle.Between(p.x, p.y, e.x, e.y), dmg, time, false, el, { kb: 280 });
    });
  };

  P.dustBurst = function (x, y, tint, n) {
    if (!this.addFx) return;
    for (let i = 0; i < n; i++) this.addFx({ x: x + Phaser.Math.Between(-5, 5), y: y + Phaser.Math.Between(-2, 2), tex: 'lf_soft', tint, vx: Phaser.Math.FloatBetween(-24, 24), vy: -Phaser.Math.FloatBetween(4, 18), life: 380 + Math.random() * 160, s0: 0.16, s1: 0.52, a0: 0.42, a1: 0, d: y + 8 });
  };

  /* ====================== 2. PERFECT DODGE: AETHER SURGE ====================== */
  P.checkSurge = function (time) {
    if (time >= this.dodgeUntil || time < (this.dodgeAt || 0) || this.surgeDone || !this.player) return;
    if (time - this.dodgeAt < 55) return;
    const p = this.player; let close = false;
    const es = this.enemies.getChildren();
    for (let i = 0; i < es.length; i++) { const e = es[i]; if (e.active && !e.dying && Phaser.Math.Distance.Between(p.x, p.y, e.x, e.y) < e.r + 34) { close = true; break; } }
    if (!close) for (let i = 0; i < this.shots.length; i++) { const s = this.shots[i]; if (Phaser.Math.Distance.Between(p.x, p.y, s.x, s.y) < 26) { close = true; break; } }
    if (!close) return;
    this.surgeDone = true; this.surgeUntil = time + 1300;
    this.energy = Math.min(CFG.energyMax, this.energy + 18);
    es.forEach(e => {
      if (!e.active || e.dying || Phaser.Math.Distance.Between(p.x, p.y, e.x, e.y) >= 82) return;
      if (e.type === 'gloomroot' && (e.state === 'burrow' || e.state === 'emerge' || e.state === 'phase')) return; // Stage 14: underground or mid-transition Gloomroot cannot be staggered
      e.stun = Math.max(e.stun, time + 420);
      if (e.type === 'gloomroot') e.coreOpen = true; // Stage 14: a perfect dodge staggers the guardian and exposes its core
      if (e.type !== 'gloomroot' && e.type !== 'ashenwarden') e.setVelocity(0, 0);
      if (time < e.burnUntil) e.burnUntil += 350;
    });
    this.fxAnim(time, { tex: 'fx_ring_soft', tint: 0xaee8ff, add: true, depth: 3.3, x: p.x, y: p.y + 6, sx0: 0.25, sx1: 0.95, a: 0.9, dur: 380, fin: 0.05 });
    this.fxAnim(time, { tex: 'fx_ring_soft', tint: 0xfff2c0, add: true, depth: 3.4, x: p.x, y: p.y + 6, sx0: 0.2, sx1: 0.65, a: 0.7, dur: 300, delay: 70, fin: 0.05 });
    this.sparks(p.x, p.y, 0xaee8ff, 12, 40);
    this.popup(p.x, p.y - 34, 'AETHER SURGE!', '#bff4ff', 14); Sfx.surge(); buzz(18);
  };

  /* ====================== 3. BOSS DIRECTOR: TELEGRAPHED PATTERNS + HAZARDS ====================== */
  P.addHazard = function (o) {
    if (!this.hazards) this.hazards = [];
    this.hazards.push(Object.assign({ t0: this.time.now, tele: 640, dmgDur: 170, life: 620, r: 34, dmg: 14, el: 'fire', hit: false }, o));
  };

  P.updateHazards = function (time) {
    const p = this.player; if (!p || !this.hazards || !this.hazards.length) return;
    for (let i = this.hazards.length - 1; i >= 0; i--) {
      const h = this.hazards[i], t = time - h.t0;
      if (t > h.tele + h.life) { this.hazards.splice(i, 1); continue; }
      if (t >= h.tele && !h.hit && t < h.tele + h.dmgDur) {
        const can = time > this.invulUntil && time >= this.dodgeUntil && !(time < this.jumpUntil && this.jumpLift > 8);
        if (can && Phaser.Math.Distance.Between(p.x, p.y, h.x, h.y) < h.r + 5) { h.hit = true; this.hurtPlayer(time, { x: h.x, y: h.y }, h.dmg); }
      }
    }
  };

  P.drawHazards = function (time) {
    const g = this.hazardG; if (!g) return; g.clear();
    if (!this.hazards) return;
    for (let i = 0; i < this.hazards.length; i++) {
      const h = this.hazards[i], t = time - h.t0, col = EL[h.el].col;
      if (t < 0) continue;
      if (t < h.tele) {
        const k = clamp(t / h.tele, 0, 1);
        if (h.kind === 'emerge') { // Stage 14: a root maw warning where Gloomroot will surface
          g.fillStyle(0x2a1638, 0.16 + 0.2 * k).fillCircle(h.x, h.y, h.r);
          g.lineStyle(2.5, 0xd28aff, 0.6 + 0.3 * Math.sin(time / 55)).strokeCircle(h.x, h.y, h.r);
          g.lineStyle(2, 0xffffff, 0.75).strokeCircle(h.x, h.y, Math.max(3, h.r * (1 - k)));
          for (let j = 0; j < 8; j++) { const a = j * TAU / 8 + 0.25, r1 = h.r * 0.3, r2 = h.r * (0.7 + 0.15 * Math.sin(k * 9 + j)); g.lineStyle(2, 0xb77dff, 0.7).lineBetween(h.x + Math.cos(a) * r1, h.y + Math.sin(a) * r1, h.x + Math.cos(a) * r2, h.y + Math.sin(a) * r2); }
        } else if (h.kind === 'root') { // roots and green rot instead of a plain elemental circle
          g.fillStyle(0x3a2a1c, 0.1 + 0.16 * k).fillCircle(h.x, h.y, h.r);
          g.lineStyle(2.5, col, 0.55 + 0.3 * Math.sin(time / 55)).strokeCircle(h.x, h.y, h.r);
          g.lineStyle(2, 0xffffff, 0.72).strokeCircle(h.x, h.y, Math.max(2, h.r * (1 - k)));
          for (let j = 0; j < 5; j++) { const a = j * TAU / 5 + k * 1.2; g.lineStyle(1.6, 0x7a5a38, 0.8).lineBetween(h.x + Math.cos(a) * h.r * 0.55, h.y + Math.sin(a) * h.r * 0.55, h.x + Math.cos(a) * (h.r - 1), h.y + Math.sin(a) * (h.r - 1)); }
          g.fillStyle(0x8fdc5c, 0.35 + 0.35 * k).fillCircle(h.x, h.y, 3 + 3 * k);
        } else {
          g.fillStyle(col, 0.07 + 0.13 * k).fillCircle(h.x, h.y, h.r);
          g.lineStyle(2.5, col, 0.55 + 0.3 * Math.sin(time / 55)).strokeCircle(h.x, h.y, h.r);
          g.lineStyle(2, 0xffffff, 0.72).strokeCircle(h.x, h.y, Math.max(2, h.r * (1 - k)));
          g.fillStyle(col, 0.25 + 0.35 * k).fillCircle(h.x, h.y, 4 + 4 * k);
          for (let j = 0; j < 4; j++) { const a = j * TAU / 4 + k * 1.8; g.lineStyle(1.5, col, 0.7).lineBetween(h.x + Math.cos(a) * h.r * 0.72, h.y + Math.sin(a) * h.r * 0.72, h.x + Math.cos(a) * (h.r - 2), h.y + Math.sin(a) * (h.r - 2)); }
        }
      } else {
        const k = clamp((t - h.tele) / h.life, 0, 1), R = h.r * (0.9 + 0.22 * k);
        if (h.kind === 'emerge') {
          g.fillStyle(0x2a1638, 0.4 * (1 - k)).fillCircle(h.x, h.y, R);
          g.fillStyle(0xb77dff, 0.35 * (1 - k)).fillCircle(h.x, h.y, R * 0.7);
          g.lineStyle(4, 0xd28aff, 0.9 * (1 - k)).strokeCircle(h.x, h.y, h.r * (1 + 0.3 * k));
          for (let j = 0; j < 7; j++) { const a = j * TAU / 7 + 0.3, r0 = h.r * 0.35, r1 = h.r * (0.8 + 0.35 * k); g.lineStyle(3, 0x6b4a34, 0.85 * (1 - k)).lineBetween(h.x + Math.cos(a) * r0, h.y + Math.sin(a) * r0, h.x + Math.cos(a) * r1, h.y + Math.sin(a) * r1); }
        } else if (h.kind === 'root') {
          g.fillStyle(col, 0.45 * (1 - k)).fillCircle(h.x, h.y, R);
          g.fillStyle(0x8fdc5c, 0.32 * (1 - k) * (1 - k)).fillCircle(h.x, h.y - 2, R * 0.55);
          g.lineStyle(4, 0x7a5a38, 0.9 * (1 - k)).strokeCircle(h.x, h.y, h.r * (1 + 0.3 * k));
          for (let j = 0; j < 4; j++) { const a = j * TAU / 4 + 0.4, r1 = h.r * (0.4 + 0.6 * k); g.lineStyle(2.5, 0x4a6b38, 0.8 * (1 - k)).lineBetween(h.x, h.y, h.x + Math.cos(a) * r1, h.y + Math.sin(a) * r1); }
        } else {
          g.fillStyle(col, 0.48 * (1 - k)).fillCircle(h.x, h.y, R);
          g.fillStyle(0xffffff, 0.28 * (1 - k) * (1 - k)).fillCircle(h.x, h.y, R * 0.55);
          g.lineStyle(4, col, 0.9 * (1 - k)).strokeCircle(h.x, h.y, h.r * (1 + 0.3 * k));
        }
      }
    }
  };

  P.bossCast = function (e, label, color) {
    this.popup(e.x, e.y - e.r - 26, label, color || '#ffe27a', 13); Sfx.cast();
    this.ringFx(e.x, e.y, color ? Phaser.Display.Color.HexStringToColor(color).color : EL[e.el].col, e.r + 22, false);
  };

  P.bossAI = function (e, time, d, a, go, stop, vuln, spd) {
    const T = TYPES[e.type], warden = e.type === 'ashenwarden';
    /* phase two: same 50% threshold as the original game, now with a shockwave opening */
    if (!e.p2 && e.hp < e.maxHp * 0.5) {
      e.p2 = true; e.spd *= 1.34; e.cd = Math.max(e.cd, time + 700); e.state = 'chase';
      this.ringFx(e.x, e.y, warden ? 0xff713d : 0x9b59d0, 140, true);
      this.cameras.main.shake(300, 0.01);
      this.popup(e.x, e.y - 46, warden ? 'FURNACE AWAKENS!' : 'THE WOOD WRITHES!', warden ? '#ffb35a' : '#d98cff', 16);
      for (let i = 0; i < 6; i++) this.addHazard({ t0: time + 260, x: e.x + Math.cos(i * TAU / 6) * 76, y: e.y + Math.sin(i * TAU / 6) * 76, tele: 700, r: 30, dmg: Math.round(e.dmg * 0.55), el: warden ? 'fire' : 'earth', life: 520 });
    }
    if (e.patternIx === undefined) { e.patternIx = 0; e.lastPat = ''; e.stepAt = 0; e.dashHit = false; e.nova = 0; }

    const choose = list => { let n = list[e.patternIx++ % list.length]; if (n === e.lastPat) { n = list[e.patternIx++ % list.length]; } e.lastPat = n; return n; };

    switch (e.state) {
      case 'idle':
        stop(true);
        if (d < T.detect) {
          e.state = 'chase'; e.cd = time + 950;
          this.toast(warden ? 'The Ashen Warden awakens. Water cools its flame!' : 'The Gloomroot awakens. Wind cuts rot!');
        }
        break;
      case 'chase': {
        /* a slow, heavy stalk with a visible wind-up in the body language */
        go(a, spd * (e.p2 ? 1.08 : 1));
        if (d < e.r + 10 && vuln) this.hurtPlayer(time, e, e.touch);
        if (time > e.cd) {
          let pat;
          if (warden) pat = d < 125 ? choose(['slam', 'fan', 'charge']) : (e.p2 ? choose(['pillars', 'charge', 'fan']) : choose(['fan', 'charge', 'fan']));
          else pat = d < 118 ? choose(['slam', 'ring', 'fan']) : choose(['ring', 'fan', 'ring']);
          e.atk = pat; e.aim = a; e.castAngle = a; e.state = 'windup'; e.dashHit = false;
          e.until = time + (pat === 'slam' ? T.wind + 80 : pat === 'charge' ? 620 : pat === 'fan' ? 560 : 680);
          stop(); Sfx.warn();
          const name = { slam: warden ? 'MAGMA SLAM' : 'ROOT SLAM', fan: warden ? 'EMBER FAN' : 'THORN FAN', ring: e.p2 ? 'ROOT NOVA' : 'ROOT ERUPTION', pillars: 'CINDER RAIN', charge: 'FURNACE RUSH' }[pat];
          this.bossCast(e, name, warden ? '#ffb35a' : '#d98cff');
        }
        break;
      }
      case 'windup':
        stop(); e.setTint(warden ? 0xffb35a : 0xd98cff); // Stage 13.1: steady telegraph tint; pose frames carry the wind-up
        if (time < e.until - 160) { e.aim = a; e.castAngle = a; }
        if (time >= e.until) {
          e.clearTint();
          const aim = e.aim, el = warden ? 'fire' : 'earth', col = EL[el].col, dmgScale = e.p2 ? 0.68 : 0.58;
          if (e.atk === 'slam') {
            this.slam(e, time);
            // two travelling ground shocks in front of the boss, with clear gaps to walk or jump through
            for (let k = 1; k <= 2; k++) for (let j = -1; j <= 1; j++) {
              const ang = aim + j * 0.42, dist = 60 + k * 52;
              this.addHazard({ t0: time + k * 330 + 80, x: e.x + Math.cos(ang) * dist, y: e.y + Math.sin(ang) * dist, tele: 520 + k * 240, r: 31, dmg: Math.round(e.dmg * dmgScale * 0.8), el, life: 480 });
            }
            e.state = 'recover'; e.until = time + (e.p2 ? 760 : 920);
          } else if (e.atk === 'fan') {
            const n = warden ? (e.p2 ? 9 : 7) : (e.p2 ? 7 : 5), spread = warden ? 1.15 : 0.9;
            for (let i = 0; i < n; i++) {
              const ang = aim + (i - (n - 1) / 2) * (spread / (n - 1)), sp = warden ? 150 : 128;
              this.spawnShot(e.x, e.y, ang, sp, 2400, Math.round(e.dmg * (e.p2 ? 0.5 : 0.46)), el, { boss: 1 }, 18);
            }
            this.sparks(e.x, e.y, col, 10, 34); Sfx.elem(el);
            e.state = 'recover'; e.until = time + (e.p2 ? 720 : 900);
          } else if (e.atk === 'ring') {
            // eruption circles: player position first, then a ring around the boss; phase two adds a second player wave
            this.addHazard({ x: this.player.x, y: this.player.y, tele: 650, r: 36, dmg: Math.round(e.dmg * dmgScale), el, life: 560 });
            for (let i = 0; i < 6; i++) { const ang = i * TAU / 6 + 0.35; this.addHazard({ t0: time + 120 + i * 70, x: e.x + Math.cos(ang) * 92, y: e.y + Math.sin(ang) * 92, tele: 680, r: 30, dmg: Math.round(e.dmg * dmgScale * 0.85), el, life: 520 }); }
            if (e.p2) [{ x: this.player.x - 62, y: this.player.y - 18 }, { x: this.player.x + 62, y: this.player.y + 18 }, { x: this.player.x, y: this.player.y + 58 }].forEach((q, i) => this.addHazard({ t0: time + 480 + i * 90, x: q.x, y: q.y, tele: 660, r: 31, dmg: Math.round(e.dmg * dmgScale * 0.9), el, life: 520 }));
            this.sparks(e.x, e.y, col, 18, 46); this.cameras.main.shake(140, 0.004);
            e.state = 'recover'; e.until = time + (e.p2 ? 760 : 960);
          } else if (e.atk === 'pillars') {
            const p = this.player, offs = [[0, 0], [-58, -20], [58, 20], [-20, 62], [38, -58], [-72, 44]];
            for (let i = 0; i < offs.length; i++) this.addHazard({ t0: time + i * 110, x: clamp(p.x + offs[i][0], 28, WORLD_W - 28), y: clamp(p.y + offs[i][1], 28, WORLD_H - 28), tele: 720, r: 33, dmg: Math.round(e.dmg * 0.62), el: 'fire', life: 620 });
            this.sparks(e.x, e.y, col, 20, 48); this.cameras.main.shake(160, 0.005);
            e.state = 'recover'; e.until = time + 880;
          } else { // charge
            e.state = 'dash'; e.until = time + (e.p2 ? 390 : 340); e.dashAt = time; e.dashAim = aim;
            e.setVelocity(Math.cos(aim) * (e.p2 ? 390 : 350), Math.sin(aim) * (e.p2 ? 390 : 350));
            this.cameras.main.shake(110, 0.004); Sfx.elem('fire');
          }
        }
        break;
      case 'dash': {
        const dashK = (time - e.dashAt) / (e.until - e.dashAt);
        e.setVelocity(Math.cos(e.dashAim) * (e.p2 ? 390 : 350), Math.sin(e.dashAim) * (e.p2 ? 390 : 350));
        if (time > (e.trailAt || 0)) {
          e.trailAt = time + 62;
          this.sparks(e.x, e.y + 4, 0xff8a3a, 5, 30);
          this.addHazard({ x: e.x, y: e.y + 4, tele: 0, dmgDur: 170, life: 720, r: 24, dmg: Math.round(e.dmg * 0.42), el: 'fire' });
        }
        if (d < e.r + 15 && vuln) { this.hurtPlayer(time, e, e.dmg); e.dashHit = true; }
        if (time >= e.until) {
          e.setVelocity(0, 0); e.state = 'recover'; e.until = time + (e.p2 ? 820 : 1080);
          if (e.dashHit) this.dustBurst(e.x, e.y + 8, 0xffb07a, 8);
        }
        break;
      }
      case 'recover': // the fair opening: breathing, no armour flash, lower damage from the player reads naturally
        stop(true);
        if (time >= e.until) { e.state = 'chase'; e.cd = time + (e.p2 ? 1150 : 1550); }
        break;
    }
  };

  /* ====================== 4. LIVING VILLAGE: ART, PROPS, AETHER WELL ====================== */
  function buildVillageArt(scene) {
    const T = scene.textures;
    const cv = (key, w, h, draw) => {
      if (T.exists(key)) return;
      const c = T.createCanvas(key, w, h), x = c.getContext();
      x.imageSmoothingEnabled = true; draw(x, w, h); c.refresh();
    };
    cv('af_pond', 150, 92, (x) => {
      // bank
      x.fillStyle = '#3b3426'; x.beginPath(); x.ellipse(75, 47, 74, 44, 0, 0, TAU); x.fill();
      x.fillStyle = '#6f5c3c'; x.beginPath(); x.ellipse(75, 46, 71, 41, 0, 0, TAU); x.fill();
      x.fillStyle = '#8b7850'; x.beginPath(); x.ellipse(75, 45, 66, 37, 0, 0, TAU); x.fill();
      // water with layered depth
      const g = x.createRadialGradient(66, 38, 4, 75, 46, 66); g.addColorStop(0, '#69c4d8'); g.addColorStop(0.45, '#3b91b8'); g.addColorStop(1, '#1f4f7c');
      x.fillStyle = g; x.beginPath(); x.ellipse(75, 46, 62, 34, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(215,246,255,.55)'; x.lineWidth = 1.4;
      for (let i = 0; i < 5; i++) { const yy = 26 + i * 11 + (i % 2 ? 3 : 0); x.beginPath(); x.ellipse(44 + (i * 17) % 44, yy, 15 + (i * 7) % 10, 3.2, 0, 0.15, 2.6); x.stroke(); }
      x.fillStyle = 'rgba(255,255,255,.35)'; x.beginPath(); x.ellipse(48, 27, 19, 4, -0.15, 0, TAU); x.fill();
      // lily pads + blossoms
      [[38, 56, 8], [104, 32, 7], [112, 62, 6], [62, 70, 5]].forEach(([px, py, r], i) => {
        x.fillStyle = i % 2 ? '#4f9b59' : '#3e8650'; x.beginPath(); x.ellipse(px, py, r, r * 0.55, 0, 0.25, TAU - 0.15); x.lineTo(px, py); x.closePath(); x.fill();
        x.fillStyle = '#8fcf76'; x.beginPath(); x.ellipse(px - 1, py - 1, r * 0.55, r * 0.25, 0, 0, TAU); x.fill();
        if (i < 2) { x.fillStyle = i ? '#ffd7e8' : '#fff1b8'; x.beginPath(); x.arc(px + 2, py - 2, 2.2, 0, TAU); x.fill(); }
      });
      // reeds and stones at the shore
      for (let i = 0; i < 12; i++) { const px = 16 + i * 10.5 + (i % 3) * 2, py = 72 + Math.sin(i * 1.7) * 8; x.strokeStyle = i % 2 ? '#3b7a49' : '#5a9d55'; x.lineWidth = 1.7; x.beginPath(); x.moveTo(px, py); x.quadraticCurveTo(px + 2, py - 8, px + (i % 2 ? 5 : -3), py - 15); x.stroke(); x.fillStyle = '#8a6b45'; x.beginPath(); x.ellipse(px + (i % 2 ? 4 : -2), py - 15, 1.6, 4, 0.25, 0, TAU); x.fill(); }
      x.fillStyle = '#8d9a98'; [[24, 22, 7], [128, 48, 6], [120, 72, 5], [54, 80, 4]].forEach(([px, py, r]) => { x.beginPath(); x.ellipse(px, py, r, r * 0.7, 0, 0, TAU); x.fill(); x.fillStyle = '#b9c4c0'; x.beginPath(); x.ellipse(px - 1.5, py - 1.5, r * 0.5, r * 0.3, 0, 0, TAU); x.fill(); x.fillStyle = '#8d9a98'; });
    });
    cv('af_well', 56, 64, (x) => {
      x.fillStyle = 'rgba(15,25,20,.32)'; x.beginPath(); x.ellipse(28, 58, 25, 7, 0, 0, TAU); x.fill();
      // roof
      x.fillStyle = '#4b3026'; x.beginPath(); x.moveTo(4, 21); x.lineTo(28, 2); x.lineTo(52, 21); x.closePath(); x.fill();
      x.fillStyle = '#8a4d3d'; x.beginPath(); x.moveTo(8, 19); x.lineTo(28, 5); x.lineTo(48, 19); x.closePath(); x.fill();
      x.strokeStyle = '#c47b5c'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(12, 17); x.lineTo(28, 7); x.lineTo(44, 17); x.stroke();
      x.fillStyle = '#5d3c2c'; x.fillRect(11, 20, 4, 24); x.fillRect(41, 20, 4, 24);
      x.fillStyle = '#3e2a20'; x.fillRect(8, 20, 40, 3);
      // pulley and rope
      x.strokeStyle = '#c9a35a'; x.lineWidth = 1.4; x.beginPath(); x.moveTo(28, 23); x.lineTo(28, 40); x.stroke();
      x.fillStyle = '#6a4b32'; x.fillRect(23, 40, 10, 7); x.fillStyle = '#d7b56d'; x.fillRect(24, 41, 8, 2);
      // stone ring
      const g = x.createLinearGradient(0, 40, 0, 62); g.addColorStop(0, '#b9b8ab'); g.addColorStop(1, '#777d76'); x.fillStyle = g;
      x.beginPath(); x.ellipse(28, 50, 20, 9, 0, 0, TAU); x.fill(); x.fillRect(8, 48, 40, 10); x.beginPath(); x.ellipse(28, 58, 20, 8, 0, 0, TAU); x.fill();
      x.fillStyle = '#7d6f5f'; for (let i = 0; i < 5; i++) { x.fillRect(9 + i * 8, 47 + (i % 2) * 2, 7, 8); x.fillStyle = i % 2 ? '#8d8170' : '#9b8e7b'; }
      x.fillStyle = '#1d516b'; x.beginPath(); x.ellipse(28, 48, 15, 5.5, 0, 0, TAU); x.fill();
      const wg = x.createRadialGradient(28, 48, 0, 28, 48, 15); wg.addColorStop(0, '#bff4ff'); wg.addColorStop(0.45, '#4fb8e0'); wg.addColorStop(1, 'rgba(31,81,107,0)'); x.fillStyle = wg; x.beginPath(); x.ellipse(28, 48, 14, 5, 0, 0, TAU); x.fill();
      x.fillStyle = 'rgba(255,255,255,.65)'; x.beginPath(); x.ellipse(23, 46, 5, 1.4, -0.15, 0, TAU); x.fill();
    });
    cv('af_stall', 78, 64, (x) => {
      x.fillStyle = 'rgba(15,25,20,.32)'; x.beginPath(); x.ellipse(39, 59, 34, 6, 0, 0, TAU); x.fill();
      // back cloth
      x.fillStyle = '#3f2c22'; x.fillRect(9, 23, 60, 34);
      x.fillStyle = '#5f4634'; for (let i = 0; i < 4; i++) x.fillRect(11 + i * 15, 25, 12, 30);
      // posts
      x.fillStyle = '#6e4a2e'; x.fillRect(6, 20, 4, 39); x.fillRect(68, 20, 4, 39);
      // striped awning
      for (let i = 0; i < 8; i++) { x.fillStyle = i % 2 ? '#e9dcc0' : '#b84a3e'; x.beginPath(); x.moveTo(3 + i * 9.2, 10); x.lineTo(3 + (i + 1) * 9.2, 10); x.lineTo(7 + (i + 1) * 9 - 2, 24); x.lineTo(7 + i * 9 - 2, 24); x.closePath(); x.fill(); }
      x.fillStyle = 'rgba(0,0,0,.16)'; x.fillRect(4, 22, 70, 3);
      // counter
      const cg = x.createLinearGradient(0, 40, 0, 58); cg.addColorStop(0, '#b27d4a'); cg.addColorStop(1, '#70492d'); x.fillStyle = cg; x.fillRect(12, 40, 54, 18);
      x.fillStyle = '#d3a366'; x.fillRect(11, 38, 56, 5);
      // wares: jars, fruit, a lantern
      x.fillStyle = '#3f6f9a'; x.beginPath(); x.arc(22, 36, 4.5, 0, TAU); x.fill(); x.fillStyle = '#7fb8e0'; x.beginPath(); x.arc(20.5, 34.5, 1.6, 0, TAU); x.fill(); x.fillStyle = '#c9a05a'; x.fillRect(20, 29, 4, 3);
      x.fillStyle = '#c55a4c'; [[32, 36], [37, 37], [42, 36]].forEach(([px, py]) => { x.beginPath(); x.arc(px, py, 3.2, 0, TAU); x.fill(); });
      x.fillStyle = '#e3b25d'; x.beginPath(); x.arc(52, 36, 5, 0, TAU); x.fill(); x.fillStyle = '#fff0c0'; x.beginPath(); x.arc(50.5, 34.5, 1.7, 0, TAU); x.fill();
      x.fillStyle = '#3c556a'; x.fillRect(59, 30, 6, 9); x.fillStyle = '#ffd47a'; x.fillRect(60, 32, 4, 5);
    });
    cv('af_lamp', 18, 44, (x) => {
      x.fillStyle = 'rgba(15,25,20,.3)'; x.beginPath(); x.ellipse(9, 41, 7, 2.5, 0, 0, TAU); x.fill();
      x.fillStyle = '#3b3b47'; x.fillRect(7, 13, 4, 28); x.fillStyle = '#666a7c'; x.fillRect(8, 14, 1, 25);
      x.fillStyle = '#2d2d37'; x.fillRect(4, 39, 10, 3);
      x.fillStyle = '#40414f'; x.fillRect(3, 9, 12, 3); x.beginPath(); x.moveTo(3, 9); x.lineTo(9, 2); x.lineTo(15, 9); x.closePath(); x.fill();
      x.fillStyle = 'rgba(255,202,104,.35)'; x.beginPath(); x.arc(9, 15, 6.5, 0, TAU); x.fill();
      x.fillStyle = '#ffd77b'; x.fillRect(6, 11, 6, 7); x.fillStyle = '#fff3c4'; x.fillRect(8, 12, 2, 4);
      x.strokeStyle = '#40414f'; x.lineWidth = 1.2; x.strokeRect(6, 11, 6, 7); x.beginPath(); x.moveTo(9, 11); x.lineTo(9, 18); x.stroke();
    });
    cv('af_fence', 46, 20, (x) => {
      x.fillStyle = 'rgba(15,25,20,.25)'; x.fillRect(2, 16, 42, 3);
      x.fillStyle = '#8a623e'; x.fillRect(0, 7, 46, 3); x.fillRect(0, 13, 46, 2.5);
      [4, 19, 34].forEach(px => { x.fillStyle = '#a87a4e'; x.fillRect(px, 3, 4, 15); x.fillStyle = '#d2a36b'; x.fillRect(px, 3, 1.2, 15); });
    });
    cv('af_plaza', 132, 76, (x) => {
      const g = x.createRadialGradient(66, 38, 8, 66, 38, 66); g.addColorStop(0, 'rgba(182,163,124,.9)'); g.addColorStop(0.75, 'rgba(160,142,108,.62)'); g.addColorStop(1, 'rgba(150,134,100,0)');
      x.fillStyle = g; x.beginPath(); x.ellipse(66, 38, 66, 38, 0, 0, TAU); x.fill();
      x.strokeStyle = 'rgba(98,82,60,.35)'; x.lineWidth = 1.2;
      for (let i = 0; i < 4; i++) { x.beginPath(); x.ellipse(66, 38, 18 + i * 13, 10 + i * 7.5, 0, 0, TAU); x.stroke(); }
      for (let i = 0; i < 12; i++) { const a = i * TAU / 12; x.beginPath(); x.moveTo(66 + Math.cos(a) * 20, 38 + Math.sin(a) * 11.5); x.lineTo(66 + Math.cos(a) * 58, 38 + Math.sin(a) * 33); x.stroke(); }
    });
  }

  function addVillageExtras(scene) {
    if (scene.areaId !== 'village') return;
    buildVillageArt(scene);
    const statics = [];
    const solidProp = (x, y, tex, sw, sh, ox, oy, depth) => {
      const o = scene.physics.add.staticImage(x, y, tex).setDepth(depth === undefined ? y : depth);
      o.body.setSize(sw, sh).setOffset(ox, oy); o.refreshBody(); statics.push(o); return o;
    };
    // clear random trees that would grow through the new market green
    const avoid = [[552, 182, 62], [62, 250, 56], [586, 432, 96]];
    (scene.treeL || []).forEach(tr => { if (avoid.some(q => Phaser.Math.Distance.Between(tr.t.x, tr.t.y, q[0], q[1]) < q[2])) { scene.trees.remove(tr.t, true, true); tr.dead = true; } });
    scene.treeL = (scene.treeL || []).filter(tr => !tr.dead);

    // cobbled well green (bottom-left of the village)
    scene.add.image(62, 272, 'af_plaza').setDepth(1.35);
    scene.add.image(586, 434, 'af_pond').setDepth(1.8);
    const pond = { x: 586, y: 434 }, pbody = scene.physics.add.staticImage(586, 433, 'af_pond').setVisible(false); pbody.body.setSize(116, 42).setOffset(17, 29); pbody.refreshBody(); statics.push(pbody);
    scene.add.image(500, 399, 'af_fence').setDepth(398);
    scene.add.image(676, 399, 'af_fence').setDepth(398);
    scene.add.image(480, 470, 'af_fence').setDepth(468);
    scene.add.image(696, 470, 'af_fence').setDepth(468);

    // market stall (north of Tobin)
    solidProp(552, 182, 'af_stall', 62, 15, 8, 42, 184);
    // Aether Well (west green)
    solidProp(62, 250, 'af_well', 36, 20, 10, 38, 262);

    // lamp posts with soft warm light, additive glows and gentle flicker
    const lamps = [[328, 234], [470, 234], [726, 236], [332, 288], [470, 288], [250, 330], [690, 302]];
    lamps.forEach(([lx, ly], i) => {
      scene.add.image(lx, ly, 'af_lamp').setOrigin(0.5, 0.92).setDepth(ly + 8);
      const glow = scene.add.image(lx, ly - 28, 'lf_glow').setBlendMode(ADD).setTint(0xffbf6a).setScale(3.4).setAlpha(0.36).setDepth(ly + 9);
      const core = scene.add.image(lx, ly - 28, 'lf_glow').setBlendMode(ADD).setTint(0xfff0c0).setScale(1.2).setAlpha(0.7).setDepth(ly + 9.1);
      scene.tweens.add({ targets: glow, alpha: 0.27, scale: 3.0, duration: 1250 + i * 130, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
      scene.tweens.add({ targets: core, alpha: 0.48, duration: 380 + i * 47, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    });

    // lantern strings across the central path: small glowing beads sway between the lamp posts
    for (let i = 0; i < 9; i++) { const t = i / 8, lx = 332 + t * 394, ly = 206 + Math.sin(t * Math.PI) * 12; const d = scene.add.image(lx, ly, 'spark').setTint([0xffd27a, 0xff9a7a, 0x9fe8ff, 0xffe6a8][i % 4]).setScale(1.7).setAlpha(0.92).setDepth(ly + 200); scene.tweens.add({ targets: d, y: ly + 2.2, alpha: 0.65, duration: 900 + i * 80, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' }); }

    // pond life: drifting sparkles and a small wooden jetty
    scene.time.addEvent({ delay: 520, loop: true, callback: () => {
      if (scene.areaId !== 'village' || !scene.sys.isActive()) return;
      const x = pond.x + Phaser.Math.Between(-48, 48), y = pond.y - 8 + Phaser.Math.Between(-16, 16);
      scene.addFx({ x, y, tex: 'lf_ring', tint: 0xdff8ff, vy: 0, life: 1200, s0: 0.3, s1: 1.2, a0: 0.75, a1: 0, d: y + 2 });
    } });

    // collision with the new statics
    [scene.player, scene.enemies, scene.npcs].forEach(grp => { if (grp) statics.forEach(o => scene.physics.add.collider(grp, o)); });
    if (scene.npcL) scene.npcL.forEach(n => { if (n.id === 'pip' || n.id === 'hask') { n.hx = n.body.x; n.hy = n.body.y; } });
    scene.villageProps = { lamps, pond };
    // the wish well is a world point of interest, handled by the extended interact()
    scene.pois.push({ kind: 'aetherwell', x: 62, y: 287, label: 'Aether Well: make a wish' });
  }

  const origInteract = P.interact;
  P.interact = function (o) {
    if (o.kind !== 'aetherwell') return origInteract.call(this, o);
    const p = this.player;
    if (!G.flags.wellBlessing) {
      G.flags.wellBlessing = true; this.refreshStats(); this.hp = this.maxHp; this.energy = CFG.energyMax; commit();
      this.ringFx(o.x, o.y - 8, 0x7fe8ff, 62, true); this.sparks(o.x, o.y - 8, 0xbfeaff, 22, 48);
      this.fxAnim(this.time.now, { tex: 'fx_pillar', tint: 0x9feaff, add: true, x: o.x, y: o.y + 6, ogx: 0.5, ogy: 1, sx0: 0.7, sx1: 0.46, sy0: 0.5, sy1: 0.95, a: 0.85, dur: 900, fin: 0.12, fp: 1.2 });
      this.popup(p.x, p.y - 32, 'MAX HP +15', '#bff4ff', 15); Sfx.surge(); buzz([12, 40, 18]);
      UI.say('The Aether Well', ['The old stones know your name. A ribbon of blue light rises from the bucket and settles in your chest.', 'Wellkeeper\'s Blessing: your maximum HP rises by 15. The well will refill you for a coin whenever you return.']);
      o.label = 'Aether Well: make an offering (10 gold)';
    } else if (G.gold < 10) {
      this.toast('The well is quiet. It asks for an offering of 10 gold.'); Sfx.deny();
    } else {
      G.gold -= 10; this.hp = Math.min(this.maxHp, this.hp + 40); this.energy = CFG.energyMax; commit();
      this.ringFx(o.x, o.y - 8, 0x7fe8ff, 48, true); this.sparks(o.x, o.y - 8, 0xbfeaff, 14, 36);
      this.popup(p.x, p.y - 30, '+40 HP  +ENERGY', '#bff4ff', 13); Sfx.swap(); buzz(10);
    }
  };

  /* ====================== 6. ELEMENTAL PROJECTILES + IMPACT FEEDBACK (Stage 13.2) ======================
     Enemy shots are real pixel-art sprites per element (fire orb, water bolt, spinning stone shard, wind blade).
     Trails, impact flashes and expiry fizzles reuse the existing fixed-size fx pool (fxAnim/fxPart), so nothing
     can pile up or leak: a shot is exactly one Image, destroyed on hit, slash-cut or expiry. Collision math and
     damage are identical to the original shoot()/updateShots(). */
  const SHOT_ART = {
    fire:  { tex: ['shot_fire_a', 'shot_fire_b'], scale: 0.95, trail: 95 },
    water: { tex: ['shot_water'], scale: 0.95, trail: 120 },
    earth: { tex: ['shot_earth'], scale: 0.95, trail: 110 },
    wind:  { tex: ['shot_wind'], scale: 0.85, trail: 75 }
  };
  function buildShotArt(scene) {
    const T = scene.textures;
    const mk = (key, w, h, draw) => {
      if (T.exists(key)) return;
      const c = T.createCanvas(key, w, h), x = c.getContext();
      x.imageSmoothingEnabled = false; x.lineJoin = 'round'; x.lineCap = 'round'; draw(x, w, h); c.refresh();
    };
    const TAU2 = Math.PI * 2;
    // Fire: compact orb with a bright core, two flicker frames (the flame tail points left, against travel).
    const fireOrb = (key, f) => mk(key, 18, 18, x => {
      x.fillStyle = '#9e2f0d'; x.beginPath(); x.moveTo(0.8, 10 + f * 0.6); x.quadraticCurveTo(4.6, 5.4 - f * 0.8, 9, 6); x.lineTo(9, 12); x.quadraticCurveTo(6, 14 + f * 0.6, 0.8, 10 + f * 0.6); x.fill();
      x.fillStyle = '#ff6a2a'; x.beginPath(); x.moveTo(2.6, 10); x.quadraticCurveTo(5.4, 7 - f * 0.9, 9.2, 7); x.lineTo(9.2, 11.6); x.quadraticCurveTo(6.4, 12.6 + f * 0.6, 2.6, 10); x.fill();
      x.fillStyle = '#8f2a0c'; x.beginPath(); x.arc(11, 9, 6.3, 0, TAU2); x.fill();
      x.fillStyle = '#ff6a2a'; x.beginPath(); x.arc(11, 9, 5.1, 0, TAU2); x.fill();
      x.fillStyle = '#ffb347'; x.beginPath(); x.arc(11.2, 9, 3.4, 0, TAU2); x.fill();
      x.fillStyle = '#ffd98a'; x.beginPath(); x.arc(11.4, 8.8, 2.1, 0, TAU2); x.fill();
      x.fillStyle = '#fff6d8'; x.beginPath(); x.arc(11.6 - f * 0.3, 8.5, f ? 1.05 : 1.25, 0, TAU2); x.fill();
      x.fillStyle = f ? '#ffb347' : '#ff8a3a'; x.beginPath(); x.moveTo(15.8, 9); x.lineTo(18, 7.4 - f * 0.5); x.lineTo(18, 10.6 + f * 0.5); x.closePath(); x.fill();
    });
    fireOrb('shot_fire_a', 0); fireOrb('shot_fire_b', 1);
    // Water: streamlined blue droplet with a rounded head and foam highlight.
    mk('shot_water', 20, 14, x => {
      x.fillStyle = '#12456f'; x.beginPath(); x.moveTo(0.8, 7); x.quadraticCurveTo(5, 1.6, 11.5, 2); x.arc(13, 7, 5, -1.35, 1.35); x.quadraticCurveTo(5, 12.4, 0.8, 7); x.fill();
      x.fillStyle = '#2f8fd4'; x.beginPath(); x.moveTo(2.4, 7); x.quadraticCurveTo(6, 3, 11.5, 3.4); x.arc(13, 7, 3.9, -1.3, 1.3); x.quadraticCurveTo(6, 11, 2.4, 7); x.fill();
      x.fillStyle = '#6ec6ff'; x.beginPath(); x.arc(13.4, 7.4, 2.7, 0, TAU2); x.fill();
      x.fillStyle = '#d8f4ff'; x.beginPath(); x.ellipse(11.6, 5.2, 3.4, 1.5, -0.5, 0, TAU2); x.fill();
      x.fillStyle = '#ffffff'; x.beginPath(); x.arc(12.2, 4.8, 0.9, 0, TAU2); x.fill();
      x.fillStyle = '#8fe0ff'; x.beginPath(); x.arc(4.6, 8.6, 1.1, 0, TAU2); x.fill();
    });
    // Earth: angular stone shard with lit and shaded facets and a moss fleck (it spins in flight).
    mk('shot_earth', 16, 16, x => {
      x.fillStyle = '#2e2519'; x.beginPath(); x.moveTo(8, 0.5); x.lineTo(14, 5); x.lineTo(12.6, 11.4); x.lineTo(8, 15.5); x.lineTo(2.8, 11.8); x.lineTo(1.8, 5.2); x.closePath(); x.fill();
      x.fillStyle = '#a08a5e'; x.beginPath(); x.moveTo(8, 2); x.lineTo(12.6, 5.6); x.lineTo(11.4, 10.6); x.lineTo(8, 13.8); x.lineTo(3.8, 10.9); x.lineTo(3, 5.8); x.closePath(); x.fill();
      x.fillStyle = '#d0ba84'; x.beginPath(); x.moveTo(8, 2); x.lineTo(12.6, 5.6); x.lineTo(8.2, 7.8); x.lineTo(3, 5.8); x.closePath(); x.fill();
      x.fillStyle = '#6f5d3d'; x.beginPath(); x.moveTo(8.2, 7.8); x.lineTo(12.6, 5.6); x.lineTo(11.4, 10.6); x.lineTo(8, 13.8); x.lineTo(3.8, 10.9); x.closePath(); x.fill();
      x.fillStyle = '#8fdc5c'; x.fillRect(4.4, 6.6, 1.6, 1.6); x.fillStyle = '#b6f07a'; x.fillRect(4.6, 6.8, 0.8, 0.8);
    });
    // Wind: sharp crescent blade with a bright leading edge and faint speed lines (points right, toward travel).
    mk('shot_wind', 28, 14, x => {
      x.fillStyle = '#2f8f8a'; x.beginPath(); x.moveTo(27, 7); x.quadraticCurveTo(17, -0.8, 4, 1.6); x.quadraticCurveTo(15.5, 3.8, 23.4, 7.6); x.quadraticCurveTo(15.5, 10.6, 4.4, 12.2); x.quadraticCurveTo(17, 14.6, 27, 7); x.closePath(); x.fill();
      x.fillStyle = '#aef0e2'; x.beginPath(); x.moveTo(25.6, 7); x.quadraticCurveTo(16.4, 1.4, 5.8, 2.6); x.quadraticCurveTo(16, 4.6, 22, 7.4); x.quadraticCurveTo(16, 10, 6.6, 11.4); x.quadraticCurveTo(16.4, 12.4, 25.6, 7); x.closePath(); x.fill();
      x.fillStyle = '#eafff8'; x.beginPath(); x.moveTo(27, 7); x.quadraticCurveTo(18.6, 1.8, 8.6, 2.6); x.quadraticCurveTo(14, 4.4, 18.4, 6.6); x.quadraticCurveTo(14.8, 5.4, 11, 5.2); x.quadraticCurveTo(19, 4.4, 27, 7); x.closePath(); x.fill();
      x.globalAlpha = 0.55; x.fillStyle = '#d8fbff'; x.fillRect(2, 3.4, 8, 0.9); x.fillRect(2.5, 10.2, 6, 0.8); x.globalAlpha = 1;
    });
  }

  P.spawnShot = function (x, y, ang, sp, life, dmg, el, extra, off) { // one projectile sprite + its gameplay record
    const A = SHOT_ART[el] || SHOT_ART.fire, S = this.shots || (this.shots = []);
    if (S.length >= 48) return null; // hard cap: a dense boss pattern can never flood the scene
    if (off) { x += Math.cos(ang) * off; y += Math.sin(ang) * off; }
    const img = this.add.image(x, y, A.tex[0]).setDepth(925).setRotation(ang).setScale(A.scale);
    const s = Object.assign({ img, x, y, vx: Math.cos(ang) * sp, vy: Math.sin(ang) * sp, ang, sp, life, dmg, el, age: 0, nextTrail: 30 + Math.random() * 40, flick: 0, f: 0, phase: Math.random() * 6.28, spin: Math.random() * 6.28 }, extra || {});
    S.push(s); return s;
  };

  P.shoot = function (e) { // ranged enemy projectile: same speed and damage as before, new elemental sprite
    const sp = e.el === 'wind' ? 200 : 150;
    this.spawnShot(e.x, e.y, e.aim, sp, 1800, e.dmg, e.el);
    Sfx.elem(e.el);
  };

  P.shotTrail = function (s) { // subtle per-element trail, limited by the shared fx pool
    if (!this.fxPart) return;
    const ang = s.ang !== undefined ? s.ang : Math.atan2(s.vy, s.vx), ca = Math.cos(ang), sa = Math.sin(ang), rnd = Math.random;
    const bx = s.x - ca * 5 + (rnd() - 0.5) * 2, by = s.y - sa * 5 + (rnd() - 0.5) * 2;
    if (s.el === 'fire') {
      this.fxPart({ tex: 'emb_dot', x: bx, y: by, vx: -ca * 16 + (rnd() - 0.5) * 10, vy: -sa * 16 + (rnd() - 0.5) * 10 - 6, drag: 1.6, life: 240 + rnd() * 110, sz0: rnd() < 0.35 ? 6 : 5, sz1: 1.2, col: rnd() < 0.5 ? 0xffb347 : 0xff6a2a, a0: 0.8, fl: 1, dep: 924 });
    } else if (s.el === 'water') {
      this.fxPart({ tex: 'emb_bubble', add: false, x: bx, y: by, vx: -ca * 14 + (rnd() - 0.5) * 8, vy: -sa * 14 - 6 + (rnd() - 0.5) * 6, drag: 1.4, life: 280 + rnd() * 120, sz0: 4.5, sz1: 6.5, col: 0x9fe0ff, a0: 0.72, dep: 924 });
    } else if (s.el === 'earth') {
      if (rnd() < 0.7) this.fxPart({ tex: 'emb_diamond', add: false, x: bx, y: by, vx: -ca * 20 + (rnd() - 0.5) * 26, vy: -sa * 20 + (rnd() - 0.5) * 26, drag: 2, vr: (rnd() - 0.5) * 9, life: 230 + rnd() * 110, sz0: 4.2, sz1: 1.4, col: rnd() < 0.5 ? 0xa08a5e : 0x6f5d3d, a0: 0.9, dep: 924 });
    } else if (s.el === 'wind') {
      this.fxPart({ tex: 'emb_streak', x: bx - ca * 2, y: by - sa * 2, vx: -ca * 12, vy: -sa * 12, drag: 1.2, rot: ang, life: 150 + rnd() * 60, sz0: 15, sz1: 22, col: 0xaef0e2, a0: 0.42, dep: 924 });
    }
  };

  P.shotBurst = function (s, kind) { // kind: 'hit' (touched Ayla), 'cut' (slashed), 'expire' (flew out). Restrained and short.
    if (!this.fxAnim || !this.fxPart || !s) return;
    const el = s.el, E = EL[el] || EL.fire, x = s.x, y = s.y, now = this.time.now, rnd = Math.random, hit = kind === 'hit' || kind === 'cut';
    const ang = s.ang !== undefined ? s.ang : Math.atan2(s.vy || 1, s.vx || 0);
    if (hit) this.fxAnim(now, { tex: 'fx_ring_soft', tint: E.col, add: el !== 'earth', depth: 926, x, y, sx0: 0.08, sx1: el === 'earth' ? 0.3 : 0.26, a: 0.72, dur: 200, fin: 0.12, fp: 1.3 });
    if (el === 'fire') {
      for (let i = 0, n = hit ? 5 : 3; i < n; i++) { const a = rnd() * TAU, v = (hit ? 34 : 18) + rnd() * 26;
        this.fxPart({ tex: 'emb_dot', x: x + Math.cos(a) * 3, y: y + Math.sin(a) * 3, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 14, drag: 2.4, life: 260 + rnd() * 140, sz0: hit ? 7 : 5, sz1: 1.2, col: i % 2 ? 0xffb347 : 0xff6a2a, a0: 0.9, fl: 1, dep: 926 }); }
      if (hit) this.fxPart({ tex: 'emb_star', x, y, vx: 0, vy: -6, life: 140, sz0: 13, sz1: 3, col: 0xfff0c0, a0: 0.95, dep: 926 });
    } else if (el === 'water') {
      for (let i = 0, n = hit ? 5 : 3; i < n; i++) { const a = rnd() * TAU, v = (hit ? 30 : 16) + rnd() * 24;
        if (i < 2) this.fxPart({ tex: 'emb_bubble', add: false, x: x + Math.cos(a) * 4, y: y + Math.sin(a) * 4, vx: Math.cos(a) * v * 0.5, vy: Math.sin(a) * v * 0.5 - 16, drag: 1.6, life: 300 + rnd() * 140, sz0: 5, sz1: 7.5, col: 0xbfeaff, a0: 0.8, dep: 926 });
        else this.fxPart({ tex: 'emb_dot', x: x + Math.cos(a) * 3, y: y + Math.sin(a) * 3, vx: Math.cos(a) * v, vy: Math.sin(a) * v, drag: 2.6, life: 220 + rnd() * 120, sz0: 6, sz1: 1.5, col: i % 2 ? 0x8fe0ff : 0x4aa8ff, a0: 0.9, dep: 926 }); }
    } else if (el === 'earth') {
      for (let i = 0, n = hit ? 6 : 3; i < n; i++) { const a = rnd() * TAU, v = (hit ? 46 : 22) + rnd() * 34;
        if (i < 2) this.fxPart({ tex: 'emb_dot', add: false, x: x + Math.cos(a) * 4, y: y + Math.sin(a) * 4, vx: Math.cos(a) * 14, vy: Math.sin(a) * 14 - 6, drag: 2.2, life: 300 + rnd() * 120, sz0: 8, sz1: 16, col: 0xb8a37a, a0: 0.42, dep: 925 });
        else this.fxPart({ tex: 'emb_diamond', add: false, x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 24, ay: 300, drag: 0.8, vr: (rnd() - 0.5) * 10, life: 280 + rnd() * 130, sz0: 5.5, sz1: 3, col: i % 2 ? 0xa08a5e : 0x6f5d3d, a0: 1, dep: 926 }); }
    } else { // wind
      for (let i = 0, n = hit ? 4 : 2; i < n; i++) { const a = ang + (i - (n - 1) / 2) * 0.7 + (rnd() - 0.5) * 0.3, v = (hit ? 70 : 36) + rnd() * 34;
        this.fxPart({ tex: 'emb_streak', x: x + Math.cos(a) * 3, y: y + Math.sin(a) * 3, vx: Math.cos(a) * v, vy: Math.sin(a) * v, drag: 3.2, ao: 0, life: 170 + rnd() * 90, sz0: 16, sz1: 26, col: i % 2 ? 0xd8fbff : 0x8fe8d0, a0: 0.75, dep: 926 }); }
    }
  };

  P.elemImpact = function (x, y, el, power, ang) { // small elemental hit burst for player attacks (kept below the damage numbers)
    if (!this.fxPart || !this.fxAnim) return;
    const now = this.time.now, E = EL[el] || EL.fire, rnd = Math.random, a0 = ang || 0, p = power || 1;
    this.fxAnim(now, { tex: 'fx_ring_soft', tint: E.col, add: el !== 'earth', depth: 928, x, y: y - 6, sx0: 0.07, sx1: el === 'earth' ? 0.24 : 0.2, a: el === 'earth' ? 0.55 : 0.65, dur: 170, fin: 0.14, fp: 1.4 });
    if (el === 'fire') {
      for (let i = 0, n = 4 + (p > 1.1 ? 2 : 0); i < n; i++) { const a = a0 + (rnd() - 0.5) * 2.4, v = 34 + rnd() * 34;
        this.fxPart({ tex: i < 1 ? 'emb_star' : 'emb_dot', x: x + Math.cos(a) * 4, y: y - 6 + Math.sin(a) * 4, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 22, drag: 2.3, life: 240 + rnd() * 140, sz0: i < 1 ? 11 : 6.5, sz1: 1.2, col: i % 2 ? 0xffb347 : 0xff6a2a, a0: 0.9, fl: 1, dep: 927 }); }
    } else if (el === 'water') {
      for (let i = 0, n = 4 + (p > 1.1 ? 1 : 0); i < n; i++) { const a = a0 + (rnd() - 0.5) * 2.2, v = 30 + rnd() * 32;
        if (i < 2) this.fxPart({ tex: 'emb_bubble', add: false, x: x + Math.cos(a) * 4, y: y - 6 + Math.sin(a) * 4, vx: Math.cos(a) * v * 0.5, vy: Math.sin(a) * v * 0.5 - 18, drag: 1.6, life: 300 + rnd() * 120, sz0: 5, sz1: 7.5, col: 0xbfeaff, a0: 0.8, dep: 927 });
        else this.fxPart({ tex: 'emb_dot', x: x + Math.cos(a) * 4, y: y - 6 + Math.sin(a) * 4, vx: Math.cos(a) * v, vy: Math.sin(a) * v, drag: 2.5, life: 220 + rnd() * 110, sz0: 6, sz1: 1.5, col: i % 2 ? 0x8fe0ff : 0x4aa8ff, a0: 0.9, dep: 927 }); }
    } else if (el === 'earth') {
      for (let i = 0, n = 4 + (p > 1.1 ? 2 : 0); i < n; i++) { const a = a0 + (rnd() - 0.5) * 2.6, v = 44 + rnd() * 34;
        if (i < 2) this.fxPart({ tex: 'emb_dot', add: false, x: x + Math.cos(a) * 4, y: y + Math.sin(a) * 2, vx: Math.cos(a) * 16, vy: Math.sin(a) * 10 - 8, drag: 2.2, life: 300 + rnd() * 110, sz0: 8, sz1: 16, col: 0xb8a37a, a0: 0.42, dep: 926 });
        else this.fxPart({ tex: 'emb_diamond', add: false, x, y: y - 6, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 26, ay: 300, drag: 0.8, vr: (rnd() - 0.5) * 10, life: 280 + rnd() * 130, sz0: 5.5, sz1: 3, col: i % 2 ? 0xa08a5e : 0x6f5d3d, a0: 1, dep: 927 }); }
    } else {
      for (let i = 0, n = 3 + (p > 1.1 ? 1 : 0); i < n; i++) { const a = a0 + (i % 2 ? 1 : -1) * (0.5 + rnd() * 0.25) + (rnd() - 0.5) * 0.2, v = 70 + rnd() * 36;
        this.fxPart({ tex: 'emb_streak', x, y: y - 6, vx: Math.cos(a) * v, vy: Math.sin(a) * v, drag: 3.4, ao: 0, life: 160 + rnd() * 80, sz0: 15, sz1: 25, col: i % 2 ? 0xeafff5 : 0x8fe8d0, a0: 0.72, dep: 927 }); }
    }
  };

  P.updateShots = function (time, delta) { // animate, emit trails, keep the original hit test and damage untouched
    const p = this.player, S = this.shots; if (!S) return;
    const dt = Math.min(delta, 50);
    for (let i = S.length - 1; i >= 0; i--) {
      const s = S[i];
      s.x += s.vx * dt / 1000; s.y += s.vy * dt / 1000; s.life -= dt; s.age = (s.age || 0) + dt;
      const img = s.img; if (img && img.active) {
        img.setPosition(s.x, s.y);
        const A = SHOT_ART[s.el] || SHOT_ART.fire, ang = s.ang !== undefined ? s.ang : Math.atan2(s.vy, s.vx), sc = A.scale * (s.boss ? 1.05 : 1);
        if (s.el === 'fire') {
          s.flick += dt; if (s.flick > 75) { s.flick = 0; s.f = s.f ? 0 : 1; if (img.texture.key !== A.tex[s.f]) img.setTexture(A.tex[s.f]); }
          img.setRotation(ang).setScale(sc * (1 + 0.05 * Math.sin(s.age / 55 + s.phase)));
        } else if (s.el === 'water') {
          img.setRotation(ang + Math.sin(s.age / 85 + s.phase) * 0.09).setScale(sc * (1 + 0.04 * Math.sin(s.age / 70)), sc * (1 - 0.07 * Math.sin(s.age / 70 + 1)));
        } else if (s.el === 'earth') {
          s.spin += dt * 0.0075; img.setRotation(s.spin).setScale(sc);
        } else if (s.el === 'wind') {
          img.setRotation(ang).setScale(sc * (1 + 0.08 * Math.sin(s.age / 45 + s.phase)), sc * 0.95);
        } else img.setRotation(ang);
        if (s.age >= s.nextTrail) { s.nextTrail = s.age + A.trail * (0.85 + Math.random() * 0.3); this.shotTrail(s); }
      }
      let dead = s.life <= 0, hit = false;
      if (!dead && (s.x - p.x) ** 2 + (s.y - p.y - 6) ** 2 < 170 && time > this.invulUntil && time >= this.dodgeUntil && !(time < this.jumpUntil && this.jumpLift > 9)) {
        this.hurtPlayer(time, s, s.dmg); if (s.el === 'water') this.pSlow = time + 1200; dead = true; hit = true; // water bolts slow you
      }
      if (dead) { this.shotBurst(s, hit ? 'hit' : 'expire'); if (img) img.destroy(); S.splice(i, 1); }
    }
  };

  /* ====================== 5. MOBILE CONTROLS, STATE, TEST HOOKS ====================== */
  const origCreate = P.create;
  P.create = function () {
    this.hazards = []; this.jumpLift = 0; this.jumpUntil = 0; this.airAtkUntil = 0; this.surgeUntil = 0; this.surgeDone = true;
    origCreate.call(this);
    buildShotArt(this); // Stage 13.2: elemental projectile sprites (textures are reusable across area restarts)
    ['down', 'up', 'left', 'right'].forEach(dir => {
      const key = 'ayla-jump-' + dir;
      if (!this.anims.exists(key)) this.anims.create({ key, frames: Array.from({ length: 4 }, (_, i) => ({ key: 'ayla_jump_' + dir + '_' + i })), frameRate: 13, repeat: 0 });
    });
    this.hazardG = this.add.graphics().setDepth(4);
    this.jumpQueued = false; this.btnJ = { x: W - 286, y: H - 108, r: 27 };
    const circ = this.add.circle(this.btnJ.x, this.btnJ.y, this.btnJ.r, 0xffffff, 0.001).setScrollFactor(0).setDepth(1001).setInteractive()
      .on('pointerdown', () => { Sfx.init(); this.jumpQueued = true; });
    const lab = this.add.text(this.btnJ.x, this.btnJ.y, 'JUMP', { fontFamily: 'sans-serif', fontSize: '8px', color: '#dfe6ff', fontStyle: 'bold' }).setOrigin(0.5).setScrollFactor(0).setDepth(1002).setStroke('#0a0c1c', 2);
    this.btnObjs.push([this.btnJ, circ, lab]);
    addVillageExtras(this);
    this.relayout();
    if (isTouch() && !G.flags.flowHint) {
      G.flags.flowHint = true; commit();
      this.time.delayedCall(3200, () => { if (this.sys.isActive()) this.toast('JUMP clears low attacks. Attack while airborne for a landing slam. A last-second dodge triggers Aether Surge.'); });
    }
  };

  const origRelayout = P.relayout;
  P.relayout = function () {
    origRelayout.call(this);
    if (!this.btnJ || !this.L) return;
    const cp = this.L.cp;
    if (cp) { this.btnJ.x = W - 48; this.btnJ.y = H - 190; if (this.btnU) { this.btnU.x = W - 48; this.btnU.y = H - 254; } }
    else { this.btnJ.x = W - 286; this.btnJ.y = H - 108; if (this.btnU) { this.btnU.x = W - 210; this.btnU.y = H - 70; } } // free slot left of USE and HEAL
    (this.btnObjs || []).forEach(o => { if (o[0] === this.btnJ || o[0] === this.btnU) { o[1].setPosition(o[0].x, o[0].y); o[2].setPosition(o[0].x, o[0].y + o[0].r * 0.64); } });
  };

  const origDrawButtons = P.drawButtons;
  P.drawButtons = function (u, time, E) {
    origDrawButtons.call(this, u, time, E);
    if (!this.btnJ) return;
    this._ptrs = this._ptrs || [...this.input.manager.pointers, this.input.mousePointer].filter(Boolean);
    const st = this._btnSt = this._btnSt || {}, s0 = st.j || (st.j = { prev: 0, ping: -1e9, press: -1e9, dn: false });
    const rem = Math.max(0, (this.nextJumpAt - time) / 730), dn = this._ptrs.some(q => q.isDown && Math.hypot(q.x - this.btnJ.x, q.y - this.btnJ.y) < this.btnJ.r + 4);
    if (s0.prev <= 0 && rem > 0) s0.press = time; if (s0.prev > 0 && rem <= 0) s0.ping = time; if (dn && !s0.dn) s0.press = time; s0.prev = rem; s0.dn = dn;
    HUD.button(u, this.btnJ, 'jump', rem, 0x9fe3ff, time, s0, dn, time < this.jumpUntil);
  };

  const origUpdate = P.update;
  P.update = function (time, delta) {
    if (!this.dead && !UI.open) { this.checkSurge(time); this.updateHazards(time); }
    origUpdate.call(this, time, delta);
    this.drawHazards(time);
  };

  /* small introspection hook used by the automated smoke test; no gameplay effect */
  window.AetherfallFlow = {
    version: '1.0',
    get state() { const s = GAME.scene.getScene('Game'); return s && s.player ? { area: s.areaId, hp: s.hp, maxHp: s.maxHp, energy: s.energy, gold: G.gold, x: s.player.x, y: s.player.y, jumping: s.time.now < s.jumpUntil, lift: s.jumpLift || 0, surgeUntil: s.surgeUntil || 0, hazards: (s.hazards || []).length, enemies: s.enemies ? s.enemies.countActive(true) : 0, boss: s.boss ? { type: s.boss.type, hp: s.boss.hp, state: s.boss.state, p2: !!s.boss.p2 } : null, btnJ: s.btnJ ? [s.btnJ.x, s.btnJ.y] : null } : null; }
  };
})();
