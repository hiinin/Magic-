const $=i=>document.getElementById(i),Z=3,LIM=13,cp=$('ceu').getContext('2d'),bp=$('brilho').getContext('2d'),p=$('est').getContext('2d');
const rgb=s=>[1,3,5].map(i=>parseInt(s.substr(i,2),16)),al=(s,a)=>`rgba(${rgb(s)},${a})`,mix=(a,b,t)=>{const x=rgb(a),y=rgb(b);return'#'+x.map((v,i)=>Math.round(v+(y[i]-v)*t).toString(16).padStart(2,'0')).join('')};
// ---- regras
let acesas=new Set(),vista=null,sel=null,hover=null,t0=-1e4;
const eleAcesos=()=>ELS.filter(e=>acesas.has(e+'/inicio')),tot=()=>acesas.size;
const pais=s=>s.de.length?(s.passo===4&&MAPA[s.dono].leque?s.de.every(d=>acesas.has(d)):s.de.some(d=>acesas.has(d))):true;
// foco: só um rumo passa da 2ª estrela (nas fusões, da 1ª), e no máximo dois rumos são abertos. Vale para o céu inteiro.
const fundo=s=>s.rumo!==undefined&&s.passo>=(s.total==2?1:2);
const abertos=()=>[...new Set([...acesas].map(q=>S[q].rumo).filter(r=>r!==undefined))];
const foco=()=>{for(const q of acesas)if(fundo(S[q]))return S[q].rumo;return null};
const Rn=i=>RUMOS[i][0]+RUMOS[i].slice(1).toLowerCase();
function fechada(s){if(s.rumo===undefined||acesas.has(s.id))return'';const f=foco(),a=abertos();
 if(!a.includes(s.rumo)&&a.length>1)return f===null?`Você já abriu dois rumos: <b>${a.map(Rn).join('</b> e <b>')}</b>. Apague um deles para abrir este.`:`Rumo fechado. Seu foco é <b>${Rn(f)}</b> e seu apoio é <b>${Rn(a.find(r=>r!==f))}</b>.`;
 if(fundo(s)&&f!==null&&f!==s.rumo)return`Seu foco é <b>${Rn(f)}</b>. Neste rumo você só vai até a ${s.total==2?1:2}ª estrela.`;return''}
function impede(id){const s=S[id],d=s.dono,e=eleAcesos(),fx=fechada(s);if(fx)return fx;
 if(!pais(s)){const f=s.de.filter(q=>!acesas.has(q)).map(q=>S[q].nome);return`Acenda antes: <b>${f.join('</b> e <b>')}</b>.`}
 if(d=='mana'&&e.length)return'A Mana Pura só vale <b>sem nenhum elemento</b> aceso.';
 if(ELS.includes(d)&&[...acesas].some(q=>q.startsWith('mana/')))return'Apague a <b>Mana Pura</b> antes: ela só vale sem elementos.';
 if(ELS.includes(d)&&!e.includes(d)&&e.length>1)return'Você já tem <b>2 elementos</b>, o máximo.';
 if(PAIS[d]){const f=PAIS[d].filter(q=>!acesas.has(q+'/marca'));if(f.length)return`Acenda antes a marca de <b>${f.map(q=>NOME[q][0]+NOME[q].slice(1).toLowerCase()).join('</b> e <b>')}</b>.`}
 if(tot()>=LIM)return`Você já usou as <b>${LIM} estrelas</b>. Apague alguma.`;return''}
function acende(id){if(acesas.has(id)||impede(id))return false;acesas.add(id);t0=performance.now();return true}
function solta(){for(let m=1;m;){m=0;for(const q of[...acesas]){const s=S[q];if(!pais(s)||(PAIS[s.dono]&&!PAIS[s.dono].every(e=>acesas.has(e+'/marca')))){acesas.delete(q);m=1}}}}
function caem(id){const g=new Set(acesas);acesas.delete(id);solta();const n=g.size-acesas.size-1;acesas=g;return n}
function apaga(id){acesas.delete(id);solta()}
// dormindo: com dois elementos, o que é só do puro não vale
const dorme=s=>ELS.includes(s.dono)&&eleAcesos().length>1&&(s.tipo=='golpe'||s.tipo=='coroa'||/\/m[123]$/.test(s.id));
// ---- ceu (o do jogo)
const fr=x=>x-Math.floor(x),hash=(x,y)=>{x=fr(x*123.34);y=fr(y*456.21);const d=x*(x+45.32)+y*(y+45.32);x+=d;y+=d;return fr(x*y)};
const noise=(x,y)=>{const i=Math.floor(x),j=Math.floor(y);let f=x-i,k=y-j;f=f*f*(3-2*f);k=k*k*(3-2*k);const a=hash(i,j),b=hash(i+1,j),d=hash(i,j+1),e=hash(i+1,j+1);return(a+(b-a)*f)*(1-k)+(d+(e-d)*f)*k};
const fbm=(x,y)=>{let v=0,a=.5;for(let i=0;i<4;i++){v+=a*noise(x,y);[x,y]=[1.6*x-1.2*y+7.3,1.2*x+1.6*y+7.3];a*=.5}return v};
const ss=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)},BY=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5],ceus={};
function ceu(chave,spots){if(!ceus[chave]){const w=640,h=360,im=cp.createImageData(w,h);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const a=fbm(x*.011+3,y*.011),b=fbm(x*.011+8.2,y*.011+5.2),cl=fbm(x*.014+a*1.7,y*.014+b*1.7),th=ss(.38,.82,cl),ve=fbm(x*.03-a*2,y*.03-b*2);let col=[.012+.043*th,.008+.022*th,.035+.085*th];const band=Math.exp(-(((y-190+(x-245)*.42)/62)**2)),q=band*(.35+th)*(.5+ve);col[0]+=.075*q;col[1]+=.05*q;col[2]+=.14*q;
 for(const s of spots){const dx=(x-s.x/Z)/s.sx,dy=(y-s.y/Z)/s.sy,n=Math.exp(-(dx*dx+dy*dy)*.75)*s.f*ss(.3,.8,cl*.6+ve*.55);s.c.forEach((v,i)=>col[i]+=v*n)}
 const d=(BY[(y&3)*4+(x&3)]+.5)/16-.5;col=col.map(v=>Math.floor(v*26+d*1.1+.5)/26);const gx=Math.floor(x/7),gy=Math.floor(y/7),hh=hash(gx+3.1,gy+3.1);
 if(hh>.9-.1*band){const o=Math.abs(x-gx*7-Math.floor(hash(gx+9.7,gy+9.7)*5)-1)+Math.abs(y-gy*7-Math.floor(hash(gx+21.3,gy+21.3)*5)-1),k=.3+.5*hash(gx+1.7,gy+1.7),st=hash(gx+33,gy+33);if(o<.5)col=col.map((v,i)=>Math.max(v,[.62+.38*st,.72+.16*st,1-.28*st][i]*k*(.2+2.2*(hh-.8))))}
 const i=(y*w+x)*4;im.data.set([col[0]*255,col[1]*255,col[2]*255,255],i)}ceus[chave]=im}cp.putImageData(ceus[chave],0,0)}
const tinta=(d,x,y,f,sx,sy)=>({x,y,f,sx,sy,c:rgb(C[d][1]).map((v,i)=>v/255*.7+rgb(C[d][2])[i]/255*.3)});
// ---- desenho
const LUG={fogo:[720,206,.365],mana:[720,566,.29],tormenta:[720,900,.27],raio:[262,806,.37],gelo:[1178,806,.37],plasma:[250,372,.27],vapor:[1190,372,.27]};
const pos=s=>{if(vista)return[s.x*10,s.y*10];const[X,Y,k]=LUG[s.dono];return[X+(s.x-72)*10*k,Y+(s.y-54)*10*k]};
const pd=(x,y,c)=>{p.fillStyle=c;p.fillRect(Math.round(x),Math.round(y),1,1)};
function linha(a,b,c,o,ra=0,rb=0,passo=.5){const dx=(b[0]-a[0])/Z,dy=(b[1]-a[1])/Z,L=Math.hypot(dx,dy);p.fillStyle=al(c,o);let ux,uy;for(let d=ra;d<=L-rb;d+=passo){const x=Math.round(a[0]/Z+dx*d/L),y=Math.round(a[1]/Z+dy*d/L);if(x!==ux||y!==uy)p.fillRect(x,y,1,1);ux=x;uy=y}}
function aro(x,y,r,c,o,falha=0,giro=0){p.fillStyle=al(c,o);const vi=new Set;for(let a=0;a<6.2832;a+=.7/r){if(falha&&Math.sin((a+giro)*falha)<0)continue;const X=Math.round(x+Math.cos(a)*r),Y=Math.round(y+Math.sin(a)*r),k=X*999+Y;if(!vi.has(k)){vi.add(k);p.fillRect(X,Y,1,1)}}}
function cheio(x,y,r,c){p.fillStyle=c;for(let j=-Math.ceil(r);j<=r;j++){const q=r*r-j*j;if(q>=0){const m=Math.floor(Math.sqrt(q));p.fillRect(x-m,y+j,2*m+1,1)}}}
function raios(x,y,n,k,m,o=1){for(let i=1;i<=n;i++)for(const[u,v]of[[1,0],[-1,0],[0,1],[0,-1]])pd(x+u*i,y+v*i,al(mix(k,m,i/n),o*(1-.8*i/(n+1))))}
function luz(x,y,r,c,a){x/=2;y/=2;r/=2;const q=bp.createRadialGradient(x,y,0,x,y,r);q.addColorStop(0,al(c,a));q.addColorStop(.35,al(c,a*.35));q.addColorStop(1,al(c,0));bp.fillStyle=q;bp.fillRect(x-r,y-r,2*r,2*r)}
const RAIO={numero:8,golpe:10,marca:11,magia:13,coroa:17};
function desenha(ts){p.clearRect(0,0,640,360);bp.clearRect(0,0,960,540);const t=ts/1000;
 if(!vista){const at=(d,k)=>pos(S[d+'/'+k]);for(const f in PAIS)for(const e of PAIS[f])linha(at(e,'marca'),at(f,'inicio'),C[f][1],.34,6,4,4);for(const e of ELS)linha(at('mana','marca'),at(e,'inicio'),C[e][1],acesas.has(e+'/inicio')?.9:.4,34,4,acesas.has(e+'/inicio')?.5:4)}
 for(const id in S){const s=S[id];if(vista&&s.dono!=vista)continue;const b=pos(s);for(const q of s.de){const a=S[q],on=acesas.has(id)&&acesas.has(q),h=!vista&&hover==s.dono;linha(pos(a),b,on?C[s.dono][1]:mix(C[s.dono][1],'#8a86a8',.25),on?1:vista&&fechada(s)?.13:h?.75:.42,vista?RAIO[a.tipo]+2:2,vista?RAIO[s.tipo]+2:2);if(on&&vista){const u=fr(t*.35+s.x*.07),A=pos(a);luz(A[0]+(b[0]-A[0])*u,A[1]+(b[1]-A[1])*u,16,'#ffffff',.5)}}}
 for(const id in S){const s=S[id];if(vista&&s.dono!=vista)continue;const[X,Y]=pos(s),x=Math.round(X/Z),y=Math.round(Y/Z),[k,m]=C[s.dono],on=acesas.has(id),pisca=.5+.5*Math.sin(t*1.7+s.x*3+s.y);
  if(!vista){const n={numero:1,golpe:2,marca:3,magia:2,coroa:3}[s.tipo],h=hover==s.dono;pd(x,y,'#ffffff');if(n>1){for(const[u,v]of[[1,0],[-1,0],[0,1],[0,-1]])pd(x+u,y+v,al(k,on||h?1:.85))}if(n>2)raios(x,y,on?6:4,k,m,on||h?1:.55+.35*pisca);luz(X,Y,on?46:n>2?34:n>1?24:16,m,on?.8:h?.6:.28+.14*pisca);continue}
  const R=RAIO[s.tipo],livre=!on&&!impede(id),q=sel==id,hv=hover==id,ic=s.tipo=='magia'||s.tipo=='coroa',fe=!!fechada(s);p.globalAlpha=fe&&!q&&!hv?.3:1;
  if(!ic){cheio(x,y,R-1,on?mix(m,'#0a0616',.55):'#0c0820');aro(x,y,R,on?k:livre?m:mix(m,'#6d6690',.55),on||livre?1:.75);
   if(on){cheio(x,y,s.tipo=='numero'?2:3,'#ffffff');raios(x,y,R+4,'#ffffff',m)}else{const c1=livre||hv?'#ffffff':mix(m,'#b8b2d6',.5);if(s.tipo=='numero')cheio(x,y,1,c1);else{pd(x,y,c1);raios(x,y,4,c1,m,livre?1:.8)}}}
  luz(X,Y,ic?R*7:R*(on?9:6),m,on?.62:livre?.3+.14*pisca:fe?.03:.13);p.globalAlpha=1;
  if(livre&&!q)aro(x,y,R+3+pisca*1.6,m,.55-.35*pisca);if(hv||q)aro(x,y,R+(ic?4:3),'#ffffff',q?1:.6,q?4:0,t*.8);
  if(q)luz(X,Y,R*8,'#ffffff',.22)}
 const f=(ts-t0)/600;if(f<1&&sel&&vista){const[X,Y]=pos(S[sel]);aro(X/Z,Y/Z,RAIO[S[sel].tipo]+f*34,C[vista][0],1-f);luz(X,Y,260*(1-f)+60,C[vista][1],1-f)}}
// ---- textos e icones por cima do ceu
const img=(n,k)=>`<img src="${IMG[n]}" style="width:${k}px;height:${k}px" alt="">`;
function monta(){let h='';if(!vista){$('titulo').innerHTML='<span style="color:#e6b24a">Céu dos elementos</span><small>Escolha uma constelação para ver de perto</small>';
  for(const d in LUG){const[X,Y,k]=LUG[d],o={fogo:[-250,60],mana:[-245,-100],tormenta:[-180,85],raio:[-130,-190],gelo:[0,204],plasma:[0,-152],vapor:[0,-190]}[d];h+=`<div class="txt" data-d="${d}" style="left:${X+o[0]}px;top:${Y+o[1]}px;font-size:${PAIS[d]?21:27}px;color:${C[d][1]}">${NOME[d]}${PAIS[d]?`<small>${PAIS[d].join(' + ')}</small>`:d=='mana'?'<small>sem elemento</small>':''}</div>`}
  ceu('todo',Object.keys(LUG).map(d=>tinta(d,LUG[d][0],LUG[d][1],PAIS[d]?.2:.28,PAIS[d]?70:85,PAIS[d]?55:70)))}
 else{$('titulo').innerHTML=`<span style="color:${C[vista][1]}">${NOME[vista]}</span>`+(PAIS[vista]?`<small>${PAIS[vista].join(' + ')}</small>`:vista=='mana'?'<small>só sem elemento</small>':'');ceu(vista,[tinta(vista,720,540,.42,190,150)]);
  for(const id in S){const s=S[id];if(s.dono!=vista)continue;const x=s.x*10,y=s.y*10,on=acesas.has(id),ap=on?1:fechada(s)?.22:impede(id)?.6:.92,f=foco(),ab=abertos(),tag=s.tipo!='coroa'?'':f===s.rumo?'foco':f!==null&&ab.includes(s.rumo)?'apoio':fechada(s)?'fechado':'';
   if(s.tipo=='coroa'){h+=`<div class="ic" style="left:${x}px;top:${y}px;width:96px;height:96px"><div class="fundo" style="width:80px;height:80px"></div><div style="opacity:${ap}">${img(s.ico,64)}</div><div style="opacity:${on?1:Math.min(1,ap*1.5)}">${img('moldura_'+vista,96)}</div></div><div class="txt" style="left:${x}px;top:${y+50}px;font-size:20px;color:${tag=='foco'?C[vista][1]:tag=='fechado'?'#6f6890':'#d8d0f2'}">${RUMOS[s.rumo]}${tag?`<small style="color:${tag=='foco'?'#fff':tag=='fechado'?'#6f6890':'#b3abd6'}">${tag}</small>`:''}</div>`}
   else if(s.tipo=='magia')h+=`<div class="ic" style="left:${x}px;top:${y}px;width:74px;height:74px;box-sizing:border-box;border:3px solid ${on?C[vista][1]:mix(C[vista][1],'#1a1430',.45)};background:#07040f"><div style="opacity:${ap}">${img(s.ico,64)}</div></div>`}}
 $('camada').innerHTML=h;nota()}
function nota(){document.querySelector('#dica')?.remove();if(!vista||!hover||hover==sel)return;const s=S[hover],e=document.createElement('div');e.id='dica';e.className='txt';const bx=s.y*10<130?s.y*10+RAIO[s.tipo]*3+(s.tipo=='coroa'?40:14):s.y*10-RAIO[s.tipo]*3-46;e.style.cssText=`left:${Math.max(150,Math.min(1290,s.x*10))}px;top:${bx}px;font-size:21px;color:#fff`;e.textContent=s.nome;$('camada').append(e)}
function painel(){const s=sel&&S[sel],d=vista,A=$('acao'),q=$('quadro');A.className='';A.style.visibility='visible';$('voltar').style.display=d?'':'none';
 if(s){q.innerHTML=`<div class="ic" style="left:50%;top:50%;width:192px;height:192px"><div class="fundo" style="width:160px;height:160px"></div>${img(s.ico,128)}${img('moldura_'+s.dono,192)}</div>`;$('nome').textContent=s.nome;$('nome').style.color=C[s.dono][1];$('linha').textContent=s.linha;$('texto').textContent=s.texto;const on=acesas.has(sel),im=on?'':impede(sel);
  if(on){const n=caem(sel);$('precisa').innerHTML=dorme(s)?'Adormecida: só vale com <b>1 elemento</b>.':n?`Se apagar, ${n==1?'<b>1 estrela</b> que depende':`<b>${n} estrelas</b> que dependem`} dela ${n==1?'apaga':'apagam'} junto.`:'';A.textContent='Apagar';A.className='apaga';A.disabled=false}else{const de=!im&&fundo(s)&&foco()===null;$('precisa').innerHTML=de?`Esta estrela define o seu <b>foco</b>. Depois dela, só ${Rn(s.rumo)} vai até o fim.`:im;A.textContent=im?'Bloqueada':de?`Acender e focar em ${Rn(s.rumo)}`:'Acender estrela';A.disabled=!!im}}
 else{const e=d||hover;q.innerHTML=d?`<div class="ic" style="left:50%;top:50%;width:192px;height:192px"><div class="fundo" style="width:160px;height:160px"></div>${img(ICO[d][0],128)}${img('moldura_'+d,192)}</div>`:`<div class="ic" style="left:50%;top:50%;width:192px;height:192px"><div class="fundo" style="width:160px;height:160px"></div>${img(e?ICO[e][0]:'mana',128)}${img('moldura_'+(e||'mana'),192)}</div>`;$('nome').textContent=d||e?NOME[d||e]:'Escolha o seu caminho';$('nome').style.color=d||e?C[d||e][1]:'#e6b24a';$('linha').textContent=d?'Clique numa estrela':'Clique numa constelação';$('texto').textContent=d?'Escolha um rumo para ser o seu foco: só ele vai até o fim. Um segundo rumo pode ajudar, mas para no começo. Os outros fecham.':'Fogo, Raio e Gelo são os elementos, e você pode juntar dois. Entre eles ficam as fusões. No centro, a Mana Pura, para quem joga sem elemento.';$('precisa').innerHTML='';A.style.visibility='hidden'}
 const r=d||'mana',f=foco(),ab=abertos();$('rumos').innerHTML=RUMOS.map((n,i)=>{let c=0,T0=0;for(const id in S)if(S[id].rumo===i&&(d?S[id].dono==d:true)){T0++;if(acesas.has(id))c++}const m=d?T0:5,tg=f===i?'foco':ab.includes(i)?(f===null?'aberto':'apoio'):ab.length>1?'fechado':'',max=tg=='apoio'?(m==2?1:2):tg=='fechado'?0:m;return`<div class="rumo${ab.includes(i)?' tem':''}" style="${tg=='fechado'?'opacity:.4':''}"><img src="${IMG['r_'+r+'_'+RN[i]]}" alt=""><span>${n}${tg?`<em style="color:${tg=='foco'?C[d||'mana'][1]:'#8f87b3'}">${tg}</em>`:''}</span>${Array.from({length:m},(_,k)=>`<i style="${k<c?`background:${C[d||'mana'][1]}`:k>=max?'visibility:hidden':''}"></i>`).join('')}</div>`}).join('');
 $('conta').innerHTML=`<span>Estrelas acesas</span><span><b>${tot()}</b> de ${LIM}</span>`}
function atualiza(){monta();painel()}
function vai(d){$('camada').style.opacity=0;setTimeout(()=>{vista=d;sel=hover=null;atualiza();$('camada').style.opacity=1},140)}
// ---- mouse
const ponto=e=>{const r=$('palco').getBoundingClientRect(),k=r.width/1920;return[(e.clientX-r.left)/k,(e.clientY-r.top)/k]};
function alvo([x,y]){if(x>1450)return null;let b=null,bd=1e9;for(const id in S){const s=S[id];if(vista&&s.dono!=vista)continue;const[a,c]=pos(s),d=Math.hypot(a-x,c-y),m=vista?RAIO[s.tipo]*3+16:46;if(d<m&&d<bd){bd=d;b=vista?id:s.dono}}return b}
$('palco').addEventListener('pointermove',e=>{const a=alvo(ponto(e));if(a!==hover){hover=a;$('palco').style.cursor=a?'pointer':'';if(vista)nota();else painel()}});
$('palco').addEventListener('click',e=>{if(e.target.closest('#painel'))return;const a=alvo(ponto(e));if(!a)return;if(!vista)return vai(a);if(sel==a&&!acesas.has(a))acende(a);sel=a;hover=null;atualiza()});
$('acao').onclick=()=>{if(!sel)return;acesas.has(sel)?apaga(sel):acende(sel);atualiza()};$('limpar').onclick=()=>{acesas.clear();atualiza()};$('voltar').onclick=()=>vai(null);
addEventListener('keydown',e=>{if(e.key=='Escape'&&vista)vai(null)});
function cabe(){const k=Math.min(innerWidth/1920,innerHeight/1080);$('palco').style.transform=`translate(${(innerWidth-1920*k)/2}px,${(innerHeight-1080*k)/2}px) scale(${k})`}addEventListener('resize',cabe);cabe();
// estado inicial pelo endereço, para as imagens: #fogo;escolhida;rumo,rumo
{const[a,b,c,x]=decodeURIComponent(location.hash.slice(1)).split(';');const dentro=(d,r)=>{for(const id in S)if(S[id].dono==d&&(S[id].rumo===undefined||r[0]===S[id].rumo||(r[1]===S[id].rumo&&!fundo(S[id]))))acesas.add(id)};if(x)x.split('+').forEach(q=>{acesas.add(q+'/inicio');acesas.add(q+'/marca')});if(MAPA[a]){vista=a;if(c)dentro(a,c.split(',').map(Number));if(b)sel=a+'/'+b}else if(c)dentro('fogo',c.split(',').map(Number))}
atualiza();let ult=0;requestAnimationFrame(function q(ts){if(ts-ult>40){desenha(ts);ult=ts}requestAnimationFrame(q)});
