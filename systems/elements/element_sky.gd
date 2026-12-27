extends RefCounted
## O céu dos elementos: todas as estrelas da árvore, quem está ligada a quem e
## quais o jogador acendeu.
##
## Cada estrela é escolhida sozinha e só acende se uma das estrelas às quais ela
## está presa já estiver acesa (o núcleo de uma fusão pede as duas marcas).
## Apagar uma estrela apaga junto só o que ficou solto do centro.
##
## Um elemento está ligado quando a primeira estrela dele (o ataque) está acesa;
## no máximo dois. As estrelas puras só valem com um elemento: com dois elas
## adormecem, continuam escolhidas mas sem efeito, e voltam sozinhas depois.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

signal changed
signal message(text: String)

## O centro do céu: a Mana Pura, sempre acesa.
const ROOT := &"mana"
const MAX_ELEMENTS := 2

enum Section { BASE, PURE, ASCENSION, FUSION, FUSION_END }

## A que está presa cada estrela da base e do puro, igual nos três elementos. As
## da Ascensão dizem isso em Elements.NODES (`from`).
const LINKS := {
	&"marca": [&"ataque"], &"q": [&"marca"], &"dash": [&"marca"],
	&"pureza": [&"q", &"dash"], &"e": [&"pureza"], &"mais": [&"pureza"], &"r": [&"e", &"mais"],
}

## Todas as estrelas, por id ("fogo/marca", "plasma/nucleo"). De cada uma:
## owner, section, key (o que ela é), name, text, from (a quem está presa) e
## all (precisa de todas as `from`, não de uma só).
static var stars: Dictionary = _chart()

var _lit: Array[StringName] = []  # na ordem em que foram acesas


static func id_of(owner: StringName, star: StringName) -> StringName:
	return StringName("%s/%s" % [owner, star])


static func _chart() -> Dictionary:
	var out := {}
	for element: StringName in Elements.NODES:
		var list: Array = Elements.NODES[element]
		for i in list.size():
			var data: Dictionary = list[i]
			var links: Array = data.get("from", LINKS.get(data.id, []))
			out[id_of(element, data.id)] = {owner = element, key = data.key, name = data.name, text = data.text,
					section = Section.BASE if i < 4 else (Section.PURE if i < 8 else Section.ASCENSION),
					from = [ROOT] if links.is_empty() else links.map(
							func(star: StringName) -> StringName: return id_of(element, star)), all = false}
	for fusion: StringName in Elements.FUSIONS:
		var data: Dictionary = Elements.FUSIONS[fusion]
		var pair: Array = data.elements
		var core := id_of(fusion, &"nucleo")
		var add := func(star: StringName, key: String, info: Dictionary, from: Array, section := Section.FUSION) -> void:
			out[id_of(fusion, star)] = {owner = fusion, key = key, name = info.name, text = info.text,
					section = section, from = from, all = star == &"nucleo"}
		add.call(&"nucleo", "Reação automática", data.reaction, pair.map(
				func(e: StringName) -> StringName: return id_of(e, &"marca")))
		add.call(&"ataque", "Ataque", data.attack, [core])
		for e: StringName in pair:
			add.call(e, "muda a Q de %s" % Elements.NAMES[e], data.skills[e], [core])
		add.call(&"dash", "Dash", data.dash, [id_of(fusion, &"ataque")])
		add.call(&"r", "Suprema R", data.skill, [id_of(fusion, pair[0]), id_of(fusion, pair[1])])
		var last := [[id_of(fusion, &"r")], [id_of(fusion, &"dash"), id_of(fusion, &"r")]]
		for i in 2:
			add.call(data.more[i].id, data.more[i].key, data.more[i], last[i], Section.FUSION_END)
	return out


# ---------------------------------------------------------------- estado

func has(id: StringName) -> bool:
	return id == ROOT or id in _lit


func count() -> int:
	return _lit.size()


## Os elementos ligados, na ordem em que foram acesos.
func elements() -> Array[StringName]:
	var list: Array[StringName] = []
	for id in _lit:
		var star: Dictionary = stars[id]
		if star.section == Section.BASE and star.from == [ROOT]:
			list.append(star.owner)
	return list


static func is_pure_star(id: StringName) -> bool:
	return id != ROOT and stars[id].section in [Section.PURE, Section.ASCENSION]


## Acesa e valendo: uma estrela pura adormece enquanto há dois elementos.
func awake(id: StringName) -> bool:
	return has(id) and not (is_pure_star(id) and elements().size() > 1)


## Todas as que estão valendo, para quem precisa consultar rápido.
func awake_set() -> Dictionary:
	var out := {}
	var asleep := elements().size() > 1
	for id in _lit:
		if not (asleep and is_pure_star(id)):
			out[id] = true
	return out


## Dá para acender agora?
func can_light(id: StringName) -> bool:
	return not has(id) and _refusal(id) == ""


## Por que a estrela não acende ("" = acende).
func _refusal(id: StringName) -> String:
	var star: Dictionary = stars[id]
	var on := elements()
	if star.section == Section.BASE and not star.owner in on and on.size() >= MAX_ELEMENTS:
		return "Só dá para ter 2 elementos: apague um primeiro."
	if not _held(id):
		var names: Array = star.from.filter(func(f: StringName) -> bool: return not has(f)).map(
				func(f: StringName) -> String: return stars[f].name)
		return "Acenda antes: %s." % (" e " if star.all else " ou ").join(names)
	if is_pure_star(id) and on.size() > 1:
		return "Estrela pura: só acende com 1 elemento."
	return ""


## Alguma das estrelas às quais ela está presa está acesa (ou todas, no núcleo).
func _held(id: StringName) -> bool:
	var from: Array = stars[id].from
	return from.all(has) if stars[id].all else from.any(has)


## Acende ou apaga uma estrela. Falso se ela não pode acender agora.
func press(id: StringName) -> bool:
	if id == ROOT:
		return false
	if has(id):
		_lit.erase(id)
		_drop_loose()
		changed.emit()
		return true
	var why := _refusal(id)
	if why != "":
		message.emit(why)
		return false
	_lit.append(id)
	changed.emit()
	return true


## As que apagariam junto com esta, ela inclusive.
func would_drop(id: StringName) -> Array[StringName]:
	var before := _lit.duplicate()
	_lit.erase(id)
	_drop_loose()
	var gone: Array[StringName] = []
	for star: StringName in before:
		if not star in _lit:
			gone.append(star)
	_lit = before
	return gone


## Tira o que não chega mais ao centro.
func _drop_loose() -> void:
	var before := _lit
	_lit = []
	# recomeça do centro e vai pondo de volta quem ainda se segura
	var again := true
	while again:
		again = false
		for id in before:
			if not id in _lit and _held(id):
				_lit.append(id)
				again = true
	# a ordem em que foram acesas não muda: ela decide o que é Q e o que é E
	_lit.sort_custom(func(a: StringName, b: StringName) -> bool: return before.find(a) < before.find(b))


func clear() -> void:
	if _lit.is_empty():
		return
	_lit.clear()
	changed.emit()


## Acende de uma vez tudo dos elementos pedidos, menos a Ascensão e as pontas das
## fusões. Para testes e ferramentas: o jogador acende uma por uma.
func fill(list: Array) -> void:
	_lit.clear()
	for id: StringName in stars:
		var star: Dictionary = stars[id]
		var pair: Array = Elements.FUSIONS[star.owner].elements if star.owner in Elements.FUSIONS else []
		var want: bool = star.section == Section.BASE and star.owner in list \
				or star.section == Section.PURE and list == [star.owner] \
				or star.section == Section.FUSION and pair.all(func(e: StringName) -> bool: return e in list)
		if want:
			_lit.append(id)
	# na ordem pedida: o primeiro elemento manda na Q, o segundo na E
	_lit.sort_custom(func(a: StringName, b: StringName) -> bool:
		var x := list.find(stars[a].owner)
		var y := list.find(stars[b].owner)
		return (x if x >= 0 else 9) < (y if y >= 0 else 9))
	changed.emit()
