// Synthesises every sound in the game from scratch. No samples, no third-party audio.
// Usage: node scripts/bake_audio.mjs
import { writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const OUT = join(dirname(fileURLToPath(import.meta.url)), "../game/assets/audio");
mkdirSync(OUT, { recursive: true });
const SR = 22050, T = Math.PI * 2;
let seed = 1;
const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const noise = () => rnd() * 2 - 1;
const lp = (f) => { let y = 0; const a = 1 - Math.exp(-T * f / SR); return (x) => (y += a * (x - y)); };
const lpv = () => { let y = 0; return (x, f) => (y += (1 - Math.exp(-T * f / SR)) * (x - y)); };
const reson = (f, q) => { let a = 0, b = 0; return (x, ff = f) => { const w = 2 * Math.sin(Math.PI * ff / SR); a += w * b; const h = x - a - b / q; b += w * h; return b; }; };
const env = (t, a, d) => (t < a ? t / a : Math.exp(-(t - a) / d));
function save(name, sec, fn, { peak = 0.8, loop = 0 } = {}) {
  seed = [...name].reduce((h, c) => (h * 31 + c.charCodeAt(0)) >>> 0, 7);
  const n = Math.floor(sec * SR), x = Math.floor(loop * SR), g = fn();
  const raw = new Float32Array(n + x);
  for (let i = 0; i < n + x; i++) raw[i] = g(i / SR, i);
  const s = raw.slice(0, n);
  for (let i = 0; i < x; i++) { const k = i / x; s[i] = raw[i] * Math.sqrt(k) + raw[n + i] * Math.sqrt(1 - k); } // seamless loop
  let m = 0; for (const v of s) m = Math.max(m, Math.abs(v));
  if (!loop) for (let i = 0; i < 200 && i < n; i++) s[n - 1 - i] *= i / 200;
  const b = Buffer.alloc(44 + n * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.round((s[i] / (m || 1)) * peak * 32767), 44 + i * 2);
  writeFileSync(join(OUT, name + ".wav"), b);
}
// --- places
save("wind", 12, () => { const f = lpv(), r = reson(420, 1.4); return (t) => { const g = .5 + .3 * Math.sin(T * t / 12) + .2 * Math.sin(T * t / 4 + 1); return f(noise(), 260 + 420 * g) * g + r(noise(), 380 + 160 * g) * .06 * g; }; }, { peak: .5, loop: 1.5 });
save("river", 7, () => { const a = lp(900), b = lp(2600), rs = [0,1,2,3,4].map((i) => ({ r: reson(500 + i * 210, 14), p: i * 1.7 })); return (t) => { let v = a(noise()) * .6 + (b(noise())) * .16; for (const q of rs) v += q.r(noise() * (rnd() < .004 ? 9 : .02)) * .25; return v; }; }, { peak: .5, loop: 1 });
save("falls", 6, () => { const a = lp(500), b = lp(3800); return () => a(noise()) * 1.2 + b(noise()) * .35; }, { peak: .6, loop: 1 });
save("rain", 6, () => { const a = lp(5200), b = lp(1200); let d = 0; return () => { if (rnd() < .012) d = rnd(); d *= .985; const n = noise(); return (a(n) - b(n)) * .5 + noise() * d * .5; }; }, { peak: .42, loop: 1 });
save("crickets", 8, () => (t) => { let v = 0; for (const [f, r, o, g] of [[4100, 2, 0, 1], [4620, 1.5, .4, .6], [3700, 2.5, .7, .4]]) { const p = (t * r + o) % 1; const c = p < .42 ? Math.sin(Math.PI * p / .42) * Math.max(0, Math.sin(T * 30 * t)) : 0; v += Math.sin(T * f * t) * c * g; } return v; }, { peak: .26, loop: .5 });
// --- birds and beasts
const chirp = (parts) => () => (t) => { let v = 0; for (const [s, d, f0, f1, tr] of parts) { const u = (t - s) / d; if (u > 0 && u < 1) { const f = f0 + (f1 - f0) * u + (tr ? Math.sin(T * tr * t) * 160 : 0); v += Math.sin(T * f * (t - s)) * Math.sin(Math.PI * u); } } return v; };
save("bird1", .7, chirp([[0, .09, 3100, 3900], [.14, .09, 3000, 4000], [.30, .30, 3700, 2700, 24]]), { peak: .4 });
save("bird2", 1.0, chirp([[0, .22, 2200, 2500], [.3, .22, 2550, 2250], [.62, .32, 1900, 2050, 9]]), { peak: .36 });
save("bird3", .9, chirp([[0, .05, 4200, 3600], [.08, .05, 4200, 3600], [.16, .05, 4200, 3600], [.24, .05, 4200, 3600], [.40, .35, 2900, 3500, 30]]), { peak: .32 });
save("owl", 2.2, () => { let ph = 0; return (t) => { let e = 0; for (const [s, d] of [[0, .28], [.45, .16], [.68, .16], [1.0, .8]]) { const u = (t - s) / d; if (u > 0 && u < 1) e = Math.sin(Math.PI * u); } ph += T * (330 + 18 * e) / SR; return (Math.sin(ph) + .18 * Math.sin(2 * ph)) * e; }; }, { peak: .4 });
save("squeak", .22, () => { let p = 0; return (t) => { p += T * (3200 + 1900 * Math.sin(t * 30)) / SR; return Math.sin(p) * env(t, .01, .06); }; }, { peak: .35 });
function voice(name, sec, pitch, form, breath, peak) { save(name, sec, () => { let p = 0; const r = [reson(800, 5), reson(1500, 7), reson(2900, 8)], l = lp(4200); return (t) => { const u = t / sec; p += pitch(u, t) / SR; const saw = 2 * (p % 1) - 1; const [a, b] = form(u); const e = Math.sin(Math.PI * Math.min(1, u * 1.02)) ** .6; const s = saw * .7 + noise() * breath; return l(r[0](s, a) + r[1](s, b) * .7 + r[2](s) * .22) * e; }; }, { peak }); }
voice("meow", .62, (u) => 520 + 190 * Math.sin(Math.PI * u) - 90 * u, (u) => [520 + 520 * Math.sin(Math.PI * u), 1900 - 700 * u], .05, .45);
voice("mew_small", .36, (u) => 860 + 260 * Math.sin(Math.PI * u), (u) => [800 + 420 * Math.sin(Math.PI * u), 2300 - 500 * u], .05, .36);
voice("mrrp", .34, (u, t) => 420 + 260 * u + 26 * Math.sin(T * 26 * t), () => [620, 1500], .05, .4);
voice("low_meow", .7, (u) => 340 + 90 * Math.sin(Math.PI * u) - 60 * u, (u) => [460 + 300 * Math.sin(Math.PI * u), 1300 - 300 * u], .07, .45);
voice("hurt", .34, (u) => 760 - 320 * u, () => [1000, 1900], .25, .5);
voice("yelp", .3, (u) => 900 - 500 * u, () => [900, 1700], .15, .5);
voice("growl", 1.3, (u, t) => 78 + 10 * Math.sin(T * 5 * t), () => [420, 900], .5, .6);
save("purr", 2.4, () => { const l = lp(320); return (t) => { const b = .55 + .45 * Math.sin(T * t / 2.4 * 2); return l(noise() * Math.max(0, Math.sin(T * 25 * t)) ** 3) * b; }; }, { peak: .5, loop: .2 });
// --- actions
save("step", .11, () => { const l = lp(900); return (t) => l(noise()) * env(t, .008, .025); }, { peak: .5 });
save("jump", .22, () => { const l = lpv(); return (t) => l(noise(), 500 + 3600 * t) * env(t, .03, .06); }, { peak: .4 });
save("land", .24, () => { const l = lp(420); return (t) => (l(noise()) * 1.4 + Math.sin(T * (95 - 120 * t) * t) * .6) * env(t, .004, .05); }, { peak: .55 });
save("whoosh", .32, () => { const r = reson(900, 1.6); return (t) => r(noise(), 500 + 1900 * Math.sin(Math.PI * t / .32)) * Math.sin(Math.PI * Math.min(1, t / .32)); }, { peak: .5 });
save("catch", .3, () => { const l = lp(1500); return (t) => l(noise()) * env(t, .003, .03) + Math.sin(T * 160 * t) * env(t, .004, .07) * .7; }, { peak: .6 });
save("eat", .9, () => { const l = lp(1900); return (t) => l(noise()) * Math.max(0, Math.sin(T * 5.2 * t)) ** 6 * (.6 + .4 * rnd()); }, { peak: .45 });
save("drink", 1.2, () => { let p = 0; return (t) => { const u = (t * 4.2) % 1; p += T * (520 + 900 * u) / SR; return Math.sin(p) * Math.exp(-u * 9) * (u < .5 ? 1 : 0) + noise() * .05 * Math.exp(-u * 12); }; }, { peak: .35 });
save("splash", .8, () => { const l = lpv(); return (t) => l(noise(), 3600 * Math.exp(-t * 4) + 300) * env(t, .01, .2); }, { peak: .55 });
save("pick", .25, () => { const l = lp(3200); return (t) => l(noise()) * env(t, .01, .03) * .6 + Math.sin(T * 660 * t) * env(t, .02, .05) * .4; }, { peak: .4 });
save("scent", 1.5, () => { const r = reson(700, 9); return (t) => r(noise(), 500 + 900 * t) * Math.sin(Math.PI * t / 1.5) + Math.sin(T * 880 * t) * .05 * env(t, .3, .4); }, { peak: .34 });
save("tick", .06, () => (t) => (Math.sin(T * 900 * t) + Math.sin(T * 1420 * t) * .4) * env(t, .002, .012), { peak: .3 });
const bell = (fs, d) => () => (t) => fs.reduce((v, [f, g, k]) => v + Math.sin(T * f * t) * g * Math.exp(-t / (d * k)), 0) * Math.min(1, t / .004);
save("chime", 3.2, bell([[523, 1, 1], [784, .6, .8], [1318, .4, .5], [2093, .15, .3], [525.5, .6, 1]], 1.0), { peak: .45 });
save("good", 1.1, () => (t) => [[0, 587], [.09, 740], [.18, 880]].reduce((v, [s, f]) => t > s ? v + Math.sin(T * f * (t - s)) * env(t - s, .006, .22) : v, 0), { peak: .32 });
// --- instruments, all tuned to C4
save("harp", 2.6, () => { const n = Math.round(SR / 261.626), d = new Float32Array(n).map(() => noise()); let s = 0; for (let k = 0; k < 2; k++) for (let i = 0; i < n; i++) d[i] = (d[i] + d[(i + 1) % n]) / 2; let i = 0; return () => { const v = d[i]; const nx = d[(i + 1) % n]; d[i] = (v * .52 + nx * .48) * .9975; i = (i + 1) % n; s += .5 * (v - s); return s; }; }, { peak: .7 });
save("pad", 6, () => { const l = lp(1100); return (t) => { let v = 0; for (const [m, g] of [[1, 1], [1.003, .8], [.997, .8], [2, .35], [3.001, .12]]) v += Math.sin(T * 261.626 * m * t) * g; return l(v) * Math.min(1, t / 1.8) * Math.min(1, (6 - t) / 2.4); }; }, { peak: .45 });
save("flute", 2.2, () => { const r = reson(262, 6); let p = 0; return (t) => { p += T * 261.626 * (1 + .006 * Math.sin(T * 5 * t) * Math.min(1, t)) / SR; const e = Math.min(1, t / .12) * Math.min(1, (2.2 - t) / .8); return (Math.sin(p) + .22 * Math.sin(2 * p) + .08 * Math.sin(3 * p) + r(noise()) * .05) * e; }; }, { peak: .42 });
console.log("Audio baked to", OUT);
