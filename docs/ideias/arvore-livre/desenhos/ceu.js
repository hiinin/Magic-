// O céu do jogo, passado para a página sem mudar o desenho: o fundo é o shaders/sky_nebula.gdshader e os pontos, as
// linhas e os anéis são os de systems/ui/element_tree.gd. Tudo numa tela pequena (1 pixel dela = 3 na tela).
const Z = 3;
// Cada ponto cresce 1 pixel do céu para cada lado: 6 px na tela, o mais perto de 5 que a grade deixa.
const MAIS = 1;
const OURO = [232, 177, 58], BRANCO = [255, 255, 255];
const rgb = (s) => [1, 3, 5].map((i) => parseInt(s.substr(i, 2), 16));
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const claro = (c, t) => mix(c, BRANCO, t);
const css = (c) => `rgb(${c.map(Math.round)})`;

// ---------------------------------------------------------------- fundo e brilho (WebGL)
const FUNDO = `#version 300 es
precision highp float;precision highp int;
uniform vec2 tam,desvio;uniform vec3 cam;uniform vec4 ponto[8];uniform vec3 tinta[8];uniform float tempo;out vec4 cor;
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float v=0.,a=.5;for(int i=0;i<4;i++){v+=a*noise(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+7.3;a*=.5;}return v;}
float bayer(ivec2 p){const int m[16]=int[](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);return(float(m[(p.y&3)*4+(p.x&3)])+.5)/16.;}
void main(){
 vec2 cell=vec2(floor(gl_FragCoord.x),tam.y-1.-floor(gl_FragCoord.y)),s=cell-desvio,meio=vec2(245.,180.);
 vec2 p=cam.xy+(s-meio)/cam.z;float t=tempo*.012;
 vec2 warp=vec2(fbm(p*.011+t),fbm(p*.011+5.2-t));
 float cloud=fbm(p*.014+warp*1.7+vec2(t,-t*.6)),thick=smoothstep(.38,.82,cloud),veil=fbm(p*.03-warp*2.-t*2.);
 vec3 col=mix(vec3(.012,.008,.035),vec3(.055,.03,.12),thick);
 float band=exp(-pow((p.y-190.+(p.x-245.)*.42)/62.,2.));
 col+=vec3(.085,.055,.16)*band*(.35+thick)*(.5+veil);
 for(int i=0;i<8;i++){if(ponto[i].w<=0.)continue;vec2 d=(s-ponto[i].xy)/(vec2(78.,66.)*ponto[i].w);float near=exp(-dot(d,d)*.75);col+=tinta[i]*near*(.10+.42*ponto[i].z)*smoothstep(.3,.8,cloud*.6+veil*.55);}
 col=floor(col*26.+(bayer(ivec2(cell))-.5)*1.1+.5)/26.;
 vec2 q=s+floor((cam.xy-meio)*1.4),g=floor(q/7.),inside=q-g*7.;float h=hash(g+3.1);
 if(h>.87-.14*band){vec2 at=floor(vec2(hash(g+9.7),hash(g+21.3))*5.)+1.;float blink=.55+.45*sin(tempo*(.6+2.2*hash(g+1.7))+h*90.);
  vec3 star=mix(vec3(.62,.72,1.),vec3(1.,.88,.72),hash(g+33.));vec2 off=abs(inside-at);
  if(off.x+off.y<.5)col=max(col,star*(.2+.6*blink)*(.22+2.6*max(0.,h-.8)));else if(h>.975&&off.x+off.y<1.5)col=max(col,star*.45*blink);}
 cor=vec4(col,1.);}`;
const LUZ_V = `#version 300 es
in vec2 lugar,canto;in vec4 tom;uniform vec2 tam;out vec2 c;out vec4 k;void main(){c=canto;k=tom;gl_Position=vec4(lugar.x/tam.x*2.-1.,1.-lugar.y/tam.y*2.,0.,1.);}`;
const LUZ_F = `#version 300 es
precision highp float;in vec2 c;in vec4 k;out vec4 cor;void main(){float d=length(c);float v=d<.35?mix(1.,.28,d/.35):max(0.,mix(.28,0.,(d-.35)/.65));cor=vec4(k.rgb*k.a*v,1.);}`;
const telaCeu = document.getElementById('ceu'), telaEst = document.getElementById('estrelas');
const gl = telaCeu.getContext('webgl2', { alpha: false, antialias: false, preserveDrawingBuffer: true }), pt = telaEst.getContext('2d');
let progCeu, progLuz, folha;
function liga(v, f) {
  const p = gl.createProgram();
  for (const [tipo, src] of [[gl.VERTEX_SHADER, v], [gl.FRAGMENT_SHADER, f]]) {
    const s = gl.createShader(tipo); gl.shaderSource(s, src); gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) console.log('FALHOU shader ' + gl.getShaderInfoLog(s));
    gl.attachShader(p, s);
  }
  gl.linkProgram(p); return p;
}
if (gl) {
  progCeu = liga('#version 300 es\nin vec2 lugar;void main(){gl_Position=vec4(lugar,0.,1.);}', FUNDO); progLuz = liga(LUZ_V, LUZ_F); folha = gl.createBuffer();
} else telaCeu.style.background = '#0b0716';

let W = 640, H = 360, ox = 0, oy = 0, tela, buf, luzes = [];
/** O céu cobre a janela inteira, mesmo quando ela não é 16:9 (no jogo também). `k` = escala do desenho de 1920x1080. */
function medeCeu(k, x0, y0, largura, altura) {
  const px = Z * k; W = Math.ceil(largura / px) + 1; H = Math.ceil(altura / px) + 1; ox = Math.ceil(x0 / px); oy = Math.ceil(y0 / px);
  for (const c of [telaCeu, telaEst]) { c.width = W; c.height = H; c.style.width = W * px + 'px'; c.style.height = H * px + 'px'; c.style.left = x0 - ox * px + 'px'; c.style.top = y0 - oy * px + 'px'; }
  tela = pt.createImageData(W, H); buf = tela.data;
}
/** cam = [x, y, aproximação]; nuvens = [{x, y, f: força, w: tamanho, c: cor}] */
function pintaCeu(t, cam, nuvens) {
  if (!gl) return;
  gl.viewport(0, 0, W, H); gl.disable(gl.BLEND); gl.useProgram(progCeu);
  const u = (n) => gl.getUniformLocation(progCeu, n), P = new Float32Array(32), T = new Float32Array(24);
  nuvens.slice(0, 8).forEach((n, i) => { P.set([n.x, n.y, n.f, n.w], i * 4); T.set(n.c.map((v) => v / 255), i * 3); });
  gl.uniform2f(u('tam'), W, H); gl.uniform2f(u('desvio'), ox, oy); gl.uniform3f(u('cam'), ...cam); gl.uniform4fv(u('ponto'), P); gl.uniform3fv(u('tinta'), T); gl.uniform1f(u('tempo'), t);
  gl.bindBuffer(gl.ARRAY_BUFFER, folha); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.DYNAMIC_DRAW);
  for (let i = 0; i < 4; i++) gl.disableVertexAttribArray(i);
  const l = gl.getAttribLocation(progCeu, 'lugar'); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, 2, gl.FLOAT, false, 0, 0); gl.drawArrays(gl.TRIANGLES, 0, 3);
  if (!luzes.length) return;
  const v = [];
  for (const [x, y, r, c, a] of luzes) for (const [i, j] of [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]) v.push(x + ox + i * r, y + oy + j * r, i, j, c[0] / 255, c[1] / 255, c[2] / 255, a);
  luzes = []; gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); gl.useProgram(progLuz); gl.uniform2f(gl.getUniformLocation(progLuz, 'tam'), W, H);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(v), gl.DYNAMIC_DRAW);
  [['lugar', 2, 0], ['canto', 2, 8], ['tom', 4, 16]].forEach(([n, q, o]) => { const a = gl.getAttribLocation(progLuz, n); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, q, gl.FLOAT, false, 32, o); });
  gl.drawArrays(gl.TRIANGLES, 0, v.length / 8);
}

// ---------------------------------------------------------------- pontos (em pixels do céu)
function pt1(x, y, c, a = 1) {
  x = Math.round(x) + ox; y = Math.round(y) + oy; if (x < 0 || y < 0 || x >= W || y >= H || a <= 0) return;
  if (a > 1) a = 1; const i = (y * W + x) * 4, b = (buf[i + 3] / 255) * (1 - a), o = a + b;
  buf[i] = (c[0] * a + buf[i] * b) / o; buf[i + 1] = (c[1] * a + buf[i + 1] * b) / o; buf[i + 2] = (c[2] * a + buf[i + 2] * b) / o; buf[i + 3] = o * 255;
}
const luz = (x, y, r, c, a) => { if (a > .01 && r > .5) luzes.push([x, y, r, c, a]); };
function risco(a, b, c, o) { const dx = b[0] - a[0], dy = b[1] - a[1], n = Math.max(1, Math.ceil(Math.max(Math.abs(dx), Math.abs(dy)))); if (n > 4000) return; for (let i = 0; i < n; i++) pt1(a[0] + dx * i / n, a[1] + dy * i / n, c, o); }
/** Losango vazado: o "quadradinho" em volta da estrela. */
function losango(x, y, r, c, a) { if (r < 1) return pt1(x, y, c, a); for (let i = 0; i < r; i++) { pt1(x + i, y + i - r, c, a); pt1(x + r - i, y + i, c, a); pt1(x - i, y + r - i, c, a); pt1(x + i - r, y - i, c, a); } }
/** Estrela acesa: quatro pontas compridas, quatro curtas e o miolo claro. */
function brilha(x, y, ray, size, cor, miolo, a = 1) {
  for (const [u, v] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) for (let i = 1; i <= ray; i++) pt1(x + u * i, y + v * i, mix(miolo, cor, i / ray), (1 - .75 * i / (ray + 1)) * a);
  for (const [u, v] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) for (let i = 1; i <= size >> 1; i++) pt1(x + u * i, y + v * i, cor, (1 - .3 * i) * a);
  const m = size < 6 ? 1 : 2; for (let j = -m; j <= m; j++) for (let i = -m; i <= m; i++) if (Math.abs(i) + Math.abs(j) <= m + (m > 1 ? 1 : 0)) pt1(x + i, y + j, Math.abs(i) + Math.abs(j) < 2 ? BRANCO : miolo, a);
}
/** Uma estrela como no jogo. estado: 0 fechada, 1 pronta, 2 acesa · idade = segundos desde que acendeu. */
function pontoCeu(x, y, size, estado, C, t, a = 1, idade = 9) {
  const [miolo, cor] = C; x = Math.round(x); y = Math.round(y);
  if (estado === 0) { for (const [u, v] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) pt1(x + u, y + v, cor, .55 * a); pt1(x, y, claro(cor, .45), a); losango(x, y, (size > 4 + MAIS ? 3 : 2) + MAIS, cor, .45 * a); return; }
  if (estado === 1) { const b = .5 + .5 * Math.sin(t * 4 + x); losango(x, y, 2 + (MAIS > 0 ? 1 : 0), cor, a); pt1(x, y, BRANCO, a); losango(x, y, size + Math.round(b * 2), claro(cor, .3), (.85 - .45 * b) * a); return; }
  if (idade < .2) return pt1(x, y, cor, .6 * a);
  let ray = size + 1 + Math.round(1.2 * Math.sin(t * 2.6 + x * .7)); if (idade < .75) ray += Math.round(7 * (.75 - idade));
  brilha(x, y, ray, size, cor, miolo, a);
  if (idade < .8) { const r = (idade - .2) * 34; for (let i = 0; i < 28; i++) pt1(x + Math.cos(i * Math.PI / 14) * r, y + Math.sin(i * Math.PI / 14) * r, miolo, (1 - idade / .8) * a); }
}
/** A estrela do meio (no jogo, a Mana Pura): anel de pontinhos girando, com quatro losangos. */
function roda(x, y, raio, cor, t, a = 1) {
  const g = t * .35, n = Math.round(raio * 1.6);
  for (let i = 0; i < n; i++) { const w = Math.PI * 2 * i / n + g; pt1(x + Math.cos(w) * raio, y + Math.sin(w) * raio, cor, (i % 3 ? .8 : .25) * a); }
  for (let i = 0; i < 4; i++) { const w = Math.PI / 2 * i - g; losango(Math.round(x + Math.cos(w) * raio), Math.round(y + Math.sin(w) * raio), 1, claro(cor, .35), a); }
}
/** Ligação entre duas estrelas. estado: 0 pontinhos, 1 pontinhos correndo (dá para acender), 2 linha acesa. */
function fio(a, b, ra, rb, estado, cor, t, o = 1, idade = 9, forte = false) {
  const D = Math.hypot(b[0] - a[0], b[1] - a[1]), L = D - ra - rb; if (L <= 0) return;
  const u = [(b[0] - a[0]) / D, (b[1] - a[1]) / D], q = [a[0] + u[0] * ra, a[1] + u[1] * ra], em = (d) => [q[0] + u[0] * d, q[1] + u[1] * d];
  if (estado < 2) { for (let d = estado ? (t * 7) % 4 : 0; d < L; d += 4) pt1(...em(d), forte ? BRANCO : cor, (forte || estado ? .9 : .5) * o); return; }
  const ate = Math.min(1, idade / .22) * L; risco(q, em(ate), cor, .85 * o);
  if (ate < L) { for (let i = 0; i < 5; i++) pt1(...em(Math.max(0, ate - i)), BRANCO, 1 - i * .18); return; }
  const c = (t * 26 + q[0] * 3 + q[1]) % 110; for (let i = 0; i < 7; i++) if (c - i > 0 && c - i < L) pt1(...em(c - i), mix(cor, BRANCO, .85), (1 - i * .14) * o);
}
/** Anéis de astrolábio: giram bem devagar, com um marcador que corre em cada um. */
/** `corte` = altura a partir da qual eles somem (dentro da habilidade, para não riscar o texto de baixo). */
function aneis(x, y, eixos, t, a, corte = 1e4) {
  eixos.forEach(([rx, ry], i) => {
    const giro = t * .02 * (i % 2 ? -1 : 1), n = 120 + i * 60;
    for (let k = 0; k < n; k++) { const w = Math.PI * 2 * k / n + giro, c = Math.cos(w), s = Math.sin(w), X = x + c * rx, Y = y + s * ry; if (Y > corte) continue; if (k % 15 === 0) for (let j = 0; j < 4; j++) pt1(X + c * (j - 1.5), Y + s * (j - 1.5), OURO, .85 * a); else pt1(X, Y, OURO, (k % 3 ? .34 : .6) * a); }
    const w = t * (.09 - .02 * i) + i * 2.2, X = Math.round(x + Math.cos(w) * rx), Y = Math.round(y + Math.sin(w) * ry); if (Y < corte) for (const [u, v] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) pt1(X + u, Y + v, u || v ? OURO : [255, 231, 168], (u || v ? .8 : 1) * a);
  });
}
function mira(x, y, rx, ry, t, n = 4) { const p = Math.round(Math.sin(t * 5)), a = Math.round(rx) + p, b = Math.round(ry) + p; for (const [u, v] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) for (let i = 0; i < n; i++) { pt1(x + u * (a - i), y + v * b, BRANCO); pt1(x + u * a, y + v * (b - i), BRANCO); } }
/** Os 12 pontinhos em volta de uma habilidade: um por melhoria, em quatro grupos de três. `n` = quantos acesos por grupo. */
function volta(x, y, raio, n, C, t, a, forte) {
  for (let i = 0; i < 4; i++) for (let k = 0; k < 3; k++) {
    const w = Math.PI / 2 * i + .37 + k * .42 - Math.PI + t * .1, X = x + Math.cos(w) * raio, Y = y + Math.sin(w) * raio, on = k < n[i];
    pt1(X, Y, on ? BRANCO : C[1], (on ? 1 : forte ? .8 : .5) * a);
    if (on && raio > 11) for (const [u, v] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) pt1(X + u, Y + v, C[1], .9 * a);
  }
}

// ---------------------------------------------------------------- o desenho apagado atrás de cada constelação
const CARTA = {
  fogo: { at: [735, 575], g: -90, k: [.765, 1], liso: 1, f: [[[60, 0], [140, -95], [262, -150], [390, -172], [590, -196], [500, -106], [560, -58], [712, 0], [560, 60], [500, 108], [586, 198], [390, 172], [262, 150], [140, 95], [60, 0]]] },
  raio: { at: [735, 575], g: 148, k: [1, 1], f: [[[62, 0], [214, -112], [262, -30], [424, -176], [470, -44], [712, 34], [480, 120], [440, 44], [300, 164], [232, 74], [62, 0]]] },
  gelo: { at: [1060, 1152], g: -90, k: [1, 1] }, plasma: { at: [478, 418], g: -151, k: [1.42, 1.42] },
  vapor: { at: [992, 418], g: -29, k: [1.42, 1.42], liso: 1, f: [[[-34, 0], [10, -64], [82, -104], [178, -112], [150, -66], [258, 2], [156, 62], [190, 112], [84, 102], [12, 62], [-34, 0]]] },
  tormenta: { at: [735, 752], g: 90, k: [1.3, 1.9] } };
{
  const T = Math.PI * 2, ge = [], pl = [], to = [], aro = [];
  for (let i = 0; i < 6; i++) { const a = T * i / 6, p = (k, g = 0) => [372 + Math.cos(a + g) * 270 * k, Math.sin(a + g) * 270 * k]; ge.push([p(.1), p(1)]); for (const k of [.34, .56, .76]) ge.push([p(k + .17, .32), p(k), p(k + .17, -.32)]); }
  for (let i = 0; i < 37; i++) { const a = T * i / 36, c = Math.cos(a), s = Math.sin(a), l = i % 6 === 0; aro.push([104 + c * 112, s * 100]); if (i % 3 === 0) pl.push([[104 + c * 124, s * 111], [104 + c * (l ? 158 : 140), s * (l ? 141 : 125)]]); }
  for (let b = 0; b < 3; b++) { const l = []; for (let i = 0; i < 26; i++) { const a = T * (b / 3 + i / 26 * .8), r = 14 + i * 4.2; l.push([100 + Math.cos(a) * r, Math.sin(a) * r * .8]); } to.push(l); }
  pl.push(aro); CARTA.gelo.f = ge; CARTA.plasma.f = pl; CARTA.tormenta.f = to;
}
const eixo = (g) => { const a = g * Math.PI / 180, x = [Math.cos(a), Math.sin(a)]; return [x, [-x[1], x[0]]]; };
const alisa = (p) => { const o = []; for (let i = 0; i < p.length - 1; i++) { const a = p[Math.max(i - 1, 0)], b = p[i], c = p[i + 1], d = p[Math.min(i + 2, p.length - 1)]; for (let k = 0; k < 8; k++) { const t = k / 8; o.push([0, 1].map((j) => .5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t))); } } o.push(p.at(-1)); return o; };
const tracos = (carta, c) => { const { at, g, k } = carta, [e, d] = eixo(g), { f, liso } = CARTA[c]; return f.map((l) => { const p = l.map(([x, y]) => [0, 1].map((j) => at[j] + e[j] * x * k[0] + d[j] * y * k[1])); return liso ? alisa(p) : p; }); };
// o mesmo desenho no céu de fora (como hoje) e, em pé e grande, dentro da constelação
const DESENHO = Object.fromEntries(Object.keys(CARTA).map((c) => [c, tracos(CARTA[c], c)]));
const GRANDE = Object.fromEntries(Object.entries({
  fogo: [735, 985, -90, 1.24, 1.9], raio: [1010, 95, 122, 1.28, 1.6], gelo: [735, 1030, -90, 1.37, 2.1], plasma: [735, 801, -90, 2.7, 4.3], vapor: [735, 850, -90, 2.75, 3], tormenta: [735, 810, -90, 2.9, 3.4],
}).map(([c, [x, y, g, a, b]]) => [c, tracos({ at: [x, y], g, k: [a, b] }, c)]));
