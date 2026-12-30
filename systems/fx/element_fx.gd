class_name ElementFx
extends RefCounted
## Peças dos efeitos dos elementos: explosões, ondas, avisos e marcas no chão,
## clarões de luz, partículas em pixel. Tudo se apaga sozinho.
##
## Os desenhos animados vêm das folhas (SheetFx). O que marca uma área (anel,
## marca no chão) usa sempre o raio exato do dano.

const PUFF := preload("res://shaders/fx_puff.gdshader")
const GROUND := preload("res://shaders/fx_ground.gdshader")
const FLAT := preload("res://shaders/fx_flat.gdshader")
const RING := preload("res://shaders/fx_ring.gdshader")

enum Shape { DOT, DIAMOND, FLAME }
enum Ground { SCORCH, FROST, ELECTRIC, TELEGRAPH, RUNE, FIRE }


static func on_floor(pos: Vector3) -> Vector3:
	return Vector3(pos.x, 0.0, pos.z)


## Chama `action` daqui a `time` segundos (pausa junto com o jogo).
static func after(parent: Node, time: float, action: Callable) -> void:
	var tw := parent.create_tween()
	tw.tween_interval(maxf(time, 0.001))
	tw.tween_callback(action)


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
	var mat := ShaderMaterial.new()
	mat.shader = RING
	mat.set_shader_parameter("color", Elements.color(element))
	mat.set_shader_parameter("edge_color", Elements.color(element, "dark"))
	mat.set_shader_parameter("energy", 1.6)
	mat.render_priority = -10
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
	mat.render_priority = -20  # sempre por baixo do que está em pé
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("color", col)
	mat.set_shader_parameter("color2", col2)
	mat.set_shader_parameter("seed", randf() * 40.0)
	mat.set_shader_parameter("plane_radius", radius)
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


## Aviso no chão: um círculo que enche em `time` segundos e chama `then`.
static func telegraph(parent: Node, pos: Vector3, radius: float, element: StringName, time: float,
		then: Callable) -> void:
	var line := Elements.color(element)
	var fill := Elements.color(element, "dark")
	var warn := ground(parent, pos, radius, Ground.TELEGRAPH, line, fill, 0.0, 0.05)
	var mat := warn.material_override as ShaderMaterial
	var tw := warn.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, time)
	tw.tween_callback(func() -> void:
		then.call()
		warn.queue_free())


## A marca que cada elemento deixa no chão.
static func scar(parent: Node, pos: Vector3, radius: float, element: StringName, time := 0.0) -> void:
	var main := Elements.color(element)
	var dark := Elements.color(element, "dark")
	match element:
		Elements.FOGO, Elements.PLASMA:
			ground(parent, pos, radius, Ground.SCORCH, main, dark, time if time > 0.0 else 2.5)
		Elements.GELO, Elements.TORMENTA:
			ground(parent, pos, radius, Ground.FROST, Elements.color(element, "core"), main, time if time > 0.0 else 2.2)
		Elements.VAPOR:
			# brasa roxa por baixo de uma geada lilás
			ground(parent, pos, radius, Ground.SCORCH, main, dark, time if time > 0.0 else 2.6)
			ground(parent, pos, radius, Ground.FROST, Color("efd2ff"), Color("8a5cf6"), time if time > 0.0 else 2.2, 0.045)
		Elements.RAIO:
			ground(parent, pos, radius, Ground.ELECTRIC, main, dark, time if time > 0.0 else 0.7)


## Coroas que nascem de dentro para fora: a frente de uma onda que leva
## `time` segundos até a borda.
static func crowns(parent: Node, sheet: StringName, pos: Vector3, radius: float, time: float,
		options := {}, spacing := 0.85) -> void:
	var rings := maxi(2, roundi(radius / 0.9))
	var points := PackedVector3Array()
	var delays := PackedFloat32Array()
	for i in rings:
		for p in SheetFx.ring(pos, radius * (i + 0.65) / rings, spacing, i * 1.7):
			points.append(p)
			delays.append(time * i / rings + randf() * 0.03)
	SheetFx.many(parent, sheet, points, options.merged({center = pos}), delays)


## Explosão completa de um elemento: desenho, anel, luz e marca no chão. `family` = outro
## desenho no lugar da explosão dele. `behind` = por trás de quem está no meio dela (o mago que
## acabou de chegar no dash continua aparecendo).
static func explosion(parent: Node, pos: Vector3, radius: float, element: StringName, mark := true, family := &"",
		behind := false) -> void:
	SheetFx.blast(parent, family if family != &"" else StringName(String(element) + "_explosao"),
			pos + Vector3.FORWARD * 0.45 if behind else pos, radius, {bias = 0.05, fold = true} if behind else {})
	shockwave(parent, pos, radius, element, 0.32)
	light(parent, pos + Vector3.UP * 0.8, Elements.color(element), 3.0 + radius, 3.0 + radius * 2.0, 0.35)
	if mark:
		scar(parent, pos, radius, element)
