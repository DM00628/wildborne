// Local preview that applies the same headers as production. Usage: node scripts/serve.mjs [port] [dir]
import { createServer } from "node:http";
import { readFileSync, existsSync, statSync } from "node:fs";
import { join, extname, normalize, dirname, sep } from "node:path";
import { fileURLToPath } from "node:url";
const port = +(process.argv[2] || 8060), dir = join(dirname(fileURLToPath(import.meta.url)), "..", process.argv[3] || "build/web");
const types = { ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".css": "text/css", ".png": "image/png", ".webmanifest": "application/manifest+json" };
createServer((q, r) => {
  const p = normalize(decodeURIComponent(new URL(q.url, "http://x").pathname)), f = join(dir, p === sep ? "index.html" : p);
  if (!f.startsWith(dir) || !existsSync(f) || !statSync(f).isFile()) return r.writeHead(404).end("Not found");
  const hdr = Object.fromEntries(readFileSync(join(dir, "_headers"), "utf8").split("\n").slice(1).filter((l) => l.includes(":")).map((l) => { const i = l.indexOf(":"); return [l.slice(0, i).trim(), l.slice(i + 1).trim()]; }));
  r.writeHead(200, { ...hdr, "Content-Type": types[extname(f)] || "application/octet-stream" }).end(readFileSync(f));
}).listen(port, "127.0.0.1", () => console.log(`Wildborne at http://localhost:${port}`));
