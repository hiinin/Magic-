extends "res://entities/vendors/sculpt.gd"
## Tudo que é parado no lobby: a bacia da Fonte e os cantos dos vendedores.
## furnish() devolve um nó só, já com as colisões.

const LIQUID := preload("res://shaders/hub_liquid.gdshader")
const DECAL := preload("res://shaders/hub_decal.gdshader")
const WINDOW := preload("res://shaders/hub_window.gdshader")

const STONE := Color("4b4a58")
const STONE_DARK := Color("2f2e3a")
const STONE_LIGHT := Color("6d6b7c")
const LEAF := Color("25493a")
const LEAF_LIGHT := Color("3f7a58")
const FLOWER := Color("6a4cd8")

const FOUNTAIN := Vector3(0, 0, -1.0)
const FOUNTAIN_R := 2.95

var _body: StaticBody3D
var _rng := RandomNumberGenerator.new()


static func furnish() -> Node3D:
	var b := new()
	b._rng.seed = 11
	var root := Node3D.new()
	root.name = "Props"
	b._body = StaticBody3D.new()
	b._body.name = "PropCollision"
	root.add_child(b._body)
	b._fountain(b._spot(root, "Fonte", FOUNTAIN))
	b._pawn_corner(b._spot(root, "CantoPenhorista", Vector3(0, 0, -8.6)))
	b._apothecary_corner(b._spot(root, "CantoBoticaria", Vector3(9.2, 0, -5.6)))
	b._forge(b._spot(root, "Forja", Vector3(-9.8, 0, -6.6)))
	b._casino(b._spot(root, "MesaCrupie", Vector3(10.2, 0, 3.4)))
	b._library(b._spot(root, "Biblioteca", Vector3(-10.2, 0, 3.4)))
	b._braziers(root)
	merge(root)
	return root


func _spot(root: Node3D, id: String, pos: Vector3) -> Node3D:
	var n := _joint(root, pos)
	n.name = id
	return n


# ---------------------------------------------------------------- peças comuns

func _block(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 3.0, size.z)
	cs.shape = shape
	cs.position = parent.position + Vector3(pos.x, 1.5, pos.z)
	_body.add_child(cs)


func _round_block(parent: Node3D, pos: Vector3, radius: float) -> void:
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 3.0
	cs.shape = shape
	cs.position = parent.position + Vector3(pos.x, 1.5, pos.z)
	_body.add_child(cs)


## Superfície plana recortada (água, lava).
func _pool(parent: Node3D, outline: PackedVector2Array, y: float, mode: int, radius: float, colors: Array, energy := 1.5) -> void:
	var idx := Geometry2D.triangulate_polygon(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(outline[i].x, y, outline[i].y))
	_liquid(parent, st.commit(), mode, radius, colors, energy)


func _liquid(parent: Node3D, mesh: Mesh, mode: int, radius: float, colors: Array, energy: float) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = LIQUID
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("center", parent.position)
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("deep", colors[0])
	mat.set_shader_parameter("mid", colors[1])
	mat.set_shader_parameter("bright", colors[2])
	mat.set_shader_parameter("energy", energy)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Desenho no chão (tapete ou círculo), em volta de `at`.
static func decal(parent: Node3D, world: Vector3, at: Vector3, size: Vector2, mode: int, colors: Dictionary) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = DECAL
	mat.render_priority = -30
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("center", world + at)
	mat.set_shader_parameter("size", size)
	for id: String in colors:
		mat.set_shader_parameter(id, colors[id])
	var plane := PlaneMesh.new()
	plane.size = size * 2.1
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at + Vector3.UP * 0.012
	parent.add_child(mi)


func _column(parent: Node3D, at: Vector3, height: float, radius: float) -> void:
	_tube(parent, [at, at + Vector3(0, 0.16, 0)], [radius * 1.35, radius * 1.2], STONE_DARK, 8)
	_tube(parent, [at + Vector3(0, 0.16, 0), at + Vector3(0, height - 0.18, 0)], [radius * 0.85, radius * 0.78], STONE, 8)
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(cos(a), 0, sin(a)) * radius * 0.82
		_tube(parent, [at + out + Vector3(0, 0.2, 0), at + out * 0.95 + Vector3(0, height - 0.2, 0)], [0.028, 0.028], INK, 4)
	_tube(parent, [at + Vector3(0, height - 0.2, 0), at + Vector3(0, height, 0)], [radius * 1.1, radius * 1.3], STONE_LIGHT, 8)
	_tube(parent, [at + Vector3(0, height, 0), at + Vector3(0, height + 0.04, 0)], [radius * 0.95, radius * 0.9], STONE_DARK, 8)


func _brazier(parent: Node3D, at: Vector3, power := 1.0) -> void:
	var first := parent.get_child_count()
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		_tube(parent, [at + out * 0.3, at + out * 0.13 + Vector3(0, 0.4, 0), at + out * 0.3 + Vector3(0, 0.72, 0)], [0.03, 0.035, 0.03], IRON)
	_tube(parent, [at + Vector3(0, 0.46, 0), at + Vector3(0, 0.7, 0)], [0.14, 0.34], IRON_LIGHT, 8)
	_tube(parent, [at + Vector3(0, 0.7, 0), at + Vector3(0, 0.73, 0)], [0.27, 0.24], Color("ff8a2a"), 8, 1.8)
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		_spike(parent, at + out * 0.3 + Vector3(0, 0.66, 0), at + out * 0.42 + Vector3(0, 0.9, 0), 0.04, IRON_LIGHT)
	# a luz fica dentro da bacia: sem isto o ferro cobre o chão de sombra
	for i in range(first, parent.get_child_count()):
		(parent.get_child(i) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame(parent, at + Vector3(0, 1.12, 0), Vector2(0.62, 0.95))
	_flame(parent, at + Vector3(0.13, 0.98, 0.08), Vector2(0.34, 0.55))
	glow_light(parent, at + Vector3(0, 1.35, 0.25), Color("ff8c3e"), 2.6 * power, 6.0, true)


func _barrel(parent: Node3D, at: Vector3, size := 1.0) -> void:
	_tube(parent, [at, at + Vector3(0, 0.32, 0) * size, at + Vector3(0, 0.64, 0) * size], [0.24 * size, 0.3 * size, 0.24 * size], WOOD, 9)
	for y: float in [0.12, 0.5]:
		_tube(parent, [at + Vector3(0, y, 0) * size, at + Vector3(0, y + 0.07, 0) * size], [0.295 * size, 0.3 * size], IRON, 9)


func _books(parent: Node3D, at: Vector3, count: int) -> void:
	var covers := [Color("6b2420"), Color("2f4a7a"), Color("5a4a2a"), Color("3f2a5e"), Color("2c5a48")]
	var y := 0.0
	for i in count:
		var thick := _rng.randf_range(0.07, 0.13)
		var turn := Vector3(0, _rng.randf_range(-35, 35), 0)
		_crate(parent, Vector3(0.42, thick, 0.3), at + Vector3(0, y + thick * 0.5, 0), covers[_rng.randi() % 5], turn)
		_crate(parent, Vector3(0.39, thick * 0.6, 0.315), at + Vector3(0, y + thick * 0.5, 0), Color("cdbf98"), turn)
		y += thick


## Touceira de hera: folhas em losango, algumas mais claras.
func _ivy(parent: Node3D, from: Vector3, to: Vector3, count: int, spread := 0.28) -> void:
	for i in count:
		var p := from.lerp(to, _rng.randf()) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(0, 0.6)) * spread
		var col := LEAF_LIGHT if _rng.randf() > 0.7 else (LEAF if _rng.randf() > 0.35 else LEAF.darkened(0.4))
		_crate(parent, Vector3.ONE * _rng.randf_range(0.1, 0.17) * Vector3(1, 1, 0.4), p, col,
				Vector3(-30, _rng.randf_range(-40, 40), _rng.randf_range(20, 70)))


## Cesto pendurado com flores roxas.
func _flowers(parent: Node3D, at: Vector3) -> void:
	_tube(parent, [at, at + Vector3(0, 0.2, 0)], [0.16, 0.28], WOOD, 8)
	for i in 3:
		var a := TAU * i / 3.0
		_tube(parent, [at + Vector3(cos(a) * 0.26, 0.2, sin(a) * 0.26), at + Vector3(0, 1.0, 0)], [0.012, 0.012], IRON_LIGHT, 3)
	for i in 16:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * 0.34
		_ball(parent, at + Vector3(cos(a) * d, 0.26 + 0.1 * (0.34 - d) / 0.34, sin(a) * d), 0.075,
				FLOWER if i % 3 else FLOWER.lightened(0.3), Vector3.ONE, 0.25)
	_ivy(parent, at + Vector3(0.15, 0.1, 0.2), at + Vector3(0.2, -0.35, 0.22), 7, 0.08)


# ---------------------------------------------------------------- a Fonte

func _fountain(r: Node3D) -> void:
	# ponto do octógono; o lado 1 (entre 67,5 e 112,5 graus) olha para a câmera
	var corner := func(i: int, radius: float, y: float) -> Vector3:
		var a := deg_to_rad(22.5 + 45.0 * i)
		return Vector3(cos(a) * radius, y, sin(a) * radius)
	var outline := PackedVector2Array()
	for i in 8:
		var c: Vector3 = corner.call(i, FOUNTAIN_R - 0.2, 0.0)
		outline.append(Vector2(c.x, c.z))
	_pool(r, outline, 0.07, 0, FOUNTAIN_R - 0.3, [Color("060b2a"), Color("102a8c"), Color("2a63ff")], 1.35)
	for i in 8:
		var a: Vector3 = corner.call(i, FOUNTAIN_R, 0.0)
		var b: Vector3 = corner.call(i + 1, FOUNTAIN_R, 0.0)
		var front := i == 1
		var mid := (a + b) * 0.5
		var turn := Vector3(0, -rad_to_deg(atan2(b.z - a.z, b.x - a.x)), 0)
		var length := a.distance_to(b)
		var high := 0.26 if front else 0.44
		_crate(r, Vector3(length, high, 0.36), mid + Vector3(0, high * 0.5, 0), STONE, turn)
		_crate(r, Vector3(length + 0.12, 0.08, 0.46), mid + Vector3(0, high, 0), STONE_LIGHT, turn)
		var along := (b - a) / length
		for k in 4:  # juntas da pedra
			_crate(r, Vector3(0.04, high - 0.06, 0.39), a + along * length * (k + 0.6) / 4.2 + Vector3(0, high * 0.5 - 0.02, 0), INK, turn)
		if front:
			continue
		# grade de ferro com pontas
		var posts := 7
		for k in posts:
			var at := a + along * length * (k + 0.5) / posts + Vector3(0, high, 0)
			_tube(r, [at, at + Vector3(0, 0.5, 0)], [0.036, 0.028], IRON, 5)
			_ball(r, at + Vector3(0, 0.5, 0), 0.06, IRON_LIGHT)
			_spike(r, at + Vector3(0, 0.5, 0), at + Vector3(0, 0.74, 0), 0.05, IRON_LIGHT)
		for y: float in [0.14, 0.4]:
			_tube(r, [a + Vector3(0, high + y, 0), b + Vector3(0, high + y, 0)], [0.03, 0.03], IRON, 4)
	for i in [1, 2]:
		_column(r, corner.call(i, FOUNTAIN_R + 0.05, 0.0), 1.0, 0.36)
	# degrau da entrada
	_crate(r, Vector3(2.0, 0.1, 0.62), Vector3(0, 0.05, FOUNTAIN_R * 0.924 + 0.46), STONE_LIGHT.darkened(0.1))
	_crate(r, Vector3(2.5, 0.05, 1.0), Vector3(0, 0.025, FOUNTAIN_R * 0.924 + 0.62), STONE_DARK)
	# pedras que caíram na água
	for t: Array in [[-1.7, -0.6, 0.38], [-1.25, 0.25, 0.27], [-1.95, 0.6, 0.3], [-0.7, 1.35, 0.24], [1.75, -1.0, 0.3], [1.95, 0.9, 0.2]]:
		_tube(r, [Vector3(t[0], 0.0, t[1]), Vector3(t[0] + 0.05, t[2], t[1])], [t[2], t[2] * 0.6], STONE_DARK, 6)
	_round_block(r, Vector3.ZERO, FOUNTAIN_R + 0.12)
	glow_light(r, Vector3(0, 0.9, 1.2), Color("3a6aff"), 1.7, 5.0)


# ---------------------------------------------------------------- penhorista

func _pawn_corner(r: Node3D) -> void:
	# pano no chão com o que ele penhorou
	decal(r, r.position, Vector3(0, 0, 1.35), Vector2(2.1, 0.95), 1, {base = Color("b8893a"), shade = Color("7a2620"),
			glow = Color("9a5a24")})
	var wares := [[-1.45, 1.3], [-0.95, 1.75], [-0.35, 1.5], [0.35, 1.8], [0.95, 1.45], [1.45, 1.6]]
	for i in wares.size():
		var at := Vector3(wares[i][0], 0.02, wares[i][1])
		match i:
			0:
				_crate(r, Vector3(0.42, 0.24, 0.3), at + Vector3(0, 0.12, 0), WOOD, Vector3(0, 15, 0))
				_crate(r, Vector3(0.44, 0.06, 0.32), at + Vector3(0, 0.22, 0), BRASS, Vector3(0, 15, 0))
			1:
				_ball(r, at + Vector3(0, 0.1, 0), 0.1, BONE)
				for x: float in [-0.04, 0.04]:
					_ball(r, at + Vector3(x, 0.12, 0.085), 0.026, INK)
			2:
				_tube(r, [at, at + Vector3(0, 0.08, 0), at + Vector3(0, 0.2, 0)], [0.07, 0.03, 0.1], BRASS, 8, 0.2)
			3:
				_tube(r, [at + Vector3(-0.2, 0.05, 0.03), at + Vector3(0.25, 0.05, -0.08)], [0.03, 0.03], IRON_LIGHT)
				_tube(r, [at + Vector3(-0.08, 0.05, 0.12), at + Vector3(-0.12, 0.05, -0.1)], [0.022, 0.022], BRASS)
			4:
				_crystal(r, at, at + Vector3(0.05, 0.42, 0), 0.08)
			5:
				_ball(r, at + Vector3(0, 0.13, 0), 0.12, Color("59c0ff"), Vector3.ONE, 0.7)
				_tube(r, [at, at + Vector3(0, 0.06, 0)], [0.12, 0.08], BRASS_DARK, 8)
	for t: Array in [[-2.5, -0.9, 1.15], [-2.1, -1.6, 1.0], [2.6, -0.8, 1.1]]:
		_barrel(r, Vector3(t[0], 0, t[1]), t[2])
		_round_block(r, Vector3(t[0], 0, t[1]), 0.34)
	_crate(r, Vector3(0.8, 0.7, 0.7), Vector3(2.0, 0.35, -1.6), WOOD, Vector3(0, 12, 0))
	_crate(r, Vector3(0.84, 0.08, 0.74), Vector3(2.0, 0.6, -1.6), WOOD_DARK, Vector3(0, 12, 0))
	_crate(r, Vector3(0.55, 0.45, 0.5), Vector3(1.95, 0.95, -1.6), Color("6e4a2c"), Vector3(0, -18, 0))
	_block(r, Vector3(2.0, 0, -1.6), Vector3(0.9, 0, 0.8))
	_candle(r, Vector3(-2.5, 0.74, -0.9), 0.2)
	_candle(r, Vector3(2.6, 0.7, -0.75), 0.16)


# ---------------------------------------------------------------- boticária

func _apothecary_corner(r: Node3D) -> void:
	decal(r, r.position, Vector3(-0.9, 0, 0.6), Vector2(2.4, 1.75), 1, {base = Color("8a86d8"), shade = Color("33276e"),
			glow = Color("3f5f9c")})
	# fachada com três vitrais ogivais
	var z := -3.55
	var tall := 3.1
	for i in 3:
		var x := -1.9 + i * 1.9
		var high := tall + (0.45 if i == 1 else 0.0)
		var quad := QuadMesh.new()
		quad.size = Vector2(1.3, high - 0.35)
		var mat := ShaderMaterial.new()
		mat.shader = WINDOW
		mat.set_shader_parameter("seed", i * 7.0)
		quad.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.position = Vector3(x, 0.45 + (high - 0.35) * 0.5, z + 0.12)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(mi)
		_crate(r, Vector3(1.5, high + 0.3, 0.14), Vector3(x, high * 0.5 + 0.15, z), INK)
		_crate(r, Vector3(1.56, 0.42, 0.5), Vector3(x, 0.21, z + 0.12), STONE)
		_crate(r, Vector3(1.66, 0.09, 0.6), Vector3(x, 0.44, z + 0.14), STONE_LIGHT)
		# moldura em ponta
		for s: float in [-1.0, 1.0]:
			for k in 5:
				_crate(r, Vector3(0.2, high * 0.145, 0.32), Vector3(x + 0.74 * s, 0.6 + k * high * 0.15, z + 0.12), STONE if k % 2 else STONE_LIGHT)
			_tube(r, [Vector3(x + 0.74 * s, high * 0.8, z + 0.14), Vector3(x + 0.52 * s, high * 0.97, z + 0.14), Vector3(x, high + 0.28, z + 0.14)],
					[0.13, 0.13, 0.12], STONE_LIGHT, 5)
		_beam(r, Vector3(x, high * 0.78, z + 0.2), 0.62, Vector3(-1.5, 0, 3.3), i * 3.0)
	for x: float in [-2.85, -0.95, 0.95, 2.85]:
		_tube(r, [Vector3(x, 0, z + 0.2), Vector3(x, tall + 0.1, z + 0.2)], [0.2, 0.15], STONE_DARK, 6)
		_spike(r, Vector3(x, tall + 0.1, z + 0.2), Vector3(x, tall + 0.75, z + 0.2), 0.17, STONE)
	_ivy(r, Vector3(-3.3, 0.5, z + 0.3), Vector3(-2.7, 3.2, z + 0.25), 46, 0.3)
	_ivy(r, Vector3(1.0, 2.6, z + 0.3), Vector3(3.2, 3.5, z + 0.3), 46, 0.3)
	_ivy(r, Vector3(2.9, 0.4, z + 0.3), Vector3(3.2, 2.8, z + 0.3), 36, 0.28)
	_ivy(r, Vector3(-0.95, 0.4, z + 0.42), Vector3(-0.9, 1.5, z + 0.36), 14, 0.16)
	_block(r, Vector3(0, 0, z + 0.05), Vector3(6.4, 0, 0.8))
	_flowers(r, Vector3(-3.2, 1.7, z + 0.9))
	_flowers(r, Vector3(3.0, 1.1, -1.9))
	glow_light(r, Vector3(-0.4, 2.0, -1.4), Color("4a7aff"), 2.4, 6.0)
	sparkles(r, Vector3(-0.8, 1.2, -1.6), Vector3(1.9, 0.9, 1.0), [Color("9ab8ff")], 16, 0.05, 4.0, 0.12)

	# bancada em L com o pano aceso
	for t: Array in [[Vector3(1.75, 0, -1.7), Vector3(1.9, 0.72, 0.8), 0.0], [Vector3(2.5, 0, -0.45), Vector3(0.8, 0.72, 1.9), 0.0]]:
		var at: Vector3 = t[0]
		var size: Vector3 = t[1]
		_crate(r, Vector3(size.x, 0.1, size.z), at + Vector3(0, size.y, 0), Color("7a5636"))
		_crate(r, Vector3(size.x - 0.12, size.y, size.z - 0.12), at + Vector3(0, size.y * 0.5 - 0.03, 0), WOOD_DARK)
		_block(r, at, size)
	_crate(r, Vector3(0.95, 0.04, 0.86), Vector3(1.75, 0.79, -1.7), Color("b9a2f0"), Vector3.ZERO, 0.35)
	_slab(r, [Vector2(-0.47, 0.0), Vector2(0.47, 0.0), Vector2(0.42, -0.5), Vector2(0.2, -0.4), Vector2(0.0, -0.58), Vector2(-0.25, -0.42),
			Vector2(-0.45, -0.52)], 0.04, Color("8a6ad8"), Vector3(1.75, 0.79, -1.27))
	# alambique: esfera, bico torto, frasco verde
	var y := 0.8
	_ball(r, Vector3(1.55, y + 0.24, -1.85), 0.19, Color("4a63c8"), Vector3.ONE, 0.45)
	_tube(r, [Vector3(1.55, y + 0.4, -1.85), Vector3(1.6, y + 0.62, -1.82), Vector3(1.85, y + 0.55, -1.7), Vector3(2.08, y + 0.28, -1.6)],
			[0.06, 0.045, 0.035, 0.03], Color("a9c4e8"), 6, 0.25)
	_ball(r, Vector3(2.12, y + 0.15, -1.58), 0.13, Color("3fe08a"), Vector3.ONE, 0.9)
	_ball(r, Vector3(1.2, y + 0.12, -1.55), 0.11, Color("ff4a3a"), Vector3(1, 1.2, 1), 0.9)
	for i in 3:
		_tube(r, [Vector3(1.55 + 0.16 * cos(i * 2.1), y, -1.85 + 0.16 * sin(i * 2.1)), Vector3(1.55, y + 0.16, -1.85)], [0.018, 0.018], IRON_LIGHT, 4)
	# suporte de tubos de ensaio
	for x: float in [2.3, 2.75]:
		_tube(r, [Vector3(x, y, -0.75), Vector3(x, y + 0.4, -0.75)], [0.022, 0.022], IRON_LIGHT, 4)
	_tube(r, [Vector3(2.25, y + 0.3, -0.75), Vector3(2.8, y + 0.3, -0.75)], [0.02, 0.02], IRON_LIGHT, 4)
	for i in 4:
		_tube(r, [Vector3(2.35 + i * 0.115, y + 0.06, -0.74), Vector3(2.35 + i * 0.115, y + 0.36, -0.74)], [0.038, 0.038],
				[Color("59c0ff"), Color("ff6ad0"), Color("ffcf4a"), Color("59e0a0")][i], 5, 0.7)
	_tube(r, [Vector3(2.5, y, 0.0), Vector3(2.5, y + 0.14, 0.0)], [0.12, 0.2], STONE_LIGHT, 8)
	_ball(r, Vector3(2.5, y + 0.11, 0.0), 0.15, Color("e8762a"), Vector3(1, 0.5, 1), 0.7)
	_tube(r, [Vector3(2.55, y + 0.12, 0.02), Vector3(2.75, y + 0.36, -0.1)], [0.03, 0.04], BONE)
	_books(r, Vector3(2.35, y, 0.35), 3)
	_candle(r, Vector3(2.72, y, 0.3), 0.18)


## Facho de luz que sai da janela em `from` e bate no chão em from + slant.
func _beam(parent: Node3D, from: Vector3, half: float, slant: Vector3, seed_: float) -> void:
	var to := Vector3(from.x, 0.05, from.z) + slant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [[from + Vector3(-half, 0, 0), Vector2(0, 0)], [from + Vector3(half, 0, 0), Vector2(1, 0)],
			[to + Vector3(half * 1.5, 0, 0), Vector2(1, 1)], [to + Vector3(-half * 1.5, 0, 0), Vector2(0, 1)]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(pts[i][1])
		st.add_vertex(pts[i][0])
	var mat := ShaderMaterial.new()
	mat.shader = WINDOW
	mat.set_shader_parameter("mode", 1)
	mat.set_shader_parameter("color", Color("4f86ff"))
	mat.set_shader_parameter("seed", seed_)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ---------------------------------------------------------------- forja

func _forge(r: Node3D) -> void:
	var outline := PackedVector2Array()
	for i in 26:
		var a := TAU * i / 26.0
		var k := 1.0 + 0.07 * sin(a * 5.0 + 1.0) + 0.05 * sin(a * 9.0)
		outline.append(Vector2(cos(a) * 3.9 * k, sin(a) * 2.55 * k - 0.25))
	var lava := [Color("1a0e2a"), Color("35205a"), Color("e8480e")]
	_pool(r, outline, 0.02, 1, 3.5, lava, 1.25)
	# beira de pedra
	for i in 26:
		var p := outline[i]
		if p.y < -1.3 or (p.y > 0.0 and absf(p.x - 0.9) < 1.25):  # fundo e península
			continue
		var size := _rng.randf_range(0.42, 0.62)
		var at := Vector3(p.x * 1.03, 0.1, p.y * 1.03)
		_crate(r, Vector3(size * 1.25, _rng.randf_range(0.22, 0.4), size), at, [STONE, STONE_DARK, STONE_LIGHT.darkened(0.2)][i % 3],
				Vector3(0, _rng.randf_range(-30, 30), _rng.randf_range(-6, 6)))
		_block(r, at, Vector3(size * 1.1, 0, size * 0.9))
	# colunas de basalto e quedas de lava no fundo
	for i in 34:
		var x := -4.5 + i * 0.27
		var back := -2.75 + 0.35 * absf(x) * 0.35
		if absf(x + 2.4) < 0.42 or absf(x - 2.3) < 0.5:
			continue
		var h := 1.5 + 1.1 * absf(sin(i * 2.7)) + (0.5 if absf(x) > 3.2 else 0.0)
		_tube(r, [Vector3(x, 0, back - 0.2 * (i % 2)), Vector3(x + 0.04, h, back - 0.2 * (i % 2))], [0.22, 0.2], [Color("2a2530"), Color("382f3a"), INK][i % 3], 6)
	for x: float in [-2.4, 2.3]:
		var fall := QuadMesh.new()
		fall.size = Vector2(0.95, 2.5)
		var mi := _liquid(r, fall, 2, 3.0, [Color("b82c0a"), Color("ff6414"), Color("ffc040")], 1.35)
		mi.position = Vector3(x, 1.2, -2.35)
		glow_light(r, Vector3(x, 1.1, -1.4), Color("ff7a2a"), 2.0, 4.5)
	# península com a bigorna, na frente do ferreiro
	_blob(r, func(d: Vector3) -> Array:
		return [Vector3(0.9, 0.0, 2.15) + Vector3(d.x * 1.15, maxf(d.y, 0.0) * 0.24, d.z * 0.8) * (1.0 + 0.16 * _noise(d, 2.0)), 0],
		[Color("4a3a3a")], 6, 14)
	_block(r, Vector3(0.9, 0, 2.1), Vector3(1.9, 0, 1.2))
	var anvil := Vector3(0.8, 0.18, 1.75)
	_crate(r, Vector3(0.62, 0.16, 0.42), anvil + Vector3(0, 0.08, 0), IRON)
	_crate(r, Vector3(0.34, 0.3, 0.28), anvil + Vector3(0, 0.3, 0), IRON.darkened(0.2))
	_crate(r, Vector3(0.95, 0.24, 0.42), anvil + Vector3(0, 0.55, 0), IRON_LIGHT)
	_tube(r, [anvil + Vector3(0.45, 0.57, 0), anvil + Vector3(0.88, 0.62, 0)], [0.16, 0.02], IRON_LIGHT)
	# lâmina em brasa na bigorna
	_crate(r, Vector3(1.15, 0.05, 0.13), anvil + Vector3(-0.12, 0.7, 0.05), Color("ff9a2a"), Vector3(0, 8, 0), 2.0)
	_crate(r, Vector3(0.7, 0.055, 0.07), anvil + Vector3(-0.2, 0.7, 0.06), Color("ffe08a"), Vector3(0, 8, 0), 2.2)
	# pedestais que boiam, com as peças prontas
	for t: Array in [[-2.55, 0.75, 0], [3.0, -0.1, 1]]:
		var at := Vector3(t[0], 0, t[1])
		_tube(r, [at, at + Vector3(0, 0.34, 0)], [0.5, 0.46], IRON, 10)
		_tube(r, [at + Vector3(0, 0.34, 0), at + Vector3(0, 0.37, 0)], [0.38, 0.36], BRASS_DARK, 10)
		_tube(r, [at + Vector3(0, 0.37, 0), at + Vector3(0, 0.39, 0)], [0.24, 0.22], Color("59a0ff"), 10, 0.9)
		var item := _joint(r, at + Vector3(0, 1.15, 0))
		item.scale = Vector3.ONE * 1.5
		if t[2] == 0:  # cajado de cristal
			_tube(item, [Vector3(-0.1, -0.42, 0), Vector3(0.0, 0.1, 0), Vector3(0.05, 0.3, 0)], [0.035, 0.035, 0.05], WOOD)
			_gem(_joint(item, Vector3(0.07, 0.46, 0)), 0.13, 0.24, 0.16, [Color("8a5cff"), Color("d8b8ff")], 0.9)
		else:  # foice
			_tube(item, [Vector3(0.12, -0.5, 0), Vector3(0.0, 0.4, 0)], [0.03, 0.035], WOOD)
			_slab(item, [Vector2(-0.05, 0.42), Vector2(0.12, 0.44), Vector2(-0.2, 0.52), Vector2(-0.62, 0.3), Vector2(-0.3, 0.38)], 0.05,
					Color("c8b8ff"))
		glow_light(r, at + Vector3(0, 0.9, 0.5), Color("5a8aff"), 1.0, 2.2)
	# lâminas cravadas esfriando
	for t: Array in [[-3.5, -1.7, 12.0], [-1.4, -2.2, -9.0], [3.55, -1.6, -14.0]]:
		var blade := _joint(r, Vector3(t[0], 0.2, t[1]))
		blade.rotation_degrees.z = t[2]
		_crate(blade, Vector3(0.15, 1.1, 0.05), Vector3(0, 0.75, 0), Color("ff6a1f"), Vector3.ZERO, 1.6)
		_crate(blade, Vector3(0.07, 1.0, 0.06), Vector3(0, 0.7, 0), Color("ffc04a"), Vector3.ZERO, 1.8)
		_crate(blade, Vector3(0.5, 0.09, 0.1), Vector3(0, 1.32, 0), Color("c8281a"), Vector3.ZERO, 0.9)
		_tube(blade, [Vector3(0, 1.32, 0), Vector3(0, 1.62, 0)], [0.04, 0.05], Color("c8281a"), 6, 0.9)
	glow_light(r, Vector3(-1.6, 0.9, 1.2), Color("ff7a2a"), 1.8, 5.0)
	glow_light(r, Vector3(2.4, 0.9, 1.4), Color("ff7a2a"), 1.5, 4.5)
	sparkles(r, Vector3(0, 0.6, -0.2), Vector3(3.3, 0.3, 1.8), [Color("ffb03a"), Color("ff6a1f")], 26, 0.055, 2.4, 0.9)


# ---------------------------------------------------------------- crupiê

func _casino(r: Node3D) -> void:
	decal(r, r.position, Vector3(0, 0, 0.55), Vector2(2.7, 1.9), 1, {base = Color("c8963a"), shade = Color("5c1822"),
			glow = Color("8a2430")})
	# mesa em meia-lua, a parte reta do lado dele
	var table := _spot(r, "Mesa", Vector3(0, 0, 0.55))
	var felt := PackedVector2Array()
	var rim := PackedVector2Array()
	for i in 15:
		var a := PI * i / 14.0
		felt.append(Vector2(cos(a) * 1.5, sin(a) * 1.02))
		rim.append(Vector2(cos(a) * 1.66, sin(a) * 1.18))
	for t: Array in [[rim, 0.62, 0.14, Color("6e3a22")], [felt, 0.77, 0.03, Color("1f5a44")]]:
		_plate(table, t[0], t[1], t[2], t[3])
	for i in 15:  # friso de latão
		if i < 14:
			_tube(table, [Vector3(rim[i].x, 0.77, rim[i].y), Vector3(rim[i + 1].x, 0.77, rim[i + 1].y)], [0.035, 0.035], BRASS, 4, 0.1)
	for x: float in [-1.1, 0.0, 1.1]:
		_tube(table, [Vector3(x, 0, 0.75 - absf(x) * 0.35), Vector3(x, 0.62, 0.65 - absf(x) * 0.35)], [0.12, 0.08], WOOD_DARK, 6)
	# roda, fichas, cartas e dados
	var wheel := Vector3(-0.72, 0.8, 0.42)
	_tube(table, [wheel, wheel + Vector3(0, 0.06, 0)], [0.36, 0.34], Color("4a2418"), 14)
	for i in 12:
		var a := TAU * i / 12.0
		_crate(table, Vector3(0.12, 0.03, 0.11), wheel + Vector3(cos(a) * 0.25, 0.075, sin(a) * 0.25), Color("c8202a") if i % 2 else INK,
				Vector3(0, -rad_to_deg(a), 0), 0.25)
	_tube(table, [wheel + Vector3(0, 0.06, 0), wheel + Vector3(0, 0.22, 0)], [0.09, 0.02], BRASS, 6, 0.3)
	for t: Array in [[0.3, 0.6, 5, "d8323a"], [0.48, 0.72, 3, "e8dcb8"], [0.95, 0.4, 7, "7a4cf0"], [1.1, 0.56, 4, "ffc83a"], [0.12, 0.78, 2, "3fd08a"]]:
		for k: int in t[2]:
			var at := Vector3(t[0] + 0.008 * (k % 2), 0.8 + k * 0.045, t[1])
			_tube(table, [at, at + Vector3(0, 0.036, 0)], [0.085, 0.085], Color(t[3]) if k % 2 == 0 else Color(t[3]).darkened(0.3), 8, 0.15)
	for i in 3:
		_crate(table, Vector3(0.17, 0.012, 0.25), Vector3(0.3 + i * 0.2, 0.8, 0.22), Color("efe6d0"), Vector3(0, -14 + i * 13, 0), 0.15)
		_crate(table, Vector3(0.06, 0.016, 0.06), Vector3(0.3 + i * 0.2, 0.801, 0.22), Color("c8202a") if i % 2 == 0 else INK, Vector3(0, 45, 0))
	_block(table, r.position + Vector3(0, 0, 0.5), Vector3(3.2, 0, 1.1))
	# dados gigantes que servem de banco
	for t: Array in [[-2.15, 1.75, 24.0, "e8dfc8"], [2.0, 2.0, -18.0, "8e2230"]]:
		var die := _joint(r, Vector3(t[0], 0.28, t[1]))
		die.rotation_degrees.y = t[2]
		var ivory := Color(t[3])
		_crate(die, Vector3.ONE * 0.56, Vector3.ZERO, ivory)
		var pip := INK if t[2] > 0.0 else Color("efe6d0")
		for p: Vector2 in [Vector2(-0.15, -0.15), Vector2(0.15, 0.15), Vector2(0, 0), Vector2(-0.15, 0.15), Vector2(0.15, -0.15)]:
			_crate(die, Vector3(0.09, 0.02, 0.09), Vector3(p.x, 0.28, p.y), pip)
		for p: Vector2 in [Vector2(-0.14, 0.13), Vector2(0.14, -0.13)]:
			_crate(die, Vector3(0.09, 0.09, 0.02), Vector3(p.x, p.y, 0.28), pip)
		_block(r, Vector3(t[0], 0, t[1]), Vector3(0.6, 0, 0.6))
	# cortina e lanternas vermelhas atrás
	for i in 11:
		var x := -2.2 + i * 0.44
		_tube(r, [Vector3(x, 0, -2.0 + 0.09 * (i % 2)), Vector3(x, 1.9, -2.0 + 0.05 * (i % 2))], [0.27, 0.2], [Color("6e1a26"), Color("4a1220")][i % 2], 6)
	_tube(r, [Vector3(-2.6, 1.95, -1.95), Vector3(2.6, 1.95, -1.95)], [0.05, 0.05], BRASS)
	for x: float in [-2.6, 2.6]:
		_ball(r, Vector3(x, 1.95, -1.95), 0.11, BRASS)
		_tube(r, [Vector3(x, 0, -1.95), Vector3(x, 1.95, -1.95)], [0.06, 0.045], WOOD_DARK)
	_block(r, Vector3(0, 0, -2.0), Vector3(5.3, 0, 0.5))
	for x: float in [-2.0, 2.0]:
		_chain(r, Vector3(x, 1.95, -1.7), Vector3(x, 1.6, -1.6), IRON)
		_ball(r, Vector3(x, 1.4, -1.58), 0.2, Color("ff4a34"), Vector3(1, 1.1, 1), 1.1)
		_tube(r, [Vector3(x, 1.58, -1.58), Vector3(x, 1.63, -1.58)], [0.12, 0.08], BRASS)
		glow_light(r, Vector3(x, 1.3, -1.0), Color("ff5a40"), 1.8, 4.4)
	glow_light(table, Vector3(0, 1.8, 0.9), Color("ffd08a"), 1.2, 3.0)


## Tampo recortado visto de cima, com a beirada.
func _plate(parent: Node3D, outline: PackedVector2Array, y: float, thick: float, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var top := y + thick
	for i in range(0, idx.size(), 3):
		var tri := [outline[idx[i]], outline[idx[i + 1]], outline[idx[i + 2]]]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0:
			tri.reverse()
		_tri(st, Vector3(tri[0].x, top, tri[0].y), Vector3(tri[1].x, top, tri[1].y), Vector3(tri[2].x, top, tri[2].y))
	var turn := 1.0 if Geometry2D.is_polygon_clockwise(outline) else -1.0
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		if turn > 0.0:
			var swap := a
			a = b
			b = swap
		_tri(st, Vector3(b.x, top, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y))
		_tri(st, Vector3(b.x, top, b.y), Vector3(a.x, y, a.y), Vector3(a.x, top, a.y))
	st.generate_normals()
	_add(parent, st.commit(), col)


# ---------------------------------------------------------------- escriba

func _library(r: Node3D) -> void:
	decal(r, r.position, Vector3(0, 0, 0.5), Vector2(2.3, 1.7), 1, {base = Color("a08a52"), shade = Color("1f3f48"),
			glow = Color("2f6a70")})
	var covers := [Color("7a2a24"), Color("35548a"), Color("6a582e"), Color("4a3270"), Color("31684e"), Color("8a5228")]
	# três estantes
	for s in 3:
		var x := -1.95 + s * 1.95
		var high := 2.0 + (0.4 if s == 1 else 0.0)
		_crate(r, Vector3(1.8, high, 0.4), Vector3(x, high * 0.5, -2.15), WOOD_DARK)
		_crate(r, Vector3(1.92, 0.12, 0.56), Vector3(x, high, -2.12), WOOD)
		for dx: float in [-0.9, 0.9]:
			_crate(r, Vector3(0.1, high, 0.52), Vector3(x + dx, high * 0.5, -2.1), WOOD)
		var shelf := 0.14
		while shelf < high - 0.35:
			_crate(r, Vector3(1.75, 0.06, 0.5), Vector3(x, shelf, -2.1), WOOD)
			var bx := x - 0.8
			while bx < x + 0.72:
				var w := _rng.randf_range(0.07, 0.15)
				var h := _rng.randf_range(0.28, 0.42)
				if _rng.randf() > 0.13:
					_crate(r, Vector3(w, h, 0.3), Vector3(bx + w * 0.5, shelf + 0.03 + h * 0.5, -1.98), covers[_rng.randi() % 6],
							Vector3(0, 0, _rng.randf_range(-3, 8) if _rng.randf() > 0.8 else 0.0))
				bx += w + 0.012
			shelf += 0.52
	_block(r, Vector3(0, 0, -2.1), Vector3(6.0, 0, 0.7))
	_candle(r, Vector3(-2.3, 2.06, -2.0), 0.22, 0.06)
	_candle(r, Vector3(-2.05, 2.06, -2.05), 0.14, 0.055)
	_candle(r, Vector3(2.2, 2.06, -2.0), 0.2, 0.06)
	_books(r, Vector3(1.6, 2.06, -2.05), 4)
	# pilhas no chão
	for t: Array in [[-2.0, 0.2, 6], [-1.55, -0.45, 9], [1.75, -0.6, 7], [2.1, 1.9, 4]]:
		_books(r, Vector3(t[0], 0, t[1]), t[2])
		_round_block(r, Vector3(t[0], 0, t[1]), 0.25)
	for t: Array in [[-2.45, 1.2, 0.3], [-2.25, 1.4, 0.18], [-2.55, 1.5, 0.13], [2.5, -0.1, 0.26], [2.35, 0.1, 0.14]]:
		_candle(r, Vector3(t[0], 0, t[1]), t[2], 0.06)
	# estante de troféus: as conquistas
	_crate(r, Vector3(1.3, 0.5, 0.5), Vector3(1.9, 0.25, 0.75), STONE_DARK)
	_crate(r, Vector3(1.4, 0.08, 0.6), Vector3(1.9, 0.52, 0.75), STONE_LIGHT)
	_block(r, Vector3(1.9, 0, 0.75), Vector3(1.4, 0, 0.6))
	for i in 3:
		var at := Vector3(1.48 + i * 0.42, 0.56, 0.75)
		var gold := i != 1  # a do meio ainda não foi conquistada
		var col := Color("e8b13a") if gold else INK
		_tube(r, [at, at + Vector3(0, 0.05, 0), at + Vector3(0, 0.14, 0)], [0.1, 0.05, 0.03], col, 8, 0.3 if gold else 0.0)
		_tube(r, [at + Vector3(0, 0.14, 0), at + Vector3(0, 0.34, 0)], [0.05, 0.13], col, 8, 0.3 if gold else 0.0)
	glow_light(r, Vector3(-2.0, 1.2, 1.7), Color("ffb060"), 1.6, 4.0)
	glow_light(r, Vector3(1.4, 2.5, -1.0), Color("ffb060"), 1.6, 4.4)


# ---------------------------------------------------------------- braseiros

func _braziers(root: Node3D) -> void:
	var r := _spot(root, "Braseiros", Vector3.ZERO)
	for t: Array in [[-6.1, 4.1, 1.0], [6.1, 4.1, 1.0], [-4.4, -5.6, 0.8], [4.4, -5.6, 0.8]]:
		_brazier(r, Vector3(t[0], 0, t[1]), t[2])
		_round_block(r, Vector3(t[0], 0, t[1]), 0.36)
