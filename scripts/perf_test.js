// Playwright snippet: phone layout with the CPU slowed 4x. An estimate only: the graphics chip is still this computer's.
async (mainPage) => {
  const hidden = await mainPage.context().browser().browserType().launch({ channel: "chrome", headless: true });
  const ctx = await hidden.newContext({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true,
    userAgent: "Mozilla/5.0 (Linux; Android 15; Pixel 9) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36" });
  const page = await ctx.newPage(), cdp = await ctx.newCDPSession(page), out = {};
  const st = () => page.evaluate(() => JSON.parse(window.wbState)), cmd = (c) => page.evaluate((x) => window.wb(x), c);
  await page.goto("http://127.0.0.1:8060/?debug=1"); await page.waitForFunction(() => window.wbState, null, { timeout: 40000 });
  await cmd("new"); await page.waitForTimeout(6000);
  await cdp.send("Emulation.setCPUThrottlingRate", { rate: 4 });
  for (const [name, x, z, yaw] of [["camp", -42, 56, 0], ["river", 10, 40, 0.6], ["falls", 8, -80, 0], ["forest", -20, 48, 1.4]]) {
    await cmd(`go ${x} ${z} ${yaw}`); await page.waitForTimeout(1500);
    const f = await page.evaluate(() => new Promise((r) => { const t = []; let last = performance.now();
      const s = (n) => { t.push(n - last); last = n; t.length < 150 && n - t0 < 6000 ? requestAnimationFrame(s) : r(t.slice(1).sort((a, b) => a - b)); }; const t0 = last; requestAnimationFrame(s); }));
    const s = await st();
    out[name] = { fpsTypical: Math.round(1000 / f[f.length >> 1]), fpsWorst5pc: Math.round(1000 / f[Math.floor(f.length * 0.95)]), quality: s.quality, draws: s.draws, tris: s.tris };
    await page.screenshot({ path: `test-results/perf_${name}.png` });
  }
  await hidden.close(); return out;
}
