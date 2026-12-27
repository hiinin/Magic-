@tool
extends Node3D
## Porta do calabouço, na boca do corredor: duas folhas de madeira e ferro que
## giram para dentro quando o mago chega perto e fecham quando ele se afasta.
## O corredor corre no eixo X; a porta fecha o vão no eixo Z.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const VendorModels := preload("res://entities/vendors/vendor_models.gd")
const Sfx := preload("res://systems/audio/sfx.gd")

const STONE := Color("4b4a58")
const STONE_LIGHT := Color("6d6b7c")
const SOUL := Color("7dffb8")
## Metade do vão.
const HALF := 1.85
## Abre a esta distância e só fecha um pouco mais longe.
const REACH := 3.2
const LET_GO := 4.0

@export var player: Node3D

var _open := 0.0
var _want := false
var _leaves: Array[Node3D] = []
var _shape: CollisionShape3D


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_leaves.clear()
	var kit: Sculpt = VendorModels.new()
	for s: float in [-1.0, 1.0]:
		_pier(kit, s)
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 0, HALF * s)
		add_child(leaf)
		_leaf(kit, leaf)
		_leaves.append(leaf)
	# viga com correntes por cima do vão
	kit._tube(self, [Vector3(0, 2.62, -2.2), Vector3(0, 2.62, 2.2)], [0.13, 0.13], Sculpt.IRON, 6)
	Sculpt.merge(self)
	var body := StaticBody3D.new()
	body.name = "Trava"
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 3.0, HALF * 2.0 + 0.3)
	_shape.shape = box
	_shape.position.y = 1.5
	body.add_child(_shape)
	add_child(body)
	_pose()


## 0 fechada, 1 aberta (para os testes).
func openness() -> float:
	return _open


func _process(delta: float) -> void:
	if is_instance_valid(player) and not Engine.is_editor_hint():
		var d := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		var want := d < (LET_GO if _want else REACH)
		if want != _want:
			_want = want
			Sfx.at(&"mundo/porta_abre" if want else &"mundo/porta_fecha", global_position + Vector3.UP)
	var before := _open
	_open = move_toward(_open, 1.0 if _want else 0.0, delta * 1.7)
	if _open != before:
		_shape.disabled = _open > 0.4
		_pose()


## Pesada: demora a sair do lugar, corre e bate no fim.
func _pose() -> void:
	var k := smoothstep(0.0, 1.0, _open)
	k += 0.03 * sin(_open * PI * 6.0) * _open * (1.0 - _open) * 4.0
	_leaves[0].rotation_degrees.y = -90.0 - 86.0 * k
	_leaves[1].rotation_degrees.y = 90.0 + 86.0 * k


func _pier(kit: Sculpt, s: float) -> void:
	var at := Vector3(0, 0, (HALF + 0.38) * s)
	for i in 5:
		kit._crate(self, Vector3(0.86 - 0.06 * (i % 2), 0.5, 0.74), at + Vector3(0, 0.25 + i * 0.5, 0), STONE if i % 2 == 0 else STONE_LIGHT.darkened(0.12))
	kit._crate(self, Vector3(1.02, 0.16, 0.9), at + Vector3(0, 2.56, 0), STONE_LIGHT)
	# um dado por cima de cada pilar: dá para saber o que tem lá dentro
	var die := Node3D.new()
	die.position = at + Vector3(0, 2.9, 0)
	die.rotation_degrees.y = 24.0 * s
	add_child(die)
	kit._die(die, 0.52, Color("b8ad92"), SOUL if s > 0.0 else Color("a8202a"), 1.3)
	kit._flame(self, at + Vector3(0.6, 1.62, 0.1), Vector2(0.3, 0.5), [Color("0f6a4a"), Color("4fe09a"), Color("e0ffe8")])
	kit._crate(self, Vector3(0.3, 0.08, 0.26), at + Vector3(0.56, 1.36, 0.1), Sculpt.IRON)
	Sculpt.glow_light(self, at + Vector3(1.2, 1.7, 0.2), Color("6fe8b0"), 1.8, 3.8)


## Folha ao longo de +X a partir da dobradiça.
func _leaf(kit: Sculpt, leaf: Node3D) -> void:
	var wide := HALF - 0.03
	for i in 5:
		kit._crate(leaf, Vector3(wide / 5.0 - 0.03, 2.2 - 0.06 * (i % 2), 0.16), Vector3(wide * (i + 0.5) / 5.0, 1.12, 0), Color("4a3226") if i % 2 == 0 else Color("3a261e"))
	kit._crate(leaf, Vector3(wide, 2.1, 0.08), Vector3(wide * 0.5, 1.1, 0), Sculpt.INK)
	for y: float in [0.35, 1.15, 1.95]:
		kit._crate(leaf, Vector3(wide, 0.14, 0.23), Vector3(wide * 0.5, y, 0), Sculpt.IRON_LIGHT)
		for i in 4:
			for z: float in [-0.12, 0.12]:
				kit._ball(leaf, Vector3(0.24 + i * 0.44, y, z), 0.045, Sculpt.BRASS_DARK)
	# caveira no lugar da fechadura, dos dois lados
	for z: float in [-1.0, 1.0]:
		var at := Vector3(wide - 0.28, 1.5, 0.12 * z)
		kit._ball(leaf, at, 0.17, Color("b8ad92"), Vector3(1, 1.1, 0.7))
		for e: float in [-0.06, 0.06]:
			kit._ball(leaf, at + Vector3(e, 0.02, 0.1 * z), 0.042, SOUL, Vector3.ONE, 1.6)
