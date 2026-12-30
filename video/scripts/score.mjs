// Writes assets/score.wav: the whole soundtrack, synthesised, locked to the picture (120 BPM, one beat = 0.5 s).
// Run: npm run score
import { writeFileSync } from "node:fs";
const SR = 44100, LEN = 35, N = SR * LEN, dry = new Float32Array(N), wet = new Float32Array(N);
let seed = 12345; const rnd = () => ((seed = (seed * 16807) % 2147483647) / 1073741823.5) - 1;
const hz = (m) => 440 * 2 ** ((m - 69) / 12), T = 2 * Math.PI;
const add = (t, dur, f, send = 0.2) => { const a = Math.round(t * SR), n = Math.min(Math.round(dur * SR), N - a); for (let i = Math.max(0, -a); i < n; i++) { const v = f(i / SR, i); dry[a + i] += v; wet[a + i] += v * send; } };
const marimba = (t, m, g = 0.2, send = 0.3) => { const f = hz(m); add(t, 0.9, (x) => g * Math.min(1, x * 700) * (Math.sin(T * f * x) * Math.exp(-x * 6) + 0.35 * Math.sin(T * f * 3.93 * x) * Math.exp(-x * 22)), send); };
const bass = (t, m, d = 0.22, g = 0.26) => { const f = hz(m); add(t, d + 0.06, (x) => g * Math.min(1, x * 300) * (x > d ? Math.max(0, 1 - (x - d) / 0.06) : 1) * Math.exp(-x * 2) * (Math.sin(T * f * x) + 0.35 * Math.sin(T * 2 * f * x) + 0.12 * Math.sin(T * 3 * f * x)), 0.02); };
const keys = (t, ms, d, g = 0.05) => ms.forEach((m) => { const f = hz(m); add(t, d + 0.4, (x) => g * Math.min(1, x * 80) * (x > d ? Math.max(0, 1 - (x - d) / 0.4) : 1) * Math.exp(-x * 1.1) * Math.sin(T * f * x + 0.9 * Math.exp(-x * 5) * Math.sin(T * f * 2 * x)), 0.35); });
const kick = (t, g = 0.55) => { let p = 0; add(t, 0.3, (x) => { p += (45 + 130 * Math.exp(-x * 38)) / SR; return g * Math.sin(T * p) * Math.exp(-x * 13); }, 0.03); };
const clap = (t, g = 0.2) => { let l = 0; add(t, 0.22, (x) => { const w = rnd(); l += (w - l) * 0.35; const e = x < 0.024 ? 1 - ((x * 1000) % 10) / 14 : Math.exp(-(x - 0.024) * 26); return g * (w - l) * e; }, 0.25); };
const hat = (t, g = 0.07, d = 60) => { let l = 0; add(t, 0.12, (x) => { const w = rnd(); const h = w - l; l = w; return g * h * Math.exp(-x * d); }, 0.05); };
const thump = (t, g = 0.4) => { let p = 0, l = 0; add(t, 0.25, (x) => { p += (70 + 90 * Math.exp(-x * 50)) / SR; l += (rnd() - l) * 0.08; return g * (Math.sin(T * p) * Math.exp(-x * 20) + 1.4 * l * Math.exp(-x * 24)); }, 0.15); };
const boom = (t, g = 0.8) => { let p = 0, l = 0; add(t, 2.2, (x) => { p += (32 + 70 * Math.exp(-x * 9)) / SR; l += (rnd() - l) * 0.12; return g * (Math.sin(T * p) * Math.exp(-x * 2.4) + 0.9 * l * Math.exp(-x * 5)); }, 0.35); };
const riser = (t, d, g = 0.2) => { let l = 0, p = 0; add(t, d, (x) => { const k = x / d; l += (rnd() - l) * (0.03 + 0.5 * k * k); p += (110 * 2 ** (2 * k)) / SR; return g * k * k * (l * 1.5 + 0.25 * Math.sin(T * p)); }, 0.2); };
const whoosh = (t, d = 0.35, g = 0.22) => { let l = 0; add(t, d, (x) => { const k = Math.sin((Math.PI * x) / d); l += (rnd() - l) * (0.05 + 0.3 * k); return g * k * k * l * 2; }, 0.15); };
const pop = (t, m = 72, g = 0.24) => { let p = 0; add(t, 0.1, (x) => { p += (hz(m) * (1 + 1.2 * x * 10)) / SR; return g * Math.sin(T * p) * Math.exp(-x * 45) * Math.min(1, x * 900); }, 0.2); };
const square = (t, m, d = 0.1, g = 0.07) => { const f = hz(m); add(t, d, (x) => g * (((f * x) % 1) < 0.25 ? 1 : -0.33) * Math.exp(-x * 5) * Math.min(1, (d - x) * 200), 0.12); };
const boing = (t, m, g = 0.24) => { let p = 0; add(t, 0.5, (x) => { p += (hz(m) * (1 + 0.45 * Math.sin(T * 7 * x) * Math.exp(-x * 5))) / SR; return g * Math.sin(T * p) * Math.exp(-x * 6) * Math.min(1, x * 300); }, 0.2); };
const tock = (t, g = 0.18) => { let p = 0; add(t, 0.06, (x) => { p += 1300 / SR; return g * (Math.sin(T * p) + 0.5 * rnd()) * Math.exp(-x * 120); }, 0.5); };
const bell = (t, m, g = 0.1) => { const f = hz(m); add(t, 2.5, (x) => g * Math.exp(-x * 2.2) * (Math.sin(T * f * x) + 0.4 * Math.sin(T * f * 2.76 * x) * Math.exp(-x * 4)), 0.5); };

// 0-8 MESS. A few innocent notes, then too many.
[[0.5, 72], [2, 74], [2.5, 76], [2.75, 77], [3, 79], [3.25, 81], [3.375, 83], [3.5, 84], [3.625, 86]].forEach(([t, m]) => { marimba(t, m, 0.26); pop(t, m, 0.12); });
[1, 1.5].forEach((t) => marimba(t, 60, 0.12));
for (let i = 0; i < 24; i++) { const t = 3.5 + i * 0.125, r = Math.floor(i / 4); marimba(t, [57, 60, 64, 69][i % 4] + r, 0.13 + i * 0.004); hat(t, 0.03 + i * 0.003); if (i >= 12) marimba(t + 0.0625, [69, 72, 76, 81][i % 4] + r, 0.1); }
[3.5, 4, 4.5, 5, 5.25, 5.5, 5.75, 6, 6.125, 6.25, 6.375].forEach((t) => kick(t, 0.5));
[4, 4.5, 5, 5.5].forEach((t, i) => { thump(t, 0.5 + i * 0.06); bass(t, 33 + i, 0.4, 0.3); whoosh(t - 0.2, 0.22, 0.2); });
for (let i = 0; i < 60; i++) thump(3.6 + 2.85 * (i / 60) ** 0.6, 0.05 + 0.0016 * i);
riser(3.5, 3, 0.36); boom(6.5, 0.75);
add(6.5, 1.5, (x) => 0.05 * Math.sin(T * 55 * x) * Math.min(1, (1.5 - x) * 6) * (1 + 0.3 * Math.sin(T * 5 * x)), 0.3);
[7, 7.25, 7.5, 7.75].forEach((t, i) => tock(t, i % 2 ? 0.1 : 0.17));

// 8-14.5 BEDROOM. Lamp, then something cosy and a bit lazy.
[8.25, 8.31, 8.48].forEach((t, i) => tock(t, [0.2, 0.12, 0.3][i]));
[[8.5, [53, 60, 64, 69], 41], [10.5, [50, 57, 60, 65], 38], [12.5, [55, 58, 62, 65], 43]].forEach(([t, ch, b]) => {
  keys(t, ch, 1.7, 0.06); bass(t, b, 0.6, 0.26); bass(t + 1.25, b + 7, 0.3, 0.2);
  [0, 1.0].forEach((o) => { if (t + o < 14.2) kick(t + o, 0.32); }); [0.5, 1.5].forEach((o) => { if (t + o < 14.2) clap(t + o, 0.08); });
  for (let i = 0; i < 8; i++) if (t + i * 0.25 < 14.2) hat(t + i * 0.25 + (i % 2) * 0.05, i % 2 ? 0.035 : 0.02);
});
[[9.0, 72], [9.3, 69], [9.55, 65], [10.05, 67]].forEach(([t, m]) => marimba(t, m, 0.14, 0.5));
[10.5, 11, 11.25, 11.5, 11.75, 12, 12.25, 12.5].forEach((t, i) => { whoosh(t - 0.42, 0.42, 0.26); thump(t, 0.42); marimba(t, [65, 67, 69, 72, 74, 76, 77, 81][i], 0.2); });
[[13.02, 60], [13.27, 57], [13.52, 60], [13.77, 57]].forEach(([t, m]) => boing(t, m, 0.09));
[13, 13.5].forEach((t) => marimba(t, 72, 0.15)); 
tock(14.32, 0.32);

// 14.5-16: hold your breath. 16: the chair lands.
add(14.5, 1.5, (x) => 0.07 * Math.sin(T * 43.65 * x) * Math.min(1, x * 4), 0.3);
riser(14.6, 1.38, 0.34); whoosh(15.7, 0.3, 0.35); boom(16, 0.95); bell(16, 77, 0.1); bell(16, 84, 0.07);

// 16-31: the groove. F | Dm | Bb | C, two seconds each.
const prog = [[41, [65, 69, 72]], [38, [62, 65, 69]], [34, [62, 65, 70]], [36, [64, 67, 72]]];
const hook = [[0, 12], [0.375, 7], [0.75, 9], [1, 12], [1.25, 14], [1.5, 12], [1.75, 9]];
for (let b = 0; b < 7.5; b++) {
  const t = 16 + b * 2, [root, ch] = prog[b % 4], end = Math.min(2, 31 - t);
  for (let q = 0; q < 4; q++) { const s = t + q * 0.5; if (s >= 31) break; kick(s, 0.5); if (q % 2) clap(s, 0.2); hat(s + 0.25, 0.09, 30); hat(s + 0.125, 0.035); hat(s + 0.375, 0.035); bass(s + 0.25, root + 12, 0.16, 0.2); bass(s, root, 0.18, 0.26); ch.forEach((m) => keys(s + 0.25, [m], 0.1, 0.035)); }
  if (b < 5) hook.forEach(([o, n], i) => { if (o < end) marimba(t + o, 60 + n + (ch[0] === 62 && i === 1 ? -2 : 0) + (b % 4 === 3 ? -5 : 0), 0.17); });
}
// files diving into the chair, then the last one
for (let i = 0; i < 44; i++) pop(17.7 + 1.85 * (i / 44) ** 0.75, [65, 67, 69, 72, 74, 77, 79, 81][i % 8] + (i > 26 ? 12 : 0), 0.07);
riser(17.0, 2.55, 0.12); thump(17.75, 0.35); thump(18.5, 0.4); thump(19.25, 0.45); thump(19.6, 0.5); bell(19.6, 81, 0.09);
// clicks, ticks, clothes flying off
[21, 22.25, 23.5].forEach((t) => tock(t, 0.3)); whoosh(21.02, 0.35, 0.22);
[23.56, 23.65, 23.74, 23.83].forEach((t, i) => pop(t, 77 + i * 2, 0.16)); whoosh(23.98, 0.7, 0.42); boing(24, 65, 0.18); [84, 89, 93].forEach((m, i) => bell(24.25 + i * 0.07, m, 0.06));
whoosh(25.45, 0.6, 0.32);
// skins: wood knocks, pixel beeps, clay wobbles, slot machine rattles
[26.05, 26.1, 26.15, 26.2].forEach((t, i) => { thump(t, 0.35); marimba(t, 53 + i * 2, 0.24, 0.1); }); thump(26.5, 0.6); marimba(26.5, 65, 0.3);
for (let i = 0; i < 8; i++) square(27 + i * 0.0625, [77, 81, 84, 89, 84, 89, 93, 96][i]); [[27.5, 89], [27.625, 93], [27.75, 96]].forEach(([t, m]) => square(t, m, 0.12, 0.09));
whoosh(27.76, 0.3, 0.3); boing(28, 53, 0.3); boing(28.5, 60, 0.32); boing(28.66, 65, 0.16);
for (let i = 0; i < 26; i++) { const t = 28.98 + i * 0.04; if (t < 30) pop(t, 84 + (i % 3) * 4, 0.07); }
[[29.5, 77], [29.75, 81], [30, 84]].forEach(([t, m]) => { thump(t, 0.5); bell(t, m, 0.13); square(t, m, 0.12, 0.05); });
[30.25, 30.5].forEach((t, i) => marimba(t, [84, 89][i], 0.24)); whoosh(30.7, 0.3, 0.32);

// 31-35: home.
kick(31, 0.6); boom(31, 0.35); keys(31, [53, 60, 65, 69, 72, 76], 2.4, 0.055); bass(31, 29, 1.2, 0.3);
[77, 81, 84, 88].forEach((m, i) => bell(31 + i * 0.09, m, 0.07));
for (let i = 0; i < 5; i++) { thump(32.36 + i * 0.03, 0.12); marimba(32.75 + i * 0.06, [72, 74, 77, 81, 84][i], 0.22, 0.5); }
[89, 96].forEach((m, i) => bell(33.15 + i * 0.12, m, 0.05));

// small room reverb, soft clip, fade, normalise
const combs = [1557, 1617, 1491, 1422, 1277, 1356], L = new Float32Array(N), R = new Float32Array(N);
[[L, 0], [R, 23]].forEach(([o, off]) => {
  combs.forEach((d0) => { const d = d0 + off, b = new Float32Array(d); let f = 0; for (let i = 0; i < N; i++) { const j = i % d, y = b[j]; f = y * 0.75 + f * 0.25; b[j] = wet[i] + f * 0.8; o[i] += y / 6; } });
  [225, 556].forEach((d) => { const b = new Float32Array(d + off); for (let i = 0; i < N; i++) { const j = i % b.length, y = b[j], x = o[i]; b[j] = x + y * 0.5; o[i] = y - x * 0.5; } });
});
let peak = 0; for (let i = 0; i < N; i++) { const f = Math.min(1, (LEN - i / SR) / 0.8); for (const o of [L, R]) { o[i] = Math.tanh((dry[i] + o[i] * 0.9) * 1.15) * f; peak = Math.max(peak, Math.abs(o[i])); } }
const buf = Buffer.alloc(44 + N * 4); buf.write("RIFF", 0); buf.writeUInt32LE(36 + N * 4, 4); buf.write("WAVEfmt ", 8); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(2, 22); buf.writeUInt32LE(SR, 24); buf.writeUInt32LE(SR * 4, 28); buf.writeUInt16LE(4, 32); buf.writeUInt16LE(16, 34); buf.write("data", 36); buf.writeUInt32LE(N * 4, 40);
for (let i = 0; i < N; i++) { buf.writeInt16LE(Math.round((L[i] / peak) * 0.89 * 32767), 44 + i * 4); buf.writeInt16LE(Math.round((R[i] / peak) * 0.89 * 32767), 46 + i * 4); }
writeFileSync(new URL("../assets/score.wav", import.meta.url), buf); console.log("peak before normalising", peak.toFixed(2));
