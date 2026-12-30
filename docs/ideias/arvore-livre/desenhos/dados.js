// Textos e números da árvore. Recarga, tamanho, dano e mana são os que estão no jogo hoje
// (elements.gd, element_caster.gd e entities/spells/). As melhorias (10%, 25%...), o bônus da
// classe e o total de estrelas são exemplo.
const LIM = 20;
const HAB = ['ataque', 'dash', 'marca', 'q', 'e', 'r'];
const TECLA = { ataque: 'Ataque', dash: 'Dash', marca: 'Marca', q: 'Q', e: 'E', r: 'R' };
const CAM = [['Cadência', 'velocidade e recarga'], ['Área', 'tamanho do golpe'], ['Dano', 'força do golpe'], ['Efeito', 'muda o golpe']];
const COR = {
  raio: ['#fffbd0', '#ffd83a'], fogo: ['#ffe9a0', '#ff6a22'], gelo: ['#f0fdff', '#6fd0ff'], plasma: ['#fff0e0', '#ff7a3c'],
  vapor: ['#fcd5ff', '#a857fa'], tormenta: ['#eafffb', '#4ae0c8'], mana: ['#e0f6ff', '#9ee6ff'] };
const PAIS = { plasma: ['raio', 'fogo'], vapor: ['fogo', 'gelo'], tormenta: ['gelo', 'raio'] };

// h(nome, texto, [cadência], [área], [dano], mana, finais dos 4 caminhos)
// cadência: [rótulo, segundos, 1 se mais é melhor] · área: [rótulo, blocos] (null = só o alvo) · dano: [rótulo, valor, unidade]
const h = (n, t, cad, area, dano, mana, ...fim) => ({ n, t, cad, area, dano, mana, fim });
const CEU = {
  fogo: { nome: 'Fogo', classe: 'Piromante', desc: 'Queima aos poucos e explode em área. Bom contra muitos inimigos juntos.', hab: {
    ataque: h('Bola de Fogo', 'O ataque vira uma bola de fogo que explode em área.', ['Espera', .42], ['Explosão', 1.2], ['Dano', 14], 0,
      ['Pavio Curto', 'Cada inimigo que morre queimando deixa o próximo ataque pronto na hora.'],
      ['Bola Infernal', 'A bola explode numa área bem maior e deixa o chão queimando.'],
      ['Golpe Cheio', 'A cada 5 ataques, o próximo causa o triplo do dano.'],
      ['Bola que Quica', 'Depois de explodir, a bola quica para a frente e explode de novo.']),
    dash: h('Rastro em Chamas', 'O dash deixa o chão em chamas por onde você passou.', ['Recarga', 1.5], ['Rastro', .9], ['Dano', 4], 0,
      ['Fôlego de Fogo', 'Cada inimigo que você atravessa devolve parte da recarga do dash.'],
      ['Chegada Explosiva', 'O lugar onde o dash termina explode e fere todos em volta.'],
      ['Pele em Chamas', 'Quem você atravessar já pega fogo no máximo.'],
      ['Cometa', 'O dash vira um salto: você passa por cima de todos e cai em chamas.']),
    marca: h('Queimadura', 'O fogo que fica no inimigo. Cada golpe põe mais uma marca, até 5.', ['Queima a cada', .5], ['Alcance', null], ['Dano', 1], 0,
      ['Combustão', 'Quem está com a queimadura no máximo queima duas vezes mais rápido.'],
      ['Contágio', 'A cada segundo, quem queima passa o fogo para o vizinho mais perto.'],
      ['Coração em Brasa', 'A queimadura acumula até 10 vezes, em vez de 5.'],
      ['Supernova', 'Quem chega ao máximo de queimadura explode e acerta todos em volta.']),
    q: h('Nova de Brasas', 'Um anel de fogo se abre em volta do mago e pega todo mundo.', ['Recarga', 6], ['Anel', 3.5], ['Dano', 25], 20,
      ['Fornalha Viva', 'Cada inimigo que morre queimando devolve 1 segundo da recarga da Nova.'],
      ['Nova Dupla', 'Um segundo anel, bem maior, se abre logo depois do primeiro.'],
      ['Terra em Brasa', 'O chão da Nova fica pegando fogo por 3 segundos.'],
      ['Onda de Calor', 'O anel se abre de uma vez e empurra todos para longe.']),
    e: h('Muralha de Fogo', 'Ergue uma parede de chamas onde você mirar. Quem estiver nela queima sem parar.', ['Recarga', 9], ['Parede', 4.4], ['Dano', 6], 30,
      ['Brasa Guardada', 'Se a Muralha queimar 5 inimigos, ela volta com metade da recarga.'],
      ['Muralha em Cruz', 'A Muralha ganha uma segunda parede e vira uma cruz.'],
      ['Fogo Branco', 'Quanto mais tempo alguém fica na parede, mais ela queima.'],
      ['Muralha em Marcha', 'A Muralha avança na direção da mira e queima quem estiver na frente.']),
    r: h('Meteoro', 'Marca o chão e derruba um meteoro: o maior golpe único do jogo.', ['Recarga', 20], ['Cratera', 3.5], ['Dano', 150], 50,
      ['Céu Aberto', 'Cada inimigo que o Meteoro mata devolve 3 segundos da recarga dele.'],
      ['Lago de Lava', 'A cratera vira um lago de lava por 6 segundos.'],
      ['Impacto Direto', 'Quem estiver bem no meio da queda toma o dobro do dano.'],
      ['Chuva de Meteoros', 'Depois do Meteoro caem mais cinco, menores, em volta dele.']) } },

  raio: { nome: 'Raio', classe: 'Tempestuoso', desc: 'Rápido e saltador. Cada golpe pula de um inimigo para outro e deixa todos em choque.', hab: {
    ataque: h('Faísca Saltadora', 'O ataque vira um raio instantâneo que pula para mais 2 alvos.', ['Espera', .32], ['Salto', 3.5], ['Dano', 9], 0,
      ['Pulso Acelerado', 'Acertar quem está em choque deixa os ataques cada vez mais seguidos.'],
      ['Corrente sem Fim', 'O raio pula para mais 5 alvos, em vez de 2.'],
      ['Dedo do Céu', 'A cada 4 ataques, um raio cai do céu em cima do alvo.'],
      ['Tridente Elétrico', 'Mais dois raios saem para os lados a cada ataque.']),
    dash: h('Salto Relâmpago', 'O dash deixa um fio elétrico que fere quem encostar.', ['Recarga', 1.5], ['Fio', .9], ['Dano', 5], 0,
      ['Aterramento', 'Se o dash atravessar alguém em choque, ele volta na hora.'],
      ['Chegada do Trovão', 'Um raio cai do céu onde o dash termina e fere todos em volta.'],
      ['Fio Vivo', 'Quem já está em choque toma o dobro do dano do fio.'],
      ['Forma de Raio', 'Depois do dash você vira raio por 1,5 segundo e atravessa todos.']),
    marca: h('Choque', 'O inimigo em choque toma mais dano de tudo.', ['Dura', 3, 1], ['Alcance', null], ['Dano a mais', 20, '%'], 0,
      ['Fúria Elétrica', 'Cada golpe em quem está em choque adianta as suas recargas.'],
      ['Choque em Cadeia', 'Quem morre em choque passa o choque para todos em volta.'],
      ['Alta Tensão', 'O primeiro golpe em quem acabou de entrar em choque vale o dobro.'],
      ['Paralisia', 'Quem leva três choques seguidos fica parado por 1 segundo.']),
    q: h('Descarga', 'Um raio cai do teto onde você mirar e se espalha.', ['Recarga', 5], ['Queda', 1.8], ['Dano', 40], 20,
      ['Bateria', 'Cada inimigo em choque atingido devolve 1 segundo da recarga.'],
      ['Campo Elétrico', 'O chão onde a Descarga cai fica eletrificado por 3 segundos.'],
      ['Para-raios', 'Num alvo sozinho, a Descarga causa 60% mais dano. Bom contra chefes.'],
      ['Trovoada', 'Depois da Descarga caem mais dois raios, nos alvos mais perto dela.']),
    e: h('Esfera Voltaica', 'Uma esfera lenta que dispara raios em tudo por onde passa.', ['Recarga', 9], ['Alcance', 3], ['Dano', 6], 30,
      ['Pilha Eterna', 'Cada raio que a Esfera solta adianta a recarga dela.'],
      ['Esferas Gêmeas', 'A Esfera sai em dupla, uma para cada lado da mira.'],
      ['Sobretensão', 'Os raios da Esfera valem o dobro em quem está em choque.'],
      ['Esfera Guardiã', 'Em vez de ir embora, a Esfera gira em volta de você por 6 segundos.']),
    r: h('Tempestade do Juízo', 'Escurece tudo e faz chover raios em volta do mago por 3 segundos.', ['Recarga', 20], ['Tempestade', 7], ['Dano', 30], 50,
      ['Céu Carregado', 'Cada inimigo morto pela Tempestade adianta a próxima.'],
      ['Dilúvio de Raios', 'Caem dois raios de cada vez, em vez de um.'],
      ['Juízo Final', 'A Tempestade termina com um raio gigante no meio dela.'],
      ['Olho da Tempestade', 'A Tempestade anda junto com você e dura 1,5 s a mais.']) } },

  gelo: { nome: 'Gelo', classe: 'Criomante', desc: 'Esfria, congela e quebra. Segura os inimigos no lugar para bater mais forte.', hab: {
    ataque: h('Lança de Gelo', 'O ataque vira um estilhaço rápido que atravessa 2 alvos.', ['Espera', .35], ['Lança', 0], ['Dano', 10], 0,
      ['Mãos Geladas', 'Congelar alguém deixa você atacar duas vezes mais rápido por 2 segundos.'],
      ['Lança sem Fim', 'As lanças atravessam todo mundo e vão 50% mais longe.'],
      ['Lança Estilhaçante', 'Cada lança que acerta solta lascas que ferem e esfriam em volta.'],
      ['Lança Tripla', 'Três lanças em leque a cada ataque.']),
    dash: h('Passo Glacial', 'O dash deixa gelo no chão, que esfria quem pisar.', ['Recarga', 1.5], ['Trilha', 1.1], ['Dano', 3], 0,
      ['Sopro Frio', 'Enquanto houver alguém congelado, o dash volta duas vezes mais rápido.'],
      ['Avalanche', 'O dash empurra uma onda de neve que esfria todos no caminho.'],
      ['Freada de Gelo', 'Onde o dash termina saltam estacas, que ferem e congelam.'],
      ['Patins de Gelo', 'Em cima do seu próprio gelo você corre muito mais.']),
    marca: h('Congelamento', '3 marcas de frio congelam o inimigo. Congelado, ele toma mais dano.', ['Congela por', 2, 1], ['Alcance', null], ['Dano a mais', 50, '%'], 0,
      ['Era Glacial', 'Duas marcas de frio já congelam, em vez de três.'],
      ['Frio que Espalha', 'Quem congela esfria todos em volta.'],
      ['Vidro Fino', 'Quem está congelado toma o dobro do dano.'],
      ['Caco de Gelo', 'Quem morre congelado explode em lascas.']),
    q: h('Estacas Glaciais', 'Estacas de gelo brotam do chão em linha na direção da mira.', ['Recarga', 6], ['Fileira', 6.2], ['Dano', 22], 20,
      ['Raiz Gelada', 'Cada inimigo congelado pelas Estacas devolve 1 segundo da recarga.'],
      ['Estacas em Leque', 'Mais duas fileiras de Estacas, uma para cada lado.'],
      ['Ponto de Quebra', 'As Estacas causam 50% mais dano em quem está congelado.'],
      ['Jardim de Gelo', 'As Estacas ficam de pé por 2,5 s, esfriam quem encosta e estouram no fim.']),
    e: h('Nevasca', 'Uma nevasca fica onde você mirar, ferindo e congelando.', ['Recarga', 10], ['Nevasca', 3], ['Dano', 6], 30,
      ['Inverno Curto', 'Se a Nevasca acabar com alguém congelado, ela volta com metade da recarga.'],
      ['Frente Fria', 'Uma segunda Nevasca nasce em volta de você.'],
      ['Granizo', 'Pedras de gelo caem sem parar dentro da Nevasca.'],
      ['Olho da Nevasca', 'No fim a Nevasca se fecha: fere e congela todos que estiverem dentro.']),
    r: h('Zero Absoluto', 'Congela tudo ao redor e depois estilhaça de uma vez.', ['Recarga', 22], ['Gelo', 9], ['Dano', 80], 50,
      ['Degelo Rápido', 'Cada inimigo que quebra congelado devolve 1 segundo da recarga.'],
      ['Branco Total', 'O gelo vai até onde a tela alcança.'],
      ['Estilhaço Final', 'Quem já estava congelado quebra com o dobro da força.'],
      ['Segundo Inverno', 'Depois de estilhaçar, o gelo cresce de novo e quebra mais uma vez.']) } },

  plasma: { nome: 'Plasma', classe: 'Mago de Plasma', desc: 'Raio e fogo juntos: o choque encontra a queimadura e tudo explode sozinho.', hab: {
    ataque: h('Esfera de Plasma', 'Os dois cajados lançam uma esfera que explode e solta arcos.', ['Espera', .34], ['Explosão', 1.2], ['Dano', 13], 0,
      ['Núcleo Acelerado', 'Cada Sobrecarga deixa os próximos 3 ataques sem espera.'],
      ['Esfera Faminta', 'A esfera cresce a cada inimigo que acerta, e a explosão cresce junto.'],
      ['Carga Dupla', 'A cada 5 ataques, a esfera leva os dois elementos e causa o triplo do dano.'],
      ['Esfera Partida', 'A esfera se parte em três quando explode.']),
    dash: h('Rastro de Plasma', 'O dash deixa chamas ligadas por um fio elétrico.', ['Recarga', 1.5], ['Rastro', 1], ['Dano', 5], 0,
      ['Religar', 'Cada Sobrecarga causada pelo rastro devolve parte da recarga do dash.'],
      ['Fio Duplo', 'O dash deixa dois rastros, um de cada lado.'],
      ['Curto-circuito', 'Ao usar o dash de novo, o fio que o anterior deixou explode.'],
      ['Passo Nuclear', 'Quem você atravessar explode em Sobrecarga na hora.']),
    marca: h('Sobrecarga', 'Raio em quem queima, ou fogo em quem está em choque, explode em área.', ['De novo em', 1.2], ['Explosão', 2], ['Dano', 35], 0,
      ['Faísca Solta', 'O mesmo inimigo pode explodir de novo na metade do tempo.'],
      ['Reação em Cadeia', 'A Sobrecarga cresce e salta em raios para mais 4 alvos.'],
      ['Massa Crítica', 'Quanto mais inimigos na explosão, mais forte ela é.'],
      ['Poça Instável', 'Cada Sobrecarga deixa uma poça de plasma no chão por 2 segundos.']),
    q: h('Relâmpago em Brasa', 'O raio cai, incendeia quem estiver em volta e deixa uma poça de plasma.', ['Recarga', 6], ['Queda', 2], ['Dano', 45], 20,
      ['Brasa Ligada', 'Cada Sobrecarga que ele causa devolve 1 segundo da recarga.'],
      ['Três Relâmpagos', 'Caem três raios em linha, cada um com a sua poça.'],
      ['Poça Fervente', 'A poça de plasma ferve e explode no fim.'],
      ['Queda de Tensão', 'O raio cai na hora e trava quem for atingido.']),
    e: h('Coroa de Plasma', 'Um anel de chamas se abre e, na borda, descarrega em raios sobre todos.', ['Recarga', 7], ['Anel', 3.6], ['Dano', 26], 30,
      ['Ciclo Quente', 'Se a Coroa acertar 5 inimigos, ela volta com metade da recarga.'],
      ['Coroa Dupla', 'Abre um segundo anel, que gira para o outro lado.'],
      ['Borda Viva', 'Quem estiver na borda do anel toma o dobro do dano.'],
      ['Coroa Solar', 'O anel fica aceso em volta de você por 3 segundos.']),
    r: h('Feixe de Plasma', 'Os dois cajados juntam um feixe grosso que segue a mira por 2 segundos.', ['Recarga', 12], ['Largura', 1.5], ['Dano', 12], 50,
      ['Usina', 'Enquanto o Feixe estiver ligado, as outras magias recarregam em dobro.'],
      ['Feixe Solar', 'O Feixe fica 40% mais largo e dura 1 segundo a mais.'],
      ['Ponto Crítico', 'O Feixe fere cada vez mais enquanto ficar no mesmo alvo.'],
      ['Tesoura de Plasma', 'Saem dois Feixes, abertos em V.']) } },

  vapor: { nome: 'Fogo Verdadeiro', classe: 'Mago do Fogo Verdadeiro', desc: 'Fogo e gelo juntos: a chama roxa prende no gelo e queima ao mesmo tempo.', hab: {
    ataque: h('Chama Verdadeira', 'Um jato contínuo de chamas roxas, que queima e congela ao mesmo tempo.', ['Espera', .2], ['Jato', 5.4], ['Dano', 7], 0,
      ['Chama Inquieta', 'Cada Queima Gelada deixa o jato duas vezes mais rápido por 2 segundos.'],
      ['Sopro Longo', 'O jato vai 50% mais longe e abre mais para os lados.'],
      ['Chama Funda', 'O jato causa o dobro do dano em quem está em Queima Gelada.'],
      ['Jato Duplo', 'Sai um segundo jato pelas suas costas.']),
    dash: h('Rastro Verdadeiro', 'O dash deixa chamas roxas no chão.', ['Recarga', 1.5], ['Rastro', 1.2], ['Dano', 4], 0,
      ['Cinza e Neve', 'Cada Queima Gelada causada pelo rastro devolve parte da recarga do dash.'],
      ['Estátua Ardente', 'Fica uma estátua em chamas em cada ponta do dash, e as duas explodem.'],
      ['Pegadas Eternas', 'As chamas do rastro duram três vezes mais e queimam mais forte.'],
      ['Vento Quente', 'Em cima das suas chamas roxas você corre muito mais.']),
    marca: h('Queima Gelada', 'Fogo em quem está frio, ou gelo em quem queima, prende o alvo no gelo em chamas.', ['De novo em', 2.4], ['Alcance', null], ['Dano', 20], 0,
      ['Fogo sem Descanso', 'O mesmo inimigo pode acender de novo na metade do tempo.'],
      ['Contágio Verdadeiro', 'Quem está em Queima Gelada passa a chama para até 2 vizinhos.'],
      ['Gelo Explosivo', 'Quando a chama acaba, o gelo explode e fere todos em volta.'],
      ['Gelo que Não Derrete', 'A Queima Gelada prende o alvo por mais 1,5 segundo.']),
    q: h('Nova Verdadeira', 'Um anel de chamas roxas congela e queima todos em volta e deixa o chão aceso.', ['Recarga', 7], ['Anel', 3.7], ['Dano', 26], 20,
      ['Brasa e Geada', 'Cada inimigo em Queima Gelada devolve 1 segundo da recarga.'],
      ['Nova Gêmea', 'Logo depois do primeiro anel abre um segundo, maior.'],
      ['Anel Faminto', 'Quem já estava queimando ou com frio toma o dobro do dano.'],
      ['Sopro Verdadeiro', 'O anel se abre de uma vez e prende todos no lugar.']),
    e: h('Estacas em Chamas', 'Estacas de gelo brotam em linha já em chamas roxas, queimam quem está perto e estouram.', ['Recarga', 6], ['Fileira', 6], ['Dano', 18], 30,
      ['Lenha Fria', 'Se as Estacas pegarem 4 inimigos, elas voltam com metade da recarga.'],
      ['Bosque em Chamas', 'As Estacas saem em três fileiras, em vez de uma.'],
      ['Estouro Roxo', 'O estouro do fim causa o dobro do dano.'],
      ['Brotar Súbito', 'As Estacas brotam todas de uma vez, já acesas.']),
    r: h('Pira Verdadeira', 'Uma coluna de fogo roxo sobe na mira. Congela, queima e estilhaça no fim.', ['Recarga', 12], ['Pira', 3.8], ['Dano', 45], 50,
      ['Pira Faminta', 'Cada inimigo que morre na Pira devolve 2 segundos da recarga.'],
      ['Três Piras', 'Mais duas Piras menores sobem, uma de cada lado da primeira.'],
      ['Coração da Pira', 'No meio da Pira o dano é o dobro.'],
      ['Pira Perpétua', 'A Pira queima por quase o dobro do tempo e deixa o chão aceso no fim.']) } },

  tormenta: { nome: 'Tormenta Glacial', classe: 'Mago da Tormenta', desc: 'Gelo e raio juntos: o frio leva a eletricidade de um inimigo para o outro.', hab: {
    ataque: h('Disco Glacial', 'Um disco que atravessa todos, vai longe e volta acertando de novo.', ['Espera', .42], ['Disco', 1.5], ['Dano', 8], 0,
      ['Mão Certeira', 'Pegar o disco na volta deixa o próximo ataque pronto na hora.'],
      ['Disco Crescente', 'O disco cresce enquanto voa e volta com o dobro do tamanho.'],
      ['Disco Serra', 'Na ponta, o disco para e fica girando, cortando quem estiver ali.'],
      ['Discos Gêmeos', 'Cada ataque lança dois discos em V.']),
    dash: h('Rastro da Tormenta', 'O dash deixa cristais ligados por um fio elétrico.', ['Recarga', 1.5], ['Rastro', 1.1], ['Dano', 5], 0,
      ['Vento de Cauda', 'Cada Supercondução devolve parte da recarga do dash.'],
      ['Teia Elétrica', 'Os fios dos 3 últimos dashes se ligam e formam uma teia.'],
      ['Cristal Vivo', 'Os cristais do rastro estouram quando o fio some.'],
      ['Crista da Onda', 'O dash arrasta uma onda que leva e esfria quem tocar.']),
    marca: h('Supercondução', 'Raio em quem está frio, ou gelo em quem está em choque, solta arcos para os vizinhos.', ['De novo em', 1.2], ['Arcos', 4], ['Dano', 20], 0,
      ['Corrente Fria', 'O mesmo inimigo pode soltar arcos de novo na metade do tempo.'],
      ['Rede de Arcos', 'Os arcos saltam de vizinho em vizinho e pegam até 8 alvos.'],
      ['Céu Partido', 'Cada Supercondução também derruba um raio congelante em cima do alvo.'],
      ['Nó de Gelo', 'Quem leva um arco fica preso no gelo por 1 segundo.']),
    q: h('Jaula Elétrica', 'Cinco cristais cercam a mira e prendem o que está dentro numa jaula de raios.', ['Recarga', 8], ['Jaula', 2.4], ['Dano', 22], 20,
      ['Fechadura Viva', 'Cada inimigo que morre preso devolve 1 segundo da recarga.'],
      ['Duas Jaulas', 'Uma segunda Jaula fecha em volta de você.'],
      ['Cristal Condutor', 'A Jaula fere mais para cada inimigo preso dentro dela.'],
      ['Armadilha Rápida', 'A Jaula fecha na hora e puxa todos para o meio.']),
    e: h('Trovão Congelante', 'O trovão cai e o chão em volta congela em coroas de cristal.', ['Recarga', 6], ['Queda', 1.9], ['Dano', 40], 30,
      ['Trovão Adiantado', 'Cada Supercondução adianta a recarga do Trovão.'],
      ['Trovões em Fila', 'Caem três Trovões, um depois do outro, na direção da mira.'],
      ['Raio Cativo', 'O congelado guarda um raio dentro do gelo, que estoura quando quebra.'],
      ['Chão de Cristal', 'O gelo do Trovão fica no chão por 4 segundos e prende quem pisar.']),
    r: h('Vórtice Glacial', 'Um ciclone de gelo e raios que avança na direção da mira.', ['Recarga', 14], ['Vórtice', 1.8], ['Dano', 13], 50,
      ['Tempo Fechado', 'Cada inimigo morto no Vórtice devolve 2 segundos da recarga.'],
      ['Olho do Furacão', 'O Vórtice fica parado onde você mirar, 40% maior e por 1,5 s a mais.'],
      ['Centro da Tormenta', 'No meio do Vórtice o dano é o dobro.'],
      ['Vórtices Gêmeos', 'O Vórtice sai em dupla e varre os dois lados da mira.']) } } };

// ---- as estrelas de número (1ª e 2ª de cada caminho): nome, conta e texto
const num = (v) => { const p = v < 1 ? 100 : v < 10 ? 10 : 1; return String(Math.round(v * p + 1e-6) / p).replace('.', ','); };
const tecla = (c, hab) => (hab === 'marca' && PAIS[c] ? 'Reação' : TECLA[hab]);
const TIPO = (hab) => (hab === 'ataque' || hab === 'dash' || hab === 'marca' ? hab : 'magia');
const CHANCE = { ataque: 'Golpe a mais', dash: 'Dash de graça', marca: 'Marca em dobro', magia: 'Sai de novo' };
/** Valor de um caminho com `n` estrelas (0 a 2; a 3ª não mexe no número). */
function valor(c, hab, i, n) {
  const H = CEU[c].hab[hab], k = Math.min(n, 2), x = i === 0 ? H.cad : i === 1 ? H.area : H.dano;
  if (i === 3) return [0, 20, 40][k] + '%';
  if (i === 0) return num(x[1] * (x[2] ? [1, 1.1, 1.25] : [1, .9, .75])[k]) + ' s';
  if (i === 2) return num(x[1] * [1, 1.15, 1.35][k]) + (x[2] || '');
  if (x[1] === null) return ['só o alvo', '1 bloco', '2 blocos'][k];
  if (x[1] === 0) return ['normal', '+15%', '+35%'][k];
  const v = num(x[1] * [1, 1.15, 1.35][k]);
  return v + (parseFloat(v.replace(',', '.')) < 2 ? ' bloco' : ' blocos');
}
const rotuloDe = (c, hab, i) => (i === 3 ? (hab === 'marca' && PAIS[c] ? 'Reação em dobro' : CHANCE[TIPO(hab)]) : CEU[c].hab[hab][['cad', 'area', 'dano'][i]][0]);
// 1ª estrela da Cadência: muda conforme o que ela acelera
const RITMO = {
  ataque: ['Espera # menor', 'A espera entre um ataque e outro fica # menor'], dash: ['Recarga # menor', 'O dash volta # mais cedo'],
  magia: ['Recarga # menor', 'Ela volta # mais cedo'], reacao: ['Espera # menor', 'No mesmo inimigo, a reação volta # mais cedo'],
  fogo: ['Queima # mais rápido', 'O fogo fere # mais vezes'], raio: ['Dura # mais', 'O choque fica # mais tempo no inimigo'],
  gelo: ['Congela # mais tempo', 'O gelo segura o inimigo # mais tempo'] };
/** Nome e texto de uma estrela. */
function estrela(c, hab, i, k) {
  const H = CEU[c].hab[hab], t = TIPO(hab);
  if (k === 2) return H.fim[i];
  const p = [[10, 25], [15, 35], [15, 35], [20, 40]][i], r = rotuloDe(c, hab, i), fim = k ? `, em vez de ${p[0]}%.` : '.';
  const troca = ([nome, texto]) => [nome.replace('#', p[k] + '%'), texto.replace('#', p[k] + '%') + fim];
  if (i === 0) return troca(RITMO[t === 'marca' ? (PAIS[c] ? 'reacao' : c) : t]);
  if (i === 1 && H.area[1] === null) return [`Alcança ${k ? '2 blocos' : '1 bloco'}`, `Pega também quem estiver a até ${k ? '2 blocos' : '1 bloco'} do alvo.`];
  if (i === 1) return troca([r + ' # maior', 'O tamanho fica # maior, no desenho e no dano']);
  if (i === 2) return troca(H.dano[2] ? ['# mais forte', 'O dano a mais que o inimigo toma cresce #'] : ['+# de dano', 'Causa # mais dano']);
  return [`${r}: ${p[k]}%`, `${p[k]}% de chance de ${{ ataque: 'sair um golpe a mais, de graça', dash: 'o dash não gastar a recarga',
    marca: PAIS[c] ? 'a reação acontecer duas vezes' : 'um golpe marcar duas vezes', magia: 'ela sair outra vez, de graça' }[t]}.`];
}
