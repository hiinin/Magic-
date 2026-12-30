// O que vira folha de animação: nome, efeito, cores e tamanho. 24 pixels = 1 unidade do jogo.
//
// `size` é o raio (ou altura/alcance) em pixels que o desenho cobre. Folhas da mesma `family` são o mesmo
// efeito em tamanhos diferentes: o jogo pega a que chega mais perto da área da habilidade.
// `seeds` com mais de um número gera versões diferentes na mesma folha, para não repetir sempre igual.

import { manaShot, explosion, voltBlast, flameBurst, flame, strike, orb, hit, flash, beam, disc, meteor, cyclone } from "./effects.mjs";
import { frostBlast, gust, lance, chip, prison, stake } from "./gelo.mjs";
import { trueBlast, trueBreath, truePyre, burningStake, trueHit, trueFlame, trueBurst } from "./fogo_verdadeiro.mjs";

/** Cores de cada elemento, do escuro ao claro. */
export const PALETTES = {
  mana: ["#0a1440", "#2138a8", "#3a6ae0", "#5aa0ff", "#9ee6ff", "#c8f4ff", "#e8faff", "#ffffff"],
  fogo: ["#3a0a0a", "#7a1210", "#a5140c", "#d8341a", "#ff6a22", "#ff9a32", "#ffc85a", "#ffe9a0", "#ffffff"],
  raio: ["#1d1040", "#3c2490", "#6a42dc", "#a07aff", "#ffd83a", "#ffe97a", "#fffbd0", "#ffffff"],
  gelo: ["#10285c", "#1f4f98", "#2f7fc8", "#4fb0e8", "#7fd6fa", "#b4eeff", "#e2fbff", "#ffffff"],
  plasma: ["#2a0838", "#5c1470", "#a81e8c", "#e0406c", "#ff7a3c", "#ffb070", "#fff0e0", "#ffffff"],
  // Fogo Verdadeiro: roxo, com a borda azul-índigo e o miolo rosado. As mesmas cores da chama do mago dele
  vapor: ["#140c42", "#2734c4", "#4a2fe0", "#6a32ec", "#8a3cf8", "#a857fa", "#c878fe", "#ecaeff", "#ffecff"],
  tormenta: ["#081c34", "#0e3a60", "#145a86", "#1f94a8", "#4ae0c8", "#9cf4e4", "#eafffb", "#ffffff"],
};

/** O gelo que nasce do Fogo Verdadeiro: lilás em vez de azul-claro. */
const LILAC = ["#1c1460", "#3a2eb0", "#5c4ae0", "#8464f6", "#a884ff", "#c8a8ff", "#e4ceff", "#fff6ff"];

const list = [];
const add = (name, make, options, extra = {}) => list.push({ name, make, options, ...extra });
/** Efeito pronto do PixelFX, só com outras cores (e outro quadro, se precisar). */
const stock = (name, id, options, extra = {}) => list.push({ name, stock: id, options, ...extra });
const sizes = (family, make, options, key, table, extra = {}) => {
  for (const [suffix, px] of Object.entries(table)) add(`${family}_${suffix}`, make, { ...options, [key]: px }, { family, size: px, ...extra });
};

const { mana, fogo, raio, gelo, plasma, vapor, tormenta } = PALETTES;

// fogo
stock("fogo_bola", "fire/fireball", { palette: fogo, radius: 6 }, { fps: 20 });
sizes("fogo_meteoro", meteor, { palette: fogo }, "r", { p: 11, g: 21 }, { fps: 20 });
sizes("fogo_explosao", explosion, { palette: fogo }, "r", { p: 26, m: 43, g: 78 }, { fps: 20 });
add("fogo_labareda", flameBurst, { palette: fogo, h: 36 }, { fps: 20, seeds: [3, 8], size: 14 });
sizes("fogo_chama", flame, { palette: fogo, embers: 4 }, "h", { p: 11, m: 18 }, { fps: 15, seeds: [5, 12] });
add("fogo_chama_g", flame, { palette: fogo, h: 32, w: 1.7, embers: 6 }, { family: "fogo_chama", size: 32, fps: 15, seeds: [5, 12] });

// raio
add("raio_queda", strike, { palette: raio }, { fps: 30, seeds: [5, 11, 23] });
sizes("raio_orbe", orb, { palette: raio }, "r", { p: 7, m: 10, g: 14 }, { fps: 30 });
sizes("raio_explosao", voltBlast, { palette: raio }, "r", { p: 28, m: 48, g: 82 }, { fps: 30, seeds: [4, 12] });
add("raio_estalo", hit, { palette: raio }, { fps: 30, seeds: [3, 9] });

// gelo
add("gelo_lanca", lance, { palette: gelo }, { fps: 20 });
sizes("gelo_estaca", stake, { palette: gelo }, "len", { p: 24, m: 38, g: 56 }, { fps: 25, seeds: [3, 14] });
sizes("gelo_explosao", frostBlast, { palette: gelo }, "r", { p: 28, m: 48, g: 82 }, { fps: 25 });
add("gelo_estalo", chip, { palette: gelo }, { fps: 30, seeds: [3, 9] });
add("gelo_rajada", gust, { palette: gelo, r: 24 }, { fps: 15, seeds: [4, 13], size: 24 });
add("gelo_prisao", prison, { palette: gelo, h: 42 }, { fps: 15, size: 42 });

// plasma = raio + fogo
stock("plasma_bola", "projectiles/plasma-shot", { palette: plasma, size: 6.5 }, { fps: 20 });
sizes("plasma_explosao", explosion, { palette: plasma, smoke: false, arcs: true, seed: 4 }, "r", { p: 28, m: 45, g: 78 }, { fps: 20 });
sizes("plasma_chama", flame, { palette: plasma, embers: 5 }, "h", { p: 11, m: 18 }, { fps: 15, seeds: [7, 16] });
add("plasma_labareda", flameBurst, { palette: plasma, h: 38 }, { fps: 20, seeds: [5, 9], size: 14 });
add("plasma_queda", strike, { palette: plasma, thick: 2 }, { fps: 30, seeds: [7, 19] });
add("plasma_estalo", hit, { palette: plasma }, { fps: 30, seeds: [3, 9] });
add("plasma_orbe", orb, { palette: plasma, r: 11, arcs: 4 }, { fps: 30, size: 11 });
sizes("plasma_feixe", beam, { palette: plasma }, "half", { p: 16, m: 24, g: 34 }, { fps: 30 });

// vapor = fogo + gelo: o Fogo Verdadeiro (o id continua "vapor")
const twin = { palette: vapor, ice: LILAC };
sizes("vapor_sopro", trueBreath, twin, "reach", { p: 120, m: 165, g: 220 }, { fps: 24, seeds: [11, 26] });
sizes("vapor_explosao", trueBlast, twin, "r", { p: 28, m: 46, g: 78 }, { fps: 20 });
sizes("vapor_chama", trueFlame, twin, "h", { p: 11, m: 18 }, { fps: 15, seeds: [5, 12] });
add("vapor_chama_g", trueFlame, { ...twin, h: 32, w: 1.7 }, { family: "vapor_chama", size: 32, fps: 15, seeds: [5, 12] });
add("vapor_labareda", trueBurst, { ...twin, h: 36 }, { fps: 20, seeds: [3, 8], size: 14 });
add("vapor_pira_p", truePyre, { ...twin, h: 62, w: 8 }, { family: "vapor_pira", size: 62, fps: 20, seeds: [4, 9] });
add("vapor_pira_g", truePyre, { ...twin, h: 120, w: 15 }, { family: "vapor_pira", size: 120, fps: 20 });
sizes("vapor_estaca", burningStake, twin, "len", { p: 26, m: 40 }, { fps: 20, seeds: [6, 17] });
add("vapor_prisao", prison, { palette: LILAC, h: 42 }, { fps: 15, size: 42 });
sizes("vapor_geada", frostBlast, { palette: LILAC }, "r", { p: 28, m: 44 }, { fps: 25 });
add("vapor_estalo", trueHit, twin, { fps: 30, seeds: [3, 9] });

// tormenta = gelo + raio
sizes("tormenta_disco", disc, { palette: tormenta }, "r", { p: 13, m: 18, g: 25 }, { fps: 30 });
add("tormenta_ciclone_p", cyclone, { palette: tormenta, h: 78, r: 34 }, { family: "tormenta_ciclone", size: 34, fps: 20 });
add("tormenta_ciclone_m", cyclone, { palette: tormenta, h: 100, r: 50 }, { family: "tormenta_ciclone", size: 50, fps: 20 });
add("tormenta_ciclone_g", cyclone, { palette: tormenta, h: 128, r: 72 }, { family: "tormenta_ciclone", size: 72, fps: 20 });
sizes("tormenta_explosao", frostBlast, { palette: tormenta, arcs: true }, "r", { p: 28, m: 48, g: 82 }, { fps: 25 });
add("tormenta_estaca", stake, { palette: tormenta, len: 42, zap: true }, { fps: 25, seeds: [5, 21], size: 42 });
add("tormenta_queda", strike, { palette: tormenta, thick: 1.9 }, { fps: 30, seeds: [9, 31] });
add("tormenta_estalo", chip, { palette: tormenta, zap: true }, { fps: 30, seeds: [3, 9] });

// ponta do cajado e mana pura
for (const [id, palette] of Object.entries(PALETTES)) add(`${id}_clarao`, flash, { palette }, { fps: 30 });
add("mana_bola", manaShot, { palette: mana }, { fps: 20 });
add("mana_estalo", hit, { palette: mana, r: 12 }, { fps: 30, seeds: [3, 9] });

export const RECIPES = list;
