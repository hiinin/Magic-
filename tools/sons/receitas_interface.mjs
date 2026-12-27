// Menus e avisos: madeira de teatro, sino e cristal, tudo curto. O nó de cada
// elemento liga com um pedacinho do som daquele elemento.

import { env, fm, glide, hp, noise, path, perc, range } from './dsp.mjs';
import * as m from './materiais.mjs';
import { burst, one } from './receitas_magias.mjs';

const menu = {
  'ui/abre': one(0.8, (s) => {
    s.add(m.whoosh({ time: 0.36, from: 220, top: 1300, to: 420, at: 0.4 }), 0, 0.8);
    s.add(m.taiko({ f: 78, time: 0.5, hard: 0.7 }), 0.02, 0.8);
    s.add(m.bell({ f: 587.3, time: 0.6, soft: 1 }), 0.05, 0.16);
  }),
  'ui/fecha': one(0.6, (s) => {
    s.add(m.whoosh({ time: 0.3, from: 1100, top: 1200, to: 200, at: 0.1 }), 0, 0.8);
    s.add(m.taiko({ f: 62, time: 0.4, hard: 0.6 }), 0.06, 0.8);
  }),
  'ui/passa': one(0.09, (s) => {
    s.add(m.wood({ f: range(880, 940), time: 0.035, hard: 0.5 }), 0, 0.8);
    s.add(env(hp(noise(0.03), 5000), perc(0.0005, 0.02)), 0, 0.1);
  }, { n: 2 }),
  'ui/clica': one(0.3, (s) => {
    s.add(m.clapper({ f: 1350, time: 0.1 }), 0, 0.7);
    s.add(m.boom({ from: 170, to: 85, fall: 0.012, time: 0.1 }), 0, 0.7);
  }, { n: 2 }),
  // duas batidas surdas: não pode
  'ui/negado': one(0.4, (s) => {
    for (const at of [0, 0.095]) {
      s.add(m.taiko({ f: 92, time: 0.16, hard: 0.4 }), at, 0.8);
      s.add(m.buzz({ time: 0.06, rate: 88, shape: burst(0.003, 0.06), bright: 0.5 }), at, 0.2);
    }
  }),
  'ui/tecla': one(0.5, (s) => {
    s.add(m.clapper({ f: 1500, time: 0.12 }), 0, 0.5);
    s.add(m.bell({ f: 988, time: 0.45, soft: 0.8 }), 0.04, 0.35);
  }),
  // a recarga acabou: a moldura sobe e trava
  'ui/pronta': one(0.6, (s) => {
    s.add(m.whoosh({ time: 0.2, from: 500, top: 1700, to: 1200, at: 0.8 }), 0, 0.4);
    s.add(m.clapper({ f: 1650, time: 0.1 }), 0.16, 0.3);
    s.add(m.bell({ f: 740, time: 0.5, soft: 0.8 }), 0.16, 0.4);
  }),
  'ui/suprema_pronta': one(1.3, (s) => {
    s.add(m.whoosh({ time: 0.3, from: 300, top: 1800, to: 900, at: 0.8 }), 0, 0.6);
    s.add(m.taiko({ f: 66, time: 0.7 }), 0.18, 0.8);
    s.add(m.bell({ f: 440, time: 1, soft: 0.6 }), 0.18, 0.45);
    s.add(m.bell({ f: 659.3, time: 0.9, soft: 0.8 }), 0.26, 0.3);
    s.reverb(1, 0.15);
  }),
  // a mana voltou inteira: a água sobe no vidro e transborda num sino
  'ui/mana_cheia': one(1.3, (s) => {
    s.add(m.whoosh({ time: 0.3, from: 260, top: 2600, to: 1500, q: 2.2, at: 0.85 }), 0, 0.5);
    for (let i = 0; i < 5; i++) s.add(m.glass({ f: 880 * [1, 1.19, 1.5, 1.78, 2][i], time: 0.35, n: 4, bright: 0.5 }), i * 0.034, 0.15 + i * 0.03);
    s.add(m.boom({ from: 120, to: 62, fall: 0.03, time: 0.24 }), 0.17, 0.45);
    s.add(m.bell({ f: 880, time: 1, soft: 0.9 }), 0.17, 0.42);
    s.add(m.bell({ f: 1318.5, time: 0.9, soft: 1 }), 0.24, 0.26);
    s.reverb(1.2, 0.2, 1.3);
  }),
  // faltou mana: um copo vazio batido duas vezes
  'ui/sem_mana': one(0.5, (s) => {
    for (const at of [0, 0.11]) {
      s.add(m.glass({ f: at ? 430 : 520, time: 0.16, n: 3, bright: 0.25 }), at, 0.5);
      s.add(m.taiko({ f: 84, time: 0.14, hard: 0.3 }), at, 0.6);
    }
  }),
  'ui/desliga': one(0.5, (s) => {
    s.add(env(fm(0.35, glide(620, 210, 0.3), 1.5, 1.2), perc(0.004, 0.32)), 0, 0.5);
    s.add(m.whoosh({ time: 0.3, from: 1200, top: 1300, to: 250, at: 0.1 }), 0, 0.5);
  }),
  // uma estrela do céu acende: cristal batido e um brilho que fica no ar
  'ui/estrela': one(1.3, (s, k) => {
    const f = [659.3, 698.5, 622.3][k];
    s.add(m.bell({ f, time: 1.1, soft: 1 }), 0, 0.4);
    s.add(m.bell({ f: f * 1.4983, time: 1, soft: 1 }), 0.05, 0.22);
    s.add(m.glass({ f: f * 4, time: 0.7, n: 4, bright: 0.6 }), 0.01, 0.16);
    s.add(m.whoosh({ time: 0.34, from: 900, top: 3600, to: 2400, q: 1.4, at: 0.3 }), 0, 0.28);
    s.add(m.taiko({ f: 82, time: 0.25, hard: 0.4 }), 0, 0.3);
    s.reverb(1.5, 0.24, 1.3);
  }, { n: 3 }),
  // um nó da árvore básica
  'ui/liga': one(0.7, (s) => {
    s.add(m.clapper({ f: 1200, time: 0.12 }), 0, 0.45);
    s.add(m.bell({ f: 523.3, time: 0.6, soft: 0.6 }), 0.01, 0.45);
    s.add(m.bell({ f: 784, time: 0.6, soft: 0.8 }), 0.07, 0.35);
  }),
};

/** Nó de elemento: claquete, sino e o tempero de cada um. */
const node = (f, build) => one(0.95, (s) => {
  s.add(m.clapper({ f: 1150, time: 0.14 }), 0, 0.45);
  s.add(m.taiko({ f: 72, time: 0.4 }), 0, 0.6);
  s.add(m.bell({ f, time: 0.8, soft: 0.7 }), 0.01, 0.26);
  build(s);
  s.reverb(0.8, 0.12);
});

const nodes = {
  'ui/no_mana': node(587.3, (s) => {
    s.add(m.whoosh({ time: 0.4, from: 500, top: 2200, to: 500, at: 0.3 }), 0, 0.6);
  }),
  'ui/no_raio': node(880, (s) => {
    for (let i = 0; i < 3; i++) s.add(m.zap({ time: 0.09, from: range(6000, 9000), to: 1000, rough: 110 }), i * 0.05, 0.6);
  }),
  'ui/no_fogo': node(440, (s) => {
    s.add(m.jet({ time: 0.6, f: glide(110, 200, 0.4), scream: 1, shape: burst(0.02, 0.6) }), 0, 0.7);
    s.add(m.crackle(0.6, 45), 0.05, 0.6);
  }),
  'ui/no_gelo': node(1046.5, (s) => {
    for (let i = 0; i < 4; i++) s.add(m.iceGrow({ f: 2200 - i * 220, time: 0.35 }), i * 0.035, 0.45);
  }),
  'ui/no_plasma': node(466.2, (s) => {
    s.add(m.jet({ time: 0.55, f: glide(280, 110, 0.5), scream: 1.6, shape: burst(0.01, 0.55) }), 0, 0.6);
    s.add(m.buzz({ time: 0.5, rate: 128, shape: burst(0.01, 0.5) }), 0, 0.5);
  }),
  'ui/no_vapor': node(698.5, (s) => {
    s.add(m.fire({ time: 0.7, low: 230, high: 1700, grit: 2.6, shape: burst(0.03, 0.7) }), 0, 0.6);
    for (let i = 0; i < 4; i++) s.add(m.iceGrow({ f: 2100 - i * 220, time: 0.36 }), 0.08 + i * 0.035, 0.4);
  }),
  'ui/no_tormenta': node(932.3, (s) => {
    s.add(m.wind({ time: 0.8, low: 500, high: 1400, q: 4, speed: 5, whistle: 0.9, shape: burst(0.05, 0.8) }), 0, 1);
    s.add(m.iceGrow({ f: 1800, time: 0.4 }), 0.02, 0.4);
    s.add(m.zap({ time: 0.08, from: 8000, to: 1300, rough: 120 }), 0.05, 0.4);
  }),
};

export default { ...menu, ...nodes };
