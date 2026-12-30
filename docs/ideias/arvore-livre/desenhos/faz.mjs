// Junta tudo em ../arvore.html (abre sozinha no navegador) e tira as imagens. Uso: node faz.mjs [caminho do Chrome] [parte do nome da imagem]
import { readFileSync, writeFileSync, mkdtempSync } from 'node:fs';
import { execFile } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
const AQUI = dirname(fileURLToPath(import.meta.url)), a = (f) => join(AQUI, f), t = (f) => readFileSync(a(f), 'utf8'), b64 = (f, m) => `data:${m};base64,` + readFileSync(a(f)).toString('base64');
const FONTES = '../../../../art/fontes/', HTML = a('../arvore.html');
const R = { J12: b64(FONTES + 'Jacquard12-Regular.ttf', 'font/ttf'), J24: b64(FONTES + 'Jacquard24-Regular.ttf', 'font/ttf'), MAGOS: b64('magos.png', 'image/png'), DADOS: t('dados.js'), CEU: t('ceu.js'), PAGINA: t('pagina.js') };
let h = t('modelo.html'); for (const k in R) h = h.replaceAll('@@' + k + '@@', () => R[k]); writeFileSync(HTML, h);

const FOGO = 'fogo/ataque/0*2 fogo/ataque/2 fogo/dash/0*3 fogo/q/0 fogo/q/1*3 fogo/q/2*2 fogo/r/1*2 fogo/r/3 fogo/marca/1 fogo/marca/2*2 fogo/e/3';
const FOTOS = {
  '1-ceu': { a: 'fogo', c: 'fogo', e: FOGO }, '2-dentro-do-fogo': { v: 'fogo', a: 'q', c: 'fogo', e: FOGO }, '3-dentro-da-q': { v: 'fogo/q', a: '0/1', c: 'fogo', e: FOGO },
  '4-dentro-do-gelo': { v: 'gelo' }, '5-so-no-auto-ataque': { v: 'raio/ataque', a: '3/2', c: 'raio', e: 'raio/ataque/0*3 raio/ataque/1*3 raio/ataque/2*3 raio/ataque/3*2' } };

// a sexta imagem: os pontos de hoje e os novos, com a mesma conta que desenha o céu, três vezes maiores que na tela
const PONTOS = `<!doctype html><meta charset=utf-8><style>@font-face{font-family:J12;src:url(${R.J12})}@font-face{font-family:J24;src:url(${R.J24})}body{margin:0;width:1290px;height:800px;background:#0b0716;color:#a99ec0;font:42px/42px J12}
main{display:grid;grid-template-columns:210px repeat(3,360px);place-items:center;grid-template-rows:90px 340px 340px}h2{font:43px/43px J24;color:#e8b13a;margin:0}figure{margin:0;text-align:center}figure canvas{width:270px;height:270px;image-rendering:pixelated;display:block}</style>
<canvas id=ceu hidden></canvas><canvas id=estrelas hidden></canvas><main></main><script>const COR=[[255,233,160],[255,106,34]],F=(m)=>new Function(${JSON.stringify(R.CEU)}.replace('MAIS = 1','MAIS = '+m)+';return (e)=>{W=H=30;ox=oy=0;tela=pt.createImageData(30,30);buf=tela.data;pontoCeu(15,15,4+MAIS,e,arguments[0],e===1?Math.PI*1.625-3.75:-4.04,1);return tela}')(COR);
let h='<i></i><h2>Trancada</h2><h2>Pronta</h2><h2>Acesa</h2>';['Hoje','Novo'].forEach((n,m)=>{h+='<h2>'+n+'</h2>'+[0,1,2].map((e)=>'<figure><canvas width=30 height=30 data-m='+m+' data-e='+e+'></canvas><span></span></figure>').join('')});document.querySelector('main').innerHTML=h;
const D=[F(0),F(1)];document.querySelectorAll('figure canvas').forEach((c)=>{const t=D[c.dataset.m](+c.dataset.e);c.getContext('2d').putImageData(t,0,0);let a=30,b=0;for(let i=3;i<t.data.length;i+=4)if(t.data[i]){const x=(i>>2)%30;a=Math.min(a,x);b=Math.max(b,x)}c.nextSibling.textContent=(b-a+1)*3+' pixels'})</script>`;
const pasta = () => mkdtempSync(join(tmpdir(), 'arvore-')), [CH, so = ''] = process.argv.slice(2), P6 = join(pasta(), 'pontos.html'); writeFileSync(P6, PONTOS);
const LISTA = [...Object.keys(FOTOS).map((n) => [n, '1920,1080', pathToFileURL(HTML).href + '#' + new URLSearchParams({ t: 3.2, ...FOTOS[n] })]), ['6-pontos-hoje-e-novos', '1290,800', pathToFileURL(P6).href]];
if (CH) await Promise.all(LISTA.filter(([n]) => n.includes(so)).map(([n, tam, url]) => new Promise((ok, no) => execFile(CH, ['--headless=new', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--hide-scrollbars', '--user-data-dir=' + pasta(),
  '--window-size=' + tam, '--virtual-time-budget=3000', '--enable-logging=stderr', '--screenshot=' + a(`../${n}.png`), url],
(e, _, err) => { console.log(n, err.split('\n').filter((l) => /FALHOU|Uncaught/.test(l)).join(' ') || 'ok'); e ? no(e) : ok(); }))));
