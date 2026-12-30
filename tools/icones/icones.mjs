// Um desenho por habilidade, na grade de 32 x 32. O nome é o id dela no jogo.
import { ARCANE, FIRE, GOLD, ICE, INK, LILAC, PLASMA, STORM, TRUE, VOLT } from "./pixel.mjs";

const N_FIRE = [0x1c0a1e, 0x2e0f28, 0x4a1432], N_ICE = [0x0e0e30, 0x141a4a, 0x1c2c6c], N_VOLT = [0x150a2c, 0x210f46, 0x341866], N_PLASMA = [0x1a0828, 0x2c0c3c, 0x480f50], N_TRUE = [0x120a34, 0x1e1258, 0x34206e], N_STORM = [0x081a2a, 0x0c2a3c, 0x104250], N_MANA = [0x100c34, 0x1a1450, 0x2a1c74];
const WHITE = 0xffffff, CREAM = 0xfffbe2;
const MAGE = ["......k....", ".....kk....", "....kkk....", "....kkkk...", "...kkkkk...", ".kkkkkkkkk.", "...kkkkk...", "....kkk..o.", "...kkkkk.k.", "..kkkkkkkk.", "..kkkkk..k.", "...kkkk..k.", "..kkkkkk.k.", "..kkkkkk.k.", ".kkkkkkkkk."];
const FOE = [".k.....k.", ".kk...kk.", "..kkkkk..", "..kekek..", "..kkkkk..", "...kkk...", ".kkkkkkk.", "kkkkkkkkk", "k.kkkkk.k", "k.kkkkk.k", "...kkk...", "..kk.kk..", "..kk.kk..", "..k...k.."];
const halo = (T, cx, cy, r, cor) => T.each((x, y) => { const d = Math.hypot(x - cx, y - cy) / r; return d > 1 ? -1 : cor[Math.min(cor.length - 1, Math.floor((1 - d) * cor.length * 2))]; });
/** Vulto escuro na frente de um clarão. */
const mage = (T, x, y, glow, eye = CREAM) => { halo(T, x + 5, y + 7, 9, glow); T.sprite(x, y, MAGE, { k: INK, o: eye }); };
const CLOUD = [[4, 3, 4], [27, 3, 4.4], [10, 3, 4.6], [21, 3, 4.8], [15.5, 3.5, 5.2], [7, 5.5, 3], [25, 6, 3], [18.5, 6, 3]];
const STRIKE = [[21, 3], [13, 15], [18, 15], [13, 27]];
const ringOf = (n, cx, cy, rx, ry, half, fn, off = 0) => [...Array(n).keys()].map((i) => off + i * Math.PI * 2 / n).filter((a) => Math.sin(a) < -0.01 === (half === "back")).sort((a, b) => Math.sin(a) - Math.sin(b)).forEach((a, i) => fn(cx + Math.cos(a) * rx, cy + Math.sin(a) * ry, a, i));
/** As estacas: em fila, inclinadas para onde o golpe vai, cada vez maiores. [x, y do pé, x, y da ponta, largura] */
const STAKES = [[22, 29, 31, 17, 6], [13, 29, 28.5, 5, 9.5], [7, 29, 17, 12, 7], [2, 29, 8, 19, 5.5], [15, 31, 23, 21, 5]];
const gold = (T, pts, w = 1) => T.bolt(pts, w, GOLD[5], GOLD[3], -1);
const thick = (T, pts, w, near, far) => T.bolt(pts, w, CREAM, near, far);

export const ICONS = {
  mana(T) {
    T.bg(N_MANA, { cx: 18, cy: 14, r: 18, seed: 2 });
    for (const [x, y, a, l, w, k, q] of [[20, 18, 122, 14, 6, 0.8, 5], [13, 11, 156, 13, 6, 0.8, 2], [16, 15, 139, 21, 12, 0.82, 3], [17, 15, 139, 14, 5, 1.05, 3]]) T.flame(x, y, a, l, w, ARCANE, { hot: k, seed: q, ink: -1, lean: 0.12 });
    T.orb(18.5, 13, 7.2, ARCANE, { hot: 1.05 }); T.ring(18.5, 13, 10.6, 10.6, 1.3, VOLT.slice(2), { from: -0.9, gap: (a) => (Math.sin(a * 3 + 1) > -0.45 ? 1 : 0) });
    T.star(16, 10, 2, WHITE, ARCANE[5]); T.star(26, 24, 1, WHITE, ARCANE[4]); T.sparks(11, [ARCANE[4], VOLT[4], ARCANE[3]], { seed: 4 });
  },

  fogo(T) {
    T.bg(N_FIRE, { cx: 19, cy: 13, r: 19, seed: 3 });
    for (const [x, y, a, l, w, k, q] of [[20, 19, 118, 15, 8, 0.74, 4], [13, 10, 162, 14, 8, 0.74, 1], [17, 14, 140, 23, 15, 0.76, 2], [15, 13, 150, 15, 6, 0.95, 1], [19, 17, 130, 15, 6, 0.95, 4], [17, 15, 140, 17, 7, 1.05, 2]]) T.flame(x, y, a, l, w, FIRE, { hot: k, seed: q, ink: -1, lean: 0.12 });
    T.orb(19.5, 12, 7.4, FIRE.slice(2), { lx: 0.25, hot: 1.12, ink: FIRE[1] }); T.ring(19.5, 12, 10, 10, 1.1, FIRE.slice(1, 6), { from: -0.8, gap: (a) => (Math.cos(a + 0.8) > 0.1 ? 1 : 0) });
    T.sparks(11, [FIRE[5], FIRE[4], FIRE[3]], { seed: 9, dir: [-1, 1] });
  },
  fogo_q(T) {
    T.bg(N_FIRE, { cy: 18, r: 18, seed: 6 }); T.pool(16, 22, 13, 6, FIRE.slice(0, 5));
    ringOf(9, 16, 20, 12, 5, "back", (x, y, a, i) => T.flame(x, y, -90 + Math.cos(a) * 22, 13 + (i * 5) % 4, 6.5, FIRE, { seed: i + 2, hot: 0.92 }), 0.2);
    mage(T, 10.5, 9, [FIRE[3], FIRE[4], FIRE[5], FIRE[6]]);
    ringOf(9, 16, 23, 13, 5.5, "front", (x, y, a, i) => T.flame(x, y + 1, -90 + Math.cos(a) * 26, 8 + (i * 3) % 3, 6, FIRE.slice(1), { seed: i + 7, hot: 1.05 }));
    T.sparks(10, [FIRE[5], FIRE[4]], { seed: 3, box: [4, 2, 27, 14] });
  },
  fogo_e(T) {
    T.bg(N_FIRE, { cy: 22, r: 20, seed: 9 });
    for (const [x, h, w, s] of [[5, 20, 8, 1], [12, 25, 9, 3], [20, 24, 9, 5], [27, 21, 8, 2]]) T.flame(x, 27, -90, h, w, FIRE.slice(0, 6), { seed: s, hot: 0.78 });
    for (const [x, h, w, s] of [[8.5, 16, 8, 4], [16, 20, 9, 6], [24, 15, 8, 8]]) T.flame(x, 28, -90, h, w, FIRE.slice(1), { seed: s, hot: 0.98 });
    for (const [x, h, s] of [[4, 8, 3], [12, 9, 5], [20, 9, 7], [28, 8, 9]]) T.flame(x, 29, -90, h, 6.5, FIRE.slice(2), { seed: s, hot: 1.15, ink: FIRE[2] });
    T.each((x, y) => (y >= 29 ? (y === 29 && (x * 5) % 7 < 3 ? FIRE[4] : FIRE[0]) : -1)); T.sparks(9, [FIRE[5], FIRE[4]], { seed: 5, box: [4, 2, 27, 12] });
  },
  fogo_r(T) {
    T.bg(N_FIRE, { cx: 13, cy: 18, r: 20, seed: 5 });
    T.flame(13, 18, -46, 24, 19, FIRE, { hot: 0.7, seed: 1, lean: 0.1 }); T.flame(18, 20, -34, 17, 7, FIRE, { hot: 0.86, seed: 3 }); T.flame(11, 13, -60, 17, 7, FIRE, { hot: 0.86, seed: 6 }); T.flame(14, 17, -46, 18, 10, FIRE.slice(2), { hot: 0.98, seed: 4, ink: -1, lean: 0.1 });
    T.ring(12, 19.5, 8.4, 8.4, 1.8, FIRE.slice(3), { from: 2.3, gap: (a) => (Math.cos(a - 2.3) > -0.35 ? 1 : 0) }); T.rock(12, 19.5, 7.2, 4);
    T.sprite(6, 14, ["....y....", "...y...o.", ".oyo..o..", "o..yyo...", "....o.y..", "...o...yo", "..yo..o..", ".y...o...", "..o......"], { y: FIRE[6], o: FIRE[4] });
    T.rock(26, 24, 1.8, 2); T.dot(27, 22, FIRE[5]); T.dot(28, 21, FIRE[3]); T.dot(5, 6, FIRE[5]); T.dot(6, 5, FIRE[4]); T.dot(7, 4, FIRE[2]); T.sparks(8, [FIRE[5], FIRE[4], FIRE[3]], { seed: 12, dir: [1, -1] });
  },

  raio(T) {
    T.bg(N_VOLT, { cx: 15, cy: 15, r: 19, seed: 4 });
    const P = [[10, 17], [23, 8], [25, 24]]; P.forEach(([x, y], i) => T.each((a, b) => { const d = Math.hypot(a - x, b - y); return d < (i ? 4.4 : 5.4) ? VOLT[d < 3.4 ? 2 : 1] : -1; }));
    T.bolt([[1, 10], [5, 9], [5, 13], P[0]], 1.4, GOLD[5], GOLD[3], VOLT[2]); T.bolt([P[0], [14, 11], [16, 15], [19, 8], P[1]], 1.4, GOLD[5], GOLD[3], VOLT[2]); T.bolt([P[1], [27, 13], [22, 16], [26, 19], P[2]], 1.4, GOLD[5], GOLD[3], VOLT[2]);
    gold(T, [P[0], [8, 22], [11, 24], [8, 29]], 0.6); P.forEach(([x, y], i) => { T.orb(x, y, i ? 2.3 : 3, GOLD.slice(2), { hot: 1.2, ink: VOLT[3] }); T.star(x, y, i ? 4 : 5, CREAM, GOLD[3]); }); T.sparks(10, [VOLT[4], GOLD[3], VOLT[3]], { seed: 8 });
  },
  raio_q(T) {
    T.bg(N_VOLT, { cy: 22, r: 19, seed: 8 }); T.floor(25, [0x1a1030, 0x33204e, 0x553a78], 2); T.pool(14, 27, 12, 3.6, [VOLT[1], VOLT[2], VOLT[3], GOLD[3], GOLD[4], GOLD[5]]);
    gold(T, [[17, 14], [23, 17], [22, 20], [26, 22]], 0.5); gold(T, [[15, 11], [9, 14], [10, 17], [6, 19]], 0.5); thick(T, STRIKE, 2, GOLD[3], VOLT[3]);
    T.cloud(CLOUD, VOLT.slice(0, 5), { ly: 1 });
    for (const [x, y] of [[8, 22], [6, 20], [24, 22], [26, 19], [11, 20], [21, 21]]) { T.dot(x, y, GOLD[4]); T.dot(x + (x < 16 ? 1 : -1), y + 1, GOLD[2]); } T.sparks(7, [VOLT[4], VOLT[3]], { seed: 4, box: [4, 10, 27, 22] });
  },
  raio_e(T) {
    T.bg(N_VOLT, { r: 19, seed: 11 }); T.orb(16, 16, 8.2, VOLT, { marks: 0.3, seed: 2, hot: 1.02 }); T.ring(16, 16, 11, 11, 1.2, VOLT.slice(1, 6), { gap: (a) => (Math.sin(a * 4 + 0.5) > -0.6 ? 1 : 0) });
    for (const p of [[[20, 9], [22, 6], [20, 4], [23, 2]], [[8, 13], [5, 12], [4, 8], [2, 8]], [[24, 18], [27, 19], [27, 23], [30, 23]], [[12, 23], [10, 26], [12, 28], [9, 30]]]) gold(T, p, 0.3);
    T.bolt([[10, 18], [14, 14], [17, 18], [21, 14]], 0.5, GOLD[5], GOLD[3], -1); T.star(12, 11, 1, WHITE, VOLT[5]); T.sparks(10, [GOLD[3], VOLT[4]], { seed: 6 });
  },
  raio_r(T) {
    T.bg(N_VOLT, { cy: 14, r: 20, seed: 13 }); T.floor(27, [0x1a1030, 0x33204e, 0x553a78], 5);
    gold(T, [[7, 11], [5, 17], [8, 18], [6, 27]], 0.8); gold(T, [[25, 11], [27, 16], [24, 18], [26, 27]], 0.8); T.pool(16, 27, 8, 2.4, [VOLT[2], VOLT[3], GOLD[3], GOLD[5]]); thick(T, [[18, 10], [13, 19], [18, 19], [14, 27]], 1.7, GOLD[3], VOLT[3]);
    T.shape((x, y) => { const dx = (x - 16) / 14, dy = (y - 8) / 5.8, d = Math.hypot(dx, dy); if (d > 1 + 0.06 * Math.sin(x * 2.1)) return; const s = Math.sin(Math.atan2(dy, dx) * 2 - d * 9 + 0.6); return d < 0.2 ? GOLD[4] : d < 0.32 ? VOLT[5] : s > 0.5 ? VOLT[4] : s > -0.1 ? VOLT[3] : s > -0.65 ? VOLT[2] : VOLT[1]; });
    T.sparks(9, [GOLD[3], VOLT[4]], { seed: 7, box: [3, 15, 28, 26] });
  },

  gelo(T) {
    T.bg(N_ICE, { cx: 18, cy: 14, r: 20, seed: 3 });
    for (const [x, y] of [[4, 28], [7, 25], [3, 25], [6, 28], [2, 14], [4, 13], [16, 29], [18, 28]]) { T.dot(x, y, ICE[2]); T.dot(x + 1, y - 1, ICE[3]); }
    T.shard(6, 14, 19, 3, 5.4); T.shard(18, 28, 29, 16, 5.4); T.shard(6, 26, 27, 5, 8); T.star(27, 5, 3, WHITE, ICE[4]); T.sparks(12, [ICE[5], ICE[3], ICE[4]], { seed: 6, dir: [-1, 1] });
  },
  gelo_q(T) {
    T.bg(N_ICE, { cx: 18, cy: 18, r: 19, seed: 7 }); for (const s of STAKES) T.shard(...s);
    T.each((x, y) => (y >= 28 + (Math.sin(x * 1.1) > 0.2 ? 0 : 1) ? (y === 28 || (x * 3) % 5 === 0 ? ICE[6] : ICE[4]) : -1)); T.star(28, 5, 2, WHITE, ICE[4]); T.sparks(10, [ICE[5], ICE[3]], { seed: 9, box: [3, 3, 28, 20] });
  },
  gelo_e(T) {
    T.bg(N_ICE, { r: 20, seed: 12 });
    T.each((x, y) => { const dx = x - 15.5, dy = y - 15.5, d = Math.hypot(dx, dy); if (d < 10.6 || d > 15.5) return; const s = Math.sin(Math.atan2(dy, dx) * 3 + d * 0.62); return s > 0.72 ? ICE[5] : s > 0.3 ? ICE[3] : s > -0.1 ? ICE[2] : s > -0.45 ? ICE[1] : INK; });
    const big = []; for (let y = 0; y < 17; y++) { let r = ""; for (let x = 0; x < 17; x++) { const a = x - 8, b = y - 8, on = (a === 0 && Math.abs(b) <= 8) || (Math.abs(b) * 7 >= Math.abs(a) * 4 - 3 && Math.abs(b) * 7 <= Math.abs(a) * 4 + 3 && Math.abs(a) <= 7) || (Math.abs(a) === Math.abs(b) - 4 && Math.abs(b) <= 7 && Math.abs(b) >= 5) || (Math.abs(a) === 4 && Math.abs(b) <= 1 && b !== 0) || (Math.abs(a) >= 5 && Math.abs(a) <= 7 && Math.abs(b) === 1 && Math.abs(a) !== 6) || (Math.abs(a) === 4 && Math.abs(b) >= 3 && Math.abs(b) <= 5); r += on ? (Math.abs(a) + Math.abs(b) < 4 ? "w" : b < 0 ? "a" : "b") : "."; } big.push(r); }
    T.shape((x, y) => { const k = big[y - 7]?.[x - 7]; return k && k !== "." ? { w: WHITE, a: ICE[5], b: ICE[4] }[k] : undefined; }); T.sparks(8, [ICE[6], ICE[4]], { seed: 3 });
  },
  gelo_r(T) {
    T.bg(N_ICE, { r: 20, seed: 15 }); T.ring(15.5, 15.5, 10, 10, 1.2, ICE.slice(3, 6));
    for (let i = 0; i < 8; i++) { const a = (i + 0.5) * Math.PI / 4; T.shard(15.5 + Math.cos(a) * 3, 15.5 + Math.sin(a) * 3, 15.5 + Math.cos(a) * 12.5, 15.5 + Math.sin(a) * 12.5, 4.4, [ICE[1], ICE[2], ICE[2], ICE[3], ICE[3], ICE[4]], { belly: 0.2, ink: ICE[0] }); } for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2; T.shard(15.5 + Math.cos(a) * 2, 15.5 + Math.sin(a) * 2, 15.5 + Math.cos(a) * 15, 15.5 + Math.sin(a) * 15, 5.4, ICE, { ink: ICE[0] }); }
    T.orb(15.5, 15.5, 3.4, [ICE[4], ICE[5], WHITE], { lx: 0, ly: 0, hot: 1.1, ink: ICE[3] }); T.sparks(8, [ICE[5], ICE[3]], { seed: 2 });
  },

  plasma_ataque(T) {
    T.bg(N_PLASMA, { cx: 18, cy: 14, r: 19, seed: 5 }); for (const [x, y, a, l, w, k, q] of [[20, 19, 118, 14, 8, 0.7, 5], [13, 11, 162, 13, 8, 0.7, 2], [17, 15, 140, 23, 15, 0.74, 2], [15, 14, 150, 14, 5, 0.95, 2], [19, 18, 130, 14, 5, 0.95, 5], [17, 16, 140, 16, 7, 1, 2]]) T.flame(x, y, a, l, w, PLASMA, { hot: k, seed: q, ink: -1, lean: 0.12 });
    T.orb(19, 13, 7, PLASMA, { hot: 1.08, marks: 0.24, seed: 1 }); T.ring(19, 13, 9.4, 9.4, 1, PLASMA.slice(3, 7), { from: -0.8, gap: (a) => (Math.cos(a + 0.8) > -0.1 && Math.sin(a * 6) > -0.5 ? 1 : 0) }); for (const p of [[[26, 9], [28, 9], [27, 6], [29, 4]], [[25, 18], [27, 19], [26, 22], [29, 24]], [[14, 6], [12, 5], [13, 3], [10, 2]]]) gold(T, p, 0.1); T.bolt([[15, 15], [18, 11], [20, 15], [23, 11]], 0.1, WHITE, GOLD[4], -1); T.sparks(10, [PLASMA[5], PLASMA[3], VOLT[4]], { seed: 6 });
  },
  plasma_raio(T) {
    T.bg(N_PLASMA, { cy: 21, r: 19, seed: 8 }); T.floor(27, [0x200a30, 0x44124e, 0x7a1a60], 3);
    for (const [x, h, s] of [[5, 15, 1], [11, 12, 4], [21, 12, 3], [27, 16, 6]]) T.flame(x, 27, -90 + (x - 16) * 1.2, h, 7, PLASMA, { seed: s, hot: 0.86 }); T.pool(16, 27, 9, 3, PLASMA.slice(2)); thick(T, STRIKE, 2, PLASMA[5], PLASMA[3]);
    for (const [x, s] of [[8, 2], [24, 5]]) T.flame(x, 29, -90, 8, 6.5, PLASMA.slice(1), { seed: s, hot: 1.05 }); T.cloud(CLOUD, PLASMA.slice(0, 5), { ly: 1 }); T.sparks(8, [PLASMA[5], VOLT[4]], { seed: 5, box: [4, 9, 27, 20] });
  },
  plasma_fogo(T) {
    T.bg(N_PLASMA, { r: 20, seed: 12 }); for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6 + 0.2; T.flame(15.5 + Math.cos(a) * 8.5, 15.5 + Math.sin(a) * 8.5, a * 57.3 + 34, 8 + (i % 3), 5.4, PLASMA.slice(0, 6), { seed: i, hot: 0.95 }); }
    T.each((x, y) => (Math.hypot(x - 15.5, y - 15.5) < 9 ? INK : -1)); T.ring(15.5, 15.5, 9.3, 9.3, 2.2, PLASMA.slice(3), { from: -2.2 }); mage(T, 10.5, 8.5, [PLASMA[2], PLASMA[3], PLASMA[4], PLASMA[5], PLASMA[6]], WHITE);
    for (const p of [[[22, 8], [25, 7], [24, 4], [28, 3]], [[9, 23], [6, 24], [7, 27], [3, 28]]]) gold(T, p, 0.6); T.sparks(8, [PLASMA[5], VOLT[4]], { seed: 4 });
  },
  plasma(T) {
    T.bg(N_PLASMA, { cx: 10, cy: 22, r: 24, seed: 15 });
    T.each((x, y) => { const u = (x - 8 - (y - 23)) * 0.7071, v = Math.abs((x - 8 + y - 23) * 0.7071) + 0.5 * Math.sin(u * 1.1); if (u < 0 || v > 5.2) return; return v < 1.1 ? CREAM : v < 2 ? PLASMA[6] : v < 3 ? PLASMA[4] : v < 4 ? PLASMA[3] : v < 4.7 ? PLASMA[2] : PLASMA[1]; });
    const p = (u, v) => [8 + (u + v) * 0.7071, 23 + (-u + v) * 0.7071]; for (const k of [1, -1]) for (let u = 6; u < 34; u += 0.5) { const q = p(u, k * 5.6 * Math.sin(u * 0.42)); if (Math.cos(u * 0.42) * k > -0.2) T.dot(q[0], q[1], k > 0 ? GOLD[4] : VOLT[5]); }
    T.orb(8.5, 22.5, 5.8, PLASMA.slice(2), { hot: 1.15 }); T.ring(8.5, 22.5, 7.6, 7.6, 1, PLASMA.slice(2, 7), { from: 2.3, gap: (a) => (Math.cos(a - 2.3) > -0.3 ? 1 : 0) }); T.sparks(12, [PLASMA[5], PLASMA[3], VOLT[4]], { seed: 3, dir: [1, -1] });
  },

  vapor_ataque(T) {
    T.bg(N_TRUE, { cx: 14, cy: 18, r: 22, seed: 4 }); T.shard(12, 14, 17, 2, 5, LILAC); T.shard(18, 20, 30, 15, 5, LILAC); T.shard(13, 18, 28, 3, 7.4, LILAC);
    T.flame(5, 27, -66, 19, 7, TRUE, { seed: 2, hot: 0.86 }); T.flame(5, 27, -22, 19, 7, TRUE, { seed: 4, hot: 0.86 }); T.flame(4, 28, -45, 21, 11, TRUE, { seed: 3, hot: 0.98, lean: 0.08 });
    T.star(28, 3, 2, WHITE, LILAC[4]); T.sparks(6, [LILAC[5], LILAC[3]], { seed: 5, box: [18, 3, 28, 24] }); T.sparks(6, [TRUE[7], TRUE[5]], { seed: 8, box: [3, 6, 27, 28] });
  },
  vapor_fogo(T) {
    T.bg(N_TRUE, { cy: 18, r: 19, seed: 7 }); T.pool(16, 22, 13, 6, [TRUE[0], TRUE[1], TRUE[2]]); for (const [x, y, u, v] of [[8, 19, 4, 6], [24, 19, 28, 6], [12, 17, 10, 4], [20, 17, 22, 4]]) T.shard(x, y, u, v, 4.8, LILAC);
    for (const [x, s] of [[6, 1], [26, 3]]) T.flame(x, 22, -90 + (x - 16), 13, 6, TRUE, { seed: s, hot: 0.95 }); mage(T, 10.5, 9, [LILAC[1], LILAC[2], LILAC[3], LILAC[4], LILAC[5]]);
    for (const [x, y, h, s] of [[4, 26, 9, 4], [28, 26, 9, 6], [10, 28, 9, 7], [22, 28, 9, 2], [16, 30, 8, 5]]) T.flame(x, y, -90 + (x - 16) * 1.4, h, 6.4, TRUE.slice(1), { seed: s, hot: 1.05 }); T.sparks(8, [LILAC[5], TRUE[6]], { seed: 6, box: [4, 2, 27, 14] });
  },
  vapor_gelo(T) {
    T.bg(N_TRUE, { cx: 18, cy: 19, r: 20, seed: 9 }); for (const s of STAKES) T.shard(...s, LILAC);
    for (const [x, h, w, s] of [[4, 11, 6, 1], [11, 15, 6.5, 3], [19, 14, 6.5, 5], [26, 10, 6, 2]]) T.flame(x, 28, -62, h, w, TRUE, { seed: s, hot: 0.95 }); for (const [x, s] of [[6, 4], [14, 6], [23, 8]]) T.flame(x, 30, -66, 9, 7, TRUE.slice(3), { seed: s, hot: 1.05, ink: TRUE[1] });
    T.star(28, 5, 2, WHITE, LILAC[4]); T.sparks(9, [TRUE[7], LILAC[4], TRUE[5]], { seed: 4, box: [3, 3, 28, 18] });
  },
  vapor(T) {
    T.bg(N_TRUE, { cy: 18, r: 20, seed: 13 }); T.flame(16, 27, -90, 27, 17, TRUE.slice(0, 4), { seed: 1, hot: 0.95, lean: 0.12 }); T.flame(16, 27, -90, 20, 9.5, TRUE.slice(3), { seed: 1, hot: 1.02, lean: 0.12, ink: TRUE[3] });
    T.shard(9, 29, 4, 13, 6, LILAC); T.shard(23, 29, 28, 12, 6, LILAC); T.shard(12, 30, 10, 20, 5, LILAC); T.shard(20, 30, 22, 20, 5, LILAC); T.shard(4, 30, 1, 21, 4.4, LILAC); T.shard(28, 30, 31, 21, 4.4, LILAC); T.shard(16, 31, 16, 23, 4.6, LILAC); T.sparks(9, [TRUE[7], LILAC[4], TRUE[4]], { seed: 9, box: [3, 3, 28, 18] });
  },

  tormenta_ataque(T) {
    T.bg(N_STORM, { r: 20, seed: 5 }); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; T.shard(15.5 + Math.cos(a) * 7, 15.5 + Math.sin(a) * 7, 15.5 + Math.cos(a + 0.55) * 14.6, 15.5 + Math.sin(a + 0.55) * 14.6, 5, ICE, { belly: 0.15 }); }
    T.each((x, y) => (Math.hypot(x - 15.5, y - 15.5) < 9.4 ? INK : -1)); T.ring(15.5, 15.5, 8, 8, 1.9, STORM.slice(2), { from: -2.3 }); T.each((x, y) => { const d = Math.hypot(x - 15.5, y - 15.5); return d < 6.4 ? (Math.sin(Math.atan2(y - 15.5, x - 15.5) * 3 + d) > 0 ? STORM[1] : STORM[0]) : -1; });
    T.bolt([[7, 21], [13, 14], [17, 18], [24, 10]], 1.3, GOLD[5], GOLD[3], -1); T.orb(15.5, 15.5, 2.4, STORM.slice(4), { hot: 1.2, ink: STORM[3] }); T.sparks(8, [STORM[4], GOLD[3]], { seed: 2 });
  },
  tormenta_gelo(T) {
    T.bg(N_STORM, { cy: 18, r: 19, seed: 8 }); T.pool(16, 26, 13, 4, STORM.slice(0, 5)); T.shard(8, 24, 12, 6, 4.6); T.shard(24, 24, 20, 6, 4.6); halo(T, 16, 18, 9, STORM.slice(1, 6)); T.sprite(12, 12, FOE, { k: INK, e: 0xff4a4a });
    gold(T, [[5, 10], [9, 7], [13, 10], [18, 7], [22, 10], [27, 7]], 0.3); gold(T, [[4, 22], [9, 24], [13, 22], [19, 24], [23, 21], [28, 23]], 0.3);
    T.shard(3, 30, 9, 9, 6.8); T.shard(29, 30, 23, 9, 6.8); T.shard(16, 31, 16, 25, 4.4); T.shard(8, 31, 12, 24, 4); T.shard(24, 31, 20, 24, 4); T.sparks(7, [STORM[4], GOLD[3]], { seed: 3, box: [5, 2, 27, 20] });
  },
  tormenta_raio(T) {
    T.bg(N_STORM, { cy: 21, r: 19, seed: 11 }); T.floor(27, [0x0a2030, 0x123c4c, 0x1c6470], 2); T.shard(10, 27, 5, 13, 5.4); T.shard(22, 27, 27, 13, 5.4); T.pool(16, 27, 10, 3, [STORM[2], STORM[3], STORM[4], STORM[5]]);
    thick(T, STRIKE, 2, GOLD[3], STORM[3]); T.shard(5, 30, 2, 20, 5); T.shard(27, 30, 30, 20, 5); T.shard(11, 31, 9, 23, 4.6); T.shard(21, 31, 23, 23, 4.6); T.cloud(CLOUD, STORM.slice(0, 5), { ly: 1 }); T.sparks(8, [STORM[4], GOLD[3]], { seed: 5, box: [4, 9, 27, 22] });
  },
  tormenta(T) {
    T.bg(N_STORM, { cy: 13, r: 20, seed: 14 }); T.pool(16, 28, 8, 2, [STORM[1], STORM[2], STORM[4]]);
    T.shape((x, y) => { const k = (28 - y) / 23; if (k < 0 || k > 1.04) return; const h = 1.6 + 11.6 * k ** 1.25, cx = 16 + 1.8 * Math.sin(y / 3.6), v = (x - cx) / h; if (Math.abs(v) > 1) return; const s = Math.sin((y + v * 2.2 + Math.sqrt(1 - v * v) * 1.6) * 1.75); const l = (s > 0.45 ? 5 : s > -0.1 ? 4 : s > -0.7 ? 3 : 2) - (v > 0.35 ? 1 : 0) - (v > 0.75 ? 1 : 0); return STORM[Math.max(1, l)]; });
    T.shape((x, y) => { const d = Math.hypot((x - 16.6) / 13.2, (y - 5) / 2.9); return d > 1 ? undefined : d > 0.72 ? STORM[5] : d > 0.5 ? STORM[2] : STORM[0]; }); T.bolt([[23, 7], [18, 14], [21, 15], [16, 21], [18, 22], [16, 28]], 0.3, GOLD[5], GOLD[3], -1, { ink: STORM[1] });
    for (const [x, y, u, v] of [[4, 17, 8, 13], [27, 19, 24, 15], [8, 25, 11, 22], [25, 27, 22, 24]]) T.shard(x, y, u, v, 3); T.sparks(8, [STORM[4], ICE[5]], { seed: 7 });
  },
};
