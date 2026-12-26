extends "res://entities/enemies/dark_models.gd"
## Ferramentas de modelagem dos vendedores e do lobby, por cima das que os
## inimigos já usam (ossos, placas, correntes, cristais): roupas com dobras,
## gemas, chamas, luzes e a junção das peças paradas numa malha só.

const FLAME := preload("res://shaders/flame.gdshader")
const PUFF := preload("res://shaders/fx_puff.gdshader")

const INK := Color("120d1a")
const BRASS := Color("b8893a")
const BRASS_DARK := Color("6e4a22")
const IRON := Color("3c3944")
const IRON_LIGHT := Color("625e6e")
const WOOD := Color("5a3a26")
const WOOD_DARK := Color("38231a")
const BONE := Color("b8ad92")


## Corpo torneado: cada anel é [altura, raio x, raio z, avanço z]. As dobras
## afundam a parede e pintam o fundo com `dark` (a sombra de tinta).
func _lathe(parent: Node3D, rings: Array, col: Color, dark: Color, sides := 18, folds := 6, depth := 0.0,
		emission := 0.0) -> void:
	var pts: Array = []
	var valley: Array[bool] = []
	for j in sides:
		valley.append(depth > 0.0 and cos(TAU * (j + 0.5) / sides * folds) < -0.15)
	for i in rings.size():
		var ring: Array = rings[i]
		var fade := 1.0 - float(i) / rings.size()  # dobra mais funda na barra
		var row := PackedVector3Array()
		for j in sides:
			var a := TAU * j / sides
			var k := 1.0 + depth * fade * cos(a * folds)
			var off: float = ring[3] if ring.size() > 3 else 0.0
			row.append(Vector3(-cos(a) * float(ring[1]) * k, ring[0], sin(a) * float(ring[2]) * k + off))
		pts.append(row)
	var tools := [SurfaceTool.new(), SurfaceTool.new()]
	var used := [false, false]
	for st: SurfaceTool in tools:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
	var last := pts.size() - 1
	for j in sides:
		var k := (j + 1) % sides
		var which := 1 if valley[j] else 0
		used[which] = true
		for i in last:
			_tri(tools[which], pts[i][j], pts[i + 1][j], pts[i + 1][k])
			_tri(tools[which], pts[i][j], pts[i + 1][k], pts[i][k])
		var top: Array = rings[last]
		var cap := Vector3(0, top[0], top[3] if top.size() > 3 else 0.0)
		if float(top[1]) > 0.001:
			_tri(tools[which], cap, pts[last][k], pts[last][j])
	for i in 2:
		if used[i]:
			(tools[i] as SurfaceTool).generate_normals()
			_add(parent, (tools[i] as SurfaceTool).commit(), [col, dark][i], Vector3.ZERO, Vector3.ONE, emission)


## Lasca de cristal com duas pontas; os lados alternam as cores.
func _gem(parent: Node3D, radius: float, up: float, down: float, colors: Array, emission := 0.5, sides := 4) -> void:
	for c in colors.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for j in sides:
			if j % colors.size() != c:
				continue
			var a := Vector3(-cos(TAU * j / sides), 0, sin(TAU * j / sides)) * radius
			var b := Vector3(-cos(TAU * (j + 1) / sides), 0, sin(TAU * (j + 1) / sides)) * radius
			_tri(st, a, Vector3.UP * up, b)
			_tri(st, a, b, Vector3.DOWN * down)
		st.generate_normals()
		_add(parent, st.commit(), colors[c], Vector3.ZERO, Vector3.ONE, emission)


## Caixa girada (graus).
func _crate(parent: Node3D, size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := _add(parent, m, col, pos, Vector3.ONE, emission)
	mi.rotation_degrees = rot
	return mi


## Chama em pixel, sempre virada para a câmera.
func _flame(parent: Node3D, pos: Vector3, size: Vector2, colors := [], energy := 2.2) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = FLAME
	mat.set_shader_parameter("seed", absf(pos.x * 31.0 + pos.z * 57.0 + size.x * 11.0))
	mat.set_shader_parameter("energy", energy)
	if colors.size() == 3:
		mat.set_shader_parameter("outer", colors[0])
		mat.set_shader_parameter("mid", colors[1])
		mat.set_shader_parameter("core", colors[2])
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _candle(parent: Node3D, pos: Vector3, height: float, radius := 0.045) -> void:
	_tube(parent, [pos, pos + Vector3.UP * height], [radius * 1.15, radius], Color("d8c9a4"), 6)
	_flame(parent, pos + Vector3.UP * (height + 0.09), Vector2(0.13, 0.22))


static func glow_light(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float, shadow := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.0
	light.shadow_enabled = shadow
	light.shadow_bias = 0.08
	light.shadow_normal_bias = 1.5
	light.position = pos
	parent.add_child(light)
	return light


## Fagulhas em losango que sobem devagar dentro de uma caixa.
static func sparkles(parent: Node3D, pos: Vector3, box: Vector3, colors: Array, amount := 24, size := 0.07,
		life := 3.0, rise := 0.35) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = rise * 0.4
	p.initial_velocity_max = rise
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.7, Color.WHITE)
	p.color_ramp = ramp
	var start := Gradient.new()
	start.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	start.set_color(0, colors[0])
	start.set_color(1, colors[-1])
	start.set_offset(1, 0.5)
	p.color_initial_ramp = start
	var mat := ShaderMaterial.new()
	mat.shader = PUFF
	mat.set_shader_parameter("shape", 1)
	mat.set_shader_parameter("energy", 1.9)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


## Junta as peças irmãs do mesmo material numa malha só. As juntas (Node3D)
## continuam separadas, então o que se mexe continua se mexendo.
static func merge(node: Node) -> void:
	var groups := {}
	for child in node.get_children():
		var mi := child as MeshInstance3D
		if mi == null:
			merge(child)
			continue
		if mi.material_override == null or mi.get_child_count() > 0:
			continue
		if not groups.has(mi.material_override):
			groups[mi.material_override] = []
		groups[mi.material_override].append(mi)
	for mat: Material in groups:
		var list: Array = groups[mat]
		if list.size() < 2:
			continue
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		for mi: MeshInstance3D in list:
			var turn := mi.transform.basis.inverse().transposed()
			for s in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
						else PackedInt32Array(range(v.size()))
				for i in order:
					verts.append(mi.transform * v[i])
					normals.append((turn * n[i]).normalized())
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = verts
		out[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		var one := MeshInstance3D.new()
		one.mesh = mesh
		one.material_override = mat
		one.cast_shadow = (list[0] as MeshInstance3D).cast_shadow
		for mi: MeshInstance3D in list:
			node.remove_child(mi)
			mi.free()
		node.add_child(one)
