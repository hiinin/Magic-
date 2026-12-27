@tool
extends StaticBody3D
## Cristal do Mago, no lobby: perto dele, a tecla "Interagir" abre a
## escolha das árvores (CrystalMenu). Aberto, a casca se separa em lascas e o
## núcleo aparece, com três gemas girando em volta.
##
## Escondido (`visible` desligado na cena), ele some de vez: não segura o mago,
## não avisa e não abre. Está assim por enquanto; ligar `visible` traz tudo de volta.
##
## Roda mesmo com o jogo pausado: é assim que ele se abre atrás do menu.

const TOON := preload("res://shaders/toon_char.gdshader")
const GROUND := preload("res://shaders/fx_ground.gdshader")

const LILAC := Color("7a3fc4")
const LILAC_LIGHT := Color("a270e6")
const LILAC_DARK := Color("5f2f9e")
const ROCK := Color("4a4152")
const RUST := Color("6e3b24")
## Raio, fogo e gelo.
const GEMS := [Color("ffd23f"), Color("ff6a2b"), Color("6fd0ff")]

const SHARDS := 6
## Perfil da casca: [altura, raio], de baixo para cima.
const PROFILE := [[0.0, 0.2], [0.5, 0.44], [1.15, 0.36], [1.85, 0.0]]
## Até onde o jogador consegue abrir, em blocos.
const REACH := 2.2

## O menu está aberto.
var opened := false
## O jogador está perto o bastante (o cristal acende).
var near := false

var _open := 0.0   # 0 fechado, 1 aberto
var _warm := 0.0   # brilho de "tem alguém perto"
var _t := 0.0
var _shards: Array[Node3D] = []
var _shard_mats: Array[ShaderMaterial] = []
var _core: MeshInstance3D
var _gems: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _col: CollisionShape3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_shards.clear()
	_shard_mats.clear()
	_gems.clear()
	_build()
	_animate()
	if not visibility_changed.is_connected(_block):
		visibility_changed.connect(_block)
	_block()


func _block() -> void:
	_col.set_deferred(&"disabled", not visible)


func _process(delta: float) -> void:
	_t += delta
	_open = move_toward(_open, 1.0 if opened else 0.0, delta * 2.2)
	_warm = move_toward(_warm, 1.0 if near or opened else 0.0, delta * 4.0)
	_animate()


## 0 fechado, 1 aberto (para os testes).
func openness() -> float:
	return _open


func _animate() -> void:
	# passa um pouco do ponto e volta: a casca "estala" ao abrir
	var e := ease(_open, 0.35) + sin(_open * PI) * 0.18
	for i in SHARDS:
		var a := TAU * (i + 0.5) / SHARDS
		var out := Vector3(cos(a), 0.0, sin(a))
		var shard := _shards[i]
		shard.position = Vector3(0, 0.24 + 0.1 * e + 0.03 * e * sin(_t * 2.0 + i), 0) + out * 0.3 * e
		shard.basis = Basis(Vector3.UP.cross(out).normalized(), 0.34 * e)
		_shard_mats[i].set_shader_parameter("emission_energy", 0.08 + 0.05 * sin(_t * 1.6 + i) + 0.1 * _warm)
	_core.position.y = 1.05 + 0.05 * sin(_t * 2.2)
	_core.rotation.y = _t * 1.4
	_core.scale = Vector3.ONE * lerpf(0.5, 1.0, e)
	for i in _gems.size():
		var a := _t * 1.3 + TAU * i / _gems.size()
		_gems[i].visible = _open > 0.02
		_gems[i].position = Vector3(cos(a) * 0.95, 1.15 + 0.12 * sin(_t * 2.6 + i * 2.0), sin(a) * 0.95) * Vector3(e, 1, e)
		_gems[i].rotation.y = -_t * 2.0
		_gems[i].scale = Vector3.ONE * maxf(e, 0.01)
	_light.light_energy = 0.9 + 0.1 * sin(_t * 1.6) + 0.4 * _warm + 0.7 * _open
	_light.omni_range = 5.0 + 2.0 * _open


# ---------------------------------------------------------------- montagem

func _build() -> void:
	_col = CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.48
	shape.height = 1.8
	_col.shape = shape
	_col.position.y = 0.9
	add_child(_col)

	_ground_rune()
	_base()
	for i in SHARDS:
		var mat := _mat([LILAC, LILAC_LIGHT, LILAC_DARK][i % 3], 0.25)
		var shard := MeshInstance3D.new()
		shard.mesh = _shard_mesh(TAU * i / SHARDS, TAU * (i + 1) / SHARDS)
		shard.material_override = mat
		add_child(shard)
		_shards.append(shard)
		_shard_mats.append(mat)

	_core = _gem(0.2, 0.62, Color("f0dcff"), 1.1)
	for color: Color in GEMS:
		_gems.append(_gem(0.11, 0.32, color, 0.9))

	_light = OmniLight3D.new()
	_light.light_color = Color("b07cff")
	_light.omni_attenuation = 1.0
	_light.position = Vector3(0, 1.9, 1.3)
	add_child(_light)


## Pedras quebradas e garras de ferro enferrujado segurando o cristal.
func _base() -> void:
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var size := 0.24 + 0.08 * sin(i * 2.7)
		var rock := _piece(_cone(size * 0.75, size, size, 5), ROCK.darkened(0.12 * (i % 3)))
		rock.position = Vector3(cos(a) * 0.4, size * 0.4, sin(a) * 0.4)
		rock.rotation = Vector3(sin(a) * 0.3, i * 1.1, -cos(a) * 0.3)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3.UP.cross(out).normalized()
		var low := _piece(_cone(0.05, 0.075, 0.5, 5), RUST)
		low.position = out * 0.62 + Vector3.UP * 0.22
		low.basis = Basis(side, 0.35)
		var claw := _piece(_cone(0.0, 0.05, 0.42, 5), RUST.lightened(0.12))
		claw.position = out * 0.63 + Vector3.UP * 0.6
		claw.basis = Basis(side, -0.5)
	# cristais pequenos que brotaram em volta
	for data: Array in [[0.9, 0.62, 0.5], [2.5, 0.68, 0.36], [5.3, 0.66, 0.44]]:
		var out := Vector3(cos(data[0]), 0, sin(data[0]))
		var spike := _piece(_cone(0.0, 0.085, data[2], 5), LILAC_LIGHT, 0.35)
		spike.position = out * float(data[1]) + Vector3.UP * float(data[2]) * 0.42
		spike.basis = Basis(Vector3.UP.cross(out).normalized(), 0.35)


func _ground_rune() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	mat.render_priority = -20
	mat.set_shader_parameter("mode", 4)
	mat.set_shader_parameter("color", LILAC_LIGHT)
	mat.set_shader_parameter("color2", LILAC_DARK)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.8
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.03
	add_child(mi)


## Um gomo da casca, entre dois ângulos, fechado por dentro.
func _shard_mesh(from: float, to: float) -> ArrayMesh:
	var a := Vector3(cos(from), 0, sin(from))
	var b := Vector3(cos(to), 0, sin(to))
	var mid := (a + b) * 0.18 + Vector3.UP * 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PROFILE.size() - 1:
		var y0 := Vector3.UP * float(PROFILE[i][0])
		var y1 := Vector3.UP * float(PROFILE[i + 1][0])
		var r0: float = PROFILE[i][1]
		var r1: float = PROFILE[i + 1][1]
		_face(st, [y0 + a * r0, y0 + b * r0, y1 + b * r1, y1 + a * r1], mid)
		_face(st, [y0, y0 + a * r0, y1 + a * r1, y1], mid)
		_face(st, [y0, y0 + b * r0, y1 + b * r1, y1], mid)
	_face(st, [Vector3.ZERO, a * float(PROFILE[0][1]), b * float(PROFILE[0][1])], mid)
	return st.commit()


## Face chata virada para longe de `inside`.
static func _face(st: SurfaceTool, points: Array, inside: Vector3) -> void:
	for i in range(1, points.size() - 1):
		var p := [points[0], points[i], points[i + 1]]
		var n: Vector3 = (p[0] - p[2]).cross(p[0] - p[1])
		if n.length_squared() < 1e-10:
			continue
		if n.dot(p[0] - inside) < 0.0:
			p = [p[0], p[2], p[1]]
			n = -n
		for v: Vector3 in p:
			st.set_normal(n.normalized())
			st.add_vertex(v)


## Gema de duas pontas.
func _gem(radius: float, height: float, color: Color, glow: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0)) * radius
		var b := Vector3(cos(TAU * (i + 1) / 4.0), 0, sin(TAU * (i + 1) / 4.0)) * radius
		for tip: float in [height * 0.5, -height * 0.5]:
			_face(st, [Vector3.UP * tip, a, b], Vector3.ZERO)
	return _piece(st.commit(), color, glow)


func _piece(mesh: Mesh, color: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, glow)
	add_child(mi)
	return mi


static func _mat(color: Color, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission_color", color)
	m.set_shader_parameter("emission_energy", glow)
	return m


static func _cone(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m
