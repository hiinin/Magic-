// Efeitos próprios do magic!, desenhados com o PixelFX (https://github.com/patch-gg/pixelfx, licença MIT).
//
// Por que não usar só os prontos: o PixelFX desenha de lado, com o chão quase sem altura. A nossa câmera
// olha de cima (50°), então o que encosta no chão é redesenhado aqui. O chão do jogo aparece com 77% da
// altura (FLOOR). Anéis e manchas no chão ficam de fora: o jogo desenha esses na medida exata da área.
//
// Cada efeito é uma função (lib, opções) => { size, origin, duration, loop, draw(p, t) | create() }.
// `lib` traz o núcleo e os ajudantes do PixelFX, carregados da pasta passada para make_sheets.mjs.

/** Quanto o chão encolhe na vertical da tela com a câmera a 50° (seno de 50°). */
export const FLOOR = 0.766;

const box = (left, right, up, down) => ({ size: [left + right, up + down], origin: [left, up] });

// ---------------------------------------------------------------- explosões

/**
 * Bola de fogo que estoura e apaga. r: raio em pixels; smoke: sobra fumaça; arcs: raios saindo dela.
 */
export function explosion({ core: K, fire: F, bolt: L, shot: S }, { palette, r, seed = 7, smoke = true, arcs = false }) {
  const { Particles, Lights, P, Rng, fit, clamp, ease, rng, rand, TAU, WHITE, hex, mix } = K;
  const D = 0.7, box_ = box(Math.ceil(r * 1.42 + 6), Math.ceil(r * 1.42 + 6), Math.ceil(r * 1.75 + 6), Math.ceil(r * 1.05 + 6));
  return {
    ...box_, duration: D, loop: false,
    create() {
      const C = fit(palette, 9), H = F.hotFirst(C), C8 = fit(palette, 8), R = new Rng(seed), Y = -r * 0.24;
      const ps = new Particles({ rng: R, sparks: [WHITE, H[1], H[3], H[5]] }), lights = new Lights(), fumes = new S.Smoke(R);
      lights.add(0, Y, r * 1.55, mix(H[3], WHITE, 0.15), 0.62, 0.42);
      lights.add(0, Y, r * 0.8, WHITE, 0.5, 0.09);
      // o miolo: bolas grandes que seguram o fogo no centro até o fim
      for (let i = 0; i < 9; i++) {
        const a = R.range(0, TAU), d = r * 0.42 * Math.sqrt(R.next());
        ps.spawn(P.FIRE, Math.cos(a) * d, Y + Math.sin(a) * d * FLOOR, Math.cos(a) * r * 0.5, Math.sin(a) * r * 0.4 - r * R.range(0.2, 0.9), R.range(0.34, 0.56), 0, r * R.range(0.26, 0.4), R.range(0, 0.05));
      }
      // a coroa: abre até a borda, em tamanhos e distâncias bem desiguais
      const n = Math.round(22 + r * 0.62);
      for (let i = 0; i < n; i++) {
        const a = R.range(0, TAU), d = r * R.range(0.1, 0.4), far = Math.sqrt(R.next()), reach = r * (0.35 + 0.62 * far) - d;
        ps.spawn(P.FIRE, Math.cos(a) * d, Y + Math.sin(a) * d * FLOOR, Math.cos(a) * reach * 5.4, Math.sin(a) * reach * 4.6 * FLOOR - r * 0.3,
          R.range(0.2, 0.5) * (1.15 - 0.3 * far), 0, Math.max(1.8, r * R.range(0.1, 0.26)), R.range(0, 0.07));
      }
      // línguas que sobem no fim
      for (let i = 0; i < Math.round(6 + r * 0.16); i++)
        ps.spawn(P.FIRE, R.range(-r * 0.55, r * 0.55), Y + R.range(-r * 0.25, r * 0.35), R.range(-10, 10), -r * R.range(1.2, 2.6), R.range(0.26, 0.46), 0, Math.max(1.4, r * R.range(0.07, 0.15)), R.range(0.08, 0.2));
      for (let i = 0; i < Math.round(12 + r * 0.55); i++) {
        const a = R.range(0, TAU), sp = r * R.range(3.4, 7);
        ps.spawn(P.SPARK, Math.cos(a) * r * 0.2, Y, Math.cos(a) * sp, Math.sin(a) * sp * 0.85 - r, R.range(0.18, 0.46));
      }
      for (let i = 0; i < Math.round(6 + r * 0.2); i++) {
        const a = R.range(0, TAU), sp = r * R.range(1, 2.6);
        ps.spawn(P.EMBER, Math.cos(a) * r * 0.4, Y + Math.sin(a) * r * 0.3, Math.cos(a) * sp, Math.sin(a) * sp - r * 0.8, R.range(0.35, 0.68), H[2]);
      }
      // a fumaça sai de trás do fogo, junta num corpo só e some antes do fim
      const SOOT = [mix(hex("#0c0a10"), C[0], 0.4), mix(hex("#1c181f"), C[0], 0.35), hex("#2c272f"), hex("#403a42"), hex("#575058"), hex("#726a70")], LIT = SOOT.map((c, i) => mix(c, H[5], 0.55 + i * 0.05));
      if (smoke) for (let i = 0; i < Math.round(12 + r * 0.24); i++) {
        const a = R.range(0, TAU), d = r * 0.6 * Math.sqrt(R.next());
        fumes.add({ x: Math.cos(a) * d, y: Y + Math.sin(a) * d * FLOOR, vx: Math.cos(a) * r * 1.6, vy: Math.sin(a) * r - r * 0.9, r0: r * 0.1, r1: r * R.range(0.24, 0.38), life: R.range(0.36, 0.56), a: 0.62, b: R.range(0.6, 1), warm: 0.9, drag: 4, rise: r * 1.4, grow: 5, delay: R.range(0.05, 0.16) });
      }
      let t = 0;
      const shell = (tt) => r * (0.35 + 0.62 * ease.outCubic(clamp(tt / 0.3)));
      return {
        update(dt) { t += dt; ps.update(dt); fumes.update(dt); lights.update(dt); },
        draw(p) {
          if (smoke) S.cloud(p, fumes.puffs(), SOOT, LIT, { dens: 1.2, max: 0.72 * clamp((D - t) / 0.2) });
          F.simDraw(p, ps, H);
          // o clarão do primeiro quadro: uma estrela irregular, não um disco
          if (t < 0.05) p.shade(-r, -r * 1.3, r, r, (x, y) => {
            const dy = (y - Y) / 0.86, a = Math.atan2(dy, x), d = Math.hypot(x, dy) / (r * (0.6 + 0.16 * Math.sin(a * 5 + seed) + 0.1 * Math.sin(a * 9 - seed) + 0.05 * rand(Math.floor(a * 7), seed)));
            return d > 1.12 ? 0 : d > 1 ? H[4] : d > 0.84 ? H[2] : d > 0.7 ? H[1] : WHITE;
          });
          // raios que estalam para fora da casca, refeitos a cada batida
          if (arcs && t < 0.5) {
            const left = 1 - t / 0.5, q = rng(seed, Math.floor(t * 20), 17), count = 3 + Math.round(4 * left);
            for (let i = 0; i < count; i++) {
              const a = q.range(0, TAU), r0 = shell(t) * q.range(0.35, 0.7), r1 = Math.min(r * 1.3, shell(t) * q.range(1.05, 1.4));
              const b = L.zigzag(q, Math.cos(a) * r0, Y + Math.sin(a) * r0 * 0.85, Math.cos(a + q.range(-0.25, 0.25)) * r1, Y + Math.sin(a) * r1 * 0.85, 0.3, 0.35);
              L.crackle(p, b, 0.35 + 0.6 * left, C8, 0.35);
            }
          }
          lights.draw(p);
        },
      };
    },
  };
}

/** Estouro de vapor rente ao chão: os tufos correm do centro até a borda. r: raio em pixels. */
export function steamBlast({ core: K, shot: S }, { palette, r, seed = 8 }) {
  const { fit, burst, flare, clamp, ease, TAU, WHITE } = K, D = 0.6, n = Math.round(34 + r * 0.8);
  return {
    ...box(Math.ceil(r * 1.22 + 8), Math.ceil(r * 1.22 + 8), Math.ceil(r * 1.02 + 20), Math.ceil(r * 0.95 + 8)), duration: D, loop: false,
    draw(p, t) {
      const C = fit(palette, 8), [BODY, HOT] = steamRamps(K, C), puffs = [];
      burst(n, seed, (q, i) => {
        const age = t - q.range(0, 0.07), life = q.range(0.28, 0.52);
        if (age < 0 || age > life) return;
        const k = age / life, a = (i / n) * TAU * 5 + q.range(-0.3, 0.3), d = r * Math.sqrt(q.range(0.05, 0.92)) * ease.outQuart(clamp(age / 0.36));
        puffs.push({ x: Math.cos(a) * d, y: Math.sin(a) * d * FLOOR - 3 - 14 * k * k, r: (2.5 + r * 0.1 * q.range(0.6, 1.25)) * (0.55 + 0.75 * Math.sqrt(k)), a: 0.8 * Math.pow(1 - k, 0.95) * Math.min(1, age / 0.03), b: 1 - 0.4 * q.next(), w: Math.max(0, 1 - k * 2.1) });
      });
      S.cloud(p, puffs, BODY, HOT, { dens: 1.15, max: 0.82 });
      burst(Math.round(16 + r * 0.35), seed + 1, (q) => {
        const age = t - q.range(0, 0.06), life = q.range(0.16, 0.3);
        if (age < 0 || age > life) return;
        const a = q.range(0, TAU), k = age / life, d1 = r * q.range(0.75, 1.1) * ease.outCubic(k), d0 = Math.max(0, d1 - r * 0.24 * (1 - k)), c = Math.cos(a), e = Math.sin(a) * FLOOR;
        p.line(c * d0, e * d0 - 3, c * d1, e * d1 - 3, (u) => (u > 0.7 ? WHITE : u > 0.35 ? C[6] : C[5]), 1.4 - k);
      });
      const m = Math.max(0, 1 - t / 0.13);
      if (m > 0) (flare(p, 0, -3, r * 0.6 * m, m, C), p.ellipse(0, -3, r * 0.24 * m + 2, r * 0.18 * m + 1.5, C[6], m + 0.35), p.ellipse(0, -3, r * 0.17 * m, r * 0.13 * m, WHITE));
      p.glow(0, -3, r * 1.1, C[5], 0.5 * Math.max(0, 1 - t / 0.26));
    },
  };
}

/** Estouro de gelo: uma coroa de lâminas salta para fora e estilhaça. r: raio em pixels; arcs: raios entre as pontas. */
export function frostBlast({ core: K, ice: I, bolt: L }, { palette, r, seed = 6, arcs = false }) {
  const { Particles, Bits, B, P, Rng, fit, flare, clamp, ease, rng, TAU, WHITE } = K, D = 0.6, BREAK = 0.17, n = Math.round(9 + r * 0.16);
  return {
    ...box(Math.ceil(r * 1.32 + 8), Math.ceil(r * 1.32 + 8), Math.ceil(r * 1.3 + 10), Math.ceil(r * 1.02 + 8)), duration: D, loop: false,
    create() {
      const C = fit(palette, 8), R = new Rng(seed), bits = new Bits(), ps = new Particles({ rng: R, sparks: [WHITE, C[6], C[5], C[4]], haze: C[4] });
      const T = Array.from({ length: n }, (_, i) => {
        const a = (i / n) * TAU + R.range(-0.16, 0.16), far = r * (i % 2 ? R.range(0.72, 0.98) : R.range(0.5, 0.72)), c = Math.cos(a), e = Math.sin(a) * FLOOR;
        return { a, x: c * far * 0.34, y: e * far * 0.34, tx: c * far, ty: e * far - far * R.range(0.18, 0.42), w: Math.max(4, r * R.range(0.13, 0.19)), d: R.range(0, 0.03), dim: e < -0.2 ? 1 : 0, jag: R.chance(0.4) ? R.range(0.35, 0.6) : -1 };
      }).sort((p, q) => p.y - q.y);
      for (let i = 0; i < Math.round(8 + r * 0.2); i++) {
        const a = R.range(0, TAU), sp = r * R.range(1.4, 3);
        ps.spawn(P.VAPOUR, Math.cos(a) * r * 0.2, Math.sin(a) * r * 0.15, Math.cos(a) * sp, Math.sin(a) * sp * FLOOR - 6, R.range(0.26, 0.46), C[6], Math.max(2.4, r * R.range(0.06, 0.12)));
      }
      let t = 0, broke = false;
      return {
        update(dt) {
          t += dt;
          if (!broke && t >= BREAK) {
            broke = true;
            for (const q of T) for (let i = 0; i < 4; i++) {
              const u = R.range(0.2, 1), sp = r * R.range(0.8, 2.4), big = i === 0;
              bits.add({ kind: big ? B.CHUNK : B.SHARD, x: q.x + (q.tx - q.x) * u, y: q.y + (q.ty - q.y) * u, vx: Math.cos(q.a) * sp, vy: Math.sin(q.a) * sp * FLOOR - R.range(20, 90), g: 0.7, drag: 1.6, life: R.range(0.2, 0.4), a: q.a, va: R.range(-14, 14), s: big ? Math.max(2.2, r * 0.07) : R.range(3, 5.4), c: C[R.int(4, 7)], ramp: [C[1], C[3], C[4], C[6], C[7]] });
            }
          }
          ps.update(dt), bits.update(dt);
        },
        draw(p) {
          ps.draw(p, "back");
          if (t < BREAK) for (const q of T) {
            const k = ease.outBack(clamp((t - q.d) / 0.09), 1.6);
            if (k > 0) I.blade(p, q.x, q.y, q.x + (q.tx - q.x) * k, q.y + (q.ty - q.y) * k, q.w, C, { white: t < 0.05, jag: q.jag, dim: q.dim, glint: -1 });
          }
          if (t < 0.12) flare(p, 0, -3, r * 0.6 * (1 - t / 0.16), 1 - t / 0.12, C);
          if (arcs && t < 0.36) {
            const g = rng(seed, 3, Math.floor(t * 20 + 1e-4)), left = 1 - t / 0.36;
            for (let i = 0; i < 2 + Math.round(3 * left); i++) {
              const a = T[g.int(0, T.length - 1)], b = T[g.int(0, T.length - 1)];
              L.crackle(p, L.zigzag(g, a.tx, a.ty, b.tx * 0.9, b.ty * 0.9, 0.3, 0.35), 0.35 + 0.6 * left, C, 0.35);
            }
          }
          // cacos inteiros até quase o fim (o PixelFX os desmancharia cedo)
          for (const b of bits.list) b.life *= 3.5;
          bits.draw(p);
          for (const b of bits.list) b.life /= 3.5;
          ps.draw(p, "front");
          p.glow(0, -3, r * 1.15, C[5], 0.55 * Math.max(0, 1 - t / 0.24));
        },
      };
    },
  };
}

/** Descarga no chão: raios correm do centro até a borda e se refazem a cada batida. r: raio em pixels. */
export function voltBlast({ core: K, bolt: L }, { palette, r, seed = 4 }) {
  const { Particles, P, Rng, fit, flare, clamp, ease, rng, TAU, WHITE } = K, D = 0.4, n = Math.round(6 + r * 0.09);
  return {
    ...box(Math.ceil(r * 1.2 + 8), Math.ceil(r * 1.2 + 8), Math.ceil(r * 1.02 + 12), Math.ceil(r * 0.95 + 8)), duration: D, loop: false,
    create() {
      const C = fit(palette, 8), R = new Rng(seed), ps = new Particles({ rng: R, sparks: [WHITE, C[6], C[5], C[4]] });
      for (let i = 0; i < Math.round(14 + r * 0.4); i++) {
        const a = R.range(0, TAU), sp = r * R.range(2.4, 6);
        ps.spawn(P.SPARK, Math.cos(a) * 3, Math.sin(a) * 2, Math.cos(a) * sp, Math.sin(a) * sp * FLOOR - 24, R.range(0.12, 0.34));
      }
      let t = 0;
      return {
        update(dt) { t += dt; ps.update(dt); },
        draw(p) {
          const f = Math.floor(t * 20 + 1e-4), left = clamp(1 - t / 0.32), q = rng(seed, f, 7), reach = ease.outCubic(clamp((t + 0.03) / 0.1));
          if (left > 0) for (let i = 0; i < n; i++) {
            // cada fio some numa hora: sobram poucos no fim
            if (i / n > left * 1.25) continue;
            const a = i * 2.4 + seed + q.range(-0.28, 0.28), l = r * reach * q.range(0.72, 1.02), s = r * 0.1 * (t > 0.12 ? 3 : 0);
            L.crackle(p, L.zigzag(q, Math.cos(a) * s, Math.sin(a) * s * FLOOR - 2, Math.cos(a) * l, Math.sin(a) * l * FLOOR, 0.3, 0.4), 0.3 + 0.7 * left, C, 0.4);
          }
          if (t < 0.12) flare(p, 0, -3, r * 0.5 * (1 - t / 0.16), 1 - t / 0.12, C);
          if (t < 0.08) (p.ellipse(0, -2, r * 0.2, r * 0.15, C[6]), p.ellipse(0, -2, r * 0.14, r * 0.1, WHITE));
          ps.draw(p, "front");
          p.glow(0, -2, r * 1.15, C[4], 0.6 * left * left);
        },
      };
    },
  };
}

/** Tiro de mana pura: uma estrelinha com duas fitas que se torcem atrás. Voa para a direita da folha. */
export function manaShot({ core: K, fire: F }, { palette, r = 4.4, len = 34, seed = 3 }) {
  const { fit, flare, TAU, WHITE } = K, D = 0.8;
  return {
    ...box(len + 14, 22, 22, 22), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), ph = (t / D) * TAU;
      // corpo da cauda: afina até sumir
      for (let s = 0; s < len; s += 0.5) {
        const u = s / len, half = r * 0.8 * (1 - u) ** 1.4;
        for (let y = -half; y <= half; y += 0.5) p.dot(-s, y, Math.abs(y) > half * 0.55 ? C[3] : u < 0.35 ? C[5] : C[4], (1 - u) * 0.95);
      }
      for (const side of [0, Math.PI]) for (let s = 2; s < len; s += 0.4) {
        const u = s / len, y = Math.sin(s * 0.36 + ph * 3 + side) * r * (0.35 + 0.85 * u);
        p.dot(-s, y, u < 0.3 ? C[6] : u < 0.65 ? C[5] : C[3], 1.25 * (1 - u));
      }
      F.looped(t, D, 14, seed, (q) => ({ x: -q.range(0, 6), y: q.range(-3, 3), vx: -q.range(30, 80), vy: q.range(-20, 20), life: q.range(0.2, 0.42), c: q.int(4, 6) }), (q, age) =>
        p.dot(q.x + q.vx * age, q.y + q.vy * age, C[q.c], 1.4 * (1 - age / q.life)));
      const beat = 0.5 + 0.5 * Math.sin(ph * 4);
      p.circle(0, 0, r + 1, C[2]), p.circle(0, 0, r, C[4]), p.circle(0.4, -0.3, r - 1.2, C[6]), p.circle(0.7, -0.5, r - 2.4, WHITE);
      flare(p, 0.5, -0.3, r * (1.9 + 0.7 * beat), 0.55 + 0.35 * beat, C);
      p.glow(0, 0, 15, C[4], 0.32);
      p.glowLine(0, 0, -len * 0.7, 0, 9, C[3], 0.2);
    },
  };
}

/** Meteoro: rocha rachada de lava dentro de um rastro de fogo. Voa para a direita da folha. r: raio da rocha. */
export function meteor({ core: K, fire: F }, { palette, r = 14, seed = 6 }) {
  const { fit, hex, mix, noise2, clamp, WHITE } = K, D = 0.8;
  const TAILS = [[8.2, 0.95, 0, 0], [6.6, 0.8, -0.34, 5], [6.4, 0.8, 0.34, 9], [4.4, 0.66, -0.62, 13], [4.2, 0.66, 0.62, 17], [3, 0.95, 0, 21]];
  return {
    ...box(Math.ceil(r * 9 + 14), Math.ceil(r * 1.9 + 8), Math.ceil(r * 2 + 10), Math.ceil(r * 2 + 10)), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 9), H = F.hotFirst(C), NL = F.noiseFor(D), N = (rate, s = 0, off = 0) => NL(t, rate, s, off);
      F.looped(t, D, 40, seed + 100, (q) => ({ x: -r * q.range(1, 6), y: q.range(-1, 1) * r * 0.9, vx: -q.range(60, 150), vy: q.range(-22, 22), life: q.range(0.2, 0.42), s: r * q.range(0.12, 0.3), f: q.next() }), (q, age) =>
        F.firePuff(p, q.x + q.vx * age, q.y + q.vy * age, 1 - age / q.life, q.s, q.f, H, 0.08, -1, 0));
      for (const [len, w, dy, n] of TAILS) {
        const l = r * len * (0.86 + 0.18 * N(4, n));
        F.flameBlade(p, r * 0.25, dy * r, -1, -dy * 0.06, l, r * w, N(3, n + 3) * r * 0.35, N, n + seed, H, F.BIG_LAYERS, 0.9, 1.5 + r * 0.12);
      }
      // a frente em brasa que envolve a rocha
      p.shade(-r * 1.5, -r * 1.5, r * 1.6, r * 1.5, (x, y) => {
        const a = Math.atan2(y, x), nose = Math.max(0, Math.cos(a)), rim = r * (1.12 + 0.2 * nose) + N(9, seed + 40, a * 2.2) * 1.4, d = Math.hypot(x, y);
        if (d > rim || (x < 0 && d > r * 1.02)) return 0;
        const k = (rim - d) / (rim - r * 0.86);
        return k < 0.22 ? H[5] : k < 0.5 ? H[3] : k < 0.8 ? H[1] : WHITE;
      });
      const ROCK = [hex("#120b0e"), mix(hex("#2a1a1c"), C[1], 0.25), mix(hex("#452c28"), C[2], 0.2)], turn = Math.floor((t / D) * 6);
      p.shade(-r, -r, r, r, (x, y) => {
        const a = Math.atan2(y, x), d = Math.hypot(x, y) / (r * (0.88 + 0.07 * Math.sin(a * 5 + 1) + 0.05 * Math.sin(a * 8)));
        if (d > 1) return 0;
        const crack = Math.abs(noise2(x * 0.22 + turn * 0.0, y * 0.22, seed)) + 0.05 * N(6, seed + 9), hot = clamp((x / r + 1) / 2);
        if (crack < 0.07 + 0.09 * hot) return hot > 0.6 ? WHITE : hot > 0.35 ? H[2] : H[4];
        if (d > 0.8 && x > 0) return H[4];
        return y < -r * 0.25 ? ROCK[2] : y < r * 0.3 ? ROCK[1] : ROCK[0];
      });
      F.looped(t, D, 22, seed + 300, (q) => ({ x: -r * q.range(0, 2), y: q.range(-1.2, 1.2) * r, vx: -q.range(120, 260), vy: q.range(-50, 50), life: q.range(0.16, 0.36) }), (q, age) =>
        F.spark(p, q.x + q.vx * age, q.y + q.vy * age, q.vx, q.vy, 1 - age / q.life, [WHITE, H[2], H[4], H[5]]));
      p.glowLine(0, 0, -r * 5, 0, r * 1.3, H[4], 0.26);
      p.glow(r * 0.3, 0, r * 1.9, H[3], 0.5);
    },
  };
}

/** Labareda que sobe de um ponto do chão e se desfaz: as ondas da Nova. h: altura em pixels. */
export function flameBurst({ core: K, fire: F }, { palette, h = 34, seed = 3 }) {
  const { Particles, P, Rng, fit, clamp, ease, noise, WHITE } = K, D = 0.5;
  return {
    ...box(20, 20, h + 14, 8), duration: D, loop: false,
    create() {
      const C = fit(palette, 9), H = F.hotFirst(C), R = new Rng(seed), ps = new Particles({ rng: R, sparks: [WHITE, H[1], H[3], H[5]] });
      const T = Array.from({ length: 5 }, (_, i) => ({ x: (i - 2) * 4.2 + R.range(-1, 1), y: R.range(-1, 3), h: h * (i === 2 ? 1 : R.range(0.5, 0.8)), w: i === 2 ? 5 : 3.6, d: Math.abs(i - 2) * 0.025, n: i * 31 + seed }));
      for (let i = 0; i < 12; i++) ps.spawn(P.SPARK, R.range(-5, 5), -2, R.range(-70, 70), -R.range(60, 190), R.range(0.2, 0.42), 0, 1, R.range(0, 0.08));
      for (let i = 0; i < 9; i++) ps.spawn(P.FIRE, R.range(-7, 7), R.range(-6, 2), R.range(-18, 18), -R.range(50, 130), R.range(0.22, 0.42), 0, R.range(2, 4), R.range(0.08, 0.22));
      let t = 0;
      const N = (rate, s = 0, off = 0) => noise(t * rate + off, s);
      return {
        update(dt) { t += dt; ps.update(dt); },
        draw(p) {
          for (const q of [...T].sort((a, b) => a.y - b.y)) {
            const u = clamp((t - q.d) / 0.34);
            if (u <= 0 || u >= 1) continue;
            const k = u < 0.3 ? ease.outBack(u / 0.3) : 1 - ease.inQuad((u - 0.3) / 0.7);
            F.flameTongue(p, q.x, q.y, q.h * k, q.w * (0.55 + 0.45 * k), N(5, q.n) * 5, N, q.n, H, q.w > 4 ? F.BIG_LAYERS : F.LAYERS, 0.6, 1.8);
          }
          F.simDraw(p, ps, H);
          const k = Math.max(0, 1 - t / 0.36);
          p.glow(0, -h * 0.35, h * 0.72, H[3], 0.42 * k);
        },
      };
    },
  };
}

/** Chama que não para de queimar (chão, muralha, inimigo em chamas). h: altura em pixels. */
export function flame({ core: K, fire: F }, { palette, h = 15, w = 1, seed = 5, embers = 5 }) {
  const { fit } = K, D = 0.8;
  const T = [[-2.6 * w, -1, 0.55, 1.8 * w, true], [2.8 * w, -1, 0.5, 1.8 * w, true], [-1.4 * w, 0, 0.78, 2 * w], [1.7 * w, 0.4, 0.62, 1.8 * w], [0, 0.8, 1, 2.6 * w]];
  return {
    ...box(Math.ceil(9 + 5 * w), Math.ceil(9 + 5 * w), Math.ceil(h * 1.6 + 8), 6), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 9);
      F.burn(p, t, T, { H: F.hotFirst(C), D, NL: F.noiseFor(D), S: seed, height: h, lean: 0.12, smoke: 0, puffs: 4, licks: 5, embers, spread: 4 * w, glow: 0.55, glowR: h * 1.15 });
    },
  };
}

// ---------------------------------------------------------------- raio

/** Raio que cai do céu: a queda pisca, esfria e deixa faíscas. O alvo no chão é do jogo. */
export function strike({ core: K, bolt: L }, { palette, height = 214, seed = 5, thick = 1.5 }) {
  const { Particles, Lights, P, Rng, fit, sparkle, clamp, WHITE, TAU } = K, D = 0.31, TOP = -height;
  const FLICK = [1, 0.95, 0.55, 0.9, 0.45, 0.7, 0.3, 0.15];
  return {
    ...box(44, 44, height, 16), duration: D, loop: false, edge: "sides",
    create() {
      const C = fit(palette, 8), R = new Rng(seed), ps = new Particles({ rng: R, ground: (x) => 6, sparks: [WHITE, C[6], C[5], C[4]] }), lights = new Lights();
      const x0 = R.range(8, 24) * R.sign();
      const keep = (b) => ({ paths: b.paths.map((q) => ({ w: q.w, pts: q.pts.filter(([x, y]) => Math.abs(x) < 40 && y > TOP - 2) })).filter((q) => q.w >= 1 || q.pts.length > 3) });
      const main = keep(L.zigzag(R, x0, TOP, 0, 0, 0.15, 0.6)), trunk = main.paths[0].pts;
      const again = { paths: [{ pts: trunk.map(([x, y]) => [x + 2.2 * Math.sin((Math.PI * y) / TOP), y]), w: 1 }] };
      for (let i = 0; i < 30; i++) {
        const a = -Math.PI / 2 + R.range(-1.5, 1.5), sp = R.range(90, 290);
        ps.spawn(P.SPARK, R.range(-2, 2), -1, Math.cos(a) * sp, Math.sin(a) * sp, R.range(0.16, 0.38));
      }
      for (let i = 0; i < 7; i++) ps.spawn(P.VAPOUR, R.range(-4, 4), 0, R.sign() * R.range(20, 90), -R.range(2, 16), R.range(0.24, 0.38), C[4], R.range(2.5, 4.5));
      lights.add(0, -2, 40, C[5], 0.8, 0.3);
      lights.add(0, -2, 20, WHITE, 0.6, 0.12);
      let t = 0;
      return {
        update(dt) { t += dt; ps.update(dt); lights.update(dt); },
        draw(p) {
          const f = Math.floor(t * 30 + 1e-4), k = FLICK[f] ?? 0;
          ps.draw(p, "back");
          if (k > 0.2) {
            L.stroke(p, f < 3 ? main : again, k, C, f < 3 ? thick : thick * 0.8, { hero: f === 0, core: f < 2 ? 1.2 : 0.8 });
            const r = 6 * k;
            p.ellipse(0, 0, r + 2.4, (r + 2.4) * 0.8, C[3]);
            p.ellipse(0, 0, r + 1, (r + 1) * 0.8, C[5]);
            p.ellipse(0, 0, r * 0.66, r * 0.55, WHITE);
            if (f < 3) sparkle(p, 0, 0, 15 - f * 4, C[6], C[4], 0.3);
          } else L.trace(p, trunk, f % 2 ? C[4] : C[3], clamp(1.45 - t / D));
          // raios curtos correndo pelo chão
          if (t < 0.24) {
            const q = new Rng(seed * 77 + f);
            for (let i = 0; i < 4; i++) {
              const a = q.range(0, TAU), d = q.range(12, 24) * (0.5 + t * 3);
              L.crackle(p, L.zigzag(q, 0, 0, Math.cos(a) * d, Math.sin(a) * d * FLOOR * 0.7, 0.35, 0.3), 0.75 - t * 2, C, 0.25);
            }
          }
          ps.draw(p, "front");
          lights.draw(p);
        },
      };
    },
  };
}

/** Bola de energia parada no lugar, com arcos na casca. r: raio da bola em pixels. */
export function orb({ core: K, bolt: L }, { palette, r = 7, seed = 9, arcs = 3 }) {
  const { fit, rng, TAU, WHITE } = K, D = 0.6, S = Math.ceil(r * 2.1 + 12);
  return {
    ...box(S, S, S, S), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), f = Math.floor(t * 30 + 1e-6), g = rng(seed, 1, f), w = (TAU * t) / D, R0 = r * (1 + 0.05 * Math.sin(w * 3));
      p.circle(0, 0, R0 + 1.6, C[2]);
      p.circle(0, 0, R0 + 0.4, C[3]);
      // casca que gira: faixas quentes em espiral
      p.shade(-R0, -R0, R0, R0, (x, y) => {
        const d = Math.hypot(x, y) / R0;
        if (d > 1) return;
        const a = Math.atan2(y, x), n = Math.sin(3 * a + d * 5 - w * 2) + 0.55 * Math.sin(5 * a - d * 7 + w * 3);
        const v = 1 - d + n * 0.16;
        return v > 0.72 ? WHITE : v > 0.52 ? C[6] : v > 0.3 ? C[5] : v > 0.1 ? C[4] : C[3];
      });
      for (let i = 0; i < 3; i++) {
        const a = w * (i % 2 ? -1 : 1) + (i * TAU) / 3, d = R0 * 0.62;
        p.circle(Math.cos(a) * d, Math.sin(a) * d * 0.85, Math.max(1, r * 0.17), i ? C[6] : WHITE);
      }
      // raios curtos em volta e arcos que saltam da casca
      for (let i = 0; i < 9; i++) {
        if (g.next() < 0.35) continue;
        const a = (i / 9) * TAU + g.range(-0.25, 0.25), l = g.range(1.5, 4.5);
        p.line(Math.cos(a) * (R0 + 1.5), Math.sin(a) * (R0 + 1.5), Math.cos(a) * (R0 + 1.5 + l), Math.sin(a) * (R0 + 1.5 + l), i % 2 ? C[5] : C[4]);
      }
      for (let i = 0; i < arcs; i++) {
        const a = g.range(0, TAU), l = g.range(0.7, 1.15) * (r + 4), b = a + g.range(-0.8, 0.8), x = Math.cos(a) * (R0 + 1), y = Math.sin(a) * (R0 + 1);
        L.crackle(p, L.zigzag(g, x, y, x + Math.cos(b) * l, y + Math.sin(b) * l, 0.4, 0.35), g.range(0.45, 0.85), C, 0.28);
      }
      p.glow(0, 0, r * 2 + 11, C[4], 0.42);
      p.glow(0, 0, r + 3, C[6], 0.22);
    },
  };
}

// ---------------------------------------------------------------- impactos e clarões

/** Estalo do acerto. kind: "raio" (arcos), "gelo" (lascas), "tormenta" (os dois), "vapor" (bafo). */
export function hit({ core: K, bolt: L }, { palette, kind, r = 15, seed = 3 }) {
  const { Particles, Bits, B, P, Rng, fit, flare, TAU, WHITE } = K, D = 0.34, S = r + 12;
  const ice = kind === "gelo" || kind === "tormenta", volt = kind === "raio" || kind === "tormenta";
  return {
    ...box(S, S, S, S), duration: D, loop: false,
    create() {
      const C = fit(palette, 8), R = new Rng(seed), ps = new Particles({ rng: R, sparks: [WHITE, C[6], C[5], C[4]], haze: C[4] }), bits = new Bits();
      if (volt) for (let i = 0; i < 12; i++) {
        const a = R.range(0, TAU), sp = R.range(70, 210);
        ps.spawn(P.SPARK, 0, 0, Math.cos(a) * sp, Math.sin(a) * sp - 20, R.range(0.12, 0.3));
      }
      if (ice) {
        for (let i = 0; i < 15; i++) {
          const a = (i / 15) * TAU + R.range(-0.2, 0.2), sp = R.range(60, 170), big = i % 3 === 0;
          bits.add({ kind: big ? B.CHUNK : B.SHARD, x: Math.cos(a) * 3, y: Math.sin(a) * 3, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 30, g: 0.45, drag: 1.8, life: R.range(0.5, 0.8), a: big ? a : a + R.range(-0.4, 0.4), va: R.range(-9, 9), s: big ? R.range(2.2, 3.4) : R.range(3, 6), c: C[R.int(4, 6)], ramp: [C[1], C[3], C[4], C[6], C[7]] });
        }
        for (let i = 0; i < 5; i++) ps.spawn(P.VAPOUR, R.range(-3, 3), R.range(-3, 3), R.range(-55, 55), R.range(-40, 30), R.range(0.2, 0.33), C[6], R.range(2.4, 4.4));
      }
      if (kind === "vapor") for (let i = 0; i < 11; i++) {
        const a = R.range(0, TAU), sp = R.range(20, 75);
        ps.spawn(P.VAPOUR, 0, 0, Math.cos(a) * sp, Math.sin(a) * sp - 18, R.range(0.2, 0.34), i % 3 ? C[6] : WHITE, R.range(3, 6));
      }
      let t = 0;
      return {
        update(dt) { t += dt; ps.update(dt); bits.update(dt); for (const b of bits.list) b.life = Math.min(b.life, (D - t) * 3.2); },
        draw(p) {
          const f = Math.floor(t * 30 + 1e-4), k = Math.max(0, 1 - t / 0.2);
          ps.draw(p, "back");
          if (volt && t < 0.165) {
            const g = new Rng(seed * 31 + f), n = 6 - f;
            for (let i = 0; i < n; i++) {
              const a = (i / n) * TAU + g.range(-0.5, 0.5), l = r * g.range(0.55, 1.05);
              L.crackle(p, L.zigzag(g, 0, 0, Math.cos(a) * l, Math.sin(a) * l, 0.34, 0.4), 0.3 + 0.7 * k, C, 0.3);
            }
          }
          if (t < 0.13) flare(p, 0, 0, r * (1 - t / 0.17), 1 - t / 0.13, C);
          if (t < 0.07) (p.circle(0, 0, 5.4 - t * 30, C[6]), p.circle(0, 0, 3.8 - t * 26, WHITE));
          bits.draw(p);
          ps.draw(p, "front");
          p.glow(0, 0, r * 1.25, C[5], 0.62 * k);
        },
      };
    },
  };
}

/** Clarão na ponta do cajado. */
export function flash({ core: K }, { palette, r = 11, seed = 2 }) {
  const { fit, rng, flare, TAU, WHITE } = K, D = 0.17, S = r + 5;
  return {
    ...box(S, S, S, S), duration: D, loop: false,
    draw(p, t) {
      const C = fit(palette, 8), k = 1 - t / (D + 0.02), g = rng(seed, Math.floor(t * 30 + 1e-4));
      flare(p, 0, 0, r * (0.45 + 0.55 * k), k, C);
      p.circle(0, 0, 5 * k + 1, C[5]);
      p.circle(0, 0, 3.6 * k + 0.4, WHITE);
      for (let i = 0; i < 5; i++) {
        const a = g.range(0, TAU), d = r * g.range(0.5, 1);
        p.dot(Math.cos(a) * d, Math.sin(a) * d, i % 2 ? C[6] : C[4], k + 0.2);
      }
      p.glow(0, 0, r + 4, C[5], 0.65 * k);
    },
  };
}

// ---------------------------------------------------------------- gelo

/**
 * Maço de cristais que brota do chão, fica e estilhaça. Quadros: brota [0, hold), fica [hold, hold+loopN),
 * estilhaça o resto; o jogo repete o trecho do meio pelo tempo que quiser.
 */
export function crystals({ core: K, ice: I, bolt: L }, { palette, h = 36, seed = 3, zap = false, steam = false }) {
  const { Particles, Bits, B, P, Rng, fit, clamp, ease, rng, TAU, WHITE } = K;
  const GROW = 0.16, HOLD = 0.4, BREAK = 0.44, D = GROW + HOLD + BREAK, W = Math.ceil(h * 0.62 + 12);
  return {
    ...box(W, W, Math.ceil(h * 1.25 + 8), Math.ceil(h * 0.22 + 8)), duration: D, loop: false, hold: [GROW, GROW + HOLD],
    create() {
      const C = fit(palette, 8), R = new Rng(seed), floor = () => 5;
      const bits = new Bits({ ground: floor }), ps = new Particles({ rng: R, ground: floor, sparks: [WHITE, C[6], C[5], C[4]], haze: C[4] });
      const panes = new I.Panes({ ground: floor });
      // do fundo para a frente: os menores abrem para os lados, o maior fica no meio
      const SPOTS = [[-0.24, -5, 0.62, -0.34], [0.26, -4, 0.55, 0.38], [0, -1, 1, 0.06], [-0.36, 2, 0.42, -0.5], [0.34, 3, 0.48, 0.44], [0.05, 4, 0.34, 0.12]];
      const T = SPOTS.map(([x, y, k, lean], i) => ({
        x: x * h * 0.72 + R.range(-1, 1), y: y * h / 36, h: h * k * R.range(0.92, 1.08), w: Math.max(4, h * (0.17 + 0.1 * k)), lean: lean * h * k * R.range(0.8, 1.15),
        d: 0.012 * Math.abs(i - 2), jag: R.chance(0.6) ? R.range(0.35, 0.6) : -1, dim: y < -2 ? 1 : 0,
      }));
      let t = 0, broke = false, puffed = false;
      return {
        update(dt) {
          t += dt;
          if (!puffed) {
            puffed = true;
            for (let i = 0; i < 10; i++) {
              const a = -Math.PI / 2 + R.range(-1.4, 1.4), sp = R.range(50, 160);
              bits.add({ kind: B.SHARD, x: R.range(-5, 5), y: 0, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, g: 0.7, drag: 0.6, life: R.range(0.2, 0.34), a: R.range(0, TAU), va: R.range(-18, 18), s: R.range(1.4, 2.8), c: C[R.int(5, 7)] });
            }
            for (let i = 0; i < 6; i++) ps.spawn(P.VAPOUR, R.range(-6, 6), 1, R.sign() * R.range(15, 60), -R.range(2, 10), R.range(0.24, 0.4), C[6], R.range(2.2, 3.8));
          }
          if (!broke && t >= GROW + HOLD) {
            broke = true;
            for (const q of T) {
              const tip = [q.lean, -q.h], half = q.w / 2;
              let parts = [[[-half, 0], [half, 0], tip]];
              for (const v of [0.34, 0.66]) parts = parts.flatMap((poly) => I.splitPoly(poly, q.lean * v, -q.h * v, R.range(-0.5, 0.5)));
              for (const part of parts) {
                const m = I.centroid(part);
                panes.add({ pts: part.map(([x, y]) => [x - m.x, y - m.y]), x: q.x + m.x, y: q.y + m.y, vx: (q.x + m.x) * R.range(2, 5) + R.range(-26, 26), vy: -R.range(40, 130), va: R.range(-11, 11), vf: R.range(-8, 8), f: R.range(-0.5, 0.5), g: 0.75, drag: 0.7, bounce: 0.3, solid: true, lit: 0.8, life: R.range(0.26, 0.42) });
              }
            }
            for (let i = 0; i < 20; i++) {
              const a = -Math.PI / 2 + R.range(-1.5, 1.5), sp = R.range(50, 190);
              bits.add({ kind: B.SHARD, x: R.range(-7, 7), y: -R.range(2, h * 0.6), vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, g: 0.8, drag: 0.6, bounce: 0.3, life: R.range(0.22, 0.42), a: R.range(0, TAU), va: R.range(-20, 20), s: R.range(1.4, 3), c: C[R.int(4, 7)] });
            }
            const n = steam ? 20 : 8;
            for (let i = 0; i < n; i++) ps.spawn(P.VAPOUR, R.range(-8, 8), -R.range(0, h * (steam ? 0.7 : 0.3)), R.range(-55, 55), -R.range(5, steam ? 95 : 25), R.range(0.24, 0.42), i % 3 ? C[6] : WHITE, R.range(2.6, steam ? 7 : 4.4));
          }
          ps.update(dt); bits.update(dt); panes.update(dt);
          I.endBy(t, D, ps, bits, panes);
        },
        draw(p) {
          // geada no chão em volta da base
          if (t < GROW + HOLD + 0.2) {
            const g = ease.outCubic(clamp(t / 0.14)), rx = h * 0.5 * g, ry = rx * 0.42;
            p.ellipse(0, 2, rx, ry, (d, a) => (d > 0.82 ? C[6] : d > 0.55 ? C[5] : C[4]), (d) => (d > 0.86 ? 0.45 : 0.6 - 0.25 * d));
          }
          ps.draw(p, "back");
          if (t < GROW + HOLD) {
            // o brilho corre por dentro do cristal uma vez por volta do trecho do meio
            const gl = clamp((t - GROW) / HOLD);
            for (const q of T) {
              const k = ease.outBack(clamp((t - q.d) / (GROW - 0.03)), 2.2);
              if (k <= 0) continue;
              I.blade(p, q.x, q.y, q.x + q.lean * k, q.y - q.h * k, q.w, C, { white: t < q.d + 0.045, jag: q.jag, dim: q.dim, glint: t > GROW ? gl * 1.5 - 0.25 : -1 });
            }
            p.glow(0, -h * 0.4, h * 0.8, C[4], 0.24 + 0.2 * Math.max(0, 1 - t / GROW));
            if (zap) {
              const g = rng(seed, 5, Math.floor(t * 20 + 1e-4));
              for (let i = 0; i < 2; i++) {
                const a = T[g.int(0, T.length - 1)], b = T[g.int(0, T.length - 1)], u = g.range(0.4, 0.95), v = g.range(0.3, 0.9);
                L.crackle(p, L.zigzag(g, a.x + a.lean * u, a.y - a.h * u, b.x + b.lean * v + g.range(-3, 3), b.y - b.h * v, 0.35, 0.3), g.range(0.5, 0.9), C, 0.3);
              }
            }
          } else {
            const u = (t - GROW - HOLD) / 0.1;
            if (u < 1) (p.glow(0, -h * 0.4, h, WHITE, 0.5 * (1 - u)), p.glow(0, -h * 0.4, h * 1.1, C[5], 0.5 * (1 - u)));
          }
          // os cacos do PixelFX somem em 0,35 s; aqui ficam inteiros e só falham no último instante
          const solid = (list, k) => { for (const q of list) q.life *= k; };
          solid(panes.list, 3.5), solid(bits.list, 3.5);
          panes.draw(p, C);
          bits.draw(p);
          solid(panes.list, 1 / 3.5), solid(bits.list, 1 / 3.5);
          ps.draw(p, "front");
        },
      };
    },
  };
}

/** Rajada de neve que passa rente ao chão, girando: enche a Nevasca. */
export function gust({ core: K }, { palette, seed = 4, r = 22 }) {
  const { fit, cycle, TAU, WHITE } = K, D = 0.8;
  return {
    ...box(r + 14, r + 14, r + 8, r + 4), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8);
      // véu de neve: manchas achatadas e bem ralas
      cycle(t, D, 12, seed, (g) => g.range(0.5, 0.75), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU) + age * q.range(3, 5), d = r * q.range(0.2, 0.9), w = r * q.range(0.3, 0.5) * (0.7 + 0.5 * k), al = 0.2 * Math.sin(Math.PI * k), cx = Math.cos(a) * d, cy = Math.sin(a) * d * FLOOR - age * 5;
        const c = q.chance(0.5) ? C[6] : C[5];
        p.each(cx - w, cy - w * 0.5, cx + w, cy + w * 0.5, (x, y, sx, sy) => { const u = ((x - cx) / w) ** 2 + ((y - cy) / (w * 0.5)) ** 2; if (u < 1) p.blendPx(sx, sy, c, al * (1 - u)); });
      });
      // riscos de vento: arcos com cabeça branca
      cycle(t, D, 24, seed + 1, (g) => g.range(0.26, 0.46), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU) + age * q.range(5, 8), d = r * q.range(0.3, 1.1), h = q.range(0, 14) + age * 10, n = q.int(9, 17);
        for (let j = 0; j < n; j++) {
          const b = a - j * (1.1 / d);
          p.dot(Math.cos(b) * d, Math.sin(b) * d * FLOOR - h, j < 3 ? WHITE : j < 8 ? C[6] : C[5], Math.sin(Math.PI * k) * (1.35 - j / n));
        }
      });
      cycle(t, D, 20, seed + 2, (g) => g.range(0.4, 0.75), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU) + age * q.range(3, 6), d = r * q.range(0.1, 1.1), x = Math.cos(a) * d, y = Math.sin(a) * d * FLOOR - q.range(0, 10) - age * 8, on = Math.sin(Math.PI * k);
        p.dot(x, y, WHITE, on * 1.5);
        if (q.chance(0.35)) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.dot(x + dx, y + dy, C[6], on);
      });
      p.glow(0, -4, r * 1.1, C[4], 0.1);
    },
  };
}

// ---------------------------------------------------------------- vapor

/** Tons do vapor, do escuro ao claro, e os mesmos tons ainda quentes: água branca com um toque da cor do elemento. */
const WATER = ["#8486b0", "#a2a5c8", "#bcc0da", "#d2d6e8", "#e4e7f2", "#f2f4fa", "#ffffff"];
const steamRamps = (K, C) => {
  const tint = [K.mix(C[3], C[4], 0.4), K.mix(C[4], C[5], 0.35), K.mix(C[5], C[6], 0.12), K.mix(C[5], C[6], 0.45), K.mix(C[5], C[6], 0.72), C[6], K.WHITE];
  const water = K.fit(WATER, 7), body = tint.map((c, i) => K.mix(c, water[i], 0.6));
  return [body, body.map((c) => K.mix(c, K.WHITE, 0.75))];
};

/** Jato de vapor escaldante: um sopro curto que corre até `reach` pixels e se abre. */
export function breath({ core: K, shot: S }, { palette, reach = 128, spread = 0.34, seed = 11 }) {
  const { fit, burst, fly, flyV, clamp, WHITE } = K, D = 0.5, R = reach, sy = Math.ceil(Math.tan(spread) * R + 16);
  return {
    ...box(8, R + 14, sy, sy), duration: D, loop: false,
    draw(p, t) {
      const C = fit(palette, 8), [BODY, HOT] = steamRamps(K, C), puffs = [];
      // cada tufo para num ponto diferente do cone: juntos cobrem tudo, do cajado até a ponta
      burst(34, seed, (q, i) => {
        const born = q.range(0, 0.12), life = q.range(0.28, 0.38), age = t - born;
        if (age < 0 || age > life) return;
        const k = age / life, far = 0.16 + 0.84 * Math.pow((i + q.next()) / 34, 0.7), a = q.range(-spread, spread) * 0.86, v = R * far * 7.4;
        const [x, y] = fly(4, 0, Math.cos(a) * v, Math.sin(a) * v, age, 0, 7), r = (2 + (4 + 11 * far) * Math.pow(k, 0.6)) * Math.pow(R / 120, 0.7);
        puffs.push({ x, y: y - 6 * k * k, r, a: 0.8 * Math.pow(1 - k, 0.9) * Math.min(1, age / 0.03), b: 1 - 0.35 * k, w: Math.max(0, 0.9 - k * 2.2) });
      });
      S.cloud(p, puffs, BODY, HOT, { dens: 1.25, max: 0.8 });
      // riscos do jato: cabeça branca, cauda fria
      burst(26, seed + 1, (q) => {
        const born = q.range(0, 0.15), life = q.range(0.14, 0.24), age = t - born;
        if (age < 0 || age > life) return;
        const a = q.range(-spread * 0.85, spread * 0.85), v = R * q.range(4.6, 7), [x, y] = fly(4, 0, Math.cos(a) * v, Math.sin(a) * v, age, 0, 3.2), [vx, vy] = flyV(Math.cos(a) * v, Math.sin(a) * v, age, 0, 3.2);
        if (x > R * 1.04) return;
        const s = Math.hypot(vx, vy) || 1, l = 3 + s * 0.02, k = age / life;
        p.line(x - (vx / s) * l, y - (vy / s) * l, x, y, (u) => (u > 0.7 ? WHITE : u > 0.35 ? C[6] : C[5]), 1.3 - k);
      });
      // gotas quentes
      burst(16, seed + 2, (q) => {
        const born = q.range(0.02, 0.16), life = q.range(0.22, 0.34), age = t - born;
        if (age < 0 || age > life) return;
        const a = q.range(-spread, spread), v = R * q.range(0.6, 1) * 6, [x, y] = fly(4, 0, Math.cos(a) * v, Math.sin(a) * v, age, 60, 5.6);
        p.dot(x, y, q.chance(0.5) ? WHITE : C[6], 1.5 - age / life);
      });
      const m = Math.max(0, 1 - t / 0.2);
      if (m > 0) (p.ellipse(3, 0, 5.4 * m + 1, 4 * m + 0.6, C[6], m + 0.3), p.ellipse(3, 0, 3.4 * m, 2.6 * m, WHITE));
      p.glow(4, 0, 18, C[5], 0.45 * m);
      p.glowLine(4, 0, R * 0.8 * Math.min(1, t * 6), 0, 16, C[4], 0.2 * Math.max(0, 1 - t / 0.32));
    },
  };
}

/** Coluna de vapor que rebenta do chão. h: altura em pixels; w: meia largura do pé. */
export function steamColumn({ core: K, shot: S }, { palette, h = 92, w = 9, seed = 4 }) {
  const { fit, burst, fly, clamp, ease, noise, TAU, WHITE } = K, D = 0.8;
  return {
    ...box(Math.ceil(w * 2.6 + 18), Math.ceil(w * 2.6 + 18), h + 24, 16), duration: D, loop: false,
    draw(p, t) {
      const C = fit(palette, 8), [BODY, HOT] = steamRamps(K, C), low = [], high = [];
      // saia de vapor que corre rente ao chão para todos os lados
      burst(44, seed, (q, i) => {
        const age = t - q.range(0, 0.16), life = q.range(0.3, 0.6);
        if (age < 0 || age > life) return;
        const k = age / life, a = (i / 44) * TAU + q.range(-0.3, 0.3), d = w * (0.4 + q.range(0.8, 2.3) * ease.outCubic(k));
        low.push({ x: Math.cos(a) * d, y: Math.sin(a) * d * FLOOR - 5 * k * k, r: w * q.range(0.22, 0.42) * (0.8 + 0.6 * k), a: 0.55 * Math.pow(1 - k, 1.1) * Math.min(1, age / 0.03), b: q.range(0.6, 1), w: Math.max(0, 0.5 - k) });
      });
      S.cloud(p, low, BODY, HOT, { dens: 1, max: 0.6 });
      // o jato: tufos disparados um atrás do outro, que alargam ao subir e se espalham no topo
      burst(74, seed + 5, (q, i) => {
        const born = (i / 74) * 0.32, age = t - born, life = q.range(0.24, 0.42);
        if (age < 0 || age > life) return;
        // cada tufo para numa altura própria: a coluna fica rasgada, sem uma bola única no topo
        const k = age / life, top = h * (0.3 + 0.78 * Math.sqrt(q.next())), up = ease.outCubic(clamp(age / 0.3)), y = -top * up - 9 * k * k, v = clamp(-y / h);
        const x = q.range(-1, 1) * w * (0.25 + 1.5 * v * v) * (0.5 + 0.7 * k) + Math.sin(born * 26 + v * 4) * 2.4;
        high.push({ x, y, r: w * q.range(0.3, 0.52) * (0.8 + 0.55 * v + 0.5 * k), a: 0.95 * Math.pow(1 - k, 1.1) * Math.min(1, age / 0.02), b: 1 - 0.32 * q.next(), w: Math.max(0, 0.9 - k * 1.9) });
      });
      S.cloud(p, high, BODY, HOT, { dens: 1.15, max: 0.9 });
      // núcleo branco enquanto a pressão dura
      const press = 1 - clamp((t - 0.24) / 0.12), H = h * 0.8 * ease.outCubic(clamp(t / 0.14));
      if (press > 0 && H > 4) p.shade(-w, -H, w, 2, (x, y, o) => {
        const v = -y / H, half = w * 0.36 * press * (1 - 0.75 * v * v) * (0.75 + 0.45 * noise(y * 0.19 + t * 30, x < 0 ? seed : seed + 9));
        if (Math.abs(x) > half) return;
        o.c = Math.abs(x) > half - 1 ? C[6] : WHITE;
        o.a = 1.1 - v * 0.8;
      });
      burst(26, seed + 6, (q) => {
        const age = t - q.range(0, 0.22), life = q.range(0.25, 0.44);
        if (age < 0 || age > life) return;
        const [x, y] = fly(q.range(-3, 3), -q.range(0, h * 0.6), q.range(-95, 95), -q.range(60, 200), age, 430, 1);
        p.dot(x, y, q.chance(0.5) ? WHITE : C[6], 1.7 - age / life);
        if (q.chance(0.3)) p.dot(x, y - 1, C[6], 1.4 - age / life);
      });
      p.glowLine(0, 0, 0, -H, w * 2 + 6, C[4], 0.2 * press);
      p.glow(0, 0, w * 3, C[5], 0.4 * Math.max(0, 1 - t / 0.3));
    },
  };
}

/** Vapor parado que cobre o chão, em laço. r: raio em pixels. */
export function fog({ core: K, shot: S }, { palette, r = 26, seed = 6 }) {
  const { fit, cycle, TAU, WHITE } = K, D = 1.6;
  return {
    ...box(r + 12, r + 12, r + 12, r + 4), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), [BODY, HOT] = steamRamps(K, C), puffs = [];
      cycle(t, D, 34, seed, (g) => g.range(0.8, 1.5), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU) + age * 0.6, d = r * Math.sqrt(q.next()) * 0.84;
        puffs.push({ x: Math.cos(a) * d + q.range(-6, 6) * k, y: Math.sin(a) * d * FLOOR - 9 * k, r: r * q.range(0.24, 0.4) * (0.6 + 0.6 * k), a: 0.4 * Math.sin(Math.PI * k), b: q.range(0.65, 1), w: 0 });
      });
      S.cloud(p, puffs, BODY, HOT, { dens: 1.1, max: 0.66 });
      // gotas que fervem e sobem
      cycle(t, D, 14, seed + 1, (g) => g.range(0.35, 0.6), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU), d = r * Math.sqrt(q.next()) * 0.8;
        p.dot(Math.cos(a) * d, Math.sin(a) * d * FLOOR - age * 36, k < 0.5 ? WHITE : C[6], 1.5 - k * 1.4);
      });
    },
  };
}

// ---------------------------------------------------------------- plasma e tormenta

/**
 * Trecho de feixe que se repete na horizontal (emenda a cada `tile` pixels). half: meia largura em pixels.
 */
export function beam({ core: K, bolt: L }, { palette, half = 16, tile = 64, seed = 5 }) {
  const { fit, tileFbm, rng, clamp, TAU, WHITE } = K, D = 0.4, pad = 12;
  return {
    size: [tile, (half + pad) * 2], origin: [0, half + pad], duration: D, loop: true, edge: "none",
    draw(p, t) {
      const C = fit(palette, 8), ph = t / D, W = half, k = TAU / tile;
      p.shade(0, -W - pad, tile, W + pad, (x, y, o) => {
        const n = tileFbm((x / tile) * 8 - ph * 8, y * 0.16 + 5, 8, 0, seed, 2), side = y < 0 ? 1 : 2;
        const rag = tileFbm((x / tile) * 6 - ph * 6, side * 7.3, 6, 0, seed + side, 2) * 3.2;
        const w = W * (0.78 + 0.07 * Math.sin(x * k * 2 - ph * TAU * 2)) + rag, v = Math.abs(y) / Math.max(2, w);
        if (v < 1.0) {
          const l = v - n * 0.22;
          o.c = l < 0.17 ? WHITE : l < 0.32 ? C[6] : l < 0.5 ? C[5] : l < 0.7 ? C[4] : l < 0.88 ? C[3] : C[2];
        } else if (v < 1.16) { o.c = C[2]; o.a = 0.6; }
        const g = clamp(1 - (Math.abs(y) - W * 0.4) / (W * 0.6 + pad));
        o.l = C[4]; o.k = 0.34 * g * g;
      });
      // dois fios de energia trançados em volta do feixe
      for (const s of [0, Math.PI])
        for (let x = 0; x < tile; x += 0.5) {
          const a = x * k * 2 - ph * TAU * 2 + s, y = Math.sin(a) * W * 0.98, front = Math.cos(a) > 0;
          if (!front) continue;
          p.px(x, y, WHITE);
          p.px(x, y + 1, C[6]);
          p.dot(x, y + 2, C[4], 0.6);
        }
      // faíscas que correm junto
      for (let i = 0; i < 7; i++) {
        const q = rng(seed, i), y = q.sign() * W * q.range(0.95, 1.4), x0 = q.range(0, tile) + ph * tile * q.int(1, 2), l = q.range(4, 10);
        for (let j = 0; j < l; j++) p.dot((((x0 - j) % tile) + tile) % tile, y, j < 2 ? WHITE : j < 5 ? C[5] : C[4], 1.2 - j / l);
      }
    },
  };
}

/** Disco de gelo e raio, deitado e girando. r: raio em pixels. */
export function disc({ core: K, bolt: L }, { palette, r = 14, seed = 5, teeth = 7 }) {
  const { fit, rng, TAU, WHITE } = K, D = 0.4, S = Math.ceil(r * 1.75 + 10), Q = 0.82;
  return {
    ...box(S, S, S, S), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), rot = ((TAU / teeth) * 5 * t) / D, seg = TAU / teeth, frac = (x) => x - Math.floor(x), f = Math.floor(t * 30 + 1e-6);
      // sombra fina embaixo dá a espessura do disco
      const pixel = (x, y, lift) => {
        const yy = (y - lift) / Q, d = Math.hypot(x, yy), th = Math.atan2(yy, x), ph = frac((th - rot) / seg);
        const tooth = r * 0.52 * Math.pow(ph, 1.3);
        if (d > r + tooth) return 0;
        if (lift) return C[1];
        if (d > r) return ph > 0.9 ? WHITE : ph > 0.72 ? C[6] : ph > 0.42 ? C[5] : C[4];
        if (d < r * 0.15) return WHITE;
        if (d < r * 0.28) return C[1];
        if (d > r - 1.3) return C[6];
        // facetas de gelo em pás, com um fio claro na aresta
        const fa = frac((th - rot * 0.5) / (TAU / 6) + d * 0.02);
        return fa < 0.09 ? WHITE : fa < 0.4 ? C[5] : fa < 0.72 ? C[4] : C[3];
      };
      p.shade(-S, -S, S, S, (x, y) => pixel(x, y, 2.4));
      p.shade(-S, -S, S, S, (x, y) => pixel(x, y, 0));
      // rastro dos dentes: um arco fino por fora
      for (let i = 0; i < teeth; i++) for (let j = 1; j < 12; j++) {
        const a = rot + (i + 1) * seg - j * 0.045, d = r * 1.52 - j * 0.12;
        p.dot(Math.cos(a) * d, Math.sin(a) * d * Q, j < 3 ? C[6] : C[4], 0.9 - j * 0.075);
      }
      const g = rng(seed, 3, f);
      for (let i = 0; i < 3; i++) {
        const a = g.range(0, TAU), b = a + g.range(-0.9, 0.9), r0 = r * g.range(0.1, 0.5), r1 = r * g.range(1.15, 1.8);
        L.crackle(p, L.zigzag(g, Math.cos(a) * r0, Math.sin(a) * r0 * Q, Math.cos(b) * r1, Math.sin(b) * r1 * Q, 0.3, 0.35), g.range(0.5, 0.95), C, 0.3);
      }
      p.glow(0, 0, r * 1.8 + 5, C[4], 0.4);
      p.glow(0, 0, r * 0.6, C[6], 0.3);
    },
  };
}

/**
 * Ciclone visto de cima: fitas de vento com neve sobem girando por um funil. h: altura; r: raio da boca.
 */
export function cyclone({ core: K, bolt: L }, { palette, h = 82, r = 34, seed = 5 }) {
  const { fit, cycle, rng, clamp, TAU, WHITE } = K, D = 1.0, Q = 0.46;
  const radius = (v) => r * (0.24 + 0.76 * Math.pow(v, 1.25)), axis = (v, ph) => (5 * Math.sin(TAU * ph + v * 3.4) + 2 * Math.sin(TAU * 2 * ph - v * 5)) * v;
  return {
    ...box(Math.ceil(r + 18), Math.ceil(r + 18), Math.ceil(h + r * Q + 12), 16), duration: D, loop: true,
    draw(p, t) {
      const C = fit(palette, 8), ph = t / D;
      // o corpo: um véu translúcido, mais denso nas bordas, onde se olha através de mais ar
      const veil = () => p.each(-r - 14, -h, r + 14, 2, (x, y, sx, sy) => {
        const v = clamp(-y / h), R = radius(v), u = (x - axis(v, ph)) / R;
        if (u * u >= 1) return;
        const rim = Math.abs(u) ** 3, al = (0.3 + 0.34 * rim) * (v > 0.8 ? (1 - v) / 0.2 : 1);
        p.blendPx(sx, sy, rim > 0.55 ? C[3] : C[2], al);
      });
      // as fitas: duas hélices finas de vento, a de trás mais escura; giram 2 e 3 voltas por laço
      const ribbons = (front) => {
        for (let y = 0; y <= h; y += 0.5) {
          const v = y / h, R = radius(v), x0 = axis(v, ph), n = Math.ceil(R * TAU * 0.6), k = Math.pow(v, 0.8) * TAU;
          for (let j = 0; j < n; j++) {
            const an = (front ? 0 : Math.PI) + (j / n) * Math.PI;
            const one = Math.sin(an - k * 3.1 - ph * TAU * 2), two = Math.sin(an - k * 4.6 - ph * TAU * 3 + 2);
            const w = Math.max((one - 0.62) / 0.38, (two - 0.8) / 0.2);
            if (w <= 0) continue;
            const c = front ? (w > 0.72 ? WHITE : w > 0.42 ? C[6] : w > 0.18 ? C[5] : C[4]) : w > 0.6 ? C[4] : C[3];
            p.dot(x0 + Math.cos(an) * R, -y + Math.sin(an) * R * Q, c, v > 0.86 ? (1 - v) / 0.14 : 1);
          }
        }
      };
      // lascas e flocos em órbita
      const orbit = (front) => cycle(t, D, 46, seed, (g) => g.range(0.5, 0.85), (age, life, q, i) => {
        const v = clamp(q.range(0, 0.55) + age * q.range(0.3, 0.7)), k = age / life, a = q.range(0, TAU) + age * q.range(9, 13), s = Math.sin(a);
        if (s >= 0 !== front) return;
        const R = radius(v) * q.range(1.04, 1.34), x = axis(v, ph) + Math.cos(a) * R, y = -v * h + s * R * Q, on = Math.sin(Math.PI * k) * 1.6, b = a - 0.3, xb = axis(v, ph) + Math.cos(b) * R, yb = -v * h + 2 + Math.sin(b) * R * Q;
        p.line(xb, yb, x, y, front ? C[6] : C[3], (u) => u * on);
        p.dot(x, y, front ? WHITE : C[5], on);
        if (front && i % 4 === 0) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.dot(x + dx, y + dy, C[6], on);
      });
      // neve varrida em volta do pé
      cycle(t, D, 16, seed + 7, (g) => g.range(0.4, 0.7), (age, life, q) => {
        const k = age / life, a = q.range(0, TAU) + age * 6, d = r * (0.3 + 0.62 * k), al = 0.36 * (1 - k);
        p.disc(Math.cos(a) * d, Math.sin(a) * d * FLOOR - 1, 2.5 + 4 * k, q.chance(0.5) ? C[6] : C[5], (u) => al * (1 - u * u));
      });
      ribbons(false), orbit(false), veil();
      p.glow(axis(0.5, ph), -h * 0.5, h * 0.5, C[4], 0.3);
      ribbons(true), orbit(true);
      const g = rng(seed, 9, Math.floor(t * 20 + 1e-4));
      for (let i = 0; i < 2; i++) {
        const v = g.range(0.15, 0.85), w = clamp(v + g.range(-0.25, 0.25)), a = g.range(0.2, Math.PI - 0.2), b = a + g.range(-1.1, 1.1);
        L.crackle(p, L.zigzag(g, axis(v, ph) + Math.cos(a) * radius(v), -v * h + Math.sin(a) * radius(v) * Q, axis(w, ph) + Math.cos(b) * radius(w) * 1.15, -w * h + Math.sin(b) * radius(w) * Q, 0.3, 0.4), g.range(0.6, 1), C, 0.35);
      }
      p.glow(0, 0, r * 0.8, C[5], 0.3);
    },
  };
}
