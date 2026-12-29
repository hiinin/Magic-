const $=i=>document.getElementById(i),Z=3,LIM=14,cp=$('ceu').getContext('2d'),bp=$('brilho').getContext('2d'),p=$('est').getContext('2d');
const rgb=s=>[1,3,5].map(i=>parseInt(s.substr(i,2),16)),al=(s,a)=>`rgba(${rgb(s)},${a})`,mix=(a,b,t)=>{const x=rgb(a),y=rgb(b);return'#'+x.map((v,i)=>Math.round(v+(y[i]-v)*t).toString(16).padStart(2,'0')).join('')};
// ---- regras
let acesas=new Set(),vista=null,hab=null,sel=null,hover=null,t0=-1e4;
const eleAcesos=()=>ELS.filter(e=>acesas.has(e+'/ataque')),tot=()=>[...acesas].filter(q=>!S[q].gratis).length;
const Nm=d=>NOME[d].split(' ').map(q=>q[0]+q.slice(1).toLowerCase()).join(' '),Mi=s=>s[0]+s.slice(1).toLowerCase(),pais=s=>s.de.every(d=>acesas.has(d));
// foco: em cada habilidade, um ramo vai até o fim, outro só até a 1ª estrela, e os outros dois fecham
const ramosDe=(d,h)=>[0,1,2,3].map(r=>[0,1,2].filter(k=>acesas.has(`${d}/${h}/${r}-${k}`)).length);
const foco=(d,h)=>{const r=ramosDe(d,h).findIndex(n=>n>1);return r<0?null:r};
function fechada(s){if(s.ramo===undefined||acesas.has(s.id))return'';const n=ramosDe(s.dono,s.hab),f=foco(s.dono,s.hab),a=[0,1,2,3].filter(r=>n[r]);
 if(!n[s.ramo]&&a.length>1)return f===null?`Aqui você já abriu dois ramos: <b>${a.map(r=>Mi(RAMOS[r])).join('</b> e <b>')}</b>. Apague um para abrir este.`:`Ramo fechado. O foco aqui é <b>${Mi(RAMOS[f])}</b> e o apoio é <b>${Mi(RAMOS[a.find(r=>r!==f)])}</b>.`;
 if(s.passo>0&&f!==null&&f!==s.ramo)return`O foco aqui é <b>${Mi(RAMOS[f])}</b>. Este ramo só vai até a 1ª estrela.`;return''}
function impede(id){const s=S[id],d=s.dono,e=eleAcesos();
 if(s.gratis)return'Acende sozinho, junto com o <b>ataque</b>, e não gasta estrela.';
 if(ELS.includes(d)&&e.length>1&&s.ramo!==undefined)return'Com dois elementos, valem os ramos da <b>fusão</b>.';
 if(ELS.includes(d)&&e.length>1&&/pureza|\/e$|\/r$/.test(id))return'Só vale com <b>um elemento</b>.';
 const fx=fechada(s);if(fx)return fx;
 if(!pais(s))return`Acenda antes: <b>${s.de.filter(q=>!acesas.has(q)).map(q=>S[q].nome).join('</b> e <b>')}</b>.`;
 if(d=='mana'&&e.length)return'A Mana Pura só vale <b>sem nenhum elemento</b> aceso.';
 if(ELS.includes(d)&&[...acesas].some(q=>q.startsWith('mana/')))return'Apague a <b>Mana Pura</b> antes: ela só vale sem elementos.';
 if(ELS.includes(d)&&!e.includes(d)&&e.length>1)return'Você já tem <b>2 elementos</b>, o máximo.';
 if(PAIS[d]){const f=PAIS[d].filter(q=>!acesas.has(q+'/marca'));if(f.length)return`Acenda antes a marca de <b>${f.map(q=>Nm(q)).join('</b> e <b>')}</b>.`}
 if(tot()>=LIM)return`Você já usou as <b>${LIM} estrelas</b>. Apague alguma.`;return''}
const junto=()=>{for(const d in MAPA)if(acesas.has(d+'/ataque'))acesas.add(d+'/dash')};
function acende(id){if(acesas.has(id)||impede(id))return false;acesas.add(id);junto();t0=performance.now();return true}
function solta(){for(let m=1;m;){m=0;for(const q of[...acesas]){const s=S[q];if(!pais(s)||(PAIS[s.dono]&&!PAIS[s.dono].every(e=>acesas.has(e+'/marca')))){acesas.delete(q);m=1}}}}
function caem(id){const g=new Set(acesas),n=tot();acesas.delete(id);solta();const r=n-tot()-1;acesas=g;return r}
function apaga(id){if(S[id].gratis)return;acesas.delete(id);solta()}
const dorme=s=>ELS.includes(s.dono)&&eleAcesos().length>1&&(s.ramo!==undefined||/pureza|\/e$|\/r$/.test(s.id));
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
const pd=(x,y,c)=>{p.fillStyle=c;p.fillRect(Math.round(x),Math.round(y),1,1)};
function linha(a,b,c,o,ra=0,rb=0,passo=.5){const dx=(b[0]-a[0])/Z,dy=(b[1]-a[1])/Z,L=Math.hypot(dx,dy);p.fillStyle=al(c,o);let ux,uy;for(let d=ra;d<=L-rb;d+=passo){const x=Math.round(a[0]/Z+dx*d/L),y=Math.round(a[1]/Z+dy*d/L);if(x!==ux||y!==uy)p.fillRect(x,y,1,1);ux=x;uy=y}}
function aro(x,y,r,c,o,falha=0,giro=0){p.fillStyle=al(c,o);const vi=new Set;for(let a=0;a<6.2832;a+=.7/r){if(falha&&Math.sin((a+giro)*falha)<0)continue;const X=Math.round(x+Math.cos(a)*r),Y=Math.round(y+Math.sin(a)*r),k=X*999+Y;if(!vi.has(k)){vi.add(k);p.fillRect(X,Y,1,1)}}}
function cheio(x,y,r,c){p.fillStyle=c;for(let j=-Math.ceil(r);j<=r;j++){const q=r*r-j*j;if(q>=0){const m=Math.floor(Math.sqrt(q));p.fillRect(x-m,y+j,2*m+1,1)}}}
function raios(x,y,n,k,m,o=1){for(let i=1;i<=n;i++)for(const[u,v]of[[1,0],[-1,0],[0,1],[0,-1]])pd(x+u*i,y+v*i,al(mix(k,m,i/n),o*(1-.8*i/(n+1))))}
function luz(x,y,r,c,a){x/=2;y/=2;r/=2;const q=bp.createRadialGradient(x,y,0,x,y,r);q.addColorStop(0,al(c,a));q.addColorStop(.35,al(c,a*.35));q.addColorStop(1,al(c,0));bp.fillStyle=q;bp.fillRect(x-r,y-r,2*r,2*r)}
// três telas: o céu todo > a constelação do elemento > os 4 ramos de uma habilidade
const LUG={fogo:[720,215,.36],mana:[720,560,.3],tormenta:[720,895,.29],raio:[255,800,.37],gelo:[1185,800,.37],plasma:[250,380,.29],vapor:[1190,380,.29]};
const pos=s=>{if(hab)return[720+(s.lx||0),FORMA[vista].cy+(s.ly||0)];if(vista)return[s.x,s.y];const[X,Y,k]=LUG[s.dono];return[X+(s.x-720)*k,Y+(s.y-540)*k]};
const naTela=s=>!vista||(s.dono==vista&&(!hab||s.hab==hab));
const raioDe=s=>hab?(s.tipo=='numero'?13:26):s.tipo=='marca'?13:s.tipo=='magia'?17:s.tipo=='coroa'?3:2;
const grande=s=>vista&&(hab||s.ramo===undefined);
const corDe=(s,on)=>on?C[s.dono][1]:mix(C[s.dono][1],'#8a86a8',.25);
function brilho(s,x,y,on,h,pisca){const[k,m]=C[s.dono],n={numero:1,marca:3,magia:3,coroa:2}[s.tipo];pd(x,y,'#ffffff');
 if(n>1||vista)for(const[u,v]of[[1,0],[-1,0],[0,1],[0,-1]])pd(x+u,y+v,al(k,on||h?1:.8));if(n>2||(vista&&n>1)||(on&&n>1))raios(x,y,on?6:4,k,m,on||h?1:.55+.35*pisca);
 luz(x*Z,y*Z,on?(n>1?46:26):n>2?34:n>1?22:12,m,on?.8:h?.55:.24+.12*pisca)}
function desenha(ts){p.clearRect(0,0,640,360);bp.clearRect(0,0,960,540);const t=ts/1000;
 if(!vista){const at=(d,k)=>pos(S[d+'/'+k]);for(const f in PAIS)for(const e of PAIS[f])linha(at(e,'marca'),at(f,'marca'),C[f][1],.3,6,6,4);for(const e of ELS)linha(at('mana','marca'),at(e,'marca'),C[e][1],acesas.has(e+'/ataque')?.8:.3,8,6,acesas.has(e+'/ataque')?2:4)}
 if(hab&&FORMA[vista].laco){const o=[0,1,3,2];o.forEach((r,i)=>[0,1].forEach(k=>linha(pos(S[`${vista}/${hab}/${r}-${k}`]),pos(S[`${vista}/${hab}/${o[(i+1)%4]}-${k}`]),C[vista][1],.2,15,15,2)))}
 for(const id in S){const s=S[id];if(!naTela(s))continue;const b=pos(s);for(const q of s.de){const a=S[q];if(!naTela(a))continue;const on=acesas.has(id)&&acesas.has(q);if(!vista&&s.ramo!==undefined&&!on)continue;const h=hover&&(vista?!hab&&s.ramo!==undefined&&hover==`${s.dono}/${s.hab}`:hover==s.dono),fe=vista&&!!fechada(s);
   linha(pos(a),b,corDe(s,on),on?1:fe?.13:h?.8:s.ramo===undefined?.5:.4,grande(a)?raioDe(a)+2:vista?3:2,grande(s)?raioDe(s)+2:vista?3:2);
   if(on&&vista){const u=fr(t*.35+s.x*.007),A=pos(a);luz(A[0]+(b[0]-A[0])*u,A[1]+(b[1]-A[1])*u,16,'#ffffff',.5)}}}
 for(const id in S){const s=S[id];if(!naTela(s))continue;const[X,Y]=pos(s),x=Math.round(X/Z),y=Math.round(Y/Z),[k,m]=C[s.dono],on=acesas.has(id),pisca=.5+.5*Math.sin(t*1.7+s.x*.3+s.y*.1),fe=vista&&!!fechada(s);
  if(!grande(s)){p.globalAlpha=fe?.35:1;brilho(s,x,y,on,hover&&(vista?hover==`${s.dono}/${s.hab}`:hover==s.dono),fe?0:pisca);p.globalAlpha=1;continue}
  const R=raioDe(s),livre=!on&&!impede(id),q=sel==id,hv=hover==id,ic=s.tipo=='magia'||s.tipo=='coroa';p.globalAlpha=fe&&!q&&!hv?.3:1;
  if(!ic){cheio(x,y,R-1,on?mix(m,'#0a0616',.55):'#0c0820');aro(x,y,R,on?k:livre?m:mix(m,'#6d6690',.55),on||livre?1:.75);
   if(on){cheio(x,y,3,'#ffffff');raios(x,y,R+4,'#ffffff',m)}else{const c1=livre||hv?'#ffffff':mix(m,'#b8b2d6',.5);cheio(x,y,1,c1);raios(x,y,5,c1,m,livre?1:.8)}}
  luz(X,Y,ic?R*6:R*(on?8:5.5),m,on?.6:livre?.3+.14*pisca:fe?.03:.13);p.globalAlpha=1;
  if(livre&&!q)aro(x,y,R+(ic?5:3)+pisca*1.6,m,.55-.35*pisca);if(hv||q)aro(x,y,R+(ic?hab?6:5:3),'#ffffff',q?1:.6,q?4:0,t*.8);if(q)luz(X,Y,R*7,'#ffffff',.2)}
 const f=(ts-t0)/600;if(f<1&&sel&&naTela(S[sel])){const[X,Y]=pos(S[sel]);aro(X/Z,Y/Z,raioDe(S[sel])+f*34,C[vista][0],1-f);luz(X,Y,260*(1-f)+60,C[vista][1],1-f)}}
// ---- textos e icones por cima do ceu
const img=(n,k)=>`<img src="${IMG[n]}" style="width:${k}px;height:${k}px" alt="">`,porte=(d,s,k,o=1)=>`<div class="ic" style="left:50%;top:50%;width:${48*k}px;height:${48*k}px"><div class="fundo" style="width:${40*k}px;height:${40*k}px"></div><div style="opacity:${o}">${img(s,32*k)}</div><div style="opacity:${Math.min(1,o*1.5)}">${img('moldura_'+d,48*k)}</div></div>`;
const caixa=(x,y,h)=>`<div style="position:absolute;left:${x}px;top:${y}px;pointer-events:none">${h}</div>`,rot=(x,y,t,sub,c,cs,f=22)=>`<div class="txt" style="left:${x}px;top:${y}px;font-size:${f}px;color:${c}">${t}${sub?`<small style="color:${cs||'#b3abd6'}">${sub}</small>`:''}</div>`;
const tagDe=(d,h,r)=>{const n=ramosDe(d,h),f=foco(d,h);return f===r?'foco':f!==null&&n[r]?'apoio':!n[r]&&n.filter(q=>q).length>1?'fechado':''};
function monta(){let h='';const c=vista&&C[vista][1];
 if(!vista){$('titulo').innerHTML='<span style="color:#e6b24a">Céu dos elementos</span><small>Escolha uma constelação para ver de perto</small>';
  for(const d in LUG){const[X,Y]=LUG[d],o={fogo:[-275,-40],mana:[-265,-120],tormenta:[-290,70],raio:[-150,-185],gelo:[150,-195],plasma:[0,-190],vapor:[0,-200]}[d];h+=rot(X+o[0],Y+o[1],NOME[d],PAIS[d]?PAIS[d].join(' + '):d=='mana'?'sem elemento':'',C[d][1],'',PAIS[d]?21:27)}
  ceu('todo',Object.keys(LUG).map(d=>tinta(d,LUG[d][0],LUG[d][1],PAIS[d]?.2:.28,PAIS[d]?70:85,PAIS[d]?55:70)))}
 else{ceu(vista,[tinta(vista,720,540,.42,190,150)]);
  if(!hab){$('titulo').innerHTML=`<span style="color:${c}">${NOME[vista]}</span><small>Clique numa habilidade para ver os 4 ramos</small>`;
   for(const k of[...HAB,'marca','pureza']){const s=S[vista+'/'+k];if(!s)continue;const on=acesas.has(s.id),cor=on?c:'#d8d0f2';if(s.hab)h+=caixa(s.x,s.y,porte(vista,s.ico,2,on?1:impede(s.id)&&!s.gratis?.6:.85))+rot(s.x,s.y+50,HN[k],s.nome,cor);else h+=rot(s.x,s.y+44,s.nome,'',cor,'',18)}}
  else{const b=S[vista+'/'+hab],on=acesas.has(b.id),cy=FORMA[vista].cy;$('titulo').innerHTML=`<span style="color:${c}">${b.nome}</span><small>${b.linha.split(' · ')[0]} de ${Nm(vista)}: escolha um ramo para focar</small>`;
   h+=caixa(720,cy,porte(vista,b.ico,3,on?1:.7))+rot(720,cy+76,HN[hab],'',on?c:'#d8d0f2','',24);
   RAMOS.forEach((n,i)=>{const s=S[`${vista}/${hab}/${i}-2`],[x,y]=pos(s),tg=tagDe(vista,hab,i),o=acesas.has(s.id)?1:fechada(s)?.25:impede(s.id)?.7:.95;h+=caixa(x,y,porte(vista,s.ico,3,o))+rot(x,y+76,n,tg,tg=='foco'?c:tg=='fechado'?'#6f6890':'#d8d0f2',tg=='foco'?'#fff':tg=='fechado'?'#6f6890':'',24)})}}
 $('camada').innerHTML=h;nota()}
function nota(){document.querySelector('#dica')?.remove();if(!hab||!hover||hover==sel)return;const s=S[hover],[x,y]=pos(s),e=document.createElement('div');e.id='dica';e.className='txt';e.style.cssText=`left:${Math.max(190,Math.min(1250,x))}px;top:${y-raioDe(s)*3-46}px;font-size:21px;color:#fff`;e.textContent=s.nome;$('camada').append(e)}
const ativo=()=>Object.keys(PAIS).find(d=>acesas.has(d+'/ataque'))||eleAcesos()[0]||'mana';
function painel(){const s=sel&&S[sel],d=vista,A=$('acao'),q=$('quadro');A.className='';A.style.visibility='visible';$('voltar').style.display=d?'':'none';$('voltar').textContent=hab?'Voltar':'Ver o céu todo';
 if(s){q.innerHTML=porte(s.dono,s.ico,4);$('nome').textContent=s.nome;$('nome').style.color=C[s.dono][1];$('linha').textContent=s.linha;$('texto').textContent=s.texto;const on=acesas.has(sel),im=on?'':impede(sel);
  if(on){const n=caem(sel);$('precisa').innerHTML=s.gratis?impede(sel):dorme(s)?'Adormecida: só vale com <b>1 elemento</b>.':n?`Se apagar, ${n==1?'<b>1 estrela</b> que depende':`<b>${n} estrelas</b> que dependem`} dela ${n==1?'apaga':'apagam'} junto.`:'';A.textContent='Apagar';A.className='apaga';A.disabled=false;if(s.gratis)A.style.visibility='hidden'}
  else{const de=!im&&s.passo==1&&foco(s.dono,s.hab)===null,n=de&&Mi(RAMOS[s.ramo]);$('precisa').innerHTML=de?`Esta estrela define o <b>foco</b> desta habilidade: só ${n} vai até o fim.`:im;A.textContent=im?'Bloqueada':de?`Acender e focar em ${n}`:'Acender estrela';A.disabled=!!im;if(s.gratis)A.style.visibility='hidden'}}
 else{const e=d||hover;q.innerHTML=porte(e||'mana',ICO[e||'mana'][0],4);$('nome').textContent=e?NOME[e]:'Escolha o seu caminho';$('nome').style.color=e?C[e][1]:'#e6b24a';$('linha').textContent=d?'Clique numa habilidade':'Clique numa constelação';$('texto').textContent=d?`Ataque, dash, Q, E e R têm 4 ramos cada: velocidade, cooldown, dano e quantia. Você tem ${LIM} estrelas, então escolha onde investir.`:'Fogo, Raio e Gelo são os elementos, e você pode juntar dois. Entre eles ficam as fusões. No centro, a Mana Pura, para quem joga sem elemento.';$('precisa').innerHTML='';A.style.visibility='hidden'}
 const e=d||ativo(),cor=C[e][1],lin=(ic,n,sub,tem,c,m,ap)=>`<div class="rumo${tem?' tem':''}" style="${ap?'opacity:.4':''}"><img src="${IMG[ic]}" alt=""><span>${n}${sub?`<em>${sub}</em>`:''}</span>${Array.from({length:m},(_,k)=>`<i style="${k<c?`background:${cor}`:''}"></i>`).join('')}</div>`;
 $('rumos').innerHTML=hab?RAMOS.map((n,i)=>{const c=ramosDe(d,hab)[i],tg=tagDe(d,hab,i);return lin(`r_${d}_${RI[i]}`,n,tg,c,c,tg=='apoio'?1:tg=='fechado'?0:3,tg=='fechado')}).join(''):HAB.map(h=>{const c=ramosDe(e,h).reduce((a,b)=>a+b),f=foco(e,h);return lin(S[e+'/'+h].ico,HN[h],f!==null?'foco em '+RAMOS[f].toLowerCase():S[e+'/'+h].nome,acesas.has(e+'/'+h),c,4)}).join('');
 $('conta').innerHTML=`<span>Estrelas acesas</span><span><b>${tot()}</b> de ${LIM}</span>`}
function atualiza(){monta();painel()}
function vai(d,h=null){$('camada').style.opacity=0;setTimeout(()=>{vista=d;hab=h;sel=h?d+'/'+h:null;hover=null;atualiza();$('camada').style.opacity=1},140)}
const volta=()=>hab?vai(vista):vai(null);
// ---- mouse
const ponto=e=>{const r=$('palco').getBoundingClientRect(),k=r.width/1920;return[(e.clientX-r.left)/k,(e.clientY-r.top)/k]};
function alvo([x,y]){if(x>1450)return null;let b=null,bd=1e9;for(const id in S){const s=S[id];if(!naTela(s))continue;const[a,c]=pos(s),mini=vista&&!grande(s),d=Math.hypot(a-x,c-y)-(mini?0:vista?raioDe(s)*3:0),m=!vista?46:mini?40:16;if(d<m&&d<bd){bd=d;b=!vista?s.dono:mini?`${s.dono}/${s.hab}`:id}}return b}
$('palco').addEventListener('pointermove',e=>{const a=e.target.closest('#painel')?null:alvo(ponto(e));if(a!==hover){hover=a;$('palco').style.cursor=a?'pointer':'';if(vista)nota();else painel()}});
$('palco').addEventListener('click',e=>{if(e.target.closest('#painel'))return;const a=alvo(ponto(e));if(!a)return;if(!vista)return vai(a);if(!hab&&S[a].hab)return vai(vista,S[a].hab);if(sel==a&&!acesas.has(a))acende(a);sel=a;hover=null;atualiza()});
$('acao').onclick=()=>{if(!sel)return;acesas.has(sel)?apaga(sel):acende(sel);atualiza()};$('limpar').onclick=()=>{acesas.clear();atualiza()};$('voltar').onclick=volta;
addEventListener('keydown',e=>{if(e.key=='Escape'&&vista)volta()});
function cabe(){const k=Math.min(innerWidth/1920,innerHeight/1080);$('palco').style.transform=`translate(${(innerWidth-1920*k)/2}px,${(innerHeight-1080*k)/2}px) scale(${k})`}addEventListener('resize',cabe);cabe();
// estado inicial pelo endereço, para as imagens: #fogo;q;fogo/q/0-1;fogo/ataque,fogo/marca,...
{const[a,b,c,x]=decodeURIComponent(location.hash.slice(1)).split(';');if(x)x.split(',').forEach(q=>{if(!acende(q))console.log('nao acendeu '+q+': '+impede(q))});t0=-1e4;if(MAPA[a]){vista=a;if(b)hab=b;sel=c||(b?a+'/'+b:null)}}
atualiza();let ult=0;requestAnimationFrame(function q(ts){if(ts-ult>40){desenha(ts);ult=ts}requestAnimationFrame(q)});
