class_name FireSpells
extends RefCounted
## Fogo: Nova de Brasas (Q), Muralha de Fogo (E), Meteoro (R) e o rastro do
## dash.

const E := Elements.FOGO


static func _flames(amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var p := ElementFx.particles([Color(1.0, 0.8, 0.22), Elements.color(E), Elements.color(E, "dark"),
			Color(0.12, 0.05, 0.04, 0.0)], amount, lifetime, size, ElementFx.Shape.FLAME, 1.3)
	p.direction = Vector3.UP
	ElementFx.shrink(p, 1.0, 0.15)
	return p


## Anel de fogo que se abre em volta do mago.
static func nova(world: Node, center: Vector3) -> void:
	const RADIUS := 3.5
	var pos := Vector3(center.x, 0.0, center.z)
	ElementFx.shockwave(world, pos, RADIUS * 1.1, E, 0.4, 0.22)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 7.0, 8.0, 0.5)
	ElementFx.ground(world, pos, RADIUS, ElementFx.Ground.SCORCH, Elements.color(E),
			Elements.color(E, "dark"), 2.5)
	PixelCamera.shake(3.0, 0.25)
	# coroas de chamas que nascem de dentro para fora
	var node := Node3D.new()
	world.add_child(node)
	var tw := node.create_tween()
	for i in 4:
		var r := RADIUS * (i + 1) / 4.0
		tw.tween_callback(func() -> void:
			var p := _flames(int(14 * r), 0.42, 0.42)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = r
			p.emission_ring_inner_radius = r - 0.25
			p.emission_ring_height = 0.15
			p.spread = 15.0
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 2.0
			ElementFx.puff(world, pos + Vector3.UP * 0.2, p)
			for t: Node3D in Combat.targets(node):
				var d := Combat.flat_distance(t.global_position, pos)
				if d <= r + 0.3 and d > r - RADIUS / 4.0 + 0.3 or (i == 0 and d <= r + 0.3):
					Combat.hit(t, 25.0, E, (t.global_position - pos).normalized())
					Combat.status(t).apply(E))
		tw.tween_interval(0.07)
	tw.tween_interval(0.5)
	tw.tween_callback(node.queue_free)


## Parede de chamas atravessada na direção da mira.
static func wall(world: Node, center: Vector3, dir: Vector3) -> void:
	const TIME := 3.5
	var across := Vector3(-dir.z, 0.0, dir.x).normalized()
	var points: Array = []
	for i in 9:
		var p := Vector3(center.x, 0.0, center.z) + across * (i - 4) * 0.55
		points.append(p)
		var f := _flames(18, 0.6, 0.45)
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		f.emission_box_extents = Vector3(0.28, 0.05, 0.2)
		f.spread = 7.0
		f.initial_velocity_min = 1.4
		f.initial_velocity_max = 2.8
		f.preprocess = 0.0
		world.add_child(f)
		f.global_position = p + Vector3.UP * 0.15
		f.emitting = true
		var tw := f.create_tween()
		tw.tween_interval(TIME)
		tw.tween_callback(func() -> void: f.emitting = false)
		tw.tween_interval(0.7)
		tw.tween_callback(f.queue_free)
		ElementFx.ground(world, p, 0.55, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), TIME)
		ElementFx.sparks(world, p + Vector3.UP * 0.3, E, 5, 3.0)
	for k: int in [2, 6]:
		ElementFx.light(world, points[k] + Vector3.UP, Elements.color(E), 4.0, 5.0, TIME)
	SpellZone.line(world, points, 0.45, TIME, 0.35, 6.0, E)
	PixelCamera.shake(1.5, 0.2)


## Marca o chão e derruba um meteoro.
static func meteor(world: Node, center: Vector3) -> void:
	const RADIUS := 3.5
	const FALL := 0.9
	var pos := Vector3(center.x, 0.0, center.z)
	var warn := ElementFx.ground(world, pos, RADIUS, ElementFx.Ground.TELEGRAPH,
			Elements.color(E), Elements.color(E, "dark"), 0.0, 0.05)
	var warn_mat := warn.material_override as ShaderMaterial

	var rock := Node3D.new()
	world.add_child(rock)
	var start := pos + Vector3(-5.0, 11.0, -2.0)
	rock.global_position = start
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.85
	sphere.height = 1.7
	sphere.radial_segments = 9
	sphere.rings = 5
	ball.mesh = sphere
	var mat := MagicFx.material()
	mat.set_shader_parameter("color", Color(0.24, 0.09, 0.07))
	mat.set_shader_parameter("edge_color", Color(1.0, 0.5, 0.1))
	mat.set_shader_parameter("energy", 1.0)
	mat.set_shader_parameter("rim", 0.6)
	ball.material_override = mat
	rock.add_child(ball)
	for i in 6:
		var crack := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.09, 0.09)
		crack.mesh = box
		crack.material_override = ElementFx.flat_material(Color(1.0, 0.75, 0.2), 2.0)
		var n := Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(0.2, 1)).normalized()
		crack.position = n * 0.84
		crack.rotation = Vector3(randf() * 3.0, randf() * 3.0, randf() * 3.0)
		ball.add_child(crack)
	var tail := _flames(80, 0.6, 0.9)
	tail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	tail.emission_sphere_radius = 0.55
	tail.spread = 20.0
	tail.initial_velocity_max = 1.0
	rock.add_child(tail)
	tail.emitting = true
	var glow := OmniLight3D.new()
	glow.light_color = Elements.color(E)
	glow.light_energy = 6.0
	glow.omni_range = 7.0
	rock.add_child(glow)

	var tw := rock.create_tween()
	tw.tween_method(func(t: float) -> void:
		warn_mat.set_shader_parameter("progress", t)
		rock.global_position = start.lerp(pos + Vector3.UP * 0.4, t * t)
		ball.rotation = Vector3(t * 7.0, t * 4.0, 0.0), 0.0, 1.0, FALL)
	tw.tween_callback(func() -> void:
		warn.queue_free()
		ElementFx.explosion(world, pos, RADIUS, E)
		ElementFx.shockwave(world, pos, RADIUS * 2.0, E, 0.6, 0.1)
		ElementFx.shards(world, pos + Vector3.UP * 0.4, Color(0.5, 0.2, 0.12), 40, 9.0)
		ScreenFx.flash(Color(1.0, 0.65, 0.3), 0.5, 0.4)
		PixelCamera.shake(7.0, 0.6)
		for i in 7:
			var a := TAU * i / 7.0
			var p := pos + Vector3(cos(a), 0, sin(a)) * RADIUS * 0.75
			var f := _flames(24, 0.7, 0.55)
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			f.emission_sphere_radius = 0.2
			f.spread = 6.0
			f.initial_velocity_min = 2.0
			f.initial_velocity_max = 5.0
			f.explosiveness = 0.5
			ElementFx.puff(world, p + Vector3.UP * 0.2, f)
		Combat.area(rock, pos, RADIUS, 150.0, E)
		SpellZone.spawn(world, pos, RADIUS * 0.7, 3.0, 0.5, 5.0, E, ElementFx.Ground.FIRE)
		rock.queue_free())


## Rastro em chamas entre o começo e o fim do dash.
static func dash_trail(world: Node, from: Vector3, to: Vector3) -> void:
	var points: Array = []
	for i in 6:
		var p := from.lerp(to, i / 5.0)
		p.y = 0.0
		points.append(p)
		ElementFx.ground(world, p, 0.5, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), 2.0)
		var f := _flames(8, 0.5, 0.35)
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 0.2
		f.spread = 10.0
		f.initial_velocity_min = 0.6
		f.initial_velocity_max = 1.6
		f.explosiveness = 0.2
		ElementFx.puff(world, p + Vector3.UP * 0.15, f)
	SpellZone.line(world, points, 0.45, 2.0, 0.4, 4.0, E)
