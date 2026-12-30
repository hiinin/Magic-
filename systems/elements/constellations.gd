extends RefCounted
## As seis constelações do céu: a classe de cada elemento e de cada fusão, as seis
## habilidades dela e o que cada estrela faz. É AQUI que se balanceia o jogo: os golpes e a
## tela leem estes números. Como eles foram achados está em docs/balanceamento.md.
##
## Cada habilidade tem 4 caminhos (Path) de 3 estrelas: as duas primeiras mudam um número e
## a terceira muda o golpe. De cada uma:
##  - rate    Cadência: [rótulo, segundos, true se durar mais é melhor], ou [rótulo, texto] quando
##            só dá para mostrar o que as estrelas somam
##  - size    Área: [rótulo, blocos], ou [rótulo, texto], do mesmo jeito
##  - power   Dano: [rótulo, valor, unidade]
##  - steps   o que valem a 1ª e a 2ª estrela de cada caminho, em % (o total, não a soma).
##            Quando a área é só o alvo, são blocos em volta dele
##  - ends    a terceira de cada caminho. `id` é o nome dela no código: Combat.on(&"fogo/cruz")
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

enum Path { RATE, AREA, POWER, EFFECT }

const PATHS := [["Cadência", "velocidade e recarga"], ["Área", "tamanho do golpe"],
		["Dano", "força do golpe"], ["Efeito", "muda o golpe"]]
## Estrelas de cada caminho.
const STEPS := 3
## O que a classe dá só por ser escolhida, em % (`bonus`).
const BONUS_NAMES := {&"dano": "Dano", &"area": "Área", &"cadencia": "Cadência", &"velocidade": "Velocidade",
		&"recarga": "Recarga"}

## Harmonia: cada habilidade com HARMONY_FROM estrelas ou mais, depois da primeira, soma HARMONY %
## de dano em tudo. Os 4 caminhos de uma habilidade se multiplicam entre si e os de habilidades
## diferentes só se somam: sem isto, focar em uma renderia bem mais do que melhorar várias.
const HARMONY := 15
const HARMONY_FROM := 3

const ATTACK := Elements.ATTACK
const DASH := Elements.DASH
const MARK := Elements.MARK
const ONLY_TARGET := "só o alvo"
## Quanto cada habilidade gasta de mana. As três seguidas esvaziam a barra (100).
const MANA := {&"q": 20.0, &"e": 30.0, &"r": 50.0}
## As estrelas de Cadência de uma magia poupam esta vez mais mana do que recarga.
const MANA_SAVED := 2.0
## Golpes que escolhem os alvos: cada estrela de Área também soma um.
const MORE_TARGETS := {&"raio/ataque": "O raio pula # mais longe e para mais %s",
		&"raio/e": "A Esfera alcança # mais longe e acerta mais %s por vez",
		&"tormenta/marca": "Os arcos vão # mais longe e pegam mais %s"}

const SKY := {
	Elements.FOGO: {text = "Queima aos poucos e explode em área. Bom contra muitos inimigos juntos.",
		bonus = {&"dano": 10, &"area": 10}, skills = {
		ATTACK: {name = "Bola de Fogo", text = "O ataque vira uma bola de fogo que explode em área.",
			rate = ["Espera", 0.42], size = ["Explosão", 1.2], power = ["Dano", 19.5],
			steps = [[10, 20], [20, 40], [10, 20], [10, 20]], ends = [
			{id = &"pavio", name = "Pavio Curto", text = "Acertar quem já está queimando deixa o próximo ataque mais rápido."},
			{id = &"mais", name = "Bola Infernal", text = "A bola explode numa área bem maior e deixa o chão queimando."},
			{id = &"cheio", name = "Golpe Cheio", text = "A cada 5 ataques sai uma bola gigante, com o dobro do dano."},
			{id = &"quica", name = "Bola que Quica", text = "Depois de explodir, a bola quica para a frente e explode de novo."}]},
		DASH: {name = "Rastro em Chamas", text = "O dash deixa o chão em chamas por onde você passou.",
			rate = ["Recarga", 1.5], size = ["Rastro", 0.9], power = ["Dano", 8.0],
			steps = [[15, 30], [25, 50], [35, 70], [20, 40]], ends = [
			{id = &"folego", name = "Fôlego de Fogo", text = "O dash atravessa os inimigos, e cada um devolve parte da recarga dele."},
			{id = &"chegada", name = "Chegada Explosiva", text = "O lugar onde o dash termina explode e fere todos em volta."},
			{id = &"pele", name = "Pele em Chamas", text = "O dash atravessa os inimigos: fere quem tocar e deixa queimando no máximo."},
			{id = &"cometa", name = "Cometa", text = "O dash vira um salto: você passa por cima de todos e cai em chamas."}]},
		MARK: {name = "Queimadura", text = "O fogo que fica no inimigo. Cada golpe põe mais uma marca, até 5.",
			rate = ["Queima a cada", 0.5], size = ["Alcance", ONLY_TARGET], power = ["Dano", 1.0],
			steps = [[15, 30], [2, 3], [25, 50], [25, 50]], ends = [
			{id = &"combustao", name = "Combustão", text = "Quem está com a queimadura no máximo queima 50% mais rápido."},
			{id = &"contagio", name = "Contágio", text = "A cada segundo, quem queima solta uma chama no vizinho mais perto."},
			{id = &"coracao", name = "Coração em Brasa", text = "A queimadura acumula até 7 vezes, em vez de 5."},
			{id = &"supernova", name = "Supernova", text = "Quem chega ao máximo de queimadura explode e acerta todos em volta."}]},
		&"q": {name = "Nova de Brasas", text = "Um anel de fogo se abre em volta do mago e pega todo mundo.",
			rate = ["Recarga", 6.0], size = ["Anel", 3.5], power = ["Dano", 75.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"fornalha", name = "Fornalha Viva", text = "Cada inimigo já em chamas que a Nova pega devolve 0,5 s da recarga, até 40% dela."},
			{id = &"dupla", name = "Nova Dupla", text = "Um segundo anel, bem maior, se abre logo depois do primeiro."},
			{id = &"brasas", name = "Terra em Brasa", text = "O chão da Nova fica pegando fogo por 3 segundos."},
			{id = &"onda", name = "Onda de Calor", text = "O anel se abre de uma vez, queima mais e empurra todos para longe."}]},
		&"e": {name = "Muralha de Fogo", text = "Ergue uma parede de chamas onde você mirar. Quem estiver nela queima sem parar.",
			rate = ["Recarga", 9.0], size = ["Parede", 4.4], power = ["Dano", 17.0],
			steps = [[15, 30], [25, 50], [30, 60], [25, 50]], ends = [
			{id = &"guardada", name = "Brasa Guardada", text = "Se a Muralha queimar 3 inimigos, 40% da recarga volta na hora."},
			{id = &"cruz", name = "Muralha em Cruz", text = "A Muralha ganha uma segunda parede e vira uma cruz. No meio, as duas queimam."},
			{id = &"branco", name = "Fogo Branco", text = "Quanto mais tempo alguém fica na parede, mais ela queima."},
			{id = &"marcha", name = "Muralha em Marcha", text = "A Muralha avança na direção da mira e queima quem estiver na frente."}]},
		&"r": {name = "Meteoro", text = "Marca o chão e derruba um meteoro: o maior golpe único do jogo.",
			rate = ["Recarga", 20.0], size = ["Cratera", 3.5], power = ["Dano", 220.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"aberto", name = "Céu Aberto", text = "Cada inimigo que o Meteoro acerta devolve 1 segundo da recarga, até 40% dela."},
			{id = &"lava", name = "Lago de Lava", text = "A cratera vira um lago de lava por 6 segundos."},
			{id = &"impacto", name = "Impacto Direto", text = "Quem estiver bem no meio da queda toma 50% mais dano."},
			{id = &"chuva", name = "Chuva de Meteoros", text = "Depois do Meteoro caem mais cinco, menores, em volta dele."}]}}},

	Elements.RAIO: {text = "Rápido e saltador. Cada golpe pula de um inimigo para outro e deixa todos em choque.",
		bonus = {&"cadencia": 10, &"velocidade": 10}, skills = {
		ATTACK: {name = "Faísca Saltadora", text = "O ataque vira um raio instantâneo que pula para mais 2 alvos.",
			rate = ["Espera", 0.32], size = ["Salto", 3.5], power = ["Dano", 15.5],
			steps = [[10, 20], [20, 40], [10, 20], [10, 20]], ends = [
			{id = &"pulso", name = "Pulso Acelerado", text = "Acertar quem está em choque deixa os ataques cada vez mais seguidos."},
			{id = &"mais", name = "Corrente sem Fim", text = "O raio pula para mais 6 alvos, em vez de 4."},
			{id = &"ceu", name = "Dedo do Céu", text = "A cada 4 ataques, um raio cai do céu em cima do alvo."},
			{id = &"tridente", name = "Tridente Elétrico", text = "Mais dois raios saem para os lados a cada ataque."}]},
		DASH: {name = "Salto Relâmpago", text = "O dash deixa um fio elétrico que fere quem encostar.",
			rate = ["Recarga", 1.5], size = ["Fio", 0.9], power = ["Dano", 9.0],
			steps = [[15, 30], [25, 50], [35, 70], [20, 40]], ends = [
			{id = &"aterramento", name = "Aterramento", text = "O dash atravessa os inimigos. Se um deles estiver em choque, ele volta na metade do tempo."},
			{id = &"chegada", name = "Chegada do Trovão", text = "Um raio cai do céu onde o dash termina e fere todos em volta."},
			{id = &"vivo", name = "Fio Vivo", text = "Quem já está em choque toma 50% mais dano do fio."},
			{id = &"forma", name = "Forma de Raio", text = "Depois do dash você vira raio por 1,5 segundo: atravessa todos e fere quem tocar."}]},
		MARK: {name = "Choque", text = "O inimigo em choque toma mais dano de tudo.",
			rate = ["Recargas", "normais"], size = ["Alcance", ONLY_TARGET], power = ["Dano a mais", 20.0, "%"],
			steps = [[10, 20], [2, 3], [30, 60], [30, 60]], ends = [
			{id = &"furia", name = "Fúria Elétrica", text = "Cada golpe em quem está em choque adianta as suas recargas."},
			{id = &"cadeia", name = "Choque em Cadeia", text = "A cada segundo, quem está em choque solta uma faísca no vizinho mais perto."},
			{id = &"tensao", name = "Alta Tensão", text = "Cada golpe em quem está em choque soma 1% ao dano a mais, até 12%."},
			{id = &"paralisia", name = "Paralisia", text = "Quem leva muitos choques seguidos trava por 1 segundo e toma dano."}]},
		&"q": {name = "Descarga", text = "Um raio cai do teto onde você mirar e se espalha.",
			rate = ["Recarga", 5.0], size = ["Queda", 1.8], power = ["Dano", 76.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"bateria", name = "Bateria", text = "Cada inimigo em choque atingido devolve 0,5 s da recarga, até 40% dela."},
			{id = &"campo", name = "Campo Elétrico", text = "O chão onde a Descarga cai fica eletrificado por 3 segundos."},
			{id = &"para", name = "Para-raios", text = "Num alvo sozinho, a Descarga causa o dobro do dano. Bom contra chefes."},
			{id = &"trovoada", name = "Trovoada", text = "Depois da Descarga caem mais dois raios, nos alvos mais perto dela."}]},
		&"e": {name = "Esfera Voltaica", text = "Uma esfera lenta que dispara raios em tudo por onde passa.",
			rate = ["Recarga", 9.0], size = ["Alcance", 3.0], power = ["Dano", 18.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"pilha", name = "Pilha Eterna", text = "Cada raio que a Esfera solta adianta a recarga dela."},
			{id = &"gemeas", name = "Esferas Gêmeas", text = "A Esfera sai em dupla, uma para cada lado da mira."},
			{id = &"sobretensao", name = "Sobretensão", text = "Os raios da Esfera ferem bem mais quem está em choque."},
			{id = &"guardia", name = "Esfera Guardiã", text = "Em vez de ir embora, a Esfera gira em volta de você por 6 segundos. São até 3 de uma vez."}]},
		&"r": {name = "Tempestade do Juízo", text = "Escurece tudo e faz chover raios em volta do mago por 3 segundos.",
			rate = ["Recarga", 20.0], size = ["Tempestade", 7.0], power = ["Dano", 25.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"carregado", name = "Céu Carregado", text = "Cada raio que acerta alguém adianta a próxima Tempestade."},
			{id = &"diluvio", name = "Dilúvio de Raios", text = "Caem dois raios de cada vez, em vez de um."},
			{id = &"juizo", name = "Juízo Final", text = "A Tempestade termina com um raio gigante no meio dela."},
			{id = &"olho", name = "Olho da Tempestade", text = "A Tempestade anda junto com você e dura 1 segundo a mais."}]}}},

	Elements.GELO: {text = "Esfria, congela e quebra. Segura os inimigos no lugar para bater mais forte.",
		bonus = {&"dano": 10, &"recarga": 10}, skills = {
		ATTACK: {name = "Lança de Gelo", text = "O ataque vira um estilhaço rápido que atravessa 2 alvos.",
			rate = ["Espera", 0.35], size = ["Lança", "normal"], power = ["Dano", 16.5],
			steps = [[10, 20], [20, 40], [10, 20], [10, 20]], ends = [
			{id = &"maos", name = "Mãos Geladas", text = "Congelar alguém deixa você atacar mais rápido por 2 segundos."},
			{id = &"semfim", name = "Lança sem Fim", text = "As lanças atravessam todo mundo, vão 50% mais longe e ferem 25% mais."},
			{id = &"lasca", name = "Lança Estilhaçante", text = "Cada lança que acerta solta lascas que ferem e esfriam em volta."},
			{id = &"mais", name = "Lança Tripla", text = "Três lanças em leque a cada ataque."}]},
		DASH: {name = "Passo Glacial", text = "O dash deixa gelo no chão, que esfria quem pisar.",
			rate = ["Recarga", 1.5], size = ["Trilha", 1.1], power = ["Dano", 5.5],
			steps = [[15, 30], [25, 50], [35, 70], [20, 40]], ends = [
			{id = &"sopro", name = "Sopro Frio", text = "Enquanto houver alguém congelado, o dash volta duas vezes mais rápido."},
			{id = &"avalanche", name = "Avalanche", text = "O dash empurra uma onda de neve que fere e esfria todos no caminho."},
			{id = &"freada", name = "Freada de Gelo", text = "Onde o dash termina saltam estacas, que ferem e congelam."},
			{id = &"patins", name = "Patins de Gelo", text = "Em cima do seu próprio gelo você corre e ataca mais rápido."}]},
		MARK: {name = "Congelamento", text = "3 marcas de frio congelam o inimigo. Congelado, ele toma mais dano.",
			rate = ["Congela por", 2.0, true], size = ["Alcance", ONLY_TARGET], power = ["Dano a mais", 40.0, "%"],
			steps = [[30, 60], [2, 3], [25, 50], [30, 60]], ends = [
			{id = &"era", name = "Era Glacial", text = "Duas marcas de frio já congelam, em vez de três, e o gelo fere ao prender."},
			{id = &"espalha", name = "Frio que Espalha", text = "Quem congela solta uma onda que fere e passa 2 marcas de frio para todos em volta."},
			{id = &"vidro", name = "Vidro Fino", text = "Quem está congelado toma muito mais dano."},
			{id = &"caco", name = "Caco de Gelo", text = "Quando o gelo de alguém quebra, ele explode em lascas."}]},
		&"q": {name = "Estacas Glaciais", text = "Estacas de gelo brotam do chão em linha na direção da mira.",
			rate = ["Recarga", 6.0], size = ["Fileira", 6.2], power = ["Dano", 75.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"raiz", name = "Raiz Gelada", text = "Cada inimigo congelado que as Estacas acertam devolve 1 segundo da recarga, até 40% dela."},
			{id = &"leque", name = "Estacas em Leque", text = "Mais quatro fileiras de Estacas, duas para cada lado."},
			{id = &"quebra", name = "Ponto de Quebra", text = "As Estacas causam 50% mais dano em quem está congelado."},
			{id = &"jardim", name = "Jardim de Gelo", text = "As Estacas ficam de pé por 2,5 s, esfriam quem encosta e estouram no fim."}]},
		&"e": {name = "Nevasca", text = "Uma nevasca fica onde você mirar, ferindo e congelando.",
			rate = ["Recarga", 10.0], size = ["Nevasca", 3.0], power = ["Dano", 10.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"curto", name = "Inverno Curto", text = "Se a Nevasca acabar com alguém congelado, 25% da recarga volta na hora."},
			{id = &"frente", name = "Frente Fria", text = "Uma segunda Nevasca, mais fraca, nasce em volta de você."},
			{id = &"granizo", name = "Granizo", text = "Pedras de gelo caem sem parar dentro da Nevasca."},
			{id = &"olho", name = "Olho da Nevasca", text = "No fim a Nevasca se fecha: fere e congela todos que estiverem dentro."}]},
		&"r": {name = "Zero Absoluto", text = "Congela tudo ao redor e depois estilhaça de uma vez.",
			rate = ["Recarga", 22.0], size = ["Gelo", 6.0], power = ["Dano", 130.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"degelo", name = "Degelo Rápido", text = "Cada inimigo que quebra congelado devolve 0,5 s da recarga, até 40% dela."},
			{id = &"branco", name = "Branco Total", text = "O gelo vai até onde a tela alcança e quebra 25% mais forte."},
			{id = &"final", name = "Estilhaço Final", text = "Quem já estava congelado quebra com 60% mais força."},
			{id = &"segundo", name = "Segundo Inverno", text = "Depois de estilhaçar, o gelo cresce de novo e quebra mais uma vez."}]}}},

	Elements.PLASMA: {text = "Raio e fogo juntos: o choque encontra a queimadura e tudo explode sozinho.",
		bonus = {&"dano": 10, &"cadencia": 10}, skills = {
		ATTACK: {name = "Esfera de Plasma", text = "Os dois cajados lançam uma esfera que explode e solta arcos.",
			rate = ["Espera", 0.34], size = ["Explosão", 1.2], power = ["Dano", 8.7],
			steps = [[10, 20], [20, 40], [15, 30], [10, 20]], ends = [
			{id = &"nucleo", name = "Núcleo Acelerado", text = "Cada Sobrecarga deixa os ataques mais rápidos por 1 segundo."},
			{id = &"faminta", name = "Esfera Faminta", text = "A explosão cresce a cada inimigo que pega."},
			{id = &"carga", name = "Carga Dupla", text = "A cada 5 ataques, a esfera leva os dois elementos e causa o dobro do dano."},
			{id = &"partida", name = "Esfera Partida", text = "A esfera se parte em três quando explode."}]},
		DASH: {name = "Rastro de Plasma", text = "O dash deixa chamas ligadas por um fio elétrico.",
			rate = ["Recarga", 1.5], size = ["Rastro", 1.0], power = ["Dano", 5.0],
			steps = [[15, 30], [25, 50], [35, 70], [20, 40]], ends = [
			{id = &"religar", name = "Religar", text = "Cada Sobrecarga devolve parte da recarga do dash."},
			{id = &"duplo", name = "Fio Duplo", text = "O dash deixa dois rastros, um de cada lado."},
			{id = &"curto", name = "Curto-circuito", text = "Ao usar o dash de novo, o fio que o anterior deixou explode."},
			{id = &"nuclear", name = "Passo Nuclear", text = "O dash atravessa e fere os inimigos, e quem ele tocar explode em Sobrecarga."}]},
		MARK: {name = "Sobrecarga", text = "Raio em quem queima, ou fogo em quem está em choque, explode em área.",
			rate = ["De novo em", 1.2], size = ["Explosão", 2.0], power = ["Dano", 11.6],
			steps = [[15, 30], [20, 40], [35, 70], [30, 60]], ends = [
			{id = &"faisca", name = "Faísca Solta", text = "O mesmo inimigo pode explodir de novo bem mais cedo."},
			{id = &"cadeia", name = "Reação em Cadeia", text = "A Sobrecarga cresce e salta em raios para mais 4 alvos."},
			{id = &"massa", name = "Massa Crítica", text = "Quanto mais inimigos na explosão, mais forte ela é."},
			{id = &"poca", name = "Poça Instável", text = "Cada Sobrecarga deixa uma poça de plasma no chão por 2 segundos."}]},
		&"q": {name = "Relâmpago em Brasa", text = "O raio cai, incendeia quem estiver em volta e deixa uma poça de plasma.",
			rate = ["Recarga", 6.0], size = ["Queda", 2.0], power = ["Dano", 48.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"ligada", name = "Brasa Ligada", text = "Cada inimigo em chamas que o raio acerta devolve 1 segundo da recarga, até 40% dela."},
			{id = &"tres", name = "Três Relâmpagos", text = "Caem três raios em linha, cada um com a sua poça."},
			{id = &"fervente", name = "Poça Fervente", text = "A poça de plasma ferve e explode no fim."},
			{id = &"queda", name = "Queda de Tensão", text = "O raio cai na hora, fere mais e trava quem for atingido."}]},
		&"e": {name = "Coroa de Plasma", text = "Um anel de chamas se abre e, na borda, descarrega em raios sobre todos.",
			rate = ["Recarga", 7.0], size = ["Anel", 3.6], power = ["Dano", 42.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"ciclo", name = "Ciclo Quente", text = "Se a Coroa acertar 3 inimigos, 40% da recarga volta na hora."},
			{id = &"coroa", name = "Coroa Dupla", text = "Um segundo anel, maior, se abre logo depois do primeiro."},
			{id = &"borda", name = "Borda Viva", text = "Quem estiver na borda do anel toma o dobro do dano."},
			{id = &"ronda", name = "Coroa Solar", text = "O anel fica aceso em volta de você por 3 segundos."}]},
		&"r": {name = "Feixe de Plasma", text = "Os dois cajados juntam um feixe grosso que segue a mira por 2 segundos.",
			rate = ["Recarga", 12.0], size = ["Largura", 1.5], power = ["Dano", 18.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"usina", name = "Usina", text = "Enquanto o Feixe estiver ligado, as outras magias recarregam bem mais rápido."},
			{id = &"solar", name = "Feixe Solar", text = "O Feixe fica 40% mais largo e dura 1 segundo a mais."},
			{id = &"critico", name = "Ponto Crítico", text = "O Feixe fere cada vez mais enquanto ficar no mesmo alvo."},
			{id = &"tesoura", name = "Tesoura de Plasma", text = "Saem dois Feixes, abertos em V."}]}}},

	Elements.VAPOR: {text = "Fogo e gelo juntos: a chama roxa prende no gelo e queima ao mesmo tempo.",
		bonus = {&"area": 10, &"recarga": 10}, skills = {
		ATTACK: {name = "Chama Verdadeira", text = "Um jato contínuo de chamas roxas, que queima e congela ao mesmo tempo.",
			rate = ["Espera", 0.2], size = ["Jato", 5.4], power = ["Dano", 3.8],
			steps = [[10, 20], [20, 40], [15, 30], [10, 20]], ends = [
			{id = &"inquieta", name = "Chama Inquieta", text = "Cada Queima Gelada deixa o jato mais rápido por 2 segundos."},
			{id = &"longo", name = "Sopro Longo", text = "O jato vai 50% mais longe e abre mais para os lados."},
			{id = &"funda", name = "Chama Funda", text = "O jato causa bem mais dano em quem está em Queima Gelada."},
			{id = &"jato", name = "Jato Duplo", text = "Sai um segundo jato pelas suas costas."}]},
		DASH: {name = "Rastro Verdadeiro", text = "O dash deixa chamas roxas no chão.",
			rate = ["Recarga", 1.5], size = ["Rastro", 1.2], power = ["Dano", 3.0],
			steps = [[15, 30], [25, 50], [35, 70], [20, 40]], ends = [
			{id = &"cinza", name = "Cinza e Neve", text = "Cada Queima Gelada devolve parte da recarga do dash."},
			{id = &"estatua", name = "Estátua Ardente", text = "Fica uma estátua em chamas em cada ponta do dash, e as duas explodem."},
			{id = &"pegadas", name = "Pegadas Eternas", text = "As chamas do rastro duram o dobro do tempo."},
			{id = &"vento", name = "Vento Quente", text = "Em cima das suas chamas roxas você corre e ataca mais rápido."}]},
		MARK: {name = "Queima Gelada", text = "Fogo em quem está frio, ou gelo em quem queima, prende o alvo no gelo em chamas.",
			rate = ["De novo em", 2.4], size = ["Alcance", ONLY_TARGET], power = ["Dano", 6.0],
			steps = [[15, 30], [2, 3], [25, 50], [30, 60]], ends = [
			{id = &"descanso", name = "Fogo sem Descanso", text = "O mesmo inimigo pode acender de novo bem mais cedo."},
			{id = &"contagio", name = "Contágio Verdadeiro", text = "Quem está em Queima Gelada passa a chama para até 3 vizinhos."},
			{id = &"estouro", name = "Gelo Explosivo", text = "Quando a chama acaba, o gelo explode e fere todos em volta."},
			{id = &"eterno", name = "Gelo que Não Derrete", text = "A Queima Gelada prende o alvo por mais 1,5 segundo."}]},
		&"q": {name = "Nova Verdadeira", text = "Um anel de chamas roxas congela e queima todos em volta e deixa o chão aceso.",
			rate = ["Recarga", 7.0], size = ["Anel", 3.7], power = ["Dano", 23.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"geada", name = "Brasa e Geada", text = "Cada inimigo que já estava em Queima Gelada devolve 1 segundo da recarga, até 40% dela."},
			{id = &"gemea", name = "Nova Gêmea", text = "Logo depois do primeiro anel abre um segundo, maior."},
			{id = &"faminto", name = "Anel Faminto", text = "Quem já estava queimando ou com frio toma o dobro do dano."},
			{id = &"sopro", name = "Sopro Verdadeiro", text = "O anel se abre de uma vez, fere mais e prende todos por mais tempo."}]},
		&"e": {name = "Estacas em Chamas", text = "Estacas de gelo brotam em linha já em chamas roxas, queimam quem está perto e estouram.",
			rate = ["Recarga", 6.0], size = ["Fileira", 6.0], power = ["Dano", 21.5],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"lenha", name = "Lenha Fria", text = "Se as Estacas pegarem 3 inimigos, 40% da recarga volta na hora."},
			{id = &"bosque", name = "Bosque em Chamas", text = "As Estacas saem em três fileiras, em vez de uma."},
			{id = &"roxo", name = "Estouro Roxo", text = "O estouro do fim causa o dobro do dano."},
			{id = &"subito", name = "Brotar Súbito", text = "As Estacas brotam todas de uma vez e já estouram ao sair do chão."}]},
		&"r": {name = "Pira Verdadeira", text = "Uma coluna de fogo roxo sobe na mira. Congela, queima e estilhaça no fim.",
			rate = ["Recarga", 12.0], size = ["Pira", 3.8], power = ["Dano", 21.5],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"faminta", name = "Pira Faminta", text = "Cada inimigo que a Pira pega devolve 1 segundo da recarga, até 40% dela."},
			{id = &"tres", name = "Três Piras", text = "Mais duas Piras menores sobem, uma de cada lado da primeira."},
			{id = &"coracao", name = "Coração da Pira", text = "No meio da Pira o dano é 60% maior."},
			{id = &"perpetua", name = "Pira Perpétua", text = "A Pira queima por quase o dobro do tempo e deixa o chão aceso no fim."}]}}},

	Elements.TORMENTA: {text = "Gelo e raio juntos: o frio leva a eletricidade de um inimigo para o outro.",
		bonus = {&"area": 10, &"velocidade": 10}, skills = {
		ATTACK: {name = "Disco Glacial", text = "Um disco que atravessa todos, vai longe e volta acertando de novo.",
			rate = ["Espera", 0.42], size = ["Disco", 1.5], power = ["Dano", 5.2],
			steps = [[10, 20], [20, 40], [15, 30], [10, 20]], ends = [
			{id = &"mao", name = "Mão Certeira", text = "Pegar o disco na volta deixa o próximo ataque mais rápido."},
			{id = &"crescente", name = "Disco Crescente", text = "O disco cresce enquanto voa e volta com o dobro do tamanho."},
			{id = &"serra", name = "Disco Serra", text = "O disco para onde você mirar e fica girando, cortando quem estiver ali."},
			{id = &"discos", name = "Discos Gêmeos", text = "Cada ataque lança dois discos em V."}]},
		DASH: {name = "Rastro da Tormenta", text = "O dash deixa cristais ligados por um fio elétrico.",
			rate = ["Recarga", 1.5], size = ["Rastro", 1.1], power = ["Dano", 4.0],
			steps = [[15, 30], [25, 50], [35, 70], [20, 40]], ends = [
			{id = &"cauda", name = "Vento de Cauda", text = "Cada Supercondução devolve parte da recarga do dash."},
			{id = &"teia", name = "Teia Elétrica", text = "Os fios dos 3 últimos dashes se ligam e formam uma teia."},
			{id = &"cristal", name = "Cristal Vivo", text = "Os cristais do rastro estouram quando o fio some."},
			{id = &"crista", name = "Crista da Onda", text = "O dash arrasta uma onda que leva, fere e esfria quem tocar."}]},
		MARK: {name = "Supercondução", text = "Raio em quem está frio, ou gelo em quem está em choque, solta arcos para os vizinhos.",
			rate = ["De novo em", 1.2], size = ["Alcance", 4.0], power = ["Dano", 6.8],
			steps = [[20, 40], [20, 40], [35, 70], [30, 60]], ends = [
			{id = &"corrente", name = "Corrente Fria", text = "O mesmo inimigo pode soltar arcos de novo bem mais cedo."},
			{id = &"rede", name = "Rede de Arcos", text = "Os arcos saltam de vizinho em vizinho, pegam até 8 alvos e ferem 40% mais."},
			{id = &"partido", name = "Céu Partido", text = "Cada Supercondução também derruba um raio congelante em cima do alvo."},
			{id = &"no", name = "Nó de Gelo", text = "Quem leva um arco fica preso no gelo por 1 segundo."}]},
		&"q": {name = "Jaula Elétrica", text = "Cinco cristais cercam a mira e prendem o que está dentro numa jaula de raios.",
			rate = ["Recarga", 8.0], size = ["Jaula", 2.4], power = ["Dano", 8.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"fechadura", name = "Fechadura Viva", text = "Cada inimigo que a Jaula prende devolve 1 segundo da recarga, até 40% dela."},
			{id = &"duas", name = "Duas Jaulas", text = "Uma segunda Jaula, mais fraca, fecha em volta de você."},
			{id = &"condutor", name = "Cristal Condutor", text = "A Jaula fere mais para cada inimigo preso dentro dela."},
			{id = &"armadilha", name = "Armadilha Rápida", text = "A Jaula fecha na hora, fere mais e puxa todos para o meio."}]},
		&"e": {name = "Trovão Congelante", text = "O trovão cai e o chão em volta congela em coroas de cristal.",
			rate = ["Recarga", 6.0], size = ["Queda", 1.9], power = ["Dano", 38.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"adiantado", name = "Trovão Adiantado", text = "Cada Supercondução adianta a recarga do Trovão."},
			{id = &"fila", name = "Trovões em Fila", text = "Caem três Trovões, um depois do outro, na direção da mira."},
			{id = &"cativo", name = "Raio Cativo", text = "Quem é atingido guarda um raio dentro do gelo, que estoura logo depois."},
			{id = &"chao", name = "Chão de Cristal", text = "O gelo do Trovão fica no chão por 4 segundos e prende quem pisar."}]},
		&"r": {name = "Vórtice Glacial", text = "Um ciclone de gelo e raios que avança na direção da mira.",
			rate = ["Recarga", 14.0], size = ["Vórtice", 1.8], power = ["Dano", 25.0],
			steps = [[15, 30], [20, 40], [30, 60], [25, 50]], ends = [
			{id = &"fechado", name = "Tempo Fechado", text = "Cada inimigo que o Vórtice pega devolve 1 segundo da recarga, até 40% dela."},
			{id = &"furacao", name = "Olho do Furacão", text = "O Vórtice fica 20% maior e gira parado onde você mirar, por menos tempo."},
			{id = &"centro", name = "Centro da Tormenta", text = "No meio do Vórtice o dano é 60% maior."},
			{id = &"gemeos", name = "Vórtices Gêmeos", text = "O Vórtice sai em dupla e varre os dois lados da mira."}]}}},
}

## Todas as terceiras estrelas, por id ("fogo/cruz"): owner, skill, path, name e text.
static var ends: Dictionary = _index()


static func _index() -> Dictionary:
	var out := {}
	for owner: StringName in SKY:
		for skill: StringName in SKY[owner].skills:
			var list: Array = SKY[owner].skills[skill].ends
			for path in list.size():
				out[StringName("%s/%s" % [owner, list[path].id])] = {owner = owner, skill = skill, path = path,
						name = list[path].name, text = list[path].text}
	return out


static func skill_of(owner: StringName, skill: StringName) -> Dictionary:
	return SKY[owner].skills[skill]


# ---------------------------------------------------------------- números

## Bônus da classe, em fração: bonus(&"fogo", &"dano") = 0.1.
static func bonus(owner: StringName, what: StringName) -> float:
	return SKY[owner].bonus.get(what, 0) / 100.0 if SKY.has(owner) else 0.0


## Quanto um caminho dá com `lit` estrelas acesas, em fração. A terceira muda o golpe, não o
## número.
static func gain(owner: StringName, skill: StringName, path: Path, lit: int) -> float:
	return 0.0 if lit <= 0 else skill_of(owner, skill).steps[path][mini(lit, 2) - 1] / 100.0


## O dano e o tamanho da tabela, antes das estrelas e da classe (para os golpes).
static func damage(owner: StringName, skill: StringName) -> float:
	return skill_of(owner, skill).power[1]


static func size(owner: StringName, skill: StringName) -> float:
	return skill_of(owner, skill).size[1]


## Segundos de espera (ou de duração) com `lit` estrelas, já com o bônus da classe. 0 quando a
## habilidade não tem tempo nenhum.
static func seconds(owner: StringName, skill: StringName, lit: int) -> float:
	var data: Array = skill_of(owner, skill).rate
	var up := gain(owner, skill, Path.RATE, lit)
	if data[1] is String:
		return 0.0
	if data.size() > 2:
		return data[1] * (1.0 + up)
	var haste := 0.0
	if skill == ATTACK:
		haste = bonus(owner, &"cadencia")
	elif skill in [&"q", &"e", &"r"]:
		haste = bonus(owner, &"recarga")
	return data[1] * (1.0 - up) * (1.0 - haste)


## Mana que uma habilidade gasta. As estrelas de Cadência poupam mana junto com a recarga: sem
## isso, a magia que sai mais vezes só secaria a barra mais cedo.
static func mana(owner: StringName, skill: StringName, lit: int) -> float:
	return MANA[skill] * (1.0 - MANA_SAVED * gain(owner, skill, Path.RATE, lit))


## Alvos a mais que as estrelas de Área dão.
static func more_targets(owner: StringName, skill: StringName, lit: int) -> int:
	return mini(lit, 2) if MORE_TARGETS.has(StringName("%s/%s" % [owner, skill])) else 0


## A área deste golpe é só o alvo? Aí as estrelas de Área valem blocos em volta dele.
static func only_target(owner: StringName, skill: StringName) -> bool:
	var data: Variant = skill_of(owner, skill).size[1]
	return data is String and data == ONLY_TARGET


## Quantas vezes maior fica o golpe. 1 = o tamanho da tabela.
static func area_mult(owner: StringName, skill: StringName, lit: int) -> float:
	return 1.0 + bonus(owner, &"area") + (0.0 if only_target(owner, skill) else gain(owner, skill, Path.AREA, lit))


## Alcance da marca em volta do alvo, em blocos.
static func reach(owner: StringName, lit: int) -> float:
	return gain(owner, MARK, Path.AREA, lit) * 100.0 if only_target(owner, MARK) else 0.0


# ---------------------------------------------------------------- textos

## 5.25 -> "5,3" · 0.315 -> "0,32" · 34.0 -> "34"
static func number(value: float) -> String:
	var digits := 100.0 if value < 1.0 else (10.0 if value < 10.0 else 1.0)
	return String.num(roundf(value * digits) / digits).trim_suffix(".0").replace(".", ",")


## O que um caminho mostra no painel com `lit` estrelas. `by` = a classe de agora, quando não é
## `owner`: na fusão, as marcas dos dois elementos usam o bônus dela.
static func value(owner: StringName, skill: StringName, path: Path, lit: int, by := owner) -> String:
	var data := skill_of(owner, skill)
	match path:
		Path.RATE:
			if data.rate[1] is String:
				return _more(data.rate[1], gain(owner, skill, path, lit))
			return number(seconds(owner, skill, lit)) + " s"
		Path.AREA:
			if only_target(owner, skill):
				return ONLY_TARGET if lit <= 0 else "%d blocos" % reach(owner, lit)
			if data.size[1] is String:
				return _more(data.size[1], area_mult(owner, skill, lit) - 1.0)
			var blocks := number(data.size[1] * area_mult(owner, skill, lit))
			return blocks + (" bloco" if blocks.replace(",", ".").to_float() < 2.0 else " blocos")
		Path.POWER:
			var unit: String = data.power[2] if data.power.size() > 2 else ""
			var strong := 1.0 if unit != "" else 1.0 + bonus(by, &"dano")
			return number(data.power[1] * strong * (1.0 + gain(owner, skill, path, lit))) + unit
	return "%d%%" % roundi(gain(owner, skill, path, lit) * 100.0)


## "+20%", ou o texto de quando nada mudou.
static func _more(normal: String, part: float) -> String:
	return normal if part < 0.005 else "+%d%%" % roundi(part * 100.0)


## O nome do número que um caminho muda.
static func label(owner: StringName, skill: StringName, path: Path) -> String:
	if path != Path.EFFECT:
		return skill_of(owner, skill)[["rate", "size", "power"][path]][0]
	match skill:
		ATTACK: return "Golpe a mais"
		DASH: return "Dash de graça"
		MARK: return "Reação em dobro" if owner in Elements.FUSIONS else "Marca em dobro"
	return "Sai de novo"


## Nome e texto de uma estrela (`step` de 0 a 2).
static func star(owner: StringName, skill: StringName, path: Path, step: int) -> Dictionary:
	var data := skill_of(owner, skill)
	if step == 2:
		return data.ends[path]
	var steps: Array = data.steps[path]
	var more := path == Path.AREA and more_targets(owner, skill, 1) > 0
	var tail := "." if step == 0 or more else ", em vez de %d%%." % steps[0]
	var fill := func(title: String, text: String) -> Dictionary:
		var amount := "%d%%" % steps[step]
		return {name = title.replace("#", amount), text = text.replace("#", amount) + tail}
	match path:
		Path.RATE:
			match skill:
				ATTACK: return fill.call("Espera # menor", "A espera entre um ataque e outro fica # menor")
				DASH: return fill.call("Recarga # menor", "O dash volta # mais cedo")
				MARK:
					match owner:
						Elements.FOGO: return fill.call("Queima # mais rápido", "O fogo fere # mais rápido")
						Elements.RAIO: return fill.call("Recargas +#", "Enquanto você acerta alguém em choque, a Q, a E e a R recarregam # mais rápido")
						Elements.GELO: return fill.call("Congela # mais tempo", "O gelo segura o inimigo # mais tempo")
						Elements.VAPOR: return fill.call("Espera # menor", "A chama fere # mais rápido e volta # mais cedo no mesmo inimigo")
					return fill.call("Espera # menor", "No mesmo inimigo, a reação volta # mais cedo")
			return fill.call("Recarga # menor", "Gasta %d%% menos mana e volta # mais cedo" % roundi(steps[step] * MANA_SAVED))
		Path.AREA:
			var what: String = MORE_TARGETS.get(StringName("%s/%s" % [owner, skill]), "O tamanho fica # maior, no desenho e no dano")
			if only_target(owner, skill):
				return {name = "Alcança %d blocos" % steps[step], text = "Pega também quem estiver a até %d blocos do alvo." % steps[step]}
			if skill == DASH:
				what = "O rastro fica # maior e dura # mais"
			elif more:
				what = what.replace("%s", ["1 alvo", "2 alvos"][step])
			elif owner == Elements.RAIO and skill == &"r":
				what = "Caem mais raios, e a Tempestade fica # maior"
			return fill.call(data.size[0] + " # maior", what)
		Path.POWER:
			if data.power.size() > 2:
				return fill.call("# mais forte", "O dano a mais que o inimigo toma cresce #")
			return fill.call("+# de dano", "Causa # mais dano")
	var what := "ela sair outra vez, de graça"
	match skill:
		ATTACK: what = "sair um golpe a mais, de graça"
		DASH: what = "o dash não gastar a recarga"
		MARK:
			match owner:
				Elements.FOGO: what = "a queimadura ferir em dobro"
				Elements.GELO: what = "um golpe esfriar em dobro"
				Elements.RAIO: what = "o golpe contar o choque em dobro"
				_: what = "a reação acontecer duas vezes"
	return {name = "%s: %d%%" % [label(owner, skill, path), steps[step]], text = "%d%% de chance de %s." % [steps[step], what]}
