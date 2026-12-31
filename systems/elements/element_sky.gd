extends RefCounted
## O que o jogador acendeu no céu dos elementos: as classes escolhidas e as estrelas de
## cada habilidade. O que cada uma faz está em constellations.gd.
##
## As regras:
##  - No máximo 2 elementos. Escolher o segundo abre a fusão dos dois.
##  - Escolhida a classe, as seis habilidades já funcionam. As estrelas só melhoram.
##  - Cada habilidade tem 4 caminhos de 3 estrelas, acesas em ordem: acender uma mais longe
##    leva junto as de antes. Acender qualquer uma escolhe a classe junto.
##  - Dá para ter LIMIT estrelas acesas, onde quiser: uma habilidade só ou um pouco de cada.
##  - Harmonia: melhorar habilidades diferentes dá dano em tudo (harmony).
##  - Com a fusão, valem as habilidades dela e as marcas dos dois elementos. As outras
##    estrelas deles adormecem: continuam escolhidas e voltam com um elemento só.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

signal changed
signal message(text: String)

const Constellations := preload("res://systems/elements/constellations.gd")
const MAX_ELEMENTS := 2
const LIMIT := 24    # dá para encher duas habilidades

enum Look { LOCKED, READY, LIT, ASLEEP }

var _elements: Array[StringName] = []   # na ordem em que foram escolhidos
var _lit := {}                          # "fogo/q" -> [0, 2, 3, 0]: quantas em cada caminho


static func key(owner: StringName, skill: StringName) -> StringName:
	return StringName("%s/%s" % [owner, skill])


# ---------------------------------------------------------------- estado

func elements() -> Array[StringName]:
	return _elements.duplicate()


## A classe de agora: o elemento, a fusão dos dois ou &"".
func class_id() -> StringName:
	match _elements.size():
		0: return &""
		1: return _elements[0]
	return Elements.fusion_of(_elements[0], _elements[1])


## A constelação está escolhida? A fusão está quando os dois elementos dela estão.
func has(owner: StringName) -> bool:
	return owner in _elements or owner == class_id() and owner != &""


## Quantas estrelas acesas em cada caminho de uma habilidade.
func levels(owner: StringName, skill: StringName) -> Array:
	return _lit.get(key(owner, skill), [0, 0, 0, 0])


func level(owner: StringName, skill: StringName, path: int) -> int:
	return levels(owner, skill)[path]


## Estrelas acesas: todas, as de uma constelação ou as de uma habilidade.
func count(owner := &"", skill := &"") -> int:
	var sum := 0
	for id: StringName in _lit:
		if _inside(id, owner, skill):
			for n: int in _lit[id]:
				sum += n
	return sum


static func _inside(id: StringName, owner: StringName, skill: StringName) -> bool:
	return owner == &"" or id == key(owner, skill) or skill == &"" and String(id).begins_with(owner + "/")


## As estrelas desta habilidade estão valendo? Na fusão, as dos elementos dormem, menos as
## das marcas.
func awake(owner: StringName, skill: StringName) -> bool:
	return owner == class_id() or skill == Elements.MARK and owner in _elements


## Harmonia: o dano a mais, em %, por melhorar habilidades diferentes. Só conta o que está valendo.
func harmony() -> int:
	var ready := 0
	for id: StringName in _lit:
		var owner := StringName(String(id).get_slice("/", 0))
		var skill := StringName(String(id).get_slice("/", 1))
		if awake(owner, skill) and count(owner, skill) >= Constellations.HARMONY_FROM:
			ready += 1
	return Constellations.HARMONY * maxi(0, ready - 1)


## As terceiras estrelas que estão valendo, para Combat.on().
func awake_set() -> Dictionary:
	var out := {}
	for id: StringName in Constellations.ends:
		var star: Dictionary = Constellations.ends[id]
		if awake(star.owner, star.skill) and level(star.owner, star.skill, star.path) == Constellations.STEPS:
			out[id] = true
	return out


## Por que as estrelas de uma constelação não acendem ("" = acendem; a classe vem junto).
func refusal(owner: StringName) -> String:
	if has(owner):
		return ""
	if owner in Elements.FUSIONS:
		return "Escolha antes: %s." % " e ".join(Elements.FUSIONS[owner].map(_name))
	return "" if _elements.size() < MAX_ELEMENTS else "Só dá para ter 2 elementos: apague um primeiro."


func look(owner: StringName, skill: StringName, path: int, step: int) -> Look:
	var lit := level(owner, skill, path)
	if step < lit:
		return Look.LIT if awake(owner, skill) else Look.ASLEEP
	return Look.READY if step == lit and refusal_star(owner, skill, path, step) == "" else Look.LOCKED


## O mesmo, para uma estrela que ainda não está acesa. Ela leva junto as que vêm antes no
## caminho: precisam caber todas.
func refusal_star(owner: StringName, skill: StringName, path: int, step: int) -> String:
	var why := refusal(owner)
	if why != "":
		return why
	if has(owner) and not awake(owner, skill):
		return "Com dois elementos valem as habilidades da fusão."
	var left := LIMIT - count()
	if left <= 0:
		return "As %d estrelas já foram usadas: apague uma para trocar." % LIMIT
	if step + 1 - level(owner, skill, path) > left:
		return "Só sobra%s %d estrela%s: escolha uma mais perto." % ["" if left == 1 else "m", left, "" if left == 1 else "s"]
	return ""


static func _name(id: StringName) -> String:
	return Elements.NAMES[id]


# ---------------------------------------------------------------- escolhas

## Escolhe ou larga a classe de um elemento. Falso se não dá.
func press_class(owner: StringName) -> bool:
	if owner in _elements:
		_elements.erase(owner)
		for id: StringName in _lit.keys():
			if not has(StringName(String(id).get_slice("/", 0))):
				_lit.erase(id)
		changed.emit()
		return true
	var why := refusal(owner)
	if why != "":
		message.emit(why)
	if why != "" or has(owner):  # a fusão vem dos dois elementos: não se escolhe
		return false
	_elements.append(owner)
	changed.emit()
	return true


## Quantas estrelas se apagam ao largar uma classe, contando as da fusão que ela segura.
func would_drop(owner: StringName) -> int:
	var fused := class_id() if _elements.size() == 2 and owner in _elements else &""
	return count(owner) + (count(fused) if fused != &"" else 0)


## Acende um caminho até a estrela clicada (a última enche o caminho de uma vez), ou apaga uma
## acesa e as seguintes. Falso se não dá.
func press(owner: StringName, skill: StringName, path: int, step: int) -> bool:
	var now := levels(owner, skill).duplicate()
	if step < now[path]:
		now[path] = step
	else:
		var why := refusal_star(owner, skill, path, step)
		if why != "":
			message.emit(why)
			return false
		if not has(owner):
			_elements.append(owner)
		now[path] = step + 1  # com as de antes dela
	_lit[key(owner, skill)] = now
	changed.emit()
	return true


## Apaga tudo (e larga as classes), só uma constelação ou só uma habilidade.
func clear(owner := &"", skill := &"") -> void:
	var before := count(owner, skill)
	for id: StringName in _lit.keys():
		if _inside(id, owner, skill):
			_lit.erase(id)
	if owner == &"" and not _elements.is_empty():
		_elements.clear()
		before += 1
	if before > 0:
		changed.emit()


## Recomeça só com estas classes, sem estrela nenhuma. Para testes e ferramentas.
func fill(list: Array) -> void:
	_lit.clear()
	_elements.assign(list)
	changed.emit()


## Acende um caminho até a estrela `lit`, sem olhar o limite. Para testes e ferramentas.
func light(owner: StringName, skill: StringName, path: int, lit := Constellations.STEPS) -> void:
	var now := levels(owner, skill).duplicate()
	now[path] = lit
	_lit[key(owner, skill)] = now
	changed.emit()
