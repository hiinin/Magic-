// Gera todos os sons do jogo em audio/.
//   node tools/sons/gerar.mjs                 todos
//   node tools/sons/gerar.mjs magia/ dash/    só os que começam assim
//
// Cada receita tem semente própria: o mesmo código dá sempre o mesmo som. O volume
// de todos sai igual; quem diz quanto cada um toca é systems/audio/sound_bank.gd.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import { SR, bp, db, gain, hash, limit, loudness, lp, peak, resample, ring, samples, seed, wav } from './dsp.mjs';

import corpo from './receitas_corpo.mjs';
import interfaceSons from './receitas_interface.mjs';
import magias from './receitas_magias.mjs';
import mundo from './receitas_mundo.mjs';

const RECIPES = { ...magias, ...corpo, ...mundo, ...interfaceSons };
const OUT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../audio');
const TARGET = -14;     // volume comum, em dB como o ouvido sente
const CEILING = 0.89;

/** Acabamento: [corte do grave fundo em dB, até que frequência, reforço do meio].
 * Sem isso o grave come tudo, e em caixa pequena quase não sobra som. */
const FINISH = [
  ['ambiente/', -11, 130, 0.9],
  ['mundo/', -5, 90, 0.7],
  ['magia/', -4, 70, 0.9],
  ['transforma/', -4, 70, 0.8],
  ['estouro/', -3, 70, 0.8],
  ['zona/', -4, 80, 0.7],
  ['ataque/', -3, 80, 0.5],
];

function finish(x, id, loop) {
  const rule = FINISH.find(([start]) => id.startsWith(start));
  if (!rule) return x;
  const [, cut, edge, mid] = rule;
  const k = 1 - db(cut);
  const shape = (src) => {
    const low = lp(src, edge, 0.6), body = bp(src, 850, 0.45);
    return src.map((v, i) => v - k * low[i] + mid * body[i]);
  };
  return loop ? ring(x, shape) : shape(x);
}

/** Os últimos 12 ms descem a zero: som cortado no meio estala. */
function tail(x) {
  const n = Math.min(x.length, samples(0.012));
  for (let i = 0; i < n; i++) x[x.length - 1 - i] *= i / n;
  return x;
}

function render(id, take) {
  const recipe = RECIPES[id];
  seed(hash(`${id}#${take}`));
  const scene = recipe.make(take).trim();
  let ch = recipe.stereo ? [scene.l, scene.r] : [scene.l.map((v, i) => (v + scene.r[i]) * 0.5)];
  ch = ch.map((c) => finish(c, id, Boolean(recipe.loop)));
  if (!recipe.loop) ch = ch.map(tail);
  // no máximo 6 dB de limitador: mais que isso achata o golpe
  const loud = db(TARGET - loudness(ch));
  const most = (CEILING * db(6)) / Math.max(...ch.map(peak));
  ch = ch.map((c) => gain(c, Math.min(loud, most)));
  if (!recipe.loop || Math.max(...ch.map(peak)) > CEILING) ch = limit(ch, CEILING);
  const rate = recipe.rate || 32000;
  ch = ch.map((c) => resample(c, rate, Boolean(recipe.loop)));
  const top = Math.max(...ch.map(peak));  // mudar a taxa pode empinar um pico
  if (top > 0.95) ch = ch.map((c) => gain(c, 0.95 / top));
  const file = path.join(OUT, `${id}_${take + 1}.wav`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const data = wav(ch, rate, Boolean(recipe.loop));
  fs.writeFileSync(file, data);
  return { file: `${id}_${take + 1}`, time: scene.l.length / SR, bytes: data.length };
}

if (isMainThread) {
  const wanted = process.argv.slice(2);
  const jobs = [];
  for (const id of Object.keys(RECIPES)) {
    if (wanted.length && !wanted.some((w) => id.startsWith(w))) continue;
    for (let i = 0; i < (RECIPES[id].n || 1); i++) jobs.push([id, i]);
  }
  // os compridos primeiro, para nenhum sobrar sozinho no fim
  jobs.sort((a, b) => (RECIPES[b[0]].loop ? 1 : 0) - (RECIPES[a[0]].loop ? 1 : 0));
  const started = Date.now();
  let bytes = 0, time = 0, failed = 0, busy = 0;
  const next = (w) => {
    if (jobs.length) w.postMessage(jobs.shift());
    else {
      w.terminate();
      if (--busy === 0) {
        console.log(`${(bytes / 1e6).toFixed(1)} MB, ${time.toFixed(0)} s de som, ${((Date.now() - started) / 1000).toFixed(0)} s para gerar, ${failed} erro(s)`);
        process.exit(failed ? 1 : 0);
      }
    }
  };
  for (let i = 0; i < Math.min(jobs.length, Math.max(1, os.cpus().length - 3)); i++) {
    const w = new Worker(fileURLToPath(import.meta.url), { workerData: {} });
    busy++;
    w.on('message', (r) => {
      if (r.error) {
        failed++;
        console.log(`ERRO ${r.id}: ${r.error}`);
      } else {
        bytes += r.bytes;
        time += r.time;
      }
      next(w);
    });
    next(w);
  }
  if (!busy) console.log('Nenhuma receita com esse nome.');
} else {
  void workerData;
  parentPort.on('message', ([id, take]) => {
    try {
      parentPort.postMessage(render(id, take));
    } catch (e) {
      parentPort.postMessage({ id, error: e.stack });
    }
  });
}
