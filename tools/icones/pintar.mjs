// Desenha os ícones das habilidades e as molduras da barra, em pixel art.
//   node tools/icones/pintar.mjs [nomes...] [--folha <prova.png>]
// Escreve art/icones/<id>.png (32x32) e as peças de molduras.mjs, cada uma no seu tamanho:
// moldura_, retrato_ e barra_<tema>, numeros, liquido_vida e liquido_mana. Sem nomes, refaz todos. A folha de prova sai 6 vezes maior.
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { Grade, enlarge, png } from "./pixel.mjs";
import { ICONS } from "./icones.mjs";
import { PIECES } from "./molduras.mjs";

const OUT = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "art", "icones");
const all = { ...ICONS, ...PIECES };

const args = process.argv.slice(2), at = args.indexOf("--folha"), sheet = at < 0 ? null : args.splice(at, 2)[1];
const ids = args.length ? args : Object.keys(all), lost = ids.filter((id) => !all[id]); if (lost.length) { console.error("não existe: " + lost.join(", ")); process.exit(1); }
mkdirSync(OUT, { recursive: true }); const done = {};
for (const id of ids) {
  const piece = PIECES[id], T = piece ? new Grade(piece[0], piece[1]) : new Grade();
  if (piece) piece[2](T); else { ICONS[id](T); T.window(); }
  done[id] = T.picture(); writeFileSync(join(OUT, id + ".png"), png(done[id]));
}
console.log(`${ids.length} desenhados`);
if (sheet) { // tudo lado a lado
  for (const m of Object.values(done)) Object.assign(m, enlarge(m, 6));
  const cols = Math.min(5, ids.length), cw = Math.max(...ids.map((i) => done[i].w)) + 8, ch = Math.max(...ids.map((i) => done[i].h)) + 8, W = cw * cols, H = ch * Math.ceil(ids.length / cols), px = new Uint8Array(W * H * 4);
  for (let i = 0; i < W * H; i++) px.set([34, 26, 46, 255], i * 4);
  ids.forEach((id, k) => { const p = done[id], X = (k % cols) * cw + 4, Y = Math.floor(k / cols) * ch + 4; for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const s = (y * p.w + x) * 4, d = ((Y + y) * W + X + x) * 4, a = p.px[s + 3] / 255; for (let c = 0; c < 3; c++) px[d + c] = p.px[s + c] * a + px[d + c] * (1 - a); } });
  writeFileSync(sheet, png({ w: W, h: H, px }));
}
