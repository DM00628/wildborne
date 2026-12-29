// Starts the engine, explains problems in plain words, and manages offline updates.
(() => {
  "use strict";
  const $ = (id) => document.getElementById(id);
  const load = $("load"), msg = $("msg"), bar = $("bar").firstElementChild;

  function fail(text, err) {
    if (err) console.error(err);
    load.classList.remove("gone"); load.hidden = false;
    document.body.classList.add("failed");
    msg.textContent = "The forest could not wake";
    $("note").textContent = text;
  }

  // Say exactly what is missing instead of showing a blank canvas.
  const gl = document.createElement("canvas").getContext("webgl2");
  if (!gl) return fail("This browser or device has WebGL 2 turned off or missing.\nTry an up-to-date Chrome, Edge, Firefox or Safari, and check that hardware acceleration is on.");
  gl.getExtension("WEBGL_lose_context")?.loseContext();
  if (typeof WebAssembly !== "object" || typeof DecompressionStream !== "function")
    return fail("This browser is too old to run Wildborne.\nIt needs Chrome or Edge 80, Firefox 113, Safari 16.4, or newer.");
  if (!window.isSecureContext) return fail("Wildborne has to be opened over https.");

  // The engine is stored gzipped under a neutral name: it stays below hosts' 25 MiB file limit
  // and downloads about a quarter of the size even where the host does not compress wasm.
  const realFetch = window.fetch.bind(window);
  window.fetch = async (input, init) => {
    const url = new URL(typeof input === "string" ? input : input.url, location.href);
    if (!url.pathname.endsWith("/index.wasm")) return realFetch(input, init);
    const r = await realFetch(new URL("engine.bin", location.href), init);
    if (!r.ok || !r.body) return r;
    return new Response(r.body.pipeThrough(new DecompressionStream("gzip")), { headers: { "Content-Type": "application/wasm" } });
  };

  const canvas = $("canvas");
  canvas.addEventListener("contextmenu", (e) => e.preventDefault());
  canvas.addEventListener("webglcontextlost", () => fail("The graphics connection was lost, usually because the device ran low on memory.\nReload to return to your last save."));
  // Called by the game once the world is built and the title is on screen.
  window.wildborneReady = () => { load.classList.add("gone"); setTimeout(() => (load.hidden = true), 900); canvas.focus(); };

  const config = JSON.parse($("config").textContent);
  const engine = new Engine(config);
  engine.startGame({
    onProgress: (now, total) => { if (total > 0) bar.style.width = Math.min(100, (now / total) * 100) + "%"; },
  }).then(() => { msg.textContent = "Growing old trees"; bar.style.width = "100%"; })
    .catch((e) => fail(navigator.onLine === false
      ? "You are offline and the game has not been fully stored on this device yet.\nConnect once, let it load, and it will work offline after that."
      : "Something went wrong while loading.\nReload the page; if it happens again, try closing other tabs to free memory.\n\n" + (e && e.message ? e.message : e), e));

  if ("serviceWorker" in navigator) {
    let reloading = false;
    const hadController = !!navigator.serviceWorker.controller;
    navigator.serviceWorker.addEventListener("controllerchange", () => { if (hadController && !reloading) { reloading = true; location.reload(); } });
    navigator.serviceWorker.register("sw.js").then((reg) => {
      const offer = (w) => {
        if (!w || !navigator.serviceWorker.controller) return;
        $("update").hidden = false;
        $("reload").onclick = () => w.postMessage("activate");
        $("later").onclick = () => ($("update").hidden = true);
      };
      offer(reg.waiting);
      reg.addEventListener("updatefound", () => { const w = reg.installing; w && w.addEventListener("statechange", () => w.state === "installed" && offer(w)); });
    }).catch((e) => console.warn("Offline play is unavailable here:", e.message));
  }
})();
