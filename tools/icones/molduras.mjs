// As molduras da barra (48 x 48): ferro escuro com filetes claros e um rebite com a pedra do
// elemento em cada canto. O ícone aparece pelo buraco de 32 x 32 em (8, 8).
// Do mesmo ferro: o retrato do mago (56 x 53, buraco de 46 x 43 em (5, 5)) e a barra de vida
// e mana (200 x 12, buraco de 174 x 6 em (13, 3)), com o líquido de cada uma. E os números da
// recarga: uma tira de dez, cada um em 9 x 13.
import { ARCANE, FIRE, GOLD, ICE, INK, PLASMA, STORM, TRUE } from "./pixel.mjs";

const both = (fn) => [1, -1].forEach(fn);

// ferro: do escuro ao claro; gema: três tons
const THEMES = {
  mana: { iron: [0x1a1238, 0x2c2058, 0x4a3a8c, 0x7a6cc8], gem: [ARCANE[2], ARCANE[4], ARCANE[6]] },
  fogo: { iron: [0x260c20, 0x451630, 0x7c2c3e, 0xb8584c], gem: [FIRE[3], FIRE[5], FIRE[7]] },
  raio: { iron: [0x1e0e36, 0x361a5c, 0x5c3096, 0x9a62d4], gem: [GOLD[2], GOLD[3], GOLD[5]] },
  gelo: { iron: [0x101a3e, 0x1c2e62, 0x32569a, 0x66a0d8], gem: [ICE[2], ICE[4], ICE[6]] },
  plasma: { iron: [0x280a30, 0x48124c, 0x862a74, 0xc85c9c], gem: [PLASMA[3], PLASMA[5], PLASMA[7]] },
  vapor: { iron: [0x1a1046, 0x30207a, 0x5638b4, 0x9a74ea], gem: [TRUE[3], TRUE[5], TRUE[7]] },
  tormenta: { iron: [0x0c2034, 0x143a50, 0x226c78, 0x54b8ac], gem: [STORM[2], STORM[4], STORM[6]] },
  vazia: { iron: [0x18121e, 0x261c30, 0x3a2e46, 0x544662], gem: null, top() {} },
};

function frame({ iron, gem }) {
  const [deep, dark, mid, light] = iron;
  return (T) => {
    const L = 3, R = 44, U = 3, D = 44; // por fora; o buraco começa 5 para dentro
    T.each((x, y) => {
      const dx = Math.min(x - L, R - x), dy = Math.min(y - U, D - y), e = Math.min(dx, dy), up = dy <= dx && y < 24, down = dy < dx && y > 24, left = dx < dy && x < 24;
      if (e < 0 || dx + dy < 2) return;
      const cut = dx + dy - 10; // cantos do buraco em chanfro
      if (e >= 6 && cut >= 7) return gem ? -1 : INK; if (e >= 5 && cut >= 5) return e === 5 || cut < 7 ? INK : gem ? -1 : INK;
      if (e === 0) return INK; if (e === 1) return up ? light : left ? mid : down ? dark : mid;
      if (e >= 4 || cut >= 3) { const c = down || (!up && !left) ? light : mid; return cut < 5 && e >= 5 ? c : e === 4 || cut <= 4 ? c : INK; }
      return e === 2 ? deep : (x * 3 + y * 5) % 11 === 0 ? mid : dark;
    });
    // entalhes: pares de tracinhos no alto e embaixo, elos nos lados
    for (const x of [15, 16, 17, 30, 31, 32]) { T.dot(x, 5, mid); T.dot(x, 6, light); T.dot(x, 41, mid); T.dot(x, 42, deep); }
    both((s) => { for (const y of [16, 23, 30]) { const x = s > 0 ? 42 : 5; T.dot(x, y, gem ? gem[1] : mid); T.dot(x, y + 1, gem ? gem[0] : dark); T.dot(x + (s > 0 ? -1 : 1), y, gem ? gem[0] : dark); T.dot(x, y - 1, deep); T.dot(x, y + 2, deep); } });
    // rebites quadrados nos cantos, com a pedra no meio
    for (const [cx, cy] of [[6, 6], [41, 6], [6, 41], [41, 41]]) rivet(T, cx, cy, iron, gem);
  };
}

/** Rebite quadrado, com uma pedra no meio se houver. */
const rivet = (T, cx, cy, [deep, dark, mid, light], gem) => T.each((x, y) => { const a = x - cx, b = y - cy, m = Math.max(Math.abs(a), Math.abs(b)); if (m > 4 || Math.abs(a) + Math.abs(b) > 6) return; if (m === 4) return Math.abs(a) + Math.abs(b) > 5 ? undefined : INK; if (m === 3) return Math.abs(a) + Math.abs(b) > 5 ? INK : b === -3 || a === -3 ? light : mid; if (m === 2) return deep; if (!gem) return dark; return a + b < -1 ? gem[2] : a + b < 1 ? gem[1] : gem[0]; });

const portrait = ({ iron, gem }) => (T) => {
  const [deep, dark, mid, light] = iron;
  T.each((x, y) => {
    const dx = Math.min(x, T.w - 1 - x), dy = Math.min(y, T.h - 1 - y), e = Math.min(dx, dy), up = dy <= dx && y < T.h / 2, left = dx < dy && x < T.w / 2;
    if (dx + dy < 2) return; if (e === 0) return INK; if (e === 1) return up ? light : left ? mid : dark;
    if (e === 2) return deep; if (e === 3) return up || left ? mid : light; if (e === 4) return INK;
    return dx + dy < 14 ? INK : -1; // cantos do buraco em chanfro
  });
  for (const x of [18, 19, 20, 35, 36, 37]) { T.dot(x, 2, mid); T.dot(x, T.h - 3, mid); }
  for (const y of [17, 26, 35]) for (const x of [2, T.w - 3]) { T.dot(x, y, gem[1]); T.dot(x, y + 1, gem[0]); }
  for (const x of [4, T.w - 5]) for (const y of [4, T.h - 5]) rivet(T, x, y, iron, gem);
};

const bar = ({ iron, gem }) => (T) => {
  const [deep, dark, mid, light] = iron, y1 = T.h - 1;
  T.each((x, y) => {
    const dx = Math.min(x, T.w - 1 - x), dy = Math.min(y, y1 - y); if (dx < 4 || (dx === 4 && dy < 1)) return;
    if (dy === 0) return INK; if (dy === 1) return y < 6 ? light : dark; if (dy === 2) return INK;
    return dx < 13 ? (dx === 12 ? INK : deep) : -1;
  });
  for (let x = 31; x < T.w - 16; x += 23) for (const y of [1, y1 - 1]) { T.dot(x, y, gem[1]); T.dot(x - 1, y, INK); T.dot(x + 1, y, INK); }
  for (const cx of [5, T.w - 6]) { // pontas: um losango de ferro com a pedra
    T.each((x, y) => { const d = Math.abs(x - cx) + Math.abs(y - 5.5); return d > 6.5 ? -1 : d > 5.5 ? INK : d > 4.5 ? (y < 6 ? light : mid) : d > 3.5 ? deep : y < 5 ? gem[2] : y < 7 ? gem[1] : gem[0]; });
  }
};

/** O líquido: claro em cima, escuro embaixo, com ondinhas e bolhas. */
const liquid = ([deep, dark, mid, light, shine]) => (T) => {
  T.each((x, y) => { const w = Math.sin(x * 0.21) + Math.sin(x * 0.083 + 2); return y === 0 ? (w > 0.9 ? shine : light) : y === 1 ? (w > 0.2 ? light : mid) : y === T.h - 1 ? deep : y === T.h - 2 ? (w < -0.6 ? deep : dark) : w > 1.2 && y === 2 ? light : mid; });
  for (let x = 7, k = 0; x < T.w - 3; x += 9 + ((k * 5) % 7), k++) T.dot(x, 2 + (k % 3), k % 2 ? light : shine);
};

// ---- números: traço de 2 pixels, ouro que escurece para baixo, contorno em toda a volta
const DIGITS = [
  ".#####. ####### ##...## ##...## ##...## ##...## ##...## ##...## ##...## ####### .#####.",
  "...##.. ..###.. .####.. ...##.. ...##.. ...##.. ...##.. ...##.. ...##.. .###### .######",
  ".#####. ####### ##...## .....## ....### ...###. ..###.. .###... ###.... ####### #######",
  ".#####. ####### ##...## .....## ..####. ..####. .....## .....## ##...## ####### .#####.",
  "....### ...#### ..##.## .##..## ##...## ##...## ####### ####### .....## .....## .....##",
  "####### ####### ##..... ##..... ######. ####### .....## .....## ##...## ####### .#####.",
  ".#####. ####### ##...## ##..... ######. ####### ##...## ##...## ##...## ####### .#####.",
  "####### ####### .....## .....## ....##. ....##. ...##.. ...##.. ..##... ..##... ..##...",
  ".#####. ####### ##...## ##...## .#####. .#####. ##...## ##...## ##...## ####### .#####.",
  ".#####. ####### ##...## ##...## ##...## ####### .###### .....## ##...## ####### .#####.",
].map((d) => d.split(" "));
const digits = (T) => DIGITS.forEach((rows, n) => {
  const on = (x, y) => rows[y]?.[x] === "#", tone = (y) => GOLD[y < 2 ? 5 : y < 6 ? 4 : y < 9 ? 3 : 2];
  for (let y = -1; y <= 11; y++) for (let x = -1; x <= 7; x++) {
    if (on(x, y)) T.dot(n * 9 + 1 + x, 1 + y, on(x, y - 1) || y === 0 ? tone(y) : GOLD[5]);
    else if ([-1, 0, 1].some((a) => [-1, 0, 1].some((b) => on(x + a, y + b)))) T.dot(n * 9 + 1 + x, 1 + y, INK);
  }
});

const full = Object.entries(THEMES).filter(([, t]) => t.gem);
/** Tudo que não é ícone: nome -> [largura, altura, desenho]. */
export const PIECES = {
  ...Object.fromEntries(Object.entries(THEMES).map(([id, t]) => ["moldura_" + id, [48, 48, frame(t)]])),
  ...Object.fromEntries(full.map(([id, t]) => ["retrato_" + id, [56, 53, portrait(t)]])),
  ...Object.fromEntries(full.map(([id, t]) => ["barra_" + id, [200, 12, bar(t)]])),
  numeros: [90, 13, digits],
  liquido_vida: [174, 6, liquid([0x5e0f24, 0x94182c, 0xd42a34, 0xf4584c, 0xffb09a])],
  liquido_mana: [174, 6, liquid([0x14307c, 0x1e50b4, 0x2c84ea, 0x5cb8fc, 0xc0ecff])],
};
