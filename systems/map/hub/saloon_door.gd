@tool
extends Node3D
## Portinha de saloon no corredor do treino: duas folhas curtas, de mola, que
## abrem para o lado em que o mago empurra e ficam balançando até parar. Não
## segura ninguém, nem mago nem tiro. O corredor corre no eixo Z.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const VendorModels := preload("res://entities/vendors/vendor_models.gd")
const Sfx := preload("res://systems/audio/sfx.gd")

const OLD := [Color("6e5d4c"), Color("57493d"), Color("82705c"), Color("4a3e35")]
## Metade do vão, entre os postes.
const HALF := 1.34
## A que distância o corpo do mago encosta nas folhas.
const TOUCH := 0.8
const WIDE_OPEN := 1.45      # rad
const SPRING := 34.0
const DRAG := 1.5            # pouco atrito: ela vai e volta várias vezes

@export var player: Node3D

## Ângulo das folhas: positivo abre para baixo na tela (+Z).
var swing := 0.0
var _speed := 0.0
var _side := -1.0            # de que lado o mago veio
var _pushing := false
var _time := 0.0
var _leaves: Array[Node3D] = []


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_leaves.clear()
	var kit: Sculpt = VendorModels.new()
	_frame(kit)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(HALF * s, 0, 0)
		add_child(leaf)
		_leaf(kit, leaf, -s)
		_leaves.append(leaf)
	Sculpt.merge(self)
	var body := StaticBody3D.new()
	body.name = "Postes"
	for s: float in [-1.0, 1.0]:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.24, 3.0, 0.3)
		cs.shape = shape
		cs.position = Vector3((HALF + 0.12) * s, 1.5, 0)
		body.add_child(cs)
	add_child(body)
	_pose()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	var target := 0.045 * sin(_time * 0.9) + 0.03 * sin(_time * 2.3)  # o vento
	var pull := SPRING
	var drag := DRAG
	var touching := false
	if is_instance_valid(player):
		var d := player.global_position - global_position
		touching = absf(d.x) < HALF + 0.2 and absf(d.z) < TOUCH
		if touching:
			if not _pushing:
				Sfx.at(&"mundo/saloon", global_position + Vector3.UP)
			target = -_side * WIDE_OPEN
			pull = 190.0
			drag = 20.0
		elif absf(d.z) >= TOUCH:
			_side = signf(d.z)
	_pushing = touching
	# passos curtos: a mola não estoura num quadro lento
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 0.01)
		_speed += (pull * (target - swing) - drag * _speed) * step
		swing += _speed * step
		left -= step
	_pose()


func _pose() -> void:
	_leaves[0].rotation = Vector3(0, -swing, 0)
	# a da direita está com a dobradiça solta: pende e balança um pouco atrasada
	_leaves[1].rotation = Vector3(0, swing * 0.93, 0)


func _frame(kit: Sculpt) -> void:
	for s: float in [-1.0, 1.0]:
		var x := (HALF + 0.13) * s
		kit._crate(self, Vector3(0.24, 2.3, 0.26), Vector3(x, 1.15, 0), OLD[1], Vector3(0, 0, -1.6 * s))
		kit._crate(self, Vector3(0.36, 0.2, 0.38), Vector3(x, 0.1, 0), OLD[3])
		kit._crate(self, Vector3(0.09, 0.62, 0.12), Vector3(x - 0.24 * s, 2.0, 0), OLD[0], Vector3(0, 0, 45.0 * s))
	kit._crate(self, Vector3(3.5, 0.22, 0.28), Vector3(0.05, 2.32, 0), OLD[0], Vector3(0, 0, -2.4))
	kit._crate(self, Vector3(3.7, 0.08, 0.42), Vector3(0.05, 2.47, 0), OLD[2], Vector3(0, 0, -2.4))
	# a placa: um alvo pintado, pendurada só por um lado
	var sign := Node3D.new()
	sign.position = Vector3(0.0, 2.86, 0.1)
	sign.rotation_degrees.z = 8.0
	add_child(sign)
	kit._slab(sign, [Vector2(-0.95, -0.3), Vector2(-1.02, 0.02), Vector2(-0.9, 0.3), Vector2(0.5, 0.34), Vector2(0.62, 0.22), Vector2(0.78, 0.33), Vector2(0.98, 0.26),
			Vector2(0.9, 0.0), Vector2(1.0, -0.26)], 0.1, OLD[2])
	kit._crate(sign, Vector3(1.86, 0.035, 0.03), Vector3(0, 0.02, 0.05), OLD[3], Vector3(0, 0, 1.0))
	for i in 3:
		var r := 0.27 - i * 0.09
		kit._tube(sign, [Vector3(0, 0, 0.05 + i * 0.012), Vector3(0, 0, 0.064 + i * 0.012)], [r, r], Color("7a2a24") if i % 2 == 0 else Color("c9b78e"), 12)
	for s: float in [-1.0, 1.0]:  # duas espadas riscadas dos lados
		for turn: float in [38.0, -38.0]:
			kit._crate(sign, Vector3(0.045, 0.42, 0.03), Vector3(0.6 * s, 0.0, 0.055), Color("2e2420"), Vector3(0, 0, turn))
	for x: float in [-0.7, 0.62]:
		kit._crate(self, Vector3(0.1, 0.42, 0.1), Vector3(x, 2.62, 0.0), OLD[3], Vector3(0, 0, 4))


## Folha que vai da dobradiça (x = 0) para o lado `way`: moldura, ripas e o
## recorte em curva no alto e embaixo. Faltam ripas na da direita.
func _leaf(kit: Sculpt, leaf: Node3D, way: float) -> void:
	var wide := HALF - 0.05
	var broken := way < 0.0
	var top := func(k: float) -> float: return 1.62 - 0.3 * smoothstep(0.0, 0.75, k) + 0.1 * smoothstep(0.75, 1.0, k)
	var low := func(k: float) -> float: return 0.5 + 0.1 * smoothstep(0.0, 0.75, k) - 0.05 * smoothstep(0.75, 1.0, k)
	# travessas curvas, em cima e embaixo
	for rail: Array in [[top, 0.2], [low, 0.2]]:
		var pts: Array = []
		for i in 9:
			pts.append(Vector2(wide * i / 8.0 * way, rail[0].call(i / 8.0)))
		for i in 9:
			pts.append(Vector2(wide * (8 - i) / 8.0 * way, float(rail[0].call((8 - i) / 8.0)) - float(rail[1])))
		if way < 0.0:
			pts.reverse()
		kit._slab(leaf, pts, 0.1, OLD[0])
	for k: float in [0.05, 0.95]:
		var high: float = top.call(k) - low.call(k) + 0.2
		kit._crate(leaf, Vector3(0.13, high, 0.12), Vector3(wide * k * way, float(low.call(k)) - 0.2 + high * 0.5, 0), OLD[2])
	for i in 6:
		if broken and i in [2, 3]:
			continue
		kit._crate(leaf, Vector3(wide * 0.86, 0.1, 0.045), Vector3(wide * 0.5 * way, 0.62 + i * 0.125, 0), OLD[3] if i % 2 else OLD[1], Vector3(-32, 0, 0))
	if broken:  # uma ripa caída, presa só por uma ponta
		kit._crate(leaf, Vector3(wide * 0.7, 0.1, 0.04), Vector3(wide * 0.52 * way, 0.88, 0.03), OLD[3], Vector3(0, 0, 17))
	for y: float in [0.62, 1.32]:
		kit._crate(leaf, Vector3(0.16, 0.07, 0.15), Vector3(0.05 * way, y, 0), Color("6a4030"))
