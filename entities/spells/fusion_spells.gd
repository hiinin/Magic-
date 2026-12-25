class_name FusionSpells
extends RefCounted
## As habilidades das fusões: Gêiseres Escaldantes (Vapor), Feixe de Plasma
## e Vórtice Glacial (Tormenta).


## Fogo + gelo: gêiseres estouram em volta da mira e deixam vapor.
static func geysers(world: Node, center: Vector3) -> void:
	var pos := Vector3(center.x, 0.0, center.z)
	var node := Node3D.new()
	world.add_child(node)
	var spots: Array[Vector3] = [pos]
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		spots.append(pos + Vector3(cos(a), 0, sin(a)) * 2.3)
	var tw := node.create_tween()
	for i in spots.size():
		var p := spots[i]
		var mark: StringName = Elements.GELO if i % 2 == 0 else Elements.FOGO
		tw.tween_callback(func() -> void:
			var warn := ElementFx.ground(world, p, 1.2, ElementFx.Ground.TELEGRAPH,
					Elements.color(Elements.VAPOR), Elements.color(Elements.VAPOR, "dark"), 0.0, 0.05)
			var mat := warn.material_override as ShaderMaterial
			var w := warn.create_tween()
			w.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.3)
			w.tween_callback(func() -> void:
				_erupt(world, p, mark)
				warn.queue_free()))
		tw.tween_interval(0.13)
	tw.tween_interval(1.0)
	tw.tween_callback(node.queue_free)


static func _erupt(world: Node, p: Vector3, mark: StringName) -> void:
	var column := ElementFx.particles([Color(1, 1, 1), Color(1.0, 0.82, 0.92),
			Color(Elements.color(Elements.VAPOR), 0.5), Color(0.4, 0.2, 0.45, 0.0)],
			46, 0.7, 0.45, ElementFx.Shape.DOT, 1.25)
	column.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	column.emission_sphere_radius = 0.25
	column.direction = Vector3.UP
	column.spread = 9.0
	column.initial_velocity_min = 3.0
	column.initial_velocity_max = 8.0
	column.damping_min = 3.0
	column.damping_max = 6.0
	column.explosiveness = 0.55
	ElementFx.shrink(column, 0.6, 1.6)
	ElementFx.puff(world, p + Vector3.UP * 0.2, column)
	ElementFx.shockwave(world, p, 1.7, Elements.VAPOR, 0.35)
	ElementFx.light(world, p + Vector3.UP, Elements.color(Elements.VAPOR), 5.0, 5.0, 0.4)
	ElementFx.sparks(world, p + Vector3.UP * 0.4, Elements.FOGO, 8, 4.0)
	ElementFx.shards(world, p + Vector3.UP * 0.4, Elements.color(Elements.GELO), 6, 4.0)
	PixelCamera.shake(2.5, 0.15)
	Combat.area(world, p, 1.3, 30.0, mark)
	# a nuvem que fica
	var steam := ElementFx.particles([Color(1, 0.95, 0.98, 0.0), Color(0.93, 0.85, 0.93, 0.5),
			Color(0.6, 0.45, 0.65, 0.0)], 14, 1.3, 0.8, ElementFx.Shape.DOT, 1.0)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.8
	steam.direction = Vector3.UP
	steam.initial_velocity_max = 0.45
	world.add_child(steam)
	steam.global_position = p + Vector3.UP * 0.55
	steam.emitting = true
	var tw := steam.create_tween()
	tw.tween_interval(2.5)
	tw.tween_callback(func() -> void: steam.emitting = false)
	tw.tween_interval(1.4)
	tw.tween_callback(steam.queue_free)
	SpellZone.spawn(world, p, 1.2, 2.5, 0.5, 4.0, mark)


## Fogo + raio: os dois cajados juntam um feixe que segue a mira.
static func plasma_beam(world: Node, player: Node3D) -> void:
	var beam := PlasmaBeam.new()
	beam.player = player
	world.add_child(beam)


class PlasmaBeam extends Node3D:
	const TIME := 2.0
	const REACH := 9.0
	const HEIGHT := 0.95

	var player: Node3D
	var _t := 0.0
	var _tick := 0.0
	var _count := 0
	var _dir := Vector3.ZERO
	var _arcs: Array[LightningArc] = []
	var _beam: Array[MeshInstance3D] = []
	var _orbs: Array[MeshInstance3D] = []
	var _end_sparks: CPUParticles3D
	var _light: OmniLight3D

	func _ready() -> void:
		_dir = player.aim_direction()
		# miolo do feixe: cilindros retos, um dentro do outro
		for s: Array in [[0.3, Elements.color(Elements.PLASMA, "dark"), 1.3, 0.55],
				[0.2, Elements.color(Elements.PLASMA), 1.6, 0.9],
				[0.09, Elements.color(Elements.PLASMA, "core"), 2.2, 1.0]]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = s[0]
			cyl.bottom_radius = s[0]
			cyl.height = 1.0
			cyl.radial_segments = 10
			cyl.rings = 1
			var mat := ElementFx.flat_material(s[1], s[2])
			mat.set_shader_parameter("fade", s[3])
			mat.render_priority = _beam.size() + 1
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 16.0
			add_child(mi)
			_beam.append(mi)
		# os dois fios, um de cada cajado, e dois enrolando o feixe
		for element: StringName in [Elements.FOGO, Elements.RAIO, Elements.PLASMA, Elements.RAIO]:
			var arc := LightningArc.spawn(self, Vector3.ZERO, Vector3.ZERO, element, 0.06, 0.0)
			arc.jitter = 0.22
			_arcs.append(arc)
		for r: float in [0.34, 0.55]:
			var mat := MagicFx.material()
			mat.set_shader_parameter("color", Elements.color(Elements.PLASMA, "core"))
			mat.set_shader_parameter("edge_color", Elements.color(Elements.PLASMA))
			mat.set_shader_parameter("energy", 2.0)
			mat.set_shader_parameter("rim", 0.6)
			var sphere := SphereMesh.new()
			sphere.radius = r
			sphere.height = r * 2.0
			var mi := MeshInstance3D.new()
			mi.mesh = sphere
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_orbs.append(mi)
		_end_sparks = ElementFx.particles([Elements.color(Elements.PLASMA, "core"),
				Elements.color(Elements.PLASMA), Elements.color(Elements.PLASMA, "dark")],
				40, 0.35, 0.14, ElementFx.Shape.DOT, 1.8)
		_end_sparks.spread = 180.0
		_end_sparks.initial_velocity_min = 2.0
		_end_sparks.initial_velocity_max = 6.0
		ElementFx.shrink(_end_sparks)
		add_child(_end_sparks)
		_end_sparks.emitting = true
		_light = OmniLight3D.new()
		_light.light_color = Elements.color(Elements.PLASMA)
		_light.light_energy = 4.0
		_light.omni_range = 6.0
		add_child(_light)
		_update(0.0)

	func _process(delta: float) -> void:
		_t += delta
		_update(delta)
		if _t >= TIME:
			ElementFx.explosion(get_parent(), _end_sparks.global_position * Vector3(1, 0, 1), 1.8, Elements.PLASMA)
			Combat.area(self, _end_sparks.global_position, 1.8, 30.0, Elements.RAIO)
			queue_free()

	func _update(delta: float) -> void:
		# o feixe vira devagar: dá para varrer a área
		var want: Vector3 = player.aim_direction()
		_dir = _dir.slerp(want, 1.0 - exp(-6.0 * delta)).normalized() if _dir.dot(want) > -0.99 else want
		var base: Vector3 = player.global_position * Vector3(1, 0, 1) + Vector3.UP * HEIGHT
		var from := base + _dir * 0.8
		var grow := minf(1.0, _t / 0.15)
		var length := REACH * grow
		var query := PhysicsRayQueryParameters3D.create(base, base + _dir * length, 1)
		var list: Array[RID] = [(player as CollisionObject3D).get_rid()]
		for t: Node3D in Combat.targets(self):
			list.append((t as CollisionObject3D).get_rid())
		query.exclude = list
		var wall := get_world_3d().direct_space_state.intersect_ray(query)
		var end: Vector3 = wall.position if not wall.is_empty() else base + _dir * length

		var span := end - from
		var thick := (1.0 + 0.18 * sin(_t * 40.0)) * (1.0 if _t < TIME - 0.2 else maxf(0.05, (TIME - _t) / 0.2))
		for mi: MeshInstance3D in _beam:
			var basis := Basis(Quaternion(Vector3.UP, span.normalized()))
			mi.global_transform = Transform3D(basis.scaled_local(Vector3(thick, maxf(0.05, span.length()), thick)),
					from + span * 0.5)
		var model: MageModel = player.model
		_arcs[0].from = model.staff_tip(-1)
		_arcs[0].to = from
		_arcs[1].from = model.staff_tip(1)
		_arcs[1].to = from
		for i in [2, 3]:
			_arcs[i].from = from
			_arcs[i].to = end
		_orbs[0].global_position = from
		_orbs[1].global_position = end
		_orbs[0].scale = Vector3.ONE * thick
		_orbs[1].scale = Vector3.ONE * thick * (1.0 + 0.2 * sin(_t * 55.0))
		_end_sparks.global_position = end
		_light.global_position = from + span * 0.6 + Vector3.UP * 0.4
		PixelCamera.shake(1.0, 0.05)

		_tick -= delta
		if _tick <= 0.0 and delta > 0.0:
			_tick = 0.15
			_count += 1
			var mark: StringName = Elements.FOGO if _count % 2 == 0 else Elements.RAIO
			var flat := Vector3(end.x - from.x, 0.0, end.z - from.z)
			for t: Node3D in Combat.targets(self):
				var to := t.global_position - from
				to.y = 0.0
				var along := clampf(to.dot(_dir), 0.0, flat.length())
				if (to - _dir * along).length() <= 0.75:
					Combat.hit(t, 9.0, mark, _dir, true, _count % 3 != 0)


## Gelo + raio: um ciclone que avança.
static func vortex(world: Node, center: Vector3, dir: Vector3) -> void:
	var v := Vortex.new()
	v.direction = dir
	world.add_child(v)
	v.global_position = center * Vector3(1, 0, 1) + dir * 1.6


class Vortex extends Node3D:
	const TIME := 3.5
	const SPEED := 2.2
	const RADIUS := 1.8

	var direction := Vector3.FORWARD
	var _t := 0.0
	var _tick := 0.0
	var _arc := 0.0
	var _mark := 0.0
	var _count := 0
	var _rings: Array[MeshInstance3D] = []

	func _ready() -> void:
		# funil: anéis cada vez maiores, girando
		for i in 6:
			var mat := MagicFx.material()
			mat.set_shader_parameter("color", Elements.color(Elements.TORMENTA))
			mat.set_shader_parameter("edge_color", Elements.color(Elements.TORMENTA, "dark"))
			mat.set_shader_parameter("energy", 1.3)
			mat.set_shader_parameter("ring_outer", 1.0)
			mat.set_shader_parameter("ring_width", 0.2)
			mat.set_shader_parameter("fade", 0.62)
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE * (0.9 + i * 0.52)
			var mi := MeshInstance3D.new()
			mi.mesh = quad
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.rotation.x = -PI / 2.0
			mi.position.y = 0.15 + i * 0.38
			add_child(mi)
			_rings.append(mi)
		for s: Array in [[70, 0.18, ElementFx.Shape.DIAMOND], [40, 0.4, ElementFx.Shape.DOT]]:
			var p := ElementFx.particles([Color(1, 1, 1, 0.0), Color(0.85, 1.0, 0.98),
					Elements.color(Elements.TORMENTA), Color(Elements.color(Elements.TORMENTA, "dark"), 0.0)],
					s[0], 0.8, s[1], s[2], 1.4)
			p.local_coords = true
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = RADIUS * 0.8
			p.emission_ring_inner_radius = 0.2
			p.emission_ring_height = 0.2
			p.direction = Vector3.UP
			p.spread = 8.0
			p.initial_velocity_min = 1.0
			p.initial_velocity_max = 2.8
			p.orbit_velocity_min = 0.9
			p.orbit_velocity_max = 1.5
			add_child(p)
			p.emitting = true
		var light := OmniLight3D.new()
		light.light_color = Elements.color(Elements.TORMENTA)
		light.light_energy = 3.5
		light.omni_range = 6.0
		light.position.y = 1.5
		add_child(light)

	func _process(delta: float) -> void:
		_t += delta
		global_position += direction * SPEED * delta
		var grow := minf(1.0, _t / 0.3) * clampf((TIME - _t) / 0.3, 0.05, 1.0)
		scale = Vector3.ONE * grow
		for i in _rings.size():
			var r := _rings[i]
			r.position.x = sin(_t * 9.0 + i * 1.3) * 0.12 * (i * 0.4)
			r.position.z = cos(_t * 9.0 + i * 1.3) * 0.12 * (i * 0.4)
		_arc -= delta
		if _arc <= 0.0:
			_arc = 0.09
			var a := randf() * TAU
			var low := global_position + Vector3(cos(a) * 0.4, 0.15, sin(a) * 0.4)
			var high := global_position + Vector3(cos(a + 2.0) * 1.5, randf_range(1.4, 2.4), sin(a + 2.0) * 1.5)
			LightningArc.spawn(get_parent(), low, high, Elements.RAIO, 0.045, 0.12)
		_mark -= delta
		if _mark <= 0.0:
			_mark = 0.25
			ElementFx.ground(get_parent(), global_position, 1.3, ElementFx.Ground.FROST,
					Color(0.8, 1.0, 0.96), Elements.color(Elements.TORMENTA), 1.6)
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.3
			_count += 1
			var mark: StringName = Elements.GELO if _count % 2 == 0 else Elements.RAIO
			for t: Node3D in Combat.in_radius(self, global_position, RADIUS):
				LightningArc.spawn(get_parent(), global_position + Vector3.UP * 1.8,
						t.global_position + Vector3.UP * 0.8, Elements.TORMENTA, 0.05, 0.14)
				Combat.hit(t, 10.0, mark, direction, true, _count % 2 != 0)
		PixelCamera.shake(1.0, 0.05)
		if _t >= TIME:
			ElementFx.explosion(get_parent(), global_position, 2.2, Elements.TORMENTA, false)
			ElementFx.shards(get_parent(), global_position + Vector3.UP, Elements.color(Elements.GELO), 26, 7.0)
			Combat.area(self, global_position, 2.2, 35.0, Elements.GELO)
			queue_free()
