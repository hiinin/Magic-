class_name StormSpells
extends RefCounted
## Raio: Faísca Saltadora (ataque), Descarga (Q), Esfera Voltaica (E),
## Tempestade do Juízo (R) e o fio elétrico do dash. `area` multiplica o
## tamanho de tudo, dano e desenho (1 = normal).

const E := Elements.RAIO
const JUMP := 3.5  # alcance de cada pulo do raio
const Sfx := preload("res://systems/audio/sfx.gd")


## Ataque instantâneo: pega o alvo mais próximo na linha da mira e pula.
## `sky` = o Dedo do Céu: um raio também cai do teto em cima dele.
static func attack(world: Node3D, from: Vector3, origin: Vector3, dir: Vector3, reach: float,
		damage: float, jumps: int, area: float, sky := false) -> void:
	var best: Node3D = null
	var best_along := reach + 0.4
	for t: Node3D in Combat.targets(world):
		var to := t.global_position - origin
		to.y = 0.0
		var along := to.dot(dir)
		if along > 0.0 and along < best_along and (to - dir * along).length() < 0.75 * area:
			best = t
			best_along = along
	if best == null:
		var end := origin + dir * reach
		var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.8, end + Vector3.UP * 0.8, 1)
		var wall := world.get_world_3d().direct_space_state.intersect_ray(query)
		end = wall.position if not wall.is_empty() else end + Vector3.UP * 0.6
		LightningArc.spawn(world, from, end, E, 0.075, 0.16)
		spark(world, end, E)
		return
	if sky:
		var spot := ElementFx.on_floor(best.global_position)
		Sfx.at(&"magia/raio_queda", spot)
		strike(world, spot, 1.1 * area, damage * 2.5)
		PixelCamera.shake(1.5, 0.12)
	var hit := [best]
	var last := from
	var target := best
	var amount := damage
	for i in jumps + 1:
		var point := target.global_position + Vector3.UP * 0.8
		LightningArc.spawn(world, last, point, E, 0.085 if i == 0 else 0.06, 0.18)
		spark(world, point, E)
		Combat.hit(target, amount, E, target.global_position - origin)
		amount *= 0.85
		last = point
		var next: Node3D = null
		for t: Node3D in Combat.in_radius(world, target.global_position, JUMP * area):
			if not t in hit:
				next = t
				break
		if next == null:
			break
		hit.append(next)
		target = next


## Estalo onde um raio encosta.
static func spark(world: Node, point: Vector3, element: StringName) -> void:
	SheetFx.play(world, StringName(String(element) + "_estalo"), point, {stand = 0.0, bias = 0.5})
	Sfx.at(StringName("acerto/" + element), point)
	ElementFx.light(world, point, Elements.color(element), 3.0, 3.5, 0.18)


## Raios que saltam de `pos` para até `count` alvos em volta, fora os de `skip`.
static func scatter_arcs(world: Node, pos: Vector3, reach: float, count: int, skip: Array, element: StringName,
		on_hit: Callable) -> void:
	for t: Node3D in Combat.in_radius(world, pos, reach).filter(
			func(n: Node3D) -> bool: return not n in skip).slice(0, count):
		var point := t.global_position + Vector3.UP * 0.8
		LightningArc.spawn(world, pos + Vector3.UP * 0.5, point, element, 0.07, 0.25)
		spark(world, point, element)
		on_hit.call(t)


## Um raio grosso cai do teto na mira e se espalha. Trovoada: mais dois caem nos alvos
## mais perto. Campo Elétrico: o chão continua ligado.
static func discharge(world: Node, center: Vector3, area: float) -> void:
	var radius := 1.8 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.telegraph(world, pos, radius, E, 0.16, func() -> void:
		Sfx.at(&"magia/raio_q", pos)
		strike(world, pos, radius, 40.0)
		ScreenFx.flash(Color(1.0, 0.97, 0.7), 0.35, 0.2)
		PixelCamera.shake(3.0, 0.2)
		scatter_arcs(world, pos, 5.0 * area, 4, Combat.in_radius(world, pos, radius), E,
				func(t: Node3D) -> void: Combat.hit(t, 20.0, E, Combat.away(pos, t)))
		if Combat.on(&"raio/campo"):
			field(world, pos, radius * 1.25, 3.0)
		if Combat.on(&"raio/trovoada"):
			for i in 2:
				ElementFx.after(world, 0.28 * (i + 1), _follow_bolt.bind(world, pos, i, area)))


## Trovoada: um raio menor no alvo da vez; sem alvo, ao lado do primeiro.
static func _follow_bolt(world: Node, center: Vector3, i: int, area: float) -> void:
	var near := Combat.in_radius(world, center, 6.0 * area)
	var spot := center + Vector3.RIGHT.rotated(Vector3.UP, i * PI + 0.6) * 2.2 * area
	if not near.is_empty():
		spot = ElementFx.on_floor(near[(i + 1) % near.size()].global_position)
	Sfx.at(&"magia/raio_queda", spot)
	strike(world, spot, 1.4 * area, 28.0)
	PixelCamera.shake(2.5, 0.15)


## Chão eletrificado, com arcos correndo dentro.
static func field(world: Node, pos: Vector3, radius: float, time: float) -> void:
	ElementFx.scar(world, pos, radius, E, time)
	ArcField.circle(world, pos, radius, E, time)
	ArcField.fence(world, SheetFx.ring(pos, radius * 0.95, 1.4), E, time, 0.25)
	SpellZone.spawn(world, pos, radius, time, 0.4, 7.0, E)

## Raio do teto até `pos`, com dano em volta.
static func strike(world: Node, pos: Vector3, radius: float, damage: float) -> void:
	SheetFx.play(world, &"raio_queda", pos, {bias = 0.3})
	ElementFx.explosion(world, pos, radius, E)
	Combat.area(world, pos, radius, damage, E)


## Esfera lenta que dispara raios em quem está perto. Com as Esferas Gêmeas,
## saem duas, abrindo para os lados. Com `guard` (Esfera Guardiã) ela gira em volta dele.
static func orb(world: Node, center: Vector3, dir: Vector3, area: float, guard: Node3D = null) -> void:
	for angle: float in ([0.4, -0.4] if Combat.on(&"raio/gemeas") else [0.0]):
		var o := SparkOrb.new()
		o.guard = guard
		o.time = 6.0 if guard else SparkOrb.TIME
		o.direction = dir.rotated(Vector3.UP, angle)
		o.area = area
		world.add_child(o)
		o.global_position = center + Vector3.UP * 0.9 + o.direction * 0.9


class SparkOrb extends Node3D:
	const TIME := 3.2
	const SPEED := 2.8
	const ORBIT := 2.0       # distância e giro quando guarda o mago
	const TURN := 2.4

	var direction := Vector3.FORWARD
	var area := 1.0
	var time := TIME
	var guard: Node3D
	var _t := 0.0
	var _zap := 0.0
	var _arc := 0.0

	func _ready() -> void:
		SheetFx.attach(self, SheetFx.pick(&"raio_orbe", 0.5 * area), Vector3.ZERO, {stand = 0.0, bias = 0.4})
		var light := OmniLight3D.new()
		light.light_color = Elements.color(E)
		light.light_energy = 3.5
		light.omni_range = 5.0 * area
		add_child(light)
		Sfx.loop(&"magia/raio_e", self, time + 0.2)

	func _process(delta: float) -> void:
		_t += delta
		if is_instance_valid(guard):
			var out := direction.rotated(Vector3.UP, _t * TURN) * ORBIT * minf(1.0, 0.45 + _t * 2.0)
			global_position = ElementFx.on_floor(guard.global_position) + Vector3.UP * 0.9 + out
		else:
			global_position += direction * SPEED * delta
		_arc -= delta
		if _arc <= 0.0:
			# fios até o chão, na borda do alcance: mostram até onde ela pega
			_arc = 0.11
			var a := randf() * TAU
			var end := global_position + Vector3(cos(a), 0.0, sin(a)) * 3.0 * area * randf_range(0.45, 0.95)
			LightningArc.spawn(get_parent(), global_position, ElementFx.on_floor(end) + Vector3.UP * 0.05, E, 0.035, 0.1)
		_zap -= delta
		if _zap <= 0.0:
			_zap = 0.25
			for t: Node3D in Combat.in_radius(self, global_position, 3.0 * area).slice(0, 3):
				var point := t.global_position + Vector3.UP * 0.8
				LightningArc.spawn(get_parent(), global_position, point, E, 0.06, 0.15)
				StormSpells.spark(get_parent(), point, E)
				Combat.hit(t, 6.0, E, Vector3.ZERO, true, true)
		if _t >= time:
			var pos := ElementFx.on_floor(global_position)
			Sfx.at(&"magia/raio_e_fim", pos)
			ElementFx.explosion(get_parent(), pos, 1.4 * area, E, false)
			Combat.area(self, pos, 1.4 * area, 25.0, E)
			queue_free()


## Chuva de raios em volta do mago por alguns segundos. Com o Olho da Tempestade
## ela acompanha `follow` e dura mais. Com o Juízo Final, acaba num raio gigante.
static func judgment(world: Node, center: Vector3, area: float, follow: Node3D = null) -> void:
	const STEP := 0.095
	var bolts := 46 if follow else 30
	var time := 0.35 + bolts * STEP
	var radius := 7.0 * area
	var pos := ElementFx.on_floor(center)
	ScreenFx.darken(0.55, time - 0.5, 0.3)
	Sfx.at(&"magia/raio_r", pos)
	var rune := ElementFx.ground(world, pos, radius, ElementFx.Ground.RUNE, Elements.color(E),
			Elements.color(E, "dark"), time, 0.04)
	(rune.material_override as ShaderMaterial).set_shader_parameter("progress", 0.2)
	if follow:
		rune.create_tween().set_loops().tween_callback(func() -> void:
			if is_instance_valid(follow):
				rune.global_position = Vector3(follow.global_position.x, rune.global_position.y, follow.global_position.z)).set_delay(0.016)
	if Combat.on(&"raio/juizo"):
		ElementFx.after(world, time - 0.35, _last_bolt.bind(world, pos, 4.0 * area))
	for i in bolts:
		ElementFx.after(world, 0.25 + i * STEP, func() -> void:
			var middle := ElementFx.on_floor(follow.global_position) if is_instance_valid(follow) else pos
			var p: Vector3
			var near := Combat.in_radius(world, middle, radius)
			if not near.is_empty() and i % 3 != 2:
				p = near[(i * 7) % near.size()].global_position
			else:
				var a := randf() * TAU
				p = middle + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * radius
			Sfx.at(&"magia/raio_queda", p)
			strike(world, ElementFx.on_floor(p), 1.0 * area, 30.0)
			if i % 5 == 0:
				ScreenFx.flash(Color(0.9, 0.9, 1.0), 0.3, 0.12)
			PixelCamera.shake(2.5, 0.12))


## Juízo Final: um silêncio, e o céu inteiro cai no meio.
static func _last_bolt(world: Node, pos: Vector3, radius: float) -> void:
	Sfx.hush(0.45)
	ElementFx.telegraph(world, pos, radius, E, 0.45, func() -> void:
		Sfx.at(&"magia/raio_juizo", pos)
		ScreenFx.flash(Color(1.0, 0.98, 0.85), 0.7, 0.45)
		PixelCamera.shake(8.0, 0.6)
		SheetFx.many(world, &"raio_queda", SheetFx.ring(pos, 0.5, 0.9), {bias = 0.6})
		SheetFx.many(world, &"raio_queda", SheetFx.ring(pos, radius * 0.7, 2.0), {delay = 0.08, bias = 0.3})
		ElementFx.explosion(world, pos, radius, E)
		ArcField.fence(world, SheetFx.ring(pos, radius * 0.95, 1.6), E, 0.6, 0.6)
		Combat.area(world, pos, radius, 120.0, E))


## Chegada do Trovão: um raio cai onde o dash termina.
static func dash_strike(world: Node, to: Vector3, area: float) -> void:
	var pos := ElementFx.on_floor(to)
	Sfx.at(&"magia/raio_queda", pos)
	strike(world, pos, 1.4 * area, 24.0)
	PixelCamera.shake(3.0, 0.18)


## Fio elétrico que fica um instante no caminho do dash.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 0.9
	var width := 0.45 * area
	var up := Vector3.UP * 0.35
	LightningArc.spawn(world, from + up, to + up, E, 0.08, TIME).jitter = 0.4
	LightningArc.spawn(world, from + up * 2.0, to + up * 2.0, E, 0.035, TIME)
	spark(world, from + up, E)
	spark(world, to + up, E)
	var points: Array = []
	for i in 7:
		points.append(ElementFx.on_floor(from.lerp(to, i / 6.0)))
		ElementFx.scar(world, points[i], width + 0.1, E, TIME)
	SpellZone.line(world, points, width, TIME, 0.3, 5.0, E)
