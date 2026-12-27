// Pinta os ícones das habilidades e as molduras da barra.
//   node tools/icones/pintar.mjs [nomes...] [--folha <prova.png>]
// Escreve art/icones/<id>.png (192x192) e art/icones/moldura_<tema>.png (288x336): o dobro do
// tamanho na tela, para continuarem nítidos em telas maiores. Sem nomes, refaz todos.
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { Worker, isMainThread, workerData, parentPort } from "node:worker_threads";
import { cpus } from "node:os";
import { Tela, png } from "./tinta.mjs";
import { ICONS } from "./icones.mjs";
import { FRAMES } from "./molduras.mjs";

const OUT = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "art", "icones");
const all = { ...ICONS, ...Object.fromEntries(Object.entries(FRAMES).map(([k, f]) => ["moldura_" + k, f])) };

if (!isMainThread) {
  for (const id of workerData) {
    const rim = id.startsWith("moldura_"), T = rim ? new Tela(144, 168) : new Tela(); all[id](T);
    const pic = T.develop(rim ? { bloom: 0.22, contrast: 1.06 } : {}); writeFileSync(join(OUT, id + ".png"), png(pic)); parentPort.postMessage({ id, ...pic });
  }
} else {
  const args = process.argv.slice(2), at = args.indexOf("--folha"), sheet = at < 0 ? null : args.splice(at, 2)[1];
  const ids = args.length ? args : Object.keys(all), lost = ids.filter((id) => !all[id]); if (lost.length) { console.error("não existe: " + lost.join(", ")); process.exit(1); }
  mkdirSync(OUT, { recursive: true }); const t = Date.now(), done = {}, n = Math.min(ids.length, Math.max(1, Math.min(8, cpus().length - 2)));
  await Promise.all([...Array(n).keys()].map((k) => new Promise((ok, bad) => { const w = new Worker(new URL(import.meta.url), { workerData: ids.filter((_, i) => i % n === k) }); w.on("message", (m) => (done[m.id] = m)); w.on("error", bad); w.on("exit", ok); })));
  console.log(`${ids.length} pintados em ${((Date.now() - t) / 1000).toFixed(1)} s`);
  if (sheet) { // tudo lado a lado, no tamanho do arquivo e, embaixo, no da tela
    const cols = Math.min(5, ids.length), cw = Math.max(...ids.map((i) => done[i].w)) + 8, ch = Math.max(...ids.map((i) => done[i].h)) + 8, W = cw * cols, H = ch * Math.ceil(ids.length / cols), px = new Uint8Array(W * H * 4);
    for (let i = 0; i < W * H; i++) px.set([34, 26, 46, 255], i * 4);
    ids.forEach((id, k) => { const p = done[id], X = (k % cols) * cw + 4, Y = Math.floor(k / cols) * ch + 4; for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const s = (y * p.w + x) * 4, d = ((Y + y) * W + X + x) * 4, a = p.px[s + 3] / 255; for (let c = 0; c < 3; c++) px[d + c] = p.px[s + c] * a + px[d + c] * (1 - a); } });
    writeFileSync(sheet, png({ w: W, h: H, px }));
  }
}
