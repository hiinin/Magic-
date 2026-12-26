@tool
extends Node3D
## O coração da Fonte: um geodo gigante, rachado, flutuando sobre a água, com
## o vazio dentro e lascas girando em volta. Só o que se mexe; a bacia e a
## grade são do HubProps.

const Sculpt := preload("res://entities/vendors/sculpt.gd")

const RADIUS := 1.42
const HEIGHT := 2.35
## Lascas: [ângulo, distância, altura, comprimento, grossura, inclinação].
const SHARDS := [
	[205.0, 2.5, 1.75, 1.15, 0.24, 48.0], [160.0, 2.9, 1.35, 0.7, 0.17, 24.0], [-32.0, 2.55, 2.0, 1.25, 0.26, -16.0],
	[62.0, 1.7, 1.1, 0.85, 0.16, -8.0], [118.0, 1.65, 0.85, 0.55, 0.13, 62.0], [8.0, 2.7, 1.1, 0.5, 0.14, -34.0],
]

var _t := 0.0
var _orb: Node3D
var _shards: Array[Node3D] = []
var _light: OmniLight3D


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_shards.clear()
	var kit := Sculpt.new()
	_build_orb(kit)
	for s: Array in SHARDS:
		var shard := Node3D.new()
		add_child(shard)
		kit._gem(shard, s[4], s[3], float(s[3]) * 0.75, [Color("4a127e"), Color("d034d8"), Color("6a1fae"), Color("8f3cff")], 0.55)
		_shards.append(shard)
	_light = Sculpt.glow_light(self, Vector3(0, 2.1, 2.2), Color("8a4cff"), 3.0, 8.5)
	Sculpt.sparkles(self, Vector3(0, 1.4, 0), Vector3(5.0, 1.0, 3.4), [Color("5aa0ff"), Color("e060ff")], 40, 0.075, 4.5, 0.3)
	Sculpt.sparkles(self, Vector3(0, 0.5, 0.3), Vector3(1.6, 0.2, 1.4), [Color("7a8cff"), Color("c070ff")], 22, 0.06, 2.6, 1.1)
	Sculpt.merge(self)
	_animate()


func _build_orb(kit: Sculpt) -> void:
	_orb = Node3D.new()
	add_child(_orb)
	var mouth := Vector3(-0.08, 0.42, 0.9).normalized()
	var right := Vector3.UP.cross(mouth).normalized()
	var up := mouth.cross(right)
	# quanto a direção d está dentro da abertura (> 0 = dentro), borda serrilhada
	var inside := func(d: Vector3) -> float:
		var x := d.dot(right)
		var y := d.dot(up)
		var a := atan2(y, x)
		var edge := 0.62 + 0.07 * sin(a * 5.0 + 1.0) + 0.06 * sin(a * 9.0)
		return edge - Vector2(x, y * 1.05).length() if d.dot(mouth) > 0.0 else -1.0
	var colors := [Color("2c1a86"), Color("4d2ad8"), Color("1b1258"), Color("3560ff"), Color("05040f"), Color("16205e"), Color("49a0ff")]
	# os polos da malha ficam no eixo da abertura, onde não aparecem
	var frame := Basis(right, mouth, right.cross(mouth))
	var shell := func(raw: Vector3) -> Array:
		var d := frame * raw
		var facet := absf(fposmod(sin(d.x * 41.0 + d.y * 73.0 + d.z * 29.0) * 91.7, 1.0))
		var k := RADIUS * (1.0 + 0.075 * Sculpt._noise(d * 1.7, 4.0))
		var deep: float = inside.call(d)
		if deep > 0.0:
			var lit := deep < 0.13 and facet > 0.5
			return [d * k * (0.86 - 0.5 * minf(deep * 2.4, 1.0)), 6 if lit and facet > 0.8 else (5 if deep < 0.24 else 4)]
		return [d * k, 3 if facet > 0.9 else (1 if facet > 0.55 else (0 if facet > 0.22 else 2))]
	kit._blob(_orb, shell, colors, 17, 26)
	for mi: MeshInstance3D in _orb.get_children():
		var col: Color = (mi.material_override as ShaderMaterial).get_shader_parameter("albedo")
		mi.material_override = kit._mat(col, {colors[4]: 0.0, colors[6]: 1.3, colors[3]: 0.8}.get(col, 0.5))
	# beirada acesa em magenta
	var last := Vector3.ZERO
	for i in 41:
		var a := TAU * i / 40.0
		var edge := 0.62 + 0.07 * sin(a * 5.0 + 1.0) + 0.06 * sin(a * 9.0)
		var x := cos(a) * edge
		var y := sin(a) * edge / 1.05
		var d := (right * x + up * y + mouth * sqrt(maxf(0.05, 1.0 - x * x - y * y))).normalized()
		var p := d * RADIUS * 1.0
		if i > 0:
			kit._tube(_orb, [last, p], [0.035, 0.035], Color("b04cff") if i % 3 else Color("ff5ad8"), 4, 1.3)
		if i % 4 == 0:
			kit._spike(_orb, p, p.lerp(mouth * RADIUS * 0.75, 0.3) + d * 0.1, 0.1, Color("4d2ad8"))
		last = p


func _process(delta: float) -> void:
	_t += delta
	_animate()


func _animate() -> void:
	_orb.position = Vector3(0, HEIGHT + 0.09 * sin(_t * 0.9), -0.35)
	_orb.rotation_degrees = Vector3(3.0 * sin(_t * 0.6), 9.0 * sin(_t * 0.33), 5.0 * sin(_t * 0.47))
	for i in _shards.size():
		var s: Array = SHARDS[i]
		var a := deg_to_rad(float(s[0]) + 7.0 * sin(_t * 0.4 + i))
		_shards[i].position = Vector3(cos(a) * float(s[1]), float(s[2]) + 0.13 * sin(_t * 1.1 + i * 1.7), sin(a) * float(s[1]) * 0.8)
		_shards[i].rotation = Vector3(0.12 * sin(_t * 0.7 + i), 0.0, deg_to_rad(float(s[5]) + 5.0 * sin(_t * 0.8 + i)))
		_shards[i].rotate_object_local(Vector3.UP, _t * 0.5 + i)
	_light.light_energy = 2.9 + 0.35 * sin(_t * 1.5)
