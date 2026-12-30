// Tela de pixel art: cada forma é posta direto na grade, com poucas cores e sem meio-tom.
// Medidas em pixels do ícone (32 x 32). As cores vão da sombra ao brilho e o tom muda junto
// com a luz (creme, laranja, vermelho, roxo), que é o que dá vida em desenho deste tamanho.
import { deflateSync, crc32 } from "node:zlib";

const ramp = (s) => s.split(" ").map((h) => parseInt(h, 16));
export const INK = 0x0a0612; // contorno e fundo
export const FIRE = ramp("3a0d2c 7a1734 b8262c e84a1e fb8420 ffbf33 ffe873 fff9d6");
export const ICE = ramp("171a4e 23408e 2f70cc 45a6ee 7fd8fa c4f4fd ffffff");
export const ARCANE = ramp("1c1458 3427a4 3d57e6 4c9afc 86d8fe d2f6ff ffffff");
export const VOLT = ramp("28104e 4a1d86 7631c2 a552ee d08cff f0ccff fff6ff");
export const GOLD = ramp("6e2c22 b8591c f09a1e ffcf3a fff08a fffce0");
export const PLASMA = ramp("300a44 6a125e ae1c74 ea3478 ff6c72 ffa968 ffe08a fff9e0");
export const TRUE = ramp("1a1250 2734c4 4a2fe0 7e36f4 a04cfb bc68fd dc8cfe f6c2ff fff2ff"); // o fogo roxo
export const LILAC = ramp("241a6a 4438b4 6c5ee6 9c8cfa c6bcff e8e2ff ffffff"); // e o gelo dele
export const STORM = ramp("0a2438 0f4a58 148080 26b89c 74eac4 d0fff0 ffffff");
export const STONE = ramp("1e1226 3c2638 644150 936a68 c49a80");

export const rng = (seed) => { let s = (seed * 2654435761) >>> 0; return () => { s = (s + 0x6d2b79f5) >>> 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t ^= t + Math.imul(t ^ (t >>> 7), 61 | t); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const hash = (x, y, s = 0) => rng((x + 71) * 131 + (y + 53) * 7919 + s * 104729)();
const band = (r, t) => r[Math.max(0, Math.min(r.length - 1, Math.floor(t * r.length)))];

export class Grade {
  constructor(w = 32, h = 32) { this.w = w; this.h = h; this.c = new Int32Array(w * h).fill(-1); }
  get(x, y) { return x < 0 || y < 0 || x >= this.w || y >= this.h ? -1 : this.c[y * this.w + x]; }
  dot(x, y, c) { x = Math.round(x); y = Math.round(y); if (c >= 0 && x >= 0 && y >= 0 && x < this.w && y < this.h) this.c[y * this.w + x] = c; }
  /** fn(x, y) devolve uma cor ou nada. */
  each(fn) { for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) { const c = fn(x, y); if (c !== undefined && c >= 0) this.c[y * this.w + x] = c; } }
  /** Forma com contorno escuro em volta. */
  shape(fn, ink = INK) {
    const m = new Int32Array(this.w * this.h).fill(-1); this.each((x, y) => { const c = fn(x, y); if (c !== undefined) m[y * this.w + x] = c; return -1; });
    const at = (x, y) => (x < 0 || y < 0 || x >= this.w || y >= this.h ? -1 : m[y * this.w + x]);
    if (ink >= 0) this.each((x, y) => (at(x, y) < 0 && (at(x - 1, y) >= 0 || at(x + 1, y) >= 0 || at(x, y - 1) >= 0 || at(x, y + 1) >= 0) ? ink : -1));
    this.each((x, y) => at(x, y));
  }
  /** Fundo escuro com um halo irregular em faixas. */
  ground(cols, { cx = 16, cy = 16, r = 17, sy = 1, seed = 1 } = {}) {
    this.each((x, y) => { const a = Math.atan2(y - cy, x - cx), d = Math.hypot(x - cx, (y - cy) / sy) / r + 0.07 * Math.sin(a * 5 + seed) + 0.05 * Math.sin(a * 9 - seed * 2) + (hash(x >> 1, y, seed) - 0.5) * 0.1, i = Math.floor((1 - d) * (cols.length + 0.6)); return i < 0 ? INK : cols[Math.min(i, cols.length - 1)]; });
  }
  orb(cx, cy, r, cor, { lx = -0.3, ly = -0.35, hot = 1, marks = 0, seed = 1, ink = INK } = {}) {
    this.shape((x, y) => { const dx = (x - cx) / r, dy = (y - cy) / r, d = Math.hypot(dx, dy); if (d > 1.02) return; const t = hot * (1.05 - Math.hypot(dx - lx * 0.6, dy - ly * 0.6) * 0.78) - marks * Math.max(0, Math.sin(dy * 7 + dx * 3.4 + seed)) * (0.3 + d * 0.7); return band(cor, Math.min(0.999, Math.max(0.02, t))); }, ink);
  }
  /** Anel. gap(a) entre 0 e 1 apaga trechos; a cor anda em volta. */
  ring(cx, cy, rx, ry, w, cor, { from = -2.4, gap = null, tilt = 0 } = {}) {
    const c = Math.cos(tilt), s = Math.sin(tilt);
    this.each((x, y) => { const px = (x - cx) * c + (y - cy) * s, py = (y - cy) * c - (x - cx) * s, d = (Math.hypot(px / rx, py / ry) - 1) * (Math.abs(px / rx) > Math.abs(py / ry) ? rx : ry); if (Math.abs(d) > w / 2) return; const a = Math.atan2(py / ry, px / rx); if (gap && gap(a) < 0.5) return; return band(cor, 0.5 + 0.499 * Math.cos(a - from)); });
  }
  /** Língua de fogo: base, direção em graus (-90 = para cima), comprimento e largura. */
  flame(bx, by, deg, len, wid, cor = FIRE, { seed = 1, hot = 1, ink = INK, lean = 0.2 } = {}) {
    const a = deg * Math.PI / 180, ux = Math.cos(a), uy = Math.sin(a);
    this.shape((x, y) => {
      const u = ((x - bx) * ux + (y - by) * uy) / len; if (u < -0.12 || u > 1) return; const v = -(x - bx) * uy + (y - by) * ux - Math.sin(u * 5.2 + seed * 1.7) * wid * lean * u;
      const h = wid / 2 * (u < 0.24 ? Math.sqrt(Math.max(0, (u + 0.12) / 0.36)) : Math.pow((1 - u) / 0.76, 0.85)) + 0.25, e = Math.abs(v) / h; if (e > 1) return;
      return band(cor, Math.min(0.999, Math.max(0, hot * ((1 - e) * 0.52 + (1 - u) * 0.58))));
    }, ink);
  }
  /** Cristal: da base (x0,y0) à ponta. belly: onde fica mais largo. */
  shard(x0, y0, x1, y1, wid, cor = ICE, { belly = 0.3, ink = INK, warm = null } = {}) {
    const L = Math.hypot(x1 - x0, y1 - y0), ux = (x1 - x0) / L, uy = (y1 - y0) / L, side = uy < -0.2 || (uy <= 0.2 && ux > 0) ? 1 : -1, n = cor.length;
    this.shape((x, y) => {
      const u = ((x - x0) * ux + (y - y0) * uy) / L, v = (-(x - x0) * uy + (y - y0) * ux) * side; if (u < -0.02 || u > 1.03) return;
      const h = wid / 2 * (u < belly ? 0.5 + 0.5 * u / belly : (1 - u) / (1 - belly)) + 0.3; if (Math.abs(v) > h) return;
      if (warm && u < 0.3 - Math.abs(v) / h * 0.12) return warm[Math.min(warm.length - 1, Math.floor((0.3 - u) / 0.3 * warm.length))];
      if (u > 0.86) return cor[n - 1]; const f = v / h; return f < -0.35 ? cor[n - 2] : f < 0.12 ? cor[u > 0.5 ? n - 2 : n - 3] : f < 0.6 ? cor[u > 0.55 ? n - 4 : n - 5] : cor[n - 6];
    }, ink);
  }
  /** Raio por pontos. w: largura do miolo. */
  bolt(pts, w, core, near, far, { ink = -1 } = {}) {
    const dist = (x, y) => { let b = 99; for (let i = 1; i < pts.length; i++) { const [ax, ay] = pts[i - 1], [bx, by] = pts[i], t = Math.max(0, Math.min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 || 1))); b = Math.min(b, Math.hypot(x - ax - (bx - ax) * t, y - ay - (by - ay) * t)); } return b; };
    this.shape((x, y) => { const d = dist(x, y); return d <= w / 2 ? core : d <= w / 2 + 0.85 ? near : far >= 0 && d <= w / 2 + 1.6 ? far : undefined; }, ink);
  }
  /** Nuvem de bolas; a luz vem de baixo (ly 1) ou de cima (ly -1). */
  cloud(balls, cor, { ly = -1, ink = INK } = {}) {
    this.shape((x, y) => { let c; for (const [cx, cy, r] of balls) { const dx = (x - cx) / r, dy = (y - cy) / r, d = Math.hypot(dx, dy); if (d <= 1) c = d > 0.84 && dy * ly < 0.35 ? cor[0] : band(cor, Math.min(0.999, Math.max(0.2, 0.5 + dy * ly * 0.62 - Math.abs(dx) * 0.25))); } return c; }, ink);
  }
  rock(cx, cy, r, seed = 1) {
    this.shape((x, y) => { const a = Math.atan2(y - cy, x - cx), d = Math.hypot(x - cx, y - cy) / (r * (1 + 0.09 * Math.sin(a * 3 + seed) + 0.06 * Math.sin(a * 5 - seed))); if (d > 1) return; const lit = ((x - cx) * 0.6 - (y - cy) * 0.6) / r; return STONE[Math.max(0, Math.min(4, Math.floor(1.6 + lit * 2.4 + (hash(x, y, seed) - 0.5) * 0.9)))]; });
  }
  /** Poça de luz deitada no chão. */
  pool(cx, cy, rx, ry, cor) { this.each((x, y) => { const d = Math.hypot((x - cx) / rx, (y - cy) / ry); return d > 1 ? -1 : band(cor, Math.min(0.999, 1.12 - d)); }); }
  floor(y0, cor, seed = 1) { this.each((x, y) => (y < y0 + Math.round(Math.sin(x * 0.7 + seed) * 0.7) ? -1 : cor[hash(x >> 1, y, seed) > 0.72 ? 2 : y - y0 < 1.5 ? 1 : hash(x, y, seed + 3) > 0.8 ? 1 : 0])); }
  /** Figura desenhada à mão: letras viram cores. */
  sprite(x, y, rows, cols) { rows.forEach((r, j) => [...r].forEach((k, i) => k !== "." && this.dot(x + i, y + j, cols[k]))); }
  /** Faíscas só onde ainda é fundo. */
  sparks(n, cols, { seed = 1, box = [3, 3, 28, 28], dir = null } = {}) {
    const r = rng(seed), free = new Set([INK, ...(this.dark || [])]); let k = 0;
    for (let i = 0; i < 400 && k < n; i++) { const x = Math.floor(box[0] + r() * (box[2] - box[0] + 1)), y = Math.floor(box[1] + r() * (box[3] - box[1] + 1)); if (!free.has(this.get(x, y))) continue; const c = cols[k % cols.length]; this.dot(x, y, c); if (dir && k % 3 === 0 && free.has(this.get(x + dir[0], y + dir[1]))) this.dot(x + dir[0], y + dir[1], cols[Math.min(cols.length - 1, (k % cols.length) + 1)]); k++; }
  }
  /** Brilho em cruz. */
  star(x, y, r, hi, lo) { for (let i = r; i > 0; i--) for (const [a, b] of [[i, 0], [-i, 0], [0, i], [0, -i]]) this.dot(x + a, y + b, i > r / 2 ? lo : hi); this.dot(x, y, hi); }
  bg(cols, o) { this.dark = cols; this.ground(cols, o); }
  /** Cantos cortados com borda irregular, como uma janelinha. */
  window() { this.each((x, y) => { const dx = Math.min(x, this.w - 1 - x), dy = Math.min(y, this.h - 1 - y); return dx + dy < 4 + (hash(x, y, 9) > 0.55 ? 1 : 0) || Math.min(dx, dy) < 1 ? INK : -1; }); }
  picture() { const px = new Uint8Array(this.w * this.h * 4); this.c.forEach((c, i) => c >= 0 && px.set([c >> 16, (c >> 8) & 255, c & 255, 255], i * 4)); return { w: this.w, h: this.h, px }; }
}

export function enlarge({ w, h, px }, k) {
  const out = new Uint8Array(w * h * k * k * 4); for (let y = 0; y < h * k; y++) for (let x = 0; x < w * k; x++) { const s = (Math.floor(y / k) * w + Math.floor(x / k)) * 4; out.set(px.subarray(s, s + 4), (y * w * k + x) * 4); }
  return { w: w * k, h: h * k, px: out };
}

export function png({ w, h, px }) {
  const raw = Buffer.alloc((w * 4 + 1) * h); for (let y = 0; y < h; y++) Buffer.from(px.buffer, px.byteOffset + y * w * 4, w * 4).copy(raw, y * (w * 4 + 1) + 1);
  const chunk = (t, d) => { const l = Buffer.alloc(4), td = Buffer.concat([Buffer.from(t), d]), c = Buffer.alloc(4); l.writeUInt32BE(d.length); c.writeUInt32BE(crc32(td)); return Buffer.concat([l, td, c]); };
  const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0))]);
}
