class_name PlasmaSpells
extends RefCounted
## Plasma (raio + fogo): Esfera de Plasma (ataque), Relâmpago em Brasa (a
## Descarga transformada), Coroa de Plasma (a Nova transformada), Feixe de
## Plasma (R) e o rastro do dash. Os golpes alternam as marcas de fogo e raio
## para a Sobrecarga estourar. `area` multiplica dano e desenho (1 = normal).

const E := Elements.PLASMA
const FOGO := Elements.FOGO
const RAIO := Elements.RAIO
const Sfx := preload("res://systems/audio/sfx.gd")


## Ataque: esfera que explode e solta arcos nos vizinhos.
static func attack(world: Node3D, model: MageModel, origin: Vector3, height: float, dir: Vector3, reach: float,
		shot: int, area: float, power := 1.0) -> ElementBolt:
	var bolt := ElementBolt.new()
	bolt.element = E
	bolt.mark = FOGO if shot % 2 == 0 else RAIO
	bolt.direction = dir
	bolt.speed = 14.0
	bolt.damage = roundi(13 * power)
	bolt.max_distance = reach
	bolt.blast = 1.2 * area
	var other: StringName = RAIO if shot % 2 == 0 else FOGO
	bolt.on_blast = func(pos: Vector3) -> void:
		StormSpells.scatter_arcs(world, pos, bolt.blast + 2.4 * area, 2, Combat.in_radius(world, pos, bolt.blast), E,
				func(t: Node3D) -> void: Combat.hit(t, 7.0 * power, other, Combat.away(pos, t)))
	bolt.position = world.to_local(origin + Vector3.UP * height)
	# os dois cajados alimentam a esfera
	var muzzle := origin + Vector3.UP * (height + 0.1) + dir * 0.7
	for hand: int in [-1, 1]:
		LightningArc.spawn(world, model.staff_tip(hand), muzzle, FOGO if hand < 0 else RAIO, 0.05, 0.12).jitter = 0.15
	MagicFx.muzzle(world, muzzle, E)
	return bolt


## Descarga + fogo: o raio cai, incendeia quem pula e deixa uma poça de plasma.
static func ember_bolt(world: Node, center: Vector3, area: float) -> void:
	var radius := 2.0 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.telegraph(world, pos, radius, E, 0.16, func() -> void:
		SheetFx.play(world, &"plasma_queda", pos, {bias = 0.3})
		Sfx.at(&"magia/plasma_raio", pos)
		ElementFx.explosion(world, pos, radius, E)
		ScreenFx.flash(Color(1.0, 0.8, 0.6), 0.22, 0.2)
		PixelCamera.shake(4.0, 0.25)
		scatter_from(world, pos, radius, area)
		Combat.area(world, pos, radius, 45.0, RAIO)
		pool(world, pos, radius * 0.9, 2.4))


static func scatter_from(world: Node, pos: Vector3, radius: float, area: float) -> void:
	StormSpells.scatter_arcs(world, pos, 5.0 * area, 4, Combat.in_radius(world, pos, radius), E,
			func(t: Node3D) -> void:
				Combat.hit(t, 18.0, FOGO, Combat.away(pos, t))
				Combat.status(t).apply(FOGO))


## Poça de plasma: chão em brasa com raios estalando dentro. A que nasce de uma
## Sobrecarga não deixa marcas (`reacts` falso): senão uma puxaria a outra sem fim.
static func pool(world: Node, pos: Vector3, radius: float, time: float, reacts := true) -> void:
	ElementFx.ground(world, pos, radius, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), time)
	SheetFx.many(world, SheetFx.pick(&"plasma_chama", 0.75),
			SheetFx.scatter(pos, radius * 0.8, maxi(4, roundi(3.0 * radius * radius))), {time = time})
	ArcField.circle(world, pos, radius, E, time)
	var zone := SpellZone.spawn(world, pos, radius, time, 0.4, 4.0 if reacts else 6.0, E)
	if reacts:
		zone.marks = [FOGO, RAIO]


## Reator Aberto: a cada habilidade, uma onda de plasma sai do peito do mago.
static func reactor(world: Node, center: Vector3, area: float) -> void:
	var radius := 2.7 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.explosion(world, pos, radius, E)
	ElementFx.crowns(world, &"plasma_labareda", pos, radius, 0.16, {}, 1.2)
	ArcField.fence(world, SheetFx.ring(pos, radius * 0.95, 1.5), E, 0.35, 0.5)
	Sfx.at(&"magia/plasma_reator", pos)
	PixelCamera.shake(3.0, 0.2)
	Combat.area(world, pos, radius, 28.0, E)


## Nova + raio: a coroa de chamas se abre e em seguida descarrega na borda.
static func crown(world: Node, center: Vector3, area: float) -> void:
	const TIME := 0.28
	var radius := 3.6 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.crowns(world, &"plasma_labareda", pos, radius, TIME)
	Sfx.at(&"magia/plasma_fogo", pos)  # a descarga da borda já vem dentro dele
	ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 7.0, 4.0 + radius * 1.2, 0.6)
	ElementFx.scar(world, pos, radius, E)
	PixelCamera.shake(3.0, 0.25)
	Combat.wave(world, pos, radius, TIME, func(t: Node3D) -> void:
		Combat.hit(t, 26.0, FOGO, Combat.away(pos, t))
		Combat.status(t).apply(FOGO))
	ElementFx.after(world, TIME + 0.12, func() -> void:
		var edge := SheetFx.ring(pos, radius * 0.92, 2.2)
		ArcField.fence(world, edge, RAIO, 0.35, 0.5)
		for i in edge.size():
			LightningArc.spawn(world, pos + Vector3.UP * 0.8, edge[i] + Vector3.UP * 0.5, E, 0.07, 0.3)
			SheetFx.play(world, &"raio_estalo", edge[i] + Vector3.UP * 0.5, {stand = 0.0, bias = 0.4})
		PixelCamera.shake(3.0, 0.2)
		Combat.area(world, pos, radius, 16.0, RAIO))


## Quanto o feixe dura (o Feixe Solar dura mais).
static func beam_time() -> float:
	return 3.0 if Combat.on(&"plasma/solar") else 2.0


## Os dois cajados juntam um feixe que segue a mira. Tesoura de Plasma: dois, em V.
static func beam(world: Node, player: Node3D, area: float) -> void:
	var twin := Combat.on(&"plasma/tesoura")
	for turn: float in ([0.3, -0.3] if twin else [0.0]):
		var b := PlasmaBeam.new()
		b.player = player
		b.turn = turn
		b.power = 0.65 if twin else 1.0
		b.area = area * (1.4 if Combat.on(&"plasma/solar") else 1.0)
		b.time = beam_time()
		world.add_child(b)
	Sfx.play(&"magia/plasma")


class PlasmaBeam extends Node3D:
	const REACH := 9.0
	const HEIGHT := 0.95

	var player: Node3D
	var area := 1.0
	var time := 2.0
	var turn := 0.0      # quanto ele abre para o lado da mira
	var power := 1.0
	var _t := 0.0
	var _tick := 0.0
	var _boom := 0.0
	var _count := 0
	var _dir := Vector3.ZERO
	var _end := Vector3.ZERO
	var _arcs: Array[LightningArc] = []
	var _beam: SheetFx
	var _orbs: Array[SheetFx] = []
	var _light: OmniLight3D

	func _ready() -> void:
		_dir = player.aim_direction().rotated(Vector3.UP, turn)
		_beam = SheetFx.attach(self, SheetFx.pick(&"plasma_feixe", 0.75 * area), Vector3.ZERO,
				{direction = _dir, stand = 0.0, bias = 0.35})
		_beam.extra_cull_margin = 16.0
		for i in 2:
			_orbs.append(SheetFx.attach(self, &"plasma_orbe", Vector3.ZERO, {stand = 0.0, bias = 0.6}))
		# os dois fios, um de cada cajado, e um enrolando o feixe
		for element: StringName in [FOGO, RAIO, E]:
			var arc := LightningArc.spawn(self, Vector3.ZERO, Vector3.ZERO, element, 0.06, 0.0)
			arc.jitter = 0.22 if _arcs.size() < 2 else 0.7 * area
			_arcs.append(arc)
		_light = OmniLight3D.new()
		_light.light_color = Elements.color(E)
		_light.light_energy = 4.0
		_light.omni_range = 6.0
		add_child(_light)
		_update(0.0)

	func _process(delta: float) -> void:
		_t += delta
		_update(delta)
		if _t >= time:
			var pos := ElementFx.on_floor(_end)
			Sfx.at(&"magia/plasma_fim", pos)
			ElementFx.explosion(get_parent(), pos, 2.0 * area, E)
			Combat.area(self, pos, 2.0 * area, 45.0 * power, RAIO)
			queue_free()

	func _update(delta: float) -> void:
		# o feixe vira devagar: dá para varrer a área
		var want: Vector3 = player.aim_direction().rotated(Vector3.UP, turn)
		_dir = _dir.slerp(want, 1.0 - exp(-6.0 * delta)).normalized() if _dir.dot(want) > -0.99 else want
		var base: Vector3 = ElementFx.on_floor(player.global_position) + Vector3.UP * HEIGHT
		var from := base + _dir * 0.8
		var length := maxf(0.9, REACH * minf(1.0, _t / 0.15))
		length = maxf(0.9, Combat.reach_to_wall(self, base, _dir, length, player))
		_end = base + _dir * length

		_beam.stretch_between(from, _end)
		_beam.set_fade(clampf((time - _t) / 0.15, 0.0, 1.0))
		_orbs[0].global_position = from
		_orbs[1].global_position = _end
		var model: MageModel = player.model
		_arcs[0].from = model.staff_tip(-1)
		_arcs[0].to = from
		_arcs[1].from = model.staff_tip(1)
		_arcs[1].to = from
		_arcs[2].from = from
		_arcs[2].to = _end
		_light.global_position = from.lerp(_end, 0.6) + Vector3.UP * 0.4
		PixelCamera.shake(1.0, 0.05)

		_boom -= delta
		if _boom <= 0.0 and delta > 0.0:
			_boom = 0.16
			SheetFx.play(get_parent(), &"plasma_explosao_p", _end, {stand = 0.0, bias = 0.5, speed = 1.6})
		_tick -= delta
		if _tick <= 0.0 and delta > 0.0:
			_tick = 0.15
			_count += 1
			var mark: StringName = FOGO if _count % 2 == 0 else RAIO
			for t: Node3D in Combat.targets(self):
				var to := t.global_position - from
				to.y = 0.0
				var along := clampf(to.dot(_dir), 0.0, from.distance_to(_end))
				if (to - _dir * along).length() <= 0.75 * area:
					Combat.hit(t, 12.0 * power, mark, _dir, true, _count % 3 != 0)


## O dash deixa chamas de plasma ligadas por um fio.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.0
	var width := 0.5 * area
	var points: Array = []
	var fires := PackedVector3Array()
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		ElementFx.ground(world, p, width + 0.05, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), TIME)
		for k in maxi(2, roundi(2.0 * area)):
			fires.append(p + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-width, width) * 0.7))
	SheetFx.many(world, SheetFx.pick(&"plasma_chama", 0.7 * area), fires, {time = TIME})
	LightningArc.spawn(world, from + Vector3.UP * 0.4, to + Vector3.UP * 0.4, E, 0.075, TIME * 0.5).jitter = 0.4
	StormSpells.spark(world, to + Vector3.UP * 0.4, E)
	SpellZone.line(world, points, width, TIME, 0.35, 5.0, E).marks = [FOGO, RAIO]
