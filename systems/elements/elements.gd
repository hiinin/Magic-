class_name Elements
extends RefCounted
## Os três elementos e as três fusões: cores, nomes e quem se junta com quem.
##
## A regra: no máximo 2 elementos. Com um, o mago tem as seis habilidades dele (ataque,
## dash, marca, Q, E e R); com dois, as seis da fusão. Os textos e os números de cada uma
## estão em constellations.gd, o que o jogador acendeu em element_sky.gd, os golpes em
## entities/spells/ e quem os dispara é o ElementCaster.

const RAIO := &"raio"
const FOGO := &"fogo"
const GELO := &"gelo"
const ORDER: Array[StringName] = [RAIO, FOGO, GELO]

const PLASMA := &"plasma"   # raio + fogo
## Fogo + gelo. No jogo se chama Fogo Verdadeiro; o id ficou o antigo porque os
## desenhos, os sons e os testes usam ele.
const VAPOR := &"vapor"
const TORMENTA := &"tormenta" # gelo + raio

## Os dois elementos de cada fusão. O primeiro dá a Q dela e o segundo, a E.
const FUSIONS := {PLASMA: [RAIO, FOGO], VAPOR: [FOGO, GELO], TORMENTA: [GELO, RAIO]}

## As habilidades de cada elemento e de cada fusão. Nas fusões, a marca é a reação.
const ATTACK := &"ataque"
const DASH := &"dash"
const MARK := &"marca"
const SKILLS: Array[StringName] = [ATTACK, DASH, MARK, &"q", &"e", &"r"]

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


static func color(id: StringName, kind := "main") -> Color:
	return COLORS[id][kind]


## O id de uma magia nos sons, nos ícones e nos gestos: "fogo_q", "plasma_raio" (a Q do
## Plasma) ou "plasma" (a R dele).
static func skill_id(owner: StringName, slot: StringName) -> StringName:
	if not owner in FUSIONS:
		return StringName("%s_%s" % [owner, slot])
	return owner if slot == &"r" else StringName("%s_%s" % [owner, FUSIONS[owner][0 if slot == &"q" else 1]])


## Elemento ou fusão que dá a cor de uma magia ("fogo_q" -> fogo, "plasma_raio" -> plasma,
## "vapor" -> vapor).
static func of_skill(id: StringName) -> StringName:
	return StringName(String(id).get_slice("_", 0))


## Fusão formada por dois elementos (em qualquer ordem), ou &"".
static func fusion_of(a: StringName, b: StringName) -> StringName:
	for id: StringName in FUSIONS:
		if a != b and a in FUSIONS[id] and b in FUSIONS[id]:
			return id
	return &""
