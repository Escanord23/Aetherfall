// Check the APK's bundled HTML + local Phaser with no network, at phone-landscape size.
const { chromium } = require('../pw/node_modules/playwright');
const path = require('path');
const fs = require('fs');
const EXE = process.env.HOME + '/.cache/ms-playwright/chromium_headless_shell-1148/chrome-linux/headless_shell';
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const file = 'file://' + path.resolve(__dirname, 'app/assets/index.html');
  const browser = await chromium.launch({ executablePath: EXE, args: ['--no-sandbox', '--disable-gpu', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const ctx = await browser.newContext({ viewport: { width: 800, height: 360 }, hasTouch: true, deviceScaleFactor: 2 });
  const page = await ctx.newPage();
  const errors = [], external = [];
  page.on('pageerror', e => errors.push('page: ' + e.message));
  page.on('console', m => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
  page.on('request', r => { const u = r.url(); if (!u.startsWith('file://') && !u.startsWith('data:') && !u.startsWith('blob:')) external.push(u); });
  await page.goto(file, { waitUntil: 'load', timeout: 30000 });
  await page.waitForFunction(() => window.AetherfallFlow && window.AetherfallFlow.state, null, { timeout: 20000 });
  // Close the one-time prologue card if it opens.
  for (let i = 0; i < 100; i++) { if (await page.evaluate(() => UI.open)) break; await sleep(50); }
  await page.evaluate(() => { if (UI.open) UI.hide(); });
  await sleep(250);
  const boot = await page.evaluate(() => ({ st: AetherfallFlow.state, tex: GAME.scene.getScene('Game').textures.list ? Object.keys(GAME.scene.getScene('Game').textures.list).length : -1, hasPhaser: typeof Phaser !== 'undefined' && Phaser.VERSION }));
  // Record jump from the on-screen JUMP button by touch.
  await page.evaluate(() => { window.__mx = 0; window.__j = false; const s = GAME.scene.getScene('Game'); s.events.on('postupdate', () => { const st = AetherfallFlow.state; if (st.lift > window.__mx) window.__mx = st.lift; if (st.jumping) window.__j = true; }); });
  const b = await page.evaluate(() => { const s = GAME.scene.getScene('Game'); const r = GAME.canvas.getBoundingClientRect(); return { cx: r.x + s.btnJ.x / s.scale.width * r.width, cy: r.y + s.btnJ.y / s.scale.height * r.height, x: s.btnJ.x, y: s.btnJ.y, w: s.scale.width, h: s.scale.height, dU: Math.hypot(s.btnJ.x - s.btnU.x, s.btnJ.y - s.btnU.y) }; });
  await page.touchscreen.tap(b.cx, b.cy);
  await sleep(700);
  const after = await page.evaluate(() => ({ mx: Math.round(window.__mx * 10) / 10, jumped: window.__j, jumpingNow: AetherfallFlow.state.jumping, open: UI.open }));
  await page.screenshot({ path: path.resolve(__dirname, 'landscape800x360.png') });
  console.log(JSON.stringify({ phaser: boot.hasPhaser, area: boot.st.area, hp: boot.st.hp, maxHp: boot.st.maxHp, textures: boot.tex, btnJ: { x: Math.round(b.x), y: Math.round(b.y), dU: Math.round(b.dU) }, jump: after, external, errors }, null, 1));
  const ok = boot.hasPhaser && boot.st.area === 'village' && boot.st.hp > 0 && after.mx > 20 && !after.open && external.length === 0 && errors.length === 0;
  console.log(ok ? 'ASSET_TEST_PASS' : 'ASSET_TEST_FAIL');
  await browser.close();
  process.exit(ok ? 0 : 1);
})();
