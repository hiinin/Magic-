// Um desenho por habilidade. O nome é o id dela no jogo. Medidas: 0 a 96 (o ícone na tela).
import { Tela, FIRE, TRUE_FIRE, PLASMA, ARCANE, TAU, rng } from "./tinta.mjs";

const YELLOW = [1.9, 1.05, 0.1], VIOLET = [0.42, 0.12, 1.15], EMBER = [1.9, 0.7, 0.1], SNOW = [1.1, 1.6, 2.0], TEAL = [0.15, 1.25, 1.05], CYAN = [0.2, 0.75, 1.5];
const fire_bg = (T, o) => T.ground([0.32, 0.03, 0.02], [0.24, 0.03, 0.12], o), ice_bg = (T, o) => T.ground([0.02, 0.09, 0.34], [0.05, 0.03, 0.22], o), volt_bg = (T, o) => T.ground([0.13, 0.04, 0.38], [0.04, 0.03, 0.2], o);
const true_bg = (T, o) => T.ground([0.03, 0.06, 0.3], [0.26, 0.05, 0.02], o), storm_bg = (T, o) => T.ground([0.01, 0.13, 0.2], [0.05, 0.04, 0.24], o), plasma_bg = (T, o) => T.ground([0.27, 0.02, 0.2], [0.12, 0.02, 0.24], o);
const rad = (d) => d * Math.PI / 180;

/** Raios todos de uma vez, para a luz somar certo. */
function volts(T, list, { main = YELLOW, far = VIOLET, k = 1, core } = {}) {
  const m = T.mask(); for (const [pts, w, o] of list) T.bolt(m, pts, w, o); T.spark(m, main, far, k, core);
}
/** Algo em volta de uma elipse no chão, de trás para a frente. half: "back" | "front". */
function around(n, cx, cy, rx, ry, half, fn, off = 0) {
  [...Array(n).keys()].map((i) => off + i * TAU / n).filter((a) => (Math.sin(a) < 0) === (half === "back")).sort((a, b) => Math.sin(a) - Math.sin(b)).forEach((a, i) => fn(cx + Math.cos(a) * rx, cy + Math.sin(a) * ry, a, i));
}
/** Anel de luz deitado no chão. */
function hoop(T, cx, cy, rx, ry, w, col, k = 1) {
  T.each(cx - rx - 14, cy - ry - 14, cx + rx + 14, cy + ry + 14, (x, y, i) => {
    const d = Math.abs(Math.hypot((x - cx) / rx, (y - cy) / ry) - 1) * Math.min(rx, ry), v = k * (Math.exp(-((d / w) ** 2)) * 1.6 + Math.exp(-d / (w * 2)) * 0.35 * Math.max(0, 1 - d / 13)); T.light(i, col[0] * v, col[1] * v, col[2] * v);
  });
}

export const ICONS = {
  // -------------------------------------------------------------- mana
  mana(T) {
    T.ground([0.03, 0.06, 0.34], [0.1, 0.03, 0.26], { cx: 60, cy: 36, k: 1.1, seed: 3 });
    T.glow(58, 38, 48, [0.1, 0.35, 1.1], 0.9);
    T.flame(58, 38, 140, 66, 30, { cor: ARCANE, seed: 4, hot: 0.72, curl: 1.4 }); T.flame(60, 36, 128, 46, 15, { cor: ARCANE, seed: 9, hot: 0.9 }); T.flame(58, 40, 154, 50, 13, { cor: ARCANE, seed: 6, hot: 0.9 });
    T.orb(60, 36, 20, ARCANE, { seed: 2, hot: 1.05 }); T.glow(60, 36, 22, [0.6, 1.2, 1.7], 0.9);
    T.swirl(60, 36, 33, 33, [0.3, 0.8, 1.6], { seed: 2, k: 0.9, twist: 3 }); T.sparks(26, SNOW, { seed: 3, size: [0.4, 1.3] }); T.twinkle(53, 29, 15, SNOW, 1.2); T.twinkle(80, 66, 7, SNOW, 0.9); T.twinkle(22, 20, 6, SNOW, 0.8);
  },

  // -------------------------------------------------------------- fogo
  fogo(T) {
    fire_bg(T, { cx: 60, cy: 38, k: 1.1, seed: 2 }); T.glow(58, 40, 56, [1.1, 0.22, 0.03], 0.9);
    T.flame(58, 40, 141, 76, 50, { seed: 3, hot: 0.66, curl: 1.3 }); T.flame(54, 48, 158, 52, 22, { seed: 7, hot: 0.86 }); T.flame(66, 46, 122, 54, 22, { seed: 11, hot: 0.86 }); T.flame(58, 40, 140, 58, 32, { seed: 5, hot: 1 });
    T.orb(62, 35, 22, FIRE, { seed: 5, hot: 1.02, swirl: 1.6 }); T.glow(64, 32, 26, [1.6, 1.0, 0.3], 0.9);
    T.each(34, 6, 94, 66, (x, y, i) => { const dx = x - 62, dy = y - 35, d = Math.hypot(dx, dy), v = Math.exp(-(((d - 23) / 1.6) ** 2)) * Math.max(0, (dx * 0.75 - dy * 0.66) / d) * 0.9; T.light(i, v * 2, v * 1.1, v * 0.35); }); // o ar que a frente empurra
    for (const [x, y, a, l, w, s] of [[70, 58, 118, 22, 11, 2], [40, 24, 166, 22, 11, 4]]) T.flame(x, y, a, l, w, { seed: s, hot: 0.9 });
    T.sparks(34, EMBER, { seed: 5, dir: () => rad(141), long: 4 });
  },
  fogo_q(T) {
    fire_bg(T, { cx: 48, cy: 56, k: 1.2, seed: 6 }); T.floor(44, [1.2, 0.5, 0.35], { seed: 2, k: 1.1, lava: [1.5, 0.35, 0.03] }); T.glow(48, 60, 52, [1.3, 0.35, 0.05], 0.9, 0.6);
    around(11, 48, 58, 38, 17, "back", (x, y, a, i) => T.flame(x, y + 2, -90 + Math.cos(a) * 24, 33 + (i * 7) % 9, 17, { seed: i + 3, hot: 0.85 }));
    hoop(T, 48, 60, 31, 13, 1.7, [2, 1, 0.25], 0.9); T.figure(48, 66, 40, [1.9, 0.75, 0.12]); hoop(T, 48, 62, 12, 4.5, 1, [2, 1.3, 0.5], 0.7);
    around(11, 48, 60, 40, 20, "front", (x, y, a, i) => T.flame(x, y + 5, -90 + Math.cos(a) * 30, 27 + (i * 5) % 8, 18, { seed: i + 20, hot: 0.95 }));
    T.sparks(34, EMBER, { seed: 8, dir: (x) => rad(-90 + (x - 48) * 0.9), long: 4 });
  },
  fogo_e(T) {
    fire_bg(T, { cx: 48, cy: 70, k: 1.1, seed: 9 }); T.glow(48, 62, 62, [1.2, 0.25, 0.03], 0.8);
    for (const [x, h, w, s] of [[8, 62, 24, 1], [88, 60, 24, 2], [30, 74, 26, 3], [68, 78, 26, 4], [49, 84, 28, 6]]) T.flame(x, 78, -90, h, w, { seed: s, hot: 0.6, curl: 1.2 });
    for (const [x, h, w, s] of [[18, 56, 21, 8], [79, 54, 21, 10], [39, 60, 21, 11], [60, 62, 22, 13]]) T.flame(x, 82, -90, h, w, { seed: s, hot: 0.92 });
    T.floor(80, [1.5, 0.6, 0.35], { seed: 4, k: 1.4, lava: [2.2, 0.7, 0.08] });
    for (const [x, h, w, s] of [[5, 34, 16, 15], [27, 32, 16, 16], [49, 38, 18, 17], [71, 31, 16, 18], [92, 35, 16, 19]]) T.flame(x, 85, -90, h, w, { seed: s, hot: 1.1 });
    T.sparks(40, EMBER, { seed: 12, dir: () => rad(-88), long: 4 });
  },
  fogo_r(T) {
    fire_bg(T, { cx: 40, cy: 56, k: 1.25, seed: 5 }); T.glow(42, 54, 60, [1.3, 0.3, 0.04], 1);
    T.flame(42, 52, -47, 92, 62, { seed: 2, hot: 0.62, curl: 0.8 }); T.flame(48, 40, -62, 64, 26, { seed: 6, hot: 0.9 }); T.flame(56, 54, -34, 62, 26, { seed: 9, hot: 0.9 }); T.flame(44, 50, -47, 74, 40, { seed: 4, hot: 0.96, curl: 0.7 });
    T.rock(38, 55, 23, { seed: 4 }); T.glow(27, 68, 24, [1.7, 0.8, 0.14], 0.8);
    for (const [x, y, r, s] of [[78, 70, 4.6, 2], [14, 24, 3.6, 7], [66, 84, 3, 9]]) { T.flame(x, y, -47, r * 5, r * 2.4, { seed: s, hot: 0.95 }); T.rock(x, y, r, { seed: s }); }
    T.sparks(36, EMBER, { seed: 21, dir: () => rad(-47), long: 6 });
  },

  // -------------------------------------------------------------- raio
  raio(T) {
    volt_bg(T, { cx: 40, cy: 52, k: 1.2, seed: 4 }); T.cloud(48, 50, 60, 56, { shade: [0.01, 0.005, 0.04], lit: [0.16, 0.07, 0.42], seed: 3, alpha: 0.5, size: 26 });
    const N = [[36, 50], [78, 20], [82, 74], [20, 86]]; for (const [x, y] of N) T.glow(x, y, 25, VIOLET, 1.2);
    volts(T, [[[[-4, 22], [16, 30], N[0]], 5, { seed: 3 }], [[N[0], [56, 42], N[1]], 4.6, { seed: 5, taper: 0.7 }], [[N[1], [88, 44], N[2]], 3.6, { seed: 8, taper: 0.7 }], [[N[0], [32, 70], N[3]], 3, { seed: 12 }], [[N[1], [90, 10], [99, 4]], 2, { seed: 13 }]]);
    N.forEach(([x, y], i) => { T.glow(x, y, i ? 11 : 15, [2, 1.7, 0.8], 1.5); T.twinkle(x, y, i ? 14 : 20, [1.9, 1.5, 0.8], 1.1); }); T.sparks(34, YELLOW, { seed: 4, size: [0.3, 0.9] });
  },
  raio_q(T) {
    volt_bg(T, { cx: 48, cy: 70, k: 1.15, seed: 8 }); T.cloud(48, 4, 62, 17, { lit: [0.55, 0.38, 1.1], ly: 1, seed: 5 }); T.floor(72, [0.8, 0.6, 1.4], { seed: 6, k: 1.5, lava: [0.7, 0.35, 1.5] }); T.glow(48, 76, 46, [0.7, 0.35, 1.6], 1.2, 0.5);
    volts(T, [[[[54, -2], [42, 26], [55, 46], [47, 77]], 10, { seed: 6, taper: 0.62, rough: 0.16, fork: 0.7 }], [[[47, 77], [28, 80], [8, 88]], 3, { seed: 9 }], [[[47, 77], [66, 80], [90, 86]], 3, { seed: 11 }], [[[47, 77], [42, 88], [34, 96]], 2.4, { seed: 14 }], [[[47, 77], [60, 88], [68, 97]], 2.4, { seed: 15 }]]);
    T.glow(47, 77, 25, [2.2, 1.9, 1.0], 1.7, 0.6); hoop(T, 47, 78, 23, 7, 1, [1.4, 1.0, 0.4], 0.6); T.sparks(40, YELLOW, { seed: 10, box: [14, 46, 82, 82], dir: (x, y) => Math.atan2(y - 82, x - 47), long: 4 });
  },
  raio_e(T) {
    volt_bg(T, { k: 1.25, seed: 11, spin: 1.2 }); T.glow(48, 48, 56, VIOLET, 1.3); const r = rng(8), arcs = [];
    for (let i = 0; i < 9; i++) { const a = i * TAU / 9 + r.range(-0.2, 0.2), b = a + r.range(-0.4, 0.4); arcs.push([[[48 + Math.cos(a) * 23, 48 + Math.sin(a) * 23], [48 + Math.cos((a + b) / 2 + 0.1) * 34, 48 + Math.sin((a + b) / 2 + 0.1) * 34], [48 + Math.cos(b) * 50, 48 + Math.sin(b) * 50]], 2.6, { seed: i + 3, rough: 0.28, fork: 0.5, taper: 0.25 }]); }
    volts(T, arcs); T.orb(48, 48, 27, (t, o) => { o[0] = 0.1 + t * t * 1.3; o[1] = 0.02 + t * t * t * 1.3; o[2] = 0.45 + t * 1.6; }, { seed: 7, hot: 0.82, swirl: 3.2 });
    volts(T, [[[[27, 58], [40, 44], [50, 54], [68, 36]], 2.8, { seed: 21, rough: 0.3, taper: 0.8, fork: 0.7 }], [[[36, 28], [46, 40], [42, 56], [58, 69]], 2.2, { seed: 24, rough: 0.3, taper: 0.8, fork: 0.7 }]], { k: 0.95 });
    T.glow(48, 48, 15, [1.8, 1.6, 1.2], 1.4); T.twinkle(38, 36, 12, SNOW, 0.8); hoop(T, 48, 48, 27, 27, 0.7, [0.9, 0.6, 1.8], 0.7); T.sparks(26, YELLOW, { seed: 7, size: [0.3, 0.9] });
  },
  raio_r(T) {
    volt_bg(T, { cx: 48, cy: 40, k: 1.05, seed: 14 }); T.glow(48, 40, 56, VIOLET, 1.1);
    volts(T, [[[[20, 34], [13, 56], [20, 84]], 3.4, { seed: 5 }], [[[78, 34], [86, 58], [76, 84]], 3.4, { seed: 7 }], [[[35, 36], [30, 60], [36, 80]], 2.4, { seed: 17 }]], { k: 0.85 });
    T.floor(82, [0.7, 0.5, 1.3], { seed: 9, k: 1.4, lava: [0.5, 0.2, 1.2] });
    T.cloud(48, 22, 58, 25, { shade: [0.025, 0.012, 0.07], lit: [0.42, 0.27, 0.92], seed: 8, size: 17, ly: 1, lx: 0 }); T.cloud(48, 9, 60, 15, { shade: [0.015, 0.01, 0.05], lit: [0.3, 0.2, 0.7], seed: 12, size: 13 });
    T.swirl(48, 24, 50, 19, [0.8, 0.6, 1.7], { seed: 5, k: 0.8, twist: 3, inner: 0.15 }); // a nuvem gira
    volts(T, [[[[48, 27], [56, 45], [43, 60], [51, 83]], 8, { seed: 3, taper: 0.6, fork: 0.7, rough: 0.17 }]]); T.glow(51, 83, 24, [2.1, 1.7, 0.8], 1.4, 0.55); T.glow(48, 27, 16, [1.7, 1.3, 1.3], 1.1); T.sparks(34, YELLOW, { seed: 15, box: [6, 50, 90, 92] });
  },

  // -------------------------------------------------------------- gelo
  gelo(T) {
    ice_bg(T, { cx: 70, cy: 24, k: 1.25, seed: 3 }); T.glow(58, 40, 56, [0.08, 0.4, 1.1], 0.8);
    const trail = (x, y, a, l, w, s) => T.flame(x, y, a, l, w, { cor: ARCANE, seed: s, hot: 0.6, alpha: 0.75, curl: 0.5 });
    trail(44, 26, 152, 48, 13, 3); trail(66, 70, 122, 46, 13, 5); trail(42, 56, 137, 60, 24, 8);
    T.shard(26, 36, 68, 12, 13, { seed: 4 }); T.shard(54, 86, 82, 45, 13, { seed: 6 }); T.shard(21, 77, 84, 13, 21, { seed: 9 });
    T.glow(84, 13, 18, SNOW, 1); T.twinkle(83, 14, 18, SNOW, 1.3); T.twinkle(67, 13, 9, SNOW, 0.9); T.twinkle(81, 46, 9, SNOW, 0.9); T.sparks(40, SNOW, { seed: 6, dir: () => rad(136), long: 4, size: [0.3, 1] });
  },
  gelo_q(T) {
    ice_bg(T, { cx: 66, cy: 40, k: 1.2, seed: 7 }); T.glow(60, 58, 54, [0.08, 0.4, 1.1], 0.9); T.floor(76, [0.4, 0.9, 1.6], { seed: 5, lx: 60, k: 1.6, lava: [0.1, 0.55, 1.2] });
    T.shard(82, 86, 93, 24, 18, { seed: 12, tint: 0.7 }); T.shard(46, 84, 38, 40, 14, { seed: 14, tint: 0.7 }); T.shard(68, 88, 66, 5, 25, { seed: 3 }); T.shard(47, 88, 53, 25, 18, { seed: 5 }); T.shard(84, 90, 82, 36, 16, { seed: 8 });
    T.shard(31, 90, 27, 47, 15, { seed: 7 }); T.shard(17, 92, 10, 63, 12, { seed: 10 }); T.shard(58, 94, 62, 56, 13, { seed: 15 }); T.shard(41, 95, 40, 66, 11, { seed: 17 }); T.shard(74, 95, 76, 64, 11, { seed: 19 }); T.shard(5, 95, 1, 78, 9, { seed: 20 });
    T.cloud(48, 95, 62, 8, { shade: [0.08, 0.25, 0.6], lit: [0.9, 1.4, 1.8], seed: 6, size: 9, alpha: 0.75 }); T.twinkle(66, 8, 17, SNOW, 1.2); T.twinkle(27, 48, 9, SNOW, 0.8); T.sparks(42, SNOW, { seed: 9, box: [4, 14, 92, 84], dir: () => rad(-90), long: 3, size: [0.3, 1] });
  },
  gelo_e(T) {
    ice_bg(T, { k: 1.3, seed: 12, spin: 2.6 }); T.glow(48, 48, 58, [0.08, 0.38, 1.1], 1);
    T.swirl(48, 48, 62, 54, [0.5, 1.0, 1.6], { seed: 4, k: 1, twist: 3.4, inner: 0.3 }); T.swirl(48, 48, 58, 50, [0.8, 1.3, 1.7], { seed: 9, k: 0.8, twist: 3.4, inner: 0.36, fine: 1.7 });
    const r = rng(5); for (let i = 0; i < 11; i++) { const a = i * TAU / 11 + r.range(-0.2, 0.2), d = r.range(35, 44), x = 48 + Math.cos(a) * d, y = 48 + Math.sin(a) * d * 0.94, l = r.range(8, 14); T.shard(x - Math.cos(a + 1.9) * l * 0.5, y - Math.sin(a + 1.9) * l * 0.5, x + Math.cos(a + 1.9) * l * 0.5, y + Math.sin(a + 1.9) * l * 0.5, l * 0.42, { seed: i + 2 }); }
    T.each(8, 8, 88, 88, (x, y, i) => { const d = Math.hypot(x - 48, y - 48) / 36; if (d < 1) T.over(i, 0.006, 0.03, 0.14, 0.88 * Math.min(1, (1 - d) * 2.4)); }); T.glow(48, 48, 36, [0.03, 0.3, 1.0], 1);
    T.flake(48, 48, 31, [0.2, 0.8, 1.7], { wid: 4.2, spin: TAU / 12 }); T.twinkle(48, 48, 17, SNOW, 1);
    T.sparks(60, SNOW, { seed: 14, dir: (x, y) => Math.atan2(y - 48, x - 48) + 1.9, long: 5, size: [0.4, 1.5] });
  },
  gelo_r(T) {
    ice_bg(T, { k: 1.4, seed: 15 }); T.glow(48, 48, 62, [0.12, 0.5, 1.3], 1.2); hoop(T, 48, 48, 41, 41, 1.2, [0.4, 1.0, 1.7], 0.55); const r = rng(9);
    for (const [n, d0, d1, w, t, o] of [[10, 10, 41, 9, 0.62, 0.3], [8, 8, 46, 13, 0.85, 0], [8, 4, 30, 10, 1.1, 0.39]]) for (let i = 0; i < n; i++) { const a = o + i * TAU / n + r.range(-0.07, 0.07), l = d1 * r.range(0.88, 1.06); T.shard(48 + Math.cos(a) * d0, 48 + Math.sin(a) * d0, 48 + Math.cos(a) * l, 48 + Math.sin(a) * l, w, { seed: i + n * 3 + d1, tint: t }); }
    T.glow(48, 48, 27, [1.0, 1.7, 2.3], 1.7); T.twinkle(48, 48, 34, SNOW, 1.6); T.sparks(48, SNOW, { seed: 12, dir: (x, y) => Math.atan2(y - 48, x - 48), long: 5, size: [0.3, 1.1] });
  },

  // -------------------------------------------------------------- plasma
  plasma_ataque(T) {
    plasma_bg(T, { cx: 54, cy: 42, k: 1.25, seed: 5 }); T.glow(54, 42, 56, [1.0, 0.1, 0.5], 1);
    T.flame(54, 42, 140, 66, 44, { cor: PLASMA, seed: 4, hot: 0.68 }); T.flame(52, 44, 128, 48, 18, { cor: PLASMA, seed: 8, hot: 0.95 }); T.flame(52, 42, 156, 48, 18, { cor: PLASMA, seed: 9, hot: 0.95 });
    T.orb(57, 39, 23, PLASMA, { seed: 6, hot: 0.96, swirl: 2.8 }); const arcs = [[-70, 3], [-20, 5], [25, 7], [75, 9], [-125, 12]].map(([a, s]) => [[[57 + Math.cos(rad(a)) * 21, 39 + Math.sin(rad(a)) * 21], [57 + Math.cos(rad(a + 14)) * 33, 39 + Math.sin(rad(a + 14)) * 33], [57 + Math.cos(rad(a - 6)) * 50, 39 + Math.sin(rad(a - 6)) * 50]], 2.7, { seed: s, rough: 0.28, fork: 0.5, taper: 0.25 }]);
    volts(T, [...arcs, [[[40, 47], [52, 34], [60, 46], [75, 32]], 2.4, { seed: 31, rough: 0.3, taper: 0.8, fork: 0.6 }]], { far: [0.8, 0.12, 0.5] }); hoop(T, 57, 39, 23, 23, 0.8, [1.8, 0.7, 0.6], 0.7); T.glow(57, 39, 16, [1.8, 1.2, 0.7], 1.2); T.sparks(30, [1.8, 0.8, 0.4], { seed: 11 });
  },
  plasma_raio(T) {
    plasma_bg(T, { cx: 48, cy: 70, k: 1.2, seed: 8 }); T.cloud(48, 3, 60, 15, { shade: [0.05, 0.01, 0.06], lit: [0.9, 0.25, 0.65], ly: 1, seed: 7 }); T.glow(48, 74, 50, [1.2, 0.2, 0.4], 1.1, 0.7);
    around(9, 48, 78, 34, 9, "back", (x, y, a, i) => T.flame(x, y + 3, -90 + Math.cos(a) * 24, 34 + (i * 7) % 9, 17, { cor: PLASMA, seed: i + 2, hot: 0.85 })); T.floor(82, [1.4, 0.4, 0.8], { seed: 7, k: 1.5, lava: [2.0, 0.45, 0.5] });
    volts(T, [[[[56, -2], [42, 24], [56, 44], [48, 80]], 9.5, { seed: 16, taper: 0.62, rough: 0.16, fork: 0.7 }], [[[48, 80], [26, 82], [8, 74]], 2.6, { seed: 19 }], [[[48, 80], [70, 82], [90, 73]], 2.6, { seed: 22 }]], { far: [0.75, 0.1, 0.6] }); T.glow(48, 80, 26, [2.2, 1.5, 0.8], 1.6, 0.6);
    around(9, 48, 82, 38, 9, "front", (x, y, a, i) => T.flame(x, y + 4, -90 + Math.cos(a) * 30, 25 + (i * 5) % 8, 17, { cor: PLASMA, seed: i + 30, hot: 0.98 })); T.sparks(34, [1.9, 0.9, 0.3], { seed: 9, dir: (x, y) => Math.atan2(y - 86, x - 48), long: 4 });
  },
  plasma_fogo(T) {
    plasma_bg(T, { k: 1.25, seed: 12 }); T.glow(48, 48, 60, [1.0, 0.1, 0.5], 1.1);
    for (let i = 0; i < 16; i++) { const a = i * TAU / 16, x = 48 + Math.cos(a) * 24, y = 48 + Math.sin(a) * 24; T.flame(x, y, a * 360 / TAU + 28, 19 + (i * 7) % 7, 15, { cor: PLASMA, seed: i + 3, hot: 0.86 }); }
    T.each(16, 16, 80, 80, (x, y, i) => { const d = Math.hypot(x - 48, y - 48); if (d < 25) T.over(i, 0.05, 0.004, 0.06, 0.92 * Math.min(1, (25 - d) / 5)); }); hoop(T, 48, 48, 25, 25, 2.6, [2.0, 0.8, 0.5], 0.9);
    volts(T, [...Array(8).keys()].map((i) => { const a = i * TAU / 8 + 0.2, p = (d, o) => [48 + Math.cos(a + o) * d, 48 + Math.sin(a + o) * d]; return [[p(26, 0), p(37, 0.13), p(55, -0.06)], 3, { seed: i + 5, rough: 0.26, fork: 0.5, taper: 0.3 }]; }), { far: [0.7, 0.1, 0.7] });
    T.figure(48, 67, 40, [2.0, 0.6, 0.5]); T.glow(48, 64, 18, [1.6, 0.6, 0.3], 0.6, 0.4); T.sparks(34, [1.9, 0.9, 0.4], { seed: 13, dir: (x, y) => Math.atan2(y - 48, x - 48), long: 4 });
  },
  plasma(T) {
    plasma_bg(T, { cx: 22, cy: 74, k: 1.3, seed: 16 }); const ax = Math.cos(rad(-45)), ay = Math.sin(rad(-45)), o = [0, 0, 0];
    T.all((x, y, i) => { const u = (x - 20) * ax + (y - 76) * ay, v = -(x - 20) * ay + (y - 76) * ax; if (u < -4) return; const w = 13 + 2.2 * Math.sin(u / 7), n = 0.35 * Math.sin(u / 5 + v / 3) * Math.sin(v / 2.2 + u / 9), d = Math.abs(v + 1.6 * Math.sin(u / 4.6)) / w, t = 0.98 - d * 0.95 + n * 0.55 * d; if (d < 1.06) { PLASMA(Math.min(1, Math.max(0, t)), o); T.over(i, o[0], o[1], o[2], Math.min(1, (1.06 - d) * 7) * Math.min(1, (u + 4) / 6)); } const g = Math.exp(-((Math.abs(v) / 24) ** 2)) * 0.4; T.light(i, g * 1.1, g * 0.12, g * 0.6); });
    const p = (u, v) => [20 + ax * u - ay * v, 76 + ay * u + ax * v], wave = (s) => [...Array(8).keys()].map((i) => p(6 + i * 15, s * 17 * Math.cos(i * Math.PI / 1.7)));
    volts(T, [[wave(1), 3, { seed: 3, rough: 0.15, taper: 0.8, fork: 0.7 }], [wave(-1), 2.6, { seed: 8, rough: 0.15, taper: 0.8, fork: 0.7 }]], { far: [0.6, 0.08, 0.6] });
    T.orb(20, 76, 17, PLASMA, { seed: 9, hot: 1.05 }); T.glow(20, 76, 26, [2.1, 1.3, 0.7], 1.4); hoop(T, 20, 76, 17, 17, 1, [1.9, 0.8, 0.5], 0.7); T.twinkle(20, 76, 25, [2, 1.5, 1], 1.1); T.sparks(40, [1.9, 0.8, 0.4], { seed: 18, dir: () => rad(-45), long: 6 });
  },

  // -------------------------------------------------------------- fogo verdadeiro
  vapor_ataque(T) {
    true_bg(T, { cx: 26, cy: 70, k: 1.2, seed: 4 }); T.glow(30, 66, 60, [0.9, 0.24, 0.04], 0.8); T.glow(74, 24, 44, [0.08, 0.4, 1.2], 1);
    for (const [a, l, w, s] of [[-14, 78, 17, 3], [-76, 78, 17, 5], [-30, 92, 19, 7], [-60, 92, 19, 9]]) T.shard(12 + Math.cos(rad(a)) * l * 0.58, 84 + Math.sin(rad(a)) * l * 0.58, 12 + Math.cos(rad(a)) * l, 84 + Math.sin(rad(a)) * l, w, { seed: s, warm: 0.45 });
    T.shard(56, 40, 91, 5, 20, { seed: 12, warm: 0.5 });
    for (const [a, l, w, s, h] of [[-66, 66, 25, 2, 0.75], [-24, 66, 25, 4, 0.75], [-45, 78, 38, 6, 0.86], [-55, 56, 17, 8, 1.1], [-34, 56, 17, 10, 1.1]]) T.flame(12, 84, a, l, w, { cor: TRUE_FIRE, seed: s, hot: h });
    T.flame(12, 84, -45, 48, 21, { seed: 13, hot: 1.15 }); T.glow(12, 84, 23, [2.2, 1.5, 0.6], 1.5); T.twinkle(90, 7, 14, SNOW, 1.2); T.twinkle(85, 63, 8, SNOW, 0.8); T.sparks(26, EMBER, { seed: 6, dir: () => rad(-45), long: 5 }); T.sparks(26, SNOW, { seed: 9, box: [46, 2, 94, 54], dir: () => rad(-45), long: 4 });
  },
  vapor_fogo(T) {
    true_bg(T, { cx: 48, cy: 54, k: 1.3, seed: 7 }); T.floor(46, [0.4, 0.8, 1.5], { seed: 3, k: 1.3, lava: [0.1, 0.45, 1.2] }); T.glow(48, 58, 52, [0.2, 0.45, 1.4], 0.9, 0.7);
    around(9, 48, 57, 38, 15, "back", (x, y, a, i) => T.shard(x - Math.cos(a) * 5, y + 4, x + Math.cos(a) * 9, y - 29 - (i * 5) % 9, 13, { seed: i + 4, warm: 0.5 }));
    around(10, 48, 59, 33, 13, "back", (x, y, a, i) => T.flame(x, y + 3, -90 + Math.cos(a) * 20, 30 + (i * 7) % 8, 16, { cor: TRUE_FIRE, seed: i + 3 }), 0.3);
    T.figure(48, 67, 40, [0.35, 0.8, 2.0]); hoop(T, 48, 62, 15, 5.5, 1.1, [2, 1.0, 0.3], 0.8);
    around(9, 48, 61, 41, 19, "front", (x, y, a, i) => T.shard(x, y + 6, x + Math.cos(a) * 8, y - 17 - (i * 5) % 7, 12, { seed: i + 24, warm: 0.6 }), 0.35);
    around(10, 48, 63, 37, 20, "front", (x, y, a, i) => T.flame(x, y + 5, -90 + Math.cos(a) * 26, 27 + (i * 5) % 8, 18, { cor: TRUE_FIRE, seed: i + 20, hot: 1.05 })); T.sparks(20, EMBER, { seed: 8, dir: () => rad(-90), long: 4 }); T.sparks(24, SNOW, { seed: 10, size: [0.3, 1.1] });
  },
  vapor_gelo(T) {
    true_bg(T, { cx: 58, cy: 60, k: 1.25, seed: 9 }); T.glow(56, 66, 58, [0.9, 0.25, 0.05], 0.8); T.floor(80, [0.9, 0.7, 1.2], { seed: 8, k: 1.5, lava: [1.8, 0.5, 0.08] });
    for (const [x, h, w, s] of [[38, 54, 20, 2], [78, 62, 20, 4]]) T.flame(x, 84, -90, h, w, { cor: TRUE_FIRE, seed: s, hot: 0.8 });
    T.shard(84, 90, 91, 30, 17, { seed: 11, warm: 0.7 }); T.shard(62, 92, 65, 5, 25, { seed: 13, warm: 0.7 }); T.shard(39, 92, 36, 27, 19, { seed: 6, warm: 0.7 }); T.shard(17, 93, 11, 50, 15, { seed: 8, warm: 0.7 });
    for (const [x, h, w, s, l] of [[74, 44, 17, 5, 0.05], [51, 50, 18, 7, -0.05], [27, 38, 16, 9, 0], [92, 34, 15, 12, 0], [5, 27, 13, 14, 0]]) T.flame(x, 91, -90, h, w, { cor: TRUE_FIRE, seed: s, lean: l, hot: 1.02 });
    for (const [x, h, w, s] of [[62, 28, 14, 21], [39, 25, 14, 23], [17, 21, 12, 25], [83, 24, 13, 27]]) T.flame(x, 94, -90, h, w, { cor: TRUE_FIRE, seed: s, hot: 1.2 });
    T.twinkle(65, 8, 16, SNOW, 1.2); T.twinkle(36, 29, 9, SNOW, 0.8); T.sparks(30, EMBER, { seed: 16, dir: () => rad(-90), long: 4 }); T.sparks(20, SNOW, { seed: 17, size: [0.3, 1] });
  },
  vapor(T) {
    true_bg(T, { cx: 48, cy: 58, k: 1.35, seed: 13 }); T.glow(48, 56, 62, [0.12, 0.35, 1.3], 1.1); T.floor(82, [0.7, 0.8, 1.4], { seed: 11, k: 1.5, lava: [1.4, 0.45, 0.1] });
    T.flame(17, 86, -90, 48, 19, { cor: TRUE_FIRE, seed: 3 }); T.flame(80, 86, -90, 44, 19, { cor: TRUE_FIRE, seed: 5 }); T.shard(27, 90, 15, 42, 15, { seed: 4, warm: 0.6 }); T.shard(70, 90, 83, 38, 15, { seed: 6, warm: 0.6 });
    T.flame(48, 84, -90, 90, 52, { cor: TRUE_FIRE, seed: 8, hot: 0.92, curl: 0.9 }); T.flame(48, 84, -90, 64, 28, { seed: 10, hot: 1.12, curl: 0.8 }); T.glow(48, 72, 30, [2.0, 1.1, 0.3], 1);
    for (const [x, y, u, v, w, s] of [[34, 95, 26, 60, 13, 12], [63, 95, 72, 58, 13, 14], [48, 97, 48, 72, 13, 16], [14, 95, 5, 66, 13, 18], [84, 95, 92, 64, 13, 20]]) T.shard(x, y, u, v, w, { seed: s, warm: 0.75 });
    T.twinkle(26, 61, 9, SNOW, 0.9); T.twinkle(72, 59, 9, SNOW, 0.9); T.sparks(34, EMBER, { seed: 19, dir: () => rad(-90), long: 5 }); T.sparks(20, [0.4, 0.8, 1.9], { seed: 22, dir: () => rad(-90), long: 4 });
  },

  // -------------------------------------------------------------- tormenta
  tormenta_ataque(T) {
    storm_bg(T, { k: 1.35, seed: 5, spin: 2 }); T.glow(48, 48, 58, [0.05, 0.6, 0.8], 1); T.swirl(48, 48, 50, 50, [0.25, 1.1, 1.2], { seed: 6, k: 1, twist: 1.6, inner: 0.5 });
    for (let i = 0; i < 10; i++) { const a = i * TAU / 10, p = (d, o) => [48 + Math.cos(a + o) * d, 48 + Math.sin(a + o) * d], b = p(23, 0), t = p(44, 0.5); T.shard(b[0], b[1], t[0], t[1], 13, { seed: i + 3 }); }
    T.each(18, 18, 78, 78, (x, y, i) => { const dx = x - 48, dy = y - 48, d = Math.hypot(dx, dy); if (d > 28) return; const a = Math.atan2(dy, dx), ring = Math.exp(-(((d - 25) / 1.5) ** 2)) + 0.8 * Math.exp(-(((d - 13) / 1.1) ** 2)), s = 0.5 + 0.5 * Math.sin(a * 2 + d * 0.16), g = 0.5 + 0.5 * Math.sin(a * 10 + d * 0.5); T.over(i, 0.01 + 0.05 * s * g, 0.09 + 0.3 * s * g, 0.2 + 0.42 * s, Math.min(1, (28 - d) * 1.4)); T.light(i, ring * 0.5, ring * 1.3, ring * 1.4); });
    volts(T, [[[[18, 70], [36, 55], [46, 58], [54, 40], [80, 24]], 4, { seed: 7, rough: 0.24, fork: 0.7, taper: 0.8 }], [[[48, 48], [40, 34], [30, 26]], 2, { seed: 9 }], [[[48, 48], [60, 60], [68, 72]], 2, { seed: 12 }]], { far: [0.1, 0.7, 0.9] });
    T.glow(48, 48, 15, [1.6, 2.0, 1.9], 1.6); T.twinkle(48, 48, 22, SNOW, 1.2); T.sparks(40, SNOW, { seed: 8, dir: (x, y) => Math.atan2(y - 48, x - 48) + 1.7, long: 5, size: [0.3, 1.1] });
  },
  tormenta_gelo(T) {
    storm_bg(T, { cx: 48, cy: 52, k: 1.3, seed: 8 }); T.floor(66, [0.4, 1.0, 1.4], { seed: 4, k: 1.6, lava: [0.1, 0.8, 1.0] }); T.glow(48, 56, 54, [0.05, 0.6, 0.8], 1); hoop(T, 48, 78, 36, 11, 1.4, TEAL, 0.8);
    T.shard(33, 72, 29, 16, 13, { seed: 5, tint: 0.85 }); T.shard(63, 72, 67, 16, 13, { seed: 7, tint: 0.85 }); T.figure(48, 80, 40, [0.9, 2.0, 1.8], { foe: true });
    volts(T, [[[[8, 42], [28, 30], [48, 38], [68, 30], [88, 42]], 3.2, { seed: 5, taper: 0.9, fork: 0.7 }], [[[10, 62], [30, 56], [48, 62], [66, 55], [86, 62]], 3.8, { seed: 9, taper: 0.9, fork: 0.7 }], [[[29, 18], [46, 10], [67, 18]], 2.4, { seed: 14, taper: 0.9 }]], { far: [0.1, 0.65, 0.95] });
    T.shard(11, 90, 6, 20, 17, { seed: 9 }); T.shard(85, 90, 90, 20, 17, { seed: 11 }); T.shard(48, 97, 48, 66, 14, { seed: 13 }); T.shard(27, 96, 24, 74, 10, { seed: 15 }); T.shard(69, 96, 72, 74, 10, { seed: 17 });
    T.twinkle(6, 22, 11, SNOW, 1); T.twinkle(90, 22, 11, SNOW, 1); T.sparks(34, YELLOW, { seed: 12, size: [0.3, 1] });
  },
  tormenta_raio(T) {
    storm_bg(T, { cx: 48, cy: 72, k: 1.25, seed: 11 }); T.cloud(48, 3, 60, 16, { shade: [0.01, 0.04, 0.09], lit: [0.25, 0.8, 1.0], ly: 1, seed: 9 }); T.floor(76, [0.4, 1.0, 1.5], { seed: 10, k: 1.6, lava: [0.1, 0.8, 1.2] }); T.glow(48, 76, 50, [0.1, 0.7, 1.1], 1.1, 0.7);
    around(8, 48, 77, 34, 8, "back", (x, y, a, i) => T.shard(x - Math.cos(a) * 6, y + 5, x + Math.cos(a) * 10, y - 27 - (i * 7) % 11, 12, { seed: i + 3 }));
    volts(T, [[[[55, -2], [42, 26], [56, 44], [48, 80]], 9.5, { seed: 26, taper: 0.62, rough: 0.16, fork: 0.7 }], [[[48, 80], [28, 80], [8, 70]], 2.4, { seed: 29 }], [[[48, 80], [70, 80], [90, 69]], 2.4, { seed: 31 }]], { far: [0.1, 0.6, 1.0] }); T.glow(48, 80, 25, [1.9, 2.0, 1.4], 1.6, 0.6);
    around(8, 48, 84, 37, 8, "front", (x, y, a, i) => T.shard(x - Math.cos(a) * 5, y + 5, x + Math.cos(a) * 9, y - 21 - (i * 5) % 9, 12, { seed: i + 23 }), 0.2); T.twinkle(48, 80, 22, SNOW, 0.9); T.sparks(38, SNOW, { seed: 14, box: [6, 30, 90, 88], dir: (x, y) => Math.atan2(y - 86, x - 48), long: 4, size: [0.3, 1.1] });
  },
  tormenta(T) {
    storm_bg(T, { cx: 48, cy: 30, k: 1.25, seed: 14, spin: 1.5 }); T.glow(48, 44, 60, [0.05, 0.55, 0.8], 1); T.cloud(48, 6, 60, 17, { shade: [0.01, 0.05, 0.1], lit: [0.2, 0.75, 0.95], seed: 4, ly: 1 }); T.floor(84, [0.4, 1.0, 1.4], { seed: 12, k: 1.5, lava: [0.1, 0.7, 0.9] });
    volts(T, [[[[84, 8], [74, 30], [86, 50], [78, 84]], 3, { seed: 5 }], [[[12, 10], [20, 34], [10, 56], [16, 84]], 2.6, { seed: 8 }]], { far: [0.1, 0.5, 0.9], k: 0.85 });
    const cx = (y) => 48 + 5 * Math.sin(y / 15 + 0.6), hw = (y) => 5 + 33 * Math.pow(Math.max(0, (90 - y) / 78), 1.25);
    T.each(4, 8, 92, 92, (x, y, i) => { const w = hw(y), v = (x - cx(y)) / w; if (Math.abs(v) > 1.05) return; const tilt = y + 9 * Math.sqrt(Math.max(0, 1 - v * v)) * w / 38 + v * 3, a = Math.asin(Math.max(-1, Math.min(1, v))); T.wind(i, a, tilt, v); });
    T.each(8, 4, 88, 24, (x, y, i) => { const d = Math.hypot((x - cx(12)) / 37, (y - 13) / 6.5); if (d < 1) T.over(i, 0.004, 0.02, 0.04, 0.85 * (1 - d * d)); }); hoop(T, cx(12), 13, 37, 6.5, 0.9, [0.5, 1.4, 1.4], 0.6);
    const r = rng(6); for (let i = 0; i < 8; i++) { const y = 26 + i * 7.4, s = i % 2 ? 1 : -1, x = cx(y) + s * (hw(y) + r.range(0, 6)), a = r() * TAU, l = r.range(5, 8); T.shard(x - Math.cos(a) * l, y - Math.sin(a) * l, x + Math.cos(a) * l, y + Math.sin(a) * l, l * 0.85, { seed: i + 4 }); }
    volts(T, [[[[72, 20], [52, 40], [58, 54], [44, 72], [48, 90]], 4, { seed: 11, fork: 0.7, taper: 0.7 }]], { far: [0.1, 0.65, 0.9] }); T.glow(48, 90, 22, [1.3, 1.9, 1.8], 1.2, 0.5); T.sparks(44, SNOW, { seed: 17, dir: () => rad(-20), long: 5, size: [0.3, 1.1] });
  },
};
