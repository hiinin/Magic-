// Monta um GIF animado com os quadros crus do tools/drag_gif.gd, ampliando
// sem suavizar.   node tools/make_gif.js <quadros.raw> <saida.gif> [escala] [atraso]
const fs = require('fs');

const [input, output, scaleArg, delayArg] = process.argv.slice(2);
const SCALE = Number(scaleArg || 5);
const DELAY = Number(delayArg || 9); // centésimos de segundo por quadro
const raw = fs.readFileSync(input);
const w = raw.readUInt32LE(0), h = raw.readUInt32LE(4), count = raw.readUInt32LE(8);
const size = w * h * 3;
const frame = (i) => raw.subarray(12 + i * size, 12 + (i + 1) * size);

// paleta: as 255 cores mais usadas (o índice 255 fica para "não mudou")
const key = (f, p) => ((f[p] >> 2) << 12) | ((f[p + 1] >> 2) << 6) | (f[p + 2] >> 2);
const seen = new Map();
for (let i = 0; i < count; i++) {
  const f = frame(i);
  for (let p = 0; p < size; p += 3) {
    let e = seen.get(key(f, p));
    if (!e) seen.set(key(f, p), (e = [0, 0, 0, 0]));
    e[0]++; e[1] += f[p]; e[2] += f[p + 1]; e[3] += f[p + 2];
  }
}
const sorted = [...seen.entries()].sort((a, b) => b[1][0] - a[1][0]);
const palette = sorted.slice(0, 255).map(([, e]) => [e[1] / e[0], e[2] / e[0], e[3] / e[0]].map(Math.round));
// as cores raras (brasas, faíscas, cristal) ganham vaga se forem muito diferentes
const dist = (a, b) => 2 * (a[0] - b[0]) ** 2 + 4 * (a[1] - b[1]) ** 2 + 3 * (a[2] - b[2]) ** 2;
const nearest = (c) => palette.reduce((best, p, i) => (dist(c, p) < dist(c, palette[best]) ? i : best), 0);
let victim = 254;
for (const [, e] of sorted.slice(255)) {
  const c = [e[1] / e[0], e[2] / e[0], e[3] / e[0]].map(Math.round);
  if (victim > 190 && dist(c, palette[nearest(c)]) > 9000) palette[victim--] = c;
}
const lookup = new Map();
for (const [k, e] of sorted) lookup.set(k, nearest([e[1] / e[0], e[2] / e[0], e[3] / e[0]]));

function lzw(pixels) {
  const out = [];
  let bits = 0, nbits = 0, codeSize = 9, next = 258;
  const table = new Map();
  const emit = (code) => {
    bits |= code << nbits;
    nbits += codeSize;
    while (nbits >= 8) { out.push(bits & 255); bits >>>= 8; nbits -= 8; }
  };
  emit(256);
  let cur = pixels[0];
  for (let i = 1; i < pixels.length; i++) {
    const k = pixels[i];
    const found = table.get((cur << 8) | k);
    if (found !== undefined) { cur = found; continue; }
    emit(cur);
    if (next === 4096) {
      emit(256);
      next = 258; codeSize = 9; table.clear();
    } else {
      if (next >= 1 << codeSize) codeSize++;
      table.set((cur << 8) | k, next++);
    }
    cur = k;
  }
  emit(cur);
  emit(257);
  if (nbits > 0) out.push(bits & 255);
  const blocks = [8];
  for (let i = 0; i < out.length; i += 255) {
    const part = out.slice(i, i + 255);
    blocks.push(part.length, ...part);
  }
  blocks.push(0);
  return Buffer.from(blocks);
}

const W = w * SCALE, H = h * SCALE;
const u16 = (v) => [v & 255, v >> 8];
const chunks = [Buffer.from('GIF89a'), Buffer.from([...u16(W), ...u16(H), 0xf7, 0, 0])];
const table = Buffer.alloc(768);
palette.forEach((c, i) => table.set(c, i * 3));
chunks.push(table, Buffer.from([0x21, 0xff, 11]), Buffer.from('NETSCAPE2.0'), Buffer.from([3, 1, 0, 0, 0]));
let prev = null;
for (let i = 0; i < count; i++) {
  const f = frame(i);
  const now = new Uint8Array(w * h);
  for (let p = 0; p < w * h; p++) now[p] = lookup.get(key(f, p * 3));
  const big = new Uint8Array(W * H);
  for (let y = 0; y < H; y++)
    for (let x = 0; x < W; x++) {
      const p = ((y / SCALE) | 0) * w + ((x / SCALE) | 0);
      big[y * W + x] = prev && prev[p] === now[p] ? 255 : now[p];
    }
  const delay = i === count - 1 ? 90 : DELAY; // para um instante no fim
  chunks.push(Buffer.from([0x21, 0xf9, 4, 0x05, ...u16(delay), 255, 0]));
  chunks.push(Buffer.from([0x2c, 0, 0, 0, 0, ...u16(W), ...u16(H), 0]), lzw(big));
  prev = now;
}
chunks.push(Buffer.from([0x3b]));
fs.writeFileSync(output, Buffer.concat(chunks));
console.log('gif', output, W + 'x' + H, count, 'quadros', fs.statSync(output).size, 'bytes');
