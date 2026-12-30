class_name Elements
extends RefCounted
## Dados da árvore de elementos: os três elementos, as três fusões, o nome e o
## texto de cada estrela e os tempos de recarga. Quem está ligado a quem, e o que
## está aceso, fica em element_sky.gd; os efeitos, em entities/spells/, e quem os
## dispara é o ElementCaster.
##
## A regra: no máximo 2 elementos, e cada estrela é escolhida uma a uma. A primeira de
## cada constelação troca sempre o ataque e o dash juntos.
##  - Base (com 1 ou 2 elementos): ataque e dash, marca, Q e uma melhoria do dash.
##  - Puro (só com 1): +40% de dano, segunda habilidade (E), ataque melhorado e
##    a Suprema (R). Acima dele vem a Ascensão: duas melhorias para cada golpe, das
##    quais se escolhe uma, e o ápice.
##  - Fusão (com 2): ataque e dash próprios com os dois cajados, reação entre as
##    marcas, a Q de cada elemento transformada pelo outro (em Q e E) e R própria.
##    Na ponta, a mesma escolha de uma entre duas, e o ápice.

const RAIO := &"raio"
const FOGO := &"fogo"
const GELO := &"gelo"
const ORDER: Array[StringName] = [RAIO, FOGO, GELO]

const PLASMA := &"plasma"   # raio + fogo
## Fogo + gelo. No jogo se chama Fogo Verdadeiro; o id ficou o antigo porque os
## desenhos, os sons e os testes usam ele.
const VAPOR := &"vapor"
const TORMENTA := &"tormenta" # gelo + raio

const PURE_DAMAGE := 1.4

## core = miolo claro, main = cor do elemento, dark = borda.
const COLORS := {
	RAIO: {core = Color("fffbd0"), main = Color("ffd83a"), dark = Color("8a5cf0")},
	FOGO: {core = Color("ffe9a0"), main = Color("ff6a22"), dark = Color("a5140c")},
	GELO: {core = Color("f0fdff"), main = Color("6fd0ff"), dark = Color("1f49b8")},
	PLASMA: {core = Color("fff0e0"), main = Color("ff7a3c"), dark = Color("a81e8c")},
	VAPOR: {core = Color("fcd5ff"), main = Color("a857fa"), dark = Color("3a2ec4")},
	TORMENTA: {core = Color("eafffb"), main = Color("4ae0c8"), dark = Color("145a86")},
	&"mana": {core = Color("e0f6ff"), main = Color("9ee6ff"), dark = Color("2138a8")},
}

## Cores do mago em cada elemento.
const ROBES := {
	RAIO: {hat = Color("4a2c7c"), band = Color("ffe14a"), tunic = Color("ffd23a"),
			robe = Color("472a82"), trim = Color("fff27a"), eye = Color("fff29a"), wood = Color("4a3a62")},
	FOGO: {hat = Color("6e1a12"), band = Color("ff9a2a"), tunic = Color("e2521f"),
			robe = Color("7c1815"), trim = Color("ffb02e"), eye = Color("ffd07a"), wood = Color("4a2a20")},
	GELO: {hat = Color("274782"), band = Color("c4f2ff"), tunic = Color("96d2f0"),
			robe = Color("1d3a86"), trim = Color("e8fbff"), eye = Color("dcfbff"), wood = Color("8fa9c4")},
}

const NAMES := {
	RAIO: "Raio", FOGO: "Fogo", GELO: "Gelo",
	PLASMA: "Plasma", VAPOR: "Fogo Verdadeiro", TORMENTA: "Tormenta Glacial",
}

const TITLES := {
	RAIO: "Tempestuoso", FOGO: "Piromante", GELO: "Criomante",
	PLASMA: "Mago de Plasma", VAPOR: "Mago do Fogo Verdadeiro", TORMENTA: "Mago da Tormenta",
}

## O dash de cada elemento e de cada fusão: vem junto com o ataque, na primeira estrela.
const DASHES := {
	RAIO: "Salto Relâmpago", FOGO: "Rastro em Chamas", GELO: "Passo Glacial",
	PLASMA: "Rastro de Plasma", VAPOR: "Rastro Verdadeiro", TORMENTA: "Rastro da Tormenta",
}

## As 17 estrelas de cada elemento, do centro do céu para fora. As 4 primeiras são
## a base; as outras só funcionam com um elemento, e da nona em diante é a Ascensão.
## `id` é o nome da estrela no código: Combat.on(&"fogo/cruz"). `from` = a quem está
## presa (as da base e do puro são iguais nos três: ver ElementSky). `rival` = as duas
## são uma estrela dupla: cada golpe tem duas melhorias, e só uma delas fica acesa.
const NODES := {
	FOGO: [
		{id = &"ataque", name = "Bola de Fogo", key = "Ataque e dash", text = "O ataque vira uma bola de fogo que explode em área, e o dash deixa o chão em chamas."},
		{id = &"marca", name = "Queimadura", key = "Marca", text = "Acumula até 5 vezes. Cada acúmulo queima 1 de dano a cada meio segundo."},
		{id = &"q", name = "Nova de Brasas", key = "Q", text = "Um anel de fogo se abre em volta do mago e pega todo mundo."},
		{id = &"dash", name = "Chegada Explosiva", key = "Dash", text = "O lugar onde o seu dash termina explode."},
		{id = &"pureza", name = "Coração em Brasa", key = "Pureza", text = "+40% de dano e a queimadura acumula até 10 vezes."},
		{id = &"e", name = "Muralha de Fogo", key = "E", text = "Ergue uma parede de chamas onde você mirar. Quem estiver nela queima sem parar."},
		{id = &"mais", name = "Bola Infernal", key = "Ataque", text = "Explosão bem maior e o chão continua queimando."},
		{id = &"r", name = "Meteoro", key = "Suprema R", text = "Marca o chão e derruba um meteoro: o maior golpe único do jogo."},
		{id = &"dupla", name = "Nova Dupla", key = "Nova", from = [&"q"], rival = &"brasas", text = "Um segundo anel, bem maior, se abre logo depois do primeiro."},
		{id = &"brasas", name = "Terra em Brasa", key = "Nova", from = [&"q"], rival = &"dupla", text = "O chão da Nova fica pegando fogo por 3 segundos."},
		{id = &"cruz", name = "Muralha em Cruz", key = "Muralha", from = [&"e"], rival = &"marcha", text = "A Muralha de Fogo ganha uma segunda parede e vira uma cruz."},
		{id = &"marcha", name = "Muralha em Marcha", key = "Muralha", from = [&"e"], rival = &"cruz", text = "A Muralha avança: mais duas paredes sobem à frente, uma depois da outra."},
		{id = &"contagio", name = "Contágio", key = "Marca", from = [&"mais"], rival = &"quica", text = "A cada segundo, quem queima passa o fogo para o vizinho mais perto."},
		{id = &"quica", name = "Bola que Quica", key = "Ataque", from = [&"mais"], rival = &"contagio", text = "Depois de explodir, a bola quica para a frente e explode de novo, com 60% do dano."},
		{id = &"chuva", name = "Chuva de Meteoros", key = "Meteoro", from = [&"r"], rival = &"lava", text = "Depois do Meteoro caem mais cinco, menores, em volta dele."},
		{id = &"lava", name = "Lago de Lava", key = "Meteoro", from = [&"r"], rival = &"chuva", text = "A cratera do Meteoro vira um lago de lava por 6 segundos."},
		{id = &"supernova", name = "Supernova", key = "Ápice", from = [&"cruz", &"marcha", &"contagio", &"quica", &"chuva", &"lava"], text = "Quem chega ao máximo de queimadura explode e acerta todos em volta. Volta a cada 3 s."},
	],
	RAIO: [
		{id = &"ataque", name = "Faísca Saltadora", key = "Ataque e dash", text = "O ataque vira um raio instantâneo que pula para mais 2 alvos, e o dash deixa um fio elétrico."},
		{id = &"marca", name = "Choque", key = "Marca", text = "O alvo em choque toma +20% de dano."},
		{id = &"q", name = "Descarga", key = "Q", text = "Um raio cai do teto onde você mirar e se espalha."},
		{id = &"dash", name = "Chegada do Trovão", key = "Dash", text = "Um raio cai do céu onde o seu dash termina."},
		{id = &"pureza", name = "Condutor", key = "Pureza", text = "+40% de dano, ataca e anda mais rápido e o dash volta em 1 s."},
		{id = &"e", name = "Esfera Voltaica", key = "E", text = "Uma esfera lenta que dispara raios em tudo por onde passa."},
		{id = &"mais", name = "Corrente sem Fim", key = "Ataque", text = "O raio pula para mais 5 alvos em vez de 2."},
		{id = &"r", name = "Tempestade do Juízo", key = "Suprema R", text = "Escurece tudo e faz chover raios em volta do mago por 3 segundos."},
		{id = &"trovoada", name = "Trovoada", key = "Descarga", from = [&"q"], rival = &"campo", text = "Depois da Descarga caem mais dois raios, nos alvos mais perto dela."},
		{id = &"campo", name = "Campo Elétrico", key = "Descarga", from = [&"q"], rival = &"trovoada", text = "O chão onde a Descarga cai fica eletrificado por 3 segundos."},
		{id = &"gemeas", name = "Esferas Gêmeas", key = "Esfera", from = [&"e"], rival = &"guardia", text = "A Esfera Voltaica sai em dupla, uma para cada lado da mira."},
		{id = &"guardia", name = "Esfera Guardiã", key = "Esfera", from = [&"e"], rival = &"gemeas", text = "Em vez de ir embora, a Esfera gira em volta de você por 6 segundos."},
		{id = &"ceu", name = "Dedo do Céu", key = "Ataque", from = [&"mais"], rival = &"tridente", text = "A cada 4 ataques, um raio cai do céu em cima do alvo."},
		{id = &"tridente", name = "Tridente Elétrico", key = "Ataque", from = [&"mais"], rival = &"ceu", text = "Mais dois raios saem para os lados a cada ataque, com metade do dano."},
		{id = &"olho", name = "Olho da Tempestade", key = "Tempestade", from = [&"r"], rival = &"juizo", text = "A Tempestade do Juízo anda junto com você e dura 1,5 s a mais."},
		{id = &"juizo", name = "Juízo Final", key = "Tempestade", from = [&"r"], rival = &"olho", text = "A Tempestade termina com um raio gigante no meio dela."},
		{id = &"furia", name = "Fúria Elétrica", key = "Ápice", from = [&"gemeas", &"guardia", &"ceu", &"tridente", &"olho", &"juizo"], text = "Cada golpe em quem está em choque adianta as suas recargas em 0,15 s."},
	],
	GELO: [
		{id = &"ataque", name = "Lança de Gelo", key = "Ataque e dash", text = "O ataque vira um estilhaço rápido que atravessa 2 alvos, e o dash deixa gelo no chão."},
		{id = &"marca", name = "Congelamento", key = "Marca", text = "3 marcas de frio congelam o alvo. Congelado toma +50% de dano."},
		{id = &"q", name = "Estacas Glaciais", key = "Q", text = "Estacas de gelo brotam do chão em linha na direção da mira."},
		{id = &"dash", name = "Freada de Gelo", key = "Dash", text = "Onde o seu dash termina, estacas de gelo saltam para todos os lados e congelam quem estiver perto."},
		{id = &"pureza", name = "Inverno Eterno", key = "Pureza", text = "+40% de dano, estilhaços giram em volta do mago e o congelamento dura mais."},
		{id = &"e", name = "Nevasca", key = "E", text = "Uma nevasca fica onde você mirar, ferindo e congelando."},
		{id = &"mais", name = "Lança Tripla", key = "Ataque", text = "Três lanças em leque a cada ataque."},
		{id = &"r", name = "Zero Absoluto", key = "Suprema R", text = "Congela tudo ao redor e depois estilhaça de uma vez."},
		{id = &"leque", name = "Estacas em Leque", key = "Estacas", from = [&"q"], rival = &"jardim", text = "Mais duas fileiras de Estacas, uma para cada lado, com 60% do dano."},
		{id = &"jardim", name = "Jardim de Gelo", key = "Estacas", from = [&"q"], rival = &"leque", text = "As Estacas ficam de pé por 2,5 s, esfriam quem encosta e estouram no fim."},
		{id = &"olho", name = "Olho da Nevasca", key = "Nevasca", from = [&"e"], rival = &"granizo", text = "Quando a Nevasca acaba, ela se fecha: fere e congela todos que estiverem dentro."},
		{id = &"granizo", name = "Granizo", key = "Nevasca", from = [&"e"], rival = &"olho", text = "Pedras de gelo caem sem parar dentro da Nevasca."},
		{id = &"lasca", name = "Lança Estilhaçante", key = "Ataque", from = [&"mais"], rival = &"semfim", text = "Cada lança que acerta solta lascas que ferem e esfriam em volta."},
		{id = &"semfim", name = "Lança sem Fim", key = "Ataque", from = [&"mais"], rival = &"lasca", text = "As lanças atravessam todo mundo e vão 50% mais longe."},
		{id = &"coroa", name = "Coroa de Estilhaços", key = "Estilhaços", from = [&"r"], rival = &"segundo", text = "Seis estilhaços giram em volta do mago, em dois anéis, em vez de três."},
		{id = &"segundo", name = "Segundo Inverno", key = "Zero Absoluto", from = [&"r"], rival = &"coroa", text = "Depois de estilhaçar, o gelo cresce de novo e quebra mais uma vez, com metade do dano."},
		{id = &"era", name = "Era Glacial", key = "Ápice", from = [&"olho", &"granizo", &"lasca", &"semfim", &"coroa", &"segundo"], text = "Duas marcas de frio já congelam, e o congelado toma o dobro do dano."},
	],
}

## Fusões: os dois elementos, o ataque novo com o dash (a primeira estrela), a reação
## automática, a Q de cada elemento já transformada (`skills`), a habilidade R e as
## cinco da ponta (`more`): duas estrelas duplas e o ápice.
const FUSIONS := {
	PLASMA: {elements = [RAIO, FOGO],
		attack = {name = "Esfera de Plasma", text = "Os dois cajados lançam uma esfera que explode e solta arcos. O dash deixa chamas ligadas por um fio elétrico."},
		reaction = {name = "Sobrecarga", text = "Raio em quem queima (ou fogo em quem está em choque) explode em área."},
		skills = {
			RAIO: {name = "Relâmpago em Brasa", text = "O raio cai, incendeia quem estiver em volta e deixa uma poça de plasma."},
			FOGO: {name = "Coroa de Plasma", text = "Um anel de chamas se abre e, na borda, descarrega em raios sobre todos."}},
		skill = {name = "Feixe de Plasma", text = "Os dois cajados juntam um feixe grosso que segue a mira por 2 segundos."},
		more = [
			{id = &"cadeia", name = "Reação em Cadeia", key = "Reação", from = [&"reacao"], rival = &"poca", text = "A Sobrecarga cresce e salta em raios para mais 4 alvos."},
			{id = &"poca", name = "Poça Instável", key = "Reação", from = [&"reacao"], rival = &"cadeia", text = "Cada Sobrecarga deixa uma poça de plasma no chão por 2 segundos."},
			{id = &"solar", name = "Feixe Solar", key = "Feixe", from = [&"r"], rival = &"tesoura", text = "O Feixe de Plasma fica 40% mais largo e dura 1 segundo a mais."},
			{id = &"tesoura", name = "Tesoura de Plasma", key = "Feixe", from = [&"r"], rival = &"solar", text = "Saem dois Feixes, abertos em V, com 65% do dano cada."},
			{id = &"reator", name = "Reator Aberto", key = "Ápice", from = [&"cadeia", &"poca", &"solar", &"tesoura"], text = "Toda habilidade que você usa também explode em plasma em volta de você."}]},
	VAPOR: {elements = [FOGO, GELO],
		attack = {name = "Chama Verdadeira", text = "Um jato contínuo de chamas roxas, que queima e congela ao mesmo tempo. O dash deixa chamas roxas no chão."},
		reaction = {name = "Queima Gelada", text = "Fogo em quem está frio (ou gelo em quem queima) deixa o alvo congelado E pegando fogo, queimando 3 vezes mais."},
		skills = {
			FOGO: {name = "Nova Verdadeira", text = "Um anel de chamas roxas congela e queima todos em volta e deixa o chão aceso."},
			GELO: {name = "Estacas em Chamas", text = "Estacas de gelo brotam em linha já em chamas roxas, queimam quem está perto e estouram."}},
		skill = {name = "Pira Verdadeira", text = "Uma coluna de fogo roxo sobe na mira, cercada de outras menores. Congela, queima e estilhaça no fim."},
		more = [
			{id = &"eterno", name = "Gelo que Não Derrete", key = "Reação", from = [&"reacao"], rival = &"contagio", text = "O Fogo Verdadeiro prende o alvo no gelo por mais 1,5 segundo."},
			{id = &"contagio", name = "Contágio Verdadeiro", key = "Reação", from = [&"reacao"], rival = &"eterno", text = "Quem está em Fogo Verdadeiro passa a chama para até 2 vizinhos."},
			{id = &"tres", name = "Três Piras", key = "Pira", from = [&"r"], rival = &"perpetua", text = "Mais duas Piras menores sobem, uma de cada lado da primeira."},
			{id = &"perpetua", name = "Pira Perpétua", key = "Pira", from = [&"r"], rival = &"tres", text = "A Pira queima por quase o dobro do tempo e deixa o chão aceso no fim."},
			{id = &"estouro", name = "Gelo Explosivo", key = "Ápice", from = [&"eterno", &"contagio", &"tres", &"perpetua"], text = "Quando o Fogo Verdadeiro acaba, o gelo explode em chamas e fere todos em volta."}]},
	TORMENTA: {elements = [GELO, RAIO],
		attack = {name = "Disco Glacial", text = "Um disco que atravessa todos, vai longe e volta acertando de novo. O dash deixa cristais ligados por um fio."},
		reaction = {name = "Supercondução", text = "Raio em quem está frio (ou gelo em quem está em choque) solta arcos para os vizinhos."},
		skills = {
			GELO: {name = "Jaula Elétrica", text = "Cinco cristais cercam a mira e prendem o que está dentro numa jaula de raios."},
			RAIO: {name = "Trovão Congelante", text = "O trovão cai e o chão em volta congela em coroas de cristal."}},
		skill = {name = "Vórtice Glacial", text = "Um ciclone de gelo e raios que avança na direção da mira."},
		more = [
			{id = &"discos", name = "Discos Gêmeos", key = "Ataque", from = [&"ataque"], rival = &"serra", text = "Cada ataque lança dois discos em V, com 70% do dano cada."},
			{id = &"serra", name = "Disco Serra", key = "Ataque", from = [&"ataque"], rival = &"discos", text = "Na ponta, o disco para e fica girando, cortando quem estiver ali."},
			{id = &"gemeos", name = "Vórtices Gêmeos", key = "Vórtice", from = [&"r"], rival = &"furacao", text = "O Vórtice Glacial sai em dupla e varre os dois lados da mira."},
			{id = &"furacao", name = "Olho do Furacão", key = "Vórtice", from = [&"r"], rival = &"gemeos", text = "O Vórtice fica parado onde você mirar, 40% maior e por 1,5 s a mais."},
			{id = &"partido", name = "Céu Partido", key = "Ápice", from = [&"discos", &"serra", &"gemeos", &"furacao"], text = "Cada Supercondução também derruba um raio congelante em cima do alvo."}]},
}

## Recarga (segundos) das habilidades: Q e E de cada elemento, R da suprema.
## Nas fusões, <fusão>_<elemento> é a Q daquele elemento transformada e o nome
## da fusão é a R.
const COOLDOWNS := {
	&"fogo_q": 6.0, &"fogo_e": 9.0, &"fogo_r": 20.0,
	&"raio_q": 5.0, &"raio_e": 9.0, &"raio_r": 20.0,
	&"gelo_q": 6.0, &"gelo_e": 10.0, &"gelo_r": 22.0,
	&"plasma_raio": 6.0, &"plasma_fogo": 7.0, &"plasma": 12.0,
	&"vapor_fogo": 7.0, &"vapor_gelo": 6.0, &"vapor": 12.0,
	&"tormenta_gelo": 8.0, &"tormenta_raio": 6.0, &"tormenta": 14.0,
}


static func color(id: StringName, kind := "main") -> Color:
	return COLORS[id][kind]


## Elemento ou fusão que dá a cor de uma habilidade ("fogo_q" -> fogo,
## "plasma_raio" -> plasma, "vapor" -> vapor).
static func of_skill(id: StringName) -> StringName:
	return StringName(String(id).get_slice("_", 0))


## Fusão formada por dois elementos (em qualquer ordem), ou &"".
static func fusion_of(a: StringName, b: StringName) -> StringName:
	for id: StringName in FUSIONS:
		var list: Array = FUSIONS[id].elements
		if a != b and a in list and b in list:
			return id
	return &""
