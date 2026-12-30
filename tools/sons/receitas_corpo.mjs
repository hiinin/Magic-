// O corpo do mago: passos, o som de ficar parado, dash e os gestos das magias.
// São sete magos, cada um com o seu jeito de andar (entities/player/mage_gaits.gd).

import { bp, env, fit, fm, glide, hold, hp, lp, noise, osc, path, perc, range, ring, smooth } from './dsp.mjs';
import * as m from './materiais.mjs';
import { burst, loop, one } from './receitas_magias.mjs';

// ---------------------------------------------------------------- passos

const steps = {
  // o velho manca: a bengala bate, o pé ruim arrasta
  'passos/velho_bengala': one(0.35, (s) => {
    s.add(m.wood({ f: range(300, 350), time: 0.12, hard: 1 }), 0, 0.9);
    s.add(m.step({ weight: 0.3, scuff: 0.1 }), 0.004, 0.35);
    s.reverb(0.5, 0.12);
  }, { n: 4 }),
  'passos/velho_arrasto': one(0.42, (s) => {
    s.add(m.step({ weight: 0.45, scuff: 0.3, tone: 0.85 }), 0, 0.7);
    s.add(env(bp(noise(0.34, 'pink'), glide(1500, 850, 0.3), 0.9), hold(0.05, 0.22, 0.34)), 0.03, 1.1);
    s.add(m.cloth({ time: 0.3, f: 1100 }), 0.02, 0.35);
  }, { n: 4 }),
  // o tempestuoso corre leve, com estática na sola
  'passos/raio': one(0.25, (s) => {
    s.add(m.step({ weight: 0.15, scuff: 0.35, tone: 1.35 }), 0, 0.8);
    s.add(m.zap({ time: range(0.025, 0.05), from: range(5500, 8500), to: 2200, rough: 220 }), 0.004, 0.2);
  }, { n: 5 }),
  // o piromante pisa como quem quebra o chão
  'passos/fogo': one(0.6, (s) => {
    s.add(m.step({ weight: 1, scuff: 0.5, tone: 0.7 }), 0, 1);
    s.add(m.boom({ from: 105, to: 44, fall: 0.025, time: 0.26, dirt: 1.6 }), 0, 0.75);
    s.add(m.whoosh({ time: 0.3, from: 180, top: 800, to: 240, q: 0.8, at: 0.25 }), 0.01, 0.4);
    s.add(m.crackle(0.35, (t) => 80 * Math.exp(-t / 0.1)), 0.02, 0.6);
  }, { n: 4 }),
  // a criomante não pisa: a lâmina corre no gelo sem parar, trocando de pé devagar.
  // É contínuo: o jogo aumenta e abaixa com a velocidade dela
  'passos/gelo': loop(3.4, (s) => {
    const turn = (t) => Math.sin(Math.PI * 2 * t * (2 / 3.4));
    s.add(env(m.seamless(3.4, (d) => bp(noise(d), (t) => 3500 + 900 * turn(t), 1.6)), (t) => 0.6 + 0.4 * turn(t)), 0, 0.75);
    s.add(env(m.seamless(3.4, (d) => bp(noise(d, 'pink'), 880, 1.1)), (t) => 0.75 - 0.25 * turn(t)), 0, 0.6);
    s.add(m.rain(3.4, 18, () => m.glass({ f: range(3000, 6000), time: 0.06, n: 3 }), 1, true), 0, 0.2);
    for (const at of [0.1, 1.8]) s.add(m.iceChirp({ time: 0.06, from: 6500, to: range(900, 1300) }), at, 0.12);
  }),
  // o do plasma anda aos trancos e arrasta os cristais no chão
  'passos/plasma': one(0.5, (s) => {
    s.add(m.step({ weight: 0.6, scuff: 0.5, tone: 0.9 }), 0, 0.75);
    s.add(m.creak({ time: 0.3, rate: () => range(90, 150), body: [1500, 2700, 4100], loud: 0.6 }), 0.03, 0.5);
    s.add(m.buzz({ time: 0.12, rate: 140, shape: burst(0.004, 0.12) }), 0.01, 0.3);
  }, { n: 4 }),
  // o do Fogo Verdadeiro vai em procissão: o cajado bate junto com o pé, e cada pisada
  // acende uma brasa roxa que estala como vidro
  'passos/vapor': one(0.55, (s) => {
    s.add(m.step({ weight: 0.4, scuff: 0.2, tone: 0.8 }), 0, 0.75);
    s.add(m.wood({ f: range(260, 300), time: 0.1, hard: 0.6 }), 0.012, 0.35);
    s.add(m.fire({ time: 0.4, low: 240, high: 1500, shape: burst(0.03, 0.4) }), 0.01, 0.24);
    s.add(m.crackle(0.35, 26), 0.05, 0.4);
    s.add(m.glass({ f: range(2600, 3800), time: 0.22, n: 3 }), 0.03, 0.09);
  }, { n: 4 }),
  // o da tormenta voa: cada "passo" é uma lufada
  'passos/tormenta': one(0.8, (s) => {
    s.add(m.whoosh({ time: 0.75, from: 260, top: range(700, 1000), to: 240, q: 1.6, at: 0.4 }), 0, 1);
    s.add(m.rain(0.5, 10, () => m.glass({ f: range(3000, 5600), time: 0.08, n: 3 })), 0.1, 0.14);
  }, { n: 4 }),
};

// ---------------------------------------------------------------- parado (stand-by)

const idle = {
  // cristal do cajado zumbindo baixinho e a respiração do velho
  'parado/velho': loop(5, (s) => {
    const slow = (t) => 0.6 + 0.4 * Math.sin(Math.PI * 2 * t * 0.4);
    s.add(env(osc(5, fit(294, 5)), slow), 0, 0.04);
    s.add(env(osc(5, fit(441.4, 5)), (t) => 1.1 - slow(t)), 0, 0.025);
    for (const at of [0.2, 2.7]) {
      s.add(env(bp(noise(1), 1500, 1), hold(0.4, 0.5, 1)), at, 0.12);
      s.add(env(bp(noise(1.2), 850, 1), hold(0.25, 0.9, 1.2)), at + 1.05, 0.16);
    }
    s.add(m.cloth({ time: 0.4, f: 1200 }), 3.9, 0.12);
  }, { rate: 22050 }),
  // não sossega: estática e faíscas soltas
  'parado/raio': loop(4, (s) => {
    s.add(m.buzz({ time: 4, rate: 60, wrap: true, bright: 0.8 }), 0, 0.3);
    s.add(env(osc(4, fit(120, 4), 'saw'), 0.05), 0, 1);
    for (let i = 0; i < 9; i++) s.add(m.zap({ time: range(0.03, 0.09), from: range(4500, 9000), to: 1500, rough: 150 }), range(0, 4), range(0.15, 0.5));
    // na ponta dos pés, como na animação
    for (let i = 0; i < 9; i++) s.add(m.step({ weight: 0.05, scuff: 0.3, tone: 1.3 }), i * (4 / 9) + 0.02, 0.09);
  }),
  // a cabeça dele é uma fogueira, com a turbina em marcha lenta
  'parado/fogo': loop(4, (s) => {
    s.add(m.fire({ time: 4, low: 150, high: 900, grit: 1.8, flutter: 8, period: 4 }), 0, 0.6);
    s.add(env(ring(osc(4, fit(58, 4), 'saw'), (x) => lp(x, 260)), (t) => 0.7 + 0.3 * Math.sin(Math.PI * 2 * t * 0.5)), 0, 0.14);
    s.add(m.crackle(4, 15, 1, true), 0, 0.8);
  }),
  // frio parado: um cristal que canta e o ar gelado
  'parado/gelo': loop(6, (s) => {
    for (const [i, f] of [1046.5, 1568, 2349].entries()) {
      const slow = 1 / 6 * (i + 1);
      s.add(env(osc(6, fit(f, 6)), (t) => (0.5 + 0.5 * Math.sin(Math.PI * 2 * t * slow + i * 2)) ** 2), 0, 0.05 / (1 + i * 0.4));
    }
    s.add(m.seamless(6, (d) => m.wind({ time: d, low: 500, high: 1100, q: 4, speed: 0.6, whistle: 0.5 })), 0, 0.32);
    s.add(m.rain(6, 3.5, () => m.glass({ f: range(2400, 5200), time: range(0.1, 0.4), n: 4 }), 1, true), 0, 0.16);
  }),
  // o reator no peito: bate como um coração torto
  'parado/plasma': loop(3.6, (s) => {
    for (const [at, g] of [[0, 1], [0.24, 0.6], [1.2, 1], [1.44, 0.6], [2.4, 1], [2.58, 0.7]]) {
      s.add(m.boom({ from: 78, to: 42, fall: 0.03, time: 0.26, dirt: 1.8 }), at, 0.42 * g);
      s.add(m.buzz({ time: 0.22, rate: 125, shape: burst(0.01, 0.22) }), at, 0.24 * g);
    }
    s.add(m.fire({ time: 3.6, low: 130, high: 900, grit: 2.2, flutter: 13, period: 3.6 }), 0, 0.26);
    s.add(env(osc(3.6, fit(87.5, 3.6), 'saw'), 0.05), 0, 1);
  }, { rate: 22050 }),
  // a chama da cabeça queima baixo, com um coro frio longe
  'parado/vapor': loop(4.4, (s) => {
    s.add(m.fire({ time: 4.4, low: 150, high: 1100, grit: 2, flutter: 9, period: 4.4 }), 0, 0.34);
    s.add(m.crackle(4.4, 7, 1, true), 0, 0.5);
    s.add(m.choir({ notes: [116.5, 174.6].map((f) => fit(f, 4.4)), time: 4.4, vowel: 'u', breath: 0.12, period: 4.4 }), 0, 0.16);
    for (let i = 0; i < 5; i++) s.add(m.iceChirp({ time: 0.07, from: 7200, to: range(500, 1000) }), range(0, 4.3), 0.2);
  }, { rate: 22050 }),
  // em cima do ciclone
  'parado/tormenta': loop(4, (s) => {
    const turn = (t) => 0.6 + 0.4 * Math.sin(Math.PI * 2 * t * 2.5);
    s.add(env(m.seamless(4, (d) => m.wind({ time: d, low: 300, high: 650, q: 3, speed: 1.3, whistle: 0.5 })), turn), 0, 0.9);
    s.add(m.rain(4, 5, () => m.glass({ f: range(2600, 5200), time: range(0.06, 0.2), n: 3 }), 1, true), 0, 0.14);
    for (let i = 0; i < 4; i++) s.add(m.zap({ time: 0.05, from: 7000, to: 1800, rough: 170 }), range(0, 4), 0.2);
  }),
};

// ---------------------------------------------------------------- dash
// Dura 0,18 s. O começo é um estouro de foguete; a cauda é do elemento.

const dash = (tail, extra = {}) => one(0.95, (s, k) => {
  s.add(m.crack({ time: 0.014, low: 700, dirt: 4 }), 0, 0.5);
  s.add(m.boom({ from: 190, to: 48, fall: 0.03, time: 0.34, dirt: 2.8 }), 0, 0.85);
  s.add(m.whoosh({ time: 0.42, from: 500, top: 2900 + 300 * k, to: 240, q: 0.9, at: 0.16 }), 0, 1.1);
  s.add(m.cloth({ time: 0.3, f: 1700, shape: hold(0.03, 0.22, 0.3) }), 0, 0.5);
  tail(s, k);
}, { n: 2, ...extra });

const rocket = (from, to, scream, time = 0.42) => m.jet({ time, f: glide(from, to, time), scream, shape: burst(0.008, time) });

const dashes = {
  'dash/velho': dash((s) => {
    s.add(rocket(230, 110, 0.6, 0.32), 0, 0.42);
    s.add(env(fm(0.4, glide(1500, 600, 0.3), 2.01, 1.4), perc(0.004, 0.35)), 0, 0.14);
  }),
  'dash/raio': dash((s) => {
    for (let i = 0; i < 4; i++) s.add(m.zap({ time: range(0.06, 0.14), from: range(6500, 9800), to: range(700, 1300), rough: 100 }), i * 0.045, 0.55);
    s.add(m.buzz({ time: 0.6, rate: 110, shape: burst(0.01, 0.6) }), 0.02, 0.35);
  }, {}),
  'dash/fogo': dash((s) => {
    s.add(rocket(150, 330, 1.7, 0.5), 0, 0.85);
    s.add(m.fire({ time: 0.9, low: 230, high: 1900, grit: 3, shape: burst(0.02, 0.9) }), 0, 0.6);
    s.add(m.crackle(0.7, (t) => 60 * Math.exp(-t / 0.3)), 0.12, 0.6);
  }),
  'dash/gelo': dash((s) => {
    s.add(env(bp(noise(0.5), glide(6500, 2600, 0.45), 1.6), burst(0.01, 0.5)), 0, 0.8);
    for (let i = 0; i < 6; i++) s.add(m.iceGrow({ f: 2400 - i * 160, time: 0.3 }), 0.02 + i * 0.03, 0.32);
  }, {}),
  'dash/plasma': dash((s) => {
    s.add(rocket(320, 95, 1.7, 0.5), 0, 0.8);
    s.add(m.buzz({ time: 0.7, rate: 132, shape: burst(0.01, 0.7) }), 0, 0.5);
    s.add(m.zap({ time: 0.16, from: 6500, to: 500, rough: 70 }), 0.02, 0.5);
  }),
  'dash/vapor': dash((s) => {
    s.add(rocket(180, 300, 1.3, 0.45), 0, 0.6);
    s.add(m.fire({ time: 0.8, low: 230, high: 1900, grit: 2.8, shape: burst(0.02, 0.8) }), 0, 0.5);
    for (let i = 0; i < 6; i++) s.add(m.iceGrow({ f: 2300 - i * 170, time: 0.32 }), 0.08 + i * 0.045, 0.32);
  }),
  'dash/tormenta': dash((s) => {
    s.add(m.wind({ time: 0.85, low: 500, high: 1500, q: 3, speed: 6, whistle: 0.9, shape: burst(0.02, 0.85) }), 0, 1.2);
    s.add(m.zap({ time: 0.1, from: 8000, to: 1200, rough: 120 }), 0.01, 0.45);
    for (let i = 0; i < 4; i++) s.add(m.iceGrow({ f: range(1500, 2600), time: 0.3 }), 0.03 + i * 0.045, 0.3);
  }, {}),
  // o dash voltou: o ar assenta em volta dele e o cristal responde
  'dash/pronto': one(0.8, (s) => {
    s.add(m.whoosh({ time: 0.3, from: 900, top: 2600, to: 1800, at: 0.8 }), 0, 0.35);
    s.add(m.bell({ f: 880, time: 0.6, soft: 1 }), 0.05, 0.4);
    s.add(m.bell({ f: 1318.5, time: 0.6, soft: 1 }), 0.11, 0.35);
    s.reverb(0.8, 0.14);
  }),
};

// ---------------------------------------------------------------- gestos

const gestures = {
  // o corpo se arma: o ar vem para o mago (0,12 s; suprema 0,22 s)
  'corpo/succao': one(0.13, (s) => {
    s.add(m.suction({ time: 0.12, from: 350, to: 3000 }), 0, 1);
  }, { n: 2 }),
  'corpo/succao_suprema': one(0.24, (s) => {
    s.wide(() => m.suction({ time: 0.22, from: 180, to: 4200, tone: 1 }), 0, 1);
    s.add(env(osc(0.23, glide(34, 90, 0.22)), (t) => smooth(0, 0.2, t) * (t < 0.219 ? 1 : 0)), 0, 0.8);
  }, { stereo: true }),
  // crava o cajado no chão
  'corpo/crava': one(0.8, (s) => {
    s.add(m.wood({ f: range(150, 175), time: 0.18, hard: 1.2 }), 0, 0.8);
    s.add(m.taiko({ f: 68, time: 0.55 }), 0, 0.8);
    s.add(m.grind({ time: 0.28, f: 320, shape: burst(0.004, 0.28) }), 0.01, 0.4);
    s.add(m.rain(0.5, 34, () => m.pop({ low: 700, high: 3000 }), (t) => 1 - t / 0.5), 0.05, 0.6);
  }, { n: 3 }),
  // empurra a magia para a frente
  'corpo/empurra': one(0.6, (s) => {
    s.add(m.whoosh({ time: 0.4, from: 260, top: 1700, to: 200, q: 0.8, at: 0.2 }), 0, 1);
    s.add(m.cloth({ time: 0.35, f: 1500, shape: hold(0.03, 0.28, 0.35) }), 0, 0.6);
    s.add(m.boom({ from: 130, to: 50, fall: 0.03, time: 0.3 }), 0, 0.7);
  }, { n: 2 }),
  // ergue os braços e chama
  'corpo/ergue': one(0.75, (s) => {
    s.add(m.whoosh({ time: 0.55, from: 240, top: 2000, to: 900, q: 0.9, at: 0.5 }), 0, 0.9);
    s.add(m.cloth({ time: 0.4, f: 1300, shape: hold(0.05, 0.3, 0.4) }), 0, 0.6);
    s.add(m.taiko({ f: 74, time: 0.45, hard: 0.7 }), 0, 0.5);
    s.add(env(hp(noise(0.5), 5000), hold(0.3, 0.2, 0.5)), 0.05, 0.05);
  }, { n: 2 }),
};

export default { ...steps, ...idle, ...dashes, ...gestures };
