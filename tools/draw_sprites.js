// Desenha os sprites dos inimigos básicos, pixel a pixel, em blocos de cor.
//   node tools/draw_sprites.js            (gera art/enemies/*.png)
//
// Identidade do magic!: a caverna foi tomada por um cristal doente. Todo
// inimigo tem uma lasca de cristal lilás e olhos cor de âmbar; o contorno é
// roxo escuro (nunca preto) e a sombra puxa para o frio.
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const OUT = '#1b0f22';
const CRYSTAL = ['#4a2378', '#8e4ad0', '#cf8cff', '#f6e3ff'];
const EYE = ['#c2410c', '#ffb020', '#fff2a8'];
// tamanho geral: o esqueleto básico fica da altura do mago (~35 px no jogo)
const SIZE = 0.75;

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
  // Rosto das versões pequenas: nessa escala, detalhe de 1 px só sai certo se
  // for posto pixel a pixel. Carimba o desenho em (col, row) e repete do outro
  // lado do eixo `mid` (sem virar o desenho, para o brilho ficar do mesmo lado).
  pair(mid, col, row, rows, pal) {
    const axis = Math.round(2 * mid * this.s);
    rows.forEach((line, j) => [...line].forEach((ch, i) => {
      if (ch === '.') return;
      this.set(col + i, row + j, pal[ch]);
      this.set(axis - col - line.length + i, row + j, pal[ch]);
    }));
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

function slime(strong) {
  const sp = new Sprite(40, 36, SIZE * (strong ? 1.4 : 1));
  const c = strong
    ? { dark: '#5c1030', mid: '#a81c34', base: '#d8383a', light: '#f46a46', hi: '#ffb784', deep: '#3d0a2a' }
    : { dark: '#14503f', mid: '#1f7a4a', base: '#35a84c', light: '#74d048', hi: '#d4f77a', deep: '#0d3532' };
  // lasca cravada no topo (fica atrás do corpo)
  crystal(sp, 24, 15, strong ? 13 : 10, 3, 3);
  sp.part((l) => {
    l.ell(20, 23, 13, 11, c.base, (u, v) => v <= 30);
    l.ell(20, 29.5, 16.5, 4.6, c.base);
    l.ell(6.5, 31.5, 3, 2.2, c.base);
    l.ell(34, 32, 2.4, 1.8, c.base);
    l.ell(13, 16, 5.5, 4, c.base);
    l.shade(16.5, 19.5, 17, 14.5, c.mid);
    l.shade(17.5, 21, 19.5, 15.5, c.dark);
    // miolo mais claro em cima (gelatina deixa a luz passar)
    l.ell(17, 19, 9.5, 6.5, c.light, l.on());
    l.ell(18.5, 21.5, 9.5, 6.5, c.base, l.on());
    // barriga translúcida embaixo
    l.ell(20, 31, 10, 2.2, c.mid, l.on());
    l.ell(21, 31.5, 6, 1.4, c.light, l.on());
  });
  // brilhos
  sp.ell(12.5, 17, 3.2, 2, c.hi, sp.on());
  sp.box(11, 16, 2, 1, '#ffffff');
  sp.box(16, 14, 1, 1, c.hi);
  sp.box(30, 24, 1, 2, c.light);
  // bolhas e um ossinho engolido
  sp.ell(29, 27, 1.8, 1.8, c.light, sp.on());
  sp.box(29, 26, 1, 1, c.hi);
  sp.ell(9.5, 26, 1.1, 1.1, c.light, sp.on());
  sp.line(25, 30.5, 30, 29, 0.6, '#cfd8b0', sp.on());
  sp.box(30, 28, 1, 2, '#cfd8b0');
  // cara: sobrancelhas bravas, olhos âmbar, boca com dentes
  sp.poly([[10.5, 20], [18, 23], [18, 24.5], [10.5, 22]], c.deep);
  sp.poly([[29.5, 20], [22, 23], [22, 24.5], [29.5, 22]], c.deep);
  for (const x of [12.5, 23.5]) {
    sp.box(x - 0.5, 23, 5, 4, c.deep);
    sp.box(x + 0.5, 23.5, 3, 3, EYE[1]);
    sp.box(x + 0.5, 23.5, 1, 1, EYE[2]);
    sp.box(x + 2, 24.5, 1, 2, c.deep);
  }
  sp.poly([[15, 28], [25, 28], [23, 31.5], [17, 31.5]], c.deep);
  sp.box(16, 28, 2, 1.5, '#eef7d0');
  sp.box(22, 28, 2, 1.5, '#eef7d0');
  sp.box(19, 30.5, 2, 1, strong ? '#ff8a7a' : '#7fe0a0');
  if (!strong) sp.pair(20, 9, 17, ['kkkk', 'kHek', 'keek', 'kkkk'], { k: c.deep, H: EYE[2], e: EYE[1] });
  sp.outline();
  return sp;
}

// ---------------------------------------------------------------- morcego

function bat(strong) {
  const sp = new Sprite(52, 36, strong ? 1 : SIZE);
  const c = strong
    ? { dark: '#4a0c2c', mid: '#801430', base: '#b4243a', light: '#e0524a', mem: '#6a1234', memDark: '#480a2c', bone: '#d8484a', ear: '#ffa090' }
    : { dark: '#22153c', mid: '#3a2560', base: '#59398a', light: '#8a62b8', mem: '#4a2a68', memDark: '#32184e', bone: '#8c64b4', ear: '#e0789c' };
  const mid = 26;
  const wing = [[22, 16], [17, 8], [11, 5], [6, 7], [1, 14], [2, 23], [6, 19], [9, 25], [13, 20], [17, 27], [20, 22], [23, 23]];
  for (const pts of [wing, Sprite.mirror(mid, wing)]) {
    const flip = pts !== wing;
    const X = (x) => (flip ? 2 * mid - x : x);
    sp.part((l) => {
      l.poly(pts, c.mem);
      // dobras entre os dedos
      l.poly([[X(11), 7], [X(2), 23], [X(6), 19], [X(9), 21]], c.memDark, l.on());
      l.poly([[X(13), 8], [X(9), 25], [X(13), 20], [X(16), 19]], c.memDark, l.on());
      l.poly([[X(17), 11], [X(17), 27], [X(20), 22], [X(22), 19]], c.memDark, l.on());
      // ossos da asa
      l.line(X(22), 16, X(17), 8.5, 1.1, c.bone);
      l.line(X(17), 8.5, X(11), 5.8, 1, c.bone);
      l.line(X(11), 5.8, X(6), 7.5, 0.8, c.bone);
      l.line(X(6), 7.5, X(1.5), 14, 0.6, c.bone);
      l.line(X(11), 6, X(2.5), 22, 0.45, c.bone);
      l.line(X(11), 6, X(9), 23.5, 0.45, c.bone);
      l.line(X(16), 9, X(16.8), 25.5, 0.45, c.bone);
      // rasgo na membrana
      if (flip && !strong) l.ell(X(5.5), 14.5, 1.3, 1.8, c.dark);
    });
    sp.line(X(11), 5, X(10), 2, 0.6, '#efe3c8');
  }
  // orelhas
  for (const e of [[[21, 14], [18, 3], [26, 10]], [[31, 14], [34, 3], [26, 10]]]) {
    sp.part((l) => { l.poly(e, c.base); });
  }
  sp.poly([[21.5, 11], [20, 6], [23.5, 10]], c.ear, sp.on());
  sp.poly([[30.5, 11], [32, 6], [28.5, 10]], c.ear, sp.on());
  // corpo peludo
  sp.part((l) => {
    l.ell(26, 18.5, 7.2, 8, c.base);
    for (const [x, y] of [[20, 22], [22, 25], [25, 27], [29, 26], [32, 22]]) l.poly([[x - 2, y - 3], [x, y + 1.5], [x + 2, y - 3]], c.base);
    l.shade(24, 16, 8.5, 9.5, c.mid);
    l.ell(23.5, 14, 3.4, 2.6, c.light, l.on());
    l.ell(26, 23.5, 3.6, 3, c.light, l.on());
    l.ell(26.6, 24.3, 3.6, 3, c.mid, l.on());
  });
  // cara
  for (const x of [21.5, 27.5]) {
    sp.box(x - 0.5, 15.5, 4, 4, c.dark);
    sp.box(x, 16.5, 3, 2.5, EYE[1]);
    sp.box(x, 16.5, 1, 1, EYE[2]);
    sp.box(x + 1.5, 17, 1, 2, c.dark);
  }
  sp.line(21, 14.5, 24.5, 16, 0.5, c.dark);
  sp.line(31, 14.5, 27.5, 16, 0.5, c.dark);
  sp.box(25, 19.5, 2, 1, c.dark);
  sp.box(23.5, 21, 5, 1.6, c.dark);
  sp.box(23.5, 21.8, 1, 2.2, '#ffffff');
  sp.box(27.5, 21.8, 1, 2.2, '#ffffff');
  // patinhas
  sp.line(23.5, 27, 22.5, 30, 0.6, c.bone);
  sp.line(28.5, 27, 29.5, 30, 0.6, c.bone);
  crystal(sp, 26, 11.5, strong ? 9 : 7, 2.2, 1);
  if (!strong) {
    sp.pair(26, 15, 11, ['kkkk', 'kHek', 'keek', 'kkkk'], { k: c.dark, H: EYE[2], e: EYE[1] });
    sp.pair(26, 18, 16, ['w', 'w'], { w: '#ffffff' });
  }
  sp.outline();
  return sp;
}

// ---------------------------------------------------------------- esqueleto

function skeleton(strong) {
  const sp = new Sprite(40, 46, strong ? 1 : SIZE);
  const c = strong
    ? { dark: '#6a1c34', mid: '#a83c44', base: '#d86a5c', hi: '#ffb4a0', cloth: '#4a0e24', clothL: '#7a1a30' }
    : { dark: '#6d5266', mid: '#a88c86', base: '#dccaa4', hi: '#fff6d8', cloth: '#3a2058', clothL: '#5e3688' };
  const metal = ['#38303e', '#6a5e6a', '#a8a0ac'];
  const rust = ['#6a3420', '#a85a2c'];
  const bone = (x1, y1, x2, y2, r) => sp.part((l) => {
    l.line(x1, y1, x2, y2, r, c.base);
    l.line(x1 + 0.7, y1 + 0.4, x2 + 0.7, y2 + 0.4, r * 0.55, c.mid, l.on());
    l.ell(x1, y1, r + 0.5, r + 0.3, c.base);
    l.ell(x2, y2, r + 0.5, r + 0.3, c.base);
  });
  // espada enferrujada (atrás da mão)
  sp.part((l) => {
    l.poly([[31.5, 30], [34.5, 8], [36.8, 5.5], [37.6, 9], [34.8, 30.5]], metal[1]);
    l.line(33.2, 29, 36, 8, 0.45, metal[2]);
    l.box(34, 15, 2, 3, rust[1]);
    l.box(33, 22, 1.5, 2, rust[0]);
    l.box(35.5, 11, 1.5, 1.5, rust[0]);
  });
  // pernas e pés
  bone(17, 33, 15, 38.5, 1.2);
  bone(15, 38.5, 15, 42.5, 1);
  bone(23, 33, 25.5, 38.5, 1.2);
  bone(25.5, 38.5, 25, 42.5, 1);
  sp.part((l) => { l.ell(13.8, 43.6, 3.2, 1.6, c.base); l.box(11, 44.2, 6, 1, c.mid); });
  sp.part((l) => { l.ell(26.4, 43.6, 3.2, 1.6, c.base); l.box(23.5, 44.2, 6, 1, c.mid); });
  // coluna e costelas
  sp.part((l) => {
    l.poly([[12.5, 20], [27.5, 20], [26, 31], [14, 31]], OUT);
    l.box(19, 19, 2.2, 14, c.mid);
    for (const [y, w] of [[21.4, 8], [24.6, 7.4], [27.8, 6]]) {
      l.poly([[20 - w, y + 0.6], [19.4, y - 0.4], [19.4, y + 1.6], [20 - w + 0.8, y + 2.4]], c.base);
      l.poly([[20.8 + w, y + 0.6], [20.8, y - 0.4], [20.8, y + 1.6], [20 + w, y + 2.4]], c.mid);
      l.box(20 - w + 1, y + 0.4, 3, 1, c.hi);
    }
  });
  crystal(sp, 20, 30.5, 4.5, 1.4, 0.3);
  // bacia e pano rasgado
  sp.part((l) => {
    l.ell(20, 32, 6, 2.6, c.base);
    l.poly([[14, 31.5], [26, 31.5], [25, 37], [23, 34.5], [21.5, 39], [19, 35], [17, 38], [15.5, 34.5], [14.2, 36]], c.cloth);
    l.box(14, 31.5, 12, 1.4, c.clothL);
    l.line(18, 33, 17.3, 36.5, 0.5, c.clothL);
  });
  sp.box(19, 31.2, 2.5, 2, '#c8962c');
  // braços
  bone(11, 22.5, 8, 28.5, 1.1);
  bone(8, 28.5, 8.3, 33.5, 0.9);
  sp.part((l) => { l.ell(8.5, 35, 1.9, 1.9, c.base); l.box(6.9, 35.6, 1, 2, c.base); l.box(8.9, 35.8, 1, 2, c.base); });
  bone(29.5, 22.5, 31.5, 27.5, 1.1);
  bone(31.5, 27.5, 32.8, 30.5, 0.9);
  sp.part((l) => {
    l.line(29.5, 29.8, 37, 30.8, 1.2, '#c8962c');
    l.ell(33, 31.5, 2.2, 2.2, c.base);
    l.box(32.2, 33, 1.4, 3, rust[0]);
  });
  // ombreira de ferro só de um lado
  sp.part((l) => {
    l.ell(10.5, 21, 4.4, 3.4, metal[1]);
    l.shade(9.3, 19.6, 4.6, 3.6, metal[0]);
    l.ell(9.4, 19.4, 1.8, 1.1, metal[2], l.on());
  });
  sp.box(11, 21.5, 1, 1, rust[1]);
  sp.part((l) => { l.ell(29.5, 21.8, 2.4, 2.2, c.base); });
  // caveira grande
  const skull = new Sprite(40, 46, sp.s);
  skull.part((l) => {
    l.ell(20, 11, 10.5, 9.5, c.base);
    l.poly([[13, 14], [27, 14], [25, 20], [22, 21.5], [18, 21.5], [15, 20]], c.base);
    l.shade(17.5, 9, 12.5, 12, c.mid);
    l.ell(15.5, 6, 3.8, 2.8, c.hi, l.on());
  });
  // órbitas, nariz, dentes e rachadura
  for (const x of [15.6, 24.4]) {
    skull.ell(x, 13, 3.4, 3.2, OUT);
    skull.ell(x + (x < 20 ? 0.5 : -0.5), 13.6, 1.5, 1.5, EYE[0]);
    skull.box(x + (x < 20 ? 0 : -1), 13, 1.6, 1.6, EYE[1]);
    skull.box(x + (x < 20 ? 0 : -1), 13, 1, 1, EYE[2]);
  }
  skull.line(12, 9.6, 18.6, 10.6, 0.6, c.dark);
  skull.line(28, 9.6, 21.4, 10.6, 0.6, c.dark);
  skull.poly([[20, 15], [21.8, 18], [18.2, 18]], OUT);
  skull.box(16, 19, 8, 2, OUT);
  for (const x of [16, 18, 20, 22]) skull.box(x + 0.4, 19, 1.2, 1.2, c.hi);
  skull.line(24, 2.5, 22.5, 5.5, 0.4, c.dark);
  skull.line(22.5, 5.5, 24, 7, 0.4, c.dark);
  skull.line(24, 7, 23.5, 9, 0.4, c.dark);
  skull.outline();
  const lift = Math.round(1.5 * sp.s);
  for (let y = 0; y < sp.h; y++)
    for (let x = 0; x < sp.w; x++) if (skull.get(x, y)) sp.set(x, y - lift, skull.get(x, y));
  if (strong) { crystal(sp, 12.5, 6, 6, 1.8, -2); crystal(sp, 27.5, 6, 6, 1.8, 2); }
  if (!strong) {
    sp.pair(20, 11, 9, ['He', 'er'], { H: EYE[2], e: EYE[1], r: EYE[0] });
    sp.pair(20, 12, 13, ['wk', 'kk'], { w: c.hi, k: OUT });
  }
  sp.outline();
  return sp;
}

// ---------------------------------------------------------------- cogumelo

function mushroom(strong) {
  const sp = new Sprite(44, 42, strong ? 1 : SIZE);
  const c = strong
    ? { dark: '#4c0a2a', mid: '#8e1430', base: '#c82c36', light: '#ee5c40', hi: '#ff9e68', spot: '#ffe4c0', spotS: '#e8a48c' }
    : { dark: '#2e1648', mid: '#54246a', base: '#7e3a86', light: '#aa5698', hi: '#de8aac', spot: '#f4e8c4', spotS: '#c4a8a4' };
  const stem = { dark: '#5c3e56', mid: '#a68474', base: '#d8c098', hi: '#f8e8c0' };
  // raízes e pés
  for (const [x, dir] of [[16, -1], [28, 1]]) {
    sp.part((l) => {
      l.ell(x, 38.5, 4, 2.4, stem.mid);
      l.ell(x - 0.8, 37.8, 2.6, 1.4, stem.base);
      for (const k of [-2, 0, 2]) l.box(x + k - 0.5, 39.8, 1.3, 1.6, stem.dark);
    });
  }
  // braços curtos
  sp.part((l) => { l.line(14, 29, 9, 33, 1.8, stem.mid); l.ell(8.8, 33.6, 2.2, 2.2, stem.base); });
  sp.part((l) => { l.line(30, 29, 35, 33, 1.8, stem.mid); l.ell(35.2, 33.6, 2.2, 2.2, stem.mid); });
  // talo gordo
  sp.part((l) => {
    l.poly([[15, 20], [29, 20], [31, 32], [30, 37], [26, 39], [18, 39], [14, 37], [13, 32]], stem.base);
    l.shade(19, 29, 11, 13, stem.mid);
    l.ell(17, 33, 1.6, 4, stem.hi, l.on());
    // sombra que o chapéu joga no rosto
    l.box(12, 20, 20, 6, stem.mid);
    l.box(12, 20, 20, 3.6, stem.dark);
  });
  // cara
  for (const x of [17, 24]) {
    sp.box(x - 0.5, 27, 4.5, 4.4, OUT);
    sp.box(x + 0.4, 28, 2.8, 2.6, EYE[1]);
    sp.box(x + 0.4, 28, 1, 1, EYE[2]);
    sp.box(x + 1.8, 28.5, 1, 2.1, OUT);
  }
  sp.line(15.5, 25.8, 20.5, 27.8, 0.7, OUT);
  sp.line(28.5, 25.8, 23.5, 27.8, 0.7, OUT);
  sp.poly([[18, 35], [20, 33.2], [24, 33.2], [26, 35], [24, 36], [20, 36]], OUT);
  sp.box(19.5, 33.5, 1.2, 1.4, stem.hi);
  sp.box(23.3, 33.5, 1.2, 1.4, stem.hi);
  // lamelas por baixo do chapéu
  sp.part((l) => {
    l.ell(22, 20.5, 19, 3, c.dark);
    for (let x = 5; x < 40; x += 3) l.line(x, 21, x + (22 - x) * 0.18, 22.8, 0.45, stem.mid, l.on());
  });
  // chapéu com a borda caída
  sp.part((l) => {
    l.ell(22, 20, 20.5, 15, c.base, (u, v) => v <= 20.5);
    for (const x of [4, 10, 16, 22, 28, 34, 40]) l.ell(x, 20, 3, 2.2, c.base);
    l.shade(18, 13, 21, 13.5, c.mid);
    l.shade(19.5, 15, 24, 15.5, c.dark);
    l.ell(15, 10.5, 8, 4.2, c.light, l.on());
    l.ell(17, 12.5, 8, 4.2, c.base, l.on());
    l.ell(11.5, 9.5, 2.8, 1.5, c.hi, l.on());
  });
  // pintas tortas, com um lado na sombra
  for (const [x, y, rx, ry] of [[13, 14, 3.4, 2.4], [28, 10, 2.8, 2], [32.5, 17, 2.4, 1.8], [22, 7, 1.6, 1.1], [6.5, 18.5, 1.6, 1.3], [23, 17, 1.4, 1.1]]) {
    sp.ell(x, y, rx, ry, c.spot, sp.on());
    sp.ell(x + 0.6, y + ry * 0.55, rx * 0.8, ry * 0.45, c.spotS, sp.on());
  }
  crystal(sp, 30, 8, strong ? 9 : 7, 2.2, 2);
  crystal(sp, 34.5, 10, 5, 1.6, 2.5);
  if (strong) crystal(sp, 12, 8, 7, 2, -2);
  // esporos soltos
  for (const [x, y] of [[3, 7], [41, 26], [5, 27]]) { sp.box(x, y, 2, 2, '#d8ff8a'); sp.box(x + 2, y - 2, 1, 1, '#8cd060'); }
  if (!strong) sp.pair(22, 12, 20, ['kkkk', 'kHek', 'keek', 'kkkk'], { k: OUT, H: EYE[2], e: EYE[1] });
  sp.outline();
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
