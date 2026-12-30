// Fogo Verdadeiro (fogo + gelo), desenhado com o PixelFX (https://github.com/patch-gg/pixelfx, licença MIT).
//
// A ideia: uma chama ROXA que não esfria em fumaça, esfria em gelo. A rampa de cor vai do branco ao rosado, ao
// roxo e à borda azul-índigo. Tudo o que o fogo solta termina em lasca e floco, de um gelo lilás.
//
// Cada efeito segue o formato de effects.mjs: (lib, opções) => { size, origin, duration, loop, draw | create }.

import { FLOOR, box } from "./effects.mjs";
import { prism, spears } from "./gelo.mjs";

/** A chama tem duas partes, desenhadas em separado para as cores não se misturarem: casca índigo e miolo rosado. */
const SHELL = [[1, 1, 7], [0.84, 0.92, 6], [0.62, 0.78, 5], [0.4, 0.56, 4]];
const CORE = [[1, 1, 3], [0.74, 0.86, 2], [0.48, 0.66, 1], [0.24, 0.42, 0]];

/** Línguas em pé: todas as cascas primeiro, depois os miolos. T: [x, y, altura, meia largura, ponta, semente, miolo 0..1]. */
function tongues(F, p, T, N, H, jit = 0.5, wob = 1.4) {
  for (const [x, y, h, w, sx, n] of T) F.flameTongue(p, x, y, h, w, sx, N, n, H, SHELL, jit, wob);
  for (const [x, y, h, w, sx, n, core = 0.62] of T) if (core > 0) F.flameTongue(p, x, y + 0.5, h * core, w * 0.6, sx * core, N, n + 3, H, CORE, jit * 0.7, wob * 0.6);
}

/** Lascas de gelo que o fogo cospe: riscos curtos claros e, de vez em quando, um floco. */
function shards({ core: K, ice: I }, p, t, C, { count, seed, from = 0, spread = 0.1, life = 0.4, at, big = 0.2 }) {
  const { rng, WHITE } = K;
  for (let i = 0; i < count; i++) {
    const q = rng(seed, i), age = t - from - q.range(0, spread), l = life * q.range(0.65, 1);
    if (age < 0 || age > l) continue;
    const k = age / l, [x, y, dx, dy] = at(q, k), n = Math.hypot(dx, dy) || 1, len = q.range(2, 5) * (1 - k * 0.6);
    if (q.next() < big) I.snowflake(p, x, y, q.range(1.6, 3.2), q.range(0, 6) + age * 5, { branches: [] }, C, { a: Math.min(1, 2 - 2 * k) });
    else p.line(x - (dx / n) * len, y - (dy / n) * len, x, y, (u) => (u > 0.6 ? WHITE : C[5]), 1.5 - k * 1.2);
  }
}

/**
 * Estouro: línguas de fogo abrem em coroa e CONGELAM no ar, da ponta para o miolo; a coroa de gelo segura um
 * instante com a brasa acesa dentro e estilhaça. r: raio em pixels.
 */
export function trueBlast(lib, { palette, ice, r, seed = 7 }) {
  const { core: K, fire: F } = lib, { fit, clamp, ease, TAU, WHITE, rng } = K, D = 0.7, FREEZE = 0.1, BREAK = 0.36, n = r < 36 ? 11 : r < 60 ? 14 : 18;
  // cada raio da coroa: ângulo, comprimento, largura, atraso; os do fundo primeiro
  const RAYS = Array.from({ length: n }, (_, i) => {
    const q = rng(seed, i), a = ((i + q.range(-0.28, 0.28)) / n) * TAU;
    return { a, l: r * (i % 2 ? q.range(0.92, 1.1) : q.range(0.62, 0.8)), w: r * q.range(0.13, 0.18) + 1.4, d: q.range(0, 0.03), i };
  }).sort((x, y) => Math.sin(x.a) - Math.sin(y.a));
  return {
    ...box(Math.ceil(r * 1.3 + 10), Math.ceil(r * 1.3 + 10), Math.ceil(r * 1.36 + 12), Math.ceil(r * 1.05 + 10)), duration: D, loop: false,
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), N = (rate, s = 0, off = 0) => F.noiseFor(0)(t, rate, s, off);
      const out = clamp((t - BREAK) / 0.1), up = r * 0.12;
      if (out < 1) for (const q of RAYS) {
        const c = Math.cos(q.a), s = Math.sin(q.a) * FLOOR - 0.16, m = Math.hypot(c, s), ux = c / m, uy = s / m;
        const grow = ease.outCubic(clamp((t - q.d) / 0.12)), L = q.l * m * grow, cold = clamp((t - FREEZE - q.d) / 0.13), x0 = c * r * 0.1, y0 = -up + s * r * 0.1;
        // o fogo some conforme o gelo desce por ele
        const hot = 1 - 0.62 * cold;
        if (t < BREAK) {
          const bend = N(4, q.i) * r * 0.1;
          F.flameBlade(p, x0, y0, ux, uy, L * hot, q.w * (1.35 - 0.35 * cold), bend, N, seed * 3 + q.i * 13, H, SHELL, 0.6, 1.4);
          F.flameBlade(p, x0, y0, ux, uy, L * hot * 0.72, q.w * 0.8, bend * 0.6, N, seed * 3 + q.i * 13 + 5, H, CORE, 0.5, 0.8);
        }
        if (cold > 0.05) {
          const from = L * (0.72 - 0.5 * cold), k = 1 + 0.25 * out;
          prism(K, p, x0 + ux * from * k, y0 + uy * from * k, x0 + ux * L * 1.06 * k, y0 + uy * L * 1.06 * k, q.w * 1.7 * (1 - 0.8 * out), C, { glow: 0.85 * (1 - cold) + 0.8 * out, glint: clamp((t - 0.2) / 0.16) * 1.6 - 0.3, dim: s < -0.3 ? 1 : 0, cut: 0.55, clear: 0.12, root: H[q.i % 2 ? 3 : 2] });
        }
      }
      // miolo: uma fogueira que arde no meio da coroa e só apaga quando ela quebra
      const core = ease.outBack(clamp(t / 0.12), 1.6) * (1 - ease.inQuad(clamp((t - 0.3) / 0.16)));
      if (core > 0.05) tongues(F, p, [[-0.22, -0.06, 0.6, 0.14], [0.22, -0.06, 0.54, 0.14], [0, 0, 0.92, 0.2], [-0.15, 0.09, 0.4, 0.13], [0.16, 0.09, 0.44, 0.13]].map(([x, y, h, w]) =>
        [x * r, y * r + r * 0.06, h * r * core * (0.92 + 0.16 * N(5, x * 40 + 9)), w * r * (0.6 + 0.4 * core) + 1, N(3, x * 30 + 4) * r * 0.12 - x * r * 0.2, seed * 9 + Math.round(x * 100), 0.72]), N, H, 0.6);
      // fagulhas quentes que saltam por cima do gelo
      for (let i = 0; i < 10 + r * 0.25; i++) {
        const q = rng(seed + 50, i), age = t - q.range(0, 0.06), life = q.range(0.22, 0.42), a = q.range(0, TAU), k = age / life;
        if (k < 0 || k > 1) continue;
        const d = r * q.range(0.6, 1.25) * ease.outCubic(k), x = Math.cos(a) * d, y = Math.sin(a) * d * FLOOR - up - 10 * Math.sin(Math.PI * k);
        p.line(x, y, x - Math.cos(a) * 4 * (1 - k), y - Math.sin(a) * 3 * (1 - k), k < 0.4 ? H[1] : k < 0.75 ? H[2] : H[3], 1.3 - 0.6 * k);
      }
      shards(lib, p, t, C, { count: Math.round(20 + r * 0.7), seed: seed + 31, from: BREAK - 0.03, spread: 0.05, life: 0.34, big: 0.24, at: (q, k) => {
        const a = q.range(0, TAU), d = r * (q.range(0.3, 1) + 0.3 * ease.outCubic(k)), c = Math.cos(a), s = Math.sin(a) * FLOOR;
        return [c * d, s * d - up + 9 * k * k, c, s];
      } });
      if (t < 0.05) (p.circle(0, -up, r * 0.24, WHITE), p.glow(0, -up, r * 1.1, H[1], 0.55));
      p.glow(0, -up, r * 0.95, H[2], 0.5 * clamp(1 - t / 0.4));
      p.glow(0, -up, r * 1.3, C[4], 0.45 * clamp(1 - Math.abs(t - 0.28) / 0.24));
    },
  };
}

/**
 * Lança-chamas em cone: línguas de fogo saem do cajado e a ponta de cada uma vira cristal, que se solta e
 * voa para a frente. reach: alcance em pixels.
 */
export function trueBreath(lib, { palette, ice, reach = 128, spread = 0.34, seed = 11 }) {
  const { core: K, fire: F } = lib, { fit, burst, fly, clamp, ease, WHITE, rng } = K, D = 0.46, R = reach, S = Math.sqrt(R / 120), sy = Math.ceil(Math.tan(spread) * R + 18), n = 9;
  const TONGUES = Array.from({ length: n }, (_, i) => {
    const q = rng(seed, 70, i), side = (i / (n - 1)) * 2 - 1;
    return { a: side * spread * 0.92 + q.range(-0.03, 0.03), l: R * (1 - 0.2 * side * side) * q.range(0.76, 0.98), w: (4.6 + 2.2 * q.next()) * S, d: q.range(0, 0.06), i, side: Math.abs(side) };
  }).sort((x, y) => y.side - x.side);  // as do meio por cima
  return {
    ...box(8, R + 14, sy, sy), duration: D, loop: false,
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), NL = F.noiseFor(0), N = (rate, s = 0, off = 0) => NL(t, rate, s, off);
      const cores = [];
      for (const q of TONGUES) {
        const age = t - q.d;
        if (age < 0) continue;
        const c = Math.cos(q.a), s = Math.sin(q.a), tip = q.l * ease.outQuad(clamp(age / 0.14)), root = q.l * 0.7 * ease.inQuad(clamp((age - 0.12) / 0.17)), L = tip - root;
        if (L > 4) {
          const w = q.w * 1.45 * (1 - ease.inQuad(clamp((age - 0.12) / 0.17))), bend = N(4, q.i) * 7;
          F.flameBlade(p, c * root, s * root, c, s, L, w, bend, N, seed + q.i * 31, H, SHELL, 0.7, 1.8);
          cores.push(() => F.flameBlade(p, c * root, s * root, c, s, L * 0.68, w * 0.56, bend * 0.6, N, seed + q.i * 31 + 7, H, CORE, 0.5, 1));
        }
        // a ponta congela: um cristal que cresce, se solta e quebra
        const k = clamp((age - 0.07) / 0.09), go = clamp((age - 0.2) / 0.18), size = (0.1 + 0.06 * (q.i % 3)) * R * k * (1 - ease.inQuad(go));
        if (size > 2) { const x = c * (tip * 0.93 + R * 0.08 * go), y = s * (tip * 0.93 + R * 0.08 * go); prism(K, p, x - c * size * 0.6, y - s * size * 0.6, x + c * size * 0.5, y + s * size * 0.5, 3.4 + size * 0.24, C, { glow: 0.8 * (1 - k) + 0.6 * go, cut: 0.5, clear: 0.08 }); }
      }
      for (const draw of cores) draw();
      // bolas quentes no miolo, para o jato ter corpo; somem antes de esfriar de todo
      const balls = [];
      burst(14, seed, (q, i) => {
        const age = t - q.range(0, 0.13), life = q.range(0.16, 0.26);
        if (age < 0 || age > life) return;
        const far = 0.1 + 0.5 * Math.pow((i + q.next()) / 14, 0.8), a = q.range(-spread, spread) * 0.7, v = R * far * 8.4, k = age / life;
        const [x, y] = fly(4, 0, Math.cos(a) * v, Math.sin(a) * v, age, 0, 7);
        balls.push([far, x, y, 1 - 0.42 * k, (3 + 5.4 * far) * (0.5 + 0.5 * Math.min(1, age / 0.06)) * (1 - k * k) * S, q.next(), Math.cos(a), Math.sin(a)]);
      });
      balls.sort((a, b) => b[0] - a[0]);
      for (const [, x, y, k, s, f, dx, dy] of balls) if (s > 0.8) F.firePuff(p, x, y, k, s, f * 0.5, H, 0.1, dx, dy);
      shards(lib, p, t, C, { count: 34, seed: seed + 3, from: 0.06, spread: 0.18, life: 0.3, big: 0.3, at: (q, k) => {
        const a = q.range(-spread, spread), d = R * (0.36 + 0.66 * Math.sqrt(q.next()) * (0.6 + 0.4 * k)), c = Math.cos(a), s = Math.sin(a);
        return [c * d, s * d - 3 * k, c, s];
      } });
      const m = clamp(1 - t / 0.24);
      if (m > 0) (p.ellipse(4, 0, 5 * m + 1, 3.6 * m + 0.6, H[1]), p.ellipse(4, 0, 3 * m, 2.2 * m, WHITE));
      p.glow(6, 0, 20, H[2], 0.5 * m);
      p.glowLine(6, 0, R * 0.55 * Math.min(1, t * 6), 0, 16, H[2], 0.26 * clamp(1 - t / 0.34));
      p.glow(R * 0.78, 0, R * 0.32, C[4], 0.34 * clamp(1 - Math.abs(t - 0.2) / 0.22));
    },
  };
}

/**
 * Pira: coluna de fogo que sobe do chão, queima e apaga. Quadros: sobe [0, hold), queima [hold, hold+laço),
 * apaga o resto. h: altura em pixels; w: meia largura do pé.
 */
export function truePyre(lib, { palette, ice, h = 100, w = 11, seed = 4 }) {
  const { core: K, fire: F } = lib, { fit, clamp, ease, TAU } = K, RISE = 0.2, HOLD = 0.8, DIE = 0.35, D = RISE + HOLD + DIE;
  const T = [[-0.85, -3, 0.5, 0.5, 1], [0.85, -3, 0.46, 0.5, 1], [-0.42, -2, 0.76, 0.62, 1], [0.46, -2, 0.7, 0.62, 1], [0, 0, 1, 0.9, 0], [-0.62, 2, 0.4, 0.46, 0], [0.6, 2, 0.44, 0.46, 0], [0.05, 3, 0.52, 0.5, 0]];
  return {
    ...box(Math.ceil(w * 2 + 18), Math.ceil(w * 2 + 18), Math.ceil(h * 1.22 + 14), 14), duration: D, loop: false, hold: [RISE, RISE + HOLD],
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), NL = F.noiseFor(HOLD), lt = t - RISE, N = (rate, s = 0, off = 0) => NL(lt, rate, s, off);
      const up = ease.outBack(clamp(t / RISE), 1.3), out = clamp((t - RISE - HOLD) / DIE), k = up * (1 - ease.inQuad(out));
      // pé: anel de línguas baixas em volta, para a coluna nascer do chão
      const foot = (back) => tongues(F, p, Array.from({ length: 10 }, (_, i) => {
        const a = (i / 10) * TAU + 0.2;
        return [Math.cos(a) * w * 1.5, Math.sin(a) * w * 0.9 + 1, h * (0.14 + 0.05 * N(5, i + 60)) * k, 3 + w * 0.12, N(3, i + 80) * 3, seed + i * 17, 0.55];
      }).filter((q) => q[1] < 1 === back), N, H, 0.5);
      foot(true);
      tongues(F, p, T.map(([x, y, hh, ww], i) => {
        const high = h * hh * k * (0.94 + 0.1 * N(4, i + 5));
        return [x * w, y, high, w * ww * 1.15 * (0.5 + 0.5 * k), N(2.4, i + 30) * (3 + high * 0.05) - x * 3, seed * 5 + i * 29, Math.abs(x) > 0.7 ? 0 : 0.7];
      }), N, H, 0.8, 1.6 + h * 0.03);
      foot(false);
      // bolas de fogo que se soltam e esfriam em índigo subindo
      F.looped(lt, HOLD, 14, seed + 100, (q) => ({ x: q.range(-1, 1) * w, y: -h * q.range(0.15, 0.75), vx: q.range(-14, 14), vy: -q.range(50, 120), life: q.range(0.24, 0.5), s: w * q.range(0.16, 0.34), f: q.next() }), (q, age) =>
        k > 0.3 && F.firePuff(p, q.x + q.vx * age, (q.y + q.vy * age) * k, (1 - age / q.life) * (1 - out), q.s, q.f, H, 0.06));
      // lascas e flocos girando em volta: é fogo, mas é gelo
      F.looped(lt, HOLD, 26, seed + 200, (q) => ({ a: q.range(0, TAU), v: q.range(5, 8), y: q.range(0.02, 0.5), up: q.range(0.4, 0.9), life: q.range(0.45, 0.8), d: q.range(1.5, 2.1), big: q.chance(0.3) }), (q, age) => {
        const a = q.a + age * q.v, y = -h * (q.y + q.up * age) * k, d = w * q.d * (1 - 0.25 * age), x = Math.cos(a) * d, yy = y + Math.sin(a) * d * 0.4, on = Math.sin((Math.PI * age) / q.life) * (1 - out);
        if (on < 0.2 || (Math.sin(a) < 0 && Math.abs(x) < w * 0.7)) return;
        if (q.big) lib.ice.snowflake(p, x, yy, 2.4, a, { branches: [] }, C, { a: Math.min(1, on * 1.6) });
        else p.line(x - Math.cos(a + 1.57) * 3, yy - Math.sin(a + 1.57) * 1.2, x, yy, (u) => (u > 0.5 ? C[7] : C[5]), on * 1.5);
      });
      p.glow(0, -h * 0.25, h * 0.5, H[3], 0.4 * k);
      p.glow(0, -h * 0.65, h * 0.5, C[4], 0.32 * k);
      p.glow(0, 0, w * 3, H[2], 0.3 * k);
    },
  };
}

/**
 * Estaca em chamas: o feixe deitado das estacas de gelo (a ponta para a direita da folha; no jogo ele gira para a
 * direção do golpe) com o fogo correndo por ele no sentido da ponta. Queima sem derreter e estoura para a frente.
 * Mesmos trechos (brota, fica, quebra). len: comprimento em pixels.
 */
export function burningStake(lib, { palette, ice, len = 38, seed = 6 }) {
  const { core: K, fire: F } = lib, { fit, clamp, ease, TAU, Rng, rng } = K, GROW = 0.2, HOLD = 0.8, BREAK = 0.45, D = GROW + HOLD + BREAK, S = Math.ceil(len * 0.72 + 12);
  const T = spears(new Rng(seed), len);
  return {
    ...box(Math.ceil(len * 0.45 + 12), Math.ceil(len * 1.8 + 16), S, S), duration: D, loop: false, hold: [GROW, GROW + HOLD],
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), NL = F.noiseFor(HOLD), lt = t - GROW, N = (rate, s = 0, off = 0) => NL(lt, rate, s, off);
      const up = GROW + HOLD, out = clamp((t - up) / 0.22), fire = ease.outBack(clamp((t - 0.04) / 0.2), 1.4) * (1 - out), run = lt / HOLD;
      // uma lâmina de fogo por trás de cada prisma, que passa da ponta dele
      if (fire > 0.05) T.forEach((q, i) => F.flameBlade(p, q.x - q.ux * 3, q.y - q.uy * 3, q.ux, q.uy, q.l * 1.32 * fire * (0.9 + 0.16 * N(4, i)), q.w * 0.92, N(3, i + 20) * len * 0.1, N, seed * 7 + i * 23, H, SHELL, 0.7, 1.8));
      if (t < up) for (const q of T) {
        const k = ease.outBack(clamp((t - q.d) / (GROW - 0.08)), 1.7);
        if (k > 0.02) prism(K, p, q.x, q.y, q.x + q.ux * q.l * k, q.y + q.uy * q.l * k, q.w * 0.94, C, { glow: 0.9 * clamp(1 - (t - q.d) / 0.12), glint: run > 0 ? run * 1.7 - 0.3 - q.d * 3 : -1, dim: q.dim, cut: q.cut, clear: 0.2, root: H[3] });
      }
      // e labaredas curtas na frente, saindo do pé
      if (fire > 0.05) [[-0.75, 0.42], [0.72, 0.4], [-0.34, 0.5], [0.3, 0.52], [0, 0.44]].forEach(([a, l], i) => {
        const ux = Math.cos(a), uy = Math.sin(a), L = len * l * fire * (0.86 + 0.24 * N(5, i + 40)), w = len * 0.085 + 0.8, bend = N(3, i + 60) * 3;
        F.flameBlade(p, -ux * 2, -uy * 2 + a * 3, ux, uy, L, w, bend, N, seed * 5 + i * 31, H, SHELL, 0.5, 1.2);
        F.flameBlade(p, -ux * 2, -uy * 2 + a * 3, ux, uy, L * 0.66, w * 0.58, bend * 0.6, N, seed * 5 + i * 31 + 9, H, CORE, 0.4, 0.8);
      });
      // bolas de fogo que se soltam e seguem para a frente
      F.looped(lt, HOLD, 14, seed + 40, (q) => ({ x: len * q.range(0.1, 0.9), y: q.range(-0.26, 0.26) * len, vx: q.range(24, 70), vy: q.range(-14, 14), life: q.range(0.24, 0.42), s: q.range(1.1, 2.2), f: q.next() }), (q, age) =>
        fire > 0.4 && F.firePuff(p, q.x + q.vx * age, q.y + q.vy * age, 1 - age / q.life, q.s, q.f, H, 0.06, 1, 0));
      if (t >= up) {
        shards(lib, p, t, C, { count: Math.round(26 + len * 0.4), seed: seed + 5, from: up, spread: 0.04, life: 0.42, big: 0.22, at: (q, k) => {
          const a = q.range(-0.7, 0.7), d = len * (q.range(0.2, 0.9) + 0.5 * ease.outCubic(k)), c = Math.cos(a), s = Math.sin(a);
          return [c * d, s * d * 0.8, c, s];
        } });
        for (let i = 0; i < 12; i++) {
          const q = rng(seed + 60, i), a = q.range(0, TAU), k = clamp((t - up) / q.range(0.24, 0.4)), d = len * q.range(0.15, 0.45) * ease.outCubic(k);
          if (k < 1) F.firePuff(p, len * (0.4 + 0.4 * k) + Math.cos(a) * d, Math.sin(a) * d * 0.7, 1 - k, len * q.range(0.08, 0.15), q.next(), H, 0.1, 1, 0);
        }
        p.glow(len * 0.5, 0, len * 0.9, H[2], 0.55 * clamp(1 - (t - up) / 0.16));
      }
      p.glow(len * 0.3, 0, len * 0.7, H[3], 0.34 * fire);
      p.glow(len * 0.8, 0, len * 0.6, C[4], 0.26 * fire);
    },
  };
}

/** Chama fria que não para de queimar (chão, inimigo em Fogo Verdadeiro). h: altura; w: quanto ela é larga. */
export function trueFlame(lib, { palette, ice, h = 15, w = 1, seed = 5 }) {
  const { core: K, fire: F } = lib, { fit, rng, WHITE } = K, D = 0.8;
  const T = [[-2.8, -1, 0.56, 2.1, 0.45], [2.9, -1, 0.5, 2.1, 0.45], [-1.3, 0, 0.8, 2.4, 0.6], [1.6, 0.4, 0.66, 2.3, 0.6], [0, 0.8, 1, 3, 0.66]];
  return {
    ...box(Math.ceil(8 + 5 * w), Math.ceil(8 + 5 * w), Math.ceil(h * 1.5 + 6), 6), duration: D, loop: true,
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), NL = F.noiseFor(D), N = (rate, s = 0, off = 0) => NL(t, rate, s, off);
      tongues(F, p, T.map(([x, y, a, b, core], i) => [x * w, y, h * a * (0.9 + 0.2 * N(4, i)), b * w, N(2.5, i + 20) * (1.5 + h * 0.08), seed * 7 + i * 23, core]), N, H, 0.35, 0.9 + h * 0.03);
      // faíscas que sobem e viram gelo
      for (let i = 0; i < 4; i++) {
        const q = rng(seed + 40, i), k = (t / D + q.next()) % 1, x = q.range(-4, 4) * w + Math.sin(k * 6 + i) * 2, y = -h * (0.4 + k);
        p.dot(x, y, k < 0.35 ? H[1] : k < 0.65 ? WHITE : C[5], 1.3 - k);
      }
      p.glow(0, -h * 0.3, h * 0.8, H[2], 0.3);
      p.glow(0, -h * 0.7, h * 0.9, C[4], 0.26);
    },
  };
}

/** Labareda: sobe de uma vez, some e deixa lascas. Para anéis e rastros. h: altura. */
export function trueBurst(lib, { palette, ice, h = 34, seed = 3 }) {
  const { core: K, fire: F } = lib, { fit, clamp, ease } = K, D = 0.5;
  return {
    ...box(20, 20, h + 12, 8), duration: D, loop: false,
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), NL = F.noiseFor(0), N = (rate, s = 0, off = 0) => NL(t, rate, s, off);
      const list = [[-6, -1, 0.6, 3.4, 0.04], [6, -1, 0.56, 3.4, 0.05], [0, 0, 1, 5.2, 0], [-3.4, 2, 0.46, 3.2, 0.03], [3.6, 2, 0.5, 3.2, 0.03]].map(([x, y, a, b, d], i) => {
        const u = clamp((t - d) / 0.36), k = u <= 0 || u >= 1 ? 0 : u < 0.3 ? ease.outBack(u / 0.3) : 1 - ease.inQuad((u - 0.3) / 0.7);
        return [x, y, h * a * k, b * (0.5 + 0.5 * k), N(5, i) * 5, seed * 5 + i * 31, 0.62];
      }).filter((q) => q[2] > 1.5);
      tongues(F, p, list, N, H, 0.4);
      shards(lib, p, t, C, { count: 9, seed: seed + 8, from: 0.14, spread: 0.12, life: 0.24, big: 0.2, at: (q, k) => {
        const s = q.range(-1, 1);
        return [s * (5 + 9 * k), -h * q.range(0.3, 0.95) - 6 * k, s, -0.6];
      } });
      p.glow(0, -h * 0.35, h * 0.72, H[2], 0.36 * Math.max(0, 1 - t / 0.36));
      p.glow(0, -h * 0.6, h * 0.7, C[4], 0.3 * Math.max(0, 1 - t / 0.45));
    },
  };
}

/** Estalo do acerto: metade faísca de fogo, metade lasca de gelo. */
export function trueHit(lib, { palette, ice, r = 15, seed = 3 }) {
  const { core: K, fire: F } = lib, { fit, clamp, ease, TAU, WHITE, rng } = K, D = 0.34, S = r + 12;
  return {
    ...box(S, S, S, S), duration: D, loop: false,
    draw(p, t) {
      const H = F.hotFirst(fit(palette, 9)), C = fit(ice, 8), k = clamp(t / 0.3);
      for (let i = 0; i < 9; i++) {
        const q = rng(seed, i), a = q.range(0, TAU), u = clamp((t - q.range(0, 0.05)) / q.range(0.2, 0.3)), d = r * q.range(0.25, 0.75) * ease.outCubic(u);
        if (u < 1) F.firePuff(p, Math.cos(a) * d, Math.sin(a) * d - 6 * u, 1 - u, q.range(2.4, 4.2), q.next(), H, 0.12);
      }
      shards(lib, p, t, C, { count: 13, seed: seed + 9, spread: 0.03, life: 0.3, big: 0.16, at: (q, v) => {
        const a = q.range(0, TAU), d = r * (0.25 + 0.85 * ease.outCubic(v)), c = Math.cos(a), s = Math.sin(a);
        return [c * d, s * d + 5 * v * v, c, s];
      } });
      if (t < 0.07) (p.circle(0, 0, 5 - t * 30, H[1]), p.circle(0, 0, 3.4 - t * 24, WHITE));
      p.glow(0, 0, r * 1.25, k < 0.4 ? H[2] : C[4], 0.55 * (1 - k));
    },
  };
}
