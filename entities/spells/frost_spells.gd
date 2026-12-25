class_name FrostSpells
extends RefCounted
## Gelo: Estacas Glaciais (Q), Nevasca (E), Zero Absoluto (R) e o rastro do
## dash.

const E := Elements.GELO


## Um tufo de estacas que brota do chão, fica um pouco e estilhaça.
static func spike_cluster(world: Node, pos: Vector3, size: float, stay: float) -> void:
	var node := Node3D.new()
	world.add_child(node)
	node.global_position = Vector3(pos.x, 0.0, pos.z)
	var light := ElementFx.flat_material(Color(0.85, 0.97, 1.0), 1.2)
	var mid := ElementFx.flat_material(Color(0.45, 0.76, 1.0), 1.1)
	var deep := ElementFx.flat_material(Color(0.2, 0.42, 0.85), 1.0)
	var spikes := [[0.0, 0.0, 1.35, 0.0, 0.0], [-0.28, 0.12, 0.8, 0.0, 26.0], [0.3, 0.05, 0.9, 0.0, -28.0],
			[0.08, 0.3, 0.55, 30.0, -8.0], [-0.1, -0.28, 0.7, -26.0, 12.0]]
	for i in spikes.size():
		var s: Array = spikes[i]
		var h: float = s[2] * size * randf_range(0.85, 1.15)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.17 * size
		cone.height = h
		cone.radial_segments = 4
		cone.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.material_override = light if i == 0 else (mid if i < 3 else deep)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pivot := Node3D.new()
		pivot.position = Vector3(s[0], 0.0, s[1]) * size
		pivot.rotation_degrees = Vector3(s[3], randf() * 90.0, s[4])
		mi.position.y = h * 0.5
		pivot.add_child(mi)
		node.add_child(pivot)
	node.scale = Vector3(1.0, 0.05, 1.0)
	var tw := node.create_tween()
	tw.tween_property(node, "scale:y", 1.15, 0.08)
	tw.tween_property(node, "scale:y", 1.0, 0.07)
	tw.tween_interval(stay)
	tw.tween_callback(func() -> void:
		ElementFx.shards(world, node.global_position + Vector3.UP * 0.4, Elements.color(E), 7, 3.0)
		node.queue_free())


## Linha de estacas na direção da mira.
static func spikes(world: Node, center: Vector3, dir: Vector3) -> void:
	var node := Node3D.new()
	world.add_child(node)
	var done := {}
	var tw := node.create_tween()
	for i in 8:
		var pos := Vector3(center.x, 0.0, center.z) + dir * (0.9 + i * 0.75)
		var size := 0.8 + i * 0.07
		tw.tween_callback(func() -> void:
			spike_cluster(world, pos, size, 1.1)
			ElementFx.ground(world, pos, 0.8, ElementFx.Ground.FROST, Color(0.75, 0.93, 1.0), Elements.color(E), 2.4)
			ElementFx.cloud(world, pos + Vector3.UP * 0.1, Color(0.8, 0.92, 1.0), 4, 0.3, 0.6, 0.35)
			PixelCamera.shake(1.5, 0.08)
			for t: Node3D in Combat.in_radius(node, pos, 0.75):
				if not done.has(t):
					done[t] = true
					Combat.hit(t, 22.0, E, dir)
					Combat.status(t).apply(E))
		tw.tween_interval(0.045)
	ElementFx.light(world, center + dir * 3.0 + Vector3.UP, Elements.color(E), 4.0, 7.0, 0.6)
	tw.tween_interval(0.2)
	tw.tween_callback(node.queue_free)


## Nevasca parada onde o mago mirou.
static func blizzard(world: Node, center: Vector3) -> void:
	const RADIUS := 3.0
	const TIME := 4.0
	var pos := Vector3(center.x, 0.0, center.z)
	var snow := ElementFx.particles([Color(1, 1, 1, 0.0), Color(1, 1, 1), Color(0.6, 0.85, 1.0), Color(0.4, 0.6, 1.0, 0.0)],
			150, 0.9, 0.11, ElementFx.Shape.DOT, 1.5)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(RADIUS * 0.8, 0.5, RADIUS * 0.8)
	snow.direction = Vector3(1.0, -1.0, 0.2)
	snow.spread = 12.0
	snow.initial_velocity_min = 3.0
	snow.initial_velocity_max = 4.5
	world.add_child(snow)
	snow.global_position = pos + Vector3(-1.0, 2.6, -0.2)
	snow.emitting = true
	var gust := ElementFx.particles([Color(0.85, 0.95, 1.0, 0.0), Color(0.75, 0.9, 1.0, 0.22), Color(0.6, 0.8, 1.0, 0.0)],
			20, 1.0, 0.5, ElementFx.Shape.DOT, 1.0)
	gust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	gust.emission_ring_axis = Vector3.UP
	gust.emission_ring_radius = RADIUS * 0.85
	gust.emission_ring_inner_radius = 0.3
	gust.emission_ring_height = 0.5
	gust.spread = 180.0
	gust.initial_velocity_max = 0.8
	gust.orbit_velocity_min = 0.25
	gust.orbit_velocity_max = 0.4
	gust.local_coords = true
	world.add_child(gust)
	gust.global_position = pos + Vector3.UP * 0.5
	gust.emitting = true
	var tw := snow.create_tween()
	tw.tween_interval(TIME)
	tw.tween_callback(func() -> void:
		snow.emitting = false
		gust.emitting = false)
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void:
		gust.queue_free()
		snow.queue_free())
	ElementFx.light(world, pos + Vector3.UP * 1.5, Elements.color(E), 3.5, 6.0, TIME)
	SpellZone.spawn(world, pos, RADIUS, TIME, 0.5, 6.0, E, ElementFx.Ground.FROST)


## Congela tudo ao redor e depois estilhaça.
static func absolute_zero(world: Node, center: Vector3) -> void:
	const RADIUS := 9.0
	var pos := Vector3(center.x, 0.0, center.z)
	ScreenFx.flash(Color(0.8, 0.95, 1.0), 0.8, 0.6)
	ScreenFx.darken(0.28, 1.9, 0.25)
	ElementFx.shockwave(world, pos, RADIUS, E, 0.55, 0.12)
	ElementFx.ground(world, pos, RADIUS, ElementFx.Ground.FROST, Color(0.75, 0.93, 1.0), Elements.color(E), 3.4, 0.022)
	ElementFx.light(world, pos + Vector3.UP * 2.0, Elements.color(E), 6.0, 11.0, 2.4)
	PixelCamera.shake(3.0, 0.3)
	for i in 14:
		var a := TAU * i / 14.0 + randf() * 0.3
		spike_cluster(world, pos + Vector3(cos(a), 0, sin(a)) * randf_range(1.8, 2.6), 0.75, 2.0)
	var node := Node3D.new()
	world.add_child(node)
	var caught: Array = []
	var tw := node.create_tween()
	for i in 5:
		var r := RADIUS * (i + 1) / 5.0
		tw.tween_callback(func() -> void:
			for t: Node3D in Combat.in_radius(node, pos, r):
				if not t in caught:
					caught.append(t)
					Combat.status(t).freeze(2.6))
		tw.tween_interval(0.09)
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void:
		ScreenFx.flash(Color(0.85, 0.97, 1.0), 0.55, 0.3)
		PixelCamera.shake(6.0, 0.45)
		for t: Node3D in caught:
			Combat.hit(t, 80.0, E, (t.global_position - pos).normalized(), false)
			Combat.status(t).thaw()
			ElementFx.shockwave(world, t.global_position, 1.4, E, 0.3)
			ElementFx.shards(world, t.global_position + Vector3.UP * 0.8, Color(0.85, 0.97, 1.0), 18, 6.0)
		node.queue_free())


## Gelo no chão por onde o mago passou.
static func dash_trail(world: Node, from: Vector3, to: Vector3) -> void:
	var points: Array = []
	for i in 6:
		var p := from.lerp(to, i / 5.0)
		p.y = 0.0
		points.append(p)
		ElementFx.ground(world, p, 0.65, ElementFx.Ground.FROST, Color(0.75, 0.93, 1.0), Elements.color(E), 2.2)
		ElementFx.shards(world, p + Vector3.UP * 0.1, Elements.color(E), 3, 2.0)
	SpellZone.line(world, points, 0.55, 2.2, 0.55, 3.0, E)
