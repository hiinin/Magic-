class_name StormSpells
extends RefCounted
## Raio: Faísca Saltadora (ataque), Descarga (Q), Esfera Voltaica (E),
## Tempestade do Juízo (R) e o fio elétrico do dash.

const E := Elements.RAIO
const JUMP := 3.5  # alcance de cada pulo do raio


## Ataque instantâneo: pega o alvo mais próximo na linha da mira e pula.
static func attack(world: Node3D, from: Vector3, origin: Vector3, dir: Vector3, reach: float,
		damage: float, jumps: int) -> void:
	var best: Node3D = null
	var best_along := reach + 0.4
	for t: Node3D in Combat.targets(world):
		var to := t.global_position - origin
		to.y = 0.0
		var along := to.dot(dir)
		if along > 0.0 and along < best_along and (to - dir * along).length() < 0.75:
			best = t
			best_along = along
	var parent := world
	if best == null:
		var end := origin + dir * reach
		var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.8, end + Vector3.UP * 0.8, 1)
		var wall := world.get_world_3d().direct_space_state.intersect_ray(query)
		end = wall.position if not wall.is_empty() else end + Vector3.UP * 0.6
		LightningArc.spawn(parent, from, end, E, 0.075, 0.16)
		ElementFx.sparks(parent, end, E, 8, 3.0)
		ElementFx.light(parent, end, Elements.color(E), 2.5, 3.0, 0.15)
		return
	var hit := [best]
	var last := from
	var target := best
	var amount := damage
	for i in jumps + 1:
		var point := target.global_position + Vector3.UP * 0.8
		LightningArc.spawn(parent, last, point, E, 0.085 if i == 0 else 0.055, 0.18)
		ElementFx.sparks(parent, point, E, 8, 3.5)
		ElementFx.light(parent, point, Elements.color(E), 3.0, 3.5, 0.18)
		Combat.hit(target, amount, E, target.global_position - origin)
		amount *= 0.85
		last = point
		var next: Node3D = null
		for t: Node3D in Combat.in_radius(world, target.global_position, JUMP):
			if not t in hit:
				next = t
				break
		if next == null:
			break
		hit.append(next)
		target = next


## Um raio grosso cai do teto na mira e se espalha.
static func discharge(world: Node, center: Vector3) -> void:
	var pos := Vector3(center.x, 0.0, center.z)
	var warn := ElementFx.ground(world, pos, 1.8, ElementFx.Ground.TELEGRAPH,
			Elements.color(E), Elements.color(E, "dark"), 0.0, 0.05)
	var mat := warn.material_override as ShaderMaterial
	var tw := warn.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.16)
	tw.tween_callback(func() -> void:
		strike(world, pos, 1.8, 40.0, 0.2)
		ScreenFx.flash(Color(1.0, 0.97, 0.7), 0.35, 0.2)
		PixelCamera.shake(3.0, 0.2)
		var hit := Combat.in_radius(warn, pos, 1.8)
		for t: Node3D in Combat.in_radius(warn, pos, 5.0).filter(
				func(n: Node3D) -> bool: return not n in hit).slice(0, 4):
			LightningArc.spawn(world, pos + Vector3.UP * 0.5, t.global_position + Vector3.UP * 0.8, E, 0.07, 0.25)
			Combat.hit(t, 20.0, E, t.global_position - pos)
		warn.queue_free())


## Raio do teto até `pos`, com dano em volta.
static func strike(world: Node, pos: Vector3, radius: float, damage: float, time := 0.16) -> void:
	var top := pos + Vector3(randf_range(-1.5, 1.5), 10.0, randf_range(-0.8, 0.2))
	LightningArc.spawn(world, top, pos, E, 0.17 if radius > 1.2 else 0.11, time).jitter = 0.6
	LightningArc.spawn(world, top, pos, E, 0.04, time).jitter = 0.35
	ElementFx.explosion(world, pos, radius * 0.8, E)
	Combat.area(world, pos, radius, damage, E)


## Esfera lenta que dispara raios em quem está perto.
static func orb(world: Node, center: Vector3, dir: Vector3) -> void:
	var o := SparkOrb.new()
	o.direction = dir
	world.add_child(o)
	o.global_position = center + Vector3.UP * 0.9 + dir * 0.9


class SparkOrb extends Node3D:
	const TIME := 3.2
	const SPEED := 2.8

	var direction := Vector3.FORWARD
	var _t := 0.0
	var _zap := 0.0
	var _arc := 0.0

	func _ready() -> void:
		for s: Array in [[0.34, 0.55, Elements.color(E, "core"), Elements.color(E)],
				[0.5, 0.92, Elements.color(E), Elements.color(E, "dark")]]:
			var mat := MagicFx.material()
			mat.set_shader_parameter("color", s[2])
			mat.set_shader_parameter("edge_color", s[3])
			mat.set_shader_parameter("energy", 1.8)
			mat.set_shader_parameter("rim", s[1])
			mat.set_shader_parameter("fade", 1.0 if s[0] < 0.4 else 0.35)
			var sphere := SphereMesh.new()
			sphere.radius = s[0]
			sphere.height = s[0] * 2.0
			var mi := MeshInstance3D.new()
			mi.mesh = sphere
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		var light := OmniLight3D.new()
		light.light_color = Elements.color(E)
		light.light_energy = 3.5
		light.omni_range = 5.0
		add_child(light)

	func _process(delta: float) -> void:
		_t += delta
		global_position += direction * SPEED * delta
		scale = Vector3.ONE * (1.0 + 0.1 * sin(_t * 30.0))
		_arc -= delta
		if _arc <= 0.0:
			_arc = 0.07
			var a := global_position + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * 0.85
			LightningArc.spawn(get_parent(), global_position, a, E, 0.035, 0.09).jitter = 0.18
		_zap -= delta
		if _zap <= 0.0:
			_zap = 0.25
			for t: Node3D in Combat.in_radius(self, global_position, 3.0).slice(0, 3):
				LightningArc.spawn(get_parent(), global_position, t.global_position + Vector3.UP * 0.8, E, 0.06, 0.15)
				Combat.hit(t, 6.0, E, Vector3.ZERO, true, true)
		if _t >= TIME:
			ElementFx.explosion(get_parent(), global_position, 1.4, E, false)
			Combat.area(self, global_position, 1.4, 25.0, E)
			queue_free()


## Chuva de raios em volta do mago por alguns segundos.
static func judgment(world: Node, center: Vector3) -> void:
	const RADIUS := 7.0
	const TIME := 3.2
	var pos := Vector3(center.x, 0.0, center.z)
	ScreenFx.darken(0.55, TIME - 0.5, 0.3)
	var rune := ElementFx.ground(world, pos, RADIUS, ElementFx.Ground.RUNE, Elements.color(E),
			Elements.color(E, "dark"), TIME, 0.04)
	(rune.material_override as ShaderMaterial).set_shader_parameter("progress", 0.2)
	var node := Node3D.new()
	world.add_child(node)
	var tw := node.create_tween()
	tw.tween_interval(0.25)
	for i in 30:
		tw.tween_callback(func() -> void:
			var p: Vector3
			var near := Combat.in_radius(node, pos, RADIUS)
			if not near.is_empty() and i % 3 != 2:
				p = near[(i * 7) % near.size()].global_position
			else:
				var a := randf() * TAU
				p = pos + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * RADIUS
			p.y = 0.0
			strike(world, p, 1.0, 30.0)
			if i % 5 == 0:
				ScreenFx.flash(Color(0.9, 0.9, 1.0), 0.3, 0.12)
			PixelCamera.shake(2.5, 0.12))
		tw.tween_interval(0.095)
	tw.tween_callback(node.queue_free)


## Fio elétrico que fica um instante no caminho do dash.
static func dash_trail(world: Node, from: Vector3, to: Vector3) -> void:
	var up := Vector3.UP * 0.35
	var a := LightningArc.spawn(world, from + up, to + up, E, 0.07, 0.9)
	a.jitter = 0.4
	LightningArc.spawn(world, from + up * 2.0, to + up * 2.0, E, 0.035, 0.9)
	var points: Array = []
	for i in 7:
		var p := from.lerp(to, i / 6.0)
		p.y = 0.0
		points.append(p)
	ElementFx.ground(world, from.lerp(to, 0.5), 0.9, ElementFx.Ground.ELECTRIC, Elements.color(E),
			Elements.color(E, "dark"), 0.9)
	ElementFx.sparks(world, to + up, E, 12, 4.0)
	SpellZone.line(world, points, 0.45, 0.9, 0.3, 5.0, E)
