// Gera as folhas de animação dos efeitos com o PixelFX (https://github.com/patch-gg/pixelfx, licença MIT).
//
//   git clone https://github.com/patch-gg/pixelfx <pasta>
//   node tools/pixelfx/make_sheets.mjs <pasta> [--only nome,nome*] [--preview <pasta das provas>]
//
// Escreve art/fx/<nome>.png e systems/fx/sheet_table.gd (medidas de cada folha; não edite à mão).
// Em cada PNG, a metade de cima são as cores e a de baixo é a luz, que o shader soma por cima.
// O PixelFX não precisa estar no projeto: só é usado aqui, na hora de gerar.

import { mkdirSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { RECIPES } from "./recipes.mjs";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const args = process.argv.slice(2), flag = (name) => { const i = args.indexOf(name); return i < 0 ? null : args[i + 1]; };
const source = args[0] && !args[0].startsWith("--") ? resolve(args[0]) : null;
if (!source || !existsSync(join(source, "src", "core", "index.js"))) {
  console.error("Passe a pasta do PixelFX: node tools/pixelfx/make_sheets.mjs <pasta> [--only nome] [--preview <pasta>]");
  process.exit(1);
}
const load = (path) => import(pathToFileURL(join(source, path)).href);
const core = await load("src/core/index.js"), tools = await load("tools/lib/fxlib.mjs"), { encodePNG } = await load("tools/lib/png.mjs");
const lib = { core, fire: await load("src/fx/fire/_lib.js"), bolt: await load("src/fx/lightning/_lib.js"), ice: await load("src/fx/ice/_lib.js"), shot: await load("src/fx/projectiles/_lib.js") };

const only = (flag("--only") ?? "").split(",").filter(Boolean).map((s) => new RegExp("^" + s.replaceAll("*", ".*") + "$"));
const preview = flag("--preview");
const MAX_SIDE = 2048;

/** Apaga a luz aos poucos na beirada, para o brilho não terminar numa linha reta. */
function fadeEdges(frame, mode, E = 7) {
  if (mode === "none") return;
  const { w, h, light: L } = frame;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const e = Math.min(x, w - 1 - x, h - 1 - y, mode === "sides" ? E : y);
    if (e >= E) continue;
    const i = y * w + x, l = L[i], u = (e + 0.5) / E, k = u * u * (3 - 2 * u);
    if (l & 0xffffff) L[i] = (l & 0xff000000) | Math.round((l & 255) * k) | (Math.round(((l >>> 8) & 255) * k) << 8) | (Math.round(((l >>> 16) & 255) * k) << 16);
  }
}

async function effectOf(recipe, seed) {
  const options = { ...recipe.options, ...(seed === undefined ? {} : { seed }) };
  if (!recipe.stock) {
    const fx = recipe.make(lib, options);
    return { meta: { duration: fx.duration, loop: fx.loop, size: fx.size, origin: fx.origin, edge: fx.edge, hold: fx.hold }, mod: { meta: { duration: fx.duration, loop: fx.loop }, draw: fx.draw, create: fx.create }, options: {} };
  }
  const { mod, meta } = await tools.loadEffect(recipe.stock);
  return { meta: { ...meta, size: recipe.size_ ?? meta.size, origin: recipe.origin ?? meta.origin }, mod, options };
}

/** Desenha todos os quadros: { w, h, origin, frames: [{ color, light }] }. */
function render({ meta, mod, options }, fps) {
  const [w, h] = meta.size, [x, y] = meta.origin, frame = core.createFrame(w, h), frames = [];
  const inst = core.createFx(mod, { x, y, ...options });
  // efeitos de uma vez só são vistos no meio de cada quadro, para o primeiro já ter desenho
  const count = meta.loop ? Math.round(meta.duration * fps) : Math.floor(meta.duration * fps + 1e-6);
  if (!meta.loop) inst.update(0.4 / fps);
  for (let i = 0; i < count; i++) {
    if (i > 0) inst.update(1 / fps);
    core.clearFrame(frame);
    inst.draw(frame);
    fadeEdges(frame, meta.edge);
    frames.push({ color: frame.color.slice(), light: frame.light.slice() });
  }
  return { w, h, origin: [x, y], frames };
}

/** Menor retângulo que guarda tudo o que foi desenhado em todos os quadros. */
function bounds(shots) {
  const { w, h } = shots[0];
  let x0 = w, y0 = h, x1 = -1, y1 = -1;
  for (const shot of shots) for (const { color, light } of shot.frames) for (let i = 0; i < w * h; i++) {
    const l = light[i];
    if (!(color[i] >>> 24) && Math.max(l & 255, (l >>> 8) & 255, (l >>> 16) & 255) < 5) continue;
    const x = i % w, y = (i / w) | 0;
    if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
  }
  return { x0, y0, w: x1 - x0 + 1, h: y1 - y0 + 1 };
}

const table = [];
let bytes = 0, texels = 0;
for (const recipe of RECIPES) {
  const seeds = recipe.seeds ?? [undefined], shots = [], fps = recipe.fps;
  let meta;
  for (const seed of seeds) {
    const fx = await effectOf(recipe, seed);
    meta = fx.meta;
    shots.push(render(fx, fps));
  }
  const tile = meta.edge === "none", box = tile ? { x0: 0, y0: 0, w: shots[0].w, h: shots[0].h } : bounds(shots);
  const frames = shots.flatMap((s) => s.frames), per = shots[0].frames.length, n = frames.length;
  let cols = Math.max(1, Math.min(n, Math.round(Math.sqrt((n * box.h * 2) / box.w)), Math.floor(MAX_SIDE / box.w)));
  while (Math.ceil(n / cols) * box.h * 2 > MAX_SIDE * 2) cols++;
  const rows = Math.ceil(n / cols), W = cols * box.w, H = rows * box.h * 2, out = new Uint32Array(W * H);
  frames.forEach(({ color, light }, i) => {
    const px = (i % cols) * box.w, py = Math.floor(i / cols) * box.h;
    for (let y = 0; y < box.h; y++) for (let x = 0; x < box.w; x++) {
      const s = (y + box.y0) * shots[0].w + x + box.x0;
      out[(py + y) * W + px + x] = color[s];
      out[(py + y + rows * box.h) * W + px + x] = ((light[s] & 0xffffff) | 0xff000000) >>> 0;
    }
  });
  const origin = [shots[0].origin[0] - box.x0, shots[0].origin[1] - box.y0];
  const hold = meta.hold ? meta.hold.map((t) => Math.round(t * fps)) : [0, 0];
  table.push({ name: recipe.name, family: recipe.family ?? recipe.name, size: recipe.size ?? 0, cell: [box.w, box.h], origin, cols, rows, frames: per, versions: seeds.length, fps, loop: !!meta.loop, hold });
  texels += W * H;
  if (only.length && !only.some((re) => re.test(recipe.name))) continue;
  const png = encodePNG(W, H, new Uint8Array(out.buffer));
  mkdirSync(join(ROOT, "art", "fx"), { recursive: true });
  writeFileSync(join(ROOT, "art", "fx", `${recipe.name}.png`), png);
  importSettings(recipe.name);
  bytes += png.length;
  console.log(`${recipe.name.padEnd(20)} ${String(box.w).padStart(4)}x${String(box.h).padEnd(4)} ${String(per).padStart(3)} quadros x${seeds.length}  ${W}x${H}  ${(png.length / 1024).toFixed(0)} KB`);
  if (preview) proof(recipe.name, frames, shots[0], box, origin, per);
}
console.log(`total: ${(bytes / 1048576).toFixed(1)} MB em disco, ${((texels * 4) / 1048576).toFixed(0)} MB na placa de vídeo`);

/**
 * Deixa a folha sem compressão e sem mipmaps. detect_3d desligado: senão o editor troca a folha por uma
 * versão comprimida, borrada, na primeira vez que ela aparece no mundo 3D.
 */
function importSettings(name) {
  const file = join(ROOT, "art", "fx", `${name}.png.import`);
  if (existsSync(file)) return;
  writeFileSync(file, `[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://art/fx/${name}.png"

[params]

compress/mode=0
mipmaps/generate=false
process/fix_alpha_border=false
detect_3d/compress_to=0
`);
}

/** Prova: os quadros lado a lado sobre a cor do chão do jogo. */
function proof(name, frames, shot, box, origin, per) {
  const FLOOR = 0xff3a4a38, k = box.w > 170 ? 1 : box.w > 90 ? 2 : 3, pick = tools.pickFrames(per, 12), pad = 6;
  const cols = Math.max(1, Math.min(pick.length, Math.floor(1580 / (box.w * k + pad)))), rows = Math.ceil(pick.length / cols);
  const img = tools.canvas(pad + cols * (box.w * k + pad), pad + rows * (box.h * k + pad), [24, 24, 28, 255]);
  pick.forEach((f, j) => {
    const cell = core.createFrame(box.w, box.h), src = frames[f];
    for (let y = 0; y < box.h; y++) for (let x = 0; x < box.w; x++) {
      const s = (y + box.y0) * shot.w + x + box.x0, d = y * box.w + x;
      cell.color[d] = src.color[s];
      cell.light[d] = src.light[s];
    }
    const rgba = core.composite(cell, new Uint8ClampedArray(box.w * box.h * 4), FLOOR);
    img.paste(tools.upscale(rgba, box.w, box.h, k), box.w * k, box.h * k, pad + (j % cols) * (box.w * k + pad), pad + Math.floor(j / cols) * (box.h * k + pad));
  });
  mkdirSync(resolve(preview), { recursive: true });
  writeFileSync(join(resolve(preview), `${name}.png`), img.png());
}

const vec = ([x, y]) => `Vector2i(${x}, ${y})`;
const row = (t) => `\t&"${t.name}": {"texture": preload("res://art/fx/${t.name}.png"), "family": &"${t.family}", "size": ${t.size}, "cell": ${vec(t.cell)}, "origin": ${vec(t.origin)}, "cols": ${t.cols}, "rows": ${t.rows}, "frames": ${t.frames}, "versions": ${t.versions}, "fps": ${t.fps.toFixed(1)}, "loop": ${t.loop}, "hold": ${vec(t.hold)}},`;
writeFileSync(join(ROOT, "systems", "fx", "sheet_table.gd"), `class_name SheetTable
## Medidas das folhas de animação de art/fx. ARQUIVO GERADO por tools/pixelfx/make_sheets.mjs: não edite à mão.
##
## cell: tamanho do quadro; origin: ponto do quadro que fica na posição do efeito; size: raio, altura ou
## alcance desenhado, em pixels; versions: versões diferentes na mesma folha; hold: quadros [de, até) que
## repetem enquanto o efeito dura (os cristais, que brotam, ficam e quebram).

const SHEETS := {
${table.map(row).join("\n")}
}
`);
