const ELS=['fogo','raio','gelo'],PAIS={plasma:['raio','fogo'],vapor:['fogo','gelo'],tormenta:['gelo','raio']},G=Math.PI/180;
const esp=(b,p)=>[0,90,180,270].map(k=>[190,345,480].map((r,i)=>[Math.cos((b+k+p[i])*G)*r,Math.sin((b+k+p[i])*G)*r*.74]));
const esq=l=>l.map(([x,y])=>[-x,y]),cru=[[170,105],[330,205],[490,305]];
// forma dos 4 ramos (velocidade, cooldown, dano, quantia) em volta da habilidade; cy = altura dela na tela
const FORMA={
 fogo:{cy:840,r:[[[-215,-50],[-360,-190],[-500,-290]],[[-90,-215],[-200,-385],[-140,-600]],[[125,-190],[95,-390],[200,-580]],[[230,-20],[390,-150],[500,-350]]]},
 raio:{cy:520,r:[[[-215,-70],[-300,-230],[-510,-250]],[[95,-205],[290,-185],[410,-340]],[[-110,200],[-310,165],[-420,330]],[[220,90],[330,240],[530,250]]]},
 gelo:{cy:520,laco:1,r:[cru.map(([x,y])=>[-x,-y]),cru.map(([x,y])=>[x,-y]),cru.map(([x,y])=>[-x,y]),cru]},
 mana:{cy:530,r:esp(-135,[0,32,60])},
 plasma:{cy:540,r:[[[-180,-130],[-390,-140],[-500,-330]],[[130,-190],[320,-310],[530,-230]],[[-140,190],[-350,240],[-520,140]],[[200,110],[300,290],[530,280]]]},
 vapor:{cy:620,r:[[[-130,-190],[-305,-165],[-370,-370]],[[115,-210],[200,-370],[420,-350]],[[-205,100],[-380,170],[-540,260]],[[170,150],[360,140],[480,300]]]},
 tormenta:{cy:530,r:esp(135,[0,-32,-60])}};
const MAPA={
 fogo:{marca:[720,650],pureza:[720,390],ataque:[720,935],dash:[300,830],q:[1140,830],e:[420,440],r:[1020,440]},
 raio:{marca:[700,500],pureza:[775,760],ataque:[260,330],dash:[715,190],q:[1175,330],e:[420,840],r:[1130,840]},
 gelo:{marca:[720,540],pureza:[270,350],ataque:[720,200],dash:[1170,350],q:[1170,760],e:[270,760],r:[720,870]},
 mana:{marca:[710,520],pureza:[865,640],ataque:[600,840],dash:[240,560],q:[590,200],e:[1090,260],r:[1180,730]},
 plasma:{marca:[700,560],ataque:[330,320],dash:[1060,240],q:[1180,690],e:[720,870],r:[240,750]},
 vapor:{marca:[720,530],ataque:[720,240],dash:[1170,450],q:[1010,860],e:[430,860],r:[270,450]},
 tormenta:{marca:[740,540],ataque:[960,230],dash:[1210,570],q:[840,880],e:[340,800],r:[370,350]}};
const ICO={fogo:['fogo','fogo_q','fogo_e','fogo_r'],raio:['raio','raio_q','raio_e','raio_r'],gelo:['gelo','gelo_q','gelo_e','gelo_r'],mana:['mana','mana_q','mana_e','mana_r'],plasma:['plasma_ataque','plasma_raio','plasma_fogo','plasma'],vapor:['vapor_ataque','vapor_fogo','vapor_gelo','vapor'],tormenta:['tormenta_ataque','tormenta_gelo','tormenta_raio','tormenta']};
const S={},MINI=.36;
for(const d in MAPA){const m=MAPA[d],add=(k,o)=>S[d+'/'+k]={id:d+'/'+k,dono:d,...o,de:(o.de||[]).map(q=>d+'/'+q)},M=k=>({x:m[k][0],y:m[k][1],nome:MEIO[d][k][0],texto:MEIO[d][k][1]});
 add('ataque',{tipo:'magia',hab:'ataque',...M('ataque'),linha:'Ataque básico',ico:ICO[d][0]});
 add('dash',{tipo:'magia',hab:'dash',...M('dash'),de:['ataque'],linha:'Dash · acende junto com o ataque',ico:`r_${d}_dash`,gratis:1});
 add('marca',{tipo:'marca',...M('marca'),de:['ataque'],linha:PAIS[d]?'Reação':'Marca',ico:ICO[d][0]});
 if(m.pureza)add('pureza',{tipo:'marca',...M('pureza'),de:['marca'],linha:'Pureza',ico:ICO[d][0]});
 ['q','e','r'].forEach((h,i)=>add(h,{tipo:'magia',hab:h,...M(h),de:['marca'],linha:h=='r'?'Suprema R':'Habilidade '+HN[h],ico:ICO[d][i+1]}));
 for(const h of HAB)FORMA[d].r.forEach((r,i)=>r.forEach(([x,y],k)=>{const n=k==2?FIM[d][h][i]:NUMS[h=='ataque'||h=='dash'?h:'magia'][i][k];
  add(`${h}/${i}-${k}`,{tipo:k==2?'coroa':'numero',hab:h,ramo:i,passo:k,lx:x,ly:y,x:m[h][0]+x*MINI,y:m[h][1]+y*MINI,de:[k?`${h}/${i}-${k-1}`:h],nome:n[0],texto:n[1],linha:`${HN[h][0]+HN[h].slice(1).toLowerCase()} · ${RAMOS[i].toLowerCase()} · ${k+1} de 3`,ico:`r_${d}_${RI[i]}`})}))}
