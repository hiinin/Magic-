// Desenha os sprites dos inimigos básicos, pixel a pixel, em blocos de cor.
//   node tools/draw_sprites.js            (gera art/enemies/*.png)
//
// Direção: fantasia sombria, nada de bicho fofo. Cores apagadas, silhueta
// pontuda, nenhum olho grande (no máximo uma brasa no fundo da órbita).
// Marca do magic!: a caverna foi tomada por um cristal doente, e todo inimigo
// tem uma lasca lilás cravada.
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const OUT = '#0d0710';
const CRYSTAL = ['#33155a', '#6a2ea8', '#a862e6', '#e2c4ff'];

// ---------------------------------------------------------------- pincel

class Sprite {
  // s = escala: o forte é redesenhado maior, sem esticar pixel
  constructor(w, h, s = 1) {
    this.s = s;
    this.w = Math.round(w * s);
    this.h = Math.round(h * s);
    this.px = new Array(this.w * this.h).fill(null);
  }
  get(x, y) { return x < 0 || y < 0 || x >= this.w || y >= this.h ? null : this.px[y * this.w + x]; }
  set(x, y, c) { if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.px[y * this.w + x] = c; }
  // percorre o centro de cada pixel em coordenadas do desenho (sem escala)
  each(fn) {
    for (let y = 0; y < this.h; y++)
      for (let x = 0; x < this.w; x++) fn(x, y, (x + 0.5) / this.s, (y + 0.5) / this.s);
  }
  // Uma "peça": desenha numa camada própria e cola com contorno onde ela
  // passa por cima de outra peça.
  part(fn, line = OUT) {
    const layer = new Sprite(1, 1, 1);
    Object.assign(layer, { s: this.s, w: this.w, h: this.h, px: new Array(this.w * this.h).fill(null) });
    fn(layer);
    if (line) {
      for (let y = 0; y < this.h; y++)
        for (let x = 0; x < this.w; x++) {
          if (layer.get(x, y) || !this.get(x, y)) continue;
          if (layer.get(x - 1, y) || layer.get(x + 1, y) || layer.get(x, y - 1) || layer.get(x, y + 1)) this.set(x, y, line);
        }
    }
    layer.px.forEach((c, i) => { if (c) this.px[i] = c; });
  }
  ell(cx, cy, rx, ry, c, when) {
    this.each((x, y, u, v) => {
      const dx = (u - cx) / rx, dy = (v - cy) / ry;
      if (dx * dx + dy * dy <= 1 && (!when || when(u, v, this.get(x, y)))) this.set(x, y, c);
    });
  }
  poly(pts, c, when) {
    this.each((x, y, u, v) => {
      let inside = false;
      for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
        const [xi, yi] = pts[i], [xj, yj] = pts[j];
        if ((yi > v) !== (yj > v) && u < ((xj - xi) * (v - yi)) / (yj - yi) + xi) inside = !inside;
      }
      if (inside && (!when || when(u, v, this.get(x, y)))) this.set(x, y, c);
    });
  }
  // retângulo em coordenadas do desenho
  box(x, y, w, h, c) {
    this.each((px, py, u, v) => { if (u >= x && u < x + w && v >= y && v < y + h) this.set(px, py, c); });
  }
  // linha com espessura (ossos, braços)
  line(x1, y1, x2, y2, r, c, when) {
    this.each((x, y, u, v) => {
      const dx = x2 - x1, dy = y2 - y1;
      const t = Math.max(0, Math.min(1, ((u - x1) * dx + (v - y1) * dy) / (dx * dx + dy * dy || 1)));
      const d = Math.hypot(u - x1 - dx * t, v - y1 - dy * t);
      if (d <= Math.max(r, 0.55 / this.s) && (!when || when(u, v, this.get(x, y)))) this.set(x, y, c);
    });
  }
  // pinta só onde já existe desenho (sombra, brilho, manchas)
  on() { return (u, v, cur) => cur !== null; }
  // sombra em bloco: tudo o que fica fora da elipse deslocada para a luz
  shade(cx, cy, rx, ry, c) {
    this.each((x, y, u, v) => {
      if (!this.get(x, y)) return;
      const dx = (u - cx) / rx, dy = (v - cy) / ry;
      if (dx * dx + dy * dy > 1) this.set(x, y, c);
    });
  }
  // espelha um desenho feito do lado esquerdo em volta de `mid`
  static mirror(mid, pts) { return pts.map(([x, y]) => [2 * mid - x, y]); }
  // cabeças e caveiras são desenhadas à mão, uma letra por pixel
  stamp(cx, top, rows, pal) {
    const col = Math.floor(cx * this.s) - Math.floor(rows[0].length / 2);
    const row = Math.round(top * this.s);
    rows.forEach((line, j) => [...line].forEach((ch, i) => { if (ch !== '.') this.set(col + i, row + j, pal[ch]); }));
  }
  // presa afinando até 1 px; dir 1 desce, -1 sobe
  fang(x, y, len, dir, c, shade) {
    const px = Math.round(x * this.s), py = Math.round(y * this.s), n = Math.max(2, Math.round(len * this.s));
    for (let j = 0; j < n; j++) {
      const w = n >= 6 ? (j < n * 0.25 ? 3 : j < n * 0.6 ? 2 : 1) : (j < n * 0.5 ? 2 : 1);
      for (let i = 0; i < w; i++) this.set(px - (w === 3 ? 1 : 0) + i, py + j * dir, i === w - 1 && w > 1 ? shade : c);
    }
  }
  // xadrez de 1 px: meio-tom sem inventar cor nova
  dither(cx, cy, rx, ry, c) {
    this.each((x, y, u, v) => {
      const dx = (u - cx) / rx, dy = (v - cy) / ry;
      if ((x + y) % 2 === 0 && dx * dx + dy * dy <= 1 && this.get(x, y) && this.get(x, y) !== OUT) this.set(x, y, c);
    });
  }
  // sujeira: pontinhos espalhados, sempre nos mesmos lugares
  grime(from, to, every) {
    this.each((x, y) => { if (this.get(x, y) === from && ((x * 73856093) ^ (y * 19349663)) % every === 0) this.set(x, y, to); });
  }
  outline(c = OUT) {
    const add = [];
    for (let y = 0; y < this.h; y++)
      for (let x = 0; x < this.w; x++)
        if (!this.get(x, y) && (this.get(x - 1, y) || this.get(x + 1, y) || this.get(x, y - 1) || this.get(x, y + 1))) add.push([x, y]);
    add.forEach(([x, y]) => this.set(x, y, c));
  }
}

function crystal(sp, x, y, h, w, lean, pal = CRYSTAL) {
  sp.part((l) => {
    const top = [x + lean, y - h];
    l.poly([[x - w, y - h * 0.35], top, [x + w, y - h * 0.3], [x + w * 0.6, y], [x - w * 0.6, y]], pal[1]);
    l.poly([top, [x + w, y - h * 0.3], [x + w * 0.6, y], [x + lean * 0.2, y]], pal[0]);
    l.line(x - w * 0.45, y - h * 0.35, top[0], top[1] + 1, 0.4, pal[2]);
    l.line(x - w * 0.45, y - h * 0.3, x - w * 0.35, y - 1, 0.4, pal[2]);
  });
  sp.box(x + lean * 0.7 - 0.5, y - h * 0.75, 1, 1, pal[3]);
}

// ---------------------------------------------------------------- slime
// Sem olhos: um lodo podre com uma bocarra, e os restos de quem ele engoliu.

function slime(strong) {
  const sp = new Sprite(42, 31, strong ? 1.15 : 0.86);
  const c = strong
    ? ['#1c0408', '#36080e', '#560c14', '#7a151a', '#a02a22', '#e07a62']
    : ['#0f1610', '#1d2a17', '#2f3d1c', '#475524', '#66752e', '#b9c46a'];
  const bone = strong ? '#b0706a' : '#8d9068';
  const boneDark = strong ? '#6a2c30' : '#545c38';
  crystal(sp, 29, 10, 9, 2.4, 3);
  sp.part((l) => {
    l.poly([[2, 29], [4, 26], [7, 23], [7, 17], [10, 13], [8, 9], [11, 8], [13, 11], [17, 7], [21, 8], [25, 5], [30, 8], [33, 13], [34, 18], [39, 22], [38, 24], [41, 28], [36, 30], [31, 28], [27, 30], [22, 29], [15, 30], [11, 28], [6, 30]], c[3]);
    l.shade(17, 14, 19, 17, c[2]);
    l.shade(19, 16, 23, 17.5, c[1]);
    l.ell(16, 13, 8, 4, c[4], l.on());
    l.ell(18, 15, 8, 4, c[3], l.on());
    // bolhas estouradas e veios
    for (const [x, y, r] of [[30, 15, 1.8], [33, 24, 1.3], [9, 21, 1.5], [22, 11, 1]]) {
      l.ell(x, y, r, r, c[1], l.on());
      l.ell(x + 0.4, y + 0.5, r * 0.55, r * 0.55, c[4], l.on());
    }
    l.line(7, 25, 11, 20, 0.5, c[1], l.on());
    l.line(35, 26, 31, 21, 0.5, c[1], l.on());
  });
  sp.dither(21, 30, 19, 3, c[0]);
  // o que sobrou de alguém: um osso comprido saindo do lodo e costelas
  sp.part((l) => {
    l.line(12, 15, 5, 7, 0.8, '#cfc7a2');
    l.ell(4.2, 5.6, 1.4, 1.4, '#cfc7a2');
    l.ell(3.4, 7.8, 1.4, 1.4, '#cfc7a2');
  });
  sp.line(12, 15, 15, 17.5, 0.7, boneDark, sp.on());
  sp.line(28, 13, 33, 16, 0.5, bone, sp.on());
  sp.line(33, 16, 34, 20, 0.5, boneDark, sp.on());
  sp.line(27, 16, 31, 19, 0.5, boneDark, sp.on());
  // bocarra rasgada
  sp.part((l) => {
    l.poly([[9, 19], [13, 17], [17, 20], [22, 17], [27, 19], [32, 16], [31, 22], [27, 26], [22, 27], [16, 27], [12, 24]], c[0]);
    l.ell(21, 23.5, 7, 2.6, '#2a050c', l.on());
  });
  // fios de gosma e dentes tortos (lascas de osso)
  sp.line(17, 20, 18, 26, 0.5, c[3]);
  sp.line(25.5, 19, 24, 26, 0.5, c[2]);
  for (const [x, y, len] of [[11.5, 18.5, 3], [16, 19.5, 6], [22.5, 18, 7], [27, 19, 3], [30.5, 17.5, 5]])
    sp.fang(x, y, len, 1, '#ddd5b0', '#8a8262');
  for (const [x, y, len] of [[13.5, 25, 3], [19.5, 26, 5], [25, 26, 2.5], [28.5, 24.5, 4]])
    sp.fang(x, y, len, -1, '#b4ac88', '#6c664c');
  // brilho molhado
  sp.line(10, 15, 12, 13, 0.5, c[5], sp.on());
  sp.line(18, 9, 21, 9.5, 0.5, c[5], sp.on());
  sp.box(27, 7, 1, 2, c[5]);
  sp.box(36, 25, 1, 1, c[5]);
  sp.box(9, 17, 1, 1, c[5]);
  sp.outline();
  return sp;
}

// ---------------------------------------------------------------- morcego
// Bicho esfolado: asas rasgadas, costelas e uma boca maior que a cara.

const BAT_HEAD = ['k...........k', 'kk.........kk', 'kmk.......kmk', 'kmmk.kkk.kmmk', '.kmmkbbbkmmk.', '..kbhbbbbbk..', '..kkkbbbkkk..',
  '..kRkkbkkRk..', '..kbbkkkbbk..', '..kkwkkkwkk..', '...kwkkkwk...', '...kkrrrkk...', '....kwkwk....'];
const BAT_HEAD_BIG = ['k...............k', 'kk.............kk', 'kmk...........kmk', 'kmmk.........kmmk', 'kmmmk.kkkkk.kmmmk', '.kmmmkbbbbbkmmmk.',
  '..kbhhbbbbbbbbk..', '..kkkbbbbbbbkkk..', '..kbkkkbbbkkkbk..', '..kkRRkkbkkRRkk..', '..kbkkkbkbkkkbk..', '...kbbkkkkkbbk...',
  '...kwkkkkkkkwk...', '...kwkwkkkwkwk...', '....kkrrrrrkk....', '.....kwkkkwk.....'];

function bat(strong) {
  const sp = new Sprite(54, 34, strong ? 1.08 : 0.84);
  const c = strong
    ? { dark: '#1c040a', mem: '#4a0a14', fold: '#300610', base: '#72141c', mid: '#4e0c16', light: '#a83028', bone: '#b0584c' }
    : { dark: '#120a12', mem: '#33182a', fold: '#1f0e1c', base: '#4a3440', mid: '#2e1e2a', light: '#76585c', bone: '#857072' };
  const mid = 27.5;
  const wing = [[24, 17], [20, 9], [14, 3], [10, 8], [4, 8], [0, 17], [3, 17], [1, 26], [6, 21], [6, 29], [11, 22], [13, 31], [15, 23], [19, 28], [20, 21], [24, 25]];
  for (const flip of [false, true]) {
    const X = (x) => (flip ? 2 * mid - x : x);
    sp.part((l) => {
      l.poly(flip ? Sprite.mirror(mid, wing) : wing, c.mem);
      l.poly([[X(14), 4], [X(1), 26], [X(6), 21], [X(9), 19]], c.fold, l.on());
      l.poly([[X(15), 6], [X(13), 31], [X(13), 22], [X(17), 16]], c.fold, l.on());
      // buracos na membrana
      l.ell(X(flip ? 8 : 5.5), flip ? 19 : 14, 1.4, 2.2, null);
      if (!flip) l.ell(X(16.5), 21, 1, 1.6, null);
      // braço e dedos
      l.line(X(24), 17, X(19), 9, 1.1, c.bone);
      l.line(X(19), 9, X(14), 4, 0.9, c.bone);
      l.line(X(14), 4, X(4), 8.5, 0.5, c.bone);
      l.line(X(4), 8.5, X(0.8), 16.5, 0.5, c.bone);
      l.line(X(14), 4, X(1.8), 24.5, 0.5, c.bone);
      l.line(X(14), 4, X(6.5), 27.5, 0.5, c.bone);
      l.line(X(15), 6, X(13), 29.5, 0.5, c.bone);
    });
    // garra do polegar
    sp.line(X(14), 3, X(11), 0.8, 0.5, '#cfc3ae');
    sp.line(X(19), 9, X(20), 5, 0.5, '#cfc3ae');
  }
  crystal(sp, 27.5, 9, 8, 2, 1);
  // corpo magro
  sp.part((l) => {
    l.poly([[22, 15], [33, 15], [32, 21], [30, 27], [28.5, 29], [26.5, 29], [25, 27], [23, 21]], c.base);
    l.shade(25, 17, 8, 11, c.mid);
    for (const y of [20, 22.5, 25]) {
      l.line(23.5, y - 0.5, 27, y + 0.8, 0.5, c.dark, l.on());
      l.line(31.5, y - 0.5, 28, y + 0.8, 0.5, c.dark, l.on());
      l.line(24, y - 1.4, 26.5, y - 0.4, 0.5, c.light, l.on());
    }
  });
  // pernas com garras
  for (const d of [-1, 1]) {
    const x = mid + d * 3;
    sp.line(x, 27, x + d * 1.5, 30.5, 0.5, c.bone);
    sp.line(x + d * 1.5, 30.5, x + d * 0.5, 32.5, 0.5, '#cfc3ae');
    sp.line(x + d * 1.5, 30.5, x + d * 3, 32, 0.5, '#cfc3ae');
  }
  const pal = { k: OUT, m: c.light, b: c.base, h: c.light, w: '#e4dcc4', r: '#7a1018', R: strong ? '#ffb02a' : '#ff3418' };
  sp.stamp(mid, strong ? 5.5 : 6, strong ? BAT_HEAD_BIG : BAT_HEAD, pal);
  sp.outline();
  return sp;
}

// ---------------------------------------------------------------- esqueleto
// Morto-vivo endemoniado: chifres, sobrancelha de osso cravada, presas,
// garras e um cutelo serrilhado levantado.

const SKULL = ['h.............h', 'bk...........kb', 'kbk.kkkkkkk.kbk', '.kbkbhhbbbbkbk.', '..kmbhbbbbbmk..', '..kkbbbdbbbkk..',
  '..kbkkbbbkkbk..', '..kkkkkbkkkkk..', '..kkkRkbkRkkk..', '..kmkkbbbkkmk..', '...kmbkkkbmk...', '...kkhkhkhkk...',
  '...mkkkkkkkm...', '....mhkkkhm....', '.....mbbbm.....'];
const SKULL_BIG = ['h.................h', 'bk...............kb', 'kbk.............kbk', '.kbk..kkkkkkk..kbk.', '.kbbkkbhhhbbbkkbbk.',
  '..kbbbhhbbbbbbbbk..', '...kbhbbbdbbbbbk...', '...kkbbbbdbbbbkk...', '...kbkkbbdbbkkbk...', '...kkkkkbbbkkkkk...',
  '...kkkkkkbkkkkkk...', '...kkkRRkbkRRkkk...', '...kmkkkkbkkkkmk...', '....kmbbkkkbbmk....', '....kkhkhkhkhkk....',
  '....kkkkkkkkkkk....', '....mkkkkkkkkkm....', '.....mhkhkhkhm.....', '......mbbbbbm......'];

function skeleton(strong) {
  const sp = new Sprite(47, 48, strong ? 1.12 : 0.86);
  const c = strong
    ? { h: '#d8947e', b: '#a85848', m: '#6e2c2a', d: '#3e1219', cloth: '#1e0710', clothL: '#3c0c18' }
    : { h: '#e6dec0', b: '#b4a686', m: '#7a6c5a', d: '#463a3c', cloth: '#2a0a14', clothL: '#4e141e' };
  const metal = ['#242028', '#4a444e', '#948c96'];
  const claw = '#e4dcc4';
  const mid = 22.5;
  const bone = (x1, y1, x2, y2, r) => sp.part((l) => {
    l.line(x1, y1, x2, y2, r, c.b);
    l.line(x1 + 0.8, y1 + 0.4, x2 + 0.8, y2 + 0.4, r * 0.5, c.m, l.on());
    l.ell(x1, y1, r + 0.6, r + 0.5, c.b);
    l.ell(x2, y2, r + 0.6, r + 0.5, c.b);
    l.box(x2 - 1, y2 - 1, 1, 1, c.h);
  });
  // cutelo serrilhado
  sp.part((l) => {
    l.poly([[34.5, 28], [36.5, 17], [35, 15], [38, 13.5], [37, 11], [39.5, 10], [42, 2], [45.5, 6], [43.5, 12], [44.5, 15], [42, 16], [42.5, 19], [39.5, 20], [37.5, 29]], metal[1]);
    l.line(42, 3, 36, 27, 0.5, metal[0], l.on());
    l.line(43, 3.5, 45, 6, 0.5, metal[2], l.on());
    l.line(44.5, 7, 43, 13, 0.5, metal[2], l.on());
    l.line(43, 16, 38.5, 24, 0.5, metal[2], l.on());
    l.box(40, 8, 2, 3, '#6a1812');
    l.box(39, 13, 1, 4, '#6a1812');
    l.box(41, 6, 1, 1, '#a02a18');
  });
  // pernas arqueadas e pés em garra
  for (const d of [-1, 1]) {
    bone(mid + d * 3.5, 30, mid + d * 7, 36, 1);
    bone(mid + d * 7, 36, mid + d * 5.5, 43, 0.8);
    const fx = mid + d * 5.5;
    for (const [dx, dy] of [[4, 2.5], [1.5, 3.5], [-1.5, 3]]) sp.line(fx, 43.5, fx + d * dx, 43.5 + dy, 0.5, c.m);
    for (const [dx, dy] of [[4, 2.5], [1.5, 3.5], [-1.5, 3]]) sp.box(fx + d * dx - 0.5, 43 + dy, 1, 1, claw);
  }
  // vão escuro do tronco, coluna e costelas partidas
  sp.part((l) => {
    l.poly([[14, 16], [31, 16], [29, 25], [25.5, 29], [19.5, 29], [16, 25]], '#1a0a12');
    for (let y = 14; y < 31; y += 2) {
      l.box(mid - 1, y, 2, 1.2, c.b);
      l.box(mid - 1, y + 1, 2, 1, c.d);
    }
    for (const [y, w] of [[18, 8.5], [21, 8], [24, 7], [27, 4.5]]) {
      for (const d of [-1, 1]) {
        if (d > 0 && y === 24) { l.line(mid + 1.5, y, mid + 3.5, y + 0.5, 0.5, c.m); continue; } // costela quebrada
        l.line(mid + d * 1.5, y, mid + d * w * 0.75, y - 0.3, 0.5, d < 0 ? c.b : c.m);
        l.line(mid + d * w * 0.75, y - 0.3, mid + d * w, y + 2, 0.5, d < 0 ? c.b : c.m);
      }
      l.box(mid - w * 0.75, y - 0.8, 2, 1, c.h);
    }
    l.line(13, 16, mid - 1, 17, 0.6, c.b);
    l.line(32, 16, mid + 1, 17, 0.6, c.m);
  });
  crystal(sp, 22.5, 27, 7, 1.8, -1);
  // bacia e trapos
  sp.part((l) => {
    l.poly([[17, 28.5], [28, 28.5], [27, 31], [24, 32.5], [21, 32.5], [18, 31]], c.m);
    l.line(17.5, 29, 27.5, 29, 0.5, c.b);
  });
  sp.part((l) => {
    l.poly([[17.5, 30.5], [27.5, 30.5], [28.5, 39], [26.5, 36], [25.5, 41], [23.5, 35], [22, 40], [20.5, 36], [18, 38.5], [16.5, 34]], c.cloth);
    l.line(19, 32, 18, 36, 0.5, c.clothL, l.on());
    l.line(25, 32, 25.5, 38, 0.5, c.clothL, l.on());
    l.box(17.5, 30.5, 10, 1, c.clothL);
  });
  // braço livre, comprido, com garras
  bone(13, 17.5, 8.5, 24.5, 1);
  bone(8.5, 24.5, 7, 32, 0.8);
  for (const [x, y] of [[3, 38], [6, 40], [10.5, 38.5]]) {
    sp.line(7, 33, (7 + x) / 2 - 0.5, (33 + y) / 2, 0.5, c.b);
    sp.line((7 + x) / 2 - 0.5, (33 + y) / 2, x, y, 0.5, claw);
  }
  // braço da arma
  bone(32, 17.5, 37.5, 23, 1);
  bone(37.5, 23, 36, 29, 0.8);
  sp.part((l) => {
    l.line(33, 28, 39.5, 30, 0.8, metal[2]);
    l.line(36, 29, 35, 35, 0.8, '#4a2418');
    l.ell(36, 30.5, 2.2, 2.2, c.b);
    for (const y of [29.5, 31, 32.5]) l.line(34, y, 37.5, y + 0.3, 0.5, c.h);
  });
  // espinhos de osso nos ombros
  for (const d of [-1, 1]) {
    sp.part((l) => {
      l.ell(mid + d * 9.5, 17, 3, 2.4, d < 0 ? c.b : c.m);
      l.poly([[mid + d * 8, 16], [mid + d * 14, 10], [mid + d * 11.5, 17]], c.b);
      l.poly([[mid + d * 10, 18], [mid + d * 15, 15], [mid + d * 11.5, 19]], c.m);
    });
  }
  if (strong) { crystal(sp, 12, 15, 9, 2, -3); crystal(sp, 33, 15, 7, 1.6, 2); }
  // cabeça baixa entre os ombros
  const pal = { k: OUT, h: c.h, b: c.b, m: c.m, d: c.d, R: strong ? '#ffc43a' : '#ff2a12' };
  sp.stamp(mid, 2, strong ? SKULL_BIG : SKULL, pal);
  sp.grime(c.b, c.m, 13);
  sp.outline();
  return sp;
}

// ---------------------------------------------------------------- cogumelo
// Fungo de cadáver: chapéu podre e esfarrapado, sem olhos, o talo aberto numa
// boca cheia de dentes e raízes que viraram garras.

function mushroom(strong) {
  const sp = new Sprite(45, 41, strong ? 1.12 : 0.86);
  const c = strong
    ? ['#1e060a', '#3a0a10', '#5c1016', '#82201c', '#a83c2a', '#d07050']
    : ['#160a16', '#2a1224', '#421a30', '#5c2a36', '#7c4440', '#a87464'];
  const flesh = strong ? ['#2a1216', '#5a3432', '#8a5a4e', '#b08872'] : ['#221a20', '#4a3e42', '#756860', '#a39884'];
  // raízes-garra
  for (const d of [-1, 1]) {
    const x = 22.5 + d * 5;
    sp.part((l) => {
      l.line(x, 33, x + d * 4, 37, 1.3, flesh[1]);
      l.line(x + d * 4, 37, x + d * 8, 39, 0.7, flesh[2]);
      l.line(x + d * 3, 37, x + d * 3, 40, 0.7, flesh[1]);
    });
    for (const [dx, y] of [[8.5, 39], [3, 40]]) sp.box(x + d * dx - 0.5, y, 1, 1.5, '#d8cfb4');
  }
  // braços de raiz
  for (const d of [-1, 1]) {
    const x = (v) => 22.5 + d * v;
    sp.part((l) => {
      l.line(x(9), 24, x(14), 28, 1.2, flesh[d < 0 ? 2 : 1]);
      l.line(x(14), 28, x(16), 34, 0.8, flesh[d < 0 ? 2 : 1]);
    });
    for (const [dx, dy] of [[18.5, 37], [16, 38], [13.5, 36.5]]) sp.line(x(16), 34, x(dx), dy, 0.5, '#d8cfb4');
  }
  // talo retorcido
  sp.part((l) => {
    l.poly([[14, 16], [31, 16], [33, 23], [32, 30], [34, 35], [28, 38], [24, 36], [21, 38], [12, 35], [13, 29], [12, 23]], flesh[2]);
    l.shade(19, 24, 13, 15, flesh[1]);
    l.line(18, 22, 17.5, 33, 0.5, flesh[3], l.on());
    l.line(27, 26, 28.5, 33, 0.5, flesh[0], l.on());
    l.box(14, 16, 18, 4, flesh[0]);
  });
  // boca rasgada no talo
  sp.part((l) => {
    l.poly([[22.5, 20], [26, 22], [30, 26], [29, 31], [25, 34.5], [20, 34.5], [16, 31], [15, 26], [19, 22]], '#12040a');
    l.ell(22.5, 29, 4.5, 3.5, '#4a0812', l.on());
  });
  for (const [x, y, len] of [[17.5, 24, 4], [21, 21.5, 6], [25, 22, 5], [28, 25, 4]]) sp.fang(x, y, len, 1, '#e8e0c4', '#968c70');
  for (const [x, y, len] of [[18, 32, 4], [22.5, 34, 5], [26.5, 32.5, 4]]) sp.fang(x, y, len, -1, '#c4bc9c', '#776e56');
  // baba
  sp.line(22, 34, 21.5, 38, 0.5, strong ? '#e8a040' : '#9ab04a');
  // lamelas que pendem feito carne
  sp.part((l) => {
    l.ell(22.5, 17, 19, 3, c[0]);
    for (let x = 6; x < 41; x += 3) l.line(x, 17, x + (x % 2 ? 0.5 : -0.5), 19.5 + (x % 5), 0.5, flesh[1]);
  });
  // chapéu esfarrapado, caído para um lado
  sp.part((l) => {
    l.poly([[1, 21], [2, 14], [7, 8], [14, 3], [22, 1], [31, 3], [38, 8], [43, 13], [44, 19], [41, 24], [39, 18], [35, 21], [32, 16], [28, 19], [24, 15], [19, 18], [15, 15], [11, 19], [8, 16], [5, 22], [4, 17]], c[3]);
    l.shade(19, 8, 21, 12, c[2]);
    l.shade(21, 10, 24, 13, c[1]);
    l.ell(14, 8, 8, 3.6, c[4], l.on());
    l.ell(16, 10, 8, 3.6, c[3], l.on());
    // podridão: buracos e rachaduras
    for (const [x, y, rx, ry] of [[30, 10, 3, 2], [11, 13, 2, 1.4], [37, 15, 1.6, 1.8]]) {
      l.ell(x, y, rx, ry, c[0], l.on());
      l.ell(x + 0.5, y + 0.7, rx * 0.5, ry * 0.4, '#06030a', l.on());
    }
    l.line(22, 1, 20, 6, 0.5, c[0], l.on());
    l.line(20, 6, 23, 9, 0.5, c[0], l.on());
    l.line(23, 9, 21.5, 14, 0.5, c[0], l.on());
  });
  // verrugas pálidas, de formato torto
  for (const [x, y, rx, ry] of [[8, 13, 2, 1.3], [16, 6, 1.6, 1], [27, 5, 1.2, 1], [17, 12, 1, 0.8], [35, 9, 1.8, 1.2], [40, 17, 1, 1.2], [26, 12, 0.9, 0.9]]) {
    sp.ell(x, y, rx, ry, '#8a7c66', sp.on());
    sp.ell(x - 0.4, y - 0.4, rx * 0.6, ry * 0.5, '#c0b496', sp.on());
  }
  sp.line(8, 8, 13, 4.5, 0.5, c[5], sp.on());
  sp.grime(c[2], c[1], 7);
  sp.grime(flesh[2], flesh[1], 9);
  crystal(sp, 32, 6, strong ? 9 : 7, 2, 2);
  crystal(sp, 36, 9, 5, 1.5, 3);
  if (strong) crystal(sp, 11, 7, 8, 2, -2);
  sp.outline();
  // esporos doentes
  for (const [x, y] of [[2, 6], [43, 27], [4, 29], [41, 3]]) sp.box(x, y, 1, 1, strong ? '#e8a040' : '#9ab04a');
  return sp;
}

// ---------------------------------------------------------------- PNG

function png(sp) {
  const raw = Buffer.alloc((sp.w * 4 + 1) * sp.h);
  for (let y = 0; y < sp.h; y++)
    for (let x = 0; x < sp.w; x++) {
      const c = sp.get(x, y);
      if (!c) continue;
      const o = y * (sp.w * 4 + 1) + 1 + x * 4;
      raw.writeUIntBE(parseInt(c.slice(1), 16), o, 3);
      raw[o + 3] = 255;
    }
  const crcT = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
  const chunk = (type, data) => {
    const b = Buffer.concat([Buffer.from(type), data]);
    let crc = 0xffffffff;
    for (const v of b) crc = crcT[(crc ^ v) & 255] ^ (crc >>> 8);
    const out = Buffer.alloc(b.length + 8);
    out.writeUInt32BE(data.length, 0);
    b.copy(out, 4);
    out.writeUInt32BE((crc ^ 0xffffffff) >>> 0, b.length + 4);
    return out;
  };
  const head = Buffer.alloc(13);
  head.writeUInt32BE(sp.w, 0);
  head.writeUInt32BE(sp.h, 4);
  head[8] = 8;
  head[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

const dir = path.join(__dirname, '..', 'art', 'enemies');
fs.mkdirSync(dir, { recursive: true });
for (const [name, fn] of Object.entries({ morcego: bat, slime, esqueleto: skeleton, cogumelo: mushroom })) {
  for (const strong of [false, true]) {
    const sp = fn(strong);
    fs.writeFileSync(path.join(dir, name + (strong ? '_forte' : '') + '.png'), png(sp));
  }
}
console.log('sprites em', dir);
