// Redesenha o E maiúsculo da Jacquard, a letra do jogo. Na fonte original ele é redondo e
// se confunde com o C; aqui ele tem haste reta e três braços, no mesmo traço das outras
// letras. Só o E muda (e os acentuados: É, Ê...).
//
//   node tools/fontes/letra_e.mjs
//
// Cada linha do desenho é uma fileira de pixels da fonte, de cima para baixo. Para mudar a
// letra, mexa no desenho e rode de novo. A licença (OFL) permite a mudança e continua
// valendo: art/fontes/LICENCA-jacquard.txt.
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const FONTS = path.join(path.dirname(fileURLToPath(import.meta.url)), '../../art/fontes');
const DRAWINGS = {
  // teclas, textos e números
  'Jacquard12-Regular.ttf': { pixel: 60, rows: `
.########.#
#.########.
..##....#..
..##.......
..##..#....
#######....
..#####....
..##..#....
..##.......
..##......#
.#########.
#.#######..` },
  // títulos
  'Jacquard24-Regular.ttf': { pixel: 30, rows: `
...##############....#
..################..##
.##.#################.
.#...################.
.....####.......#####.
.....####.........###.
.....####..........##.
.....####...........#.
.....####......#......
.....####.....##......
...######....###......
.###############......
################......
...######....###......
.....####.....##......
.....####......#......
.....####.............
.....####...........#.
.....####..........##.
.....####.........###.
.....####.......#####.
...###################
..###################.
.##..###############..
.#....#############...` },
};

/** Troca o E da fonte pelo desenho e devolve o arquivo novo e as letras que mudaram. */
function redraw(bytes, pixel, rows) {
  const font = read(bytes);
  const drawing = new Set();
  rows.forEach((row, i) => [...row].forEach((c, x) => c === '#' && drawing.add(`${x + 1},${rows.length - 1 - i}`)));
  const old = pixels(font, font.glyphOf(0x45), pixel);
  const changed = [];
  for (const [code, glyph] of font.codes) {
    if (String.fromCodePoint(code).normalize('NFD')[0] !== 'E') continue;
    // o que não é do E antigo é o acento: fica
    const now = pixels(font, glyph, pixel);
    for (const p of old) now.delete(p);
    for (const p of drawing) now.add(p);
    font.glyphs[glyph] = encode(trace(now), pixel);
    // a margem da esquerda acompanha o desenho; a largura da letra não muda
    font.tables.get('hmtx').writeInt16BE(font.glyphs[glyph].readInt16BE(2), glyph * 4 + 2);
    changed.push(String.fromCodePoint(code));
  }
  return { bytes: write(font), changed };
}

// ---------------------------------------------------------------- desenho

/** Os pixels de uma letra, como "coluna,fileira" (a fileira 0 é a da base). */
function pixels(font, glyph, pixel) {
  const loops = outline(font.glyphs[glyph]);
  const all = loops.flat();
  const out = new Set();
  if (!all.length) return out;
  const min = (k) => Math.floor(Math.min(...all.map((p) => p[k])) / pixel);
  const max = (k) => Math.ceil(Math.max(...all.map((p) => p[k])) / pixel);
  for (let y = min(1); y < max(1); y++) for (let x = min(0); x < max(0); x++) {
    if (inside(loops, (x + 0.5) * pixel, (y + 0.5) * pixel)) out.add(`${x},${y}`);
  }
  return out;
}

function inside(loops, x, y) {
  let turns = 0;
  for (const loop of loops) loop.forEach(([x1, y1], i) => {
    const [x2, y2] = loop[(i + 1) % loop.length];
    if ((y1 <= y) !== (y2 <= y) && x < x1 + ((y - y1) * (x2 - x1)) / (y2 - y1)) turns += y2 > y1 ? 1 : -1;
  });
  return turns !== 0;
}

/** Contorno dos pixels, no sentido do relógio. Os que só se tocam na ponta ficam separados. */
function trace(set) {
  const edges = new Map();
  const add = (from, to) => edges.set(from, [...(edges.get(from) || []), to]);
  for (const p of set) {
    const [x, y] = p.split(',').map(Number);
    if (!set.has(`${x},${y + 1}`)) add(`${x},${y + 1}`, [x + 1, y + 1]);
    if (!set.has(`${x + 1},${y}`)) add(`${x + 1},${y + 1}`, [x + 1, y]);
    if (!set.has(`${x},${y - 1}`)) add(`${x + 1},${y}`, [x, y]);
    if (!set.has(`${x - 1},${y}`)) add(`${x},${y}`, [x, y + 1]);
  }
  const loops = [];
  while (edges.size) {
    const start = edges.keys().next().value;
    const loop = [];
    let at = start.split(',').map(Number);
    let way = null;
    do {
      const list = edges.get(at.join());
      // na encruzilhada, vira para a direita: continua no mesmo pixel
      const pick = way && list.length > 1
        ? list.findIndex(([x, y]) => x - at[0] === way[1] && y - at[1] === -way[0]) : 0;
      const [next] = list.splice(Math.max(pick, 0), 1);
      if (!list.length) edges.delete(at.join());
      const step = [next[0] - at[0], next[1] - at[1]];
      if (!way || way[0] !== step[0] || way[1] !== step[1]) loop.push(at);
      [at, way] = [next, step];
    } while (at.join() !== start);
    const [a, b] = [loop[0], loop[1]];
    if (way[0] === Math.sign(b[0] - a[0]) && way[1] === Math.sign(b[1] - a[1])) loop.shift();
    loops.push(loop);
  }
  return loops;
}

// ---------------------------------------------------------------- arquivo TrueType

function read(b) {
  const tables = new Map();
  for (let i = 0; i < b.readUInt16BE(4); i++) {
    const at = 12 + i * 16;
    const from = b.readUInt32BE(at + 8);
    tables.set(b.toString('latin1', at, at + 4), Buffer.from(b.subarray(from, from + b.readUInt32BE(at + 12))));
  }
  const [loca, glyf] = [tables.get('loca'), tables.get('glyf')];
  const long = tables.get('head').readInt16BE(50) === 1;
  const spot = (g) => (long ? loca.readUInt32BE(g * 4) : loca.readUInt16BE(g * 2) * 2);
  const glyphs = [];
  for (let g = 0; g < tables.get('maxp').readUInt16BE(4); g++) glyphs.push(glyf.subarray(spot(g), spot(g + 1)));
  const codes = characters(tables.get('cmap'));
  return { flavor: b.readUInt32BE(0), tables, glyphs, codes, long, glyphOf: (code) => codes.get(code) };
}

/** Código de cada letra -> número do desenho dela (tabela cmap, formato 4). */
function characters(cmap) {
  const codes = new Map();
  for (let i = 0; i < cmap.readUInt16BE(2); i++) {
    const t = cmap.subarray(cmap.readUInt32BE(4 + i * 8 + 4));
    if (t.readUInt16BE(0) !== 4) continue;
    const n = t.readUInt16BE(6);
    for (let k = 0; k < n; k += 2) {
      const [end, start] = [t.readUInt16BE(14 + k), t.readUInt16BE(16 + n + k)];
      const [delta, offset] = [t.readUInt16BE(16 + n * 2 + k), t.readUInt16BE(16 + n * 3 + k)];
      for (let c = start; c <= end && c !== 0xffff; c++) {
        const g = offset ? t.readUInt16BE(16 + n * 3 + k + offset + (c - start) * 2) : c;
        if (g) codes.set(c, (g + delta) & 0xffff);
      }
    }
  }
  return codes;
}

function outline(g) {
  if (!g.length) return [];
  const count = g.readInt16BE(0);
  if (count < 0) throw new Error('letra composta: não era para ter');
  const ends = Array.from({ length: count }, (_, i) => g.readUInt16BE(10 + i * 2));
  let p = 10 + count * 2;
  p += 2 + g.readUInt16BE(p);
  const flags = [];
  while (flags.length <= ends[count - 1]) {
    const f = g[p++];
    flags.push(f);
    if (f & 8) for (let r = g[p++]; r > 0; r--) flags.push(f);
  }
  const axis = (short, same) => {
    let v = 0;
    return flags.map((f) => {
      if (f & short) v += f & same ? g[p++] : -g[p++];
      else if (!(f & same)) { v += g.readInt16BE(p); p += 2; }
      return v;
    });
  };
  const xs = axis(2, 16);
  const ys = axis(4, 32);
  return ends.map((end, i) => xs.slice(i ? ends[i - 1] + 1 : 0, end + 1).map((x, k) => [x, ys[(i ? ends[i - 1] + 1 : 0) + k]]));
}

/** Completa com zeros até um múltiplo de 4 bytes, como o formato pede. */
const fill = (b) => Buffer.concat([b, Buffer.alloc((4 - (b.length % 4)) % 4)]);

function encode(loops, pixel) {
  const all = loops.flat().map(([x, y]) => [x * pixel, y * pixel]);
  const word = (v) => { const b = Buffer.alloc(2); b.writeInt16BE(v); return b; };
  const [xs, ys] = [all.map((p) => p[0]), all.map((p) => p[1])];
  let last = -1;
  const ends = loops.map((l) => word((last += l.length)));
  const steps = (list) => list.map((v, i) => word(v - (i ? list[i - 1] : 0)));
  const b = Buffer.concat([word(loops.length), word(Math.min(...xs)), word(Math.min(...ys)), word(Math.max(...xs)), word(Math.max(...ys)),
    ...ends, word(0), Buffer.alloc(all.length, 1), ...steps(xs), ...steps(ys)]);
  return fill(b);
}

function write(font) {
  const { tables, glyphs, long } = font;
  const loca = Buffer.alloc((glyphs.length + 1) * (long ? 4 : 2));
  const maxp = tables.get('maxp');
  let at = 0;
  glyphs.forEach((g, i) => {
    if (long) loca.writeUInt32BE(at, i * 4); else loca.writeUInt16BE(at / 2, i * 2);
    at += g.length;
    if (g.length && g.readInt16BE(0) > 0) {
      const count = g.readInt16BE(0);
      maxp.writeUInt16BE(Math.max(maxp.readUInt16BE(6), g.readUInt16BE(8 + count * 2) + 1), 6);
      maxp.writeUInt16BE(Math.max(maxp.readUInt16BE(8), count), 8);
    }
  });
  if (long) loca.writeUInt32BE(at, glyphs.length * 4); else loca.writeUInt16BE(at / 2, glyphs.length * 2);
  tables.set('loca', loca).set('glyf', Buffer.concat(glyphs));
  tables.get('head').writeUInt32BE(0, 8);

  const sum = (b) => {
    const full = fill(b);
    let total = 0;
    for (let i = 0; i < full.length; i += 4) total = (total + full.readUInt32BE(i)) >>> 0;
    return total;
  };
  const names = [...tables.keys()].sort();
  const header = Buffer.alloc(12 + names.length * 16);
  const power = Math.floor(Math.log2(names.length));
  header.writeUInt32BE(font.flavor, 0);
  [names.length, 16 << power, power, names.length * 16 - (16 << power)].forEach((v, i) => header.writeUInt16BE(v, 4 + i * 2));
  const parts = [header];
  let from = header.length;
  let head = 0;
  names.forEach((name, i) => {
    const t = tables.get(name);
    if (name === 'head') head = from;
    header.write(name, 12 + i * 16, 'latin1');
    [sum(t), from, t.length].forEach((v, k) => header.writeUInt32BE(v, 16 + i * 16 + k * 4));
    parts.push(fill(t));
    from += fill(t).length;
  });
  const out = Buffer.concat(parts);
  out.writeUInt32BE((0xb1b0afba - sum(out)) >>> 0, head + 8);
  return out;
}

for (const [file, { pixel, rows }] of Object.entries(DRAWINGS)) {
  const place = path.join(FONTS, file);
  const { bytes, changed } = redraw(fs.readFileSync(place), pixel, rows.trim().split('\n'));
  fs.writeFileSync(place, bytes);
  console.log(file, changed.join(' '));
}
