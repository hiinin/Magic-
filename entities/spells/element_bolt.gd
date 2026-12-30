class_name ElementBolt
extends ManaBolt
## Projétil de elemento: a bola de fogo e a esfera de plasma explodem em área;
## a lança de gelo atravessa alvos. O raio não tem projétil: ver
## StormSpells.attack.

const Sfx := preload("res://systems/audio/sfx.gd")

const SHEETS := {
	Elements.FOGO: &"fogo_bola",
	Elements.GELO: &"gelo_lanca",
	Elements.PLASMA: &"plasma_bola",
}

var element := Elements.FOGO
## Marcas que o golpe deixa (na fusão, um dos dois elementos por vez; a Carga Dupla leva os dois).
var marks: Array[StringName] = [Elements.FOGO]
## Outro desenho no lugar do normal (Golpe Cheio).
var sheet := &""
## Raio da explosão. 0 = não explode, atravessa.
var blast := 0.0
## Quanto a explosão cresce por inimigo que pega, e até onde (Esfera Faminta).
var hungry := 0.0
var hungry_most := 0.0
## Quantos alvos a lança ainda atravessa.
var pierce := 0
## Largura extra da lança: com mais área, pega quem está ao lado da linha.
var width := 0.0
## Raio e dano das lascas que a lança solta em cada acerto (Lança Estilhaçante). 0 = não.
var splinter := 0.0
var splinter_damage := 0.0
## Chamado com o ponto do chão onde explodiu e quem estava nele, antes do dano.
var on_blast := Callable()

var _grazed := {}


func _build_visual() -> void:
	_show_sheet(sheet if sheet != &"" else SHEETS[element], Elements.color(element))


func _process(delta: float) -> void:
	super(delta)
	if _dead or width <= 0.0:
		return
	for t: Node3D in Combat.in_radius(self, global_position, width):
		if pierce > 0 and not _grazed.has(t):
			_pierce(t, (t as CollisionObject3D).get_rid())


func _on_hit(body: Object, point: Vector3, rid: RID) -> bool:
	if blast > 0.0:
		_explode(point)
		return true
	var target := body as Node3D
	if target == null or not target.is_in_group(Combat.GROUP):
		_snap(point)
		return true
	global_position = point
	if pierce <= 0:
		_hit(target)
		return true
	_pierce(target, rid)
	return false


func _pierce(target: Node3D, rid: RID) -> void:
	pierce -= 1
	_grazed[target] = true
	exclude.append(rid)
	_hit(target)


func _hit(target: Node3D) -> void:
	Combat.hit(target, damage, marks[0], direction)
	_snap(target.global_position + Vector3.UP * 0.8)
	if splinter > 0.0:
		var pos := ElementFx.on_floor(target.global_position)
		SheetFx.play(get_parent(), &"gelo_explosao_p", pos, {bias = 0.3})
		ElementFx.shards(get_parent(), pos + Vector3.UP * 0.6, Elements.color(element), 8, 4.5)
		Combat.area(self, pos, splinter, splinter_damage, marks[0], true, true)


## Estalo no ponto do acerto.
func _snap(point: Vector3) -> void:
	SheetFx.play(get_parent(), StringName(String(element) + "_estalo"), point, {stand = 0.0, bias = 0.5})
	Sfx.at(StringName("acerto/" + element), point)
	ElementFx.light(get_parent(), point, Elements.color(element), 2.5, 3.0, 0.15)


func _on_expire() -> void:
	if blast > 0.0:
		_explode(global_position)
	else:
		_snap(global_position)


func _explode(point: Vector3) -> void:
	var pos := ElementFx.on_floor(point)
	var caught := Combat.in_radius(self, pos, blast)
	if hungry > 0.0:
		blast *= 1.0 + minf(hungry_most, hungry * caught.size())
		caught = Combat.in_radius(self, pos, blast)
	ElementFx.explosion(get_parent(), pos, blast, element)
	Sfx.at(StringName("estouro/" + element), pos)
	if on_blast.is_valid():
		on_blast.call(pos, caught)
	for t: Node3D in caught:
		Combat.hit(t, damage, marks[0], Combat.away(pos, t))
		if marks.size() > 1:  # a outra marca encontra a primeira: a reação sai na hora
			Combat.status(t).try_reaction(marks[1])
