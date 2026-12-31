extends "res://entities/vendors/vendor_models.gd"
## Tudo que é parado no lobby: o portão e o canto de cada NPC. furnish() devolve
## um nó só, já com as colisões. A Fonte e a biblioteca da escriba estão prontas
## mas fora do mapa (`_fountain` e `_library`).

const LIQUID := preload("res://shaders/hub_liquid.gdshader")
const DECAL := preload("res://shaders/hub_decal.gdshader")
const WINDOW := preload("res://shaders/hub_window.gdshader")

const STONE := Color("4b4a58")
const STONE_DARK := Color("2f2e3a")
const STONE_LIGHT := Color("6d6b7c")
const LEAF := Color("25493a")
const LEAF_LIGHT := Color("3f7a58")
const LILAC_GEM := Color("7a3fc4")

const Junk := preload("res://systems/map/hub/hub_junk.gd")
const Yard := preload("res://systems/map/hub/hub_yard.gd")
const ForgeWall := preload("res://systems/map/hub/hub_forge_wall.gd")

const FOUNTAIN_R := 2.95
## Recuada: a frente da capela fica um pouco atrás do portão (z -13,3).
const SANCTUARY := Vector3(10.4, 0, -14.2)
## Meio da sala de tralhas; o mercador fica ao fundo dela, em (0, -2.2).
const JUNK_ROOM := Vector3(25.5, 0, -3.5)
## Contorno da capela da deusa; as cinco primeiras arestas têm um vitral.
const APSE := [Vector2(-6.0, 0.2), Vector2(-4.35, -2.66), Vector2(-1.65, -4.55), Vector2(1.65, -4.55), Vector2(4.35, -2.66), Vector2(6.0, 0.2),
		Vector2(6.0, 7.0), Vector2(-6.0, 7.0)]
## A capela tem dois andares de vitrais: altura do vitral e da parede em cada um.
const STOREYS := [[3.5, 4.45], [3.9, 5.0]]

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
	b._gate(b._spot(root, "Portao", Vector3(0, 0, -13.3)))
	b._forge(b._spot(root, "Forja", Vector3(-10.4, 0, -10.2)))
	b._sanctuary(b._spot(root, "Santuario", SANCTUARY))
	b._pawn_corner(b._spot(root, "CantoMercador", JUNK_ROOM + Vector3(0, 0, -2.0)))
	b._corridor(b._spot(root, "Corredor", Vector3(-18.0, 0, 1.0)))
	b._dungeon(b._spot(root, "Calabouco", Vector3(-28.0, 0, 1.0)))
	var room := b._spot(root, "Bagunca", JUNK_ROOM)
	for t: Array in Junk.new().fill(room):
		b._round_block(room, t[0], t[1])
	var yard := b._spot(root, "Treino", Vector3.ZERO)
	for t: Array in Yard.new().fill(yard):
		b._round_block(yard, t[0], t[1])
	b._moonlight(yard)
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
	decal(r, r.position, Vector3(0, 0, 1.35), Vector2(2.1, 0.95), 1, {base = Color("a8743e"), shade = Color("4a1e3a"),
			glow = Color("8a4a5c")})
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
	glow_light(r, Vector3(0.2, 1.7, 1.7), Color("ffd48a"), 1.7, 4.5)


# ---------------------------------------------------------------- portão
# Onde a partida vai começar. As folhas, que abrem, são do start_gate.gd.

func _gate(r: Node3D) -> void:
	var wide := 1.75
	var spring := 2.1  # altura em que o arco começa
	# dois arcos de pedra, um dentro do outro
	for t: Array in [[wide + 0.2, 0.4, 0.5, 11, 0.1], [wide + 0.68, 0.56, 0.85, 13, -0.08]]:
		var radius: float = t[0]
		for i: int in t[3]:
			var a := PI * (i + 0.5) / float(t[3])
			var tone := STONE_LIGHT if i % 2 == 0 else STONE
			_crate(r, Vector3(PI * radius * 1.08 / float(t[3]) - 0.05, t[1], t[2]), Vector3(cos(a) * radius, spring + sin(a) * radius * 1.12, t[4]), tone,
					Vector3(0, 0, rad_to_deg(a) - 90.0))
		for s: float in [-1.0, 1.0]:
			for k in 4:
				_crate(r, Vector3(float(t[1]) + 0.06 * (k % 2), 0.48, t[2]), Vector3(radius * s, 0.26 + k * 0.53, t[4]), STONE if k % 2 == 0 else STONE_LIGHT.darkened(0.15))
	# runas no arco e o cristal na chave
	for i in 9:
		var a := PI * (i + 1.0) / 10.0
		if i == 4:
			continue
		_crate(r, Vector3(0.07, 0.22, 0.05), Vector3(cos(a) * 2.42, spring + sin(a) * 2.7, 0.37), Color("8f6cff"), Vector3(0, 0, rad_to_deg(a) - 90.0 + 20.0 * (i % 3 - 1)), 1.4)
	_gem(_joint(r, Vector3(0, spring + 2.75, 0.45)), 0.3, 0.55, 0.4, [LILAC_GEM, LILAC_GEM.lightened(0.45)], 1.0)
	# pilares com chama roxa
	for s: float in [-1.0, 1.0]:
		_column(r, Vector3(3.3 * s, 0, 0.5), 2.2, 0.42)
		_flame(r, Vector3(3.3 * s, 2.62, 0.5), Vector2(0.62, 0.95), [Color("4a22c8"), Color("9a5cff"), Color("f0dcff")], 2.0)
		glow_light(r, Vector3(3.3 * s, 2.5, 1.1), Color("9a70ff"), 2.4, 5.5)
		_round_block(r, Vector3(3.3 * s, 0, 0.5), 0.52)
	# degraus gastos
	for i in 3:
		_crate(r, Vector3(4.2 + i * 0.7, 0.06, 0.6), Vector3(0, 0.15 - i * 0.05, 0.75 + i * 0.5), [STONE_LIGHT.darkened(0.1), STONE, STONE_DARK][i])
	_block(r, Vector3(0, 0, -0.1), Vector3(6.0, 0, 1.0))
	sparkles(r, Vector3(0, 1.2, 0.7), Vector3(1.0, 1.0, 0.3), [Color("b48cff"), Color("e8d8ff")], 18, 0.055, 3.0, 0.4)


# ---------------------------------------------------------------- deusa
# Uma capela funda na rocha: cinco paredes altas em volta dela, com dois andares
# de vitrais, todos jogando sol no mesmo ponto.

func _sanctuary(r: Node3D) -> void:
	var her := Vector3(0, 0, -0.6)
	decal(r, r.position, her + Vector3(0, 0, 0.7), Vector2(2.9, 2.15), 1, {base = Color("e0b85a"), shade = Color("6a5a3a"), glow = Color("a8843c")})
	for i in 5:
		var a: Vector2 = APSE[i]
		var b: Vector2 = APSE[i + 1]
		var mid := (a + b) * 0.5
		var w := _joint(r, Vector3(mid.x, 0, mid.y))
		w.rotation.y = -(b - a).angle()
		var wide := a.distance_to(b)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(wide, 3.0, 1.2)
		cs.shape = shape
		cs.transform = Transform3D(w.basis, r.position + w.position + Vector3(0, 1.5, 0) - w.basis.z * 0.45)
		_body.add_child(cs)
		var foot := 0.0
		for k in STOREYS.size():
			var glass: float = STOREYS[k][0]
			var tall: float = STOREYS[k][1]
			var storey := _joint(w, Vector3(0, foot, 0))
			_masonry(storey, wide + 0.1, tall, [Rect2(-0.9, 0.4, 1.8, glass - 0.3)])
			_window(storey, glass, i * 7.0 + k * 3.0)
			if k > 0:
				_ledge(storey, wide)
			# os fachos saem dos vitrais e caem sobre ela; os do alto são mais finos
			_ray(r, w.position + w.basis * Vector3(0, foot + glass * 0.68, 0.2), her + Vector3(signf(mid.x) * (0.5 - k * 0.3), 0.05 + k * 1.2, 0.5),
					0.62 - k * 0.12, 1.05 - k * 0.45, Color("ffd98a"), i * 3.0 + k, 0.0, 1.0 - k * 0.25)
			foot += tall
	# pilares nas quinas, dos pés ao alto da parede, com um anel em cada andar
	var top: float = STOREYS[0][1] + STOREYS[1][1] + 0.3
	for i in 6:
		var at := Vector3(APSE[i].x, 0, APSE[i].y)
		_tube(r, [at, at + Vector3(0, 0.3, 0)], [0.46, 0.4], STONE_DARK, 8)
		_tube(r, [at + Vector3(0, 0.3, 0), at + Vector3(0, top, 0)], [0.34, 0.28], STONE_LIGHT.darkened(0.1), 8)
		for y: float in [STOREYS[0][1] - 0.1, top]:
			_tube(r, [at + Vector3(0, y, 0), at + Vector3(0, y + 0.18, 0)], [0.34, 0.44], BRASS, 8)
		_spike(r, at + Vector3(0, top + 0.18, 0), at + Vector3(0, top + 0.9, 0), 0.26, STONE_LIGHT)
		_round_block(r, at, 0.42)
		_ivy(r, at + Vector3(0, 0.1, 0.25), at + Vector3(0, 3.6, 0.25), 26, 0.22)
		_ivy(r, at + Vector3(0, STOREYS[0][1] + 0.2, 0.25), at + Vector3(0, top - 1.0, 0.25), 16, 0.2)
	# altar baixo atrás dela
	for i in 3:
		_tube(r, [her + Vector3(0, 0.05 * i, -0.1), her + Vector3(0, 0.05 * i + 0.06, -0.1)], [1.75 - i * 0.25, 1.7 - i * 0.25],
				[STONE_DARK, STONE, STONE_LIGHT][i], 16)
	# oferendas: velas e as três gemas em pedestais
	for t: Array in [[-3.1, 1.4, "6fd0ff"], [3.1, 1.4, "ff6a2b"]]:
		var at := Vector3(t[0], 0, t[1])
		_column(r, at, 0.95, 0.3)
		_gem(_joint(r, at + Vector3(0, 1.4, 0)), 0.17, 0.32, 0.22, [Color(t[2]), Color(t[2]).lightened(0.4)], 1.3)
		glow_light(r, at + Vector3(0, 1.4, 0.5), Color(t[2]), 1.3, 2.8)
		_round_block(r, at, 0.42)
	for t: Array in [[-2.2, 0.5, 0.34], [-2.45, 0.8, 0.2], [2.25, 0.5, 0.3], [2.5, 0.75, 0.2], [2.0, 0.85, 0.14]]:
		_candle(r, Vector3(t[0], 0, t[1]), t[2], 0.06)
	glow_light(r, her + Vector3(0, 3.4, 0.9), Color("ffd890"), 1.7, 6.0, true)
	glow_light(r, Vector3(0, 2.2, -2.6), Color("ffc870"), 2.4, 6.0)
	for x: float in [-3.0, 3.0]:  # o andar de cima
		glow_light(r, Vector3(x, 6.9, -1.4), Color("ffc870"), 2.6, 6.0)
	sparkles(r, her + Vector3(0, 1.5, 0.3), Vector3(2.2, 1.3, 1.2), [Color("ffe9b0"), Color("ffc85a")], 34, 0.055, 4.5, 0.12)


## Parede alta de tijolos, de frente para +Z e com a face em z = 0. `holes` são os
## vãos (x, y, largura, altura), que ficam pretos no fundo.
func _masonry(w: Node3D, wide: float, high: float, holes: Array) -> void:
	_crate(w, Vector3(wide, high, 0.9), Vector3(0, high * 0.5, -0.6), INK)
	var course := 0.34
	var tones := [STONE_DARK, STONE_DARK.lightened(0.06), STONE.darkened(0.12), STONE]
	for row in int(high / course):
		var x := -wide * 0.5 - (0.36 if row % 2 else 0.0)
		while x < wide * 0.5 - 0.02:
			var from := maxf(x, -wide * 0.5)
			var to := minf(x + 0.72, wide * 0.5)
			x += 0.72
			var box := Rect2(from, row * course, to - from, course)
			if to - from < 0.08 or holes.any(func(h: Rect2) -> bool: return h.has_point(box.get_center())) or _rng.randf() < 0.03:
				continue
			_crate(w, Vector3(to - from - 0.045, course - 0.045, 0.16), Vector3((from + to) * 0.5, (row + 0.5) * course, -0.08 + _rng.randf_range(-0.02, 0.02)),
					tones[_rng.randi() % 4])
	_crate(w, Vector3(wide + 0.06, 0.16, 1.16), Vector3(0, high + 0.06, -0.5), STONE_LIGHT.darkened(0.1))
	_crate(w, Vector3(wide, 0.06, 0.8), Vector3(0, high + 0.15, -0.6), STONE_DARK)


## Beiral entre os andares: um balcão de pedra com friso de latão, hera caindo e
## um lampião em cada ponta.
func _ledge(w: Node3D, wide: float) -> void:
	_crate(w, Vector3(wide, 0.26, 0.62), Vector3(0, 0.02, 0.16), STONE)
	_crate(w, Vector3(wide, 0.09, 0.74), Vector3(0, 0.18, 0.18), STONE_LIGHT)
	_crate(w, Vector3(wide - 0.5, 0.08, 0.05), Vector3(0, 0.0, 0.49), BRASS)
	for i in 5:  # mãos-francesas
		_crate(w, Vector3(0.14, 0.3, 0.34), Vector3((i - 2) * wide * 0.2, -0.22, 0.12), STONE_DARK.lightened(0.05))
	for s: float in [-1.0, 1.0]:
		var at := Vector3((wide * 0.5 - 0.42) * s, -0.1, 0.42)
		_chain(w, at, at + Vector3(0, -0.42, 0), BRASS_DARK)
		_crate(w, Vector3(0.17, 0.24, 0.17), at + Vector3(0, -0.56, 0), Color("ffb84a"), Vector3.ZERO, 1.2)
		for y: float in [-0.42, -0.7]:
			_crate(w, Vector3(0.23, 0.05, 0.23), at + Vector3(0, y, 0), BRASS_DARK)
		_ivy(w, Vector3(0.5 * s, 0.2, 0.5), Vector3((wide * 0.5 - 0.1) * s, -0.1, 0.5), 9, 0.2)


## Vitral ogival com moldura de pedra, de frente para +Z.
func _window(w: Node3D, high: float, seed_: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, high - 0.35)
	var mat := ShaderMaterial.new()
	mat.shader = WINDOW
	mat.set_shader_parameter("seed", seed_)
	mat.set_shader_parameter("color", Color("e88a24"))
	mat.set_shader_parameter("core", Color("fff0b8"))
	mat.set_shader_parameter("energy", 1.35)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position = Vector3(0, 0.45 + (high - 0.35) * 0.5, 0.12)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)
	_crate(w, Vector3(1.8, high + 0.2, 0.14), Vector3(0, high * 0.5 + 0.1, 0), INK)
	_crate(w, Vector3(1.9, 0.42, 0.5), Vector3(0, 0.21, 0.12), STONE)
	_crate(w, Vector3(2.0, 0.09, 0.6), Vector3(0, 0.44, 0.14), STONE_LIGHT)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			_crate(w, Vector3(0.2, high * 0.145, 0.32), Vector3(0.9 * s, 0.6 + k * high * 0.15, 0.12), STONE if k % 2 else STONE_LIGHT)
		_tube(w, [Vector3(0.9 * s, high * 0.8, 0.14), Vector3(0.63 * s, high * 0.97, 0.14), Vector3(0, high + 0.28, 0.14)], [0.13, 0.13, 0.12], STONE_LIGHT, 5)


## Facho de luz de `from` até `to`, virado para a câmera; `a` e `b` são as meias
## larguras no começo e no fim. `fade` apaga o começo aos poucos (0 = corte seco).
func _ray(parent: Node3D, from: Vector3, to: Vector3, a: float, b: float, color: Color, seed_: float, fade := 0.0, energy := 1.0) -> void:
	var side := (to - from).cross(Vector3(0, -0.766, -0.643)).normalized()
	if side.x < 0.0:
		side = -side
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [[from - side * a, Vector2(0, 0)], [from + side * a, Vector2(1, 0)], [to + side * b, Vector2(1, 1)], [to - side * b, Vector2(0, 1)]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(pts[i][1])
		st.add_vertex(pts[i][0])
	var mat := ShaderMaterial.new()
	mat.shader = WINDOW
	mat.set_shader_parameter("mode", 1)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", fade)
	mat.set_shader_parameter("ray_energy", energy)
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
		outline.append(Vector2(cos(a) * 4.5 * k, sin(a) * 3.2 * k - 0.1))
	var lava := [Color("1a0e2a"), Color("35205a"), Color("e8480e")]
	_pool(r, outline, 0.02, 1, 4.2, lava, 1.25)
	# beira de pedra
	for i in 26:
		var p := outline[i]
		if p.y < -1.3 or (p.y > 0.0 and absf(p.x - 1.2) < 1.6):  # fundo e península
			continue
		var size := _rng.randf_range(0.42, 0.62)
		var at := Vector3(p.x * 1.03, 0.1, p.y * 1.03)
		_crate(r, Vector3(size * 1.25, _rng.randf_range(0.22, 0.4), size), at, [STONE, STONE_DARK, STONE_LIGHT.darkened(0.2)][i % 3],
				Vector3(0, _rng.randf_range(-30, 30), _rng.randf_range(-6, 6)))
		_block(r, at, Vector3(size * 1.1, 0, size * 0.9))
	# colunas de basalto e quedas de lava no fundo
	for i in 40:
		var x := -5.2 + i * 0.27
		var back := -3.5 + 0.16 * absf(x)
		if absf(x - ForgeWall.FALL_X) < 1.0 or absf(x - ForgeWall.FURNACE.x) < 1.35:  # a queda e a fornalha
			continue
		var h := 1.7 + 1.2 * absf(sin(i * 2.7)) + (0.5 if absf(x) > 3.6 else 0.0)
		_tube(r, [Vector3(x, 0, back - 0.2 * (i % 2)), Vector3(x + 0.04, h, back - 0.2 * (i % 2))], [0.22, 0.2], [Color("2a2530"), Color("382f3a"), INK][i % 3], 6)
	for t: Array in ForgeWall.new().raise(r):
		_round_block(r, t[0], t[1])
	# a queda de lava, da boca da cabeça de pedra até a poça
	var fall := QuadMesh.new()
	fall.size = Vector2(1.5, ForgeWall.MOUTH_Y)
	var mi := _liquid(r, fall, 2, 3.0, [Color("b82c0a"), Color("ff6414"), Color("ffc040")], 1.35)
	mi.position = Vector3(ForgeWall.FALL_X, ForgeWall.MOUTH_Y * 0.5, -2.95)
	for s: float in [-1.0, 1.0]:
		_tube(r, [Vector3(2.3 + 1.0 * s, 0, -3.1), Vector3(2.3 + 0.95 * s, ForgeWall.MOUTH_Y, -3.1)], [0.32, 0.24], INK.lightened(0.08), 7)
	for t: Array in [[1.35, 0.62, 0.2, "e8480e"], [1.05, 0.46, 0.26, "ff9a2a"]]:  # onde ela bate, a lava se junta
		_ball(r, Vector3(2.3, 0.0, -2.75), 1.0, Color(t[3]), Vector3(t[0], t[2], t[1]), 1.1)
	glow_light(r, Vector3(2.3, 1.6, -1.7), Color("ff7a2a"), 3.4, 6.5)
	glow_light(r, Vector3(-3.4, 1.2, -1.8), Color("ff7a2a"), 1.8, 4.5)
	# península com a bigorna, na frente do ferreiro
	_blob(r, func(d: Vector3) -> Array:
		return [Vector3(1.1, 0.0, 2.95) + Vector3(d.x * 1.6, maxf(d.y, 0.0) * 0.3, d.z * 1.0) * (1.0 + 0.16 * _noise(d, 2.0)), 0],
		[Color("4a3a3a")], 6, 14)
	_block(r, Vector3(1.1, 0, 2.8), Vector3(2.6, 0, 1.5))
	var steel := _joint(r, Vector3(0.75, 0.2, 2.65))
	steel.scale = Vector3.ONE * 1.4
	var anvil := Vector3.ZERO
	_crate(steel, Vector3(0.62, 0.16, 0.42), anvil + Vector3(0, 0.08, 0), IRON)
	_crate(steel, Vector3(0.34, 0.3, 0.28), anvil + Vector3(0, 0.3, 0), IRON.darkened(0.2))
	_crate(steel, Vector3(0.95, 0.24, 0.42), anvil + Vector3(0, 0.55, 0), IRON_LIGHT)
	_tube(steel, [anvil + Vector3(0.45, 0.57, 0), anvil + Vector3(0.88, 0.62, 0)], [0.16, 0.02], IRON_LIGHT)
	# lâmina em brasa na bigorna
	_crate(steel, Vector3(1.15, 0.05, 0.13), anvil + Vector3(-0.12, 0.7, 0.05), Color("ff9a2a"), Vector3(0, 8, 0), 2.0)
	_crate(steel, Vector3(0.7, 0.055, 0.07), anvil + Vector3(-0.2, 0.7, 0.06), Color("ffe08a"), Vector3(0, 8, 0), 2.2)
	# pedestais que boiam, com as peças prontas
	for t: Array in [[-3.1, 1.3, 0], [3.5, 0.6, 1]]:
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
	for t: Array in [[-4.0, -1.5, 12.0], [-3.2, -2.5, -9.0], [4.2, -1.3, -14.0]]:
		var blade := _joint(r, Vector3(t[0], 0.2, t[1]))
		blade.rotation_degrees.z = t[2]
		_crate(blade, Vector3(0.15, 1.1, 0.05), Vector3(0, 0.75, 0), Color("ff6a1f"), Vector3.ZERO, 1.6)
		_crate(blade, Vector3(0.07, 1.0, 0.06), Vector3(0, 0.7, 0), Color("ffc04a"), Vector3.ZERO, 1.8)
		_crate(blade, Vector3(0.5, 0.09, 0.1), Vector3(0, 1.32, 0), Color("c8281a"), Vector3.ZERO, 0.9)
		_tube(blade, [Vector3(0, 1.32, 0), Vector3(0, 1.62, 0)], [0.04, 0.05], Color("c8281a"), 6, 0.9)
	glow_light(r, Vector3(-1.6, 0.9, 1.2), Color("ff7a2a"), 1.8, 5.0)
	glow_light(r, Vector3(2.4, 0.9, 1.4), Color("ff7a2a"), 1.5, 4.5)
	sparkles(r, Vector3(0, 0.6, -0.2), Vector3(4.0, 0.3, 2.4), [Color("ffb03a"), Color("ff6a1f")], 26, 0.055, 2.4, 0.9)


# ---------------------------------------------------------------- calabouço
# O cassino da Morte: uma cela funda no fim do corredor. A mesa é um sarcófago.

func _dungeon(r: Node3D) -> void:
	var soul := Color("7dffb8")
	decal(r, r.position, Vector3(0, 0, 1.5), Vector2(3.9, 3.0), 2, {base = Color("34363f"), shade = Color("23252c"), glow = Color("2fae78"), glow_energy = 0.9})

	# parede do fundo, com três celas gradeadas
	var wall := _spot(r, "Celas", Vector3(0, 0, -3.8))
	_masonry(wall, 9.6, 3.5, [Rect2(-4.1, 0.0, 1.9, 2.2), Rect2(-1.2, 0.0, 2.4, 2.8), Rect2(2.2, 0.0, 1.9, 2.2)])
	for t: Array in [[-3.15, 1.9, 2.2], [0.0, 2.4, 2.8], [3.15, 1.9, 2.2]]:
		var x: float = t[0]
		var w: float = t[1]
		var h: float = t[2]
		_crate(wall, Vector3(w + 0.36, 0.26, 0.3), Vector3(x, h + 0.08, 0.06), STONE_LIGHT)
		for s: float in [-1.0, 1.0]:
			_crate(wall, Vector3(0.22, h, 0.3), Vector3(x + (w * 0.5 + 0.06) * s, h * 0.5, 0.06), STONE)
		var bars := int(w / 0.27)
		for i in bars:
			var bx := x - w * 0.5 + w * (i + 0.5) / bars
			var bent := 0.1 if i == bars / 2 and x > 1.0 else 0.0
			_tube(wall, [Vector3(bx, 0, 0.04), Vector3(bx + bent, h * 0.5, 0.06), Vector3(bx, h, 0.04)], [0.035, 0.035, 0.035], IRON_LIGHT, 5)
		for y: float in [0.5, h - 0.5]:
			_crate(wall, Vector3(w, 0.07, 0.08), Vector3(x, y, 0.05), IRON)
	# o que ainda está preso: olhos no escuro e mãos nas grades
	for t: Array in [[-3.4, 1.05], [-2.85, 0.6], [3.3, 0.9]]:
		for e: float in [-0.07, 0.07]:
			_ball(wall, Vector3(float(t[0]) + e, t[1], -0.02), 0.032, soul, Vector3.ONE, 1.8)
	for t: Array in [[-3.72, 0.95], [2.72, 1.15], [3.75, 0.8]]:
		for k in 4:
			_tube(wall, [Vector3(t[0], float(t[1]) + k * 0.05, 0.0), Vector3(float(t[0]) + 0.08, float(t[1]) + k * 0.055, 0.12), Vector3(float(t[0]) + 0.13, float(t[1]) + k * 0.05, 0.08)],
					[0.02, 0.02, 0.012], BONE.darkened(0.2), 4)
	glow_light(wall, Vector3(0, 1.6, 0.9), Color("4fd69a"), 1.5, 3.8)
	_block(wall, r.position + Vector3(0, 0, -0.5), Vector3(9.6, 0, 1.3))
	# grilhões entre as celas
	for x: float in [-1.68, 1.68]:
		_ball(wall, Vector3(x, 2.3, 0.1), 0.08, IRON_LIGHT)
		_chain(wall, Vector3(x, 2.3, 0.12), Vector3(x + 0.08, 1.35, 0.2), IRON_LIGHT)
		_tube(wall, [Vector3(x - 0.04, 1.28, 0.2), Vector3(x + 0.08, 1.16, 0.26), Vector3(x + 0.2, 1.28, 0.2)], [0.035, 0.035, 0.035], IRON, 5)

	# a mesa: sarcófago com a tampa torta
	var table := _spot(r, "Mesa", Vector3(0, 0, 1.0))
	_crate(table, Vector3(3.9, 0.14, 1.5), Vector3(0, 0.07, 0), STONE_DARK)
	_crate(table, Vector3(3.5, 0.56, 1.15), Vector3(0, 0.4, 0), STONE)
	for i in 5:
		_crate(table, Vector3(0.5, 0.36, 0.05), Vector3(-1.36 + i * 0.68, 0.4, 0.58), INK)
		_ball(table, Vector3(-1.36 + i * 0.68, 0.43, 0.6), 0.115, BONE.darkened(0.2), Vector3(1, 1.05, 0.7))
		for e: float in [-0.042, 0.042]:
			_ball(table, Vector3(-1.36 + i * 0.68 + e, 0.44, 0.68), 0.032, INK)
	_crate(table, Vector3(3.6, 0.1, 1.2), Vector3(0, 0.71, 0), INK)
	_crate(table, Vector3(3.75, 0.13, 1.3), Vector3(0.05, 0.8, 0.02), STONE_LIGHT.darkened(0.12), Vector3(0, 2.5, 0))
	_crate(table, Vector3(2.5, 0.03, 0.96), Vector3(0.05, 0.87, 0.02), Color("17332a"), Vector3(0, 2.5, 0))
	for s: float in [-1.0, 1.0]:
		_crate(table, Vector3(2.5, 0.035, 0.04), Vector3(0.05, 0.875, 0.02 + 0.45 * s), BRASS_DARK, Vector3(0, 2.5, 0))
	# dados lançados, fichas de osso, ampulheta e velas derretidas
	for t: Array in [[-0.25, 0.14, 20.0, 90.0, "d8cdb0"], [0.14, 0.3, -32.0, 0.0, "d8cdb0"], [0.42, 0.02, 48.0, 180.0, "26222c"]]:
		var die := _joint(table, Vector3(t[0], 1.0, t[1]))
		die.rotation_degrees = Vector3(t[3], t[2], 0)
		_die(die, 0.24, Color(t[4]), Color("8a1c26") if t[4] == "d8cdb0" else soul, 0.4 if t[4] == "d8cdb0" else 1.4)
	for t: Array in [[-0.95, 0.2, 5], [-0.72, 0.34, 3], [0.98, 0.28, 6], [1.16, 0.12, 2]]:
		for k: int in t[2]:
			_tube(table, [Vector3(t[0], 0.89 + k * 0.045, t[1]), Vector3(t[0], 0.925 + k * 0.045, t[1])], [0.09, 0.09], BONE if k % 2 == 0 else BONE.darkened(0.4), 8)
	var glass := Vector3(1.5, 0.87, -0.1)
	for y: float in [0.02, 0.62]:
		_crate(table, Vector3(0.36, 0.05, 0.3), glass + Vector3(0, y, 0), BRASS_DARK)
	for s: float in [-1.0, 1.0]:
		_tube(table, [glass + Vector3(0.14 * s, 0, 0.0), glass + Vector3(0.14 * s, 0.62, 0.0)], [0.02, 0.02], BRASS, 4)
	_tube(table, [glass + Vector3(0, 0.04, 0), glass + Vector3(0, 0.3, 0), glass + Vector3(0, 0.6, 0)], [0.12, 0.022, 0.12], soul, 8, 0.8)
	for t: Array in [[-1.6, 0.12, 0.3], [-1.45, 0.34, 0.16], [-1.68, -0.2, 0.2], [1.72, 0.34, 0.2]]:
		_soul_candle(table, Vector3(t[0], 0.87, t[1]), t[2])
	_block(table, r.position + Vector3.ZERO, Vector3(3.9, 0, 1.4))
	glow_light(table, Vector3(0, 1.9, 1.0), Color("9affca"), 1.4, 3.6)

	# gaiola pendurada com o que sobrou de um apostador
	for t: Array in [[-4.1, 0.0, 1.0], [4.3, -1.0, 0.85]]:
		var cage := _joint(r, Vector3(t[0], 0.5, t[1]))
		cage.scale = Vector3.ONE * float(t[2])
		_tube(cage, [Vector3.ZERO, Vector3(0, 0.07, 0)], [0.5, 0.5], IRON, 10)
		for i in 9:
			var a := TAU * i / 9.0
			var out := Vector3(cos(a), 0, sin(a))
			_tube(cage, [out * 0.47, out * 0.5 + Vector3(0, 0.9, 0), out * 0.32 + Vector3(0, 1.35, 0), Vector3(0, 1.55, 0)], [0.026, 0.026, 0.026, 0.03], IRON_LIGHT, 4)
		_chain(cage, Vector3(0, 1.55, 0), Vector3(0, 3.4, 0), IRON_LIGHT)
		_ball(cage, Vector3(0.05, 0.78, 0.1), 0.15, BONE.darkened(0.15), Vector3(1, 1.05, 1))
		for e: float in [-0.05, 0.05]:
			_ball(cage, Vector3(0.05 + e, 0.79, 0.23), 0.036, INK)
		for k in 3:
			_tube(cage, [Vector3(-0.14, 0.52 - k * 0.1, 0.08), Vector3(0, 0.48 - k * 0.1, 0.2), Vector3(0.14, 0.52 - k * 0.1, 0.08)], [0.022, 0.022, 0.022], BONE.darkened(0.25), 4)
		_round_block(r, Vector3(t[0], 0, t[1]), 0.5 * float(t[2]))
	# ossos, dados gigantes rachados e lápides de quem perdeu
	for t: Array in [[-3.6, 3.0, 11], [3.7, 3.3, 9], [4.6, 0.7, 7]]:
		for k: int in t[2]:
			var a := k * 2.4
			var at := Vector3(float(t[0]) + cos(a) * 0.09 * sqrt(k) * 1.6, 0.1, float(t[1]) + sin(a) * 0.09 * sqrt(k) * 1.4)
			if k % 3 == 0:
				_ball(r, at + Vector3(0, 0.06, 0), 0.14, BONE.darkened(0.1 * (k % 4)), Vector3(1, 1.05, 1.05))
				for e: float in [-0.05, 0.05]:
					_ball(r, at + Vector3(e, 0.07, 0.125), 0.036, INK)
			else:
				var way := Vector3(cos(a * 1.7), 0.15, sin(a * 1.7)) * 0.26
				_tube(r, [at - way, at + way], [0.04, 0.035], BONE.darkened(0.12 * (k % 3)), 5)
				_ball(r, at + way, 0.055, BONE.darkened(0.12 * (k % 3)))
		_round_block(r, Vector3(t[0], 0, t[1]), 0.4)
	for t: Array in [[-2.7, 4.0, 24.0], [2.6, 4.2, -18.0]]:
		var big := _joint(r, Vector3(t[0], 0.3, t[1]))
		big.rotation_degrees.y = t[2]
		_die(big, 0.6, Color("8d8672"), INK)
		_block(r, Vector3(t[0], 0, t[1]), Vector3(0.65, 0, 0.65))
	for t: Array in [[-5.0, 2.0, -7.0], [5.3, 2.2, 6.0]]:
		var stone := _joint(r, Vector3(t[0], 0, t[1]))
		stone.rotation_degrees.z = t[2]
		_slab(stone, [Vector2(-0.3, 0), Vector2(-0.3, 0.7), Vector2(-0.18, 0.92), Vector2(0.18, 0.92), Vector2(0.3, 0.7), Vector2(0.3, 0)], 0.16, STONE)
		_crate(stone, Vector3(0.06, 0.4, 0.04), Vector3(0, 0.56, 0.09), INK)
		_crate(stone, Vector3(0.26, 0.06, 0.04), Vector3(0, 0.64, 0.09), INK)
		_round_block(r, Vector3(t[0], 0, t[1]), 0.35)
	for t: Array in [[-3.0, -2.9, 0.4], [-2.75, -2.7, 0.24], [3.0, -2.9, 0.34], [-4.4, 2.4, 0.22], [4.5, 3.0, 0.26], [4.75, 2.8, 0.15]]:
		_soul_candle(r, Vector3(t[0], 0, t[1]), t[2])
	glow_light(r, Vector3(-4.2, 1.0, 2.4), Color("5fdca4"), 1.1, 3.4)
	glow_light(r, Vector3(4.4, 1.0, 2.6), Color("5fdca4"), 1.1, 3.4)
	sparkles(r, Vector3(0, 0.7, 0.6), Vector3(4.6, 0.6, 3.0), [Color("6fe8b0"), Color("3a8f70")], 30, 0.05, 5.0, 0.14)


## Vela de chama verde: arde por uma alma, não por cera.
func _soul_candle(parent: Node3D, pos: Vector3, height: float) -> void:
	_tube(parent, [pos, pos + Vector3.UP * height], [0.07, 0.055], Color("8f8b7a"), 6)
	_flame(parent, pos + Vector3.UP * (height + 0.1), Vector2(0.15, 0.26), [Color("0f6a4a"), Color("4fe09a"), Color("e0ffe8")])


## Corredor: a porta é o dungeon_door.gd; aqui ficam as caveiras-lanterna.
func _corridor(r: Node3D) -> void:
	for x: float in [-2.6, 0.9]:
		var at := Vector3(x, 0, -1.72)
		_crate(r, Vector3(0.34, 0.1, 0.4), at + Vector3(0, 0.78, 0), IRON)
		_ball(r, at + Vector3(0, 0.98, 0.08), 0.17, BONE.darkened(0.1), Vector3(1, 1.05, 1))
		for e: float in [-0.065, 0.065]:
			_ball(r, at + Vector3(e, 0.99, 0.23), 0.045, Color("7dffb8"), Vector3.ONE, 1.8)
		_flame(r, at + Vector3(0, 1.32, 0.05), Vector2(0.3, 0.5), [Color("0f6a4a"), Color("4fe09a"), Color("e0ffe8")])
		glow_light(r, at + Vector3(0, 1.2, 0.9), Color("6fe8b0"), 1.5, 3.6)
	# correntes e ossos arrastados pelo chão
	_chain(r, Vector3(-3.4, 0.05, 1.3), Vector3(-1.8, 0.05, 1.5), IRON_LIGHT)
	for t: Array in [[-0.6, 1.4, 0.3], [2.1, -1.2, 1.2], [-3.2, -1.1, 2.2]]:
		var way := Vector3(cos(t[2]), 0, sin(t[2])) * 0.2
		_tube(r, [Vector3(t[0], 0.05, t[1]) - way, Vector3(t[0], 0.05, t[1]) + way], [0.04, 0.035], BONE.darkened(0.2), 5)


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


# ---------------------------------------------------------------- treino

## Luar que entra pelo teto furado do treino, um facho em cada grupo de bonecos.
func _moonlight(r: Node3D) -> void:
	for t: Array in [[-17.9, 14.2, 0.35, 0.95], [-10.9, 14.4, 0.4, 1.3], [-9.2, 14.8, 0.25, 0.8]]:
		var to := Vector3(t[0], 0.05, t[1])
		_ray(r, to + Vector3(3.2, 6.2, -0.8), to, t[2], t[3], Color("cbbfa8"), to.x, 0.5, 0.45)


# ---------------------------------------------------------------- braseiros

func _braziers(root: Node3D) -> void:
	var r := _spot(root, "Braseiros", Vector3.ZERO)
	# luar no meio do salão e no canto de baixo
	glow_light(r, Vector3(0.3, 4.2, -2.2), Color("a9b4f0"), 3.0, 8.5)
	glow_light(r, Vector3(-5.3, 3.8, 3.6), Color("a9b4f0"), 1.8, 5.5)
	for t: Array in [[-4.6, -7.6, 1.0], [4.6, -7.6, 1.0], [-10.6, 4.0, 1.0], [-5.6, 5.9, 1.0], [2.0, 6.6, 1.0], [11.0, -2.8, 0.8]]:
		_brazier(r, Vector3(t[0], 0, t[1]), t[2])
		_round_block(r, Vector3(t[0], 0, t[1]), 0.36)
