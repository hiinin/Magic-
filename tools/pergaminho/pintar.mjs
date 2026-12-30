// Desenha o pergaminho do menu do Esc e das configurações, em pixel art.
//   node tools/pergaminho/pintar.mjs [--folha <prova.png>]
// Escreve art/pergaminho/*.png em tamanho pequeno; o jogo mostra 4 vezes maior
// (PauseMenu.PIXEL), que é o tamanho do pixel do mundo.
//
// Uma folha só, rasgada nas beiras e enrolada nela mesma: a ponta de cima enrola para a
// frente e a de baixo para trás, com uma volta só. A vista é um pouco de lado: o que vem
// para a frente sai para a esquerda, e o que vai para trás sai para a direita.
// Cantos de ouro e um selo de cera com a estrela da árvore.
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { Grade, enlarge, png, rng } from "../icones/pixel.mjs";

const OUT = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "art", "pergaminho");
const ramp = (s) => s.split(" ").map((h) => parseInt(h, 16));
const LINE = 0x35170f;
const PAPER = ramp("7c4725 ab713d cf9c60 e4c18b eacb98 f5dfb4 fdf0d0"); // da sombra ao brilho
const WOOD = ramp("4a2112 74401f a4682f d09a52");
const GOLD = ramp("94601a d99e2b f8d865");
const WAX = ramp("4a0a1a 7a1324 a71e2e cf3b40 f08274");
const VIOLET = ramp("2c1a58 47298c 6a48c0 9c86ea");
const BURNT = ramp("6e3210 8c4414 a85820 bd6c2c d98f48"); // laranja de mapa velho

// ---------------------------------------------------------------- peças

const CORNER = ["GGGGGGGGGGGGGg.g", "GYYYYYYYYYYg....", "GYgg..gYYg......", "GYg.GG..g.......", "GY.GYYG.........", "GY.GY.G.........", "GYg.G.g.........", "GYYg............", "GYYg............", "GYg.............", "GY..............", "Gg..............", "G...............", "g...............", "................", "g..............."];

/** Cantos de ouro e o fio que liga um ao outro. */
function corners(T, l, t, r, b) {
  const dot = (x, y, c) => { const under = T.get(x, y); if (under >= 0 && under !== LINE) T.dot(x, y, c); }; // não passa por cima dos rasgos
  for (let x = l + 17; x <= r - 17; x++) { dot(x, t, PAPER[2]); dot(x, b, PAPER[2]); }
  for (let y = t + 17; y <= b - 17; y++) { dot(l, y, PAPER[2]); dot(r, y, PAPER[2]); }
  const c = { G: GOLD[1], Y: GOLD[2], g: GOLD[0] };
  CORNER.forEach((row, j) => [...row].forEach((k, i) => { if (k === ".") return; for (const [x, y] of [[l + i, t + j], [r - i, t + j], [l + i, b - j], [r - i, b - j]]) dot(x, y, c[k]); }));
}

/** Passeio em degraus: a borda do papel sobe e desce de pouquinho em pouquinho. */
function ragged(n, seed, max, run) {
  const r = rng(seed), out = []; let v = Math.round(max / 2);
  while (out.length < n) { const len = Math.round(run * (0.4 + r() * 1.2)); for (let i = 0; i < len; i++) out.push(v); v = Math.max(0, Math.min(max, v + (r() < 0.5 ? -1 : 1))); }
  return out;
}

const TOP = { cy: 18, ry: 15 }; // o rolo de cima; o PauseMenu escreve o título nele
const BACK = 14;                // raio do rolo de baixo
const DEPTH = 8;                // quanto um rolo sai para o lado
const SIDE = 26;                // da beira do desenho até a folha

/** A folha, de l a r, com rasgos: [lado, y, fundo]. Embaixo ela dobra para trás a partir de cy. */
function sheet(T, l, r, cy, tears, seed) {
  const L = ragged(T.h, seed, 2, 13), R = ragged(T.h, seed + 5, 2, 11), t = TOP.cy, roll = TOP.cy + TOP.ry;
  for (let y = 0; y < T.h; y++) if (y < roll + 4 || y > cy - 6) L[y] = R[y] = 0;
  for (const [side, y, deep] of tears) for (let i = -deep; i <= deep; i++) { const e = side < 0 ? L : R, d = Math.round((deep - Math.abs(i)) * 1.25) - (i > 0 ? 1 : 0); if (d > 0) e[y + i] += d; }
  const rand = rng(seed + 9), fiber = new Map(); // fibras: risquinhos deitados, uns claros e outros escuros
  for (let k = 0; k < ((r - l) * (cy - t)) / 260; k++) { const x = Math.floor(l + rand() * (r - l)), y = Math.floor(t + rand() * (cy - t)), n = 2 + Math.floor(rand() * 7), c = rand() < 0.55 ? 0xecca99 : 0xdab37b; for (let i = 0; i < n; i++) fiber.set((y + (i > n / 2 && n > 5 ? 1 : 0)) * 4096 + x + i, c); }
  const wave = ragged(T.w, seed + 13, 2, 15);
  T.shape((x, y) => {
    const v = (y - cy) / BACK; if (y < t || v > 1) return;
    const turn = v > 0 ? Math.round(DEPTH * (1 - Math.sqrt(1 - v * v))) : 0, a = x - l - L[y] - turn, c = r - R[y] + turn - x; if (a < 0 || c < 0) return;
    if (y < roll + 3) return PAPER[0]; if (y < roll + 5) return PAPER[1]; if (y < roll + 7) return PAPER[2]; // sombra do rolo de cima
    const q = v * BACK + wave[x] - 1; // a dobra: um brilho onde ela começa e vai escurecendo
    if (q > 12) return PAPER[0]; if (q > 9) return PAPER[1]; if (q > 5) return PAPER[2];
    if (c < 1) return PAPER[0]; if (c < 3) return PAPER[1]; if (c < 4) return PAPER[2];
    if (a < 1) return PAPER[1]; if (a < 2) return PAPER[5]; if (a < 3) return PAPER[2];
    if (q > 2) return PAPER[3]; if (q > -1) return PAPER[5]; if (q > -4) return PAPER[4];
    return fiber.get(y * 4096 + x) ?? PAPER[3];
  }, LINE);
}

/** A ponta do rolo de cima: uma volta só, com a beira do papel terminando num gancho. */
function curl(T, cx, cy, ry) {
  T.shape((x, y) => {
    const dx = (x - cx) / (DEPTH - 0.1), dy = (y - cy) / (ry - 0.1), d = Math.hypot(dx, dy); if (d > 1) return;
    const t = (1 - Math.atan2(dy, dx) / (Math.PI * 2)) % 1, edge = 1 - 0.62 * t; // t anda da direita para cima e para a esquerda
    if (t < 0.8 && Math.abs(d - edge) < 0.09) return LINE;
    if (t < 0.8 && d < edge) return dy < -0.4 ? PAPER[1] : PAPER[2];
    return t >= 0.8 && dy < 0.35 ? PAPER[dy < 0.18 ? 2 : 3] : dy < 0.35 ? PAPER[5] : PAPER[4];
  }, LINE);
}

/** O rolo de cima, por cima da folha: enrola para a frente e termina na beira direita, r. */
function front(T, l, r, seed) {
  const { cy, ry } = TOP, up = ragged(T.w, seed, 2, 17), low = ragged(T.w, seed + 3, 1, 21), R = r - DEPTH;
  const rand = rng(seed + 7); // lascas na beira do papel
  for (let k = 0; k < Math.round(T.w / 60); k++) { const x = Math.round(30 + rand() * (T.w - 70)), e = rand() < 0.6 ? up : low; e[x] += 3; e[x + 1] += 2; e[x - 1] += 1; }
  T.shape((x, y) => {
    if (x > R) return; const near = R - x < 12, top = cy - ry + (near ? 0 : up[x]), bot = cy + ry - (near ? 0 : low[x]); if (y < top || y > bot) return;
    const w = (y - cy) / ry, end = x - (l - DEPTH - 5.6 * Math.sqrt(Math.max(0, 1 - w * w))); if (end < 0) return;
    const v = (y - top) / (bot - top), grain = (x * 7 + seed) % 53 < 19 ? 0.03 : 0;
    const i = v < 0.07 ? 3 : v < 0.2 + grain ? 5 : v < 0.27 + grain ? 6 : v < 0.38 - grain ? 5 : v < 0.62 + grain ? 4 : v < 0.76 - grain ? 3 : v < 0.88 ? 2 : v < 0.96 ? 1 : 0;
    return PAPER[end < 2 ? Math.max(0, i - 2) : end < 4 ? Math.max(0, i - 1) : i];
  }, LINE);
  curl(T, R, cy, ry);
}

/** O rolo de baixo, atrás da folha: o resto do papel aparece saindo pela direita. */
function behind(T, r, cy) {
  T.shape((x, y) => {
    const v = (y - cy) / BACK; if (x < r - 4 || Math.abs(v) > 1) return;
    const end = r + 15 + 5.6 * Math.sqrt(1 - v * v) - x; if (end < 0) return;
    const i = v < -0.82 ? 3 : v < -0.5 ? 5 : v < -0.05 ? 4 : v < 0.3 ? 3 : v < 0.6 ? 2 : v < 0.86 ? 1 : 0, near = x - r - (v > 0 ? DEPTH * (1 - Math.sqrt(1 - v * v)) : 0);
    if (end >= 4 && end < 5 && v > -0.62 && v < 0.5) return PAPER[1]; // a beira do papel
    return PAPER[Math.max(0, near < 3 ? i - 2 : near < 5 ? i - 1 : i)]; // sombra da folha
  }, LINE);
}

/** Selo de cera com duas fitas roxas por baixo. */
function seal(T, cx, cy, r) {
  for (const s of [-1, 1]) T.shape((x, y) => { const v = y - cy, u = (x - cx) * s - 2 - v * 0.32; if (v < 0 || v > r + 9 || u < -3 || u > 4) return; if (v > r + 9 - Math.abs(Math.round(u) - 0.5) * -1 - 4 && Math.abs(u - 0.5) < v - (r + 5)) return; return u < -1 ? VIOLET[2] : u < 3 ? VIOLET[1] : VIOLET[0]; }, LINE);
  T.shape((x, y) => {
    const dx = x - cx, dy = y - cy, a = Math.atan2(dy, dx), d = Math.hypot(dx, dy) / (r + 0.6 * Math.sin(a * 5 + 1) + 0.4 * Math.sin(a * 9)); if (d > 1) return;
    const lit = (-dx - dy) / r; if (d > 0.84) return lit > 0.5 ? WAX[4] : lit > -0.4 ? WAX[3] : WAX[1];
    if (d > 0.72) return lit > 0.3 ? WAX[1] : WAX[2]; if (d > 0.64) return lit > 0.3 ? WAX[0] : lit < -0.6 ? WAX[3] : WAX[1]; return WAX[2];
  }, WAX[0]);
  T.each((x, y) => { const dx = Math.abs(x - cx), dy = Math.abs(y - cy), k = r * 0.6; const arm = Math.pow(dx / k, 0.62) + Math.pow(dy / k, 0.62); return arm <= 1.06 ? (x - cx + y - cy < 0 ? WAX[4] : WAX[3]) : -1; });
}

function scroll(w, h, { tears, seed, frame, wax }) {
  const l = SIDE, r = w - 1 - SIDE, cy = h - 4 - BACK;
  return [w, h, (T) => { behind(T, r, cy); sheet(T, l, r, cy, tears, seed); corners(T, ...frame); front(T, l, r, seed + 20); seal(T, ...wax, 12); }];
}

/** Caixinha para esticar: contorno, luz em cima, sombra embaixo e os cantos cortados. */
function box(w, h, line, hi, fill, low, cut = 1) {
  return [w, h, (T) => T.each((x, y) => {
    const dx = Math.min(x, w - 1 - x), dy = Math.min(y, h - 1 - y); if (dx + dy < cut) return; if (dx === 0 || dy === 0 || dx + dy === cut) return line;
    return y === 1 ? hi : y === h - 2 ? low : fill;
  })];
}

/** O botão com o mouse em cima: pedaço de mapa velho, laranja e queimado na beira. O meio se repete. */
function oldMap(w, h) {
  const rand = rng(31), spots = new Set(); for (let k = 0; k < 7; k++) { const x = 5 + Math.floor(rand() * (w - 14)), y = 4 + Math.floor(rand() * (h - 8)), n = 2 + Math.floor(rand() * 4); for (let i = 0; i < n; i++) spots.add(y * w + x + i); }
  return [w, h, (T) => T.each((x, y) => {
    const dx = Math.min(x, w - 1 - x), dy = Math.min(y, h - 1 - y), e = Math.min(dx, dy); if (dx + dy < 2) return; if (e === 0 || dx + dy === 2) return LINE;
    if (e === 1 || dx + dy < 5) return BURNT[0]; if (e === 2) return (x * 5 + y * 3) % 7 < 3 ? BURNT[0] : BURNT[1]; if (e === 3) return (x * 3 + y * 5) % 11 < 4 ? BURNT[1] : BURNT[2];
    return spots.has(y * w + x) ? BURNT[x % 2 ? 1 : 3] : BURNT[2];
  })];
}

// ---------------------------------------------------------------- lista

const PIECES = {
  menu: scroll(224, 182, { seed: 4, tears: [[-1, 58, 4], [1, 78, 5], [-1, 118, 3], [1, 134, 3]], frame: [33, 41, 190, 146], wax: [112, 135] }),
  configuracoes: scroll(352, 264, { seed: 11, tears: [[-1, 71, 5], [1, 58, 3], [1, 128, 5], [-1, 163, 3], [-1, 205, 4], [1, 196, 3]], frame: [31, 41, 320, 230], wax: [70, 220] }),
  botao: box(12, 12, LINE, PAPER[6], PAPER[5], PAPER[2], 2),
  botao_sobre: oldMap(36, 24),
  botao_apertado: box(12, 12, LINE, WAX[1], WAX[2], WAX[3], 2),
  tecla: box(12, 12, PAPER[1], PAPER[2], PAPER[4], PAPER[5], 1),
  foco: [12, 12, (T) => T.each((x, y) => { const e = Math.min(x, y, 11 - x, 11 - y), s = Math.min(x, 11 - x) + Math.min(y, 11 - y); return s < 1 ? -1 : e === 0 ? BURNT[0] : e === 1 ? 0xe27a22 : -1; })],
  aba: [12, 12, (T) => T.each((x, y) => { const dx = Math.min(x, 11 - x); if (dx + y < 2) return; return dx === 0 || y === 0 || dx + y === 2 ? LINE : y === 1 ? WAX[4] : y > 9 ? WAX[1] : WAX[2]; })],
  aba_fechada: [12, 12, (T) => T.each((x, y) => { const dx = Math.min(x, 11 - x); if (y < 1 || dx + y < 3) return; return dx === 0 || y === 1 || dx + y === 3 ? PAPER[0] : y === 2 ? PAPER[4] : y > 9 ? PAPER[1] : PAPER[2]; })],
  trilho: box(12, 6, LINE, PAPER[0], PAPER[1], PAPER[2], 1),
  trilho_cheio: box(12, 6, LINE, VIOLET[3], VIOLET[2], VIOLET[1], 1),
  puxador: [15, 15, (T) => knob(T, WAX)],
  puxador_sobre: [15, 15, (T) => knob(T, [WAX[1], WAX[2], WAX[3], WAX[4], 0xffc4ae])],
  rolagem: box(5, 8, PAPER[1], PAPER[2], PAPER[2], PAPER[2], 1),
  rolagem_barra: box(5, 8, LINE, WOOD[3], WOOD[2], WOOD[1], 1),
};

/** Selo pequeno que corre no controle de volume. */
function knob(T, wax) {
  T.shape((x, y) => { const d = Math.hypot(x - 7, y - 7), lit = 14 - x - y; if (d > 6.3) return; return d > 4.6 ? (lit > 2 ? wax[4] : lit > -4 ? wax[3] : wax[1]) : d > 3.6 ? wax[1] : wax[2]; }, LINE);
  T.star(7, 7, 2, wax[4], wax[4]);
}

mkdirSync(OUT, { recursive: true }); const done = {};
for (const [id, [w, h, draw]] of Object.entries(PIECES)) { const T = new Grade(w, h); draw(T); done[id] = T.picture(); writeFileSync(join(OUT, id + ".png"), png(done[id])); }
console.log(`${Object.keys(PIECES).length} desenhados`);

const at = process.argv.indexOf("--folha");
if (at > 0) { // os dois pergaminhos lado a lado, 3 vezes maiores
  const W = 224 + 352 + 24, H = 280, px = new Uint8Array(W * H * 4); for (let i = 0; i < W * H; i++) px.set([34, 26, 46, 255], i * 4);
  const put = (p, X, Y) => { for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const s = (y * p.w + x) * 4; if (p.px[s + 3]) px.set(p.px.subarray(s, s + 4), ((Y + y) * W + X + x) * 4); } };
  put(done.menu, 8, 8); put(done.configuracoes, 240, 8);
  Object.keys(PIECES).slice(2).forEach((id, k) => put(done[id], 8 + (k % 5) * 40, 200 + Math.floor(k / 5) * 26));
  writeFileSync(process.argv[at + 1], png(enlarge({ w: W, h: H, px }, 3)));
}
