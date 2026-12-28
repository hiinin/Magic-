// Só pontos. Unidades: 144 x 108 = o céu inteiro. Rumos: ataque, dash, área, velocidade, dano.
const G=Math.PI/180,pol=(x,y,s)=>(r,a)=>[x+Math.cos(a*G)*r*s,y+Math.sin(a*G)*r];
const MAPA={
 // línguas de fogo
 fogo:{coracao:[72,73],inicio:[72,95],abil:[[55,89],[38,92],[89,89],[106,92]],de:[-1,0,-1,2],rumos:[
  [[59,64],[48,55],[51,43],[42,33],[46,18]],[[88,75],[103,77],[115,68],[116,54],[128,43]],[[56,77],[41,77],[29,68],[28,54],[16,43]],[[87,62],[97,53],[93,41],[102,31],[98,16]],[[77,60],[69,49],[76,38],[69,27],[74,12]]]},
 // um raio que se parte
 raio:{coracao:[82,43],inicio:[101,13],abil:[[78,25],[60,13],[106,30],[126,20]],de:[-1,0,-1,2],rumos:[
  [[95,52],[108,46],[112,60],[124,54],[131,69]],[[67,34],[54,42],[46,29],[33,38],[16,31]],[[89,57],[101,67],[94,78],[108,83],[104,97]],[[65,53],[55,65],[43,57],[36,72],[20,75]],[[74,57],[80,70],[65,76],[73,88],[56,97]]]},
 // cristal de seis pontas
 gelo:(()=>{const p=pol(72,53,1.22),arm=a=>[p(12,a),p(22,a),p(32,a-13),p(32,a+13),p(42,a)];return{coracao:[72,53],inicio:p(32,-150),abil:[p(27,-60),p(27,0),p(27,120),p(27,180)],de:[-1,-1,-1,-1],leque:1,rumos:[arm(-90),arm(-30),arm(30),arm(150),arm(90)]}})(),
 // galáxia
 mana:(()=>{const p=pol(72,53,1.22),arm=a=>[12,21,29.5,36.5,43].map((r,i)=>p(r,a+[0,17,34,53,74][i]));return{coracao:[72,53],inicio:p(23,-108+72*2+6),abil:[p(24,-108+6),p(24,-36+6),p(24,108+6),p(24,180+6)],de:[-1,-1,-1,-1],rumos:[0,1,2,3,4].map(i=>arm(-150+72*i))}})(),
 // estouro torto
 plasma:{coracao:[70,55],inicio:[74,31],abil:[[47,67],[92,73],[116,83]],de:[-1,-1,1],rumos:[[[53,37],[34,20]],[[96,38],[112,17]],[[101,54],[128,49]],[[39,53],[16,64]],[[67,79],[52,95]]]},
 // losango: metade chama, metade cristal
 vapor:{coracao:[72,54],inicio:[72,75],abil:[[53,84],[91,84],[72,96]],de:[-1,-1,1],rumos:[[[72,34],[72,13]],[[93,42],[107,22]],[[97,62],[125,58]],[[47,62],[19,58]],[[51,42],[37,22]]]},
 // redemoinho
 tormenta:(()=>{const p=pol(72,54,1.25);return{coracao:[72,54],inicio:p(23,-140),abil:[p(20,-70),p(21,2),p(18,146)],de:[-1,-1,-1],rumos:[0,1,2,3,4].map(i=>[p(25,-104+72*i),p(41,-52+72*i)])}})()};
const PAIS={plasma:['raio','fogo'],vapor:['fogo','gelo'],tormenta:['gelo','raio']},ELS=['fogo','raio','gelo'];
const RN=['ataque','dash','area','velocidade','dano'];
const ICO={fogo:['fogo','fogo_q',0,'fogo_e','fogo_r'],raio:['raio','raio_q',0,'raio_e','raio_r'],gelo:['gelo','gelo_q',0,'gelo_e','gelo_r'],mana:['mana','mana_q',0,'mana_e','mana_r'],plasma:['plasma_ataque','plasma_raio','plasma_fogo','plasma'],vapor:['vapor_ataque','vapor_fogo','vapor_gelo','vapor'],tormenta:['tormenta_ataque','tormenta_gelo','tormenta_raio','tormenta']};
// monta as estrelas: {id, dono, tipo, x, y, de:[ids], todos, nome, texto, linha, ico, rumo, passo}
const S={};for(const d in MAPA){const m=MAPA[d],fu=!!PAIS[d],t=T[d],add=(k,o)=>S[d+'/'+k]={id:d+'/'+k,dono:d,...o,de:(o.de||[]).map(q=>d+'/'+q)};
 add('inicio',{tipo:'magia',x:m.inicio[0],y:m.inicio[1],nome:t.base[0],texto:MEIO[d][0],linha:'Ataque e dash',ico:ICO[d][0]});
 add('marca',{tipo:'marca',x:m.coracao[0],y:m.coracao[1],de:['inicio'],nome:t.base[1],texto:MEIO[d][1],linha:fu?'Reação':'Marca',ico:ICO[d][0]});
 const nomes=fu?['Habilidade Q','Habilidade E','Habilidade R']:['Habilidade Q','Pureza','Habilidade E','Suprema R'];
 m.abil.forEach((q,j)=>add('m'+j,{tipo:ICO[d][j+1]?'magia':'golpe',x:q[0],y:q[1],de:[m.de[j]<0?'marca':'m'+m.de[j]],nome:t.base[j+2],texto:MEIO[d][j+2],linha:nomes[j],ico:ICO[d][j+1]||ICO[d][0]}));
 m.rumos.forEach((r,i)=>r.forEach((q,k)=>{const n=r.length,num=!fu&&k<2,fim=k==n-1,g=fu?t.r[i][k]:t.r[i][k-2];add(i+'-'+k,{tipo:fim?'coroa':num?'numero':'golpe',x:q[0],y:q[1],rumo:i,passo:k,total:n,de:m.leque&&k==3?[i+'-1']:m.leque&&k==4?[i+'-2',i+'-3']:[k?i+'-'+(k-1):'marca'],nome:num?NUM[i][k]:g[0],texto:num?NUMT[i][k]:g[1],linha:`Rumo: ${RUMOS[i].toLowerCase()} · ${k+1} de ${n}`,ico:`r_${d}_${RN[i]}`})}))}
