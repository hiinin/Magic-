// Os "materiais" dos sons: grave, taiko, fogo, turbina, raio, gelo, vapor, vento,
// metal, madeira, pano, voz. As receitas (receitas_*.mjs) juntam estas peças.
//
// O estilo pedido é o da luta do Benimaru no Fire Force. A fórmula daqui:
//   1. o ar é sugado (suction)          2. um instante de vácuo
//   3. estouro grave e distorcido (blast + taiko)
//   4. fogo que ruge como turbina (jet, howl) e o eco indo embora
// Nada foi copiado do anime: é tudo conta de seno e ruído.

import {
  SR, TAU, add, bp, clamp, curve, drive, drop, env, fit, flange, fm, fold, gain, glide, grains, hold, hp, inhale, lerp, lp, modes,
  noise, norm, osc, path, perc, range, ring, rnd, samples, seamless, silence, smooth, sum, wander,
} from './dsp.mjs';

// ---------------------------------------------------------------- pancada

/** Grave que despenca. O peso de toda explosão. */
export function boom({ from = 150, to = 34, fall = 0.05, time = 0.8, dirt = 2 } = {}) {
  return drive(env(osc(time, drop(from, to, fall)), perc(0.002, time)), dirt);
}

/** Tambor grande de festival: pele frouxa, a nota cai logo depois da batida. */
export function taiko({ f = 62, time = 0.9, hard = 1 } = {}) {
  const skin = modes(time, [[f, 1, time], [f * 1.59, 0.55, time * 0.55], [f * 2.14, 0.36, time * 0.4], [f * 2.65, 0.24, time * 0.3],
    [f * 3.16, 0.16, time * 0.22], [f * 4.15, 0.1, time * 0.16]], 0.55);
  const stick = env(lp(noise(0.06), 2600 * hard, 0.8), perc(0.0005, 0.035));
  const shell = env(bp(noise(0.12), 410, 3), perc(0.001, 0.09));
  return drive(sum(skin, gain(stick, 0.8 * hard), gain(shell, 0.9)), 1.7);
}

/** Claquete de madeira do teatro: seca e aguda. */
export function clapper({ f = 1250, time = 0.16 } = {}) {
  return sum(modes(time, [[f, 1, time], [f * 2.71, 0.6, time * 0.5], [f * 4.9, 0.35, time * 0.3], [f * 1.03, 0.6, time * 0.8]]),
    gain(env(hp(noise(0.01), 2500), perc(0.0003, 0.006)), 0.7));
}

/** O estalo que abre um golpe. */
export function crack({ time = 0.02, low = 700, dirt = 3 } = {}) {
  return drive(env(hp(noise(time * 2), low), perc(0.0004, time)), dirt);
}

/** Explosão: estalo, grave, corpo que escurece e destroços. `size` 0,3 a 2. */
export function blast({ size = 1, time = 1.2, dirt = 3, open = 7000, debris = 40, sub = 1, bright = 1 } = {}) {
  const out = silence(time);
  add(out, crack({ time: 0.014 + 0.01 * size, low: 900 }), 0, 0.55 * bright);
  add(out, boom({ from: 110 + 70 / size, to: 52 - 14 * Math.min(size, 1.6), fall: 0.035 + 0.03 * size, time: time * 0.8, dirt: 2.4 }), 0, 1.05 * sub);
  // o corpo: ruído cujo brilho some depressa
  const body = lp(sum(noise(time, 'brown'), gain(noise(time, 'pink'), 0.8)), (t) => 140 + open * Math.exp(-t / (0.05 + 0.09 * size)), 0.8);
  add(out, drive(env(body, perc(0.002, time * 0.85)), dirt), 0, 0.85);
  // segunda onda, um pouco depois: o ar voltando
  const back = lp(noise(time, 'brown'), 260);
  add(out, env(back, (t) => smooth(0.05, 0.16, t) * Math.exp(-t / (0.22 * size + 0.05))), 0, 0.8 * size);
  if (debris > 0) add(out, grains(time, (t) => debris * Math.exp(-t / (time * 0.3)), () => pop({ low: 500, high: 3200, loud: 0.35 }), false), 0.03, 0.7);
  return out;
}

/** O ar sendo puxado para dentro: cresce e corta. */
export function suction({ time = 0.2, from = 300, to = 2600, tone = 0.4 } = {}) {
  const air = bp(noise(time + 0.01, 'pink'), glide(from, to, time, 1.6), 1.3);
  const note = fold(osc(time + 0.01, glide(from * 0.35, to * 0.3, time, 2), 'saw'), 1.2);
  return env(sum(gain(air, 2.4), gain(lp(note, to), 0.25 * tone)), inhale(time, 2.2));
}

/** Passagem de ar. `at` = quando é mais forte (0 a 1). */
export function whoosh({ time = 0.4, from = 300, top = 1800, to = 260, q = 1.1, at = 0.35, color = 'pink' } = {}) {
  const f = (t) => {
    const k = t / time;
    return k < at ? from * (top / from) ** smooth(0, at, k) : top * (to / top) ** smooth(at, 1, k);
  };
  const shape = (t) => {
    const k = t / time;
    return k < at ? smooth(0, at, k) ** 1.6 : (1 - smooth(at, 1, k)) ** 1.5;
  };
  return env(gain(bp(noise(time, color), f, q), 2.2), shape);
}

// ---------------------------------------------------------------- fogo

/** Estalinho de brasa (ou pedrinha). */
export function pop({ low = 900, high = 5200, loud = 1 } = {}) {
  const time = range(0.002, 0.011);
  const f = low * (high / low) ** rnd();
  const amp = loud * (0.12 + 0.88 * rnd() ** 4);
  return gain(env(bp(noise(time * 3), f, range(1.2, 5)), perc(0.0003, time * 2)), amp * 2);
}

export const crackle = (time, rate, loud = 1, wrap = false) => grains(time, rate, () => pop({ loud }), wrap);

/** Fogo que ruge: o ar em turbulência, com a distorção que faz ele "gritar". */
/** Ruído que, quando o som se repete, também fecha a volta. */
const flow = (time, period, make) => (period ? seamless(time, make, Math.min(0.4, time * 0.25)) : make(time));

export function fire({ time = 1, shape = 1, low = 170, high = 1500, grit = 2, flutter = 13, air = 0.35, period = 0 } = {}) {
  const wob = wander(0.25, 1, flutter, period);
  const wob2 = wander(0.5, 1, flutter * 2.6, period);
  const f = wander(high * 0.45, high, flutter * 0.5, period);
  const deep = flow(time, period, (d) => lp(noise(d, 'brown'), low, 0.9));
  const mid = flow(time, period, (d) => bp(noise(d, 'pink'), f, 0.9));
  const top = hp(noise(time, 'white'), 3200);
  const body = sum(env(deep, (t) => wob(t) * 1.5), env(mid, (t) => wob(t) * wob2(t) * 1.6), env(top, (t) => wob2(t) ** 2 * 0.13 * air * 2));
  return env(drive(body, grit), shape);
}

/** Turbina: o fogo de foguete. `f` é a nota do motor. */
export function jet({ time = 1, shape = 1, f = 110, scream = 1, grit = 2.4 } = {}) {
  const note = curve(f);
  const voices = sum(osc(time, note, 'saw'), osc(time, (t) => note(t) * 1.007, 'saw', 0.3), gain(osc(time, (t) => note(t) * 1.497, 'saw', 0.6), 0.6));
  const wob = wander(5, 11, 7);
  const cry = bp(fold(gain(voices, 0.4), (t) => 1.6 + 1.4 * scream * smooth(0, 0.2, t)), (t) => note(t) * wob(t), 1.8);
  const air = flange(noise(time, 'pink'), (t) => 0.6 / note(t), 0.9, 0.62);
  const mix = sum(gain(cry, 0.75 * scream), gain(bp(air, (t) => note(t) * 7, 0.6), 1.5), gain(lp(noise(time, 'brown'), 220), 0.9));
  return env(drive(mix, grit), shape);
}

/** O uivo do demônio: garganta grave que ronca, por trás do fogo. */
export function howl({ time = 1.2, f = (t) => 88 - 26 * t, shape = null, growl = 27, dirt = 3, open = 1 } = {}) {
  const note = curve(f);
  const rasp = wander(0.8, 1.25, 9);
  const source = sum(osc(time, note, 'saw'), gain(osc(time, (t) => note(t) * 0.502, 'saw'), 0.8), gain(noise(time, 'pink'), 0.5));
  const cut = env(source, (t) => 0.55 + 0.45 * Math.sin(TAU * growl * rasp(t) * t));
  // vogal que fecha de A para U
  const k = (t) => clamp(t / time) * open;
  const throat = sum(gain(bp(cut, (t) => lerp(690, 330, k(t)), 5), 1), gain(bp(cut, (t) => lerp(1150, 720, k(t)), 6), 0.65), gain(bp(cut, 2500, 6), 0.22),
    gain(lp(cut, 170), 0.6));
  return env(drive(throat, dirt), shape || hold(0.06, time * 0.7, time));
}

// ---------------------------------------------------------------- raio

/** Uma descarga curta: rasga do agudo para o grave, picotada. */
export function zap({ time = 0.12, from = 7500, to = 700, rough = 90 } = {}) {
  const gate = wander(0, 1.15, rough * 2.2);
  const cut = (t) => (gate(t) > 0.42 ? 1 : 0.12);
  const fade = perc(0.0006, time);
  const wild = wander(1.5, 9, 70);
  const tone = fm(time, glide(from, to, time, 0.6), 1.414, wild);
  const hiss = hp(noise(time), glide(4500, 1500, time));
  return drive(env(sum(gain(tone, 0.55), gain(hiss, 0.6)), (t) => cut(t) * fade(t)), 2.4);
}

/** Arco elétrico contínuo: pulsos tortos, uns 100 por segundo. */
export function buzz({ time = 1, rate = 108, shape = 1, bright = 1, wrap = false } = {}) {
  const out = silence(time);
  const loud = wander(0.15, 1, 11, wrap ? time : 0);
  let t = 0;
  while (t < time) {
    const f = range(1400, 6200) * bright;
    add(out, env(bp(noise(0.006), f, 1.6), perc(0.0003, 0.005)), t, loud(t) * range(0.5, 1.4), wrap);
    t += (1 / rate) * range(0.86, 1.14);
  }
  const f = wrap ? fit(rate, time) : rate;
  const saw = fold(osc(time, f, 'saw'), 1.7);
  const hum = wrap ? ring(saw, (x) => lp(x, 900)) : lp(saw, 900);
  return env(drive(sum(gain(out, 1.5), gain(env(hum, loud), 0.16)), 1.8), shape);
}

/**
 * Trovão pela conta certa: o raio é um caminho torto; cada pedaço dele manda uma
 * onda de choque curta, que chega numa hora diferente.
 */
export function thunder({ time = 2, near = 60, height = 420, forks = 3, tear = 1 } = {}) {
  const out = silence(time);
  for (let b = 0; b < forks; b++) {
    let x = near + (b ? range(-30, 90) : 0), y = 0, z = b ? range(-60, 60) : 0;
    const first = near;
    const steps = 240;
    for (let i = 0; i < steps; i++) {
      x += range(-1, 1) * 7;
      z += range(-1, 1) * 7;
      y += height / steps;
      const r = Math.hypot(x, y, z);
      const at = ((r - first) / 340) * (time / 1.9);
      if (at < 0 || at > time - 0.03) continue;
      const w = range(0.0016, 0.006) * (1 + r / 260);
      const n = samples(w);
      const amp = (near / r) ** 1.25 * range(0.2, 1) * (b ? 0.6 : 1);
      const from = Math.round(at * SR);
      for (let k = 0; k < n; k++) if (from + k < out.length) out[from + k] += amp * (1 - (2 * k) / n) * Math.min(1, k / 4, (n - k) / 4);
    }
  }
  const dark = lp(out, (t) => 600 + 11000 * Math.exp(-t / (0.12 * tear)), 0.7);
  const swell = wander(0.6, 1, 6);
  const roll = env(lp(noise(time, 'brown'), 150), (t) => smooth(0.02, 0.2, t) * Math.exp(-t / (time * 0.3)) * swell(t));
  return drive(sum(gain(norm(dark), 1), gain(roll, 0.5)), 2.6);
}

// ---------------------------------------------------------------- gelo

/** Cristal batido: parciais que não casam, agudas e limpas. */
export function glass({ f = 1800, time = 0.7, n = 6, bright = 1 } = {}) {
  const ratios = [1, 1.52, 2.32, 2.81, 4.25, 5.12, 6.63, 8.1, 9.4];
  const list = ratios.slice(0, n).map((r, i) => [f * r * range(0.985, 1.015), (range(0.5, 1) * bright ** i) / (1 + i * 0.45), time * range(0.5, 1) / (1 + i * 0.35)]);
  return modes(time, list);
}

/** O gelo de lago estalando: o agudo chega antes do grave ("piu"). */
export function iceChirp({ time = 0.09, from = 9500, to = 420 } = {}) {
  const f = (t) => to + (from - to) * Math.exp(-t / (time * 0.16));
  return env(sum(osc(time, f), gain(osc(time, (t) => f(t) * 1.51), 0.35)), perc(0.0004, time));
}

/** Um pedaço de gelo brotando: estalo, chirp e o cristal soando. */
export function iceGrow({ f = 1300, time = 0.4, loud = 1 } = {}) {
  const out = silence(time);
  add(out, crack({ time: 0.01, low: 1500, dirt: 2 }), 0, 0.5);
  add(out, iceChirp({ time: 0.08, from: 8500, to: f * 0.35 }), 0.002, 0.65);
  add(out, glass({ f, time: time * 0.9, n: 6, bright: 0.9 }), 0.004, 0.35);
  // rangido do cristal crescendo
  add(out, grains(time * 0.5, (t) => 170 * Math.exp(-t / 0.07), () => pop({ low: 1800, high: 8000, loud: 0.8 })), 0.004, 0.6);
  return gain(out, loud);
}

/** Vidro e gelo quebrando em mil pedaços. */
export function shatter({ time = 0.9, f = 2300, rate = 170, fall = 0.18 } = {}) {
  const out = silence(time);
  add(out, crack({ time: 0.025, low: 1300 }), 0, 0.8);
  for (let i = 0; i < 4; i++) add(out, iceChirp({ time: range(0.04, 0.1), from: range(6000, 11000), to: range(300, 900) }), range(0, 0.03), 0.35);
  add(out, grains(time, (t) => rate * Math.exp(-t / fall), (t) => gain(glass({ f: f * range(0.6, 2.6), time: range(0.05, 0.28), n: 4 }), range(0.05, 0.3) * Math.exp(-t / 0.5))), 0.004, 1);
  return out;
}

// ---------------------------------------------------------------- vapor, água, lava

/** Jato de vapor com pressão. */
export function steam({ time = 0.6, shape = 1, f = 4200, spit = 0.5, whistle = 0, period = 0 } = {}) {
  const wob = wander(0.6, 1, 19, period);
  const res = wander(f * 0.82, f * 1.2, 5, period);
  const base = noise(time);
  const jetAir = sum(gain(hp(base, 1500), 0.4), gain(bp(base, res, 1.4), 1.1), gain(bp(noise(time, 'pink'), f * 0.24, 0.8), 0.9));
  let out = env(jetAir, (t) => 1 - spit + spit * wob(t));
  if (whistle) out = sum(out, gain(bp(noise(time), wander(f * 0.52, f * 0.56, 3, period), 60), whistle * 7));
  return env(drive(out, 1.4), shape);
}

export function bubble({ f = 300, time = 0.12, rise = 1.6 } = {}) {
  return env(osc(time, (t) => f * (1 + rise * (t / time) ** 2)), (t) => smooth(0, time * 0.12, t) * Math.exp((-4.5 * t) / time));
}

/** Gota numa poça de caverna. */
export function drip({ f = 900 } = {}) {
  const out = silence(0.22);
  add(out, env(hp(noise(0.006), 3000), perc(0.0003, 0.004)), 0, 0.25);
  add(out, bubble({ f, time: 0.07, rise: 1.1 }), 0.012, 0.9);
  add(out, bubble({ f: f * 1.7, time: 0.04, rise: 0.8 }), 0.05, 0.25);
  return out;
}

// ---------------------------------------------------------------- vento

export function wind({ time = 2, shape = 1, low = 220, high = 700, q = 3, speed = 0.7, whistle = 0.4, period = 0 } = {}) {
  const f = wander(low, high, speed, period);
  const g = wander(0.35, 1, speed * 1.3, period);
  const whole = curve(shape);
  const a = flow(time, period, (d) => bp(noise(d, 'pink'), f, q));
  const b = flow(time, period, (d) => bp(noise(d, 'pink'), (t) => f(t) * 2.02, q * 3.5));
  const c = flow(time, period, (d) => lp(noise(d, 'brown'), low * 0.8));
  return env(sum(gain(a, 2.2), gain(b, 2.6 * whistle), gain(c, 0.6)), (t) => g(t) * whole(t));
}

// ---------------------------------------------------------------- metal, madeira, pedra, pano

export function metal({ f = 900, time = 1, n = 8, hard = 1, spread = 0.012 } = {}) {
  const ratios = [1, 1.47, 2.09, 2.56, 3.39, 4.08, 5.2, 6.74, 8.2, 9.6];
  const list = [];
  ratios.slice(0, n).forEach((r, i) => {
    const amp = range(0.5, 1) / (1 + i * 0.3 * (2 - hard));
    const decay = (time * range(0.6, 1)) / (1 + i * 0.28);
    list.push([f * r, amp, decay], [f * r * (1 + spread * rnd()), amp * 0.6, decay * 0.9]);  // o par bate e "treme"
  });
  return sum(gain(modes(time, list), 0.4), gain(env(hp(noise(0.012), 1800), perc(0.0002, 0.008 * hard)), 0.8 * hard));
}

/** Correntes se mexendo. */
export function chain({ time = 0.8, rate = 26, f = 2100, shape = null } = {}) {
  const link = () => gain(metal({ f: f * range(0.7, 1.5), time: range(0.05, 0.2), n: 5, hard: 0.6 }), range(0.15, 1));
  return env(grains(time, rate, link), shape || hold(time * 0.2, time * 0.5, time));
}

export function wood({ f = 180, time = 0.16, hard = 1 } = {}) {
  return sum(modes(time, [[f, 1, time], [f * 2.57, 0.55, time * 0.6], [f * 4.3, 0.35, time * 0.4], [f * 6.2, 0.2, time * 0.25]], 0.08),
    gain(env(lp(noise(0.02), 1900 * hard + 500), perc(0.0004, 0.014)), 0.7 * hard));
}

/** Madeira ou dobradiça rangendo: gruda, solta, gruda. */
export function creak({ time = 0.7, rate = (t) => 34 + 60 * t, body = [320, 610, 1180, 1900], shape = null, loud = 1 } = {}) {
  const pulses = silence(time);
  const r = curve(rate);
  let t = 0;
  while (t < time) {
    add(pulses, env(noise(0.0016), perc(0.0002, 0.0012)), t, range(0.5, 1));
    t += (1 / Math.max(4, r(t))) * range(0.88, 1.12);
  }
  const box = sum(...body.map((f, i) => gain(bp(pulses, f, 11), 3.2 / (1 + i * 0.4))));
  return gain(env(box, shape || hold(time * 0.2, time * 0.35, time)), loud);
}

/** Pedra pesada arrastando. */
export function grind({ time = 1, shape = 1, f = 240 } = {}) {
  const wob = wander(0.25, 1, 26);
  const rock = sum(gain(bp(noise(time, 'pink'), wander(f * 0.7, f * 1.5, 8), 1.4), 2), gain(lp(noise(time, 'brown'), 130), 1.4), gain(bp(noise(time), f * 5.5, 0.9), 0.28));
  return env(drive(env(rock, wob), 2.2), shape);
}

export function cloth({ time = 0.4, shape = null, f = 1500, rough = 24 } = {}) {
  const wob = wander(0.1, 1, rough);
  const whole = shape || hold(time * 0.3, time * 0.5, time);
  const mix = (t) => wob(t) * whole(t);
  return env(gain(bp(noise(time, 'pink'), f, 0.6), 1.8), mix);
}

/** Sola na pedra. `weight` 0 leve a 1 pesado. */
export function step({ weight = 0.4, scuff = 0.4, tone = 1 } = {}) {
  const out = silence(0.3);
  add(out, env(osc(0.14, drop(150 * tone, 62 * tone, 0.018)), perc(0.001, 0.05 + 0.08 * weight)), 0, 0.5 + 0.7 * weight);
  add(out, env(lp(noise(0.05), 900 + 1400 * tone), perc(0.0006, 0.028)), 0, 0.42);
  add(out, env(bp(noise(0.16, 'pink'), range(1300, 2300) * tone, 1), (t) => smooth(0, 0.02, t) * Math.exp(-t / 0.035)), 0.012, 0.9 * scuff);
  add(out, grains(0.1, 60 * scuff, () => pop({ low: 1500, high: 5000, loud: 0.4 })), 0.01, 0.7);
  return out;
}

// ---------------------------------------------------------------- sino e vozes

export function bell({ f = 660, time = 2.5, soft = 0 } = {}) {
  return sum(modes(time, [[f * 0.5, 0.45, time], [f, 0.7, time * 0.8], [f * 1.19, 0.42, time * 0.6], [f * 1.5, 0.22, time * 0.5], [f * 2, 0.6, time * 0.45],
    [f * 2.74, 0.25, time * 0.28], [f * 3.76, 0.16, time * 0.18], [f * 5.1, 0.1, time * 0.1], [f * 1.003, 0.4, time * 0.8]]),
    gain(env(hp(noise(0.02), 2200), perc(0.0004, 0.01)), 0.3 * (1 - soft)));
}

const VOWELS = {
  a: [[730, 1], [1090, 0.55], [2440, 0.24], [3400, 0.12]],
  o: [[450, 1], [800, 0.42], [2830, 0.1], [3500, 0.06]],
  u: [[325, 1], [700, 0.24], [2700, 0.05], [3400, 0.03]],
  e: [[530, 1], [1840, 0.4], [2480, 0.26], [3500, 0.12]],
};

/** Coro sem palavras. Em som que se repete, `period` = duração. */
export function choir({ notes = [220], time = 3, shape = 1, vowel = 'a', breath = 0.1, period = 0 } = {}) {
  let voices = silence(time);
  for (const note of notes) for (let i = 0; i < 4; i++) {
    const f = period ? fit(note * (1 + (i - 1.5) * 0.0035), period) : note * (1 + (i - 1.5) * 0.0035);
    const vib = period ? fit(range(4.6, 5.8), period) : range(4.6, 5.8);
    const deep = range(0.003, 0.0065);
    const turn = rnd() * TAU;
    // vibrato somado à fase: dá a volta certinha no fim
    const phase0 = rnd();
    const v = new Float32Array(voices.length);
    for (let k = 0; k < v.length; k++) {
      const t = k / SR;
      const p = phase0 + f * t - ((f * deep) / (TAU * vib)) * Math.cos(TAU * vib * t + turn);
      let s = 0;
      for (let h = 1; h * f < 4200 && h < 22; h++) s += Math.sin(TAU * p * h) / h;
      v[k] = s;
    }
    voices = sum(voices, gain(v, 0.25));
  }
  const source = sum(voices, gain(noise(time, 'pink'), breath * 2));
  const mouth = (x) => sum(...VOWELS[vowel].map(([f, g]) => gain(bp(x, f, 6), g)));
  const out = period ? ring(source, mouth) : mouth(source);
  return env(gain(out, 1 / Math.sqrt(notes.length)), shape);
}

/** Voz sozinha, rouca: `f` a nota, `mouth` lista de [t, vogal]. Serve para grunhido e riso. */
export function voice({ time = 0.4, f = 110, mouth = [[0, 'a']], rough = 0.4, breath = 0.4, shape = null, growl = 38 } = {}) {
  const note = curve(f);
  const rasp = wander(0.7, 1.3, 14);
  const cord = sum(osc(time, (t) => note(t) * (1 + 0.02 * Math.sin(TAU * 5 * t)), 'saw'), gain(noise(time, 'pink'), breath));
  const cut = env(cord, (t) => 1 - rough * (0.5 + 0.5 * Math.sin(TAU * growl * rasp(t) * t)));
  const out = silence(time);
  for (let i = 0; i < 4; i++) {
    const at = path(mouth.map(([t, v]) => [t, VOWELS[v][i][0]]));
    const loud = path(mouth.map(([t, v]) => [t, VOWELS[v][i][1]]));
    add(out, env(bp(cut, at, 7), loud));
  }
  return env(drive(gain(out, 1.6), 1.5), shape || hold(0.03, time * 0.5, time));
}

/** Sussurro sem língua: ar passando por vogais. */
export function whisper({ time = 1.6, rate = 5, high = 1 } = {}) {
  const names = Object.keys(VOWELS);
  const steps = Math.ceil(time * rate) + 1;
  const mouth = Array.from({ length: steps }, (_, i) => [i / rate, names[Math.floor(rnd() * 4)]]);
  const air = noise(time);
  const out = silence(time);
  for (let i = 0; i < 4; i++) add(out, bp(air, path(mouth.map(([t, v]) => [t, VOWELS[v][i][0] * 1.25 * high])), 6), 0, [0.7, 0.9, 0.8, 0.6][i]);
  const talk = wander(0, 1, rate * 1.4);
  const hiss = env(hp(noise(time), 5200), (t) => (talk(t * 0.7 + 3) > 0.72 ? 0.35 : 0.02));
  const whole = hold(time * 0.2, time * 0.3, time);
  return env(sum(out, hiss), (t) => talk(t) * whole(t));
}

export { seamless, wander };

/** Grãos espalhados com volume que muda no tempo. */
export const rain = (time, rate, make, shape = 1, wrap = false) => env(grains(time, rate, make, wrap), shape);
