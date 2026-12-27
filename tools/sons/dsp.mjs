// Ferramentas de síntese de som, sem dependências: osciladores, ruído, filtros,
// distorção, eco e a escrita do .wav. Tudo trabalha em 44,1 kHz; cada som é
// reduzido para a taxa que ele precisa só na hora de salvar.
//
// Convenções: tempo em segundos; "curva" é um número ou uma função de t.

export const SR = 44100;

// ---------------------------------------------------------------- acaso com semente

let state = 1;
export function seed(n) {
  state = (n * 2654435761) >>> 0 || 1;
}
export function rnd() {
  state = (state + 0x6d2b79f5) >>> 0;
  let t = state;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
export const range = (a, b) => a + (b - a) * rnd();
export const pick = (list) => list[Math.floor(rnd() * list.length)];
export const hash = (text) => [...text].reduce((h, c) => Math.imul(h ^ c.charCodeAt(0), 16777619) >>> 0, 2166136261);

// ---------------------------------------------------------------- contas pequenas

export const TAU = Math.PI * 2;
export const db = (x) => 10 ** (x / 20);
export const lerp = (a, b, k) => a + (b - a) * k;
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const smooth = (a, b, x) => {
  const k = clamp((x - a) / (b - a));
  return k * k * (3 - 2 * k);
};
export const curve = (v) => (typeof v === 'function' ? v : () => v);
export const samples = (t) => Math.max(1, Math.round(t * SR));

/** Vai de a até b em `time`, de forma exponencial (bom para notas e filtros). */
export const glide = (a, b, time, shape = 1) => (t) => a * (b / a) ** (clamp(t / time) ** shape);
/** Cai de a para b rápido no começo (golpes de grave). */
export const drop = (a, b, speed) => (t) => b + (a - b) * Math.exp(-t / speed);
/** Ataque `a` e queda até -60 dB em `d`. */
export const perc = (a, d) => (t) => (t < a ? t / a : Math.exp((-6.9 * (t - a)) / d));
/** Pontos [t, valor] ligados por retas. */
export const path = (points) => (t) => {
  if (t <= points[0][0]) return points[0][1];
  for (let i = 1; i < points.length; i++) {
    if (t <= points[i][0]) {
      const [t0, v0] = points[i - 1];
      const [t1, v1] = points[i];
      return lerp(v0, v1, (t - t0) / Math.max(1e-6, t1 - t0));
    }
  }
  return points[points.length - 1][1];
};
/** Sobe devagar, segura e desce: a = subida, d = descida, total = duração. */
export const hold = (a, d, total) => (t) => smooth(0, a, t) * (1 - smooth(total - d, total, t));
/** Cresce como quem puxa o ar e corta de uma vez em `end`. */
export const inhale = (end, power = 2.5) => (t) => (t >= end ? Math.max(0, 1 - (t - end) / 0.004) : (t / end) ** power);

/** Curva que passeia ao acaso entre a e b, `speed` vezes por segundo. */
export function wander(a, b, speed, period = 0) {
  const n = period ? Math.max(2, Math.round(period * speed)) : 4096;
  const step = period ? period / n : 1 / speed;
  const pts = Array.from({ length: n }, () => rnd());
  return (t) => {
    const x = t / step;
    const i = Math.floor(x);
    const k = x - i;
    const p = (j) => pts[(((i + j) % n) + n) % n];
    // cúbica: sem quinas
    const c0 = p(0);
    const m = p(1);
    const s0 = (p(1) - p(-1)) * 0.5;
    const s1 = (p(2) - p(0)) * 0.5;
    const v = (2 * k ** 3 - 3 * k * k + 1) * c0 + (k ** 3 - 2 * k * k + k) * s0 + (-2 * k ** 3 + 3 * k * k) * m + (k ** 3 - k * k) * s1;
    return lerp(a, b, clamp(v, -0.1, 1.1));
  };
}

// ---------------------------------------------------------------- fontes

export const silence = (dur) => new Float32Array(samples(dur));

export function noise(dur, color = 'white') {
  const out = silence(dur);
  let b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0, last = 0;
  for (let i = 0; i < out.length; i++) {
    const w = rnd() * 2 - 1;
    if (color === 'white') {
      out[i] = w;
    } else if (color === 'pink') {
      b0 = 0.99886 * b0 + w * 0.0555179;
      b1 = 0.99332 * b1 + w * 0.0750759;
      b2 = 0.969 * b2 + w * 0.153852;
      b3 = 0.8665 * b3 + w * 0.3104856;
      b4 = 0.55 * b4 + w * 0.5329522;
      b5 = -0.7616 * b5 - w * 0.016898;
      out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.16;
      b6 = w * 0.115926;
    } else {
      last = (last + 0.02 * w) / 1.02;
      out[i] = last * 6.5;
    }
  }
  return out;
}

/** Oscilador com a nota mudando no tempo. */
export function osc(dur, freq, shape = 'sin', start = 0) {
  const out = silence(dur);
  const f = curve(freq);
  let phase = start;
  let hz = f(0);
  for (let i = 0; i < out.length; i++) {
    if (i % 8 === 0) hz = f(i / SR);
    const step = hz / SR;
    phase += step;
    phase -= Math.floor(phase);
    switch (shape) {
      case 'sin': out[i] = Math.sin(phase * TAU); break;
      case 'saw': out[i] = 2 * phase - 1 - blep(phase, step); break;
      case 'square': out[i] = (phase < 0.5 ? 1 : -1) + blep(phase, step) - blep((phase + 0.5) % 1, step); break;
      default: out[i] = 4 * Math.abs(phase - 0.5) - 1;
    }
  }
  return out;
}

function blep(p, dt) {
  if (p < dt) {
    const x = p / dt;
    return x + x - x * x - 1;
  }
  if (p > 1 - dt) {
    const x = (p - 1) / dt;
    return x * x + x + x + 1;
  }
  return 0;
}

/** Modulação de frequência: metal, sino, faísca. */
export function fm(dur, freq, ratio, index) {
  const out = silence(dur);
  const f = curve(freq);
  const depth = curve(index);
  let a = 0, b = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    const hz = f(t);
    b += (hz * ratio) / SR;
    a += hz / SR;
    out[i] = Math.sin(TAU * a + depth(t) * Math.sin(TAU * b));
  }
  return out;
}

/** Vozes que somem sozinhas: [[frequência, volume, queda em s], ...]. */
export function modes(dur, list, bend = 0) {
  const out = silence(dur);
  for (const [f, amp, decay] of list) {
    if (f > SR * 0.45) continue;
    let phase = rnd() * 0.15;
    const n = Math.min(out.length, samples(decay * 1.3));
    for (let i = 0; i < n; i++) {
      const t = i / SR;
      phase += (f * (1 + bend * Math.exp(-t * 28))) / SR;
      out[i] += Math.sin(phase * TAU) * amp * Math.exp((-6.9 * t) / decay);
    }
  }
  return out;
}

/** Estalos soltos no tempo: `rate(t)` por segundo, `make(k)` devolve um grão. */
export function grains(dur, rate, make, wrap = false) {
  const out = silence(dur);
  const r = curve(rate);
  let t = 0;
  while (t < dur) {
    const now = Math.max(0.01, r(t));
    t += Math.min(0.25, -Math.log(1 - rnd()) / now);
    if (t >= dur || r(t) <= 0.02) continue;
    add(out, make(t), t, 1, wrap);
  }
  return out;
}

// ---------------------------------------------------------------- mexer no som

/** Soma `src` em `dst` a partir de `at`. `wrap`: o que passa do fim volta ao começo. */
export function add(dst, src, at = 0, gain = 1, wrap = false) {
  const from = Math.round(at * SR);
  for (let i = 0; i < src.length; i++) {
    let j = from + i;
    if (j >= dst.length) {
      if (!wrap) break;
      j %= dst.length;
    }
    if (j >= 0) dst[j] += src[i] * gain;
  }
  return dst;
}

export function env(x, shape) {
  const f = curve(shape);
  const out = new Float32Array(x.length);
  for (let i = 0; i < x.length; i++) out[i] = x[i] * f(i / SR);
  return out;
}

export function mul(x, y) {
  const out = new Float32Array(Math.min(x.length, y.length));
  for (let i = 0; i < out.length; i++) out[i] = x[i] * y[i];
  return out;
}

export function sum(...parts) {
  const out = new Float32Array(Math.max(...parts.map((p) => p.length)));
  for (const p of parts) for (let i = 0; i < p.length; i++) out[i] += p[i];
  return out;
}

export const gain = (x, g) => x.map((v) => v * g);
export const reverse = (x) => Float32Array.from(x).reverse();

export function peak(x) {
  let m = 0;
  for (let i = 0; i < x.length; i++) m = Math.max(m, Math.abs(x[i]));
  return m;
}
export const norm = (x, to = 1) => gain(x, to / Math.max(1e-9, peak(x)));

/** Filtro de estado variável. mode: lp, bp, hp. A frequência pode mudar no tempo. */
export function filt(x, mode, freq, q = 0.707, passes = 1) {
  const f = curve(freq);
  const res = curve(q);
  let src = x;
  for (let p = 0; p < passes; p++) {
    const out = new Float32Array(src.length);
    let s1 = 0, s2 = 0, a1 = 0, a2 = 0, a3 = 0, k = 1;
    for (let i = 0; i < src.length; i++) {
      if (i % 16 === 0) {
        const t = i / SR;
        const g = Math.tan((Math.PI * clamp(f(t), 12, SR * 0.46)) / SR);
        k = 1 / res(t);
        a1 = 1 / (1 + g * (g + k));
        a2 = g * a1;
        a3 = g * a2;
      }
      const v3 = src[i] - s2;
      const v1 = a1 * s1 + a2 * v3;
      const v2 = s2 + a2 * s1 + a3 * v3;
      s1 = 2 * v1 - s1;
      s2 = 2 * v2 - s2;
      out[i] = mode === 'lp' ? v2 : mode === 'bp' ? v1 * k : src[i] - k * v1 - v2;
    }
    src = out;
  }
  return src;
}
export const lp = (x, f, q, p) => filt(x, 'lp', f, q, p);
export const hp = (x, f, q, p) => filt(x, 'hp', f, q, p);
export const bp = (x, f, q, p) => filt(x, 'bp', f, q, p);

/** Distorção morna (válvula). `amount` pode mudar no tempo. */
export function drive(x, amount, bias = 0) {
  const a = curve(amount);
  const out = new Float32Array(x.length);
  let last = 0, dc = 0;
  for (let i = 0; i < x.length; i++) {
    const g = a(i / SR);
    const y = Math.tanh((x[i] + bias) * g) / Math.tanh(Math.max(0.5, g));
    // tira o nível contínuo que a distorção torta cria
    dc = y - last + 0.9985 * dc;
    last = y;
    out[i] = dc;
  }
  return out;
}

/** Distorção que dobra a onda: rasga, bom para o fogo "gritar". */
export function fold(x, amount) {
  const a = curve(amount);
  const out = new Float32Array(x.length);
  for (let i = 0; i < x.length; i++) out[i] = Math.sin(x[i] * a(i / SR) * 1.5708);
  return out;
}

/** Cópia atrasada que passeia: o som de turbina. */
export function flange(x, delay, depth = 0.7, feedback = 0.5) {
  const d = curve(delay);
  const size = 4096;
  const line = new Float32Array(size);
  const out = new Float32Array(x.length);
  for (let i = 0; i < x.length; i++) {
    const at = i - clamp(d(i / SR) * SR, 1, size - 3);
    const k = Math.floor(at);
    const frac = at - k;
    const read = lerp(line[(k + size * 4) % size], line[(k + 1 + size * 4) % size], frac);
    line[i % size] = x[i] + read * feedback;
    out[i] = x[i] + read * depth;
  }
  return out;
}

/** Muda a velocidade (e a nota) de um som pronto. */
export function speed(x, rate) {
  const out = new Float32Array(Math.floor(x.length / rate));
  for (let i = 0; i < out.length; i++) {
    const at = i * rate;
    const k = Math.floor(at);
    out[i] = lerp(x[k], x[Math.min(k + 1, x.length - 1)], at - k);
  }
  return out;
}

// ---------------------------------------------------------------- eco (convolução)

function fft(re, im, inverse) {
  const n = re.length;
  for (let i = 1, j = 0; i < n; i++) {
    let bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) {
      [re[i], re[j]] = [re[j], re[i]];
      [im[i], im[j]] = [im[j], im[i]];
    }
  }
  for (let len = 2; len <= n; len <<= 1) {
    const ang = ((inverse ? 1 : -1) * TAU) / len;
    const half = len >> 1;
    const cos = new Float64Array(half);
    const sin = new Float64Array(half);
    for (let i = 0; i < half; i++) {
      cos[i] = Math.cos(ang * i);
      sin[i] = Math.sin(ang * i);
    }
    for (let i = 0; i < n; i += len) {
      for (let j = 0; j < half; j++) {
        const a = i + j;
        const b = a + half;
        const xr = re[b] * cos[j] - im[b] * sin[j];
        const xi = re[b] * sin[j] + im[b] * cos[j];
        re[b] = re[a] - xr;
        im[b] = im[a] - xi;
        re[a] += xr;
        im[a] += xi;
      }
    }
  }
  if (inverse) for (let i = 0; i < n; i++) {
    re[i] /= n;
    im[i] /= n;
  }
}

export function convolve(x, h) {
  let n = 1;
  while (n < x.length + h.length) n <<= 1;
  // os dois sinais reais vão numa conta só
  const re = new Float64Array(n);
  const im = new Float64Array(n);
  re.set(x);
  im.set(h);
  fft(re, im, false);
  const pr = new Float64Array(n);
  const pi = new Float64Array(n);
  for (let k = 0; k < n; k++) {
    const m = (n - k) % n;
    const ar = (re[k] + re[m]) * 0.5, ai = (im[k] - im[m]) * 0.5;
    const br = (im[k] + im[m]) * 0.5, bi = (re[m] - re[k]) * 0.5;
    pr[k] = ar * br - ai * bi;
    pi[k] = ar * bi + ai * br;
  }
  fft(pr, pi, true);
  return Float32Array.from(pr.subarray(0, x.length + h.length));
}

/** Resposta de uma sala: ruído que some, os agudos antes dos graves. */
export function room(time, bright = 1, pre = 0.008) {
  const bands = [[200, 1.15], [800, 1], [2500, 0.7], [7000, 0.38]];
  const out = silence(time * 1.2 + pre);
  let low = 0;
  bands.forEach(([edge, k], i) => {
    let b = noise(time * 1.2);
    if (low) b = hp(b, low);
    b = lp(b, edge);
    low = edge;
    add(out, env(b, (t) => Math.exp((-6.9 * t) / (time * k)) * (i > 1 ? bright : 1)), pre);
  });
  // primeiras batidas nas paredes
  for (let i = 0; i < 7; i++) {
    const at = samples(pre + range(0.002, 0.06));
    if (at < out.length) out[at] += range(-1, 1) * 2.2;
  }
  let e = 0;
  for (const v of out) e += v * v;
  return gain(out, 1 / Math.sqrt(e));
}

// ---------------------------------------------------------------- cena estéreo

export class Scene {
  /** `wrap`: som que se repete; o que passa do fim continua no começo. */
  constructor(dur, wrap = false) {
    this.l = silence(dur);
    this.r = silence(dur);
    this.wrap = wrap;
  }

  get dur() {
    return this.l.length / SR;
  }

  /** pan: -1 esquerda, 0 meio, 1 direita. */
  add(src, at = 0, g = 1, pan = 0) {
    const a = ((pan + 1) * Math.PI) / 4;
    add(this.l, src, at, g * Math.cos(a) * 1.414, this.wrap);
    add(this.r, src, at, g * Math.sin(a) * 1.414, this.wrap);
    return this;
  }

  /** Duas versões diferentes, uma em cada ouvido: largo. */
  wide(make, at = 0, g = 1) {
    add(this.l, make(), at, g, this.wrap);
    add(this.r, make(), at, g, this.wrap);
    return this;
  }

  each(f) {
    this.l = this.wrap ? ring(this.l, f) : f(this.l);
    this.r = this.wrap ? ring(this.r, f) : f(this.r);
    return this;
  }

  /** Eco de sala. `wet` é quanto dele entra. */
  reverb(time, wet, bright = 1, pre = 0.008) {
    for (const side of ['l', 'r']) {
      const dry = this[side];
      const tail = convolve(dry, room(time, bright, pre));
      const out = Float32Array.from(dry);
      for (let i = 0; i < tail.length; i++) {
        if (i < out.length) out[i] += tail[i] * wet;
        else if (this.wrap) out[i % out.length] += tail[i] * wet;
      }
      this[side] = out;
    }
    return this;
  }

  /** Tira o silêncio do fim e apaga sem estalo. */
  trim(fade = 0.03) {
    if (this.wrap) return this;
    let end = this.l.length;
    const floor = Math.max(peak(this.l), peak(this.r)) * db(-58);
    while (end > 1 && Math.abs(this.l[end - 1]) < floor && Math.abs(this.r[end - 1]) < floor) end--;
    const n = Math.min(this.l.length, end + 64);
    const f = Math.min(n, samples(fade));
    for (const side of ['l', 'r']) {
      this[side] = this[side].slice(0, n);
      for (let i = 0; i < f; i++) this[side][n - 1 - i] *= i / f;
    }
    return this;
  }
}

/** Filtro em som que se repete: passa duas vezes e fica com a segunda, já embalada. */
export function ring(x, f) {
  const twice = new Float32Array(x.length * 2);
  twice.set(x);
  twice.set(x, x.length);
  return f(twice).slice(x.length);
}

/** Ruído contínuo que emenda o fim no começo, para sons que se repetem. */
export function seamless(dur, make, cross = 0.8) {
  const long = make(dur + cross);
  const out = long.slice(0, samples(dur));
  const n = samples(cross);
  for (let i = 0; i < n && out.length + i < long.length; i++) {
    const k = i / n;
    out[i] = long[i] * Math.sqrt(k) + long[out.length + i] * Math.sqrt(1 - k);
  }
  return out;
}

/** Frequência mais perto de `f` que cabe um número inteiro de vezes em `dur`. */
export const fit = (f, dur) => Math.round(f * dur) / dur;

// ---------------------------------------------------------------- volume

/** Volume como o ouvido sente (filtro K), na janela mais forte. Em dB. */
export function loudness(channels, window = 0.2) {
  const n = channels[0].length;
  const power = new Float64Array(n);
  for (const c of channels) {
    const k = sum(hp(c, 60, 0.6), gain(hp(c, 1700, 0.7), 0.55));
    for (let i = 0; i < n; i++) power[i] += (k[i] * k[i]) / channels.length;
  }
  const w = Math.min(n, samples(window));
  let acc = 0, best = 0;
  for (let i = 0; i < n; i++) {
    acc += power[i];
    if (i >= w) acc -= power[i - w];
    best = Math.max(best, acc / samples(window));
  }
  return 10 * Math.log10(Math.max(1e-12, best));
}

/** Segura os picos sem achatar: olha 2 ms à frente. */
export function limit(channels, ceiling = 0.89) {
  const n = channels[0].length;
  const look = samples(0.002);
  const need = new Float32Array(n + look).fill(1);
  for (let i = 0; i < n; i++) {
    let m = 0;
    for (const c of channels) m = Math.max(m, Math.abs(c[i]));
    if (m > ceiling) need[i] = ceiling / m;
  }
  // menor valor na janela à frente, depois solta devagar
  const out = channels.map(() => new Float32Array(n));
  const queue = [];
  let g = 1;
  for (let i = 0; i < n + look; i++) {
    while (queue.length && need[queue[queue.length - 1]] >= need[i]) queue.pop();
    queue.push(i);
    if (queue[0] < i - look) queue.shift();
    const goal = need[queue[0]];
    g = goal < g ? Math.max(goal, g + (goal - g) * 0.12) : g + (goal - g) * 0.0006;
    const j = i - look;
    if (j >= 0) channels.forEach((c, k) => (out[k][j] = clamp(c[j] * Math.min(g, need[j]), -ceiling, ceiling)));
  }
  return out;
}

// ---------------------------------------------------------------- arquivo

/** Reduz a taxa de amostragem com um filtro sinc. */
export function resample(x, rate, wrap = false) {
  if (rate === SR) return x;
  const ratio = SR / rate;
  const n = Math.round(x.length / ratio);
  const out = new Float32Array(n);
  const half = Math.ceil(ratio * 24);
  const cut = (0.92 / ratio) * 0.5;
  for (let i = 0; i < n; i++) {
    const at = i * ratio;
    const c = Math.floor(at);
    let v = 0, total = 0;
    for (let j = c - half + 1; j <= c + half; j++) {
      const d = at - j;
      const s = d === 0 ? 1 : Math.sin(TAU * cut * d) / (TAU * cut * d);
      const w = s * (0.5 + 0.5 * Math.cos((Math.PI * d) / half));
      total += w;
      const k = wrap ? ((j % x.length) + x.length) % x.length : j;
      if (k >= 0 && k < x.length) v += x[k] * w;
    }
    out[i] = v / total;
  }
  return out;
}

/** WAV de 16 bits. `loop` grava os pontos de repetição, que a Godot lê sozinha. */
export function wav(channels, rate, loop = false) {
  const n = channels[0].length;
  const ch = channels.length;
  const data = n * ch * 2;
  const extra = loop ? 68 : 0;
  const b = Buffer.alloc(44 + data + extra);
  b.write('RIFF', 0);
  b.writeUInt32LE(36 + data + extra, 4);
  b.write('WAVEfmt ', 8);
  b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20);
  b.writeUInt16LE(ch, 22);
  b.writeUInt32LE(rate, 24);
  b.writeUInt32LE(rate * ch * 2, 28);
  b.writeUInt16LE(ch * 2, 32);
  b.writeUInt16LE(16, 34);
  b.write('data', 36);
  b.writeUInt32LE(data, 40);
  let at = 44;
  for (let i = 0; i < n; i++) for (const c of channels) {
    // um tiquinho de ruído esconde o degrau dos 16 bits
    b.writeInt16LE(clamp(Math.round(c[i] * 32767 + rnd() - 0.5), -32768, 32767), at);
    at += 2;
  }
  if (loop) {
    b.write('smpl', at);
    b.writeUInt32LE(60, at + 4);
    b.writeUInt32LE(Math.round(1e9 / rate), at + 16);
    b.writeUInt32LE(60, at + 20);
    b.writeUInt32LE(1, at + 36);
    b.writeUInt32LE(0, at + 52);
    b.writeUInt32LE(n - 1, at + 56);
  }
  return b;
}
