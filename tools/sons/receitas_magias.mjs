// Magias: tiro, acerto, habilidades, supremas, chão que queima e troca de elemento.
// Os tempos são os do jogo (entities/spells/): mudou lá, muda aqui.

import { Scene, bp, env, fit, fm, glide, hold, hp, lerp, lp, noise, osc, path, perc, range, smooth } from './dsp.mjs';
import * as m from './materiais.mjs';

/** Cena com um só lugar para somar tudo. */
const scene = (dur, build, wrap = false) => {
  const s = new Scene(dur, wrap);
  build(s);
  return s;
};
const one = (dur, build, extra = {}) => ({ rate: 32000, ...extra, make: (take) => scene(dur, (s) => build(s, take)) });
const loop = (dur, build, extra = {}) => ({ rate: 32000, loop: true, ...extra, make: () => scene(dur, build, true) });
/** Sobe num instante e cai: para fogo solto de uma vez. */
const burst = (a, d) => perc(a, d);

// ---------------------------------------------------------------- tiros

const attacks = {
  // mana pura: um golpe de ar com um sino curto dentro
  'ataque/mana': one(0.5, (s, k) => {
    const f = [1180, 1320, 1050][k];
    s.add(m.boom({ from: 210, to: 72, fall: 0.022, time: 0.2 }), 0, 0.75);
    s.add(m.crack({ time: 0.008, low: 1600 }), 0, 0.35);
    s.add(m.whoosh({ time: 0.3, from: 700, top: 3200, to: 500, at: 0.12 }), 0, 0.8);
    s.add(env(fm(0.35, glide(f * 1.6, f * 0.7, 0.2), 2.01, (t) => 3.2 * Math.exp(-t / 0.05)), perc(0.002, 0.3)), 0, 0.3);
    s.reverb(0.5, 0.12);
  }, { n: 3 }),

  'ataque/raio': one(0.7, (s) => {
    s.add(m.crack({ time: 0.012, low: 1800, dirt: 4 }), 0, 0.7);
    s.add(m.zap({ time: 0.17, from: 9000, to: 600, rough: 80 }), 0, 0.8);
    s.add(m.thunder({ time: 0.6, near: 14, height: 130, forks: 2, tear: 0.6 }), 0, 0.5);
    s.add(m.boom({ from: 190, to: 60, fall: 0.02, time: 0.2 }), 0, 0.55);
    s.add(m.zap({ time: 0.07, from: 5200, to: 1400, rough: 140 }), range(0.07, 0.11), 0.35);
  }, { n: 4, rate: 32000 }),

  // bola de fogo: soco grave e o ronco do fogo saindo
  'ataque/fogo': one(0.8, (s) => {
    s.add(m.boom({ from: 170, to: 46, fall: 0.035, time: 0.4, dirt: 2.6 }), 0, 0.9);
    s.add(m.jet({ time: 0.5, f: glide(190, 84, 0.4), scream: 0.9, shape: burst(0.012, 0.5) }), 0, 0.62);
    s.add(m.fire({ time: 0.65, low: 220, high: 1900, grit: 2.6, flutter: 20, shape: burst(0.015, 0.7) }), 0, 0.6);
    s.add(m.crack({ time: 0.012, low: 500 }), 0, 0.4);
    s.add(m.crackle(0.6, (t) => 60 * Math.exp(-t / 0.25), 0.8), 0.05, 0.5);
  }, { n: 3 }),

  // três lanças: assobio cortante com ponta de vidro
  'ataque/gelo': one(0.6, (s, k) => {
    for (let i = 0; i < 3; i++) {
      s.add(m.iceChirp({ time: 0.07, from: 9000 - i * 900, to: 900 + 160 * k }), i * 0.014, 0.4);
      s.add(m.glass({ f: [2100, 2500, 1850][(i + k) % 3], time: 0.35, n: 5, bright: 0.85 }), i * 0.014, 0.16);
    }
    s.add(m.whoosh({ time: 0.26, from: 1500, top: 6500, to: 1800, q: 1.6, at: 0.14 }), 0, 0.85);
    s.add(m.boom({ from: 160, to: 80, fall: 0.015, time: 0.12 }), 0, 0.42);
    s.reverb(0.6, 0.1, 1.4);
  }, { n: 3, rate: 32000 }),

  // esfera instável: turbina e arco ao mesmo tempo
  'ataque/plasma': one(0.7, (s) => {
    s.add(m.boom({ from: 200, to: 50, fall: 0.03, time: 0.34, dirt: 3 }), 0, 0.85);
    s.add(m.zap({ time: 0.12, from: 6000, to: 500, rough: 70 }), 0, 0.5);
    s.add(m.jet({ time: 0.5, f: glide(120, 260, 0.45), scream: 1.3, shape: burst(0.01, 0.48) }), 0, 0.6);
    s.add(m.buzz({ time: 0.4, rate: 130, shape: burst(0.01, 0.42) }), 0.02, 0.42);
  }, { n: 3 }),

  // um sopro emenda no outro (sai um a cada 0,2 s): começo e fim macios
  'ataque/vapor': one(0.6, (s) => {
    s.add(m.jet({ time: 0.5, f: glide(range(118, 132), 92, 0.45), scream: 1, shape: hold(0.04, 0.38, 0.5) }), 0, 0.6);
    s.add(m.fire({ time: 0.55, low: 240, high: 2100, grit: 2.6, flutter: 18, shape: hold(0.045, 0.4, 0.55) }), 0, 0.55);
    s.add(m.boom({ from: 130, to: 58, fall: 0.03, time: 0.18 }), 0, 0.4);
    // a ponta do jato vira gelo
    for (let i = 0; i < 2; i++) s.add(m.iceChirp({ time: 0.06, from: 8200, to: range(700, 1300) }), range(0.16, 0.3), 0.3);
    s.add(m.rain(0.34, 26, () => m.glass({ f: range(2600, 5600), time: 0.09, n: 3 })), 0.18, 0.22);
  }, { n: 4 }),
  // o disco sai girando, com som de lâmina
  'ataque/tormenta': one(0.75, (s, k) => {
    s.add(m.whoosh({ time: 0.4, from: 500, top: 4200, to: 700, q: 2, at: 0.18 }), 0, 0.9);
    s.add(m.metal({ f: [1420, 1580, 1310][k], time: 0.6, n: 7, hard: 0.7 }), 0, 0.42);
    s.add(m.iceChirp({ time: 0.09, from: 8000, to: 700 }), 0, 0.35);
    s.add(m.zap({ time: 0.1, from: 5000, to: 1200, rough: 120 }), 0.01, 0.35);
    s.add(m.boom({ from: 170, to: 64, fall: 0.02, time: 0.18 }), 0, 0.55);
  }, { n: 3, rate: 32000 }),
  'ataque/tormenta_voo': loop(0.96, (s) => {
    const spin = (t) => 0.35 + 0.65 * (0.5 + 0.5 * Math.sin(Math.PI * 2 * t * fit(12.5, 0.96))) ** 2;
    s.add(env(m.seamless(0.96, (d) => bp(noise(d, 'pink'), 2600, 1.6), 0.3), spin), 0, 1.6);
    s.add(env(osc(0.96, fit(1310, 0.96)), spin), 0, 0.08);
    s.add(env(osc(0.96, fit(1975, 0.96)), spin), 0, 0.06);
    s.add(m.buzz({ time: 0.96, rate: 104, wrap: true }), 0, 0.22);
  }),
  // Disco Serra: parado na ponta, morde o ar cinco vezes
  'ataque/tormenta_serra': one(1.1, (s) => {
    for (let i = 0; i < 5; i++) {
      s.add(m.metal({ f: 1500 + i * 60, time: 0.24, n: 7, hard: 0.9 }), i * 0.16, 0.4);
      s.add(m.zap({ time: 0.09, from: 6500, to: 1500, rough: 170 }), i * 0.16, 0.4);
      s.add(m.boom({ from: 180, to: 90, fall: 0.012, time: 0.08 }), i * 0.16, 0.4);
    }
    s.add(m.whoosh({ time: 0.9, from: 1800, top: 3600, to: 2200, q: 2.4, at: 0.5 }), 0, 0.6);
  }, { n: 2 }),
  'ataque/tormenta_volta': one(0.4, (s) => {
    s.add(m.metal({ f: range(1900, 2300), time: 0.3, n: 6, hard: 0.8 }), 0, 0.5);
    s.add(m.zap({ time: 0.06, from: 4500, to: 1500, rough: 160 }), 0, 0.4);
    s.add(m.boom({ from: 150, to: 80, fall: 0.012, time: 0.09 }), 0, 0.5);
  }, { n: 2 }),

  // Quinto Tiro: taiko e claquete por cima do tiro normal
  'ataque/forte': one(1.1, (s) => {
    s.add(m.taiko({ f: 58, time: 0.8, hard: 1.3 }), 0, 1);
    s.add(m.clapper({ f: 1180 }), 0, 0.4);
    s.add(m.boom({ from: 130, to: 36, fall: 0.05, time: 0.6 }), 0, 0.7);
    s.reverb(1.1, 0.2);
  }, { n: 2 }),
};

// ---------------------------------------------------------------- acertos

const hits = {
  'acerto/mana': one(0.4, (s) => {
    s.add(m.boom({ from: 240, to: 90, fall: 0.012, time: 0.1 }), 0, 0.7);
    s.add(m.crack({ time: 0.008, low: 1500 }), 0, 0.5);
    s.add(m.glass({ f: range(1300, 1700), time: 0.25, n: 4 }), 0, 0.35);
    s.add(m.whoosh({ time: 0.2, from: 2500, top: 3000, to: 600, at: 0.05 }), 0, 0.4);
  }, { n: 3 }),
  'acerto/mana_fim': one(0.35, (s) => {
    s.add(m.whoosh({ time: 0.3, from: 1800, top: 2600, to: 700, at: 0.2 }), 0, 0.6);
    s.add(m.glass({ f: range(2200, 2700), time: 0.2, n: 3 }), 0, 0.16);
  }, { n: 2 }),
  'acerto/raio': one(0.35, (s) => {
    s.add(m.crack({ time: 0.007, low: 2200, dirt: 4 }), 0, 0.6);
    s.add(m.zap({ time: range(0.05, 0.1), from: range(6000, 9500), to: range(700, 1500), rough: 130 }), 0, 0.75);
    s.add(m.boom({ from: 210, to: 90, fall: 0.01, time: 0.08 }), 0, 0.4);
  }, { n: 4, rate: 32000 }),
  'acerto/gelo': one(0.45, (s) => {
    s.add(m.shatter({ time: 0.35, f: range(2300, 3000), rate: 130, fall: 0.06 }), 0, 0.7);
    s.add(m.boom({ from: 200, to: 95, fall: 0.012, time: 0.08 }), 0, 0.5);
  }, { n: 4, rate: 32000 }),
  'acerto/plasma': one(0.4, (s) => {
    s.add(m.blast({ size: 0.3, time: 0.32, open: 4500, debris: 12 }), 0, 0.7);
    s.add(m.zap({ time: 0.08, from: 5200, to: 700, rough: 110 }), 0, 0.55);
  }, { n: 3 }),
  'acerto/vapor': one(0.4, (s) => {
    s.add(m.fire({ time: 0.3, low: 260, high: 2200, grit: 2.4, shape: burst(0.006, 0.3) }), 0, 0.5);
    s.add(m.iceChirp({ time: 0.05, from: 8800, to: 900 }), 0, 0.4);
    s.add(m.glass({ f: range(2300, 3200), time: 0.24, n: 4 }), 0.012, 0.24);
    s.add(m.boom({ from: 180, to: 84, fall: 0.012, time: 0.09 }), 0, 0.45);
  }, { n: 3 }),
  'acerto/tormenta': one(0.4, (s) => {
    s.add(m.zap({ time: 0.07, from: 7500, to: 1300, rough: 140 }), 0, 0.5);
    s.add(m.iceChirp({ time: 0.06, from: 8500, to: 1000 }), 0, 0.4);
    s.add(m.glass({ f: range(2400, 3300), time: 0.25, n: 5 }), 0, 0.28);
    s.add(m.boom({ from: 190, to: 90, fall: 0.01, time: 0.07 }), 0, 0.35);
  }, { n: 3, rate: 32000 }),

  // a bola de fogo e a esfera de plasma estourando
  'estouro/fogo': one(1.2, (s) => {
    s.add(m.blast({ size: 0.75, time: 0.9, dirt: 3.4, open: 5500 }), 0, 0.95);
    s.add(m.fire({ time: 1, low: 240, high: 1500, grit: 3, shape: burst(0.02, 0.95) }), 0, 0.55);
    s.add(m.howl({ time: 0.6, f: (t) => 104 - 50 * t, shape: burst(0.03, 0.6) }), 0.01, 0.22);
    s.add(m.crackle(0.9, (t) => 55 * Math.exp(-t / 0.3)), 0.08, 0.5);
  }, { n: 3 }),
  'estouro/plasma': one(1.1, (s) => {
    s.add(m.blast({ size: 0.65, time: 0.75, dirt: 3.4, open: 6500 }), 0, 0.9);
    s.add(m.jet({ time: 0.6, f: glide(230, 70, 0.5), scream: 1.2, shape: burst(0.01, 0.55) }), 0, 0.4);
    for (let i = 0; i < 3; i++) s.add(m.zap({ time: 0.1, from: range(5000, 8000), to: range(500, 1200), rough: 90 }), 0.02 + i * range(0.03, 0.06), 0.42);
    s.add(m.buzz({ time: 0.5, rate: 120, shape: burst(0.01, 0.5) }), 0.03, 0.3);
  }, { n: 3 }),
};

// ---------------------------------------------------------------- habilidades

const skills = {
  // ---- fogo
  'magia/fogo_q': one(2.2, (s) => {
    s.add(m.taiko({ f: 60, time: 0.9, hard: 1.2 }), 0, 0.8);
    s.add(m.blast({ size: 1.15, time: 1.7, dirt: 3.6 }), 0, 0.95);
    // o anel correndo até a borda em 0,28 s
    s.add(m.whoosh({ time: 0.6, from: 260, top: 2400, to: 200, q: 0.8, at: 0.4 }), 0, 1.1);
    s.add(m.jet({ time: 1.2, f: glide(210, 72, 0.9), scream: 1, shape: path([[0, 0], [0.03, 1], [0.3, 0.8], [1.2, 0]]) }), 0, 0.55);
    s.add(m.howl({ time: 1.1, f: (t) => 96 - 34 * t }), 0.03, 0.34);
    s.add(m.fire({ time: 1.9, low: 200, high: 1300, grit: 2.6, shape: burst(0.05, 2) }), 0.05, 0.5);
    s.add(m.crackle(1.6, (t) => 70 * Math.exp(-t / 0.6)), 0.2, 0.5);
    s.reverb(1.6, 0.14, 0.8);
  }),
  // Lago de Lava: a rocha derrete e fica borbulhando, grossa, até secar
  'magia/fogo_lava': one(6, (s) => {
    const all = path([[0, 0], [0.3, 1], [4.8, 0.85], [6, 0]]);
    s.add(m.fire({ time: 5.9, low: 90, high: 620, grit: 3.2, flutter: 5, shape: all }), 0, 0.8);
    s.add(m.howl({ time: 5.6, f: (t) => 48 + 5 * Math.sin(t * 2.3), growl: 13, dirt: 3, shape: all }), 0.1, 0.32);
    for (let i = 0; i < 26; i++) {
      const at = range(0.25, 5), f = range(70, 150);
      s.add(env(osc(0.16, glide(f, f * 2.3, 0.14)), perc(0.01, 0.13)), at, range(0.3, 0.6), range(-0.6, 0.6));
      s.add(m.crack({ time: 0.01, low: 400 }), at + 0.13, 0.14);
    }
    s.add(m.crackle(5.5, (t) => 26 * all(t)), 0.2, 0.45);
  }, { stereo: true }),
  // a parede sobe labareda por labareda
  'magia/fogo_e': one(2, (s) => {
    s.add(m.grind({ time: 0.35, f: 170, shape: burst(0.02, 0.4) }), 0, 0.4);
    for (let i = 0; i < 7; i++) s.add(m.blast({ size: 0.55, time: 0.6, dirt: 3, debris: 8, open: 3800, bright: 0.6 }), i * 0.032, 0.34);
    s.add(m.taiko({ f: 66, time: 0.7 }), 0, 0.7);
    s.add(m.jet({ time: 1.5, f: glide(62, 168, 0.55), scream: 1.1, shape: path([[0, 0], [0.12, 0.7], [0.4, 1], [1.5, 0]]) }), 0, 0.7);
    s.add(m.fire({ time: 1.9, low: 210, high: 1700, grit: 2.8, shape: path([[0, 0], [0.2, 1], [0.8, 0.7], [1.9, 0]]) }), 0, 0.6);
    s.reverb(1.2, 0.1, 0.8);
  }),
  // a queda grita e, um instante antes do chão, some: o vácuo
  'magia/fogo_r_queda': one(0.9, (s) => {
    const near = (t) => (t < 0.855 ? (t / 0.855) ** 1.9 : 0);
    for (const pan of [-0.7, 0.7]) {
      s.add(m.jet({ time: 0.9, f: glide(420 + pan * 12, 118, 0.86, 1.5), scream: 1.5, shape: near }), 0, 0.6, pan);
      s.add(m.fire({ time: 0.9, low: 260, high: 2400, grit: 3, shape: near }), 0, 0.55, -pan);
    }
    s.add(m.howl({ time: 0.9, f: glide(210, 78, 0.86), growl: 33, dirt: 4, shape: near }), 0, 0.6);
  }, { stereo: true, rate: 32000 }),
  // o maior golpe do jogo: a "roda do sol"
  'magia/fogo_r': one(4.6, (s) => {
    s.add(m.crack({ time: 0.05, low: 500, dirt: 5 }), 0, 0.8);
    s.add(m.boom({ from: 190, to: 27, fall: 0.11, time: 2.8, dirt: 3.4 }), 0, 1.2);
    s.add(m.taiko({ f: 47, time: 1.6, hard: 1.5 }), 0, 1);
    s.wide(() => m.blast({ size: 2, time: 3.4, dirt: 4.4, open: 9000, debris: 90 }), 0, 0.85);
    s.wide(() => m.jet({ time: 3, f: glide(range(170, 180), 46, 2.4), scream: 1.4, grit: 3.4, shape: path([[0, 0], [0.05, 1], [0.6, 0.85], [3, 0]]) }), 0.02, 0.55);
    // o demônio gritando dentro do fogo, e o segundo ronco que volta
    s.wide(() => m.howl({ time: 2.6, f: (t) => 92 - 20 * t + 6 * Math.sin(t * 9), growl: 24, dirt: 4 }), 0.05, 0.52);
    s.wide(() => m.fire({ time: 4, low: 180, high: 1200, grit: 3.4, flutter: 9, shape: path([[0, 0], [0.1, 1], [0.5, 0.7], [0.75, 1], [4, 0]]) }), 0, 0.62);
    s.add(m.taiko({ f: 52, time: 1.1 }), 0.42, 0.5);
    for (const pan of [-0.6, 0.6]) s.add(m.crackle(3.4, (t) => 110 * Math.exp(-t / 1.1)), 0.3, 0.55, pan);
    s.reverb(3.2, 0.2, 0.7, 0.03);
  }, { stereo: true, rate: 32000 }),

  // ---- gelo
  'magia/gelo_q': one(2, (s) => {
    for (let i = 0; i < 8; i++) {
      s.add(m.iceGrow({ f: 2100 - i * 150, time: 0.35 + i * 0.03, loud: 0.5 + i * 0.07 }), i * 0.045, 0.75);
      s.add(m.boom({ from: 150 - i * 6, to: 62 - i * 2.5, fall: 0.018, time: 0.12 + i * 0.03 }), i * 0.045, 0.3 + i * 0.07);
    }
    s.add(m.taiko({ f: 64, time: 0.6 }), 0.315, 0.5);
    s.add(m.shatter({ time: 0.6, f: 2600, rate: 70, fall: 0.14 }), 1.12, 0.22);
    s.reverb(1.3, 0.16, 1.5);
  }, {}),
  // nevasca de 4 segundos
  'magia/gelo_e': one(4.5, (s) => {
    const all = path([[0, 0], [0.25, 1], [3.6, 1], [4.4, 0]]);
    s.add(m.shatter({ time: 0.7, f: 1800, rate: 120, fall: 0.15 }), 0, 0.4);
    s.add(m.boom({ from: 130, to: 44, fall: 0.05, time: 0.7 }), 0, 0.6);
    s.wide(() => m.wind({ time: 4.4, low: 380, high: 1250, q: 5, speed: 1.7, whistle: 0.7, shape: all }), 0, 1.1);
    s.wide(() => m.wind({ time: 4.4, low: 120, high: 300, q: 2, speed: 2.2, whistle: 0.1, shape: all }), 0, 0.8);
    s.wide(() => env(hp(noise(4.4), 5200), (t) => all(t) * (0.6 + 0.4 * Math.sin(t * 7))), 0, 0.05);
    for (const pan of [-0.7, 0.7]) {
      s.add(m.rain(4, 17, () => m.glass({ f: range(1700, 5200), time: range(0.05, 0.2), n: 4 }), all), 0.15, 0.16, pan);
      for (let i = 0; i < 6; i++) s.add(m.iceGrow({ f: range(1200, 2600), time: 0.3 }), range(0.3, 3.5), 0.2, pan);
    }
  }, { stereo: true }),
  // Olho da Nevasca: o vento fecha no meio e tudo prende de uma vez
  'magia/gelo_olho': one(1.9, (s) => {
    s.add(m.crack({ time: 0.03, low: 1200, dirt: 4 }), 0, 0.6);
    s.add(m.blast({ size: 0.9, time: 1.1, dirt: 2.6 }), 0, 0.7);
    for (let i = 0; i < 9; i++) s.add(m.iceGrow({ f: 2300 - i * 160, time: 0.5 }), i * 0.018, 0.42);
    s.add(m.whoosh({ time: 0.5, from: 2600, top: 2800, to: 300, q: 1.6, at: 0.05 }), 0, 0.6);
    s.add(m.shatter({ time: 0.7, f: 2400, rate: 90, fall: 0.16 }), 0.5, 0.4);
    s.reverb(1.6, 0.16, 1.4);
  }, { rate: 32000 }),
  // Segundo Inverno: os cacos correm de volta e o gelo sobe outra vez, mais agudo
  'magia/gelo_segundo': one(1.5, (s) => {
    s.add(m.whoosh({ time: 0.5, from: 5200, top: 5600, to: 700, q: 1.8, at: 0.1 }), 0, 0.7);
    s.add(m.rain(0.35, 70, () => m.glass({ f: range(2600, 6000), time: 0.08, n: 3 })), 0, 0.3);
    s.add(m.boom({ from: 150, to: 40, fall: 0.06, time: 0.9 }), 0.05, 0.8);
    for (let i = 0; i < 11; i++) s.add(m.iceGrow({ f: 2700 - i * 130, time: 0.5 }), 0.05 + i * 0.024, 0.4, (i % 2 ? 1 : -1) * 0.5);
    s.add(m.wind({ time: 1.2, low: 500, high: 1500, q: 5, speed: 3, whistle: 0.8, shape: burst(0.1, 1.2) }), 0.1, 0.6);
    s.reverb(1.6, 0.18, 1.4);
  }, { stereo: true, rate: 32000 }),
  // tudo congela até a borda (0,45 s), o gelo range... e o ar some (1,95 s)
  'magia/gelo_r': one(1.95, (s) => {
    s.add(m.crack({ time: 0.03, low: 1400, dirt: 4 }), 0, 0.6);
    s.add(m.boom({ from: 170, to: 30, fall: 0.08, time: 1.4, dirt: 2.4 }), 0, 1);
    s.add(m.taiko({ f: 50, time: 1.1, hard: 1.2 }), 0, 0.7);
    for (let i = 0; i < 26; i++) {
      const k = i / 25;
      s.add(m.iceGrow({ f: lerp(2300, 950, k) * range(0.85, 1.15), time: 0.45, loud: 1 - 0.4 * k }), 0.45 * k ** 0.8, 0.34, (i % 2 ? 1 : -1) * k * 0.95);
    }
    // o cristal segurando a nota, cada vez mais tenso
    const tense = (t) => smooth(0.25, 1.75, t) ** 1.5 * (t < 1.9 ? 1 : 0);
    s.wide(() => env(m.choir({ notes: [1244.5, 1318.5, 1864.7], time: 1.95, vowel: 'u', breath: 0.02 }), tense), 0, 0.5);
    s.wide(() => m.creak({ time: 1.5, rate: (t) => 9 + 34 * t * t, body: [700, 1500, 2700, 4300], shape: (t) => t / 1.5 }), 0.42, 0.6);
    s.add(m.suction({ time: 0.42, from: 500, to: 5200, tone: 0.2 }), 1.48, 0.7);
    s.reverb(1.8, 0.12, 1.6);
    // o eco também morre: vácuo
    s.each((x) => env(x, (t) => (t < 1.88 ? 1 : Math.max(0, 1 - (t - 1.88) / 0.02))));
  }, { stereo: true, rate: 32000 }),
  'magia/gelo_r_quebra': one(3.4, (s) => {
    s.add(m.blast({ size: 1.6, time: 2, dirt: 3, open: 11000, debris: 0 }), 0, 0.85);
    s.add(m.taiko({ f: 49, time: 1.4, hard: 1.4 }), 0, 0.9);
    s.wide(() => m.shatter({ time: 2.4, f: 2100, rate: 330, fall: 0.42 }), 0, 0.62);
    s.wide(() => m.shatter({ time: 1.4, f: 1150, rate: 80, fall: 0.3 }), 0.03, 0.5);
    s.wide(() => m.whoosh({ time: 1.3, from: 700, top: 5200, to: 500, q: 0.8, at: 0.08 }), 0, 0.5);
    s.reverb(2.8, 0.22, 1.7, 0.02);
  }, { stereo: true, rate: 32000 }),

  // ---- raio
  'magia/raio_q': one(2.3, (s) => {
    s.add(m.crack({ time: 0.03, low: 1200, dirt: 5 }), 0, 0.8);
    s.add(m.thunder({ time: 2, near: 26, height: 380 }), 0, 0.95);
    s.add(m.boom({ from: 180, to: 36, fall: 0.045, time: 0.9, dirt: 3 }), 0, 0.95);
    for (let i = 0; i < 5; i++) s.add(m.zap({ time: range(0.07, 0.16), from: range(6000, 9500), to: range(600, 1400), rough: 90 }), 0.03 + i * 0.045, 0.4);
    s.add(m.buzz({ time: 0.8, rate: 112, shape: burst(0.01, 0.8) }), 0.06, 0.26);
  }, {}),
  'magia/raio_e': loop(1.6, (s) => {
    const beat = (t) => 0.6 + 0.4 * Math.sin(Math.PI * 2 * t * 5);
    s.add(m.buzz({ time: 1.6, rate: 95, wrap: true }), 0, 0.62);
    s.add(env(osc(1.6, fit(62, 1.6), 'saw'), beat), 0, 0.12);
    s.add(env(osc(1.6, fit(248, 1.6)), beat), 0, 0.12);
    s.add(env(osc(1.6, fit(251.5, 1.6)), beat), 0, 0.1);
    for (let i = 0; i < 7; i++) s.add(m.zap({ time: range(0.05, 0.12), from: range(4500, 9000), to: range(800, 1800), rough: 120 }), range(0, 1.6), 0.4);
    s.each((x) => lp(x, 9000));
  }),
  'magia/raio_e_fim': one(1.4, (s) => {
    s.add(m.blast({ size: 0.85, time: 1.1, open: 9000 }), 0, 0.85);
    s.add(m.thunder({ time: 1.1, near: 18, height: 200, forks: 2 }), 0, 0.5);
    for (let i = 0; i < 4; i++) s.add(m.zap({ time: 0.13, from: range(6000, 9000), to: 700, rough: 80 }), i * 0.03, 0.4);
  }, {}),
  // o céu fecha: três segundos de tempestade por baixo dos raios
  'magia/raio_r': one(4, (s) => {
    const all = path([[0, 0], [0.3, 0.9], [2.9, 1], [4, 0]]);
    s.add(m.boom({ from: 110, to: 28, fall: 0.14, time: 1.8, dirt: 3 }), 0, 0.9);
    s.add(m.taiko({ f: 48, time: 1.2 }), 0, 0.7);
    for (let i = 0; i < 5; i++) s.add(m.taiko({ f: 54, time: 0.6 }), 0.55 + i * 0.52, 0.42);
    s.wide(() => env(lp(noise(4, 'brown'), 240), all), 0, 0.9);
    s.wide(() => m.wind({ time: 4, low: 200, high: 620, q: 3, speed: 1.8, shape: all }), 0, 0.6);
    // o juiz: coro grave e desafinado que sobe
    s.wide(() => env(m.choir({ notes: [98, 103.8, 146.8, 155.6], time: 4, vowel: 'o', breath: 0.1 }), all), 0, 0.5);
    s.wide(() => m.buzz({ time: 3.6, rate: 60, shape: all }), 0.1, 0.24);
    s.reverb(2, 0.14, 0.6);
  }, { stereo: true }),
  // Juízo Final: 0,45 s de ar puxado e o céu inteiro desce de uma vez
  'magia/raio_juizo': one(3, (s) => {
    s.add(m.crack({ time: 0.05, low: 900, dirt: 6 }), 0, 0.9);
    s.wide(() => m.thunder({ time: 2.8, near: range(9, 15), height: 420, forks: 4 }), 0, 0.8);
    s.add(m.blast({ size: 1.4, time: 2, dirt: 4 }), 0, 0.85);
    s.add(m.taiko({ f: 44, time: 1.5, hard: 1.4 }), 0, 0.9);
    s.wide(() => env(m.choir({ notes: [98, 146.8, 155.6, 196], time: 2.2, vowel: 'a', breath: 0.1 }), burst(0.02, 2.2)), 0.02, 0.45);
    for (let i = 0; i < 9; i++) s.add(m.zap({ time: 0.13, from: range(6000, 9500), to: 600, rough: 85 }), 0.05 + i * 0.05, 0.3, range(-0.8, 0.8));
    s.reverb(2.2, 0.16, 0.7);
  }, { stereo: true, rate: 32000 }),
  'magia/raio_queda': one(1.3, (s) => {
    s.add(m.crack({ time: 0.022, low: 1500, dirt: 5 }), 0, 0.75);
    s.add(m.thunder({ time: 1.2, near: range(16, 30), height: 260, forks: 2 }), 0, 0.9);
    s.add(m.boom({ from: 170, to: 44, fall: 0.03, time: 0.45, dirt: 2.8 }), 0, 0.75);
    s.add(m.zap({ time: 0.12, from: 9000, to: 800, rough: 90 }), 0.012, 0.45);
  }, { n: 4, rate: 32000 }),

  // ---- plasma
  // Reator Aberto: uma turbina que destampa no peito do mago
  'magia/plasma_reator': one(1.1, (s) => {
    s.add(m.blast({ size: 0.8, time: 0.8, dirt: 3.6 }), 0, 0.75);
    s.add(m.jet({ time: 0.6, f: glide(130, 420, 0.5), scream: 1.6, shape: burst(0.01, 0.6) }), 0, 0.55);
    for (let i = 0; i < 6; i++) s.add(m.zap({ time: 0.1, from: range(5500, 9000), to: 800, rough: 95 }), 0.04 + i * 0.03, 0.34);
    s.add(m.buzz({ time: 0.5, rate: 132, shape: burst(0.01, 0.5) }), 0.03, 0.5);
  }, { n: 2 }),
  'magia/plasma_raio': one(2.3, (s) => {
    s.add(m.crack({ time: 0.03, low: 1000, dirt: 5 }), 0, 0.7);
    s.add(m.thunder({ time: 1.3, near: 24, height: 260, forks: 2 }), 0, 0.7);
    s.add(m.blast({ size: 1.05, time: 1.5, dirt: 3.8 }), 0, 0.8);
    s.add(m.jet({ time: 1.4, f: glide(260, 74, 1), scream: 1.3, shape: path([[0, 0], [0.04, 1], [1.4, 0]]) }), 0.03, 0.55);
    for (let i = 0; i < 4; i++) s.add(m.zap({ time: 0.12, from: range(5500, 8500), to: 700, rough: 90 }), 0.05 + i * 0.05, 0.36);
    s.add(m.fire({ time: 1.8, low: 200, high: 1600, grit: 3, shape: burst(0.06, 1.8) }), 0.05, 0.42);
  }, {}),
  // o anel abre (0) e descarrega na borda (0,40)
  'magia/plasma_fogo': one(2.3, (s) => {
    s.add(m.blast({ size: 0.95, time: 1.3, dirt: 3.4 }), 0, 0.75);
    s.add(m.taiko({ f: 61, time: 0.8 }), 0, 0.7);
    s.add(m.jet({ time: 0.42, f: glide(80, 330, 0.4, 1.3), scream: 1.3, shape: (t) => smooth(0, 0.05, t) * (t < 0.39 ? 0.5 + t : 0) }), 0, 0.7);
    s.add(m.fire({ time: 1.8, low: 210, high: 1500, grit: 2.8, shape: burst(0.03, 1.7) }), 0, 0.42);
    s.add(m.crack({ time: 0.03, low: 1300, dirt: 5 }), 0.4, 0.8);
    s.add(m.boom({ from: 200, to: 40, fall: 0.04, time: 0.8, dirt: 3 }), 0.4, 0.85);
    for (let i = 0; i < 9; i++) s.add(m.zap({ time: range(0.08, 0.2), from: range(6000, 9500), to: range(500, 1100), rough: 85 }), 0.4 + i * 0.018, 0.34);
    s.add(m.buzz({ time: 0.6, rate: 118, shape: hold(0.01, 0.25, 0.55) }), 0.41, 0.6);
    s.reverb(1.2, 0.1);
  }, {}),
  // dois segundos de feixe: turbina, arco e o demônio por baixo
  'magia/plasma': one(2.25, (s) => {
    const all = path([[0, 0], [0.05, 1], [1.95, 1], [2.12, 0]]);
    s.add(m.crack({ time: 0.04, low: 700, dirt: 5 }), 0, 0.7);
    s.add(m.boom({ from: 190, to: 38, fall: 0.06, time: 0.9, dirt: 3 }), 0, 0.9);
    s.wide(() => m.jet({ time: 2.15, f: glide(range(92, 95), 148, 2), scream: 1.7, grit: 3.4, shape: all }), 0, 0.62);
    s.wide(() => m.buzz({ time: 2.15, rate: 124, shape: all, bright: 1.1 }), 0, 0.5);
    s.add(env(osc(2.15, glide(46, 62, 2)), (t) => all(t) * (0.7 + 0.3 * Math.sin(t * 80))), 0, 0.75);
    s.wide(() => m.howl({ time: 2.15, f: glide(70, 104, 2), growl: 31, dirt: 4, open: 0.4, shape: all }), 0, 0.34);
    for (let i = 0; i < 12; i++) s.add(m.zap({ time: 0.09, from: range(5000, 9000), to: 900, rough: 110 }), i * 0.16, 0.25, range(-0.8, 0.8));
  }, { stereo: true, rate: 32000 }),
  'magia/plasma_fim': one(2.4, (s) => {
    s.add(m.blast({ size: 1.3, time: 1.9, dirt: 4 }), 0, 0.9);
    s.add(m.taiko({ f: 52, time: 1.1, hard: 1.3 }), 0, 0.8);
    s.add(m.howl({ time: 1.1, f: (t) => 100 - 45 * t }), 0.02, 0.35);
    s.add(m.fire({ time: 1.8, low: 200, high: 1300, grit: 3, shape: burst(0.04, 1.8) }), 0, 0.45);
    for (let i = 0; i < 6; i++) s.add(m.zap({ time: 0.14, from: range(5000, 9000), to: 600, rough: 85 }), i * 0.035, 0.36);
    s.reverb(1.8, 0.14, 0.8);
  }, {}),

  // ---- fogo verdadeiro: ruge como fogo, canta como gelo
  'magia/vapor_fogo': one(2.6, (s) => {
    s.add(m.blast({ size: 1.05, time: 1.5, dirt: 3 }), 0, 0.8);
    s.add(m.taiko({ f: 58, time: 0.9 }), 0, 0.65);
    s.add(m.jet({ time: 0.6, f: glide(96, 240, 0.35), scream: 1.2, shape: burst(0.02, 0.6) }), 0, 0.5);
    s.add(m.fire({ time: 2.1, low: 200, high: 1700, grit: 2.8, shape: burst(0.03, 2) }), 0, 0.5);
    // na borda (0,22 s) a labareda congela
    for (let i = 0; i < 9; i++) s.add(m.iceGrow({ f: 2300 - i * 150, time: 0.42 }), 0.2 + i * 0.022, 0.34);
    s.add(m.choir({ notes: [311.1, 466.2, 622.3], time: 1.8, vowel: 'u', breath: 0.12, shape: path([[0, 0], [0.12, 1], [1.8, 0]]) }), 0.2, 0.2);
    s.reverb(1.4, 0.12);
  }),
  // as estacas brotam (0), ardem e estouram em fila (1,70)
  'magia/vapor_gelo': one(3, (s) => {
    for (let i = 0; i < 6; i++) {
      s.add(m.iceGrow({ f: 1900 - i * 130, time: 0.34 }), i * 0.05, 0.55);
      s.add(m.boom({ from: 140, to: 62, fall: 0.016, time: 0.12 }), i * 0.05, 0.4);
      const at = 1.7 + i * 0.05;
      s.add(m.blast({ size: 0.5, time: 0.7, dirt: 3 }), at, 0.42);
      s.add(m.shatter({ time: 0.4, f: 2500 - i * 90, rate: 110, fall: 0.08 }), at, 0.34);
    }
    // enquanto espera, o fogo come o gelo por dentro
    s.add(m.fire({ time: 1.8, low: 220, high: 1500, grit: 2.4, flutter: 16, shape: path([[0, 0], [0.15, 0.5], [1.5, 0.75], [1.72, 0.1], [1.8, 0]]) }), 0, 0.6);
    s.add(m.crackle(1.6, (t) => 14 + 22 * t, 0.8), 0.1, 0.5);
    s.add(m.suction({ time: 0.2, from: 400, to: 3000 }), 1.48, 0.4);
  }, {}),
  // o aviso: o calor é puxado para o meio (0,55) e o chão já estala
  'magia/vapor': one(0.95, (s) => {
    const pull = path([[0, 0], [0.5, 1], [0.54, 0.2], [0.95, 0]]);
    s.add(m.suction({ time: 0.54, from: 160, to: 2600, tone: 0.6 }), 0, 0.8);
    s.wide(() => env(m.choir({ notes: [116.5, 155.6, 174.6], time: 0.95, vowel: 'o', breath: 0.15 }), pull), 0, 0.4);
    s.wide(() => m.fire({ time: 0.95, low: 150, high: 900, grit: 2.2, shape: pull }), 0, 0.5);
    for (let i = 0; i < 7; i++) s.add(m.iceChirp({ time: 0.07, from: 8500, to: 600 + 110 * i }), 0.06 + i * 0.065, 0.24, (i % 2 ? 1 : -1) * 0.5);
    s.add(m.taiko({ f: 46, time: 0.8, hard: 0.7 }), 0, 0.7);
  }, { stereo: true }),
  // a coluna sobe (0) e fica 2,2 s de pé: turbina, coro frio e gelo rangendo
  'magia/pira': one(2.5, (s) => {
    const all = path([[0, 0], [0.03, 1], [0.5, 0.8], [2, 0.75], [2.2, 0.15], [2.5, 0]]);
    s.add(m.blast({ size: 1.25, time: 1.7, dirt: 3.6 }), 0, 0.85);
    s.add(m.taiko({ f: 50, time: 1.1, hard: 1.3 }), 0, 0.8);
    s.wide(() => m.jet({ time: 2.4, f: glide(range(70, 74), 118, 2), scream: 1.2, shape: all }), 0, 0.5);
    s.wide(() => m.fire({ time: 2.5, low: 180, high: 1700, grit: 3, flutter: 15, shape: all }), 0, 0.5);
    s.wide(() => m.howl({ time: 2.2, f: glide(62, 82, 2), growl: 29, open: 0.5, shape: all }), 0.04, 0.26);
    s.wide(() => m.choir({ notes: [233.1, 349.2, 466.2], time: 2.4, vowel: 'u', breath: 0.08, shape: path([[0, 0], [0.4, 1], [2.1, 0.8], [2.4, 0]]) }), 0.05, 0.22);
    for (let i = 0; i < 12; i++) s.add(m.iceGrow({ f: range(1100, 2500), time: 0.4 }), 0.08 + i * 0.16, 0.24, range(-0.8, 0.8));
  }, { stereo: true }),
  // o gelo que prendia todo mundo estilhaça com o fogo dentro
  'magia/pira_quebra': one(2.4, (s) => {
    s.add(m.crack({ time: 0.04, low: 900, dirt: 5 }), 0, 0.8);
    s.add(m.blast({ size: 1.35, time: 1.9, dirt: 3.6 }), 0, 0.85);
    s.add(m.taiko({ f: 48, time: 1.2, hard: 1.4 }), 0, 0.8);
    s.add(m.shatter({ time: 1.7, f: 2000, rate: 260, fall: 0.3 }), 0, 0.75);
    s.add(m.glass({ f: 620, time: 1.8, n: 9 }), 0, 0.3);
    s.add(m.fire({ time: 1.7, low: 190, high: 1300, grit: 2.8, shape: burst(0.03, 1.7) }), 0, 0.4);
    s.reverb(1.9, 0.16, 1.1);
  }),
  // ---- tormenta
  // cinco cristais cercam (0 a 0,2) e a jaula liga (0,25) até 2,6
  'magia/tormenta_gelo': one(3.1, (s) => {
    for (let i = 0; i < 5; i++) {
      s.add(m.iceGrow({ f: 1500 + i * 170, time: 0.5 }), i * 0.05, 0.6);
      s.add(m.boom({ from: 150, to: 58, fall: 0.02, time: 0.16 }), i * 0.05, 0.5);
    }
    s.add(m.metal({ f: 420, time: 1.4, n: 9, hard: 1 }), 0.25, 0.5);
    s.add(m.crack({ time: 0.03, low: 1200, dirt: 5 }), 0.25, 0.7);
    s.add(m.boom({ from: 180, to: 44, fall: 0.04, time: 0.6 }), 0.25, 0.7);
    const on = path([[0, 0], [0.02, 1], [2.2, 0.9], [2.36, 0]]);
    s.add(m.buzz({ time: 2.4, rate: 100, shape: (t) => on(t) * (0.65 + 0.35 * Math.sin(t * 18)) }), 0.25, 0.7);
    s.add(env(osc(2.4, 100, 'saw'), (t) => on(t) * (0.6 + 0.4 * Math.sin(t * 18))), 0.25, 0.1);
    for (let i = 0; i < 9; i++) s.add(m.zap({ time: 0.1, from: range(5000, 9000), to: 900, rough: 100 }), 0.3 + i * 0.25, 0.3);
    s.add(m.whoosh({ time: 0.45, from: 400, top: 2600, to: 300, at: 0.2 }), 2.6, 0.6);
    s.add(m.shatter({ time: 0.45, f: 2200, rate: 90, fall: 0.1 }), 2.58, 0.4);
  }, {}),
  // o trovão (0) e o chão congelando em volta (0,1)
  'magia/tormenta_raio': one(2.6, (s) => {
    s.add(m.crack({ time: 0.03, low: 1200, dirt: 5 }), 0, 0.8);
    s.add(m.thunder({ time: 2, near: 24, height: 360 }), 0, 0.85);
    s.add(m.boom({ from: 180, to: 34, fall: 0.05, time: 1, dirt: 3 }), 0, 0.95);
    for (let i = 0; i < 14; i++) s.add(m.iceGrow({ f: range(1000, 2600), time: 0.45 }), 0.1 + 0.32 * (i / 13), 0.3);
    s.add(m.glass({ f: 740, time: 1.8, n: 7 }), 0.12, 0.28);
    s.add(m.shatter({ time: 0.6, f: 2600, rate: 70, fall: 0.14 }), 0.95, 0.2);
    s.reverb(1.6, 0.12, 1.5);
  }, {}),
  'magia/tormenta': one(1.4, (s) => {
    s.add(m.whoosh({ time: 1.1, from: 160, top: 1500, to: 300, q: 1, at: 0.45 }), 0, 1.2);
    s.add(m.boom({ from: 150, to: 34, fall: 0.07, time: 1, dirt: 2.6 }), 0, 0.9);
    s.add(m.taiko({ f: 54, time: 0.9 }), 0, 0.7);
    s.add(m.shatter({ time: 0.8, f: 2000, rate: 110, fall: 0.2 }), 0.02, 0.4);
    for (let i = 0; i < 4; i++) s.add(m.zap({ time: 0.12, from: range(5000, 8500), to: 800, rough: 90 }), 0.05 + i * 0.09, 0.35);
  }, {}),
  // o ciclone andando
  'magia/tormenta_giro': loop(2, (s) => {
    const turn = (t) => 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(Math.PI * 2 * t * 3.5));
    s.add(env(m.seamless(2, (d) => m.wind({ time: d, low: 420, high: 900, q: 3, speed: 2, whistle: 0.7 }), 0.5), turn), 0, 1.1);
    s.add(env(m.seamless(2, (d) => lp(noise(d, 'brown'), 190), 0.5), (t) => 0.6 + 0.4 * turn(t)), 0, 1);
    s.add(m.buzz({ time: 2, rate: 90, wrap: true }), 0, 0.34);
    s.add(m.rain(2, 26, () => m.glass({ f: range(1600, 5000), time: range(0.04, 0.16), n: 4 }), 1, true), 0, 0.22);
    for (let i = 0; i < 5; i++) s.add(m.zap({ time: 0.1, from: range(5000, 9000), to: 900, rough: 110 }), range(0, 2), 0.3);
  }),
  'magia/tormenta_fim': one(2.8, (s) => {
    s.add(m.blast({ size: 1.4, time: 2, dirt: 3.2, open: 9000 }), 0, 0.85);
    s.add(m.taiko({ f: 50, time: 1.2, hard: 1.3 }), 0, 0.8);
    s.add(m.shatter({ time: 1.8, f: 2100, rate: 230, fall: 0.3 }), 0, 0.6);
    for (let i = 0; i < 6; i++) s.add(m.zap({ time: 0.13, from: range(5500, 9500), to: 700, rough: 85 }), i * 0.04, 0.36);
    s.reverb(2, 0.16, 1.4);
  }, {}),
};

// ---------------------------------------------------------------- chão que continua ferindo

const zones = {
  'zona/fogo': loop(2.6, (s) => {
    s.add(m.fire({ time: 2.6, low: 190, high: 1100, grit: 2, flutter: 10, period: 2.6 }), 0, 0.6);
    s.add(m.crackle(2.6, 26, 1, true), 0, 1);
  }),
  'zona/plasma': loop(2.4, (s) => {
    s.add(m.fire({ time: 2.4, low: 170, high: 1300, grit: 2.6, flutter: 14, period: 2.4 }), 0, 0.5);
    s.add(m.buzz({ time: 2.4, rate: 118, wrap: true }), 0, 0.5);
    s.add(m.crackle(2.4, 14, 1, true), 0, 0.7);
  }),
  'zona/gelo': loop(2.8, (s) => {
    s.add(m.seamless(2.8, (d) => m.wind({ time: d, low: 700, high: 1500, q: 4, speed: 0.8, whistle: 0.5 })), 0, 0.5);
    s.add(m.rain(2.8, 13, () => m.glass({ f: range(2200, 6000), time: range(0.04, 0.2), n: 3 }), 1, true), 0, 0.5);
    for (let i = 0; i < 5; i++) s.add(m.iceChirp({ time: 0.05, from: 7000, to: range(600, 1200) }), range(0, 2.8), 0.3);
  }),
  'zona/raio': loop(1.4, (s) => {
    s.add(m.buzz({ time: 1.4, rate: 106, wrap: true }), 0, 0.9);
    for (let i = 0; i < 6; i++) s.add(m.zap({ time: 0.07, from: range(5000, 9000), to: 1200, rough: 130 }), range(0, 1.4), 0.4);
  }),
  'zona/vapor': loop(2.8, (s) => {
    s.add(m.fire({ time: 2.8, low: 190, high: 1200, grit: 2, flutter: 11, period: 2.8 }), 0, 0.42);
    s.add(m.crackle(2.8, 16, 1, true), 0, 0.7);
    s.add(m.rain(2.8, 8, () => m.glass({ f: range(2400, 5600), time: range(0.05, 0.18), n: 3 }), 1, true), 0, 0.4);
    for (let i = 0; i < 4; i++) s.add(m.iceChirp({ time: 0.06, from: 7600, to: range(600, 1200) }), range(0, 2.7), 0.26);
  }),
  'zona/tormenta': loop(2.4, (s) => {
    s.add(m.buzz({ time: 2.4, rate: 98, wrap: true }), 0, 0.6);
    s.add(m.rain(2.4, 14, () => m.glass({ f: range(2200, 5600), time: range(0.04, 0.18), n: 3 }), 1, true), 0, 0.42);
    s.add(m.seamless(2.4, (d) => m.wind({ time: d, low: 600, high: 1300, q: 4, speed: 1 })), 0, 0.4);
  }),
};

// ---------------------------------------------------------------- marcas e reações

const marks = {
  'efeito/pega_fogo': one(0.7, (s) => {
    s.add(m.whoosh({ time: 0.35, from: 200, top: 1100, to: 260, q: 0.8, at: 0.3 }), 0, 1);
    s.add(m.fire({ time: 0.65, low: 220, high: 1500, shape: burst(0.05, 0.65) }), 0, 0.7);
    s.add(m.crackle(0.5, 50), 0.04, 0.8);
  }, { n: 3 }),
  'efeito/congela': one(0.9, (s) => {
    for (let i = 0; i < 4; i++) s.add(m.iceGrow({ f: 1700 - i * 230, time: 0.5 }), i * 0.035, 0.6);
    s.add(m.boom({ from: 180, to: 70, fall: 0.02, time: 0.16 }), 0.09, 0.6);
    s.reverb(0.9, 0.16, 1.6);
  }, { n: 3, rate: 32000 }),
  'efeito/descongela': one(0.9, (s) => {
    s.add(m.shatter({ time: 0.8, f: 2000, rate: 190, fall: 0.13 }), 0, 0.8);
    s.add(m.boom({ from: 210, to: 74, fall: 0.018, time: 0.16 }), 0, 0.6);
  }, { n: 3, rate: 32000 }),
  'efeito/choque': one(0.2, (s) => {
    s.add(m.zap({ time: range(0.04, 0.09), from: range(4500, 8000), to: range(1200, 2200), rough: 170 }), 0, 0.8);
    s.add(m.zap({ time: 0.04, from: 6000, to: 2000, rough: 200 }), range(0.05, 0.1), 0.4);
  }, { n: 4 }),
  // queimadura e gelo no mesmo alvo: acende uma chama que congela
  'efeito/fogo_verdadeiro': one(1.5, (s) => {
    s.add(m.whoosh({ time: 0.4, from: 200, top: 1500, to: 300, q: 0.8, at: 0.2 }), 0, 0.7);
    s.add(m.blast({ size: 0.7, time: 0.9, dirt: 3 }), 0, 0.7);
    s.add(m.fire({ time: 1.2, low: 220, high: 1900, grit: 2.8, shape: burst(0.03, 1.2) }), 0, 0.5);
    for (let i = 0; i < 5; i++) s.add(m.iceGrow({ f: 2100 - i * 230, time: 0.5 }), 0.07 + i * 0.03, 0.42);
    s.add(m.choir({ notes: [466.2, 622.3], time: 1.2, vowel: 'u', breath: 0.1, shape: path([[0, 0], [0.12, 1], [1.2, 0]]) }), 0.06, 0.2);
  }, { n: 2, rate: 32000 }),
  // Supernova: um vazio curto e a estrela estoura
  'efeito/supernova': one(1.7, (s) => {
    s.add(m.blast({ size: 1.05, time: 1.3, dirt: 3.8 }), 0, 0.85);
    s.add(m.taiko({ f: 60, time: 0.8, hard: 1.2 }), 0, 0.6);
    s.add(m.jet({ time: 0.9, f: glide(310, 82, 0.8), scream: 1.5, shape: burst(0.006, 0.9) }), 0, 0.5);
    s.add(env(fm(1.2, glide(1240, 620, 1), 2.4, (t) => 2.6 * Math.exp(-t / 0.2)), perc(0.003, 1.2)), 0, 0.16);
    s.add(m.crackle(1.2, (t) => 70 * Math.exp(-t / 0.4)), 0.08, 0.6);
    s.reverb(1.1, 0.12);
  }, { n: 2 }),
  // Freada de Gelo: a lâmina freia de lado, o gelo salta para todos os lados e logo se parte
  'efeito/freada': one(1.4, (s) => {
    s.add(env(bp(noise(0.34), glide(6200, 1700, 0.28), 1.5), burst(0.006, 0.34)), 0, 0.85);
    s.add(m.crack({ time: 0.03, low: 1100, dirt: 4 }), 0.02, 0.6);
    s.add(m.blast({ size: 0.65, time: 0.7, dirt: 2.4 }), 0.02, 0.6);
    for (let i = 0; i < 7; i++) s.add(m.iceGrow({ f: 2200 - i * 190, time: 0.4 }), 0.02 + i * 0.022, 0.42);
    s.add(m.shatter({ time: 0.8, f: 2100, rate: 150, fall: 0.14 }), 0.54, 0.45);
    s.reverb(1, 0.14, 1.5);
  }, { n: 2, rate: 32000 }),
  // Gelo Explosivo: o gelo parte e a chama que estava presa sai de uma vez
  'efeito/gelo_explosivo': one(1.5, (s) => {
    s.add(m.shatter({ time: 0.6, f: 2500, rate: 210, fall: 0.1 }), 0, 0.7);
    s.add(m.blast({ size: 0.95, time: 1.2, dirt: 3.6 }), 0.04, 0.85);
    s.add(m.fire({ time: 1.2, low: 210, high: 1800, grit: 2.8, shape: burst(0.03, 1.2) }), 0.05, 0.5);
    s.add(m.choir({ notes: [466.2, 622.3], time: 0.9, vowel: 'a', breath: 0.1, shape: burst(0.03, 0.9) }), 0.05, 0.18);
    s.reverb(1, 0.12);
  }, { n: 2, rate: 32000 }),
  // Céu Partido: trovão curto que congela no ar
  'efeito/ceu_partido': one(1.3, (s) => {
    s.add(m.crack({ time: 0.025, low: 1400, dirt: 5 }), 0, 0.75);
    s.add(m.thunder({ time: 1, near: range(18, 28), height: 260, forks: 2 }), 0, 0.7);
    s.add(m.metal({ f: 1150, time: 0.8, n: 7, hard: 0.8 }), 0.01, 0.25);
    for (let i = 0; i < 5; i++) s.add(m.iceGrow({ f: 2400 - i * 260, time: 0.4 }), 0.03 + i * 0.025, 0.4);
    s.reverb(0.9, 0.14, 1.4);
  }, { n: 2, rate: 32000 }),
  'efeito/sobrecarga': one(1.5, (s) => {
    s.add(m.blast({ size: 0.95, time: 1.2, dirt: 4 }), 0, 0.85);
    s.add(m.howl({ time: 0.7, f: (t) => 120 - 70 * t, shape: burst(0.02, 0.7) }), 0, 0.3);
    for (let i = 0; i < 5; i++) s.add(m.zap({ time: 0.12, from: range(5500, 9000), to: 600, rough: 85 }), i * 0.03, 0.42);
    s.add(m.clapper({ f: 1050 }), 0, 0.25);
  }, { n: 2, rate: 32000 }),
  'efeito/superconducao': one(1.3, (s) => {
    s.add(m.crack({ time: 0.02, low: 1600, dirt: 5 }), 0, 0.7);
    s.add(m.boom({ from: 200, to: 52, fall: 0.03, time: 0.4 }), 0, 0.7);
    for (let i = 0; i < 6; i++) s.add(m.zap({ time: range(0.07, 0.16), from: range(6500, 9800), to: range(900, 1700), rough: 100 }), i * 0.032, 0.42);
    s.add(m.metal({ f: 980, time: 1, n: 8, hard: 0.8 }), 0, 0.32);
    s.add(m.glass({ f: 1500, time: 0.9, n: 6 }), 0.01, 0.3);
  }, { n: 2, rate: 32000 }),
};

// ---------------------------------------------------------------- troca de elemento
// Puxa o ar por 0,13 s; o desenho estoura em 0,14 s.

const HIT = 0.14;
const change = (dur, build, extra = {}) => one(dur, (s) => {
  s.add(m.suction({ time: 0.13, from: 400, to: 4200 }), 0, 0.6);
  s.add(m.taiko({ f: 56, time: 1, hard: 1.3 }), HIT, 0.85);
  s.add(m.clapper({ f: 1150, time: 0.2 }), HIT, 0.3);
  build(s);
  s.reverb(1.8, 0.18, 1, 0.02);
}, { stereo: true, ...extra });

const changes = {
  'transforma/mana': change(2.2, (s) => {
    for (const [i, f] of [392, 587.3, 784, 1174.7].entries()) s.add(m.bell({ f, time: 1.6, soft: 1 }), HIT + i * 0.05, 0.2, (i - 1.5) * 0.4);
    s.wide(() => m.whoosh({ time: 0.9, from: 400, top: 2600, to: 300, at: 0.2 }), HIT, 0.5);
  }),
  'transforma/raio': change(2.3, (s) => {
    s.add(m.thunder({ time: 1.8, near: 22, height: 320 }), 0.02, 0.75);
    s.wide(() => m.buzz({ time: 1, rate: 112, shape: burst(0.01, 1) }), HIT, 0.4);
    for (let i = 0; i < 7; i++) s.add(m.zap({ time: 0.12, from: range(6000, 9500), to: 800, rough: 90 }), HIT + i * 0.05, 0.36, range(-0.8, 0.8));
  }, {}),
  'transforma/fogo': change(2.6, (s) => {
    s.add(m.blast({ size: 1.1, time: 1.6, dirt: 3.6 }), HIT, 0.7);
    s.wide(() => m.jet({ time: 1.7, f: glide(76, 190, 0.8), scream: 1.2, shape: path([[0, 0], [0.05, 1], [0.7, 0.8], [1.7, 0]]) }), HIT, 0.5);
    s.wide(() => m.howl({ time: 1.5, f: (t) => 78 + 26 * Math.sin(t * 2.4) }), HIT, 0.36);
    s.wide(() => m.fire({ time: 2.2, low: 200, high: 1500, grit: 3, shape: burst(0.05, 2.2) }), HIT, 0.5);
  }, {}),
  'transforma/gelo': change(2.6, (s) => {
    for (let i = 0; i < 12; i++) s.add(m.iceGrow({ f: 2300 - i * 110, time: 0.5 }), 0.03 + i * 0.03, 0.36, (i % 2 ? 1 : -1) * i / 13);
    s.wide(() => m.choir({ notes: [622.3, 932.3, 1244.5], time: 2, vowel: 'u', breath: 0.06, shape: path([[0, 0], [0.3, 1], [2, 0]]) }), HIT, 0.24);
    s.add(m.glass({ f: 830, time: 2, n: 8 }), HIT, 0.3);
  }, {}),
  'transforma/plasma': change(2.6, (s) => {
    s.add(m.blast({ size: 1.1, time: 1.5, dirt: 4 }), HIT, 0.7);
    s.wide(() => m.jet({ time: 1.6, f: glide(300, 88, 1.2), scream: 1.7, shape: path([[0, 0], [0.03, 1], [1.6, 0]]) }), HIT, 0.55);
    s.wide(() => m.buzz({ time: 1.3, rate: 128, shape: burst(0.01, 1.3) }), HIT, 0.5);
    for (let i = 0; i < 6; i++) s.add(m.zap({ time: 0.13, from: range(5000, 9000), to: 600, rough: 85 }), HIT + i * 0.06, 0.36, range(-0.8, 0.8));
  }, {}),
  'transforma/vapor': change(2.8, (s) => {
    s.add(m.blast({ size: 1.05, time: 1.4, dirt: 3.4 }), HIT, 0.65);
    s.wide(() => m.jet({ time: 1.8, f: glide(72, 150, 0.9), scream: 1, shape: path([[0, 0], [0.04, 1], [0.7, 0.7], [1.8, 0]]) }), HIT, 0.42);
    s.wide(() => m.fire({ time: 2.2, low: 200, high: 1600, grit: 2.8, shape: burst(0.05, 2.2) }), HIT, 0.42);
    // o coro entra e o fogo vira cristal
    s.wide(() => m.choir({ notes: [233.1, 349.2, 466.2, 698.5], time: 2.2, vowel: 'u', breath: 0.08, shape: path([[0, 0], [0.35, 1], [1.2, 0.8], [2.2, 0]]) }), HIT + 0.1, 0.3);
    for (let i = 0; i < 9; i++) s.add(m.iceGrow({ f: 2400 - i * 140, time: 0.5 }), HIT + 0.3 + i * 0.05, 0.3, (i % 2 ? 1 : -1) * i / 10);
  }),
  'transforma/tormenta': change(2.8, (s) => {
    s.add(m.thunder({ time: 1.6, near: 26, height: 300, forks: 2 }), HIT, 0.55);
    s.wide(() => m.wind({ time: 2.4, low: 300, high: 1200, q: 4, speed: 3, whistle: 0.8, shape: path([[0, 0], [0.12, 1], [0.8, 0.8], [2.4, 0]]) }), HIT, 0.9);
    for (let i = 0; i < 9; i++) s.add(m.iceGrow({ f: range(1300, 2600), time: 0.4 }), HIT + i * 0.04, 0.3, range(-0.9, 0.9));
    s.add(m.metal({ f: 640, time: 1.6, n: 9 }), HIT, 0.24);
  }, {}),
};

export default { ...attacks, ...hits, ...skills, ...zones, ...marks, ...changes };
export { burst, loop, one };
