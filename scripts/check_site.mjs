// Confirms a deployed copy is complete and identical to build/web. Usage: node scripts/check_site.mjs https://example.com/ [build folder, default build/web]
import { readdirSync, readFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
const base = process.argv[2]?.replace(/\/?$/, "/"), dir = process.argv[3] ?? join(dirname(fileURLToPath(import.meta.url)), "../build/web");
if (!base) { console.error("Give the site address."); process.exit(2); }
const sum = (b) => createHash("sha256").update(b).digest("hex");
const files = readdirSync(dir).filter((f) => f !== "_headers" && !f.startsWith("."));
const results = [];
for (const f of files) {
  const r = await fetch(new URL(f === "index.html" ? "./" : f, base)), body = Buffer.from(await r.arrayBuffer());
  results.push([f, r.status === 200 && sum(body) === sum(readFileSync(join(dir, f))), r.status]);
}
for (const [f, ok, status] of results) console.log(ok ? "ok  " : "BAD ", f, status);
const bad = results.filter((r) => !r[1]).length, insecure = !base.startsWith("https:") && !/localhost|127\.0\.0\.1/.test(base);
if (insecure) console.log("BAD  not https: offline play and install will not work");
console.log(bad ? `${bad} of ${files.length} files are missing or different` : `All ${files.length} files match this build`);
process.exit(bad || insecure ? 1 : 0);
