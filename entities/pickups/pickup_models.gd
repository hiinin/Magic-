class_name PickupModels
extends RefCounted
## Modelos (só o visual) do que o inimigo solta ao morrer: os poderes e os
## cristais de XP. Ficam flutuando, com um anel no chão na cor do poder.
##
##   var ima := PickupModels.build(&"ima")
##
## Poderes: ima, furia, pressa, ampulheta, bomba, escudo, pocao.
## Experiência: xp_pequeno, xp_medio, xp_grande.

const TOON := preload("res://shaders/toon_char.gdshader")
const BLOB := preload("res://shaders/blob_shadow.gdshader")


static func build(kind: StringName) -> Node3D:
	var b := PickupModels.new()
	var root := Node3D.new()
	root.name = String(kind).to_pascal_case()
	var gems := {
		&"xp_pequeno": [Color("2ec4ff"), 1.25],
		&"xp_medio": [Color("9a48ff"), 1.6],
		&"xp_grande": [Color("ffb51f"), 2.1],
	}
	if gems.has(kind):
		b._shadow(root, Vector2(0.26, 0.2))
		b._gem(_tilted(root, 0.22), gems[kind][0])
		root.scale = Vector3.ONE * gems[kind][1]
		return root
	var ring := {&"ima": "ff5a5a", &"furia": "ff8a2a", &"pressa": "5affa0", &"ampulheta": "8fdcff",
			&"bomba": "b07aff", &"escudo": "5a9dff", &"pocao": "ff6a8a"}
	b._base(root, Color(ring[kind]))
	var icon := _tilted(root, 0.48)
	match kind:
		&"ima":
			b._magnet(icon)
		&"furia":
			b._fury(icon)
		&"pressa":
			b._boot(icon)
		&"ampulheta":
			b._hourglass(icon)
		&"bomba":
			b._bomb(icon)
		&"escudo":
			b._shield(icon)
		&"pocao":
			b._potion(icon)
	return root


## Nó inclinado para trás em volta da altura `center`: a câmera olha de cima,
## e assim o desenho do item aparece de frente.
static func _tilted(root: Node3D, center: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position.y = center
	pivot.rotation_degrees.x = -34.0
	root.add_child(pivot)
	var icon := Node3D.new()
	icon.position.y = -center
	pivot.add_child(icon)
	return icon


func _magnet(r: Node3D) -> void:
	var red := Color("e0393f")
	# ferradura: arco de blocos, com as pontas de metal para cima
	for i in 9:
		var a := PI + PI * i / 8.0
		_part(r, _box(Vector3(0.13, 0.13, 0.12)), red, Vector3(cos(a) * 0.2, 0.46 + sin(a) * 0.2, 0),
				Vector3(0, 0, rad_to_deg(a)), 0.12)
	for s: int in [1, -1]:
		_part(r, _box(Vector3(0.13, 0.13, 0.12)), red, Vector3(0.2 * s, 0.54, 0), Vector3.ZERO, 0.12)
		_part(r, _box(Vector3(0.13, 0.1, 0.12)), Color("dfe6f2"), Vector3(0.2 * s, 0.655, 0), Vector3.ZERO, 0.25)


func _fury(r: Node3D) -> void:
	_part(r, _box(Vector3(0.14, 0.42, 0.05)), Color("ffb347"), Vector3(0, 0.55, 0), Vector3.ZERO, 0.7)
	_part(r, _cyl(0.0, 0.1, 0.13), Color("ffd27a"), Vector3(0, 0.825, 0), Vector3.ZERO, 0.7)
	_part(r, _box(Vector3(0.32, 0.07, 0.09)), Color("b8322c"), Vector3(0, 0.32, 0), Vector3.ZERO, 0.2)
	_part(r, _cyl(0.035, 0.035, 0.14), Color("6b4a2a"), Vector3(0, 0.22, 0))
	_part(r, _sph(0.05), Color("ff4a3a"), Vector3(0, 0.14, 0), Vector3.ZERO, 0.8)


func _boot(r: Node3D) -> void:
	var leather := Color("2fae6a")
	_part(r, _cyl(0.11, 0.1, 0.3), leather, Vector3(-0.06, 0.48, 0), Vector3.ZERO, 0.15)
	_part(r, _box(Vector3(0.34, 0.14, 0.18)), leather, Vector3(0.05, 0.32, 0), Vector3.ZERO, 0.15)
	_part(r, _box(Vector3(0.36, 0.05, 0.2)), Color("6b4a2a"), Vector3(0.05, 0.23, 0))
	_part(r, _cyl(0.125, 0.125, 0.06), Color("f0bc3c"), Vector3(-0.06, 0.62, 0), Vector3.ZERO, 0.2)
	for i in 3:
		_part(r, _box(Vector3(0.34 - i * 0.07, 0.065, 0.03)), Color("eefcff"),
				Vector3(-0.28 + 0.02 * i, 0.68 - i * 0.11, 0.06), Vector3(0, 0, -34.0 + i * 10.0), 0.6)


func _hourglass(r: Node3D) -> void:
	var glass := Color("a9e6ff")
	var sand := Color("ffc93c")
	_part(r, _cyl(0.11, 0.19, 0.13), sand, Vector3(0, 0.335, 0), Vector3.ZERO, 0.3)
	_part(r, _cyl(0.025, 0.11, 0.13), glass, Vector3(0, 0.465, 0), Vector3.ZERO, 0.35)
	_part(r, _cyl(0.11, 0.025, 0.13), sand, Vector3(0, 0.595, 0), Vector3.ZERO, 0.3)
	_part(r, _cyl(0.19, 0.11, 0.13), glass, Vector3(0, 0.725, 0), Vector3.ZERO, 0.35)
	for y: float in [0.25, 0.81]:
		_part(r, _cyl(0.23, 0.23, 0.045), Color("8a5a32"), Vector3(0, y, 0))


func _bomb(r: Node3D) -> void:
	_part(r, _sph(0.22), Color("3c2a63"), Vector3(0, 0.44, 0), Vector3.ZERO, 0.12)
	_part(r, _sph(0.06), Color("8f6adf"), Vector3(-0.09, 0.53, 0.16), Vector3.ZERO, 0.5)
	_part(r, _cyl(0.07, 0.07, 0.08), Color("8a8fa0"), Vector3(0.05, 0.66, 0), Vector3(0, 0, -16))
	_part(r, _cyl(0.018, 0.018, 0.14), Color("d8bb8a"), Vector3(0.11, 0.74, 0), Vector3(0, 0, -45))
	_part(r, _sph(0.055), Color("ffe25a"), Vector3(0.17, 0.8, 0), Vector3.ZERO, 2.0)
	for s: Array in [[0.0, 0.11], [90.0, 0.11], [180.0, 0.11]]:
		var a := deg_to_rad(s[0])
		_part(r, _box(Vector3(0.05, 0.018, 0.018)), Color("ff8a2a"),
				Vector3(0.17 + cos(a) * s[1], 0.8 + sin(a) * s[1], 0), Vector3(0, 0, s[0]), 1.6)


func _shield(r: Node3D) -> void:
	var outline := PackedVector2Array([Vector2(-0.25, 0.23), Vector2(0, 0.29), Vector2(0.25, 0.23),
			Vector2(0.23, -0.05), Vector2(0.13, -0.2), Vector2(0, -0.29), Vector2(-0.13, -0.2),
			Vector2(-0.23, -0.05)])
	_part(r, _slab(outline, 0.07), Color("f0bc3c"), Vector3(0, 0.5, 0), Vector3.ZERO, 0.2)
	var inner := PackedVector2Array()
	for p in outline:
		inner.append(p * 0.76)
	_part(r, _slab(inner, 0.07), Color("3565d8"), Vector3(0, 0.51, 0.03), Vector3.ZERO, 0.25)
	_part(r, _box(Vector3(0.055, 0.26, 0.02)), Color("bfe4ff"), Vector3(0, 0.51, 0.1), Vector3.ZERO, 0.6)
	_part(r, _box(Vector3(0.2, 0.055, 0.02)), Color("bfe4ff"), Vector3(0, 0.54, 0.09), Vector3.ZERO, 0.6)


func _potion(r: Node3D) -> void:
	_part(r, _sph(0.2), Color("e8344e"), Vector3(0, 0.38, 0), Vector3.ZERO, 0.35)
	_part(r, _cyl(0.065, 0.08, 0.16), Color("cfe8f5"), Vector3(0, 0.62, 0), Vector3.ZERO, 0.2)
	_part(r, _cyl(0.09, 0.09, 0.04), Color("cfe8f5"), Vector3(0, 0.71, 0), Vector3.ZERO, 0.2)
	_part(r, _cyl(0.06, 0.05, 0.08), Color("8a5a32"), Vector3(0, 0.77, 0))
	_part(r, _box(Vector3(0.04, 0.12, 0.02)), Color("fff2f4"), Vector3(0, 0.39, 0.2), Vector3.ZERO, 0.8)
	_part(r, _box(Vector3(0.12, 0.04, 0.02)), Color("fff2f4"), Vector3(0, 0.39, 0.2), Vector3.ZERO, 0.8)


func _gem(r: Node3D, col: Color) -> void:
	var top := _part(r, _cyl(0.0, 0.11, 0.16), col.lightened(0.2), Vector3(0, 0.3, 0), Vector3(0, 45, 0), 0.45)
	var low := _part(r, _cyl(0.11, 0.0, 0.16), col, Vector3(0, 0.14, 0), Vector3(0, 45, 0), 0.25)
	(top.mesh as CylinderMesh).radial_segments = 4
	(low.mesh as CylinderMesh).radial_segments = 4


# ---------------------------------------------------------------- peças

## Sombra e anel no chão, na cor do poder (destaca do cenário).
func _base(r: Node3D, col: Color) -> void:
	_shadow(r, Vector2(0.5, 0.4))
	var torus := TorusMesh.new()
	torus.inner_radius = 0.36
	torus.outer_radius = 0.43
	torus.rings = 32
	torus.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = m
	mi.position.y = 0.01
	mi.scale = Vector3(1, 0.15, 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)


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


func _part(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO,
		emission := 0.0) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("self_light", 0.2)
	if emission > 0.0:
		m.set_shader_parameter("emission_color", col)
		m.set_shader_parameter("emission_energy", emission)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## Placa com o contorno dado (plano XY) e espessura `depth`.
static func _slab(outline: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(outline)
	var z := depth * 0.5
	st.set_normal(Vector3(0, 0, 1))
	for t in range(0, idx.size(), 3):
		var tri := [outline[idx[t]], outline[idx[t + 1]], outline[idx[t + 2]]]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]) > 0.0:
			tri.reverse()
		for p: Vector2 in tri:
			st.add_vertex(Vector3(p.x, p.y, z))
	# bordas
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		if n.dot((a + b) * 0.5) < 0.0:
			n = -n
		st.set_normal(Vector3(n.x, n.y, 0))
		var quad := [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(quad[k])
	return st.commit()


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 12
	m.rings = 1
	return m


static func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	return m


static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m
