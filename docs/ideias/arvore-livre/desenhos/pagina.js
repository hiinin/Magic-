// Três céus, um dentro do outro. nivel 0 = todas as constelações · 1 = dentro de uma · 2 = dentro de uma habilidade.
const $ = (i) => document.getElementById(i), ELS = ['fogo', 'raio', 'gelo', 'plasma', 'vapor', 'tormenta'], MAGOS = ['mana', 'fogo', 'raio', 'gelo', 'plasma', 'vapor', 'tormenta'];
const C = Object.fromEntries(Object.entries(COR).map(([k, v]) => [k, v.map(rgb)])), MANA = C.mana;
const lerp = (a, b, t) => a + (b - a) * t, lp = (p, q, t) => [lerp(p[0], q[0], t), lerp(p[1], q[1], t)], suave = (t) => (t < .5 ? 4 * t ** 3 : 1 - (2 - 2 * t) ** 3 / 2);
const soma = (a) => a.reduce((x, y) => x + y, 0), entre = (v, a, b) => Math.max(a, Math.min(b, v)), plural = (n, um, varios) => `${n} ${n === 1 ? um : varios}`;
const FOTO = new URLSearchParams(location.hash.slice(1)), CALMO = matchMedia('(prefers-reduced-motion: reduce)').matches;

// ---------------------------------------------------------------- lugares, em 1920x1080
const MEIO = [[735, 575], [735, 520], [735, 800]];
const ANEIS = [[[322, 207], [570, 366], [812, 520]], [[190, 128], [430, 300], [690, 470]], [[220, 220], [400, 400], [570, 570]]];
// no céu de fora: centro, escala, meia área de clique e lugar do nome
const FORA = {
  fogo: [735, 285, .4, .63, 195, 215, 905, 88], raio: [400, 790, .42, .48, 205, 170, 130, 1000], gelo: [1060, 780, .42, .6, 200, 185, 1345, 1010],
  plasma: [349, 346, .36, .42, 185, 155, 130, 152], vapor: [1150, 338, .36, .42, 185, 155, 1320, 118], tormenta: [735, 875, .26, .42, 135, 145, 600, 1046] };
// dentro da constelação, em volta da classe: ataque, dash, marca, q, e, r
const DENTRO = {
  fogo: [[-110, 290], [-425, 110], [425, 130], [-300, -165], [310, -150], [30, -310]], raio: [[-90, 290], [-420, 110], [330, 165], [-370, -205], [420, -120], [90, -310]],
  gelo: [[0, 290], [-400, 150], [400, 150], [-400, -150], [400, -150], [0, -300]], plasma: [[-60, 290], [-440, 90], [440, 90], [-360, -190], [360, -190], [0, -310]],
  vapor: [[90, 290], [-380, 160], [430, 90], [-390, -130], [330, -200], [-60, -310]], tormenta: [[-100, 290], [-450, 60], [370, 150], [-330, -210], [430, -180], [40, -300]] };
// dentro da habilidade: para que lado fica a 1ª, a 2ª e a 3ª estrela de cada caminho (graus); cada passo fica num anel
const CAMINHOS = {
  fogo: [[-166, -153, -149], [-113, -119, -105], [-57, -75, -69], [-8, -21, -36]], raio: [[-172, -150, -150], [-122, -102, -114], [-58, -78, -66], [-8, -30, -30]],
  gelo: [[-150, -150, -150], [-110, -110, -110], [-70, -70, -70], [-30, -30, -30]], plasma: [[-170, -160, -150], [-118, -112, -106], [-62, -68, -74], [-10, -20, -30]],
  vapor: [[-164, -152, -144], [-106, -116, -100], [-82, -66, -78], [-16, -28, -36]], tormenta: [[-176, -164, -148], [-128, -118, -104], [-84, -74, -60], [-46, -40, -30]] };
const ACIMA = ['tormenta/3/1']; // o nome vai em cima, para a linha não passar por ele
const EM_VOLTA = ['r', 'e', 'marca', 'ataque', 'dash', 'q']; // a ordem delas em roda
const lugar0 = (c, h) => { const o = DENTRO[c][HAB.indexOf(h)], f = FORA[c]; return [f[0] + o[0] * f[2], f[1] + o[1] * f[3]]; };
const lugar1 = (c, h) => { const o = DENTRO[c][HAB.indexOf(h)]; return [MEIO[1][0] + o[0], MEIO[1][1] + o[1]]; };
const lugar2 = (c, i, k) => { const w = CAMINHOS[c][i][k] * Math.PI / 180, r = ANEIS[2][k][0]; return [MEIO[2][0] + Math.cos(w) * r, MEIO[2][1] + Math.sin(w) * r]; };

// ---------------------------------------------------------------- escolhas
let nivel = 0, el = 'fogo', hab = 'q', alvo = null, v1 = 0, v2 = 0, T = 0, aviso = '', tecl = false, classes = [];
const nv = {}, nasceu = {}, forca = {};
const NV = (c, h) => nv[c + '/' + h] || [0, 0, 0, 0], total = () => soma(Object.values(nv).map(soma)), nomeDe = (c) => CEU[c].nome;
const fusao = () => (classes.length < 2 ? null : Object.keys(PAIS).find((f) => PAIS[f].every((e) => classes.includes(e))));
const quem = () => fusao() || classes[0] || 'mana', tem = (c) => (PAIS[c] ? fusao() === c : classes.includes(c));
/** Por que as estrelas de `c` não acendem ('' = acendem; escolher a classe vem junto). */
const recusa = (c) => (tem(c) ? '' : PAIS[c] ? `Escolha antes: ${PAIS[c].map(nomeDe).join(' e ')}.` : classes.length < 2 ? '' : 'Só dá para ter 2 elementos: apague um primeiro.');
const estado = (i, k) => { const n = NV(el, hab)[i]; return k < n ? 2 : k === n && !recusa(el) && total() < LIM ? 1 : 0; };
const nasce = (id) => { nasceu[id] = T; }, idade = (id) => (id in nasceu ? T - nasceu[id] : 9);
function escolhe(c) { if (!tem(c) && !PAIS[c]) { classes.push(c); nasce(c); if (fusao()) nasce(fusao()); } }
/** Tira o que ficou sem classe. */
function solta() { for (const id in nv) if (!tem(id.split('/')[0])) delete nv[id]; }
const dentroDe = (c) => soma(HAB.map((h) => soma(NV(c, h))));
/** Quantas apagam junto com a classe, contando as da fusão que ela sustenta. */
const caem = (c) => dentroDe(c) + (fusao() && PAIS[fusao()].includes(c) ? dentroDe(fusao()) : 0);

function clica(id) {
  aviso = '';
  if (nivel === 0) return id === 'mana' ? limpa() : vai(1, id);
  if (nivel === 1 && id !== 'classe') return vai(2, el, id);
  if (nivel === 1) {
    if (PAIS[el]) aviso = recusa(el);
    else if (tem(el)) { classes = classes.filter((c) => c !== el); solta(); } else if (!(aviso = recusa(el))) escolhe(el);
  } else {
    const [i, k] = id.split('/').map(Number), a = nv[el + '/' + hab] ??= [0, 0, 0, 0], n = a[i];
    if (k < n) a[i] = k;
    else if (!(aviso = recusa(el) || (k > n ? `Acenda antes: ${estrela(el, hab, i, n)[0]}.` : total() >= LIM ? `As ${LIM} estrelas já foram usadas: apague uma para trocar.` : ''))) { escolhe(el); a[i]++; nasce([el, hab, i, k].join('/')); }
  }
  atualiza();
}
/** Apaga só o que está na tela: tudo, a constelação ou a habilidade. */
function limpa() {
  aviso = '';
  for (const id in nv) if (nivel === 0 || (nivel === 1 ? id.startsWith(el + '/') : id === el + '/' + hab)) delete nv[id];
  if (nivel === 0) classes = [];
  atualiza();
}
let indo = false;
/** Entra ou sai de um céu: os textos somem, os pontos andam, os textos novos aparecem. */
function vai(n, c = el, h = hab) {
  if (c !== el) v1 = v2 = 0; else if (h !== hab) v2 = 0;
  nivel = n; el = c; hab = h; alvo = null; aviso = ''; $('camada').classList.add('some'); $('cabeca').classList.add('some'); $('pe').classList.add('some'); painel(); indo = true;
}
const volta1 = () => nivel && vai(nivel - 1);

// ---------------------------------------------------------------- textos e áreas de clique (por cima do céu)
const area = (id, [x, y], w, h, nome) => `<button class="area" data-i="${id}" aria-label="${nome}" style="left:${Math.round(x - w / 2)}px;top:${Math.round(y - h / 2)}px;width:${w}px;height:${h}px"></button>`;
/** lado: 0 no meio, -1 à esquerda do ponto, 1 à direita. */
const rotulo = (id, x, y, lado, classe, html) => `<button class="rotulo ${classe}" data-i="${id}" data-l="${lado}" tabindex="-1" aria-hidden="true" style="left:${Math.round(x)}px;top:${Math.round(y)}px">${html}</button>`;
function monta() {
  const cor = css(claro(C[el][1], .15)), H = CEU[el].hab[hab]; let h = '';
  if (nivel === 0) {
    for (const c of ELS) { const f = FORA[c]; h += area(c, f, f[4] * 2, f[5] * 2, nomeDe(c)) + rotulo(c, f[6], f[7] - 22, 0, 'grande', nomeDe(c)); }
    h += area('mana', MEIO[0], 110, 110, 'Mana Pura: apaga todas');
  }
  if (nivel === 1) {
    h += area('classe', MEIO[1], 124, 124, CEU[el].classe) + rotulo('classe', MEIO[1][0] + 70, MEIO[1][1] - 11, 1, 'pequeno', '');
    for (const b of HAB) { const p = lugar1(el, b), n = CEU[el].hab[b].n; h += area(b, p, 150, 150, `${tecla(el, b)}: ${n}`) + rotulo(b, p[0], p[1] + (p[1] < MEIO[1][1] ? -104 : 60), 0, 'grande', `<b>${tecla(el, b)}</b> ${n}`); }
  }
  if (nivel === 2) for (let i = 0; i < 4; i++) {
    const [x, y] = lugar2(el, i, 2); h += `<div class="caminho" style="left:${Math.round(x)}px;top:${Math.round(y - 112)}px">${CAM[i][0]}<small>${CAM[i][1]}</small></div>`;
    for (let k = 0; k < 3; k++) { const p = lugar2(el, i, k), l = ACIMA.includes(`${el}/${i}/${k}`) ? 0 : i < 2 ? -1 : 1, n = estrela(el, hab, i, k)[0]; h += area(`${i}/${k}`, p, 92, 92, `${CAM[i][0]}: ${n}`) + rotulo(`${i}/${k}`, p[0] + l * (k === 2 ? 44 : 34), p[1] - (l ? 11 : 50), l, 'pequeno', n); }
  }
  $('camada').innerHTML = h;
  $('titulo').textContent = ['Céu dos elementos', nomeDe(el), H.n][nivel]; $('titulo').style.color = nivel ? cor : '';
  $('sub').textContent = ['Clique numa constelação para entrar nela · até 2 elementos', 'Clique numa habilidade para entrar nela · Esc volta', `${tecla(el, hab)} de ${nomeDe(el)} · clique acende e apaga uma estrela · Esc volta`][nivel];
  $('pe').textContent = ['', CEU[el].desc, H.t][nivel];
  for (const i of ['camada', 'cabeca', 'pe']) $(i).classList.remove('some');
  atualiza();
}
/** Cores dos textos: apontada branca, acesa clara, o resto apagado (como no jogo). */
function atualiza() {
  for (const b of $('camada').querySelectorAll('.rotulo')) {
    const id = b.dataset.i, em = id === alvo; let cor = [169, 158, 192], ver = true, a = 1;
    if (nivel === 0) { cor = C[id][1]; a = tem(id) || em ? 1 : .6; } else if (id === 'classe') { b.textContent = PAIS[el] ? (tem(el) ? CEU[el].classe : `Precisa de ${PAIS[el].map(nomeDe).join(' e ')}`) : tem(el) ? CEU[el].classe : 'Clique para escolher'; if (tem(el)) cor = claro(C[el][1], .45); }
    else if (nivel === 1) { cor = claro(C[el][1], soma(NV(el, id)) ? .45 : .1); a = recusa(el) && !em ? .6 : 1; } else { const e = estado(...id.split('/').map(Number)); ver = e > 0 || em; if (e === 2) cor = claro(C[el][1], .45); }
    b.style.color = em ? '#fff' : css(cor); b.style.opacity = a; b.style.visibility = ver ? '' : 'hidden'; b.style.zIndex = em ? 1 : 0;
  }
  for (const b of $('camada').querySelectorAll('.area')) { const id = b.dataset.i; if (nivel === 2) b.setAttribute('aria-pressed', estado(...id.split('/').map(Number)) === 2); }
  painel();
}
function aponta(id) { if (id === alvo) return; alvo = id; aviso = ''; atualiza(); }

// ---------------------------------------------------------------- painel da direita
const linha = (nome, val, classe = '') => `<p class="${classe}"><span>${nome}</span><b>${val}</b></p>`;
/** Uma especificação da habilidade. Com uma estrela apontada, mostra de quanto para quanto ela leva. */
function espec(i) {
  const n = NV(el, hab)[i], [ai, ak] = (alvo || '9/9').split('/').map(Number), novo = ai === i ? Math.max(n, ak + 1) : n, a = valor(el, hab, i, n), b = valor(el, hab, i, novo);
  return linha(rotulo_(i), a === b ? a : `<small>${a.replace(/ blocos?$/, '')} ›</small> ${b}`, ai === i ? 'viva' : n ? 'subiu' : '');
}
const rotulo_ = (i) => rotuloDe(el, hab, i);
function painel() {
  const dono = nivel ? el : quem(), H = CEU[el].hab[hab], cor = css(claro(C[nivel ? el : C[alvo] ? alvo : 'mana'][1], .15)), usadas = `${total()} de ${LIM} estrelas acesas`;
  $('mago').style.backgroundPositionY = -252 * MAGOS.indexOf(dono) + 'px';
  $('pnome').textContent = nivel === 2 ? H.n : dono === 'mana' ? 'Mana pura' : CEU[dono].classe; $('pnome').style.color = css(C[dono][1]);
  let r, nome, sub = '', texto, nota = '';
  if (nivel === 0) {
    const q = CEU[dono]?.hab;
    r = q ? HAB.filter((h) => h !== 'marca').map((h) => `${TECLA[h]}: ${q[h].n}${q[h].mana ? ` (${valor(dono, h, 0, NV(dono, h)[0])}, ${q[h].mana} mana)` : ''}`).join('<br>') + `<br><br>${usadas}` : 'Nenhuma classe escolhida.<br><br>Entre em Fogo, Raio ou Gelo e escolha a sua. Com dois elementos, abre também a fusão deles.';
    if (alvo === 'mana') [nome, sub, texto, nota] = ['Mana Pura', 'O centro do céu', 'O começo do mago, sempre acesa.', 'Clique para apagar todas as outras.'];
    else if (alvo) [nome, sub, texto, nota] = [nomeDe(alvo), PAIS[alvo] ? `Fusão de ${PAIS[alvo].map(nomeDe).join(' e ')}` : 'Elemento', CEU[alvo].desc, (dentroDe(alvo) ? plural(dentroDe(alvo), 'estrela acesa', 'estrelas acesas') + ' aqui.<br>' : '') + 'Clique para entrar.'];
    else [nome, texto] = ['Aponte uma constelação', 'Clique nela para entrar e ver as habilidades.'];
  } else if (nivel === 1) {
    r = linha('Dano', '+15%', 'subiu') + linha('Área', '+5%', 'subiu') + `Bônus só por ter a classe (exemplo).<br><br>${usadas}`;
    const cl = CEU[el].classe, n = caem(el);
    if (alvo === 'classe') [nome, sub, texto, nota] = [cl, 'A classe', tem(el) ? 'Classe escolhida. As seis habilidades estão abertas.' : 'Escolher a classe já dá o bônus e abre as seis habilidades.',
      PAIS[el] ? (tem(el) ? 'Acesa enquanto você tiver os dois elementos.' : recusa(el)) : tem(el) ? `Clique para apagar${n ? `, junto com ${plural(n, 'estrela', 'estrelas')}` : ''}.` : recusa(el) || 'Clique para escolher.'];
    else if (alvo) [nome, sub, texto, nota] = [CEU[el].hab[alvo].n, `${tecla(el, alvo)} · ${soma(NV(el, alvo))} de 12 estrelas`, CEU[el].hab[alvo].t, 'Clique para entrar.'];
    else [nome, texto, nota] = ['Aponte uma habilidade', 'Dá para subir uma só, ou um pouco de cada.', recusa(el)];
  } else {
    r = [0, 1, 2, 3].map(espec).join('') + (H.mana ? linha('Mana', H.mana) : '');
    if (alvo) {
      const [i, k] = alvo.split('/').map(Number), n = NV(el, hab)[i], e = estado(i, k), [a, b] = estrela(el, hab, i, k);
      [nome, sub, texto] = [a, `${CAM[i][0]} · ${k + 1} de 3`, b];
      nota = e === 2 ? `Acesa. Clique para apagar${n - k > 1 ? `, junto com ${n - k === 2 ? 'a seguinte' : 'as 2 seguintes'}` : ''}.` : e === 1 ? `Clique para acender.` : recusa(el) || (k > n ? `Acenda antes: ${estrela(el, hab, i, n)[0]}.` : `As ${LIM} estrelas já foram usadas.`);
      if (e < 2) nota += `<br>${usadas}.`;
    } else [nome, texto, nota] = ['Aponte uma estrela', 'Cada caminho melhora uma coisa. Dá para misturar os quatro.', recusa(el) || usadas + '.'];
  }
  $('presumo').innerHTML = r; $('inome').textContent = nome; $('inome').style.color = alvo ? cor : ''; $('isub').textContent = sub; $('itexto').textContent = texto; $('pnota').innerHTML = nota; $('aviso').textContent = aviso;
  $('sai').style.visibility = nivel ? '' : 'hidden';
}

// ---------------------------------------------------------------- o céu
function desenha() {
  buf.fill(0);
  const e1 = suave(v1), e2 = suave(v2), a0 = entre(1 - v1 * 1.7, 0, 1), a1 = entre(1 - v2 * 1.7, 0, 1), f0 = FORA[el], h1 = lugar1(el, hab), z = ([x, y]) => [x / Z, y / Z];
  // ao entrar, o resto do céu se afasta de onde se clicou
  const F = lp(f0, MEIO[1], e1), S = lerp(1, 3.2, e1), fora = ([x, y]) => [F[0] + (x - f0[0]) * S, F[1] + (y - f0[1]) * S];
  const G = lp(h1, MEIO[2], e2), S2 = lerp(1, 2.6, e2), dentro = ([x, y]) => [G[0] + (x - h1[0]) * S2, G[1] + (y - h1[1]) * S2];
  const onde = (c, p0, p1) => z(c === el ? dentro(lp(p0, p1, e1)) : fora(p0)), veu = (c) => (c === el ? lerp(1, a1, e1) : a0);
  const m = lp(lp(MEIO[0], MEIO[1], e1), MEIO[2], e2);
  aneis(m[0] / Z, m[1] / Z, ANEIS[0].map((r, i) => lp(lp(r, ANEIS[1][i], e1), ANEIS[2][i], e2).map((v) => v / Z)), T, 1, lerp(1e3, 293, Math.sqrt(e2)));
  // o desenho apagado de cada constelação
  for (const c of ELS) {
    const eu = c === el, em = nivel === 0 && alvo === c, base = em ? .5 : .1 + .24 * forca[c], a = eu ? lerp(base, lerp(.2, .1, e2), e1) : base * a0; if (a < .01) continue;
    DESENHO[c].forEach((l, i) => { const p = l.map((q, j) => (eu ? z(lp(q, GRANDE[c][i][j], e1)) : z(fora(q)))); for (let j = 1; j < p.length; j++) risco(p[j - 1], p[j], C[c][1], a); });
  }
  const est = (p, tam, e, cor, a, id, apontado) => {
    if (a < .02) return; const [x, y] = p, w = idade(id); pontoCeu(x, y, Math.round(tam), e, cor, T, a, w);
    let k = e === 2 ? entre((w - .2) / .25, 0, 1) : 0, r = (tam * 3.2 + Math.sin(T * 2 + x) * 1.5) * (.6 + .4 * k); if (w < .9) r += 26 * Math.max(0, w - .22) * (.9 - w) * 4;
    luz(Math.round(x), Math.round(y), r, cor[1], .75 * Math.max(k, apontado ? .35 : 0) * a);
  };
  // ligações entre constelações e a Mana Pura
  const cl = (c) => onde(c, FORA[c], MEIO[1]), mana = z(fora(MEIO[0]));
  if (a0 > .02) {
    for (const c of ELS) for (const de of PAIS[c] || ['mana']) fio(de === 'mana' ? mana : cl(de), cl(c), de === 'mana' ? 16 : 9, 9, tem(c) ? 2 : !PAIS[c] && !recusa(c) ? 1 : 0, C[c][1], T, a0, idade(c), alvo === c && nivel === 0);
    est(mana, 8 + MAIS, 2, MANA, a0, 'mana', alvo === 'mana'); roda(...mana, 15, MANA[1], T, a0);
  }
  // cada constelação: a classe no meio e as seis habilidades em volta
  for (const c of ELS) {
    const eu = c === el, a = veu(c); if (a < .02 && !(eu && v2 > 0)) continue;
    const ok = !recusa(c), centro = cl(c), g = eu ? e1 : 0;
    for (const h of HAB) {
      const n = NV(c, h), s = soma(n), p = onde(c, lugar0(c, h), lugar1(c, h)), aqui = eu && h === hab, ah = aqui ? 1 : a; if (ah < .02) continue;
      const e = s ? 2 : ok && (tem(c) || g > .5) ? 1 : 0, em = eu && nivel === 1 && alvo === h, R = lerp(7.4, 15, g);
      fio(centro, p, lerp(8, 17, g), R + 2, e, C[c][1], T, a * (aqui ? a1 : 1), idade([c, h, 'liga'].join('/')), em);
      volta(p[0], p[1], aqui ? lerp(R, 20, e2) : R, n, C[c], T, ah, em);
      est(p, (aqui ? lerp(lerp(4, 6, g), 8, e2) : lerp(4, 6, g)) + MAIS, aqui && v2 > .3 && ok ? 2 : e, C[c], ah, '', em);
      if (em) mira(Math.round(p[0]), Math.round(p[1]), 18, 18, T);
    }
    est(centro, lerp(6, 8, g) + MAIS, tem(c) ? 2 : ok ? 1 : 0, C[c], a, c, eu && nivel === 1 && alvo === 'classe');
    if (eu && g > .05) roda(...centro, lerp(8, 17, g), C[c][1], T, a * g * (tem(c) ? 1 : .6));
    if (eu && nivel === 1 && alvo === 'classe') mira(Math.round(centro[0]), Math.round(centro[1]), 23, 23, T);
    if (nivel === 0 && alvo === c) mira(Math.round(centro[0]), Math.round(centro[1]), 13, 13, T);
    if (g < .5) { const o = EM_VOLTA.map((h) => onde(c, lugar0(c, h), lugar1(c, h))); o.forEach((p, i) => fio(p, o[(i + 1) % 6], 10, 10, 0, C[c][1], T, .7 * a * (1 - 2 * g))); }
  }
  if (nivel === 0 && alvo === 'mana') mira(...mana.map(Math.round), 21, 21, T);
  // dentro da habilidade: quatro caminhos de três estrelas
  if (v2 > .1) {
    const a = entre((v2 - .2) / .6, 0, 1), n = NV(el, hab), O = z(G);
    for (let i = 0; i < 4; i++) for (let k = 0; k < 3; k++) {
      const p = z(lp(G, lugar2(el, i, k), e2)), de = k ? z(lp(G, lugar2(el, i, k - 1), e2)) : O, e = k < n[i] ? 2 : estado(i, k), em = nivel === 2 && alvo === `${i}/${k}`, tam = (k === 2 ? 7 : 4) + MAIS, id = [el, hab, i, k].join('/');
      fio(de, p, k ? 6 : 23, tam + 2, e, C[el][1], T, a, idade(id), em); est(p, tam, e, C[el], a, id, em);
      if (em) mira(Math.round(p[0]), Math.round(p[1]), tam + 6, tam + 6, T);
    }
  }
  // nuvens: cada constelação tinge o céu em volta dela, e enche a tela quando se entra
  const nuvens = ELS.map((c) => { const eu = c === el, p = eu ? lp(lp(NUVEM[c], MEIO[1], e1), [735, 560], e2) : fora(NUVEM[c]); return { x: p[0] / Z, y: p[1] / Z, f: eu ? lerp(forca[c], .85, e1) : forca[c] * a0, w: eu ? lerp(1, 2.3, e1) : a0 > .01 ? S : 0, c: C[c][1] }; });
  if (a0 > .01) nuvens.push({ x: mana[0], y: mana[1], f: .35 * a0, w: 1, c: [115, 89, 242] });
  pintaCeu(T, [lerp(lerp(245, f0[0] / Z, e1), lerp(f0[0] / Z, f0[0] / Z + (h1[0] - MEIO[1][0]) / Z / 2, e2), e1), lerp(180, f0[1] / Z + (h1[1] - MEIO[1][1]) / Z / 2 * e2, e1), lerp(lerp(1, 1.7, e1), 2.5, e2)], nuvens);
  pt.putImageData(tela, 0, 0);
}
// centro da nuvem de cada uma, como no jogo
const NUVEM = Object.fromEntries(ELS.map((c) => { const w = { fogo: -90, raio: 148, gelo: 32 }[c] * Math.PI / 180; if (w) return [c, [MEIO[0][0] + Math.cos(w) * 405, MEIO[0][1] + Math.sin(w) * 324]]; const l = DESENHO[c].map((p) => p[p.length >> 1]); return [c, [0, 1].map((j) => soma(l.map((p) => p[j])) / l.length)]; }));
ELS.forEach((c) => { forca[c] = 0; });

function passo(dt) {
  T += dt; const anda = (v, alvoV, r) => (CALMO ? alvoV : v < alvoV ? Math.min(alvoV, v + dt * r) : Math.max(alvoV, v - dt * r));
  v2 = anda(v2, nivel > 1 ? 1 : 0, 1.9); if (v2 < .4 || nivel) v1 = anda(v1, nivel ? 1 : 0, 1.8);
  if (indo && Math.abs(v1 - (nivel ? 1 : 0)) < .2 && Math.abs(v2 - (nivel > 1 ? 1 : 0)) < .2) { indo = false; monta(); if (tecl) $('camada').querySelector('[data-i]')?.focus(); }
  for (const c of ELS) forca[c] = anda(forca[c], Math.min(1, (tem(c) ? 1 : 0) + (nivel === 0 && alvo === c ? .45 : 0)), 1.6);
  $('mago').style.backgroundPositionX = -420 * (Math.floor(T * 8) % 12) + 'px';
}
function mede() {
  const lw = innerWidth || 1920, lh = innerHeight || 1080, k = Math.min(lw / 1920, lh / 1080), x = (lw - 1920 * k) / 2, y = (lh - 1080 * k) / 2; // 0 = aberta numa aba ainda escondida
  $('palco').style.transform = `translate(${x}px,${y}px) scale(${k})`; medeCeu(k, x, y, lw, lh);
}
let antes = 0;
function quadro(agora) { passo(Math.min(.3, (agora - antes) / 1000 || 0)); antes = agora; desenha(); requestAnimationFrame(quadro); }

// ---------------------------------------------------------------- mouse e teclado
const doQue = (e) => e.target.closest?.('[data-i]')?.dataset.i;
$('camada').addEventListener('click', (e) => { const id = doQue(e); if (id) clica(id); });
for (const ev of ['pointerover', 'focusin']) $('camada').addEventListener(ev, (e) => { const id = doQue(e); if (id) aponta(id); });
$('limpar').onclick = limpa; $('sai').onclick = volta1;
addEventListener('keydown', (e) => { tecl = true; if (e.key === 'Escape') volta1(); }); addEventListener('pointerdown', () => { tecl = false; }); addEventListener('resize', () => { mede(); desenha(); });

// "#v=fogo/q&a=1/0&c=fogo&e=fogo/q/1*3&t=3" abre a página pronta num ponto; com `t` ela fica parada, para as fotos
{
  const [c, h] = (FOTO.get('v') || '').split('/'); if (c) { el = c; nivel = 1; v1 = 1; } if (h) { hab = h; nivel = 2; v2 = 1; }
  (FOTO.get('c') || '').split(',').filter(Boolean).forEach((x) => classes.push(x));
  (FOTO.get('e') || '').split(' ').filter(Boolean).forEach((x) => { const [id, n = 1] = x.split('*'), [a, b, i] = id.split('/'); (nv[a + '/' + b] ??= [0, 0, 0, 0])[i] = +n; });
}
mede();
Promise.all(['J12', 'J24'].map((f) => document.fonts.load('43px ' + f))).then(() => {
  monta(); if (FOTO.has('a')) aponta(FOTO.get('a'));
  if (!FOTO.has('t')) return requestAnimationFrame(quadro);
  for (const c of ELS) forca[c] = tem(c) ? 1 : nivel === 0 && alvo === c ? .45 : 0;
  T = +FOTO.get('t'); if (FOTO.has('p')) { v1 = Math.min(1, +FOTO.get('p')); v2 = Math.max(0, +FOTO.get('p') - 1); } passo(0); desenha(); document.body.classList.add('parada'); window.PRONTA = true;
});
