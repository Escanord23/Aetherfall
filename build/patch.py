import io, re
src = open('build/base.html', encoding='utf-8').read()
up = open('build/upgrade.js', encoding='utf-8').read()
s14 = open('build/stage14.js', encoding='utf-8').read()
s15 = open('build/stage15.js', encoding='utf-8').read()
s16 = open('build/stage16.js', encoding='utf-8').read()
s17 = open('build/stage17.js', encoding='utf-8').read()
s18 = open('build/stage18.js', encoding='utf-8').read()
s19 = open('build/stage19.js', encoding='utf-8').read()
s20 = open('build/stage20.js', encoding='utf-8').read()
N = 0
def rep(old, new, count=1):
    global src, N
    c = src.count(old)
    assert c >= count, ('missing (%d): %r' % (c, old[:110]))
    src = src.replace(old, new, count); N += 1

# ---- title / data ------------------------------------------------------------
rep('<title>Aetherfall – Stage 10 Graphics Remaster + Living World</title>', '<title>Aetherfall – Aetherflow Edition</title>')

# ---- Stage 15: reset progress button in the inventory footer ------------------
rep('.inv-foot button{margin:0}', '.inv-foot button{margin:0}.inv-foot .inv-reset{margin-right:auto;background:linear-gradient(180deg,#7a2a2e,#3a1418)!important;border-color:#ff7a7a!important;color:#ffe2e2!important}')

# ---- Ayla: dedicated jump animation frames ----------------------------------
rep('const CN = { idle: 12, walk: 8, run: 8, attack: 4, dodge: 4, hurt: 2 };',
    'const CN = { idle: 12, walk: 8, run: 8, attack: 4, dodge: 4, hurt: 2, jump: 4 };')
rep("      else if (action === 'hurt') { lean = [-2.8, -1.2][step];",
    "      else if (action === 'jump') { lean = [0.4, 1.2, 1.8, 1.0][step]; crouch = [1.8, 0.8, 0.0, 0.4][step]; sA = [-2.0, -3.4, -4.2, -3.0][step]; sB = -sA; lA = [0.5, 2.2, 3.4, 2.0][step]; lB = [0.4, 1.3, 2.8, 1.7][step]; arm = [-2.0, -3.0, -3.8, -2.8][step]; hair = [1.6, 2.9, 3.2, 2.2][step]; rib = hair * 1.1; mouth = [1, 1, 0, 0][step]; }\n      else if (action === 'hurt') { lean = [-2.8, -1.2][step];")
rep("        for (let i = 0; i < 2; i++) hf('ayla_hurt_' + dir + '_' + i, dir, i, 'hurt', armorId, gear);",
    "        for (let i = 0; i < 4; i++) hf('ayla_jump_' + dir + '_' + i, dir, i, 'jump', armorId, gear);\n        for (let i = 0; i < 2; i++) hf('ayla_hurt_' + dir + '_' + i, dir, i, 'hurt', armorId, gear);")

# ---- HUD: jump glyph ----------------------------------------------------------
rep("    } else if (k === 'cycle') {",
    "    } else if (k === 'jump') { // upward chevrons over a ground line\n      u.lineStyle(w * 1.25, col, a).beginPath(); u.moveTo(cx - s * 0.72, cy + s * 0.02); u.lineTo(cx, cy - s * 0.78); u.lineTo(cx + s * 0.72, cy + s * 0.02); u.strokePath();\n      u.beginPath(); u.moveTo(cx - s * 0.5, cy + s * 0.6); u.lineTo(cx, cy + s * 0.05); u.lineTo(cx + s * 0.5, cy + s * 0.6); u.strokePath();\n      u.lineStyle(w * 0.75, acc, a * 0.85).lineBetween(cx - s * 0.85, cy + s * 0.95, cx + s * 0.85, cy + s * 0.95);\n    } else if (k === 'cycle') {")

# ---- input / HUD text ---------------------------------------------------------
rep("addKeys('W,A,S,D,UP,DOWN,LEFT,RIGHT,SPACE,J,K,SHIFT,R,Q,E,L,H,ONE,TWO,THREE,FOUR,F,I,M,B,ESC')",
    "addKeys('W,A,S,D,UP,DOWN,LEFT,RIGHT,SPACE,J,K,SHIFT,R,Q,E,L,H,Z,C,ONE,TWO,THREE,FOUR,F,I,M,B,ESC')")
rep("'Move: WASD/Arrows or left touch   Attack: Space/J   Dodge: Shift/K   Element: Q or 1-4   Special: E   Heal: H / HEAL'",
    "'Move: WASD / left stick   Attack: Space or J   Jump: Z or C   Dodge: Shift or K   Element: Q or 1-4   Special: E   Heal: H   Talk: F'")

# ---- well blessing contributes to max HP -------------------------------------
rep("  refreshStats() { this.stat = calcStats(); this.maxHp = CFG.playerHP + this.stat.hp; this.hp = Math.min(this.hp, this.maxHp); }",
    "  refreshStats() { this.stat = calcStats(); this.maxHp = CFG.playerHP + this.stat.hp + (G.flags.wellBlessing ? 15 : 0); this.hp = Math.min(this.hp, this.maxHp); }")

# ---- worn gear follows the jump lift: handled inside syncGear (Stage 13.2 hand-grip attachment) ----

# ---- combat: elemental reactions ---------------------------------------------
rep("    dmg = Math.max(1, Math.round(dmg * (weak ? T.weakMult : resist ? RESIST_MULT : soft ? 0.75 : T.armor)));\n    e.hp -= dmg;",
    "    dmg = Math.max(1, Math.round(dmg * (weak ? T.weakMult : resist ? RESIST_MULT : soft ? 0.75 : T.armor)));\n    let reaction = null; // Aetherflow: chained elements react with the status left by the previous hit\n    if (!resist) {\n      if (el === 'water' && time < e.burnUntil) { reaction = 'VAPORIZE'; dmg = Math.round(dmg * 1.35); e.burnUntil = 0; }\n      else if (el === 'earth' && time < e.slowUntil) { reaction = 'MIRED'; e.slowUntil = 0; }\n      else if (el === 'wind' && time < e.burnUntil) reaction = 'WILDFIRE';\n    }\n    e.hp -= dmg;")
rep("    if (el === 'water' && !resist) e.slowUntil = time + (o.slow || (weak ? 2500 : 1500));\n",
    "    if (el === 'water' && !resist) e.slowUntil = time + (o.slow || (weak ? 2500 : 1500));\n    if (reaction === 'MIRED') e.stun = Math.max(e.stun, time + 900); // roots bind the target in place\n    if (reaction === 'VAPORIZE') { this.popup(e.x, e.y - 54, 'VAPORIZE!', '#bfeaff', 14); this.ringFx(e.x, e.y, 0x9fe8ff, 38, true); this.sparks(e.x, e.y, 0xdff8ff, 10, 34); }\n    else if (reaction === 'MIRED') { this.popup(e.x, e.y - 54, 'MIRED!', '#a8e06a', 14); this.ringFx(e.x, e.y, 0x8fdc5c, 34, false); this.sparks(e.x, e.y, 0x8fdc5c, 8, 26); }\n    else if (reaction === 'WILDFIRE') { this.popup(e.x, e.y - 54, 'WILDFIRE!', '#ffb35a', 14); this.ringFx(e.x, e.y, 0xff8a3a, 36, true); this.enemies.getChildren().forEach(o2 => { if (o2 !== e && o2.active && !o2.dying && Phaser.Math.Distance.Between(e.x, e.y, o2.x, o2.y) < 95) { o2.burnUntil = time + 1800; o2.burnTick = time + 500; } }); }\n")

# ---- attack: surge + aerial multipliers and landing-slam window --------------
rep("    this.comboAt = time;\n    const big = this.combo === 3, dir = this.combo % 2 ? 1 : -1;\n    const dmg = CFG.attackDamage * E.dmg * (big ? 2 : 1) * (G.items.shard ? 1.1 : 1), range = E.range * (big ? 1.3 : 1);",
    "    this.comboAt = time;\n    this.airAtk = time < this.jumpUntil; if (this.airAtk) this.airAtkUntil = this.jumpUntil + 120;\n    const surgeHit = time < this.surgeUntil; this.surgeUntil = 0;\n    const big = this.combo === 3, dir = this.combo % 2 ? 1 : -1;\n    const dmg = CFG.attackDamage * E.dmg * (big ? 2 : 1) * (G.items.shard ? 1.1 : 1) * (surgeHit ? 1.25 : 1) * (this.airAtk ? 1.15 : 1), range = E.range * (big ? 1.3 : 1);\n    if (surgeHit) this.popup(p.x, p.y - 38, 'SURGE STRIKE', '#bff4ff', 12);")
rep("    for (let i = this.shots.length - 1; i >= 0; i--) { // slashes cut through enemy projectiles",
    "    if (this.airAtk) { // an airborne slash carries Ayla a little further and keeps the landing slam window alive\n      p.setVelocity(Math.cos(f) * 190, Math.sin(f) * 190); this.lungeUntil = Math.max(this.lungeUntil, time + 120);\n    }\n    for (let i = this.shots.length - 1; i >= 0; i--) { // slashes cut through enemy projectiles")

# ---- dodge: cancels a hop cleanly, opens the Surge check window --------------
rep("  dodge(time, vx, vy) {\n    if (time < this.dodgeReady) return;\n    if (this.energy < CFG.dodgeCost)",
    "  dodge(time, vx, vy) {\n    if (time < this.dodgeReady) return;\n    this.endJump(); this.dodgeAt = time; this.surgeDone = false; // a ground dodge always lands first\n    if (this.energy < CFG.dodgeCost)")

# ---- hurtPlayer / projectiles: airborne Ayla clears low attacks --------------
rep("  hurtPlayer(time, from, dmg) {\n    dmg = Math.max(1, Math.round(dmg * (1 - Math.min(0.6, this.stat.def * 0.04))));",
    "  hurtPlayer(time, from, dmg) {\n    if (time < this.jumpUntil && this.jumpLift > 9) return; // low sweeps, slams and bolts pass under a jump\n    dmg = Math.max(1, Math.round(dmg * (1 - Math.min(0.6, this.stat.def * 0.04))));")
rep("      if (!dead && (s.x - p.x) ** 2 + (s.y - p.y - 6) ** 2 < 170 && time > this.invulUntil && time >= this.dodgeUntil) {",
    "      if (!dead && (s.x - p.x) ** 2 + (s.y - p.y - 6) ** 2 < 170 && time > this.invulUntil && time >= this.dodgeUntil && !(time < this.jumpUntil && this.jumpLift > 9)) {")

# ---- update loop: jump input, air drift, jump animation ----------------------
rep("    this.dodgeQueued = false;\n    const dodging = time < this.dodgeUntil;",
    "    this.dodgeQueued = false;\n    if (JD(k.Z) || JD(k.C) || this.jumpQueued) this.tryJump(time, vx, vy);\n    this.jumpQueued = false;\n    this.updJump(time);\n    const dodging = time < this.dodgeUntil;")
rep("      if (time > this.hitStun && time > this.lungeUntil) {",
    "      if (time < this.jumpUntil) { // air drift: keep momentum, steer with the stick, never stop dead mid-hop\n        const m = Math.hypot(vx, vy), bv = p.body.velocity, ea = 1 - Math.exp(-delta / 110), js = 168;\n        const tx = m > 0.2 ? vx / m * js : this.jumpV.x * 0.78, ty = m > 0.2 ? vy / m * js : this.jumpV.y * 0.78;\n        p.setVelocity(bv.x + (tx - bv.x) * ea, bv.y + (ty - bv.y) * ea);\n        if (m > 0.2) this.face = Math.atan2(vy, vx);\n      } else if (time > this.hitStun && time > this.lungeUntil) {")
rep("    if (dodging) {\n      // Continue the dedicated dodge sequence; the new frames use identical canvas bounds.",
    "    if (time < this.jumpUntil && time > this.lungeUntil - 60) {\n      // Dedicated hop poses: crouch, rise, tucked apex, reach for the landing.\n      const jk = 'ayla-jump-' + facingDir;\n      if (!p.anims.isPlaying || !p.anims.currentAnim || p.anims.currentAnim.key !== jk) p.anims.play(jk, true);\n      p.setAngle(0); p.setFlipX(false); p.anims.timeScale = 1;\n    } else if (dodging) {\n      // Continue the dedicated dodge sequence; the new frames use identical canvas bounds.")

# ---- clean up the map panel markup -------------------------------------------
rep("Close</button></p></div>'.replace('</p></div>', '</div>'), 'panel');", "Close</button></div>', 'panel');")

# ---- Stage 14: Gloomroot uses its own warning shapes; hide the old red wind-up ring ----
rep("      if (e.state === 'windup') { const T = TYPES[e.type]; if (T.slam) w.lineStyle(2, 0xff4040, 0.7).strokeCircle(e.x, e.y + 6, T.slam); else if (T.ranged) w.lineStyle(1, 0xff4040, 0.7).lineBetween(e.x, e.y, e.x + Math.cos(e.aim) * 70, e.y + Math.sin(e.aim) * 70); }",
    "      if (e.state === 'windup' && e.type !== 'gloomroot') { const T = TYPES[e.type]; if (T.slam) w.lineStyle(2, 0xff4040, 0.7).strokeCircle(e.x, e.y + 6, T.slam); else if (T.ranged) w.lineStyle(1, 0xff4040, 0.7).lineBetween(e.x, e.y, e.x + Math.cos(e.aim) * 70, e.y + Math.sin(e.aim) * 70); }")

# ---- Stage 14: boss phases shown in the HUD title -----------------------------
rep("    if (showB) { this.bossTx.setText(B.type === 'ashenwarden' ? 'ASHEN WARDEN - weak to Water' : 'GLOOMROOT - weak to Wind').setColor(B.type === 'ashenwarden' ? '#ff9a62' : '#d98cff'); this.drawBossBar(u, B); }",
    "    if (showB) { const bTxt = B.type === 'ashenwarden' ? ('ASHEN WARDEN - PHASE ' + (B.p3 ? '3' : B.p2 ? '2' : '1') + ' - weak to Water' + (B.wdQuench >= 100 ? ' - QUENCHED!' : '')) : (B.p3 ? 'GLOOMROOT - HEART OF ROT - weak to Wind' : B.p2 ? 'GLOOMROOT - AWAKENED - weak to Wind' : 'GLOOMROOT - weak to Wind'); this.bossTx.setText(bTxt).setColor(B.type === 'ashenwarden' ? (B.wdQuench >= 100 ? '#9fe8ff' : B.p3 ? '#ffe0a0' : B.p2 ? '#ff9a4a' : '#ffb36a') : B.p3 ? '#ff9ae8' : B.p2 ? '#d9a6ff' : '#b6e08a'); this.drawBossBar(u, B); }")

# ---- Stage 15: Ashen Warden uses its own warning shapes; hide the old red wind-up ring ----
rep("if (e.state === 'windup' && e.type !== 'gloomroot')", "if (e.state === 'windup' && e.type !== 'gloomroot' && e.type !== 'ashenwarden')")

# ---- inject the expansion scripts --------------------------------------------
assert src.count('</body>') == 1
src = src.replace('</body>', '<script>\n' + up + '\n</script>\n<script>\n' + s14 + '\n</script>\n<script>\n' + s15 + '\n</script>\n<script>\n' + s16 + '\n</script>\n<script>\n' + s17 + '\n</script>\n<script>\n' + s18 + '\n</script>\n<script>\n' + s19 + '\n</script>\n<script>\n' + s20 + '\n</script>\n</body>')
open('Aetherfall.html', 'w', encoding='utf-8').write(src)
# extract all inline scripts for syntax checking
scripts = re.findall(r'<script>\n(.*?)</script>', src, re.S)
open('build/final_inline.js', 'w', encoding='utf-8').write('\n;\n'.join(scripts))
print('patches applied:', N, 'chars:', len(src), 'inline scripts:', len(scripts))
