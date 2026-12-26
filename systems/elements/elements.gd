class_name Elements
extends RefCounted
## Dados da árvore de elementos: os três elementos, as três fusões, o texto
## de cada nó e os tempos de recarga. Os efeitos ficam em entities/spells/ e
## quem os dispara é o ElementCaster.
##
## A regra: no máximo 2 elementos.
##  - 1 elemento (PURO): +40% de dano, bônus próprio, segunda habilidade (E),
##    ataque melhorado e a Suprema (R).
##  - 2 elementos (FUSÃO): os golpes viram outros. Ataque próprio com os dois
##    cajados, a Q de cada elemento transformada pelo outro (em Q e E), reação
##    entre as marcas e a habilidade de fusão (R).

const RAIO := &"raio"
const FOGO := &"fogo"
const GELO := &"gelo"
const ORDER: Array[StringName] = [RAIO, FOGO, GELO]

const PLASMA := &"plasma"   # raio + fogo
const VAPOR := &"vapor"     # fogo + gelo
const TORMENTA := &"tormenta" # gelo + raio

const PURE_DAMAGE := 1.4

## core = miolo claro, main = cor do elemento, dark = borda.
const COLORS := {
	RAIO: {core = Color("fffbd0"), main = Color("ffd83a"), dark = Color("8a5cf0")},
	FOGO: {core = Color("ffe9a0"), main = Color("ff6a22"), dark = Color("a5140c")},
	GELO: {core = Color("f0fdff"), main = Color("6fd0ff"), dark = Color("1f49b8")},
	PLASMA: {core = Color("fff0e0"), main = Color("ff7a3c"), dark = Color("a81e8c")},
	VAPOR: {core = Color("fff4fb"), main = Color("e470b8"), dark = Color("6c2a78")},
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
	PLASMA: "Plasma", VAPOR: "Vapor", TORMENTA: "Tormenta Glacial",
}

const TITLES := {
	RAIO: "Tempestuoso", FOGO: "Piromante", GELO: "Criomante",
	PLASMA: "Mago de Plasma", VAPOR: "Mago do Vapor", TORMENTA: "Mago da Tormenta",
}

## Os 8 nós de cada coluna, de baixo para cima. `pure` = só funciona com um
## elemento. Índices: 0 ataque, 1 marca, 2 habilidade Q, 3 dash, 4 pureza,
## 5 habilidade E, 6 ataque melhorado, 7 suprema.
const NODES := {
	FOGO: [
		{name = "Bola de Fogo", key = "Ataque", text = "O ataque vira uma bola de fogo que explode em área e põe fogo."},
		{name = "Queimadura", key = "Marca", text = "Acumula até 5 vezes. Cada acúmulo queima 1 de dano a cada meio segundo."},
		{name = "Nova de Brasas", key = "Q", text = "Um anel de fogo se abre em volta do mago e deixa o chão queimado."},
		{name = "Rastro em Chamas", key = "Dash", text = "O dash deixa o chão pegando fogo atrás de você."},
		{name = "Coração em Brasa", key = "Pureza", pure = true, text = "+40% de dano e a queimadura acumula até 10 vezes."},
		{name = "Muralha de Fogo", key = "E", pure = true, text = "Ergue uma parede de chamas onde você mirar. Quem estiver nela queima sem parar."},
		{name = "Bola Infernal", key = "Ataque+", pure = true, text = "Explosão bem maior e o chão continua queimando."},
		{name = "Meteoro", key = "Suprema R", pure = true, text = "Marca o chão e derruba um meteoro: o maior golpe único do jogo."},
	],
	RAIO: [
		{name = "Faísca Saltadora", key = "Ataque", text = "Um raio instantâneo que pula para mais 2 alvos."},
		{name = "Choque", key = "Marca", text = "O alvo em choque toma +20% de dano."},
		{name = "Descarga", key = "Q", text = "Um raio cai do teto onde você mirar e se espalha."},
		{name = "Salto Relâmpago", key = "Dash", text = "O dash deixa um fio elétrico que acerta quem estiver no caminho."},
		{name = "Condutor", key = "Pureza", pure = true, text = "+40% de dano, ataca e anda mais rápido e o dash volta em 1 s."},
		{name = "Esfera Voltaica", key = "E", pure = true, text = "Uma esfera lenta que dispara raios em tudo por onde passa."},
		{name = "Corrente sem Fim", key = "Ataque+", pure = true, text = "O raio pula para mais 5 alvos em vez de 2."},
		{name = "Tempestade do Juízo", key = "Suprema R", pure = true, text = "Escurece tudo e faz chover raios em volta do mago por 3 segundos."},
	],
	GELO: [
		{name = "Lança de Gelo", key = "Ataque", text = "Um estilhaço rápido que atravessa 2 alvos."},
		{name = "Congelamento", key = "Marca", text = "3 marcas de frio congelam o alvo. Congelado toma +50% de dano."},
		{name = "Estacas Glaciais", key = "Q", text = "Estacas de gelo brotam do chão em linha na direção da mira."},
		{name = "Passo Glacial", key = "Dash", text = "O dash deixa gelo no chão que esfria quem estiver em cima."},
		{name = "Inverno Eterno", key = "Pureza", pure = true, text = "+40% de dano, estilhaços giram em volta do mago e o congelamento dura mais."},
		{name = "Nevasca", key = "E", pure = true, text = "Uma nevasca fica onde você mirar, ferindo e congelando."},
		{name = "Lança Tripla", key = "Ataque+", pure = true, text = "Três lanças em leque a cada ataque."},
		{name = "Zero Absoluto", key = "Suprema R", pure = true, text = "Congela tudo ao redor e depois estilhaça de uma vez."},
	],
}

## Fusões: os dois elementos, o ataque novo, a Q de cada elemento já
## transformada (`skills`), a reação automática e a habilidade R.
const FUSIONS := {
	PLASMA: {elements = [RAIO, FOGO],
		attack = {name = "Esfera de Plasma", text = "Os dois cajados lançam uma esfera que explode e solta arcos em quem está perto."},
		skills = {
			RAIO: {name = "Relâmpago em Brasa", text = "O raio cai, incendeia quem estiver em volta e deixa uma poça de plasma."},
			FOGO: {name = "Coroa de Plasma", text = "Um anel de chamas se abre e, na borda, descarrega em raios sobre todos."}},
		reaction = {name = "Sobrecarga", text = "Raio em quem queima (ou fogo em quem está em choque) explode em área."},
		skill = {name = "Feixe de Plasma", text = "Os dois cajados juntam um feixe grosso que segue a mira por 2 segundos."}},
	VAPOR: {elements = [FOGO, GELO],
		attack = {name = "Sopro Escaldante", text = "Um jato contínuo em cone: curto, mas pega todo mundo na frente sem parar."},
		skills = {
			FOGO: {name = "Nova Escaldante", text = "O vapor estoura em volta do mago e a névoa que fica fere e esfria."},
			GELO: {name = "Estacas Ferventes", text = "Estacas brotam em linha e, meio segundo depois, viram colunas de vapor."}},
		reaction = {name = "Choque Térmico", text = "Fogo em quem está frio (ou gelo em quem queima) estoura uma nuvem de vapor."},
		skill = {name = "Gêiseres Escaldantes", text = "Sete gêiseres estouram em volta da mira e deixam nuvens de vapor."}},
	TORMENTA: {elements = [GELO, RAIO],
		attack = {name = "Disco Glacial", text = "Um disco que atravessa todos, vai longe e volta, acertando de novo na volta."},
		skills = {
			GELO: {name = "Jaula Elétrica", text = "Cinco cristais cercam a mira e prendem o que está dentro numa jaula de raios."},
			RAIO: {name = "Trovão Congelante", text = "O trovão cai e o chão em volta congela em coroas de cristal."}},
		reaction = {name = "Supercondução", text = "Raio em quem está frio (ou gelo em quem está em choque) solta arcos para os vizinhos."},
		skill = {name = "Vórtice Glacial", text = "Um ciclone de gelo e raios que avança na direção da mira."}},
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
