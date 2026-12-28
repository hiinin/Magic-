const C={raio:['#fffbd0','#ffd83a','#8a5cf0'],fogo:['#ffe9a0','#ff6a22','#a5140c'],gelo:['#f0fdff','#6fd0ff','#1f49b8'],
plasma:['#fff0e0','#ff7a3c','#a81e8c'],vapor:['#ffe9b8','#5f9dff','#ff6a1e'],tormenta:['#eafffb','#4ae0c8','#145a86'],mana:['#e0f6ff','#9ee6ff','#2138a8']};
const NOME={raio:'RAIO',fogo:'FOGO',gelo:'GELO',plasma:'PLASMA',vapor:'FOGO VERDADEIRO',tormenta:'TORMENTA GLACIAL'};
// ordem dos rumos: cima, direita, baixo-direita, baixo-esquerda, esquerda
const RUMOS=['ATAQUE','DASH','ÁREA','VELOCIDADE','DANO'];
const NUM=[['Ataque 15% mais rápido','Ataque +20% de dano'],['Dash volta 20% antes','Dash 30% mais longe'],['Magias 15% maiores','Magias 20% maiores'],['Recarga 12% menor','Magias batem 20% mais rápido'],['Magias +15% de dano','Magias +20% de dano']];
const T={
fogo:{base:['Bola de Fogo','Queimadura','Nova de Brasas','Coração em Brasa','Muralha de Fogo','Meteoro'],r:[
 [['Bola Infernal','Explosão maior e o chão queima'],['Bola que Quica','Explode de novo mais adiante'],['Rajada Infernal','A cada 5 ataques, saem cinco bolas em leque']],
 [['Arranque Explosivo','O lugar de onde você sai explode'],['Pele em Chamas','Quem você atravessa pega fogo no máximo'],['Cometa','O dash termina numa queda de meteoro']],
 [['Nova Dupla','Um segundo anel, bem maior'],['Muralha em Cruz','Uma segunda parede de fogo'],['Lago de Lava','A cratera do Meteoro ferve por 6 s']],
 [['Muralha em Marcha','Mais duas paredes, em sequência'],['Chuva de Meteoros','Caem mais cinco, um atrás do outro'],['Fornalha Viva','Inimigo que morre queimando devolve 1 s de recarga']],
 [['Terra em Brasa','O chão da Nova queima por 3 s'],['Contágio','O fogo passa para o vizinho'],['Supernova','Queimadura no máximo explode']]]},
raio:{base:['Faísca Saltadora','Choque','Descarga','Condutor','Esfera Voltaica','Tempestade do Juízo'],r:[
 [['Corrente sem Fim','O raio pula para 5 alvos'],['Tridente Elétrico','Mais dois raios para os lados'],['Dedo do Céu','A cada 4 ataques cai um raio do céu']],
 [['Chegada do Trovão','Cai um raio onde o dash termina'],['Salto Duplo','O dash passa a ter duas cargas'],['Forma de Raio','Por 1,5 s você atravessa e choca todos']],
 [['Campo Elétrico','O chão da Descarga fica ligado 3 s'],['Esferas Gêmeas','Saem duas esferas, em V'],['Olho da Tempestade','A Suprema anda junto com você']],
 [['Trovoada','A Descarga cai três vezes seguidas'],['Esfera Guardiã','A Esfera gira em volta de você'],['Fúria Elétrica','Acertar quem está em choque adianta as recargas']],
 [['Sobretensão','O Choque vale o dobro para magias'],['Para-raios','A Descarga dá +60% num alvo sozinho'],['Juízo Final','A Suprema acaba num raio gigante']]]},
gelo:{base:['Lança de Gelo','Congelamento','Estacas Glaciais','Inverno Eterno','Nevasca','Zero Absoluto'],r:[
 [['Lança Tripla','Três lanças a cada ataque'],['Lança Estilhaçante','Cada acerto solta lascas em volta'],['Lança sem Fim','Atravessa todos, 50% mais longe']],
 [['Estátua de Gelo','Fica no seu lugar, estoura e congela'],['Patins de Gelo','No seu gelo você corre mais e o dash volta antes'],['Avalanche','O dash empurra uma onda que congela tudo']],
 [['Estacas em Leque','Três fileiras em vez de uma'],['Jardim de Gelo','As Estacas ficam de pé e estouram'],['Olho da Nevasca','No fim ela se fecha e congela todos']],
 [['Granizo','Pedras caem sem parar na Nevasca'],['Coroa de Estilhaços','Seis estilhaços giram em você'],['Segundo Inverno','O Zero Absoluto acontece duas vezes']],
 [['Ponto de Quebra','A magia que quebra o gelo dá +50%'],['Gelo Negro','O congelado guarda o dano e solta no fim'],['Era Glacial','Congelado toma o dobro do dano']]]},
plasma:{base:['Esfera de Plasma','Sobrecarga','Relâmpago em Brasa','Coroa de Plasma','Feixe de Plasma'],r:[
 [['Esfera Faminta','a esfera cresce a cada acerto'],['Reação em Cadeia','a Sobrecarga salta para mais 4']],
 [['Curto-circuito','o fio do dash anterior explode'],['Passo Nuclear','atravessar alguém dispara Sobrecarga']],
 [['Poça Instável','a Sobrecarga deixa uma poça'],['Feixe Solar','feixe 40% mais largo']],
 [['Núcleo Acelerado','Sobrecarga adianta as recargas'],['Reator Aberto','toda magia explode em volta de você']],
 [['Tesoura de Plasma','dois feixes em V'],['Ponto Crítico','o feixe fere mais quanto mais fica no alvo']]]},
vapor:{base:['Chama Verdadeira','Queima Gelada','Nova Verdadeira','Estacas em Chamas','Pira Verdadeira'],r:[
 [['Jato Duplo','sai outro jato pelas costas'],['Contágio Verdadeiro','a chama passa para 2 vizinhos']],
 [['Pegadas Eternas','o rastro dura três vezes mais'],['Fênix Gelada','fica uma estátua em chamas que explode']],
 [['Três Piras','mais uma de cada lado'],['Gelo Explosivo','o gelo explode quando a chama acaba']],
 [['Chama Inquieta','Queima Gelada adianta as recargas'],['Pira Perpétua','a Pira queima quase o dobro do tempo']],
 [['Gelo que Não Derrete','prende por mais 1,5 s'],['Chama Branca','queima 5 vezes mais, em vez de 3']]]},
tormenta:{base:['Disco Glacial','Supercondução','Jaula Elétrica','Trovão Congelante','Vórtice Glacial'],r:[
 [['Discos Gêmeos','dois discos por ataque'],['Disco Serra','para na ponta e fica cortando']],
 [['Crista da Onda','o dash empurra e esfria quem toca'],['Teia Elétrica','os fios dos 3 últimos dashes se ligam']],
 [['Vórtices Gêmeos','dois vórtices, em V'],['Olho do Furacão','parado na mira, 40% maior']],
 [['Vento de Cauda','Supercondução adianta as recargas'],['Céu Partido','cada Supercondução derruba um raio']],
 [['Cristal Condutor','a Jaula fere mais por alvo preso'],['Raio Cativo','o congelado guarda um raio e estoura']]]}};

T.mana={base:['Orbe Arcano','Marca Arcana','Mísseis Arcanos','Vazio Interior','Reflexo','Singularidade'],r:[
 [['Orbe Caçador','O orbe persegue o alvo'],['Orbe Faminto','Quanto mais longe vai, maior fica'],['Chuva de Orbes','Segurando o ataque, ele acelera sem parar']],
 [['Passo Vazio','No dash você some e nada acerta você'],['Rastro do Eu','Fica uma cópia que repete o seu ataque'],['Entre Mundos','Depois do dash, a próxima magia sai de graça']],
 [['Runa Larga','A Marca Arcana estoura também nos vizinhos'],['Sala de Espelhos','O Reflexo vira três'],['Horizonte','A Singularidade puxa a sala inteira']],
 [['Fonte Viva','A mana volta em meio\u00a0segundo'],['Eco','Cada magia sai de novo, mais fraca'],['Mana sem Fim','Depois da Suprema, 6\u00a0s sem gastar mana']],
 [['Reserva Cheia','Com a mana cheia, +40% de dano'],['Tudo ou Nada','A magia gasta o dobro e bate o dobro'],['Colapso','A Singularidade explode com toda a mana que sobrou']]]};NOME.mana='MANA PURA';