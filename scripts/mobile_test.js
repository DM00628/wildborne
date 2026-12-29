// Playwright snippet: phone-sized touch profile (emulated, so it checks controls and layout, not real phone speed).
async (mainPage) => {
  const hidden = await mainPage.context().browser().browserType().launch({ channel: "chrome", headless: true });
  const ctx = await hidden.newContext({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true,
    userAgent: "Mozilla/5.0 (Linux; Android 15; Pixel 9) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36" });
  const page = await ctx.newPage(), out = {}, errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  const st = () => page.evaluate(() => JSON.parse(window.wbState)), cdp = await ctx.newCDPSession(page);
  const touch = (type, pts) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: pts.map((p, id) => ({ x: p[0], y: p[1], id })) });
  await page.goto("http://127.0.0.1:8060/?debug=1"); await page.waitForFunction(() => window.wbState, null, { timeout: 40000 }); await page.waitForTimeout(1500);
  await page.screenshot({ path: "test-results/m_title.png" });
  await page.evaluate(() => window.wb("new")); await page.waitForTimeout(6500);
  const a = await st(); out.start = [a.state, a.touch, a.quality, a.fps, a.draws, a.tris];
  await touch("touchStart", [[80, 310]]); await touch("touchMove", [[80, 262]]); await page.waitForTimeout(1500);
  await page.screenshot({ path: "test-results/m_play.png" });
  await touch("touchEnd", []); await page.waitForTimeout(300);
  const b = await st(); out.stickWalked = +Math.hypot(b.x - a.x, b.z - a.z).toFixed(1);
  await page.evaluate(() => { window.wb("stage meet_oriel"); window.wb("near oriel"); }); await page.waitForTimeout(500);
  out.target = (await st()).target;
  await touch("touchStart", [[783, 273]]); await page.waitForTimeout(80); await touch("touchEnd", []); await page.waitForTimeout(1800);
  out.talk = (await st()).state === 4; await page.screenshot({ path: "test-results/m_talk.png" });
  out.errors = [...new Set(errors)]; await hidden.close(); return out;
}
