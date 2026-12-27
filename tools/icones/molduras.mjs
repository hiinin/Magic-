// As molduras da barra (144 x 168): ferro batido com filete de latão, uma pedra do elemento em
// cada canto, runas nos lados e um enfeite no alto. O ícone aparece pelo buraco de 96 x 96.
import { FIRE, TRUE_FIRE, PLASMA, clamp, fbm, mix, ridge, smooth } from "./tinta.mjs";

const CX = 72, CY = 96, IN = 48, OUT = 60; // meio, meio lado do buraco e de fora
const YELLOW = [1.9, 1.05, 0.1], BRASS = [0.62, 0.36, 0.1];
const box = (x, y, half, r) => { const a = Math.abs(x - CX) - half + r, b = Math.abs(y - CY) - half + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0)) + Math.min(Math.max(a, b), 0) - r; };

function bolts(T, list, far) { const m = T.mask(); for (const [p, w, s] of list) T.bolt(m, p, w, { seed: s, rough: 0.2, fork: 0.35, taper: 0.35 }); T.spark(m, YELLOW, far, 0.9); }
const both = (fn) => [-1, 1].forEach(fn);

const THEMES = {
  mana: { iron: [0.07, 0.1, 0.24], gem: [0.3, 0.9, 1.8], rune: [[0, -6, 0, 6], [-3, 0, 3, 0], [-2, -4, 2, -4]],
    top(T) { both((s) => { T.shard(CX + 26 * s, 44, CX + 37 * s, 16, 13, { seed: 4 + s }); T.shard(CX + 13 * s, 44, CX + 18 * s, 12, 13, { seed: 8 + s }); }); T.shard(CX, 46, CX, 3, 19, { seed: 5 }); } },
  fogo: { iron: [0.2, 0.05, 0.035], gem: [2.0, 0.55, 0.06], rune: [[0, 6, 0, -6], [0, -6, 3, -2], [0, 0, -3, 3]],
    top(T) { for (const [x, h, w, s] of [[-46, 24, 15, 2], [46, 24, 15, 3], [-31, 31, 18, 4], [31, 31, 18, 5], [-16, 37, 20, 6], [16, 37, 20, 7], [0, 40, 24, 9]]) T.flame(CX + x, 44, -90 + x * 0.35, h, w, { cor: FIRE, seed: s, hot: 0.9 }); } },
  raio: { iron: [0.12, 0.06, 0.3], gem: [1.9, 1.3, 0.25], rune: [[2, -6, -2, 0], [-2, 0, 2, 0], [2, 0, -2, 6]],
    top(T) { bolts(T, [-1, 1].flatMap((s) => [[[[CX + 8 * s, 40], [CX + 26 * s, 22], [CX + 36 * s, 27], [CX + 66 * s, 4]], 4.6, 5 + s], [[[CX + 28 * s, 40], [CX + 44 * s, 30], [CX + 66 * s, 26]], 2.6, 9 + s]]), [0.4, 0.12, 1.1]); T.shard(CX, 46, CX, 5, 17, { seed: 7 }); } },
  gelo: { iron: [0.05, 0.12, 0.28], gem: [0.35, 1.1, 2.0], rune: [[0, -6, 0, 6], [-3, -3, 3, 3], [3, -3, -3, 3]],
    top(T) { both((s) => { T.shard(CX + 48 * s, 46, CX + 64 * s, 17, 13, { seed: 14 + s }); T.shard(CX + 31 * s, 46, CX + 39 * s, 15, 14, { seed: 4 + s }); T.shard(CX + 15 * s, 46, CX + 19 * s, 9, 15, { seed: 8 + s }); }); T.shard(CX, 47, CX, 2, 19, { seed: 5 }); } },
  plasma: { iron: [0.2, 0.04, 0.17], gem: [1.9, 0.4, 0.7], rune: [[0, -6, 3, 0], [3, 0, 0, 6], [0, 6, -3, 0], [-3, 0, 0, -6]],
    top(T) { for (const [x, h, w, s] of [[-40, 28, 18, 2], [40, 28, 18, 3], [-20, 34, 20, 4], [20, 34, 20, 5], [0, 39, 24, 9]]) T.flame(CX + x, 44, -90 + x * 0.35, h, w, { cor: PLASMA, seed: s, hot: 0.95 }); bolts(T, [-1, 1].map((s) => [[[CX + 14 * s, 40], [CX + 26 * s, 22], [CX + 34 * s, 26], [CX + 48 * s, 4]], 3.4, 5 + s]), [0.7, 0.1, 0.6]); } },
  vapor: { iron: [0.08, 0.09, 0.24], gem: [0.3, 0.7, 2.0], rune: [[0, 6, 0, -6], [0, -6, 3, -2], [-3, -3, 3, 3]],
    top(T) { both((s) => { T.shard(CX + 48 * s, 46, CX + 63 * s, 14, 14, { seed: 14 + s, warm: 0.4 }); T.shard(CX + 33 * s, 46, CX + 41 * s, 12, 13, { seed: 4 + s, warm: 0.4 }); }); for (const [x, h, w, s] of [[-20, 32, 19, 4], [20, 32, 19, 5], [0, 39, 26, 9]]) T.flame(CX + x, 44, -90 + x * 0.35, h, w, { cor: TRUE_FIRE, seed: s }); } },
  tormenta: { iron: [0.04, 0.15, 0.2], gem: [0.2, 1.6, 1.4], rune: [[2, -6, -2, 0], [-2, 0, 2, 0], [2, 0, -2, 6], [-3, -4, -3, 4]],
    top(T) { bolts(T, [-1, 1].map((s) => [[[CX + 8 * s, 40], [CX + 22 * s, 20], [CX + 30 * s, 25], [CX + 44 * s, 3]], 4, 5 + s]), [0.1, 0.6, 1.0]); both((s) => { T.shard(CX + 46 * s, 46, CX + 62 * s, 14, 14, { seed: 14 + s }); T.shard(CX + 28 * s, 46, CX + 32 * s, 22, 12, { seed: 4 + s }); }); T.shard(CX, 47, CX, 3, 18, { seed: 5 }); } },
  vazia: { iron: [0.07, 0.065, 0.09], gem: null, rune: [], top() {} },
};

/** Pedra lapidada num engaste de latão. */
function gem(T, x, y, r, col) {
  T.each(x - r - 4, y - r - 4, x + r + 4, y + r + 4, (px, py, i) => {
    const dx = px - x, dy = py - y, d = (Math.abs(dx) + Math.abs(dy)) * 0.62 + Math.hypot(dx, dy) * 0.4, m = r + 2.6; if (d > m + 0.9) return;
    if (d > m) { T.over(i, 0.004, 0.003, 0.008, smooth(m + 0.9, m, d) * 0.9); return; }
    if (d > r || !col) { const h = 1 - Math.abs((d - r - 1.2) / 1.5), l = clamp(0.35 - (dx + dy) / (m * 2.4)) * (0.5 + h * 0.7) * (col ? 1 : 0.3), n = 1 + 0.35 * fbm(px, py, 3); T.over(i, 0.02 + BRASS[0] * l * 2.6 * n, 0.012 + BRASS[1] * l * 2.6 * n, 0.01 + BRASS[2] * l * 2.4 * n, 1); return; }
    const up = dy < -Math.abs(dx) * 0.4, le = dx < 0, f = up ? 1 : le ? 0.62 : 0.28, core = 1 - d / r, k = 0.12 + f * 0.6 + core * 0.7; T.over(i, col[0] * k * 0.8, col[1] * k * 0.8, col[2] * k * 0.8, 1);
    if (Math.hypot(dx + r * 0.28, dy + r * 0.34) < r * 0.2) T.over(i, 2.2, 2.3, 2.4, 0.9);
  });
  if (col) T.glow(x, y, r * 2.6, col, 0.5);
}

function frame({ iron, gem: jewel, rune, top }) {
  return (T) => {
    if (jewel) T.glow(CX, 40, 60, jewel, 0.28, 0.6);
    top(T);
    T.each(CX - OUT - 3, CY - OUT - 3, CX + OUT + 3, CY + OUT + 3, (x, y, i) => {
      const o = box(x, y, OUT, 9), n = box(x, y, IN, 4);
      if (o > 1.6) return;
      if (o > 0) { T.over(i, 0.004, 0.003, 0.008, smooth(1.6, 0.2, o)); return; }
      if (n < 0) { // a borda faz sombra no ícone
        const s = smooth(-7, 0, n), top = smooth(-13, 0, box(x, y + 4, IN, 4)); T.over(i, 0.002, 0.001, 0.005, jewel ? Math.max(s * 0.62, top * 0.5) : 0.94); return;
      }
      const t = n / (n - o), gx = Math.abs(x - CX) > Math.abs(y - CY) ? Math.sign(x - CX) : 0, gy = gx ? 0 : Math.sign(y - CY); // 0 no buraco, 1 fora
      const slope = t < 0.2 ? mix(1, -0.6, t / 0.2) : t < 0.34 ? -0.9 : t < 0.8 ? mix(-0.18, 0.22, (t - 0.34) / 0.46) : mix(0.5, 1.3, (t - 0.8) / 0.2);
      const h = fbm(x / 3.2, y / 3.2, 4), dent = fbm(x / 7 + 9, y / 7, 3), scr = smooth(0.86, 1, ridge(x / 5 + y / 9, y / 14 - x / 16, 2)) * 0.5;
      const lit = clamp(0.42 + (gx * slope * -0.42 + gy * slope * -0.62) + dent * 0.2 + h * 0.2 + scr * 0.3), trim = t < 0.27, c = trim ? BRASS : iron, k = trim ? 0.1 + lit * lit * 2.4 : 0.14 + lit * lit * 3.4, bump = trim ? 1 + 0.3 * h : 1;
      const dim = jewel || !trim ? 1 : 0.22; T.over(i, 0.006 + c[0] * k * bump * dim, 0.005 + c[1] * k * bump * dim, 0.01 + c[2] * k * bump * dim, 1);
      if (Math.abs(t - 0.3) < 0.045) T.over(i, 0.003, 0.002, 0.006, 0.85);
    });
    if (jewel) both((s) => { // runas acesas, gravadas nos lados
      const m = T.mask(); for (const y of [72, 96, 120]) for (const [a, b, c, d] of rune) T.stroke(m, [CX + 55 * s + a, y + b], [CX + 55 * s + c, y + d], 0.62);
      T.spark(m, jewel, jewel.map((v) => v * 0.6), 0.85, jewel.map((v) => v * 0.6 + 0.9));
    });
    both((sx) => both((sy) => gem(T, CX + 54 * sx, CY + 54 * sy, 5.4, jewel)));
    if (jewel) gem(T, CX, CY - 54, 8, jewel);
  };
}

export const FRAMES = Object.fromEntries(Object.entries(THEMES).map(([id, t]) => [id, frame(t)]));
