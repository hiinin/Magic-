class_name DamageNumber
extends Node3D
## Número de dano: o valor, a cor e o lugar dele no mundo. Quem desenha é a
## damage_layer.gd, por cima de tudo.
##
## Para dar para ler com muito dano: os golpes seguidos no mesmo alvo se somam num
## número só, por JOIN segundos; depois ele sobe um degrau e dá lugar ao próximo.
## Assim nunca há dois números um em cima do outro no mesmo alvo.

const GROUP := &"damage_number"
const JOIN := 0.45  # por quanto tempo ele ainda soma os golpes
const LIFE := 1.1
const STEP := 0.92  # altura de um degrau, em blocos
const POP := 0.07   # clarão branco a cada golpe somado

var amount := 0

var _t := 0.0
var _pop := 0.0
var _biggest := 0           # o golpe mais forte da soma dá a cor
var _color := Color.WHITE
var _target: Node3D
var _offset := Vector3.ZERO
var _base := Vector3.ZERO   # onde ele nasce; se o alvo some, fica no último lugar
var _older: DamageNumber    # o que estava no lugar deste
var _slot := 0              # em que degrau está


## Cria o número `damage` em `pos` (coordenadas do mundo). Com `target`, ele acompanha o alvo.
static func spawn(parent: Node, pos: Vector3, damage: int, color := Color(0.85, 0.96, 1.0), target: Node3D = null) -> DamageNumber:
	var n := DamageNumber.new()
	parent.add_child(n)
	n.global_position = pos
	n._target = target
	n._offset = pos - target.global_position if target else Vector3.ZERO
	n._base = pos
	n.join(damage, color)
	return n


## Mostra um golpe em `target`: soma no número `last`, se ainda der, ou cria outro.
## Devolve o número em que o golpe ficou.
static func hit(last: Variant, parent: Node, target: Node3D, offset: Vector3, damage: int, color: Color) -> DamageNumber:
	var before: DamageNumber = last if is_instance_valid(last) else null
	if before and before._t < JOIN:
		before.join(damage, color)
		return before
	var n := spawn(parent, target.global_position + offset, damage, color, target)
	n._older = before
	var up := before
	while is_instance_valid(up):
		up._slot += 1
		up._place()  # sai do lugar na hora: os dois nunca se cobrem, nem por um quadro
		up = up._older if is_instance_valid(up._older) else null
	return n


func join(damage: int, color: Color) -> void:
	amount += damage
	if damage >= _biggest:
		_biggest = damage
		_color = color.lerp(Color.WHITE, 0.15)
	_pop = POP


func _ready() -> void:
	add_to_group(GROUP)


## Quem levou o golpe, se ainda existe.
func target() -> Node3D:
	return _target if is_instance_valid(_target) else null


## A cor de agora: um clarão branco quando ele soma um golpe.
func color() -> Color:
	return Color.WHITE if _pop > 0.0 else _color


## Ainda somando, fica parado; depois sobe devagar, e um degrau a cada número novo.
func _place() -> void:
	if is_instance_valid(_target):
		_base = _target.global_position + _offset
	global_position = _base + Vector3.UP * (_slot * STEP + maxf(0.0, _t - JOIN) * 0.25)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_pop -= delta
	_place()
	visible = _t < LIFE - 0.2 or fmod(_t * 20.0, 2.0) < 1.0
