// Playwright snippet: real-browser check of launch, keys, talk, save, reload, offline. Needs scripts/serve.mjs running.
async (mainPage) => {
  // Hidden and separate, so nobody's typing can reach it and it cannot take focus.
  const hidden = await mainPage.context().browser().browserType().launch({ channel: "chrome", headless: true });
  const ctx = await hidden.newContext({ viewport: { width: 1280, height: 720 } }), page = await ctx.newPage();
  const url = "http://127.0.0.1:8060/?debug=1", out = {}, errors = [];
  page.on("pageerror", (e) => errors.push(e.message)); page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
  const st = () => page.evaluate(() => JSON.parse(window.wbState));
  const cmd = (c) => page.evaluate((x) => window.wb(x), c);
  const ready = () => page.waitForFunction(() => window.wbState, null, { timeout: 30000 });
  let t = Date.now(); await page.goto(url); await ready(); out.bootMs = Date.now() - t;
  await page.waitForTimeout(1500);
  await page.keyboard.press("Enter", { delay: 60 }); // Begin has focus
  await page.waitForTimeout(800); out.create = (await st()).state === 2;
  await page.mouse.click(867, 656); await page.waitForTimeout(6500);
  const a = await st(); out.playing = a.state === 3;
  await page.keyboard.down("w"); await page.waitForTimeout(1500); await page.keyboard.up("w"); await page.waitForTimeout(400);
  const b = await st(); out.walked = +Math.hypot(b.x - a.x, b.z - a.z).toFixed(1);
  await cmd("stage meet_oriel"); await page.waitForTimeout(400); await cmd("near oriel"); await page.waitForTimeout(400);
  await page.keyboard.press("e"); await page.waitForTimeout(1800); out.talk = (await st()).state === 4;
  await page.screenshot({ path: "test-results/web_talk.png" });
  for (let i = 0; i < 4; i++) { await page.keyboard.press("1"); await page.waitForTimeout(500); }
  const c = await st(); out.stageAfterTalk = c.stage;
  await cmd("go -20 48 1.4"); await page.waitForTimeout(500);
  const fps = []; await page.keyboard.down("w"); await page.keyboard.down("Shift");
  for (let i = 0; i < 8; i++) { await page.waitForTimeout(700); fps.push((await st()).fps); }
  await page.keyboard.up("w"); await page.keyboard.up("Shift"); out.fps = fps;
  out.heapMB = await page.evaluate(() => Math.round(performance.memory.usedJSHeapSize / 1048576));
  out.sw = await page.evaluate(async () => { await navigator.serviceWorker.ready; return true; });
  await page.reload(); await ready(); await page.waitForTimeout(800);
  await page.screenshot({ path: "test-results/web_title.png" });
  await page.keyboard.press("Enter", { delay: 60 }); // Continue has focus
  await page.waitForTimeout(2500);
  const d = await st(); out.reload = [d.state, d.stage];
  await page.context().setOffline(true); await page.reload(); await ready(); out.offlineBoots = true; await page.context().setOffline(false);
  out.errors = [...new Set(errors)]; await hidden.close(); return out;
}
