// As tintas dos ícones: uma tela grande em luz (valores acima de 1 são brilho) e os
// materiais que se pintam nela: chama, cristal, raio, rocha, nuvem, esfera, faísca.
// As medidas são em pixels do ícone na tela (0 a 96); a tela guarda K pixels para cada um.

import { deflateSync, crc32 } from "node:zlib";

export const K = 4;
export const TAU = Math.PI * 2;
export const clamp = (v, a = 0, b = 1) => (v < a ? a : v > b ? b : v);
export const mix = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
export const rgb = (hex) => [1, 3, 5].map((i) => Math.pow(parseInt(hex.slice(i, i + 2), 16) / 255, 2.2));

export function rng(seed) {
  let s = (seed * 2654435761) >>> 0 || 1;
  const f = () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; };
  for (let i = 0; i < 6; i++) f();
  f.range = (a, b) => a + (b - a) * f();
  return f;
}

// ---------------------------------------------------------------- ruído

const PERM = new Uint8Array(512), GX = new Float32Array(256), GY = new Float32Array(256);
{ const r = rng(77), p = [...Array(256).keys()];
  for (let i = 255; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [p[i], p[j]] = [p[j], p[i]]; }
  for (let i = 0; i < 512; i++) PERM[i] = p[i & 255];
  for (let i = 0; i < 256; i++) { const a = r() * TAU; GX[i] = Math.cos(a); GY[i] = Math.sin(a); } }

/** Ruído liso, de -1 a 1. */
export function noise(x, y) {
  const xi = Math.floor(x), yi = Math.floor(y), fx = x - xi, fy = y - yi, X = xi & 255, Y = yi & 255;
  const a = PERM[X + PERM[Y]], b = PERM[X + 1 + PERM[Y]], c = PERM[X + PERM[Y + 1]], d = PERM[X + 1 + PERM[Y + 1]];
  const u = fx * fx * fx * (fx * (fx * 6 - 15) + 10), v = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
  return 1.5 * mix(mix(GX[a] * fx + GY[a] * fy, GX[b] * (fx - 1) + GY[b] * fy, u), mix(GX[c] * fx + GY[c] * (fy - 1), GX[d] * (fx - 1) + GY[d] * (fy - 1), u), v);
}
export function fbm(x, y, oct = 4) {
  let s = 0, a = 0.55;
  for (let i = 0; i < oct; i++) { s += a * noise(x, y); x = x * 2.03 + 17.3; y = y * 2.03 - 9.1; a *= 0.5; }
  return s;
}
/** Fios finos: 1 no meio do fio. */
export const ridge = (x, y, oct = 3) => 1 - Math.abs(fbm(x, y, oct)) * 1.8;
/** Células: [distância até a borda da célula, número da célula]. */
export function cells(x, y) {
  let d1 = 9, d2 = 9, id = 0; const xi = Math.floor(x), yi = Math.floor(y);
  for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
    const h = PERM[((xi + i) & 255) + PERM[(yi + j) & 255]], px = xi + i + 0.5 + GX[h] * 0.42, py = yi + j + 0.5 + GY[h] * 0.42;
    const d = Math.hypot(px - x, py - y);
    if (d < d1) { d2 = d1; d1 = d; id = h; } else if (d < d2) d2 = d;
  }
  return [d2 - d1, id / 255];
}

// ---------------------------------------------------------------- cores

const ramp = (...stops) => (t, out) => {
  let i = 1; while (i < stops.length - 1 && t > stops[i][0]) i++;
  const [a, ca] = stops[i - 1], [b, cb] = stops[i], k = clamp((t - a) / (b - a));
  out[0] = mix(ca[0], cb[0], k); out[1] = mix(ca[1], cb[1], k); out[2] = mix(ca[2], cb[2], k);
};
export const FIRE = ramp([0, [0.16, 0.008, 0.004]], [0.18, [0.62, 0.035, 0.008]], [0.4, [1.25, 0.24, 0.015]], [0.62, [1.7, 0.72, 0.07]], [0.84, [2.1, 1.45, 0.4]], [1, [2.5, 2.3, 1.5]]);
export const TRUE_FIRE = ramp([0, [0.006, 0.02, 0.22]], [0.16, [0.02, 0.09, 0.8]], [0.34, [0.13, 0.42, 1.6]], [0.44, [0.5, 0.5, 0.9]], [0.52, [1.4, 0.3, 0.03]], [0.72, [1.9, 0.9, 0.12]], [1, [2.5, 2.2, 1.4]]);
export const PLASMA = ramp([0, [0.12, 0.004, 0.14]], [0.2, [0.55, 0.02, 0.42]], [0.42, [1.3, 0.12, 0.22]], [0.64, [1.8, 0.5, 0.1]], [0.84, [2.1, 1.3, 0.6]], [1, [2.5, 2.2, 1.8]]);
export const ARCANE = ramp([0, [0.01, 0.02, 0.2]], [0.25, [0.04, 0.12, 0.8]], [0.5, [0.15, 0.55, 1.5]], [0.75, [0.6, 1.3, 1.9]], [1, [1.9, 2.3, 2.5]]);

// contornos dos vultos, em alturas dele: [para o lado, para cima]
const MAGE = [[-0.32, 0], [-0.22, 0.22], [-0.13, 0.4], [-0.29, 0.38], [-0.47, 0.55], [-0.43, 0.61], [-0.28, 0.5], [-0.13, 0.55], [-0.08, 0.6], [-0.22, 0.63], [-0.2, 0.68], [-0.1, 0.72], [-0.04, 0.9], [0.1, 1.03], [0.06, 0.9], [0.11, 0.72], [0.2, 0.68], [0.22, 0.63], [0.08, 0.6], [0.13, 0.55], [0.28, 0.5], [0.43, 0.61], [0.47, 0.55], [0.29, 0.38], [0.13, 0.4], [0.22, 0.22], [0.32, 0]];
const FOE = [[-0.24, 0], [-0.2, 0.2], [-0.16, 0.36], [-0.3, 0.22], [-0.36, 0.08], [-0.42, 0.2], [-0.36, 0.44], [-0.24, 0.64], [-0.1, 0.7], [-0.13, 0.82], [-0.22, 1.0], [-0.08, 0.93], [0, 0.95], [0.08, 0.93], [0.22, 1.0], [0.13, 0.82], [0.1, 0.7], [0.24, 0.64], [0.36, 0.44], [0.42, 0.2], [0.36, 0.08], [0.3, 0.22], [0.16, 0.36], [0.2, 0.2], [0.24, 0], [0.06, 0], [0, 0.2], [-0.06, 0]];

// ---------------------------------------------------------------- tela

export class Tela {
  constructor(w = 96, h = 96) {
    this.dw = w; this.dh = h; this.w = w * K; this.h = h * K;
    this.c = new Float32Array(this.w * this.h * 4); // cor já multiplicada pela opacidade
  }

  /** fn(x, y, i) para cada pixel da caixa, em medidas do ícone. */
  each(x0, y0, x1, y1, fn) {
    const a = Math.max(0, Math.floor(x0 * K)), b = Math.min(this.w - 1, Math.ceil(x1 * K)), c = Math.max(0, Math.floor(y0 * K)), d = Math.min(this.h - 1, Math.ceil(y1 * K));
    for (let y = c; y <= d; y++) for (let x = a; x <= b; x++) fn((x + 0.5) / K, (y + 0.5) / K, (y * this.w + x) * 4);
  }
  all(fn) { this.each(0, 0, this.dw, this.dh, fn); }

  over(i, r, g, b, a) {
    const c = this.c, k = 1 - a;
    c[i] = r * a + c[i] * k; c[i + 1] = g * a + c[i + 1] * k; c[i + 2] = b * a + c[i + 2] * k; c[i + 3] = a + c[i + 3] * k;
  }
  light(i, r, g, b) {
    const c = this.c; c[i] += r; c[i + 1] += g; c[i + 2] += b;
    c[i + 3] += (1 - c[i + 3]) * Math.min(1, Math.max(r, g, b) * 1.3);
  }

  /** Clarão redondo. */
  glow(x, y, r, col, k = 1, squash = 1) {
    this.each(x - r, y - r * squash, x + r, y + r * squash, (px, py, i) => {
      const d = Math.hypot(px - x, (py - y) / squash) / r; if (d >= 1) return;
      const v = k * 0.62 * (1 - d) ** 2 / (1 + 5 * d * d); this.light(i, col[0] * v, col[1] * v, col[2] * v);
    });
  }

  // -------------------------------------------------------------- fundo

  /** Fundo escuro com riscos de pincel que correm para (cx, cy). */
  ground(col, col2, { cx = 48, cy = 48, k = 1, seed = 1, spin = 0 } = {}) {
    this.all((x, y, i) => {
      const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy) / 68, a = Math.atan2(dy, dx) + spin * d;
      const s = clamp(0.5 + 0.75 * fbm(Math.cos(a) * 7 + seed * 13, Math.sin(a) * 7 + d * 1.6, 4));
      const m = clamp(0.5 + 0.7 * fbm(x / 26 + seed * 7, y / 26, 4)), v = (0.05 + 0.6 * s * s * s + 0.34 * m * m) * k * 0.8 * (1 - 0.85 * smooth(0.2, 1.0, d));
      this.over(i, col[0] * v + col2[0] * v * m * 0.8 + 0.004, col[1] * v + col2[1] * v * m * 0.8 + 0.003, col[2] * v + col2[2] * v * m * 0.8 + 0.008, 1);
    });
  }

  /** Chão de pedra visto de lado, do alto `y` para baixo, iluminado por (lx). */
  floor(y0, col, { lx = 48, k = 1, seed = 1, lava = null } = {}) {
    this.each(0, y0 - 3, 96, 96, (x, y, i) => {
      const edge = y0 + fbm(x / 13 + seed * 5, seed, 3) * 3.5; if (y < edge) return;
      const z = (y - y0) / (96 - y0 + 4), sc = 1 + z * 1.6;
      const u = (x - 48) / sc / 9 + seed * 3, v = Math.sqrt(clamp(z)) * 4.2, [e, id] = cells(u, v), n = fbm(x / 5, y / 3.4 + seed, 4);
      const lit = Math.exp(-(((x - lx) / 30) ** 2)) * (1 - z * 0.55), b = (0.05 + 0.1 * id + 0.1 * n) * (0.35 + 1.6 * lit) * k, top = smooth(2.2, 0, y - edge) * (0.25 + lit) * 0.6;
      this.over(i, 0.02 + (b + top) * col[0], 0.018 + (b + top) * col[1], 0.026 + (b + top) * col[2], smooth(0, 0.8, y - edge));
      const crack = smooth(0.09, 0.0, e);
      if (lava) { const q = crack * (0.2 + lit) * (0.6 + n); this.light(i, lava[0] * q, lava[1] * q, lava[2] * q); } else this.over(i, 0.004, 0.004, 0.01, crack * 0.8);
    });
  }

  // -------------------------------------------------------------- materiais

  /**
   * Labareda: nasce em (bx, by) e vai para `ang` (graus; -90 = para cima). `curl` = quanto a ponta serpenteia.
   */
  flame(bx, by, ang, len, wid, { cor = FIRE, seed = 1, curl = 1, hot = 1, lean = 0, alpha = 1, rag = 1 } = {}) {
    const root = Math.abs(ang + 90) < 42, a = ang * Math.PI / 180, ax = Math.cos(a), ay = Math.sin(a), R = len * 1.12 + wid, o = [0, 0, 0], hw = wid / 2;
    this.each(bx - R, by - R, bx + R, by + R, (x, y, i) => {
      const dx = x - bx, dy = y - by, u = (dx * ax + dy * ay) / len, l = -dx * ay + dy * ax;
      if (u < -hw / len * 1.15 || u > 1.12) return;
      const up = Math.max(0, u), sx = l / wid + seed * 7.7, sy = u * len / wid;
      let v = (l - lean * len * up * up) / hw - Math.sin(up * 6.5 + seed * 2.1) * 0.34 * up * curl;
      if (Math.abs(v) > 2.6) return;
      v += (fbm(sx * 1.5, sy * 1.0 - seed * 3, 3) * 1.15 * Math.pow(up, 0.65) + fbm(sx * 4.2, sy * 2.0, 3) * 0.3 * (0.35 + up)) * rag;
      const p = root ? Math.pow(clamp(1 - up), 0.72) * (1 + 0.4 * u + 0.35 * smooth(0.16, 0, u)) : u < 0 ? Math.sqrt(Math.max(0, 1 - (u * len / hw) ** 2)) : Math.pow(clamp(1 - u), 0.72) * (1 + 0.55 * u);
      const lick = (ridge(sx * 2.6, sy * 0.85 + 4, 3) - 0.62) * 0.85 * smooth(0.06, 0.6, u) * rag, d = p - Math.abs(v) + lick;
      if (d <= 0) return;
      const strand = ridge(sx * 5.2 + noise(sy * 1.4, seed) * 0.9, sy * 0.9, 3) - 0.6;
      const t = clamp((d * 0.98 + strand * 0.42 * (0.35 + up)) * (1.04 - 0.6 * up) * hot * (root ? 0.62 + 0.38 * smooth(-0.02, 0.2, u) : 1));
      cor(t, o); this.over(i, o[0], o[1], o[2], smooth(0, 0.13, d) * alpha * (root ? smooth(-0.07, 0.07, u + 0.05 * noise(sx * 4, seed)) : 1));
    });
  }

  /** Cristal de gelo da base até a ponta, com faces, trincas e fio de luz. tint: gelo | outra. */
  shard(x0, y0, x1, y1, wid, { seed = 1, tint = 1, dark = 1, lx = -0.55, ly = -0.83, warm = 0 } = {}) {
    const len = Math.hypot(x1 - x0, y1 - y0), ax = (x1 - x0) / len, ay = (y1 - y0) / len, r = rng(seed * 31 + 5), hw = wid / 2;
    const split = r.range(-0.2, 0.3), skew = r.range(-0.22, 0.22), cut = r.range(0.6, 0.72);
    const side = () => { const p = r.range(0.14, 0.36), c = r.range(0.56, 0.8), q = r.range(0.4, 0.62); return (u) => (u < p ? mix(0.72, 1, clamp(u) / p) : u < c ? mix(1, q, (u - p) / (c - p)) : q * clamp(1 - (u - c) / (1 - c))); }, wl = side(), wr = side();
    const face = (nx, ny) => clamp(0.5 + 0.5 * ((nx * -ay + ny * ax) * lx + (nx * ax + ny * ay) * ly)); // luz numa face, em eixos do cristal
    const fl = face(-0.85, 0.3), fr = face(0.85, 0.3), fe = face(-1, -0.1), fg = face(1, -0.1), ft = face(-0.3, 0.95), fu = face(0.45, 0.9);
    this.each(Math.min(x0, x1) - wid, Math.min(y0, y1) - wid, Math.max(x0, x1) + wid, Math.max(y0, y1) + wid, (x, y, i) => {
      const dx = x - x0, dy = y - y0, u = (dx * ax + dy * ay) / len, l = (-dx * ay + dy * ax) / hw; if (u < -0.06 || u > 1.06) return;
      const v = l - skew * u * (1 - u) * 2, w = v < 0 ? wl(u) : wr(u);
      const e = (w - Math.abs(v)) * hw, end = Math.min(e, (u + 0.02) * len * 0.8 + fbm(l * 2 + seed, seed, 2) * 1.5);
      if (end < -1.3) return;
      if (end < 0) { this.over(i, 0.003, 0.008, 0.03, 0.75 * dark * smooth(-1.3, 0, end)); return; }
      const m = (split + 0.05 * Math.sin(u * 7 + seed)) * clamp((1 - u) * 2.2), rim = w * 0.64; // aresta do meio e das beiradas
      let f = v < -rim ? fe : v < m ? fl : v < rim ? fr : fg; const top = u - cut - (v < m ? 0.16 * (v + w) : 0.12 * (w - v)); if (top > 0) f = v < m ? mix(f, ft, 0.75) : mix(f, fu, 0.75);
      const inner = fbm(l * 1.7 + seed * 9, u * len / wid * 0.75 + seed, 4), [c] = cells(l * 1.5 + seed * 3, u * len / wid * 1.05);
      let k = 0.02 + 0.74 * f * f + inner * 0.34 + 0.26 * smooth(0.4, 1, u); k = clamp(k * tint, 0.02, 1.5);
      let R = 0.008 + 0.62 * k * k, G = 0.03 + 0.42 * k + 0.62 * k * k, B = 0.15 + 1.2 * k;
      const deep = smooth(0.32, 0.0, u) * 0.6; R *= 1 - deep; G *= 1 - deep * 0.85; B *= 1 - deep * 0.55;
      if (warm) { const q = warm * smooth(0.75, 0, u) * (0.6 + inner); R += 1.5 * q; G += 0.42 * q; B += 0.03 * q; }
      const line = Math.max(smooth(0.75, 0.05, e) * (v < 0 ? 1 : 0.55), smooth(0.07, 0, Math.abs(v - m)) * 0.6, smooth(0.05, 0, c) * 0.2, smooth(0.02, 0, Math.abs(top)) * 0.3, smooth(0.04, 0, Math.abs(Math.abs(v) - rim)) * 0.22);
      R += line * 0.95; G += line * 1.25; B += line * 1.35;
      this.over(i, R, G, B, smooth(0, 0.5, end));
    });
    const tip = [0.6, 1.1, 1.6]; this.glow(x1 - ax * 1.5, y1 - ay * 1.5, wid * 0.55, tip, 0.5 * tint);
  }

  /** Rocha em brasa: esfera irregular com crateras e lava nas rachas. */
  rock(cx, cy, r, { seed = 1, lx = -0.5, ly = 0.75, heat = 1 } = {}) {
    const hgt = (a, b) => fbm(a * 1.7 + seed, b * 1.7, 5) * 0.6 - smooth(0.4, 0, cells(a * 1.3 + seed * 2, b * 1.3)[0]) * 0.32;
    this.each(cx - r * 1.35, cy - r * 1.35, cx + r * 1.35, cy + r * 1.35, (x, y, i) => {
      const dx = (x - cx) / r, dy = (y - cy) / r, a = Math.atan2(dy, dx), R = 1 + 0.17 * fbm(Math.cos(a) * 1.8 + seed, Math.sin(a) * 1.8, 3), d = Math.hypot(dx, dy) / R;
      if (d > 1) return;
      const z = Math.sqrt(1 - d * d), e = 0.03, h = hgt(dx, dy); let nx = dx - (hgt(dx + e, dy) - h) / e * 0.42, ny = dy - (hgt(dx, dy + e) - h) / e * 0.42, nz = z + 0.25;
      const q = Math.hypot(nx, ny, nz); nx /= q; ny /= q; nz /= q;
      const hot = clamp(nx * lx + ny * ly + 0.25 * nz), sky = clamp(-nx * lx * 0.6 - ny * ly + nz * 0.2), lead = clamp(0.5 + 0.6 * (dx * lx + dy * ly));
      const [c] = cells(dx * 1.9 + seed * 2 + fbm(dx * 3, dy * 3, 2) * 0.3, dy * 1.9), crack = smooth(0.17, 0.01, c) * (0.35 + lead) * heat, base = 0.045 + 0.05 * h;
      this.over(i, base + hot * 0.95 + sky * 0.1, base * 0.75 + hot * hot * 0.36 + sky * 0.035, base * 0.85 + hot * 0.03 + sky * 0.05, smooth(1, 0.96, d));
      this.light(i, crack * 2.1, crack * crack * 0.95, crack * crack * 0.16); const rim = smooth(0.8, 1, d) * lead * heat; this.light(i, rim * 1.6, rim * 0.6, rim * 0.08);
    });
  }

  /** Bola de energia: miolo claro, redemoinho e casca. */
  orb(cx, cy, r, cor, { seed = 1, hot = 1, swirl = 2.4 } = {}) {
    const o = [0, 0, 0];
    this.each(cx - r * 1.2, cy - r * 1.2, cx + r * 1.2, cy + r * 1.2, (x, y, i) => {
      const dx = (x - cx) / r, dy = (y - cy) / r, a = Math.atan2(dy, dx), d = Math.hypot(dx, dy) + 0.05 * fbm(Math.cos(a) * 3 + seed, Math.sin(a) * 3, 3); if (d > 1) return;
      const s = a + swirl * (1 - d), q = 1 / Math.max(0.3, Math.sqrt(1 - d * d * 0.86)), n = ridge(Math.cos(s) * d * q * 1.9 + seed * 3, Math.sin(s) * d * q * 1.9, 4) - 0.55;
      const t = clamp((0.2 + 0.7 * (1 - d) + n * 0.6 + 0.34 * smooth(0.72, 1, d) + 0.4 * smooth(0.45, 0, Math.hypot(dx + 0.2, dy + 0.24))) * hot);
      cor(t, o); this.over(i, o[0], o[1], o[2], smooth(1, 0.94, d));
    });
  }

  /** Nuvem com volume dentro de uma elipse; a luz vem de (lx, ly). */
  cloud(cx, cy, rx, ry, { shade = [0.05, 0.03, 0.11], lit = [0.5, 0.4, 0.95], seed = 1, size = 15, alpha = 1, lx = -0.4, ly = -1, puff = 1 } = {}) {
    const den = (x, y) => 1.15 - Math.hypot((x - cx) / rx, (y - cy) / ry) + 0.9 * puff * (Math.sqrt(fbm(x / size + seed * 5, y / size, 4) ** 2 + 0.012) * 1.9 - 0.42);
    this.each(cx - rx * 1.5, cy - ry * 1.5, cx + rx * 1.5, cy + ry * 1.5, (x, y, i) => {
      const d = den(x, y); if (d <= 0.12) return;
      const s = clamp(0.3 + (d - den(x + lx * 2.6, y + ly * 2.6)) * 1.5 + fbm(x / 5, y / 5, 3) * 0.14);
      this.over(i, mix(shade[0], lit[0], s * s), mix(shade[1], lit[1], s * s), mix(shade[2], lit[2], s * s), smooth(0.12, 0.42, d) * alpha);
    });
  }

  /** Vulto escuro (mago ou inimigo) com luz na beirada. */
  figure(x, base, h, rim, { side = 0, foe = false } = {}) {
    const M = foe ? FOE : MAGE;
    const dist = (px, py) => {
      const u = (px - x) / h, v = (base - py) / h; let d = 9, on = false;
      for (let i = 0, j = M.length - 1; i < M.length; j = i++) {
        const [ax, ay] = M[j], [bx, by] = M[i], ex = bx - ax, ey = by - ay, t = clamp(((u - ax) * ex + (v - ay) * ey) / (ex * ex + ey * ey));
        d = Math.min(d, Math.hypot(u - ax - ex * t, v - ay - ey * t)); if (ay > v !== by > v && u < ax + (v - ay) / ey * ex) on = !on;
      }
      return on ? d : -d;
    };
    this.each(x - h * 0.6, base - h * 1.1, x + h * 0.6, base + 1, (px, py, i) => {
      const d = dist(px, py) * h; if (d < 0) return;
      const e = smooth(1.2, 0.1, d) * (0.55 + 0.45 * Math.sign((px - x) * side || 1));
      this.over(i, 0.012 + rim[0] * e, 0.01 + rim[1] * e, 0.02 + rim[2] * e, smooth(0, 0.4, d));
    });
  }

  // -------------------------------------------------------------- raio

  /** Raio quebrado entre os pontos, com galhos. Junte vários num `volt` e acenda no fim com `spark`. */
  bolt(mask, pts, wid, { seed = 1, rough = 0.2, fork = 0.35, taper = 0.4, depth = 0 } = {}) {
    const r = rng(seed * 101 + 3); let line = pts.map((p) => [...p]);
    for (let n = 0; n < 5; n++) {
      const next = [line[0]];
      for (let i = 1; i < line.length; i++) {
        const [ax, ay] = line[i - 1], [bx, by] = line[i], len = Math.hypot(bx - ax, by - ay), o = (r() - 0.5) * 2 * rough * len;
        next.push([(ax + bx) / 2 - (by - ay) / len * o, (ay + by) / 2 + (bx - ax) / len * o], [bx, by]);
      }
      line = next;
    }
    const N = line.length - 1;
    for (let i = 0; i < N; i++) {
      const w = wid * 0.74 * mix(1, taper, i / N) * r.range(0.7, 1.2) / 2; this.stroke(mask, line[i], line[i + 1], w);
      if (depth < 2 && i > N * 0.1 && r() < fork * 5 / N * (depth ? 0.6 : 1)) {
        const a = Math.atan2(line[Math.min(N, i + 3)][1] - line[i][1], line[Math.min(N, i + 3)][0] - line[i][0]) + (r() < 0.5 ? -1 : 1) * r.range(0.4, 1), l = r.range(9, 24) * (depth ? 0.6 : 1);
        this.bolt(mask, [line[i], [line[i][0] + Math.cos(a) * l, line[i][1] + Math.sin(a) * l]], wid * 0.5, { seed: seed * 7 + i, rough: rough * 1.2, fork, taper: 0.12, depth: depth + 1 });
      }
    }
  }
  stroke(mask, [ax, ay], [bx, by], r) {
    const vx = bx - ax, vy = by - ay, L = vx * vx + vy * vy || 1e-6, e = 0.5;
    this.each(Math.min(ax, bx) - r - e, Math.min(ay, by) - r - e, Math.max(ax, bx) + r + e, Math.max(ay, by) + r + e, (x, y, i) => {
      const t = clamp(((x - ax) * vx + (y - ay) * vy) / L), d = Math.hypot(x - ax - vx * t, y - ay - vy * t), k = clamp((r - d) / e + 0.5); i >>= 2; if (k > mask[i]) mask[i] = k;
    });
  }
  mask() { return new Float32Array(this.w * this.h); }
  /** Acende a máscara: miolo branco, cor em volta e luz espalhada. */
  spark(mask, main, far, k = 1, core = [2.5, 2.25, 1.25]) {
    const a = blur(mask, this.w, this.h, 1.1), b = blur(mask, this.w, this.h, 3.4), c = blur(mask, this.w, this.h, 10);
    for (let i = 0; i < mask.length; i++) {
      const p = clamp(a[i] * 1.25) ** 1.4 * k, q = b[i] * 0.6 * k, s = c[i] * 0.95 * k, m = clamp(a[i] * 2.1 - 1.05) * k; if (p + q + s < 0.002) continue;
      if (p > 0.02) this.over(i * 4, main[0], main[1], main[2], p * 0.9);
      this.light(i * 4, main[0] * q * 0.35 + far[0] * (q + s), main[1] * q * 0.35 + far[1] * (q + s), main[2] * q * 0.35 + far[2] * (q + s));
      if (m > 0) this.over(i * 4, core[0], core[1], core[2], m);
    }
  }

  // -------------------------------------------------------------- miudezas

  /** Faíscas e brasas soltas; dir(x, y) -> ângulo de para onde correm. */
  sparks(n, col, { seed = 1, box = [4, 4, 92, 92], size = [0.4, 1.1], dir = null, long = 3, k = 1 } = {}) {
    const r = rng(seed * 53 + 1), m = this.mask();
    for (let i = 0; i < n; i++) {
      const x = r.range(box[0], box[2]), y = r.range(box[1], box[3]), s = r.range(...size), a = dir ? dir(x, y) + r.range(-0.2, 0.2) : r() * TAU, l = dir ? long * r.range(0.4, 1.4) : 0;
      const f = r.range(0.35, 1), q = (u) => [x + Math.cos(a) * l * u, y + Math.sin(a) * l * u]; // cabeça grossa, rabo fino
      this.stroke(m, q(0), q(0.35), s * f * 0.42); this.stroke(m, q(0.35), q(1), s * f * 0.2);
    }
    const g = blur(m, this.w, this.h, 1.3);
    for (let i = 0; i < m.length; i++) if (g[i] > 0.002) this.light(i * 4, col[0] * (g[i] * 1.3 + m[i] * 1.2) * k, col[1] * (g[i] * 1.3 + m[i] * 1.2) * k, col[2] * (g[i] * 1.3 + m[i] * 1.2) * k);
  }

  /** Brilho em cruz, de cristal. */
  twinkle(x, y, r, col, k = 1) {
    this.each(x - r, y - r, x + r, y + r, (px, py, i) => {
      const dx = Math.abs(px - x), dy = Math.abs(py - y), d = Math.max(0, 1 - Math.hypot(dx, dy) / r), v = k * d * d * (0.16 / (0.16 + dx) + 0.16 / (0.16 + dy)); this.light(i, col[0] * v, col[1] * v, col[2] * v);
    });
  }

  /** Riscos de vento em volta de um ponto, em elipse. */
  swirl(cx, cy, rx, ry, col, { seed = 1, turns = 1.4, k = 1, inner = 0.12, twist = 5, fine = 1 } = {}) {
    this.each(cx - rx, cy - ry, cx + rx, cy + ry, (x, y, i) => {
      const dx = (x - cx) / rx, dy = (y - cy) / ry, d = Math.hypot(dx, dy); if (d > 1 || d < inner) return;
      const a = Math.atan2(dy, dx) + twist * Math.log(d + 0.08), s = ridge(Math.cos(a) * turns + seed * 3, Math.sin(a) * turns + d * 1.4, 2) - 0.45, f = ridge(d * 9 * fine + Math.cos(a) * 1.2, seed + Math.sin(a) * 1.2, 3) - 0.35;
      const v = k * clamp(s * 1.4) * clamp(f * 1.7) * smooth(1, 0.72, d) * smooth(inner, inner + 0.15, d); this.light(i, col[0] * v, col[1] * v, col[2] * v);
    });
  }

  /** Um pixel da parede do ciclone: `a` = volta em torno dele, `y` = altura já inclinada, `v` = -1 a 1. */
  wind(i, a, y, v) {
    const n = ridge(a * 0.7 + y / 26, y / 5.2, 3), f = ridge(a * 1.4 + y / 15 + 7, y / 2.3 + 3, 3), band = clamp((n - 0.35) * 1.5), fine = clamp((f - 0.4) * 1.6);
    const lit = 0.35 + 0.65 * smooth(1, -0.7, v), k = (0.05 + 0.6 * band + 0.42 * fine * band) * lit + 0.12 * smooth(0.7, 1, Math.abs(v));
    this.over(i, 0.01 + k * k * 0.75, 0.05 + k * 0.95, 0.11 + k * 1.15, smooth(1.05, 0.86, Math.abs(v)) * (0.72 + 0.28 * band));
  }

  /** Floco de neve desenhado com galhos, em relevo. */
  flake(cx, cy, r, col, { spin = 0.2, wid = 1.6, k = 1 } = {}) {
    const m = this.mask();
    for (let j = 0; j < 6; j++) {
      const a = spin + j * TAU / 6, p = (d, o = 0, l = 0) => [cx + Math.cos(a) * d * r + Math.cos(a + o) * l * r, cy + Math.sin(a) * d * r + Math.sin(a + o) * l * r];
      this.stroke(m, p(0), p(0.94), wid * 0.5);
      for (const [d, l, w] of [[0.3, 0.2, 0.36], [0.52, 0.3, 0.42], [0.74, 0.19, 0.34]]) for (const o of [-1.02, 1.02]) this.stroke(m, p(d), p(d, o, l), wid * w);
      this.stroke(m, p(0.18), [cx + Math.cos(a + TAU / 6) * 0.18 * r, cy + Math.sin(a + TAU / 6) * 0.18 * r], wid * 0.35);
    }
    const g = blur(m, this.w, this.h, 2.2), f = blur(m, this.w, this.h, 0.5), W = this.w;
    for (let i = W; i < m.length - W; i++) {
      this.light(i * 4, col[0] * g[i] * 0.6 * k, col[1] * g[i] * 0.6 * k, col[2] * g[i] * 0.6 * k); if (m[i] <= 0) continue;
      const lit = clamp(0.42 + (f[i + 1] + f[i + W] - f[i - 1] - f[i - W]) * 3.4); this.over(i * 4, 0.03 + 1.5 * lit * lit, 0.2 + 1.5 * lit, 0.75 + 1.3 * lit, m[i]);
    }
  }

  // -------------------------------------------------------------- revelar

  /** Brilho espalhado, curva de luz, redução pela metade e nitidez. Devolve { w, h, px } em RGBA. */
  develop({ bloom = 0.2, contrast = 1.16, sharpen = 0.45 } = {}) {
    const { w, h, c } = this, n = w * h;
    for (let ch = 0; ch < 3 && bloom; ch++) {
      const m = new Float32Array(n); for (let i = 0; i < n; i++) m[i] = Math.max(0, Math.min(3, c[i * 4 + ch]) - 0.55);
      const a = blur(m, w, h, 2), b = blur(m, w, h, 7);
      for (let i = 0; i < n; i++) { const v = (a[i] * 0.5 + b[i] * 0.7) * bloom; c[i * 4 + ch] += v; if (c[i * 4 + 3] < 1) c[i * 4 + 3] += (1 - c[i * 4 + 3]) * Math.min(1, v * 0.8); }
    }
    const W = w / 2, H = h / 2, out = new Float32Array(W * H * 4);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let ch = 0; ch < 4; ch++) {
      const i = ((y * 2) * w + x * 2) * 4 + ch; out[(y * W + x) * 4 + ch] = (c[i] + c[i + 4] + c[i + w * 4] + c[i + w * 4 + 4]) / 4;
    }
    for (let i = 0; i < W * H; i++) {
      const a = out[i * 4 + 3]; if (a <= 0.001) { out[i * 4] = out[i * 4 + 1] = out[i * 4 + 2] = 0; continue; }
      let r = out[i * 4] / a, g = out[i * 4 + 1] / a, b = out[i * 4 + 2] / a; const top = Math.max(r, g, b), white = Math.max(0, top - 1.15) * 0.2; r += white; g += white; b += white;
      [r, g, b].forEach((v, j) => { v = 1 - Math.exp(-v * 1.22); v = Math.pow(v, 1 / 2.2); v = clamp((v - 0.42) * contrast + 0.42); out[i * 4 + j] = v; });
    }
    const px = new Uint8Array(W * H * 4);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let ch = 0; ch < 4; ch++) {
      const i = (y * W + x) * 4 + ch; let v = out[i];
      if (ch < 3 && x && y && x < W - 1 && y < H - 1 && out[(y * W + x) * 4 + 3] > 0.98) v += sharpen * (v - (out[i - 4] + out[i + 4] + out[i - W * 4] + out[i + W * 4]) / 4);
      px[i] = Math.round(clamp(v) * 255);
    }
    return { w: W, h: H, px };
  }
}

/** Desfoque suave (três passadas de média). r em pixels do ícone. */
export function blur(src, w, h, r) {
  const R = Math.max(1, Math.round(r * K * 0.6)); let a = Float32Array.from(src), b = new Float32Array(src.length);
  for (let n = 0; n < 3; n++) {
    for (let y = 0; y < h; y++) { let s = 0; const o = y * w; for (let x = -R; x <= R; x++) s += x >= 0 && x < w ? a[o + x] : 0; for (let x = 0; x < w; x++) { b[o + x] = s / (2 * R + 1); s += (x + R + 1 < w ? a[o + x + R + 1] : 0) - (x - R >= 0 ? a[o + x - R] : 0); } }
    for (let x = 0; x < w; x++) { let s = 0; for (let y = -R; y <= R; y++) s += y >= 0 && y < h ? b[y * w + x] : 0; for (let y = 0; y < h; y++) { a[y * w + x] = s / (2 * R + 1); s += (y + R + 1 < h ? b[(y + R + 1) * w + x] : 0) - (y - R >= 0 ? b[(y - R) * w + x] : 0); } }
  }
  return a;
}

export function png({ w, h, px }) {
  const raw = Buffer.alloc((w * 4 + 1) * h); for (let y = 0; y < h; y++) Buffer.from(px.buffer, px.byteOffset + y * w * 4, w * 4).copy(raw, y * (w * 4 + 1) + 1);
  const chunk = (t, d) => { const l = Buffer.alloc(4), td = Buffer.concat([Buffer.from(t), d]), c = Buffer.alloc(4); l.writeUInt32BE(d.length); c.writeUInt32BE(crc32(td)); return Buffer.concat([l, td, c]); };
  const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0))]);
}
