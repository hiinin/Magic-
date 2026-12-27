extends RefCounted
## Árvore básica do mago: como ele joga (os elementos dizem o que ele lança).
## Guarda o nível de cada nó. Quem usa os valores é o Player e o ElementCaster.
##
## Ainda não há pontos nem preço: clicar sobe um nível e, no máximo, volta a
## zero. Nó com `ready = false` aparece na tela como "em breve", porque
## depende de algo que o jogo ainda não tem (vida, sorte, inimigo que ataca).
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

signal changed
signal message(text: String)

enum Kind { SMALL, MIDDLE, FINAL }

## No máximo dois nós finais ligados, e só um de cada ramo.
const MAX_FINALS := 2

const PASSOS := &"passos"
const FOLEGO := &"folego"
const DASH_DUPLO := &"dash_duplo"
const FANTASMA := &"fantasma"
const MAOS := &"maos"
const OLHO := &"olho"
const QUINTO := &"quinto"
const TIRO_DUPLO := &"tiro_duplo"
const VIDA := &"vida"
const MANA := &"mana"

## Bônus por nível dos nós pequenos.
const SPEED_STEP := 0.03
const DASH_STEP := 0.05
const RATE_STEP := 0.04
const REACH_STEP := 0.04
const LIFE_STEP := 0.1
const MANA_STEP := 0.1
## A recarga do dash nunca fica menor que isto (ele deixa invulnerável 0,35 s).
const MIN_DASH_COOLDOWN := 0.8
## Quinto Tiro: quanto dano a mais, e quanto a área cresce.
const STRONG_SHOT := 2.0
const STRONG_AREA := 1.3
## Tiro Duplo: dano do segundo tiro e quanto ele demora.
const SECOND_SHOT := 0.5
const SECOND_DELAY := 0.09
## Passo Fantasma: dano de atravessar um inimigo.
const GHOST_DAMAGE := 15.0

const BRANCHES := [
	{id = &"movimento", name = "Movimento", color = Color("5fd6a8")},
	{id = &"tiro", name = "Tiro", color = Color("ff9a4a")},
	{id = &"destino", name = "Destino", color = Color("d77bf0")},
]

## Vida e mana não são um ramo: ficam ao lado do mago, na base da árvore.
const BODY := {id = &"corpo", name = "Corpo", color = Color("ff6b7d")}

const NODES := {
	VIDA: {branch = &"corpo", kind = Kind.SMALL, max = 5, name = "Coração Forte",
			text = "+10% de vida máxima por nível."},
	MANA: {branch = &"corpo", kind = Kind.SMALL, max = 5, name = "Poço Fundo",
			text = "+10% de mana máxima por nível."},
	PASSOS: {branch = &"movimento", kind = Kind.SMALL, max = 5, name = "Passos Leves",
			text = "+3% de velocidade por nível."},
	FOLEGO: {branch = &"movimento", kind = Kind.SMALL, max = 5, name = "Fôlego",
			text = "O dash recarrega 5% mais rápido por nível (nunca menos de 0,8 s)."},
	DASH_DUPLO: {branch = &"movimento", kind = Kind.MIDDLE, max = 1, name = "Dash Duplo",
			text = "Guarda 2 dashes. Com elemento, são dois rastros no chão."},
	FANTASMA: {branch = &"movimento", kind = Kind.FINAL, max = 1, name = "Passo Fantasma",
			text = "O dash atravessa os inimigos, causa 15 de dano e deixa a marca do seu elemento."},
	&"esquiva": {branch = &"movimento", kind = Kind.FINAL, max = 1, name = "Esquiva Perfeita", ready = false,
			text = "Desviar no último instante deixa tudo lento e devolve o dash.",
			needs = "Precisa de inimigos que atacam."},
	MAOS: {branch = &"tiro", kind = Kind.SMALL, max = 5, name = "Mãos Rápidas",
			text = "+4% de cadência por nível."},
	OLHO: {branch = &"tiro", kind = Kind.SMALL, max = 5, name = "Olho Longo",
			text = "+4% de alcance do ataque por nível."},
	QUINTO: {branch = &"tiro", kind = Kind.MIDDLE, max = 1, name = "Quinto Tiro",
			text = "A cada 5 ataques, um sai com o dobro do dano e mais área."},
	TIRO_DUPLO: {branch = &"tiro", kind = Kind.FINAL, max = 1, name = "Tiro Duplo",
			text = "2 tiros por clique. O segundo causa metade do dano. Na Chama Verdadeira, ele sai para trás."},
	&"carregado": {branch = &"tiro", kind = Kind.FINAL, max = 1, name = "Tiro Carregado", ready = false,
			text = "Segurar o ataque solta um tiro gigante.",
			needs = "Ainda não foi feito."},
	&"sorte": {branch = &"destino", kind = Kind.SMALL, max = 5, name = "Sorte", ready = false,
			text = "Mais chance de itens raros.", needs = "Precisa dos itens."},
	&"ima": {branch = &"destino", kind = Kind.SMALL, max = 5, name = "Ímã", ready = false,
			text = "Puxa de mais longe o que cai no chão.", needs = "Precisa das almas."},
	&"trava": {branch = &"destino", kind = Kind.MIDDLE, max = 1, name = "Trava Grátis", ready = false,
			text = "Trava um rolo do caça-níquel de graça, 1 vez por partida.", needs = "Precisa do caça-níquel."},
	&"chance": {branch = &"destino", kind = Kind.FINAL, max = 1, name = "Segunda Chance", ready = false,
			text = "Revive 1 vez com metade da vida.", needs = "Precisa da vida do mago."},
	&"puxada": {branch = &"destino", kind = Kind.FINAL, max = 1, name = "Última Puxada", ready = false,
			text = "Ao morrer, o caça-níquel gira e decide se você volta.",
			needs = "Precisa da vida do mago e do caça-níquel."},
}

var _levels := {}


func level(id: StringName) -> int:
	return _levels.get(id, 0)


func has(id: StringName) -> bool:
	return level(id) > 0


static func is_ready(id: StringName) -> bool:
	return NODES[id].get("ready", true)


func finals() -> Array:
	return NODES.keys().filter(func(id: StringName) -> bool:
		return NODES[id].kind == Kind.FINAL and has(id))


## Quantos nós estão ligados (para o resumo do cristal).
func count() -> int:
	return _levels.size()


## Clique num nó: sobe um nível; no máximo, volta a zero. Falso se não pode.
func press(id: StringName) -> bool:
	var data: Dictionary = NODES[id]
	if not is_ready(id):
		message.emit("Em breve. %s" % data.needs)
		return false
	if level(id) >= data.max:
		_levels.erase(id)
	else:
		if data.kind == Kind.FINAL:
			# o outro final do mesmo ramo sai para este entrar
			for other: StringName in finals():
				if NODES[other].branch == data.branch:
					_levels.erase(other)
			if finals().size() >= MAX_FINALS:
				message.emit("Só dá para ter %d nós finais: desligue um primeiro." % MAX_FINALS)
				changed.emit()
				return false
		_levels[id] = level(id) + 1
	changed.emit()
	return true


func clear() -> void:
	if _levels.is_empty():
		return
	_levels.clear()
	changed.emit()


# ---------------------------------------------------------------- valores

func speed_mult() -> float:
	return 1.0 + SPEED_STEP * level(PASSOS)


func life_mult() -> float:
	return 1.0 + LIFE_STEP * level(VIDA)


func mana_mult() -> float:
	return 1.0 + MANA_STEP * level(MANA)


func rate_mult() -> float:
	return 1.0 + RATE_STEP * level(MAOS)


func reach_mult() -> float:
	return 1.0 + REACH_STEP * level(OLHO)


func dash_cooldown(normal: float) -> float:
	return maxf(MIN_DASH_COOLDOWN, normal * (1.0 - DASH_STEP * level(FOLEGO)))


func max_dashes() -> int:
	return 2 if has(DASH_DUPLO) else 1
