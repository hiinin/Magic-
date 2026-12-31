// O lobby: o som de fundo de cada sala, os detalhes soltos nela, portas e NPCs.
// Os fundos se repetem sem emenda (16 s); os detalhes saem ao acaso, em lugares
// diferentes, para o ouvido não perceber a repetição.

import { bp, env, fit, glide, hold, hp, lp, noise, osc, path, perc, range } from './dsp.mjs';
import * as m from './materiais.mjs';
import { burst, loop, one } from './receitas_magias.mjs';

const LONG = 16;
const TAU = Math.PI * 2;
/** Onda lenta que fecha certinho na volta: `n` ciclos em toda a duração. */
const tide = (n, low = 0.4, turn = 0) => (t) => low + (1 - low) * (0.5 + 0.5 * Math.sin((TAU * n * t) / LONG + turn));
const room = (build, extra = {}) => loop(LONG, build, { stereo: true, rate: 22050, ...extra });
/** Vento dos dois lados, emendado. */
const drift = (s, options, g) => s.wide(() => m.seamless(LONG, (d) => m.wind({ time: d, ...options }), 2), 0, g);
const rumble = (s, edge, g) => s.wide(() => m.seamless(LONG, (d) => lp(noise(d, 'brown'), edge), 2), 0, g);

// ---------------------------------------------------------------- fundo de cada lugar

const places = {
  // salão de pedra: vazio, grande, com vento lá em cima
  'ambiente/salao': room((s) => {
    rumble(s, 110, 0.8);
    drift(s, { low: 150, high: 380, q: 2.5, speed: 0.35, whistle: 0.25 }, 0.7);
    for (const [i, f] of [55, 82.4, 110.2].entries()) s.add(env(osc(LONG, fit(f, LONG)), tide(1 + i, 0.3, i * 2)), 0, 0.09 / (1 + i * 0.4), (i - 1) * 0.5);
    for (let i = 0; i < 4; i++) s.add(m.drip({ f: range(700, 1200) }), range(0, LONG), 0.1, range(-0.9, 0.9));
    s.reverb(3.6, 0.35, 0.7, 0.03);
  }),
  // onde os magos nascem: claridade azul, ar limpo, um acorde que respira
  'ambiente/nascente': room((s) => {
    for (const [i, f] of [196, 293.7, 440, 587.3, 880].entries()) {
      s.add(env(osc(LONG, fit(f, LONG)), tide(1 + (i % 3), 0.15, i * 1.7)), 0, 0.075 / (1 + i * 0.45), (i % 2 ? 1 : -1) * 0.5);
      s.add(env(osc(LONG, fit(f * 1.004, LONG)), tide(2 + (i % 2), 0.15, i)), 0, 0.06 / (1 + i * 0.45), (i % 2 ? -1 : 1) * 0.5);
    }
    drift(s, { low: 500, high: 1200, q: 2, speed: 0.4, whistle: 0.4 }, 0.26);
    for (let i = 0; i < 9; i++) s.add(m.bell({ f: [880, 1174.7, 1318.5, 1760, 2349][i % 5], time: 1.8, soft: 1 }), i * (LONG / 9) + range(0, 1), range(0.02, 0.05), range(-0.9, 0.9));
    s.reverb(4, 0.45, 1, 0.03);
  }),
  // forja: a lava ferve, a fornalha ronca, os foles respiram
  'ambiente/forja': room((s) => {
    rumble(s, 85, 1.5);
    s.wide(() => m.fire({ time: LONG, low: 130, high: 620, grit: 2, flutter: 7, period: LONG }), 0, 0.6);
    // bolhas grossas de lava
    for (const pan of [-0.6, 0.6]) s.add(m.rain(LONG, 3.4, () => m.bubble({ f: range(48, 150), time: range(0.12, 0.34), rise: 1.1 }), 1, true), 0, 0.6, pan);
    // foles: um sopro a cada quatro segundos
    for (let i = 0; i < 4; i++) {
      s.add(env(bp(noise(2.6, 'pink'), glide(260, 700, 1.4), 1), hold(1.1, 1.3, 2.6)), i * 4 + 0.4, 1, 0.2);
      s.add(m.creak({ time: 0.7, rate: () => 22, body: [240, 480, 820] }), i * 4 + 0.3, 0.12, 0.3);
    }
    s.wide(() => m.crackle(LONG, 9, 1, true), 0, 0.5);
    s.reverb(1.8, 0.2, 0.6);
  }),
  // portão: a passagem zumbe do outro lado da pedra
  'ambiente/portao': room((s) => {
    for (const [i, f] of [41.2, 61.8, 82.6, 123.8].entries()) s.add(env(osc(LONG, fit(f, LONG), i < 2 ? 'saw' : 'sin'), tide(2 + i, 0.35, i)), 0, 0.07, (i - 1.5) * 0.4);
    s.each((x) => lp(x, 420));
    s.wide(() => m.choir({ notes: [123.5, 185], time: LONG, vowel: 'u', breath: 0.15, period: LONG }), 0, 0.16);
    s.wide(() => m.fire({ time: LONG, low: 120, high: 700, grit: 1.4, flutter: 6, period: LONG }), 0, 0.24);
    drift(s, { low: 240, high: 560, q: 5, speed: 0.5, whistle: 0.5 }, 0.42);
    s.reverb(3, 0.3, 0.8, 0.02);
  }),
  // capela da deusa: sol de fim de tarde, coro longe
  'ambiente/capela': room((s) => {
    const chord = (notes, n, turn, g, vowel) => s.wide(() => env(m.choir({ notes, time: LONG, vowel, breath: 0.08, period: LONG }), tide(n, 0.05, turn)), 0, g);
    chord([146.8, 220, 293.7], 1, 0, 0.3, 'o');
    chord([370, 440, 587.3], 1, Math.PI, 0.2, 'a');
    for (let i = 0; i < 8; i++) s.add(m.bell({ f: [587.3, 740, 880, 1174.7][i % 4], time: 2.4, soft: 1 }), i * 2 + range(0, 0.8), 0.04, range(-0.8, 0.8));
    drift(s, { low: 900, high: 2000, q: 1.5, speed: 0.5, whistle: 0.2 }, 0.16);
    s.reverb(5, 0.55, 1, 0.04);
  }),
  // sala de tralhas: madeira velha, pó, uma caixinha de música quase sem corda
  'ambiente/tralhas': room((s) => {
    rumble(s, 140, 0.4);
    drift(s, { low: 220, high: 420, q: 2, speed: 0.3, whistle: 0.1 }, 0.4);
    for (let i = 0; i < 4; i++) s.add(m.creak({ time: range(0.5, 1.1), rate: (t) => 14 + 20 * t, body: [260, 520, 910, 1500] }), i * 4 + range(0, 2.5), 0.2, range(-0.8, 0.8));
    const tune = [659.3, 784, 740, 659.3, 493.9, 587.3, 554.4, 493.9];
    let at = 1;
    for (const f of tune) {
      s.add(m.glass({ f: f * range(0.992, 1.008), time: 1.1, n: 3 }), at, 0.075, 0.55);
      at += range(0.6, 0.85) + (at > 4 ? 0.12 : 0);  // a corda acabando
    }
    s.wide(() => m.rain(LONG, 1.1, () => m.metal({ f: range(1800, 4200), time: 0.12, n: 4, hard: 0.4 }), 1, true), 0, 0.045);
    s.reverb(0.9, 0.22, 0.7);
  }),
  // corredor: um cano de vento
  'ambiente/corredor': room((s) => {
    rumble(s, 95, 0.9);
    drift(s, { low: 170, high: 420, q: 7, speed: 0.55, whistle: 0.8 }, 1.1);
    drift(s, { low: 620, high: 900, q: 14, speed: 0.4, whistle: 0.4 }, 0.34);
    for (let i = 0; i < 7; i++) s.add(m.drip({ f: range(600, 1300) }), range(0, LONG), 0.16, range(-0.9, 0.9));
    s.reverb(2.8, 0.4, 0.8, 0.02);
  }),
  // treino: cidade fantasma. Vento seco, tábua batendo longe, placa que range
  'ambiente/treino': room((s) => {
    rumble(s, 120, 0.35);
    drift(s, { low: 280, high: 760, q: 4, speed: 0.45, whistle: 0.7 }, 0.8);
    s.wide(() => env(m.seamless(LONG, (d) => bp(noise(d, 'pink'), 2600, 0.6), 2), tide(2, 0.05, 1)), 0, 0.16);  // areia correndo
    for (let i = 0; i < 3; i++) s.add(m.creak({ time: range(0.6, 1), rate: (t) => 16 + 14 * t, body: [520, 1040, 1700] }), i * 5.2 + range(0.5, 3), 0.1, range(-0.8, 0.8));
    for (const at of [3.1, 3.42, 11.7]) s.add(m.wood({ f: range(150, 190), time: 0.12, hard: 0.6 }), at, 0.14, -0.6);
    s.reverb(0.9, 0.16, 0.6);
  }),
  // calabouço da Morte: escuro, grave desafinado, gente que não está lá
  'ambiente/calabouco': room((s) => {
    for (const [i, f] of [36.7, 38.9, 55, 73.4, 77.8].entries()) s.add(env(osc(LONG, fit(f, LONG), i < 2 ? 'saw' : 'sin'), tide(1 + (i % 4), 0.25, i * 1.3)), 0, 0.13, (i - 2) * 0.35);
    s.each((x) => lp(x, 300));
    rumble(s, 70, 1.1);
    s.wide(() => env(m.choir({ notes: [73.4, 110, 116.5], time: LONG, vowel: 'u', breath: 0.3, period: LONG }), tide(1, 0.1, 1)), 0, 0.7);
    for (let i = 0; i < 5; i++) s.add(m.whisper({ time: range(1.4, 2.4), rate: 5, high: range(0.85, 1.15) }), i * 3.2 + range(0, 1), 0.6, range(-0.95, 0.95));
    s.add(m.chain({ time: 1.6, rate: 9, f: 1300 }), 6.5, 0.08, -0.7);
    for (let i = 0; i < 4; i++) s.add(m.drip({ f: range(480, 800) }), range(0, LONG), 0.14, range(-0.9, 0.9));
    s.reverb(4.4, 0.42, 0.55, 0.03);
  }),
};

// ---------------------------------------------------------------- coisas que soam no lugar delas

const things = {
  'mundo/braseiro': loop(3.2, (s) => {
    s.add(m.fire({ time: 3.2, low: 160, high: 850, grit: 1.6, flutter: 8, period: 3.2 }), 0, 0.5);
    s.add(m.crackle(3.2, 17, 1, true), 0, 1);
  }),
  // a chama verde e a roxa não estalam: sussurram
  'mundo/chama_fria': loop(4, (s) => {
    s.add(m.fire({ time: 4, low: 120, high: 1200, grit: 1.2, flutter: 6, air: 0.8, period: 4 }), 0, 0.34);
    s.add(env(m.choir({ notes: [277.2, 415.3], time: 4, vowel: 'u', breath: 0.6, period: 4 }), (t) => 0.6 + 0.4 * Math.sin(TAU * t * 0.5)), 0, 0.2);
  }, { rate: 22050 }),
  'mundo/lava': loop(4, (s) => {
    s.add(m.fire({ time: 4, low: 240, high: 500, grit: 2, flutter: 9, period: 4 }), 0, 0.7);
    s.add(m.seamless(4, (d) => lp(noise(d, 'brown'), 150), 0.8), 0, 1.2);
    s.add(m.rain(4, 7, () => m.bubble({ f: range(60, 210), time: range(0.08, 0.25), rise: 1 }), 1, true), 0, 0.8);
    s.add(m.crackle(4, 10, 1, true), 0, 0.5);
  }, { rate: 22050 }),
  // fonte do salão: seis quedas na bacia, bolhas e um sino d'água bem no fundo
  'mundo/fonte': loop(6, (s) => {
    s.add(m.seamless(6, (d) => bp(noise(d, 'pink'), 1500, 0.5), 0.8), 0, 0.55);
    s.add(m.seamless(6, (d) => lp(noise(d, 'brown'), 320), 0.8), 0, 0.5);
    s.add(m.rain(6, 26, () => m.bubble({ f: range(380, 1300), time: range(0.03, 0.09), rise: 1.3 }), 1, true), 0, 0.55);
    s.add(m.rain(6, 7, () => m.bubble({ f: range(170, 380), time: range(0.08, 0.18), rise: 0.9 }), 1, true), 0, 0.5);
    for (const [i, f] of [440, 659.3, 987.8].entries()) s.add(env(osc(6, fit(f, 6)), (t) => 0.5 + 0.5 * Math.sin((TAU * (i + 1) * t) / 6 + i * 2)), 0, 0.022);
  }, { rate: 22050 }),
  // o outro lado do portão, quando ele abre
  'mundo/portal': loop(4, (s) => {
    const turn = (t) => 0.55 + 0.45 * Math.sin(TAU * t * 0.75);
    for (const [i, f] of [55, 82.5, 110.25, 165].entries()) s.add(env(osc(4, fit(f, 4), 'saw'), i % 2 ? turn : (t) => 1.1 - turn(t)), 0, 0.1);
    s.each((x) => lp(x, 900));
    s.add(m.choir({ notes: [220, 330, 466.2], time: 4, vowel: 'o', breath: 0.2, period: 4 }), 0, 0.3);
    s.add(env(m.seamless(4, (d) => m.wind({ time: d, low: 400, high: 1100, q: 4, speed: 1.2, whistle: 0.7 })), turn), 0, 0.9);
  }),

  // porta do calabouço: ferrolho, dobradiça gemendo e as duas folhas batendo (0,6 s)
  'mundo/porta_abre': one(1.7, (s) => {
    s.add(m.metal({ f: 520, time: 0.35, n: 7, hard: 1 }), 0, 0.5);
    s.add(m.wood({ f: 95, time: 0.3 }), 0.02, 0.7);
    s.add(m.creak({ time: 0.62, rate: (t) => 26 + 95 * t, body: [210, 430, 860, 1500], loud: 1 }), 0.05, 0.62);
    s.add(m.creak({ time: 0.55, rate: (t) => 38 + 60 * t, body: [310, 640, 1200], loud: 1 }), 0.09, 0.4);
    s.add(m.grind({ time: 0.6, f: 150, shape: hold(0.12, 0.2, 0.6) }), 0.02, 0.32);
    s.add(m.wood({ f: 78, time: 0.4, hard: 1.2 }), 0.6, 0.9);
    s.add(m.boom({ from: 90, to: 40, fall: 0.03, time: 0.4 }), 0.6, 0.7);
    s.add(m.chain({ time: 0.6, rate: 22, f: 1500 }), 0.62, 0.22);
    s.reverb(1.7, 0.24, 0.7);
  }),
  'mundo/porta_fecha': one(1.9, (s) => {
    s.add(m.creak({ time: 0.6, rate: (t) => 85 - 80 * t, body: [210, 430, 860, 1500], loud: 1 }), 0, 0.6);
    s.add(m.grind({ time: 0.55, f: 150, shape: hold(0.1, 0.15, 0.55) }), 0, 0.32);
    s.add(m.wood({ f: 70, time: 0.5, hard: 1.4 }), 0.57, 1);
    s.add(m.boom({ from: 105, to: 36, fall: 0.04, time: 0.7 }), 0.57, 1);
    s.add(m.metal({ f: 430, time: 0.6, n: 8 }), 0.6, 0.5);
    s.add(m.metal({ f: 690, time: 0.3, n: 6 }), 0.78, 0.3);
    s.reverb(2.2, 0.28, 0.7);
  }),
  // portinha de saloon: empurrão, mola, e o vai e vem que vai morrendo
  'mundo/saloon': one(2.6, (s) => {
    s.add(m.wood({ f: range(210, 250), time: 0.12, hard: 0.7 }), 0, 0.7);
    s.add(m.creak({ time: 0.28, rate: (t) => 60 + 130 * t, body: [480, 960, 1750], loud: 1 }), 0.01, 0.6);
    for (let i = 0; i < 4; i++) {
      const at = 0.42 + i * 0.5, g = 0.5 * 0.6 ** i;
      s.add(m.creak({ time: 0.3, rate: (t) => (i % 2 ? 95 - 150 * t : 40 + 170 * t), body: [i % 2 ? 430 : 520, 910, 1650], loud: 1 }), at, g, i % 2 ? 0.2 : -0.2);
      s.add(m.wood({ f: range(170, 200), time: 0.09, hard: 0.4 }), at + 0.27, g * 0.7);
    }
    s.reverb(0.8, 0.14, 0.7);
  }, { n: 3 }),
  // portão da partida: 1,33 s de pedra e ferro, e a luz do outro lado entrando
  'mundo/portao_abre': one(4, (s) => {
    s.add(m.metal({ f: 300, time: 1.2, n: 9 }), 0, 0.5);
    s.add(m.taiko({ f: 48, time: 1.2, hard: 1.2 }), 0, 0.9);
    s.wide(() => m.grind({ time: 1.36, f: 130, shape: path([[0, 0], [0.12, 0.5], [0.9, 1], [1.33, 0.8], [1.36, 0]]) }), 0, 0.85);
    for (const pan of [-0.5, 0.5]) s.add(m.creak({ time: 1.2, rate: (t) => 12 + 46 * t, body: [150, 320, 610, 1100] }), 0.08, 0.6, pan);
    s.wide(() => m.choir({ notes: [110, 164.8, 220, 330], time: 3.6, vowel: 'a', breath: 0.2, shape: path([[0, 0], [1.2, 1], [1.9, 0.8], [3.6, 0]]) }), 0.2, 0.4);
    s.wide(() => m.whoosh({ time: 1.6, from: 120, top: 1300, to: 200, q: 0.8, at: 0.75 }), 0.1, 0.8);
    s.add(m.boom({ from: 100, to: 28, fall: 0.08, time: 1.5, dirt: 2.4 }), 1.33, 1);
    s.add(m.taiko({ f: 44, time: 1.4, hard: 1.3 }), 1.33, 0.9);
    s.reverb(3.2, 0.26, 0.8, 0.02);
  }, { stereo: true }),
  'mundo/portao_fecha': one(3, (s) => {
    s.wide(() => m.grind({ time: 1.33, f: 120, shape: path([[0, 0], [0.2, 0.8], [1.2, 1], [1.33, 0]]) }), 0, 0.8);
    s.add(m.creak({ time: 1.2, rate: (t) => 54 - 30 * t, body: [150, 320, 610, 1100] }), 0.05, 0.5);
    s.add(m.boom({ from: 110, to: 30, fall: 0.06, time: 1.2, dirt: 2.2 }), 1.32, 1);
    s.add(m.metal({ f: 260, time: 1.2, n: 9 }), 1.33, 0.55);
    s.reverb(2.6, 0.26, 0.7, 0.02);
  }, { stereo: true }),
  'mundo/cristal_abre': one(1.8, (s) => {
    for (let i = 0; i < 6; i++) s.add(m.iceGrow({ f: 1500 - i * 90, time: 0.4 }), i * 0.04, 0.32);
    for (const [i, f] of [440, 659.3, 880, 1318.5].entries()) s.add(m.bell({ f, time: 1.4, soft: 1 }), 0.08 + i * 0.07, 0.24);
    s.add(m.whoosh({ time: 0.6, from: 300, top: 1600, to: 500, at: 0.4 }), 0, 0.6);
    s.reverb(1.8, 0.25);
  }),
};

// ---------------------------------------------------------------- detalhes soltos

const details = {
  'detalhe/gota': one(1.6, (s) => {
    s.add(m.drip({ f: range(650, 1250) }), 0, 1);
    s.reverb(2, 0.5, 1);
  }, { n: 4 }),
  'detalhe/pedrinha': one(1.4, (s) => {
    let at = 0, gap = range(0.09, 0.16);
    for (let i = 0; i < 6; i++) {
      s.add(m.pop({ low: 900, high: 2600 }), at, 1);
      s.add(m.wood({ f: range(700, 1200), time: 0.04, hard: 0.6 }), at, 0.5 * 0.7 ** i);
      at += gap;
      gap *= 0.74;
    }
    s.reverb(1.8, 0.35);
  }, { n: 3 }),
  'detalhe/vento': one(3.4, (s) => {
    s.add(m.wind({ time: 3.2, low: 260, high: range(600, 900), q: 6, speed: 1.1, whistle: 0.8, shape: hold(1.2, 1.7, 3.2) }), 0, 1);
    s.reverb(2.2, 0.35);
  }, { n: 2, rate: 22050 }),
  'detalhe/corrente': one(1.8, (s) => {
    s.add(m.chain({ time: range(0.9, 1.4), rate: 17, f: range(1100, 1700) }), 0, 0.9);
    s.reverb(1.9, 0.3, 0.8);
  }, { n: 3 }),
  'detalhe/bolha': one(0.9, (s) => {
    s.add(m.bubble({ f: range(60, 105), time: 0.36, rise: 1.3 }), 0, 1);
    s.add(m.boom({ from: 120, to: 52, fall: 0.02, time: 0.14 }), 0.3, 0.6);
    s.add(m.crackle(0.4, 40), 0.3, 0.6);
    s.add(m.steam({ time: 0.35, f: 2600, shape: burst(0.01, 0.35) }), 0.31, 0.2);
  }, { n: 3 }),
  'detalhe/escape': one(1.6, (s) => {
    s.add(m.steam({ time: 1.3, f: range(2600, 3600), whistle: 0.2, shape: path([[0, 0], [0.05, 1], [0.8, 0.6], [1.3, 0]]) }), 0, 0.7);
    s.add(m.metal({ f: 380, time: 0.4, n: 6 }), 0, 0.3);
    s.reverb(1.4, 0.2);
  }, { n: 2 }),
  'detalhe/sino_azul': one(3, (s, k) => {
    for (const [i, f] of [[880, 1318.5, 1760], [1174.7, 1568, 2349], [987.8, 1480, 1975.5]][k].entries()) s.add(m.bell({ f, time: 2.2, soft: 1 }), i * range(0.09, 0.2), 0.4 / (1 + i * 0.4));
    s.reverb(3, 0.45);
  }, { n: 3 }),
  'detalhe/sino_ouro': one(3.4, (s, k) => {
    s.add(m.bell({ f: [587.3, 740, 440][k], time: 2.8, soft: 0.8 }), 0, 0.6);
    s.add(m.bell({ f: [880, 1108.7, 659.3][k], time: 2.2, soft: 1 }), 0.24, 0.3);
    s.reverb(3.6, 0.45);
  }, { n: 3 }),
  'detalhe/folhas': one(1.9, (s) => {
    s.add(m.rain(1.7, 95, () => env(hp(noise(0.02), range(2500, 6000)), perc(0.001, 0.018)), hold(0.7, 0.9, 1.7)), 0, 0.7);
    s.add(m.wind({ time: 1.8, low: 700, high: 1600, q: 1.2, speed: 1.4, whistle: 0, shape: hold(0.7, 1, 1.8) }), 0, 0.4);
  }, { n: 3 }),
  'detalhe/madeira': one(1.6, (s) => {
    const start = range(12, 24);
    s.add(m.creak({ time: range(0.6, 1.2), rate: (t) => start + range(18, 20) * t, body: [230, 470, 880, 1450] }), 0, 1);
    s.reverb(0.8, 0.2);
  }, { n: 4 }),
  // a placa do treino no vento, e uma tábua solta batendo
  'detalhe/placa': one(1.7, (s) => {
    const start = range(24, 40);
    s.add(m.creak({ time: 0.55, rate: (t) => start + 60 * t, body: [620, 1240, 2100], loud: 1 }), 0, 0.8);
    s.add(m.creak({ time: 0.6, rate: (t) => start + 34 - 50 * t, body: [560, 1130, 1950], loud: 1 }), 0.75, 0.6);
    s.reverb(0.8, 0.16);
  }, { n: 3 }),
  'detalhe/tabua': one(1.3, (s, k) => {
    for (let i = 0, at = 0; i < 2 + k; i++) {
      s.add(m.wood({ f: range(140, 200), time: 0.14, hard: 0.9 }), at, 0.9 * 0.7 ** i);
      at += range(0.14, 0.3);
    }
    s.reverb(0.8, 0.18);
  }, { n: 3 }),
  // alguma coisa escorrega de um monte
  'detalhe/tralha': one(1.5, (s, k) => {
    for (let i = 0; i < 4 + k; i++) {
      const at = 0.05 + i * range(0.07, 0.15);
      if ((i + k) % 2) s.add(m.metal({ f: range(700, 2600), time: range(0.12, 0.4), n: 6, hard: 0.8 }), at, range(0.25, 0.6));
      else s.add(m.wood({ f: range(160, 420), time: 0.12 }), at, range(0.4, 0.8));
    }
    s.reverb(0.8, 0.2);
  }, { n: 4 }),
  'detalhe/moedas': one(1, (s) => {
    for (let i = 0; i < 7; i++) s.add(m.metal({ f: range(3000, 5200), time: range(0.1, 0.35), n: 4, hard: 0.7 }), i * range(0.04, 0.09), range(0.2, 0.5));
    s.reverb(0.6, 0.15);
  }, { n: 2 }),
  'detalhe/sussurro': one(3.2, (s) => {
    s.add(m.whisper({ time: range(1.5, 2.6), rate: range(4, 6), high: range(0.8, 1.2) }), 0, 1);
    s.reverb(3, 0.5, 0.8);
  }, { n: 4 }),
  'detalhe/lamento': one(4.2, (s) => {
    const f = range(150, 230);
    s.add(m.voice({ time: 2.6, f: (t) => f * (1 + 0.12 * Math.sin(t * 1.9) - 0.1 * t), mouth: [[0, 'u'], [1.1, 'o'], [2.6, 'u']], rough: 0.25, breath: 1, growl: 19, shape: hold(0.9, 1.4, 2.6) }), 0, 0.8);
    s.each((x) => lp(x, 1500));
    s.reverb(3.6, 0.7, 0.6, 0.04);
  }, { n: 3, rate: 22050 }),
  'detalhe/ossos': one(1.2, (s) => {
    for (let i = 0; i < 7; i++) s.add(m.wood({ f: range(620, 1300), time: 0.06, hard: 0.9 }), i * range(0.04, 0.1), range(0.3, 0.8));
    s.reverb(1.8, 0.3);
  }, { n: 3 }),
  'detalhe/runa': one(2.6, (s) => {
    const f = range(150, 210);
    s.add(m.choir({ notes: [f, f * 1.498], time: 2, vowel: 'u', breath: 0.3, shape: hold(0.8, 1.1, 2) }), 0, 0.7);
    s.add(m.whoosh({ time: 1.4, from: 200, top: 900, to: 200, at: 0.5 }), 0.1, 0.5);
    s.reverb(2.6, 0.4);
  }, { n: 3, rate: 22050 }),
};

// ---------------------------------------------------------------- NPCs

const people = {
  // o martelo do titã: a bigorna canta, o chão sente
  'npc/martelo': one(2.4, (s) => {
    s.add(m.metal({ f: range(640, 690), time: 1.7, n: 10, hard: 1.3 }), 0, 0.85);
    s.add(m.metal({ f: range(1650, 1800), time: 0.8, n: 6, hard: 1 }), 0, 0.35);
    s.add(m.boom({ from: 150, to: 46, fall: 0.025, time: 0.4, dirt: 2.4 }), 0, 0.95);
    s.add(m.crack({ time: 0.01, low: 1400 }), 0, 0.5);
    s.add(m.rain(0.6, (t) => 90 * Math.exp(-t / 0.18), () => m.pop({ low: 2500, high: 7000 })), 0.01, 0.6);  // as fagulhas
    s.add(m.metal({ f: 660, time: 0.4, n: 7, hard: 0.6 }), 0.21, 0.16);  // o repique
    s.reverb(1.9, 0.18, 0.9);
  }, { n: 4 }),
  // nota o mago: solta o ar pelo elmo
  'npc/ferreiro': one(1.9, (s, k) => {
    s.add(m.voice({ time: 0.9, f: glide(70 + 6 * k, 46, 0.9), mouth: [[0, 'u'], [0.25, 'o'], [0.9, 'u']], rough: 0.7, breath: 1, growl: 23, shape: path([[0, 0], [0.08, 1], [0.4, 0.7], [0.9, 0]]) }), 0, 0.9);
    s.add(m.steam({ time: 0.9, f: 1700, shape: hold(0.2, 0.6, 0.9) }), 0.25, 0.22);
    s.add(m.chain({ time: 0.8, rate: 15, f: 1000 }), 0.1, 0.22);
    s.reverb(1.6, 0.25, 0.6);
  }, { n: 2 }),
  // o casaco abre num golpe de capa; as mercadorias balançam
  'npc/casaco_abre': one(1.6, (s) => {
    s.add(m.cloth({ time: 0.5, f: 1000, rough: 30, shape: path([[0, 0], [0.12, 1], [0.5, 0]]) }), 0, 1);
    s.add(m.whoosh({ time: 0.45, from: 150, top: 800, to: 200, q: 0.8, at: 0.3 }), 0, 0.9);
    for (let i = 0; i < 11; i++) s.add(i % 3 ? m.metal({ f: range(1500, 4600), time: range(0.1, 0.4), n: 5, hard: 0.6 }) : m.glass({ f: range(1300, 2600), time: 0.25, n: 4 }), 0.16 + i * range(0.03, 0.06), range(0.12, 0.3));
    // o riso baixo dele
    for (const [i, f] of [96, 90, 82].entries()) s.add(m.voice({ time: 0.17, f: glide(f * 1.12, f * 0.86, 0.17), mouth: [[0, 'e'], [0.17, 'a']], rough: 0.6, breath: 0.9, shape: hold(0.03, 0.11, 0.17) }), 0.62 + i * 0.19, 0.4 - i * 0.06);
    s.reverb(0.9, 0.16, 0.8);
  }),
  'npc/casaco_fecha': one(0.7, (s) => {
    s.add(m.cloth({ time: 0.42, f: 850, rough: 26, shape: path([[0, 0], [0.2, 1], [0.42, 0]]) }), 0, 1);
    s.add(m.boom({ from: 110, to: 55, fall: 0.02, time: 0.14 }), 0.26, 0.4);
    for (let i = 0; i < 4; i++) s.add(m.metal({ f: range(1500, 4000), time: 0.12, n: 4, hard: 0.5 }), 0.24 + i * 0.05, 0.16);
  }),
  // a deusa percebe o mago: o coro abre e os frutos tilintam
  'npc/deusa': one(4.4, (s) => {
    s.wide(() => m.choir({ notes: [293.7, 440, 587.3, 740], time: 3.6, vowel: 'a', breath: 0.12, shape: path([[0, 0], [0.9, 1], [1.7, 0.7], [3.6, 0]]) }), 0, 0.6);
    for (const [i, f] of [1174.7, 1480, 1760, 2349].entries()) s.add(m.bell({ f, time: 1.8, soft: 1 }), 0.3 + i * 0.13, 0.14, (i - 1.5) * 0.5);
    s.reverb(4, 0.4, 1, 0.03);
  }, { stereo: true }),
  // a Morte percebe o mago: puxa o ar e diz alguma coisa que não dá para entender
  'npc/morte': one(3.6, (s) => {
    s.add(env(bp(noise(1), glide(500, 1500, 0.9), 2), hold(0.75, 0.15, 1)), 0, 0.6);
    s.add(m.whisper({ time: 1.7, rate: 6, high: 0.72 }), 0.95, 1.1);
    s.add(m.voice({ time: 1.7, f: glide(58, 41, 1.7), mouth: [[0, 'o'], [0.6, 'a'], [1.1, 'u'], [1.7, 'o']], rough: 0.8, breath: 1.4, growl: 21, shape: hold(0.3, 0.8, 1.7) }), 0.95, 0.45);
    s.reverb(3.2, 0.4, 0.7, 0.03);
  }),
  // os dados: sobem (0), rolam no ar e param um por um em 1,30, 1,42 e 1,54 s
  'npc/dados': one(2.3, (s, k) => {
    s.add(m.whoosh({ time: 0.5, from: 400, top: 1300, to: 500, at: 0.35 }), 0, 0.4);
    s.add(m.rain(1.25, (t) => 34 - 18 * t, () => m.wood({ f: range(900, 1900), time: 0.035, hard: 0.9 }), (t) => 0.5 + 0.4 * t), 0.06, 0.4);
    for (const [i, at] of [1.3, 1.42, 1.54].entries()) {
      s.add(m.wood({ f: [860, 960, 780][(i + k) % 3], time: 0.09, hard: 1.2 }), at, 0.8);
      s.add(m.boom({ from: 130, to: 64, fall: 0.015, time: 0.12 }), at, 0.45);
    }
    s.add(m.glass({ f: [523, 622, 466][k], time: 0.6, n: 4 }), 1.58, 0.14);  // a sorte aparece
    s.reverb(1.8, 0.24);
  }, { n: 3 }),
};

// ---------------------------------------------------------------- bonecos de treino

const dummies = {
  'boneco/golpe': one(0.45, (s) => {
    s.add(env(lp(noise(0.12, 'pink'), range(900, 1500)), perc(0.001, 0.09)), 0, 1.3);
    s.add(m.boom({ from: 150, to: 70, fall: 0.015, time: 0.13 }), 0, 0.7);
    s.add(m.rain(0.22, (t) => 170 * Math.exp(-t / 0.08), () => env(bp(noise(0.01), range(2000, 5000), 1.5), perc(0.0005, 0.008))), 0.005, 0.7);  // a palha
    s.add(m.wood({ f: range(190, 250), time: 0.1, hard: 0.5 }), 0.004, 0.4);
  }, { n: 5 }),
  // dano que continua: só a palha mexendo
  'boneco/leve': one(0.16, (s) => {
    s.add(env(lp(noise(0.05, 'pink'), 1300), perc(0.001, 0.04)), 0, 0.8);
    s.add(m.rain(0.12, 120, () => env(bp(noise(0.01), range(2000, 4500), 1.5), perc(0.0005, 0.007)), (t) => 1 - t / 0.12), 0, 0.6);
  }, { n: 3 }),
  // o poste range ao balançar
  'boneco/range': one(0.7, (s) => {
    s.add(m.creak({ time: 0.5, rate: (t) => 46 - 40 * t, body: [330, 640, 1150], loud: 1 }), 0, 1);
  }, { n: 3 }),
};

export default { ...places, ...things, ...details, ...people, ...dummies };
