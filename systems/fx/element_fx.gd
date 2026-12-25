class_name ElementFx
extends RefCounted
## Peças dos efeitos dos elementos: partículas em pixel, ondas de choque,
## marcas no chão, clarões de luz, cacos e explosões. Tudo se apaga sozinho.

const PUFF := preload("res://shaders/fx_puff.gdshader")
const GROUND := preload("res://shaders/fx_ground.gdshader")
const FLAT := preload("res://shaders/fx_flat.gdshader")

enum Shape { DOT, DIAMOND, FLAME }
enum Ground { SCORCH, FROST, ELECTRIC, TELEGRAPH, RUNE, FIRE }


static func flat_material(col: Color, energy := 1.4) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLAT
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("energy", energy)
	return m


## Partículas em pixel. `colors` é a cor ao longo da vida (a transparência da
## cor também vale). Começa parado: quem chama ajusta e liga.
static func particles(colors: Array, amount: int, lifetime: float, size: float,
		shape := Shape.DOT, energy := 1.4) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.gravity = Vector3.ZERO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grad := Gradient.new()
	var offsets := PackedFloat32Array()
	var list := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / maxi(1, colors.size() - 1))
		list.append(colors[i])
	grad.offsets = offsets
	grad.colors = list
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := ShaderMaterial.new()
	mat.shader = PUFF
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("energy", energy)
	quad.material = mat
	p.mesh = quad
	return p


static func shrink(p: CPUParticles3D, start := 1.0, end := 0.0) -> void:
	var curve := Curve.new()
	curve.max_value = 4.0
	curve.add_point(Vector2(0.0, start))
	curve.add_point(Vector2(1.0, end))
	p.scale_amount_curve = curve


## Solta as partículas uma vez em `pos` e apaga o nó depois.
static func puff(parent: Node, pos: Vector3, p: CPUParticles3D) -> CPUParticles3D:
	p.one_shot = true
	p.explosiveness = maxf(p.explosiveness, 0.85)
	parent.add_child(p)
	p.global_position = pos
	p.restart()
	p.create_tween().tween_interval(p.lifetime + 0.15).finished.connect(p.queue_free)
	return p


## Faíscas que voam para todos os lados.
static func sparks(parent: Node, pos: Vector3, element: StringName, amount := 14, speed := 4.0) -> void:
	var p := particles([Elements.color(element, "core"), Elements.color(element),
			Elements.color(element, "dark")], amount, 0.38, 0.1, Shape.DOT, 1.7)
	p.spread = 180.0
	p.direction = Vector3.UP
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = 5.0
	p.damping_max = 9.0
	p.gravity = Vector3(0, -3.0, 0)
	shrink(p)
	puff(parent, pos, p)


## Nuvem (fumaça, vapor, neblina) que sobe devagar e se desfaz.
static func cloud(parent: Node, pos: Vector3, col: Color, amount := 10, radius := 0.4,
		lifetime := 0.9, size := 0.55) -> void:
	var p := particles([Color(col, 0.85), Color(col, 0.55), Color(col.darkened(0.4), 0.0)],
			amount, lifetime, size, Shape.DOT, 1.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.damping_min = 0.4
	p.damping_max = 0.9
	shrink(p, 0.8, 1.4)
	p.explosiveness = 0.9
	puff(parent, pos, p)


## Cacos (gelo, pedra) que saltam e caem.
static func shards(parent: Node, pos: Vector3, col: Color, amount := 12, speed := 4.5) -> void:
	var p := particles([col.lightened(0.5), col, Color(col.darkened(0.3), 0.2)],
			amount, 0.6, 0.2, Shape.DIAMOND, 1.3)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -12.0, 0)
	shrink(p, 1.0, 0.4)
	puff(parent, pos, p)


## Luz colorida que acende e apaga.
static func light(parent: Node, pos: Vector3, col: Color, energy := 4.0, radius := 5.0, time := 0.3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = 1.0
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time)
	tw.tween_callback(l.queue_free)
	return l


## Anel que se abre deitado no chão.
static func shockwave(parent: Node, pos: Vector3, radius: float, element: StringName,
		time := 0.35, width := 0.16) -> void:
	var mat := MagicFx.material()
	mat.set_shader_parameter("color", Elements.color(element))
	mat.set_shader_parameter("edge_color", Elements.color(element, "dark"))
	mat.set_shader_parameter("energy", 1.6)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.x = -PI / 2.0
	parent.add_child(mi)
	mi.global_position = Vector3(pos.x, 0.06, pos.z)
	var animate := func(t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 2.5)
		mat.set_shader_parameter("ring_outer", lerpf(0.08, 1.0, e))
		mat.set_shader_parameter("ring_width", lerpf(width * 2.0, width * 0.5, e))
		mat.set_shader_parameter("fade", 1.0 - t * t * t)
	animate.call(0.0)
	var tw := mi.create_tween()
	tw.tween_method(animate, 0.0, 1.0, time)
	tw.tween_callback(mi.queue_free)


## Marca no chão. Fica `time` segundos e some (time <= 0: quem chama apaga).
static func ground(parent: Node, pos: Vector3, radius: float, mode: int, col: Color, col2: Color,
		time := 2.0, height := 0.03) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("color", col)
	mat.set_shader_parameter("color2", col2)
	mat.set_shader_parameter("seed", randf() * 40.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = Vector3(pos.x, height + randf() * 0.008, pos.z)
	if time > 0.0:
		var tw := mi.create_tween()
		tw.tween_interval(maxf(0.0, time - 0.5))
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.5)
		tw.tween_callback(mi.queue_free)
	return mi


## Explosão completa de um elemento: clarão, anel, faíscas, fumaça e marca.
static func explosion(parent: Node, pos: Vector3, radius: float, element: StringName, mark := true) -> void:
	var main := Elements.color(element)
	var dark := Elements.color(element, "dark")
	MagicFx.burst(parent, pos + Vector3.UP * 0.3, radius * 1.7, 0.22, 0, Elements.color(element, "core"), main)
	shockwave(parent, pos, radius * 1.15, element, 0.32)
	light(parent, pos + Vector3.UP * 0.8, main, 3.0 + radius, 3.0 + radius * 2.0, 0.35)
	sparks(parent, pos + Vector3.UP * 0.3, element, int(10 + radius * 10), 3.0 + radius * 2.0)
	match element:
		Elements.FOGO:
			var p := particles([Color(1, 0.95, 0.6), main, dark, Color(dark.darkened(0.6), 0.0)],
					int(12 + radius * 14), 0.45, 0.38 + radius * 0.08, Shape.FLAME, 1.6)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = radius * 0.45
			p.direction = Vector3.UP
			p.spread = 90.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.5 + radius
			p.damping_min = 2.0
			p.damping_max = 4.0
			shrink(p, 1.1, 0.3)
			puff(parent, pos + Vector3.UP * 0.25, p)
			cloud(parent, pos + Vector3.UP * 0.4, Color(0.16, 0.12, 0.13), int(4 + radius * 4), radius * 0.4, 1.1)
			if mark:
				ground(parent, pos, radius, Ground.SCORCH, main, dark, 2.5)
		Elements.GELO:
			shards(parent, pos + Vector3.UP * 0.2, main, int(8 + radius * 8), 3.0 + radius)
			cloud(parent, pos + Vector3.UP * 0.2, Color(0.75, 0.9, 1.0), int(5 + radius * 4), radius * 0.6, 0.8, 0.4)
			if mark:
				ground(parent, pos, radius, Ground.FROST, Color(0.75, 0.93, 1.0), main, 2.2)
		Elements.RAIO:
			for i in int(3 + radius * 2):
				var a := randf() * TAU
				var end := pos + Vector3(cos(a), 0.0, sin(a)) * radius * randf_range(0.6, 1.1)
				LightningArc.spawn(parent, pos + Vector3.UP * 0.35, end + Vector3.UP * 0.05, element, 0.04, 0.18)
			if mark:
				ground(parent, pos, radius, Ground.ELECTRIC, main, dark, 0.7)
		_:
			cloud(parent, pos + Vector3.UP * 0.3, main.lightened(0.4), int(6 + radius * 6), radius * 0.5, 1.0)
