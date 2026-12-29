// Turns Godot's raw export into the deployable site: compresses the engine, adds shell files, stamps the service worker.
import { readFileSync, writeFileSync, rmSync, copyFileSync, readdirSync, statSync } from "node:fs";
import { gzipSync } from "node:zlib";
import { createHash } from "node:crypto";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
const out = process.argv[2], game = join(dirname(fileURLToPath(import.meta.url)), "../game");
writeFileSync(join(out, "engine.bin"), gzipSync(readFileSync(join(out, "index.wasm")), { level: 9 }));
rmSync(join(out, "index.wasm"));
for (const f of ["shell.css", "boot.js", "manifest.webmanifest", "_headers"]) copyFileSync(join(game, "web", f), join(out, f));
for (const s of [180, 192, 512]) copyFileSync(join(game, "icons", `icon_${s}.png`), join(out, `icon_${s}.png`));
for (const f of readdirSync(out)) if (f.endsWith(".import") || f === "index.png" || f === "index.icon.png" || f === "index.apple-touch-icon.png") rmSync(join(out, f));
const files = readdirSync(out).filter((f) => !["_headers", "sw.js"].includes(f)).sort();
const h = createHash("sha256");
for (const f of files) h.update(f).update(readFileSync(join(out, f)));
const version = h.digest("hex").slice(0, 12);
const list = ["./", ...files.filter((f) => f !== "index.html")];
writeFileSync(join(out, "sw.js"), readFileSync(join(game, "web/sw.js"), "utf8").replace("__VERSION__", version).replace("__FILES__", JSON.stringify(list)));
let total = 0;
for (const f of readdirSync(out)) { const s = statSync(join(out, f)).size; total += s; if (s > 25 * 1024 * 1024) { console.error(`${f} is over Cloudflare Pages' 25 MiB limit`); process.exit(1); } }
console.log(`Web build ${version}: ${files.length + 2} files, ${(total / 1048576).toFixed(1)} MiB`);
