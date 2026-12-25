class_name MobModels
extends RefCounted
## Modelos (só o visual, sem comportamento) dos inimigos da caverna, montados
## com formas simples no mesmo estilo do mago. Frente em +Z, pés em y = 0.
##
##   var slime := MobModels.build(&"slime")
##   var forte := MobModels.build(&"slime", true)   # maior e avermelhado
##
## Comuns: morcego, slime, esqueleto, cogumelo, larva.
## Mini-chefes: slime_rei, capitao.
## Depois do timer: fantasma, fantasma_antigo, fantasma_roxo, fantasma_vermelho.

const TOON := preload("res://shaders/toon_char.gdshader")
const BLOB := preload("res://shaders/blob_shadow.gdshader")

const STRONG_SCALE := 1.45
const STRONG_TINT := Color("a8101c")

var _tint := 0.0   # quanto as cores puxam para o vermelho (0 a 1)
var _head: Node3D  # cabeça (inclinada para o rosto aparecer visto de cima)


static func build(kind: StringName, strong := false) -> Node3D:
	var b := MobModels.new()
	var root := Node3D.new()
	root.name = String(kind).to_pascal_case()
	var size := 1.0
	if strong:
		b._tint = 0.5
		size = STRONG_SCALE
	match kind:
		&"morcego":
			b._bat(root)
		&"slime":
			b._slime(root)
		&"esqueleto":
			b._skeleton(root)
		&"cogumelo":
			b._mushroom(root)
		&"larva":
			b._larva(root)
		&"slime_rei":
			b._tint = 0.5
			size = 2.3
			b._slime(root)
			b._crown(root)
		&"capitao":
			b._tint = 0.4
			size = 1.65
			b._skeleton(root)
			b._captain_gear(root)
		&"fantasma":
			b._ghost(root, Color("cfe2ff"), Color("1d2340"))
			size = 0.9
		&"fantasma_antigo":
			b._ghost(root, Color("63c9ae"), Color("0f2b2a"))
			size = 1.05
		&"fantasma_roxo":
			b._ghost(root, Color("9358d6"), Color("fff0a8"))
			size = 1.2
		&"fantasma_vermelho":
			b._ghost(root, Color("d63c34"), Color("ffe25a"))
			size = 1.45
	if kind == &"larva":
		size *= 1.2
	root.scale = Vector3.ONE * size
	return root


# ---------------------------------------------------------------- inimigos

func _bat(r: Node3D) -> void:
	_shadow(r, Vector2(0.4, 0.3))
	var body := Color("5a3d78")
	var skin := Color("8a5fa8")
	_part(r, _sph(0.14), body, Vector3(0, 0.55, 0))
	_part(r, _sph(0.11), body, Vector3(0, 0.66, 0.07))
	for s: int in [1, -1]:
		_part(r, _cone(0.045, 0.14), body, Vector3(0.07 * s, 0.8, 0.05), Vector3(0, 0, -20.0 * s))
		_part(r, _sph(0.026), Color("ffd34a"), Vector3(0.045 * s, 0.68, 0.17), Vector3.ZERO,
				Vector3.ONE, 1.6)
		_part(r, _cone(0.012, 0.05), Color("f4f0e8"), Vector3(0.028 * s, 0.6, 0.17), Vector3(180, 0, 0))
		var wing := _part(r, _wing(s), skin, Vector3(0.09 * s, 0.6, -0.02), Vector3(-38, 12.0 * s, 10.0 * s))
		_part(wing, _box(Vector3(0.3, 0.025, 0.025)), body, Vector3(0.16 * s, 0.09, 0),
				Vector3(0, 0, 14.0 * s))


func _slime(r: Node3D) -> void:
	_shadow(r, Vector2(0.72, 0.56))
	# o forte muda para vermelho (verde misturado com vermelho daria marrom)
	var body := Color("5ec247") if _tint == 0.0 else Color("d8483c")
	_part(r, _sph(0.3), body.darkened(0.25), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.12, 0.25, 1.12))
	_part(r, _sph(0.29), body, Vector3(0, 0.19, 0), Vector3.ZERO, Vector3(1.0, 0.78, 1.0))
	_part(r, _sph(0.07), body.lightened(0.55), Vector3(-0.12, 0.35, 0.13), Vector3.ZERO, Vector3(1, 0.7, 1), 0.25)
	for s: int in [1, -1]:
		_part(r, _box(Vector3(0.06, 0.09, 0.03)), Color("12200f"), Vector3(0.095 * s, 0.28, 0.27))
		_part(r, _box(Vector3(0.022, 0.026, 0.01)), Color.WHITE, Vector3(0.095 * s + 0.012, 0.31, 0.29),
				Vector3.ZERO, Vector3.ONE, 0.5)
	_part(r, _box(Vector3(0.1, 0.025, 0.02)), Color("12200f"), Vector3(0, 0.18, 0.29))


func _skeleton(r: Node3D) -> void:
	_shadow(r, Vector2(0.5, 0.4))
	var bone := Color("e6dfc8")
	var dark := Color("1a1220")
	for s: int in [1, -1]:
		_part(r, _cyl(0.035, 0.03, 0.36), bone, Vector3(0.085 * s, 0.2, 0))
		_part(r, _box(Vector3(0.09, 0.05, 0.14)), bone, Vector3(0.09 * s, 0.025, 0.03))
	_part(r, _box(Vector3(0.22, 0.08, 0.1)), bone, Vector3(0, 0.4, 0))
	_part(r, _cyl(0.028, 0.028, 0.28), bone, Vector3(0, 0.56, -0.02))
	for i in 3:
		_part(r, _box(Vector3(0.26 - i * 0.035, 0.035, 0.12)), bone, Vector3(0, 0.66 - i * 0.075, 0.01))
	# braço esquerdo caído, direito segurando a espada
	_part(r, _cyl(0.028, 0.026, 0.34), bone, Vector3(-0.19, 0.53, 0), Vector3(0, 0, -16))
	_part(r, _cyl(0.028, 0.026, 0.26), bone, Vector3(0.2, 0.57, 0.04), Vector3(-28, 0, 34))
	_part(r, _box(Vector3(0.05, 0.42, 0.025)), Color("a7adb8"), Vector3(0.31, 0.7, 0.11), Vector3(14, 0, -18))
	_part(r, _box(Vector3(0.15, 0.04, 0.05)), Color("8a5a32"), Vector3(0.26, 0.52, 0.08), Vector3(14, 0, -18))
	# caveira
	_head = Node3D.new()
	_head.position = Vector3(0, 0.89, 0)
	_head.rotation_degrees.x = -34.0
	r.add_child(_head)
	_part(_head, _sph(0.17), bone, Vector3.ZERO)
	_part(_head, _box(Vector3(0.17, 0.08, 0.12)), bone, Vector3(0, -0.145, 0.07))
	for s: int in [1, -1]:
		_part(_head, _box(Vector3(0.085, 0.085, 0.05)), dark, Vector3(0.068 * s, -0.005, 0.158))
		_part(_head, _sph(0.022), Color("ff6a3a"), Vector3(0.068 * s, -0.01, 0.188), Vector3.ZERO, Vector3.ONE, 2.0)
	_part(_head, _box(Vector3(0.035, 0.04, 0.03)), dark, Vector3(0, -0.075, 0.165))
	_part(_head, _box(Vector3(0.11, 0.022, 0.02)), dark, Vector3(0, -0.14, 0.135))


func _mushroom(r: Node3D) -> void:
	_shadow(r, Vector2(0.66, 0.5))
	var stem := Color("e8d7b2")
	var cap := Color("8e55ad")
	_part(r, _cyl(0.15, 0.2, 0.6), stem, Vector3(0, 0.3, 0))
	var top := Node3D.new()
	top.position = Vector3(0, 0.6, -0.03)
	top.rotation_degrees.x = -16.0
	r.add_child(top)
	_part(top, _cyl(0.29, 0.29, 0.04), cap.darkened(0.45), Vector3.ZERO)
	_part(top, _dome(0.34, 0.3), cap, Vector3(0, 0.01, 0))
	var spots := [Vector3(-0.15, 0.24, 0.12), Vector3(0.17, 0.22, 0.13), Vector3(0.02, 0.31, -0.02),
			Vector3(0.05, 0.14, 0.28), Vector3(-0.26, 0.12, 0.11), Vector3(0.27, 0.1, -0.05)]
	for p: Vector3 in spots:
		_part(top, _sph(0.052), Color("f2e6c8"), p, Vector3.ZERO, Vector3(1.1, 0.6, 1.1))
	for s: int in [1, -1]:
		_part(r, _box(Vector3(0.055, 0.09, 0.04)), Color("23131f"), Vector3(0.068 * s, 0.26, 0.175))
		_part(r, _box(Vector3(0.09, 0.028, 0.04)), Color("23131f"), Vector3(0.072 * s, 0.35, 0.165),
				Vector3(0, 0, 18.0 * s))
	# esporos soltos no ar (o ataque dele)
	for p: Vector3 in [Vector3(-0.48, 0.5, 0.1), Vector3(0.5, 0.72, 0), Vector3(0.45, 0.28, 0.2),
			Vector3(-0.4, 0.86, -0.1)]:
		_part(r, _sph(0.032), Color("b8ff7a"), p, Vector3.ZERO, Vector3.ONE, 1.3)


func _larva(r: Node3D) -> void:
	_shadow(r, Vector2(0.7, 0.45))
	var body := Color("d99a6a")
	var body_2 := Color("b9744e")
	var segments := [
		[Vector3(-0.25, 0.08, -0.14), 0.085],
		[Vector3(-0.13, 0.11, -0.07), 0.115],
		[Vector3(0.02, 0.13, 0.0), 0.14],
		[Vector3(0.18, 0.16, 0.07), 0.155],
	]
	for i in segments.size():
		_part(r, _sph(segments[i][1]), body if i % 2 == 1 else body_2, segments[i][0])
	var head := Vector3(0.2, 0.17, 0.12)
	for s: int in [1, -1]:
		var side := Vector3(0.8, 0, -0.6) * (0.065 * s)
		_part(r, _sph(0.048), Color("1a0f10"), head + side + Vector3(0.04, 0.11, 0.09))
		_part(r, _cone(0.032, 0.12), Color("5a2a22"), head + side * 1.4 + Vector3(0.09, -0.05, 0.14),
				Vector3(80, 32, 0))


func _crown(r: Node3D) -> void:
	var gold := Color("f0bc3c")
	_part(r, _cyl(0.13, 0.12, 0.07), gold, Vector3(0, 0.43, -0.02), Vector3.ZERO, Vector3.ONE, 0.15, false)
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2.0
		_part(r, _cone(0.034, 0.09), gold, Vector3(cos(a) * 0.11, 0.5, sin(a) * 0.11 - 0.02),
				Vector3.ZERO, Vector3.ONE, 0.15, false)
	_part(r, _sph(0.028), Color("6fd8ff"), Vector3(0, 0.44, 0.11), Vector3.ZERO, Vector3.ONE, 1.4, false)


func _captain_gear(r: Node3D) -> void:
	var iron := Color("6e7686")
	var horn := Color("efe3c2")
	_part(_head, _dome(0.18, 0.14), iron, Vector3(0, 0.085, -0.035), Vector3(-12, 0, 0), Vector3.ONE, 0.0, false)
	_part(_head, _cyl(0.19, 0.19, 0.035), iron.darkened(0.25), Vector3(0, 0.09, -0.035), Vector3(-12, 0, 0),
			Vector3.ONE, 0.0, false)
	for s: int in [1, -1]:
		_part(_head, _cone(0.05, 0.22), horn, Vector3(0.21 * s, 0.19, -0.04), Vector3(0, 0, -50.0 * s),
				Vector3.ONE, 0.0, false)
	# escudo redondo no braço esquerdo
	_part(r, _cyl(0.17, 0.17, 0.04), Color("8a5a32"), Vector3(-0.27, 0.46, 0.12), Vector3(90, 0, 0),
			Vector3.ONE, 0.0, false)
	_part(r, _sph(0.055), iron, Vector3(-0.27, 0.46, 0.14), Vector3.ZERO, Vector3.ONE, 0.0, false)


## `body` já é a cor do tipo de fantasma (não passa pelo vermelho dos fortes).
func _ghost(r: Node3D, body: Color, eyes: Color) -> void:
	_shadow(r, Vector2(0.46, 0.34))
	var glow := 0.16
	_part(r, _sph(0.24), body, Vector3(0, 0.72, 0), Vector3.ZERO, Vector3.ONE, glow)
	_part(r, _cyl(0.235, 0.26, 0.3), body, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, glow)
	for i in 7:
		var a := TAU * i / 7.0
		_part(r, _cone(0.085, 0.2), body, Vector3(cos(a) * 0.18, 0.33, sin(a) * 0.18),
				Vector3(180, 0, 0), Vector3.ONE, glow)
	for s: int in [1, -1]:
		_part(r, _sph(0.07), body, Vector3(0.29 * s, 0.57, 0.05), Vector3(0, 0, 35.0 * s),
				Vector3(1.3, 0.8, 0.8), glow)
		_part(r, _sph(0.048), eyes, Vector3(0.085 * s, 0.76, 0.215), Vector3.ZERO, Vector3(1, 1.35, 0.6),
				1.2 if eyes.v > 0.6 else 0.0)
	_part(r, _sph(0.035), Color("1d1026"), Vector3(0, 0.65, 0.235), Vector3.ZERO, Vector3(1, 1.3, 0.5))


# ---------------------------------------------------------------- peças

func _part(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO,
		scl := Vector3.ONE, emission := 0.0, tinted := true) -> MeshInstance3D:
	var c := col.lerp(STRONG_TINT, _tint) if tinted else col
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("self_light", 0.16)
	if emission > 0.0:
		m.set_shader_parameter("emission_color", c)
		m.set_shader_parameter("emission_energy", emission)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _shadow(parent: Node3D, size: Vector2) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = BLOB
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position.y = 0.015
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Asa de morcego (lado `s`: 1 direita, -1 esquerda), com as duas faces.
static func _wing(s: int) -> ArrayMesh:
	var pts := PackedVector2Array([Vector2(0, 0.06), Vector2(0.15, 0.17), Vector2(0.39, 0.14),
			Vector2(0.32, 0.02), Vector2(0.35, -0.08), Vector2(0.23, -0.04), Vector2(0.18, -0.13),
			Vector2(0.09, -0.05), Vector2(0, -0.08)])
	var idx := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [1, -1]:
		st.set_normal(Vector3(0, 0, side))
		for t in range(0, idx.size(), 3):
			var tri := [pts[idx[t]], pts[idx[t + 1]], pts[idx[t + 2]]]
			# sentido horário visto de quem olha a face (convenção do Godot)
			var clockwise: bool = (tri[1] - tri[0]).cross(tri[2] - tri[0]) * s * side < 0.0
			if not clockwise:
				tri.reverse()
			for p: Vector2 in tri:
				st.add_vertex(Vector3(p.x * s, p.y, 0.0))
	return st.commit()


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 12
	m.rings = 1
	return m


static func _cone(radius: float, h: float) -> CylinderMesh:
	return _cyl(0.0, radius, h)


static func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	return m


static func _dome(r: float, h: float) -> SphereMesh:
	var m := _sph(r)
	m.is_hemisphere = true
	m.height = h
	return m


static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m
