// O gelo do magic!, desenhado com o PixelFX (https://github.com/patch-gg/pixelfx, licença MIT).
//
// A ideia: gelo é luz atravessando vidro. Nada de contorno preto nem de espinho fino: prismas largos de três
// faces (clara, acesa e funda), meio transparentes, com a borda de cima branca. Quando quebra vira pó de
// diamante e floco, não um monte de risco escuro.
//
// Cada efeito segue o formato de effects.mjs: (lib, opções) => { size, origin, duration, loop, draw | create }.

import { FLOOR, box } from "./effects.mjs";

/**
 * Prisma de gelo em pé: base em (bx, by), ponta em (tx, ty), w de largura. C: rampa do escuro ao claro (8).
 * glow 0..1: clarão branco; glint 0..1: brilho que corre pelo cristal (-1 = nenhum); dim: tons mais escuro
 * (fileira de trás); clear: quanto se vê através das faces do meio; root: cor do pé (brasa presa no gelo).
 */
export function prism(K, p, bx, by, tx, ty, w, C, { glow = 0, glint = -1, dim = 0, cut = 0.66, clear = 0.16, root = null } = {}) {
  const { clamp, mix, WHITE } = K, dx = tx - bx, dy = ty - by, L = Math.hypot(dx, dy);
  if (L < 2 || w < 0.8) return;
  const ux = dx / L, uy = dy / L, nx = -uy, ny = ux, hw = w / 2, T = (i) => C[clamp(i - dim, 0, 7)];
  // o corpo alarga um pouco e fecha numa ponta talhada, com o bico fora do centro
  const half = (u) => hw * (u < cut ? 0.74 + 0.26 * (u / cut) : Math.max(0, (1 - u) / (1 - cut)));
  const mid = (u) => (u < cut ? 0 : -hw * 0.22 * ((u - cut) / (1 - cut)));
  const pad = hw + 2;
  p.each(Math.min(bx, tx) - pad, Math.min(by, ty) - pad, Math.max(bx, tx) + pad, Math.max(by, ty) + 2, (x, y, sx, sy) => {
    const rx = x - bx, ry = y - by, u = (rx * ux + ry * uy) / L;
    if (u < 0 || u > 1) return;
    const h = half(u), s = rx * nx + ry * ny - mid(u), v = s / Math.max(0.6, h);
    if (Math.abs(s) > h + 0.35) return;
    const tip = u > cut, k = tip ? (u - cut) / (1 - cut) : 0;
    let c, a = 1 - clear;
    if (s < -h + 0.75) (c = T(7)), (a = 1);                       // borda que pega a luz
    else if (s > h - 0.75) (c = T(2)), (a = 1);                   // borda na sombra
    else if (Math.abs(v + 0.2 - 0.3 * k) < 0.9 / Math.max(1.6, h)) (c = T(7)), (a = 0.95); // aresta da frente
    else if (v < -0.2 + 0.3 * k) c = tip ? T(6) : T(5);           // face clara
    else if (v < 0.42 - 0.5 * k) c = tip ? T(5) : T(4);           // face do meio
    else (c = tip ? T(3) : T(2)), (a = 1 - clear * 0.5);          // face funda
    // o talho da ponta é uma linha clara; o pé mergulha no azul e some na geada
    if (Math.abs((u - cut) * L) < 0.7 && Math.abs(v) < 0.86) (c = T(7)), (a = 0.95);
    if (root !== null && u < 0.6) c = mix(c, root, 0.85 * (1 - u / 0.6));
    else if (root === null && u < 0.3) c = mix(c, T(2), 0.5 * (1 - u / 0.3));
    if (glint >= 0) {
      const g = Math.abs(u + v * 0.12 - glint) * L;
      if (g < 1.1) c = WHITE;
      else if (g < 2.6) c = mix(c, WHITE, 0.45);
    }
    if (glow > 0) c = mix(c, WHITE, glow);
    p.blendPx(sx, sy, c, a);
  });
}

/** Brilho de quatro pontas, de um pixel de largura. */
function twinkle(p, x, y, r, c, core) {
  x = Math.round(x), y = Math.round(y);
  for (let i = 1; i <= r; i++) for (const [dx, dy] of [[i, 0], [-i, 0], [0, i], [0, -i]]) p.dot(x + dx, y + dy, c, 1.15 - i / (r + 1));
  p.px(x, y, core);
  p.glow(x, y, r + 4, c, 0.35);
}

/** Pó de diamante: pontos que piscam descendo devagar. from/to em segundos. */
function dust(K, p, t, { count, seed, from, life, place, C, rise = 0, fall = 16 }) {
  const { rng, clamp, WHITE } = K;
  for (let i = 0; i < count; i++) {
    const q = rng(seed, i), age = t - from - q.range(0, 0.08), l = life * q.range(0.6, 1);
    if (age < 0 || age > l) continue;
    const k = age / l, [x, y] = place(q, k), blink = Math.sin(age * q.range(22, 40) + q.range(0, 6));
    if (blink < -0.2) continue;
    const yy = y - rise * Math.sin(Math.min(1, k * 1.6) * Math.PI * 0.5) + fall * k * k;
    if (blink > 0.86 && i % 3 === 0) twinkle(p, x, yy, 2, C[6], WHITE);
    else p.dot(x, yy, k < 0.45 ? WHITE : k < 0.75 ? C[6] : C[5], clamp(1.7 - k * 1.5));
  }
}

/** Névoa fria: manchas achatadas e ralas que correm rente ao chão. */
function mist(K, p, t, { count, seed, from, life, reach, size, C, alpha = 0.3, start = 0.15 }) {
  const { rng, ease, clamp, TAU } = K;
  for (let i = 0; i < count; i++) {
    const q = rng(seed, i), age = t - from - q.range(0, 0.06), l = life * q.range(0.7, 1);
    if (age < 0 || age > l) continue;
    const k = age / l, a = (i / count) * TAU + q.range(-0.35, 0.35), d = reach * (start + (q.range(0.55, 1) - start) * ease.outCubic(k)), w = size * q.range(0.7, 1.2) * (0.6 + 0.7 * k);
    const cx = Math.cos(a) * d, cy = Math.sin(a) * d * FLOOR - 3 * k, al = alpha * clamp(age / 0.05) * Math.pow(1 - k, 1.3), c = i % 3 ? C[6] : C[5];
    p.each(cx - w, cy - w * 0.55, cx + w, cy + w * 0.55, (x, y, sx, sy) => {
      const u = ((x - cx) / w) ** 2 + ((y - cy) / (w * 0.55)) ** 2;
      if (u < 1) p.blendPx(sx, sy, c, al * (1 - u));
    });
  }
}

/**
 * Flor de geada: um floco de seis braços se abre deitado no chão, acende e vira pó. r: raio em pixels.
 * arcs: raios entre as pontas (Tormenta).
 */
export function frostBlast({ core: K, bolt: L }, { palette, r, seed = 6, arcs = false }) {
  const { fit, clamp, ease, rng, mix, TAU, WHITE } = K, D = 0.72, OPEN = 0.12, BREAK = 0.26;
  return {
    ...box(Math.ceil(r * 1.24 + 8), Math.ceil(r * 1.24 + 8), Math.ceil(r * 1.15 + 16), Math.ceil(r * 1.0 + 10)), duration: D, loop: false,
    create() {
      const C = fit(palette, 8), turn = 0.26 + (seed % 5) * 0.09;
      // peças do floco, da ponta para o centro: [ângulo, começo, fim, largura]
      const arms = [];
      for (let i = 0; i < 6; i++) {
        const a = turn + (i * TAU) / 6;
        arms.push({ a, r0: 0, r1: 0.98, w: 0.085, d: 0 }, { a: a + TAU / 12, r0: 0, r1: 0.5, w: 0.075, d: 0.02 });
        for (const [at, len] of [[0.42, 0.34], [0.64, 0.24]]) for (const s of [-1, 1]) arms.push({ a, at, side: s, len, w: 0.05, d: 0.04 + at * 0.05 });
      }
      const pos = (a, d) => [Math.cos(a) * d * r, Math.sin(a) * d * r * FLOOR];
      const blade = (p, q, k, heat, fade) => {
        const [x0, y0] = q.at ? pos(q.a, q.at) : pos(q.a, q.r0), dir = q.at ? q.a + (q.side * Math.PI) / 3 : q.a, l = (q.at ? q.len : q.r1 - q.r0) * r * k;
        const ex = Math.cos(dir) * l, ey = Math.sin(dir) * l * FLOOR, n = Math.hypot(ex, ey) || 1, w = Math.max(1, q.w * r), nx = -ey / n, ny = ex / n;
        p.each(Math.min(x0, x0 + ex) - w, Math.min(y0, y0 + ey) - w, Math.max(x0, x0 + ex) + w, Math.max(y0, y0 + ey) + w, (x, y, sx, sy) => {
          const rx = x - x0, ry = y - y0, u = (rx * ex + ry * ey) / (n * n), s = rx * nx + ry * ny;
          if (u < 0 || u > 1) return;
          const h = w * (u < 0.72 ? 0.55 + 0.45 * (u / 0.72) : (1 - u) / 0.28) + 0.3;
          if (Math.abs(s) > h) return;
          let c = Math.abs(s) < 0.55 ? C[7] : s * (ny > 0 ? -1 : 1) > 0 ? C[6] : C[4];
          if (Math.abs(s) > h - 0.7) c = s * (ny > 0 ? -1 : 1) > 0 ? C[7] : C[3];
          p.blendPx(sx, sy, mix(c, WHITE, heat), fade);
        });
      };
      let t = 0;
      return {
        update(dt) { t += dt; },
        draw(p) {
          mist(K, p, t, { count: Math.round(12 + r * 0.22), seed, from: 0, life: 0.62, reach: r * 1.02, size: r * 0.2 + 3, C, alpha: 0.36 });
          const gone = clamp((t - BREAK) / 0.16), heat = clamp(1 - t / 0.12) * 0.9 + (t > BREAK ? 0.6 * (1 - gone) : 0);
          if (gone < 1) for (const q of arms) {
            const k = ease.outCubic(clamp((t - q.d) / OPEN));
            if (k > 0.02) blade(p, q, k, heat, 0.96 * (1 - gone));
          }
          // o coração: uma placa de seis lados
          const heart = ease.outBack(clamp(t / 0.1), 1.6) * (1 - gone);
          if (heart > 0) p.poly(Array.from({ length: 6 }, (_, i) => { const [x, y] = pos(turn + TAU / 12 + (i * TAU) / 6, 0.15 * heart); return [x, y]; }), heat > 0.2 ? WHITE : C[6]);
          if (t < 0.16) p.glow(0, -3, r * 0.9, WHITE, 0.5 * (1 - t / 0.16));
          p.glow(0, -3, r * 1.15, C[5], 0.5 * clamp(1 - t / 0.42));
          if (arcs && t < 0.4) {
            const g = rng(seed, 3, Math.floor(t * 20 + 1e-4)), left = 1 - t / 0.4;
            for (let i = 0; i < 2 + Math.round(3 * left); i++) {
              const [ax, ay] = pos(turn + (g.int(0, 5) * TAU) / 6, 0.95), [bx, by] = pos(turn + (g.int(0, 5) * TAU) / 6, 0.7);
              L.crackle(p, L.zigzag(g, ax, ay, bx, by, 0.3, 0.35), 0.35 + 0.6 * left, C, 0.35);
            }
          }
          dust(K, p, t, { count: Math.round(26 + r * 0.9), seed: seed + 3, from: BREAK - 0.02, life: 0.46, C, rise: 8 + r * 0.16, fall: 8, place: (q, k) => pos(q.range(0, TAU), Math.sqrt(q.range(0.03, 1)) * (0.86 + 0.16 * k)) });
        },
      };
    },
  };
}

/** Vento de neve em espiral, em laço: véus compridos e lisos com flocos de verdade no meio. r: raio. */
export function gust({ core: K, ice: I }, { palette, seed = 4, r = 24 }) {
  const { fit, cycle, TAU, WHITE } = K, D = 1.2;
  return {
    ...box(r + 14, r + 14, r + 14, r + 6), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8);
      // véus: arcos largos que afinam nas duas pontas
      cycle(t, D, 9, seed, (g) => g.range(0.7, 1.15), (age, life, q) => {
        const k = age / life, a0 = q.range(0, TAU) + age * 3.4, d = r * q.range(0.35, 1), lift = q.range(0, 9) + 5 * k, long = q.range(1.1, 1.9), wide = r * q.range(0.07, 0.13), al = 0.34 * Math.sin(Math.PI * k), n = Math.ceil(long * d);
        for (let j = 0; j <= n; j++) {
          const u = j / n, a = a0 - u * long, w = wide * Math.sin(Math.PI * Math.min(1, u * 0.9 + 0.08)), x = Math.cos(a) * d, y = Math.sin(a) * d * FLOOR - lift;
          for (let s = -w; s <= w; s++) p.blend(x, y + s * 0.8, s < -w * 0.3 ? C[7] : C[6], al * (1 - Math.abs(s) / (w + 1)) * (1 - u * 0.5));
        }
      });
      // neve miúda levada pelo vento
      cycle(t, D, 26, seed + 1, (g) => g.range(0.5, 1), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU) + age * q.range(3, 4.6), d = r * q.range(0.15, 1.12), x = Math.cos(a) * d, y = Math.sin(a) * d * FLOOR - q.range(0, 14) - age * 5, on = Math.sin(Math.PI * k) * 1.5;
        p.dot(x, y, WHITE, on);
        p.dot(x - Math.cos(a + 1.57) * 1.2, y - Math.sin(a + 1.57) * FLOOR, C[5], on * 0.7);
      });
      // flocos grandes, que giram devagar
      cycle(t, D, 5, seed + 2, (g) => g.range(0.8, 1.15), (age, life, q, i) => {
        const k = age / life, a = q.range(0, TAU) + age * 2.6, d = r * q.range(0.3, 0.95), on = Math.sin(Math.PI * k);
        if (on > 0.25) I.snowflake(p, Math.cos(a) * d, Math.sin(a) * d * FLOOR - 6 - age * 6, i % 2 ? 2.4 : 3.6, age * 2.2, { branches: [], fork: false }, C, { a: Math.min(1, on * 1.4) });
      });
      p.glow(0, -5, r * 1.1, C[4], 0.12);
    },
  };
}

/** Lança: um prisma comprido com um redemoinho de geada atrás. Voa para a direita da folha. len: comprimento. */
export function lance({ core: K, ice: I }, { palette, len = 26, w = 7, seed = 4 }) {
  const { fit, cycle, TAU, WHITE } = K, D = 0.6, TAIL = 44;
  return {
    ...box(len + TAIL, 14, 18, 18), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), ph = (t / D) * TAU;
      // cauda: fita fria que afina
      for (let s = 0; s < TAIL; s += 0.5) {
        const u = s / TAIL, half = w * 0.42 * (1 - u) ** 1.3;
        for (let y = -half; y <= half; y += 0.5) p.blend(-len + 4 - s, y, u < 0.3 ? C[6] : C[5], 0.34 * (1 - u));
      }
      // duas espirais de geada em volta do corpo
      for (const side of [0, Math.PI]) for (let s = -6; s < TAIL + len * 0.6; s += 0.5) {
        const u = (s + 6) / (TAIL + len * 0.6 + 6), y = Math.sin(s * 0.26 + ph * 2 + side) * (w * 0.62 + 2.4 * u), front = Math.cos(s * 0.26 + ph * 2 + side) > 0;
        if (front || s > len) p.dot(-s - 2, y, u < 0.4 ? C[7] : u < 0.7 ? C[6] : C[4], 1.25 * (1 - u));
      }
      prism(K, p, -len, 0, 8, 0, w, C, { cut: 0.6, clear: 0.05, glint: (t / D) * 1.5 - 0.2 });
      // aletas de cristal atrás da ponta
      for (const s of [-1, 1]) prism(K, p, -len * 0.62, s * 1.5, -len * 0.98, s * (w * 0.95), w * 0.42, C, { cut: 0.5, clear: 0.1 });
      cycle(t, D, 12, seed, (g) => g.range(0.3, 0.55), (age, life, q) => {
        const k = age / life, x = -len * 0.6 - q.range(0, 10) - age * q.range(30, 70), y = q.range(-5, 5) + q.range(-14, 14) * age;
        if (q.chance(0.25)) I.snowflake(p, x, y, 2.2, age * 6, { branches: [] }, C, { a: 1 - k });
        else p.dot(x, y, k < 0.5 ? WHITE : C[6], 1.4 * (1 - k));
      });
      p.glow(2, 0, 15, C[5], 0.42);
      p.glowLine(0, 0, -len - TAIL * 0.4, 0, 9, C[4], 0.24);
    },
  };
}

/** Estalo do acerto: um floco que acende e lascas claras. zap: com raios (Tormenta). */
export function chip({ core: K, ice: I, bolt: L }, { palette, r = 14, seed = 3, zap = false }) {
  const { fit, clamp, ease, rng, Rng, TAU, WHITE } = K, D = 0.4, S = r + 12;
  return {
    ...box(S, S, S, S), duration: D, loop: false,
    create() {
      const C = fit(palette, 8), R = new Rng(seed), bits = Array.from({ length: 11 }, (_, i) => ({ a: (i / 11) * TAU + R.range(-0.2, 0.2), v: R.range(0.55, 1.15), l: R.range(3, 6.5), d: R.range(0, 0.03) }));
      let t = 0;
      return {
        update(dt) { t += dt; },
        draw(p) {
          const k = clamp(t / 0.3), open = ease.outCubic(clamp(t / 0.09));
          if (t < 0.2) I.snowflake(p, 0, 0, r * 0.62 * open + 1, seed * 0.4 + t * 1.5, { branches: [[0.55, 0.36]], fork: false }, C, { hot: clamp(1 - t / 0.12), a: clamp((0.22 - t) / 0.08) });
          for (const b of bits) {
            const u = clamp((t - b.d) / 0.34), d = r * b.v * ease.outCubic(u), l = b.l * (1 - u), c = Math.cos(b.a), s = Math.sin(b.a);
            if (u <= 0 || u >= 1 || l < 0.8) continue;
            p.line(c * (d - l), s * (d - l) + 7 * u * u, c * d, s * d + 7 * u * u, (v) => (v > 0.5 ? WHITE : C[5]), 1.5 - u);
          }
          if (zap && t < 0.17) {
            const f = Math.floor(t * 30 + 1e-4), g = rng(seed, 31, f);
            for (let i = 0; i < 5 - f; i++) {
              const a = (i / 5) * TAU + g.range(-0.5, 0.5), l = r * g.range(0.6, 1.1);
              L.crackle(p, L.zigzag(g, 0, 0, Math.cos(a) * l, Math.sin(a) * l, 0.34, 0.4), 0.9 - 2.5 * t, C, 0.3);
            }
          }
          dust(K, p, t, { count: 12, seed: seed + 2, from: 0.05, life: 0.33, C, fall: 9, place: (q, u) => { const a = q.range(0, TAU), d = r * q.range(0.3, 0.95) * (0.6 + 0.4 * u); return [Math.cos(a) * d, Math.sin(a) * d]; } });
          p.glow(0, 0, r * 1.3, C[5], 0.55 * (1 - k));
        },
      };
    },
  };
}

/**
 * Prisão de gelo de quem congelou: um cristal grande em volta do corpo. O miolo é quase todo transparente (o
 * inimigo aparece dentro) e a borda é que brilha. Em laço; h: altura em pixels.
 */
export function prison({ core: K }, { palette, h = 40, seed = 3 }) {
  const { fit, clamp, mix, noise2, WHITE } = K, D = 1.6, W = Math.ceil(h * 0.42 + 10);
  // meia largura por altura (0 = pé, 1 = ponta): bojudo embaixo, talhado em cima
  const EDGE = [[0, 0.3], [0.1, 0.34], [0.62, 0.36], [0.84, 0.22], [1, 0.03]];
  const half = (v) => { for (let i = 1; i < EDGE.length; i++) if (v <= EDGE[i][0]) { const [a, x] = EDGE[i - 1], [b, y] = EDGE[i]; return h * (x + ((y - x) * (v - a)) / (b - a)); } return 0; };
  return {
    ...box(W, W, h + 10, 10), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), run = t / D;
      p.each(-W, -h - 1, W, 1, (x, y, sx, sy) => {
        const v = clamp(-y / h), w = half(v), d = w - Math.abs(x);
        if (d < -0.3 || y > 0) return;
        const u = x / Math.max(1, w), face = u < -0.36 ? 0 : u < 0.4 ? 1 : 2;
        let c = [C[6], C[5], C[3]][face], a = [0.42, 0.2, 0.46][face];
        if (d < 1.2) (c = u < 0 ? WHITE : C[4]), (a = 0.95);
        else if (d < 2.2) (c = u < 0 ? C[6] : C[3]), (a = 0.7);
        else if (Math.abs(u + 0.36) * w < 0.7 || Math.abs(u - 0.4) * w < 0.6) (c = C[7]), (a = 0.55);
        if (Math.abs((v - 0.62 - Math.abs(u) * 0.06) * h) < 0.7) (c = C[7]), (a = 0.7);
        // trincas brancas presas no gelo e o pé bem mais denso
        if (Math.abs(noise2(x * 0.2 + 3, y * 0.2, seed)) < 0.035) (c = C[7]), (a = Math.max(a, 0.6));
        if (v < 0.22) (a = Math.max(a, 0.72 - v * 1.6)), (c = d < 1.2 ? c : mix(c, C[5], 0.5));
        // o reflexo atravessa na diagonal, uma vez por laço
        const g = Math.abs(v + u * 0.16 - (run * 2.4 - 0.4)) * h;
        if (g < 1.4) (c = WHITE), (a = Math.max(a, 0.8));
        else if (g < 4) (c = mix(c, WHITE, 0.4)), (a = Math.max(a, 0.45));
        p.blendPx(sx, sy, c, a);
      });
      // cristais menores no pé, na frente
      for (const [x, k, l, w] of [[-0.36, 0.42, -0.14, 0.17], [0.38, 0.5, 0.16, 0.18], [0.12, 0.24, 0.04, 0.14], [-0.14, 0.2, -0.05, 0.12]]) prism(K, p, x * h, 3, (x + l) * h, 3 - k * h, w * h, C, { clear: 0.1, glint: run * 2.4 - 0.4 });
      const s = (run * 3) % 1, at = [[-0.3, 0.72], [0.02, 0.99], [0.3, 0.46]][Math.floor(run * 3) % 3];
      if (s < 0.4) twinkle(p, at[0] * h, -at[1] * h, s < 0.1 || s > 0.3 ? 1 : 3, C[6], WHITE);
      // ar frio que escorre
      for (let i = 0; i < 7; i++) {
        const k = (run * 2 + i / 7) % 1, side = i % 2 ? 1 : -1, x = side * h * (0.2 + 0.36 * k) + i * 1.3 - 4, w = h * 0.12 * (0.7 + k), al = 0.26 * Math.sin(Math.PI * k);
        p.each(x - w, 1 - w * 0.5, x + w, 1 + w * 0.5, (px, py, sx, sy) => { const u = ((px - x) / w) ** 2 + ((py - 1) / (w * 0.5)) ** 2; if (u < 1) p.blendPx(sx, sy, C[6], al * (1 - u)); });
      }
      p.glow(0, -h * 0.45, h * 0.75, C[4], 0.2);
    },
  };
}

/**
 * Feixe de prismas deitado, com a ponta para a direita: [ao longo, de lado, ângulo, comprimento, largura, atraso,
 * tons a menos]. Os do fundo primeiro; o maior sai reto e os outros abrem em volta dele, como espinhos.
 */
const SPEARS = [[0, -0.05, -0.3, 0.68, 0.17, 0.025, 1], [0.01, 0.06, 0.27, 0.6, 0.17, 0.035, 1], [-0.05, 0, 0.02, 1.05, 0.23, 0, 0],
  [0.02, -0.05, -0.6, 0.36, 0.15, 0.05, 0], [0.03, 0.06, 0.52, 0.34, 0.15, 0.055, 0]];

/** Os prismas do feixe para um comprimento, com a variação da semente. */
export function spears(R, len) {
  return SPEARS.map(([x, y, a, k, w, d, dim]) => {
    const turn = a + R.range(-0.07, 0.07), l = len * k * R.range(0.92, 1.05);
    return { x: x * len, y: y * len, ux: Math.cos(turn), uy: Math.sin(turn), l, w: Math.max(4.2, len * w * R.range(0.94, 1.08)), d, dim, cut: R.range(0.58, 0.7) };
  });
}

/**
 * Estaca: o feixe brota do chão na direção do golpe, fica cravado e estilhaça para a frente. No jogo a folha gira
 * para a direção (em diagonal, saindo do chão), então aqui nada cai nem sobe: tudo anda no sentido da ponta.
 * Mesmos trechos dos cristais (brota, fica, quebra). len: comprimento em pixels. zap: raios entre as pontas (Tormenta).
 */
export function stake({ core: K, ice: I, bolt: L }, { palette, len = 38, seed = 3, zap = false }) {
  const { Rng, fit, clamp, ease, rng, WHITE } = K, GROW = 0.2, HOLD = 0.6, BREAK = 0.5, D = GROW + HOLD + BREAK, S = Math.ceil(len * 0.62 + 10);
  return {
    ...box(Math.ceil(len * 0.4 + 10), Math.ceil(len * 1.75 + 14), S, S), duration: D, loop: false, hold: [GROW, GROW + HOLD],
    create() {
      const C = fit(palette, 8), R = new Rng(seed), panes = new I.Panes({ ground: () => 1e6 }), T = spears(R, len), up = GROW + HOLD;
      let t = 0, broke = false;
      return {
        update(dt) {
          t += dt;
          if (!broke && t >= up) {
            broke = true;
            // cada prisma racha em lascas que seguem em frente, na direção do golpe
            for (const q of T) {
              const a = q.w / 2, at = (u, s) => [q.ux * q.l * u - q.uy * s, q.uy * q.l * u + q.ux * s], body = [at(0, -a * 0.75), at(0, a * 0.75), at(q.cut, a), at(1, 0), at(q.cut, -a)];
              let parts = [body];
              for (const v of len > 30 ? [0.34, 0.68] : [0.5]) parts = parts.flatMap((poly) => I.splitPoly(poly, ...at(v, 0), Math.PI / 2 + R.range(-0.6, 0.6)));
              for (const part of parts) {
                const m = I.centroid(part), far = clamp(m.x / len);
                panes.add({ pts: part.map(([x, y]) => [x - m.x, y - m.y]), x: q.x + m.x, y: q.y + m.y, vx: len * R.range(1.4, 3) * (0.5 + 0.8 * far), vy: (q.uy * R.range(0.8, 1.8) + R.range(-0.5, 0.5)) * len, va: R.range(-8, 8), vf: R.range(-7, 7), f: R.range(-0.4, 0.4), g: 0, drag: 2.4, bounce: 0, lit: R.range(0.7, 1), life: R.range(0.24, 0.44) });
              }
            }
          }
          panes.update(dt);
          I.endBy(t, D, panes);
        },
        draw(p) {
          if (t < up) {
            const run = (t - GROW) / HOLD;
            // o pé: lascas curtas que se abrem para a frente em volta do buraco
            const open = ease.outCubic(clamp(t / 0.14));
            for (let i = 0; i < 7; i++) {
              const q = rng(seed, 40, i), a = (i / 6 - 0.5) * 2.7 + q.range(-0.15, 0.15), l = len * q.range(0.16, 0.27) * open + 1;
              p.line(Math.cos(a) * 2, Math.sin(a) * 3, Math.cos(a) * l, Math.sin(a) * l, (u) => (u > 0.6 ? C[7] : C[4]), (u) => 1.1 - 0.4 * u);
            }
            for (const q of T) {
              const k = ease.outBack(clamp((t - q.d) / (GROW - 0.08)), 1.7);
              if (k <= 0.02) continue;
              prism(K, p, q.x, q.y, q.x + q.ux * q.l * k, q.y + q.uy * q.l * k, q.w * Math.min(1, 0.55 + 0.45 * k), C, { glow: 0.9 * clamp(1 - (t - q.d) / 0.12), glint: run > 0 ? run * 1.7 - 0.3 - q.d * 3 : -1, dim: q.dim, cut: q.cut, clear: 0.12 });
            }
            // riscos do arranco, enquanto brota
            if (t < GROW) for (let i = 0; i < 6; i++) {
              const q = rng(seed, 60, i), k = clamp((t - q.range(0, 0.05)) / 0.14), y = q.range(-0.26, 0.26) * len, x = len * (0.2 + 1.1 * k);
              if (k > 0 && k < 1) p.line(x - len * 0.24 * (1 - k), y, x, y, WHITE, 1.3 - k);
            }
            if (run >= 0) {
              const i = Math.floor(run * 4) % T.length, u = (run * 4) % 1, q = T[[2, 0, 1, 3][i % 4]];
              if (u < 0.7) twinkle(p, q.x + q.ux * q.l, q.y + q.uy * q.l, u < 0.2 || u > 0.5 ? 1 : 3, C[6], WHITE);
            }
            p.glow(len * 0.45, 0, len * 0.7, C[4], 0.2 + 0.3 * clamp(1 - t / GROW));
            if (zap) {
              const g = rng(seed, 5, Math.floor(t * 20 + 1e-4)), tip = (q, u) => [q.x + q.ux * q.l * u, q.y + q.uy * q.l * u];
              for (let i = 0; i < 2; i++) L.crackle(p, L.zigzag(g, ...tip(T[g.int(0, T.length - 1)], g.range(0.4, 1)), ...tip(T[g.int(0, T.length - 1)], g.range(0.3, 0.95)), 0.35, 0.3), g.range(0.5, 0.9), C, 0.3);
            }
          } else {
            const u = (t - up) / 0.12;
            if (u < 1) (p.glow(len * 0.5, 0, len * (0.7 + u * 0.4), WHITE, 0.4 * (1 - u)), p.glow(len * 0.5, 0, len, C[5], 0.5 * (1 - u)));
          }
          panes.draw(p, C);
          // pó de diamante levado para a frente
          for (let i = 0; i < Math.round(14 + len * 0.5); i++) {
            const q = rng(seed + 9, i), age = t - up - q.range(0, 0.06), life = 0.46 * q.range(0.6, 1), k = age / life;
            if (k < 0 || k > 1 || Math.sin(age * q.range(22, 40) + q.range(0, 6)) < -0.2) continue;
            const x = len * (q.range(0, 1) + q.range(0.3, 0.7) * Math.sqrt(k)), y = len * q.range(-0.34, 0.34) * (0.5 + 0.8 * k);
            p.dot(x, y, k < 0.45 ? WHITE : k < 0.75 ? C[6] : C[5], clamp(1.7 - k * 1.5));
          }
        },
      };
    },
  };
}
