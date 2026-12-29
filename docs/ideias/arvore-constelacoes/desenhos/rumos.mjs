import { writeFileSync } from "node:fs";
import { Grade, enlarge, png, ARCANE, FIRE, GOLD, ICE, INK, PLASMA, STORM, TRUE, VOLT } from "../../../../tools/icones/pixel.mjs";
const W = 0xffffff, CREAM = 0xfffbe2, BONE = [0x2a1830, 0x5e4258, 0x9a7c80, 0xcdb49c, 0xefe0bc, 0xfffbe6];
const jag = (x, y, deg, len, s = 1) => { const a = deg * Math.PI / 180, ux = Math.cos(a), uy = Math.sin(a), k = s % 2 ? 1 : -1, w = Math.min(2.6, len * .2); return [[x, y], [x + ux * len * .38 - uy * w * k, y + uy * len * .38 + ux * w * k], [x + ux * len * .5 + uy * w * k, y + uy * len * .5 - ux * w * k], [x + ux * len, y + uy * len]]; };
const zap = (T, x, y, d, l, w, s) => T.bolt(jag(x, y, d, l, s), w > 5 ? 1.5 : w > 3.5 ? .9 : .3, GOLD[5], GOLD[3], VOLT[3], { ink: -1 });
const sh = (T, x, y, d, l, w, c) => { const a = d * Math.PI / 180; T.shard(x, y, x + Math.cos(a) * l, y + Math.sin(a) * l, w * .82, c); };
const MAG = [0x1c1458, 0x3427a4, 0x5a4df0, 0x6ea6fc, 0xb8d8ff, 0xeaf6ff, 0xffffff];
const E = {
  fogo: { bg: [0x1c0a1e, 0x2e0f28, 0x4a1432], r: FIRE, sp: [FIRE[5], FIRE[4], FIRE[3]], bone: [FIRE[0], FIRE[1], 0xc8622e, 0xf4a24a, 0xffdc8c, 0xfff6d8], boot: [FIRE[0], 0x5a1420, 0x9a2424, 0xd6452a, 0xff8a3c], s: (T, x, y, d, l, w, i, hot = 1) => T.flame(x, y, d, l, w, FIRE.slice(hot > 1 ? 1 : 0), { seed: i + 1, hot }) },
  raio: { bg: [0x150a2c, 0x210f46, 0x341866], r: VOLT, orb: GOLD, sp: [VOLT[4], GOLD[3], VOLT[3]], bone: [VOLT[0], VOLT[1], VOLT[3], VOLT[4], VOLT[5], VOLT[6]], boot: [VOLT[0], VOLT[1], VOLT[2], VOLT[3], VOLT[4]], s: (T, x, y, d, l, w, i) => zap(T, x, y, d, l * 1.05, w, i) },
  gelo: { bg: [0x0e0e30, 0x141a4a, 0x1c2c6c], r: ICE, sp: [ICE[5], ICE[3], ICE[4]], bone: [ICE[0], ICE[1], ICE[3], ICE[4], ICE[5], W], boot: [ICE[0], ICE[1], ICE[2], ICE[3], ICE[4]], s: (T, x, y, d, l, w) => sh(T, x, y, d, l, w, ICE) },
  mana: { bg: [0x100c34, 0x1a1450, 0x2a1c74], r: ARCANE, sp: [ARCANE[4], VOLT[4], ARCANE[3]], bone: [ARCANE[0], 0x3a34a0, 0x7a7ae0, 0xaab8fa, 0xdce6ff, W], boot: [ARCANE[0], 0x2a2488, 0x4a3cc8, 0x7a62f0, 0xb09cff], s: (T, x, y, d, l, w, i) => i % 2 ? T.flame(x, y, d, l, w, VOLT.slice(1), { seed: i, hot: .95 }) : T.flame(x, y, d, l, w, ARCANE, { seed: i, hot: 1 }) },
  plasma: { bg: [0x1a0828, 0x2c0c3c, 0x480f50], r: PLASMA, sp: [PLASMA[5], PLASMA[3], GOLD[3]], bone: [PLASMA[0], PLASMA[1], PLASMA[3], PLASMA[4], PLASMA[6], PLASMA[7]], boot: [PLASMA[0], PLASMA[1], PLASMA[2], PLASMA[3], PLASMA[4]], s: (T, x, y, d, l, w, i, hot = 1) => i % 3 === 2 ? T.bolt(jag(x, y, d, l, i), .6, GOLD[5], GOLD[3], PLASMA[2]) : T.flame(x, y, d, l, w, PLASMA, { seed: i, hot }) },
  vapor: { bg: [0x100c30, 0x181650, 0x2a1c5a], r: TRUE, orb: TRUE.slice(4), sp: [FIRE[5], ICE[4], FIRE[4]], bone: [TRUE[0], TRUE[1], TRUE[2], TRUE[3], ICE[5], W], boot: [TRUE[0], TRUE[1], TRUE[2], TRUE[3], ICE[5]], s: (T, x, y, d, l, w, i, hot = 1) => i % 2 ? sh(T, x, y, d, l, w, ICE) : T.flame(x, y, d, l, w, TRUE, { seed: i + 1, hot }) },
  tormenta: { bg: [0x081a2a, 0x0c2a3c, 0x104250], r: STORM, sp: [STORM[4], GOLD[3], ICE[5]], bone: [STORM[0], STORM[1], STORM[3], STORM[4], STORM[5], W], boot: [STORM[0], STORM[1], STORM[2], STORM[3], STORM[4]], s: (T, x, y, d, l, w, i) => i % 2 ? T.bolt(jag(x, y, d, l, i), .7, GOLD[5], GOLD[3], STORM[2]) : sh(T, x, y, d, l, w, [STORM[1], STORM[1], STORM[2], STORM[3], STORM[4], STORM[5], W]) },
};
const hi = (r, n) => r.slice(Math.max(0, r.length - n));
const SKULL = [".....dcbbbbcd.....","...dcbbbbbbbbcd...","..dbbabbbbbbbbcd..",".dbbaabbbbbbkbbcd.",".cbbabbbbbbkbbbcd.",".cbbbbbbbbbbkbbcd.",".ckkcbbbbbbbbckkd.",".ckkkkcbbbbckkkkd.",".ckkkkkcbbckkkkkd.",".ckkokkkcckkkokkd.",".dkkookkcckkookkd.","..ckkkkkbbkkkkkd..","..dcckkcbbckkcce..","..edcccckkccccde..","...eddckkkkcdde...","....dbbcbbcbbd....","....kbkbkkbkbk....","....kkkkkkkkkk....","....dkbkbbkbkd....","....edcbccbcde....",".....eeddddee....."];
const BOOT = [".gGGGGGg........",".gHGGGGg........","..abbccd........","..abbbcd........","..abbbcd........","..abbbcd........","..aabbcd........","..gGHGgg........","..abbbbcd.......","..aabbbbcd......",".aabbbbbbccd....",".aabbbbbbbbccd..",".abbbbbaaabbbcd.",".abbbbbbbaabbbcd",".bccccccccccccdd","gGGGGGGGGGGGGGGg","gggg..gggggggggg"];
export const DRAW = {
  ataque(T, e, k) { // o cajado disparando
    T.bg(e.bg, { cx: 17, cy: 14, r: 20, seed: 3 });
    const S = [[-88, 12, 6], [-45, 15, 8], [-2, 12, 6]]; S.forEach(([d, l, w], i) => { const a = d * Math.PI / 180; e.s(T, 17 + Math.cos(a) * 3.5, 14.5 + Math.sin(a) * 3.5, d, l, w, k === "vapor" ? i : k === "tormenta" ? i : k === "plasma" ? [0, 3, 1][i] : k === "mana" ? [1, 2, 3][i] : i, 1); });
    T.shape((x, y) => { const u = (x - 3 - (y - 30)) * .7071, v = (x - 3 + y - 30) * .7071 + .5 * Math.sin(u * .7); if (u < 0 || u > 17 || Math.abs(v) > 1.6) return; return Math.floor(u) % 6 === 5 ? GOLD[v < 0 ? 4 : 2] : v < -.5 ? 0xb07a58 : v < .6 ? 0x7a4a3e : 0x4a2834; });
    T.shape((x, y) => { const dx = x - 16, dy = y - 15.5, d = Math.hypot(dx, dy), a = Math.atan2(dy, dx); if (d < 4.9 || d > 7.2) return; const q = Math.abs(((a - 2.356 + Math.PI * 3) % (Math.PI * 2)) - Math.PI); return q < 1.75 - (d - 4.9) * .08 ? (d < 5.8 ? GOLD[4] : dx + dy < 0 ? GOLD[3] : GOLD[1]) : undefined; });
    T.orb(16, 15.5, 4.4, hi(e.orb || e.r, 5), { hot: 1.18 }); T.star(15, 14, 1, W, hi(e.r, 2)[0]); T.sparks(9, e.sp, { seed: 5, dir: [1, -1] });
  },
  dash(T, e, k) { // a bota que deixa rastro
    T.bg(e.bg, { cx: 14, cy: 18, r: 20, seed: 6 });
    [[15, 24, 178, 13, 6], [15, 27, 176, 11, 4]].forEach(([x, y, d, l, w], i) => e.s(T, x, y, d, l, w, i + (k === "plasma" ? 1 : 0), .95));
    const b = e.boot; T.each((x, y) => 0 > 1 ? 0 : -1); const M = { a: b[4], b: b[3], c: b[2], d: b[1], k: b[0], g: GOLD[1], G: GOLD[3], H: GOLD[5] };
    T.shape((x, y) => { const c = BOOT[y - 7]?.[x - 14]; return c && c !== "." ? M[c] : undefined; });
    [[14.5, 17, 236, 12, 5], [14.5, 19, 208, 12, 5.4]].forEach(([x, y, d, l, w]) => sh(T, x, y, d, l, w, [b[1], b[2], b[3], hi(e.r, 3)[0], hi(e.r, 3)[1], W]));
    T.pool(20, 28, 9, 1.6, [e.bg[2], hi(e.r, 5)[0], hi(e.r, 5)[1]]); [[28, 5, 5], [29, 11, 4], [27, 15, 3]].forEach(([x, y, l]) => { for (let i = 0; i < l; i++) T.dot(x - i, y, i < 1 ? W : hi(e.r, 4)[Math.max(0, 2 - (i >> 1))]); }); T.sparks(7, e.sp, { seed: 9, dir: [-1, 0] });
  },
  area(T, e0, k) { const e = k === 'raio' ? { ...e0, s: (T, x, y, d, l, w, i) => (w < 5.5 && i % 2 ? 0 : zap(T, x, y, d, l, w > 8 ? 6 : w > 5.6 ? 3 : 2, i)) } : e0; // onda que se abre no chao
    T.bg(e.bg, { cx: 16, cy: 19, r: 20, seed: 8 }); T.pool(16, 21, 15, 8.4, [e.bg[1], e.bg[2], hi(e.r, 7)[0], hi(e.r, 7)[1]]);
    const R = (rx, ry, w, n) => T.ring(16, 21, rx, ry, w, hi(e.r, n), { from: 1.5 }); const N = 10, P = [...Array(N).keys()].map(i => (i + .5) * Math.PI * 2 / N);
    P.filter(a => Math.sin(a) < 0).sort((a, b) => Math.sin(a) - Math.sin(b)).forEach((a, i) => e.s(T, 16 + Math.cos(a) * 12, 20 + Math.sin(a) * 6.4, -90 + Math.cos(a) * 42, 10, 5.4, i, .85));
    R(13.5, 7.4, 1.5, 4); R(8.5, 4.6, 1.4, 5);
    [[12.5, 21, -112, 13, 6], [19.5, 21, -68, 13, 6], [16, 23, -90, 21, 9]].forEach(([x, y, d, l, w], i) => e.s(T, x, y, d, l, w, k === "vapor" ? [1, 3, 0][i] : k === "tormenta" ? [0, 2, 1][i] : i * 3, 1)); T.pool(16, 22.4, 5, 2.4, [hi(e.orb || e.r, 4)[1], hi(e.orb || e.r, 3)[1], W]);
    P.filter(a => Math.sin(a) > 0).sort((a, b) => Math.sin(a) - Math.sin(b)).forEach((a, i) => e.s(T, 16 + Math.cos(a) * 12.4, 22 + Math.sin(a) * 7, -90 + Math.cos(a) * 48, 7.5, 5, i, 1.05)); T.sparks(8, e.sp, { seed: 4, box: [3, 2, 28, 14] });
  },
  velocidade(T, e, k) { // ampulheta com o elemento dentro
    T.bg(e.bg, { cx: 16, cy: 16, r: 19, seed: 11 }); T.ring(16, 16, 13.6, 13.6, 1.6, hi(e.r, 5), { from: -.8, gap: a => Math.sin(a * 2 + .5) > -.35 ? 1 : 0 });
    [[24.5, 25.8, 200], [7.5, 6.2, 20]].forEach(([x, y, d]) => { for (const q of [-38, 38]) { const a = (d + 180 + q + 85) * Math.PI / 180; for (let i = 0; i < 4; i++) T.dot(x - Math.cos(a) * i, y - Math.sin(a) * i, hi(e.r, 2)[0]); } });
    const half = y => { const t = Math.abs(y - 16); return t > 9.4 ? -1 : t < 1.2 ? 1.1 : 1.1 + 6 * Math.min(1, (t - 1) / 4.6) ** .8; }, S = hi(e.orb || e.r, 5);
    T.shape((x, y) => { const h = half(y), v = x - 16; if (h < 0 || Math.abs(v) > h) return; const edge = Math.abs(v) > h - 1; if (y < 16) { const fill = y > 10.4 + Math.abs(v) * .16; return fill ? S[Math.max(0, Math.min(4, 3 - Math.floor((v + 5) / 3.4) + (y < 12 ? 1 : 0)))] : edge ? 0xbfd0f0 : v < -2 ? 0x55608e : 0x272a52; } const top = 24.8 - (6 - Math.abs(v)) * .85; if (Math.abs(v) < .8 && y < top) return S[4]; return y > top ? S[Math.max(0, Math.min(4, 3 - Math.floor((v + 5) / 3.4) + (y < top + 1.3 ? 1 : 0)))] : edge ? 0xbfd0f0 : v < -2 ? 0x55608e : 0x272a52; });
    for (const x0 of [7, 24]) T.shape((x, y) => y > 5 && y < 27 && (x === x0 || x === x0 + 1) ? (x === x0 ? (y % 7 === 2 ? GOLD[5] : GOLD[3]) : GOLD[1]) : undefined);
    for (const y0 of [3, 26]) T.shape((x, y) => { if (y < y0 || y > y0 + 2 || x < 5 + (y0 === 3 ? (y === 3 ? 1 : 0) : (y === 28 ? 1 : 0)) || x > 27 - (y0 === 3 ? (y === 3 ? 1 : 0) : (y === 28 ? 1 : 0))) return; return y === y0 ? (x < 14 ? GOLD[5] : GOLD[4]) : y === y0 + 1 ? ((x - 5) % 5 === 2 ? hi(e.r, 3)[1] : GOLD[3]) : GOLD[1]; });
    [[5, 30, -100, 8, 5], [27, 30, -80, 8, 5], [9.5, 31, -92, 5, 4], [22.5, 31, -88, 5, 4]].forEach(([x, y, d, l, w], i) => e.s(T, x, y, d, l, w, i, 1.05)); T.star(12, 8, 1, W, 0xbfd0f0); T.sparks(7, e.sp, { seed: 7 });
  },
  dano(T, e, k) { // a caveira tomada pelo elemento
    T.bg(e.bg, { cx: 16, cy: 14, r: 20, seed: 14 });
    [[6, 18, -132, 12, 7], [26, 18, -48, 12, 7], [9, 12, -112, 12, 7.5], [23, 12, -68, 12, 7.5], [16, 11, -90, 11, 8], [5, 24, -160, 7, 5], [27, 24, -20, 7, 5]].forEach(([x, y, d, l, w], i) => e.s(T, x, y, d, l, w, i, .92));
    const b = e.bone, M = { a: W, b: b[5], c: b[4], d: b[3], e: b[2], k: INK, K: b[1], o: hi(e.orb || e.r, 4)[1] };
    T.shape((x, y) => { const c = SKULL[y - 7]?.[x - 7]; return c && c !== "." ? M[c] : undefined; }); 
    [[6, 31, -112, 7, 5], [26, 31, -68, 7, 5]].forEach(([x, y, d, l, w], i) => e.s(T, x, y, d, l, w, i, 1.08)); T.sparks(8, e.sp, { seed: 2, box: [3, 2, 28, 12] });
  },
  rapido(T, e, k) { // a flecha que corta o ar
    T.bg(e.bg, { cx: 20, cy: 12, r: 21, seed: 12 });
    [[17, 9, 141, 15, 6], [23, 15, 129, 15, 6]].forEach(([x, y, d, l, w], i) => e.s(T, x, y, d, l, w, i + 1, .8));
    e.s(T, 21, 11, 135, 25, 9.5, k === "raio" ? 1 : 0, 1.05);
    const D = (x, y) => [(x - 28.5 - (y - 3.5)) * .7071, (x - 28.5 + y - 3.5) * .7071]; // u: na direcao do voo, v: de lado
    T.shape((x, y) => { const [u, v] = D(x, y), a = Math.abs(v); if (u > 0 || u < -15) return; const aba = 1 + -u * .62, dentro = u < -9.5 ? (-9.5 - u) * 1.35 : -1; if (a > aba || a < dentro) return; return a > aba - 1.3 ? (v < 0 ? GOLD[5] : GOLD[2]) : a < .7 ? GOLD[5] : v < 0 ? GOLD[4] : GOLD[3]; });
    T.each((x, y) => { const [u, v] = D(x, y); return u > -9.6 && u < -5 && Math.abs(v) < 1.5 - Math.abs(u + 7.3) * .45 ? hi(e.r, 4)[v < 0 ? 2 : 0] : -1; });
    [[5, 9, 5], [3, 14, 4], [23, 26, 5], [18, 29, 4]].forEach(([x, y, l]) => { for (let i = 0; i < l; i++) T.dot(x + i, y - i, i > l - 2 ? W : hi(e.r, 4)[Math.min(2, i >> 1)]); });
    T.star(28, 3, 1, W, GOLD[4]); T.sparks(7, e.sp, { seed: 8, dir: [-1, 1] });
  },
  quantia(T, e, k) { // uma chuva deles, todos de uma vez
    T.bg(e.bg, { cx: 16, cy: 16, r: 21, seed: 15 });
    const O = [[22.5, 9, 12, 5, 2.6], [6, 12, 11, 5, 2.6], [26, 20, 17, 7, 3.6], [6.5, 23.5, 17, 7, 3.6], [16, 24, 23, 10, 5]];
    O.forEach(([x, y, l, w, r], i) => { const alt = i === 2 || i === 3, q = k === "mana" && alt ? VOLT.slice(1) : k === "vapor" && alt ? ICE : hi(e.orb || e.r, i === 4 ? 6 : 5);
      e.s(T, x + r * .25, y - r * .45, -62, l, w, k === "vapor" || k === "mana" ? (alt ? 1 : 0) : k === "tormenta" ? (alt ? 1 : 0) : k === "plasma" ? [0, 1, 2, 2, 3][i] : i, .9);
      T.shape((X, Y) => Math.hypot(X - x, Y - y) < r + .3 ? INK : undefined); T.orb(x, y, r, q, { hot: 1.14 }); if (r > 3) T.star(x - r * .3, y - r * .3, i === 4 ? 1 : 0, W, W); });
    T.sparks(8, e.sp, { seed: 3 });
  },
};

const MAGE = ["......k....", ".....kk....", "....kkk....", "....kkkk...", "...kkkkk...", ".kkkkkkkkk.", "...kkkkk...", "....kkk..o.", "...kkkkk.k.", "..kkkkkkkk.", "..kkkkk..k.", "...kkkk..k.", "..kkkkkk.k.", "..kkkkkk.k.", ".kkkkkkkkk."];
const halo = (T, cx, cy, r, cor) => T.each((x, y) => { const d = Math.hypot(x - cx, y - cy) / r; return d > 1 ? -1 : cor[Math.min(cor.length - 1, Math.floor((1 - d) * cor.length * 2))]; });
const N = E.mana.bg, MANA = {
  q(T) { T.bg(N, { cx: 17, cy: 15, r: 20, seed: 4 }); [[24, 6, 150, 20, 7], [26, 16, 172, 22, 8], [22, 26, 196, 18, 7]].forEach(([x, y, a, l, w], i) => { T.flame(x, y, a, l, w, i === 1 ? ARCANE : VOLT.slice(0, 6), { seed: i + 2, hot: .85, ink: -1, lean: .5 }); T.flame(x, y, a, l * .6, w * .5, i === 1 ? ARCANE : VOLT.slice(1), { seed: i + 2, hot: 1.05, ink: -1, lean: .5 }); T.orb(x, y, i === 1 ? 4.4 : 3.7, i === 1 ? ARCANE : VOLT.slice(1), { hot: 1.15 }); T.star(x - 1, y - 1, 1, W, W); }); T.sparks(12, [ARCANE[4], VOLT[4], ARCANE[3]], { seed: 6 }); },
  e(T) { T.bg(N, { cy: 17, r: 19, seed: 7 }); T.pool(16, 27, 13, 3.4, [VOLT[1], VOLT[2], ARCANE[3], ARCANE[4]]); halo(T, 9, 16, 9, [ARCANE[1], ARCANE[2], ARCANE[3], ARCANE[4], ARCANE[5]]); halo(T, 23, 16, 8, [VOLT[1], VOLT[2], VOLT[3], VOLT[4]]); T.sprite(18, 11, MAGE, { k: VOLT[0], o: VOLT[5] }); T.sprite(4, 10, MAGE, { k: INK, o: CREAM }); T.bolt([[16, 3], [15, 9], [17, 14], [15, 20], [16, 28]], .4, W, ARCANE[4], VOLT[3]); T.sparks(10, [ARCANE[4], VOLT[4]], { seed: 3 }); },
  r(T) { T.bg(N, { r: 21, seed: 9 }); const disk = f => T.each((x, y) => { const px = (x - 15.5) * .94 + (y - 15.5) * -.34, py = (y - 15.5) * .94 + (x - 15.5) * .34, d = Math.hypot(px / 15, py / 5.4); if (d > 1 || d < .5 || (py > 0) !== f) return; const t = (1 - d) * 2 + .16 * Math.sin(Math.atan2(py, px) * 5 + d * 9); return t > .82 ? W : t > .62 ? ARCANE[5] : t > .42 ? ARCANE[4] : t > .24 ? VOLT[3] : VOLT[2]; });
    T.each((x, y) => { const d = Math.hypot(x - 15.5, y - 15.5), s = Math.sin(Math.atan2(y - 15.5, x - 15.5) * 2 - d * .75); return d < 14.5 && d > 7 && s > .62 ? (d < 10 ? VOLT[3] : VOLT[2]) : -1; }); disk(false); T.ring(15.5, 15.5, 7.8, 7.8, 1.6, [ARCANE[2], ARCANE[4], ARCANE[5], W], { from: -1.2 }); T.each((x, y) => Math.hypot(x - 15.5, y - 15.5) < 6.9 ? INK : -1); disk(true); T.star(26, 6, 2, W, VOLT[4]); T.sparks(10, [ARCANE[4], VOLT[4]], { seed: 5 }); },
};
for (const k in MANA) { const T = new Grade(); MANA[k](T); T.window(); writeFileSync("mana_" + k + ".png", png(T.picture())); }
const px = [], RO = Object.keys(DRAW), EL = Object.keys(E);
for (const el of EL) for (const r of RO) { const T = new Grade(); DRAW[r](T, E[el], el); T.window(); const p = T.picture(); writeFileSync(`r_${el}_${r}.png`, png(p)); px.push(enlarge(p, 6)); }
for (const k in MANA) { const T = new Grade(); MANA[k](T); T.window(); px.push(enlarge(T.picture(), 6)); }
const cw = 200, w = cw * 7, h = cw * (EL.length + 1), out = new Uint8Array(w * h * 4); for (let i = 0; i < w * h; i++) out.set([34, 26, 46, 255], i * 4);
px.forEach((p, k) => { const X = (k % 7) * cw + 4, Y = Math.floor(k / 7) * cw + 4; for (let y = 0; y < p.h; y++) out.set(p.px.subarray(y * p.w * 4, (y + 1) * p.w * 4), ((Y + y) * w + X) * 4); });
writeFileSync("folha.png", png({ w, h, px: out }));
