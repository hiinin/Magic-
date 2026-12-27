class_name Elements
extends RefCounted
## Dados da árvore de elementos: os três elementos, as três fusões, o nome e o
## texto de cada estrela e os tempos de recarga. Quem está ligado a quem, e o que
## está aceso, fica em element_sky.gd; os efeitos, em entities/spells/, e quem os
## dispara é o ElementCaster.
##
## A regra: no máximo 2 elementos, e cada estrela é escolhida uma a uma.
##  - Base (com 1 ou 2 elementos): ataque, marca, Q e dash.
##  - Puro (só com 1): +40% de dano, segunda habilidade (E), ataque melhorado e
##    a Suprema (R). Acima dele vem a Ascensão, que muda esses golpes.
##  - Fusão (com 2): reação entre as marcas, ataque próprio com os dois cajados,
##    a Q de cada elemento transformada pelo outro (em Q e E), dash e R próprios.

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
	VAPOR: {core = Color("ffe9b8"), main = Color("5f9dff"), dark = Color("ff6a1e")},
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

## As 12 estrelas de cada elemento, do centro do céu para fora. As 4 primeiras são
## a base; as outras (`pure`) só funcionam com um elemento, e as 4 últimas são a
## Ascensão. `id` é o nome da estrela no código: Combat.on(&"fogo/cruz"). `from` =
## a quem está presa (as da base e do puro são iguais nos três: ver ElementSky).
const NODES := {
	FOGO: [
		{id = &"ataque", name = "Bola de Fogo", key = "Ataque", text = "O ataque vira uma bola de fogo que explode em área."},
		{id = &"marca", name = "Queimadura", key = "Marca", text = "Acumula até 5 vezes. Cada acúmulo queima 1 de dano a cada meio segundo."},
		{id = &"q", name = "Nova de Brasas", key = "Q", text = "Um anel de fogo se abre em volta do mago e deixa o chão queimado."},
		{id = &"dash", name = "Rastro em Chamas", key = "Dash", text = "O dash deixa o chão pegando fogo atrás de você."},
		{id = &"pureza", name = "Coração em Brasa", key = "Pureza", pure = true, text = "+40% de dano e a queimadura acumula até 10 vezes."},
		{id = &"e", name = "Muralha de Fogo", key = "E", pure = true, text = "Ergue uma parede de chamas onde você mirar. Quem estiver nela queima sem parar."},
		{id = &"mais", name = "Bola Infernal", key = "Ataque+", pure = true, text = "Explosão bem maior e o chão continua queimando."},
		{id = &"r", name = "Meteoro", key = "Suprema R", pure = true, text = "Marca o chão e derruba um meteoro: o maior golpe único do jogo."},
		{id = &"cruz", name = "Muralha em Cruz", key = "Muralha", pure = true, from = [&"e"], text = "A Muralha de Fogo ganha uma segunda parede e vira uma cruz."},
		{id = &"contagio", name = "Contágio", key = "Marca", pure = true, from = [&"mais"], text = "A cada segundo, quem queima passa o fogo para o vizinho mais perto."},
		{id = &"chuva", name = "Chuva de Meteoros", key = "Meteoro", pure = true, from = [&"r"], text = "Depois do Meteoro caem mais cinco, menores, em volta dele."},
		{id = &"supernova", name = "Supernova", key = "Ápice", pure = true, from = [&"cruz", &"contagio", &"chuva"], text = "Quem chega ao máximo de queimadura explode e acerta todos em volta. Volta a cada 3 s."},
	],
	RAIO: [
		{id = &"ataque", name = "Faísca Saltadora", key = "Ataque", text = "Um raio instantâneo que pula para mais 2 alvos."},
		{id = &"marca", name = "Choque", key = "Marca", text = "O alvo em choque toma +20% de dano."},
		{id = &"q", name = "Descarga", key = "Q", text = "Um raio cai do teto onde você mirar e se espalha."},
		{id = &"dash", name = "Salto Relâmpago", key = "Dash", text = "O dash deixa um fio elétrico que acerta quem estiver no caminho."},
		{id = &"pureza", name = "Condutor", key = "Pureza", pure = true, text = "+40% de dano, ataca e anda mais rápido e o dash volta em 1 s."},
		{id = &"e", name = "Esfera Voltaica", key = "E", pure = true, text = "Uma esfera lenta que dispara raios em tudo por onde passa."},
		{id = &"mais", name = "Corrente sem Fim", key = "Ataque+", pure = true, text = "O raio pula para mais 5 alvos em vez de 2."},
		{id = &"r", name = "Tempestade do Juízo", key = "Suprema R", pure = true, text = "Escurece tudo e faz chover raios em volta do mago por 3 segundos."},
		{id = &"gemeas", name = "Esferas Gêmeas", key = "Esfera", pure = true, from = [&"e"], text = "A Esfera Voltaica sai em dupla, uma para cada lado da mira."},
		{id = &"ceu", name = "Dedo do Céu", key = "Ataque", pure = true, from = [&"mais"], text = "A cada 4 ataques, um raio cai do céu em cima do alvo."},
		{id = &"olho", name = "Olho da Tempestade", key = "Tempestade", pure = true, from = [&"r"], text = "A Tempestade do Juízo anda junto com você e dura 1,5 s a mais."},
		{id = &"furia", name = "Fúria Elétrica", key = "Ápice", pure = true, from = [&"gemeas", &"ceu", &"olho"], text = "Cada golpe em quem está em choque adianta as suas recargas em 0,15 s."},
	],
	GELO: [
		{id = &"ataque", name = "Lança de Gelo", key = "Ataque", text = "Um estilhaço rápido que atravessa 2 alvos."},
		{id = &"marca", name = "Congelamento", key = "Marca", text = "3 marcas de frio congelam o alvo. Congelado toma +50% de dano."},
		{id = &"q", name = "Estacas Glaciais", key = "Q", text = "Estacas de gelo brotam do chão em linha na direção da mira."},
		{id = &"dash", name = "Passo Glacial", key = "Dash", text = "O dash deixa gelo no chão que esfria quem estiver em cima."},
		{id = &"pureza", name = "Inverno Eterno", key = "Pureza", pure = true, text = "+40% de dano, estilhaços giram em volta do mago e o congelamento dura mais."},
		{id = &"e", name = "Nevasca", key = "E", pure = true, text = "Uma nevasca fica onde você mirar, ferindo e congelando."},
		{id = &"mais", name = "Lança Tripla", key = "Ataque+", pure = true, text = "Três lanças em leque a cada ataque."},
		{id = &"r", name = "Zero Absoluto", key = "Suprema R", pure = true, text = "Congela tudo ao redor e depois estilhaça de uma vez."},
		{id = &"olho", name = "Olho da Nevasca", key = "Nevasca", pure = true, from = [&"e"], text = "Quando a Nevasca acaba, ela se fecha: fere e congela todos que estiverem dentro."},
		{id = &"lasca", name = "Lança Estilhaçante", key = "Ataque", pure = true, from = [&"mais"], text = "Cada lança que acerta solta lascas que ferem e esfriam em volta."},
		{id = &"coroa", name = "Coroa de Estilhaços", key = "Estilhaços", pure = true, from = [&"r"], text = "Seis estilhaços giram em volta do mago, em dois anéis, em vez de três."},
		{id = &"era", name = "Era Glacial", key = "Ápice", pure = true, from = [&"olho", &"lasca", &"coroa"], text = "Duas marcas de frio já congelam, e o congelado toma o dobro do dano."},
	],
}

## Fusões: os dois elementos, a reação automática (o núcleo, que abre o resto), o
## ataque novo, a Q de cada elemento já transformada (`skills`), o dash, a
## habilidade R e as duas estrelas da ponta (`more`).
const FUSIONS := {
	PLASMA: {elements = [RAIO, FOGO],
		reaction = {name = "Sobrecarga", text = "Raio em quem queima (ou fogo em quem está em choque) explode em área."},
		attack = {name = "Esfera de Plasma", text = "Os dois cajados lançam uma esfera que explode e solta arcos em quem está perto."},
		skills = {
			RAIO: {name = "Relâmpago em Brasa", text = "O raio cai, incendeia quem estiver em volta e deixa uma poça de plasma."},
			FOGO: {name = "Coroa de Plasma", text = "Um anel de chamas se abre e, na borda, descarrega em raios sobre todos."}},
		dash = {name = "Rastro de Plasma", text = "O dash deixa chamas de plasma ligadas por um fio elétrico."},
		skill = {name = "Feixe de Plasma", text = "Os dois cajados juntam um feixe grosso que segue a mira por 2 segundos."},
		more = [
			{id = &"solar", name = "Feixe Solar", key = "Feixe", text = "O Feixe de Plasma fica 40% mais largo e dura 1 segundo a mais."},
			{id = &"cadeia", name = "Reação em Cadeia", key = "Reação", text = "A Sobrecarga cresce e salta em raios para mais 4 alvos."}]},
	VAPOR: {elements = [FOGO, GELO],
		reaction = {name = "Queima Gelada", text = "Fogo em quem está frio (ou gelo em quem queima) acende o Fogo Verdadeiro: o alvo fica congelado E pegando fogo, e queima 3 vezes mais forte."},
		attack = {name = "Chama Verdadeira", text = "Um jato contínuo em cone. Sai fogo do cajado e chega gelo na ponta: queima e esfria sem parar."},
		skills = {
			FOGO: {name = "Nova Verdadeira", text = "Um anel de chamas de duas cores congela e queima todos em volta e deixa o chão aceso."},
			GELO: {name = "Estacas em Chamas", text = "Estacas de gelo brotam em linha já pegando fogo, queimam quem está perto e estouram."}},
		dash = {name = "Rastro Verdadeiro", text = "O dash deixa chamas frias: quem pisar queima e esfria."},
		skill = {name = "Pira Verdadeira", text = "Uma coluna de fogo sobe na mira, cercada de outras menores. Congela tudo dentro, queima e estilhaça no fim."},
		more = [
			{id = &"eterno", name = "Gelo que Não Derrete", key = "Reação", text = "O Fogo Verdadeiro prende o alvo no gelo por mais 1,5 segundo."},
			{id = &"contagio", name = "Contágio Verdadeiro", key = "Reação", text = "Quem está em Fogo Verdadeiro passa a chama para até 2 vizinhos."}]},
	TORMENTA: {elements = [GELO, RAIO],
		reaction = {name = "Supercondução", text = "Raio em quem está frio (ou gelo em quem está em choque) solta arcos para os vizinhos."},
		attack = {name = "Disco Glacial", text = "Um disco que atravessa todos, vai longe e volta, acertando de novo na volta."},
		skills = {
			GELO: {name = "Jaula Elétrica", text = "Cinco cristais cercam a mira e prendem o que está dentro numa jaula de raios."},
			RAIO: {name = "Trovão Congelante", text = "O trovão cai e o chão em volta congela em coroas de cristal."}},
		dash = {name = "Rastro da Tormenta", text = "O dash deixa gelo eletrificado: cristais ligados por um fio."},
		skill = {name = "Vórtice Glacial", text = "Um ciclone de gelo e raios que avança na direção da mira."},
		more = [
			{id = &"gemeos", name = "Vórtices Gêmeos", key = "Vórtice", text = "O Vórtice Glacial sai em dupla e varre os dois lados da mira."},
			{id = &"discos", name = "Discos Gêmeos", key = "Ataque", text = "Cada ataque lança dois discos em V, com 70% do dano cada."}]},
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
