class_name PlasmaSpells
extends RefCounted
## Plasma (raio + fogo): Esfera de Plasma (ataque), Relâmpago em Brasa (a
## Descarga transformada), Coroa de Plasma (a Nova transformada), Feixe de
## Plasma (R) e o rastro do dash. Os golpes alternam as marcas de fogo e raio
## para a Sobrecarga estourar. `area` multiplica dano e desenho (1 = normal);
## `damage` é o da tabela (constellations.gd), já com as estrelas.

const E := Elements.PLASMA
const FOGO := Elements.FOGO
const RAIO := Elements.RAIO
const Sfx := preload("res://systems/audio/sfx.gd")
const Constellations := preload("res://systems/elements/constellations.gd")


## Ataque: esfera que explode e solta arcos nos vizinhos. `full` = a Carga Dupla: leva os
## dois elementos e o dobro do dano.
static func attack(world: Node3D, model: MageModel, muzzle: Vector3, dir: Vector3, shot: int, area: float,
		damage: float, full: bool) -> ElementBolt:
	const ARC := 0.5         # dano dos dois arcos
	const HUNGER := 0.18     # Esfera Faminta: o que cada inimigo soma à explosão, e até quanto
	const HUNGER_MOST := 0.9
	const SPLIT := 0.3       # Esfera Partida: dano de cada pedaço
	var bolt := ElementBolt.new()
	var mine: StringName = FOGO if shot % 2 == 0 else RAIO
	var other: StringName = RAIO if shot % 2 == 0 else FOGO
	bolt.element = E
	bolt.marks.assign([mine, other] if full else [mine])
	bolt.speed = 14.0
	bolt.damage = damage * (2.0 if full else 1.0)
	bolt.blast = Constellations.size(E, &"ataque") * area * (1.3 if full else 1.0)
	if Combat.on(&"plasma/faminta"):
		bolt.hungry = HUNGER
		bolt.hungry_most = HUNGER_MOST
	bolt.on_blast = func(pos: Vector3, caught: Array) -> void:
		StormSpells.scatter_arcs(world, pos, bolt.blast + 2.4 * area, 2, caught, E,
				func(t: Node3D) -> void: Combat.hit(t, damage * ARC, other, Combat.away(pos, t)))
		if Combat.on(&"plasma/partida"):
			for i in 3:
				_shard(world, pos, dir.rotated(Vector3.UP, (i - 1) * 1.1), 0.75 * area, damage * SPLIT, [mine, other][i % 2])
	# os dois cajados alimentam a esfera
	for hand: int in [-1, 1]:
		LightningArc.spawn(world, model.staff_tip(hand), muzzle, FOGO if hand < 0 else RAIO, 0.05, 0.12).jitter = 0.15
	MagicFx.muzzle(world, muzzle, E)
	return bolt


## Esfera Partida: um pedaço voa um pouco para `dir` e estoura menor.
static func _shard(world: Node, from: Vector3, dir: Vector3, radius: float, damage: float, mark: StringName) -> void:
	const FLY := 0.16
	var to := from + dir * (0.6 + radius)
	var ball := Node3D.new()
	world.add_child(ball)
	ball.global_position = from + Vector3.UP * 0.6
	SheetFx.attach(ball, &"plasma_estalo", Vector3.ZERO, {stand = 0.0, bias = 0.6})
	var tw := ball.create_tween()
	tw.tween_property(ball, "global_position", to + Vector3.UP * 0.4, FLY)
	tw.tween_callback(func() -> void:
		ElementFx.explosion(world, to, radius, E, false)
		Sfx.at(&"estouro/plasma", to, -6.0, 1.3)
		Combat.area(world, to, radius, damage, mark)
		ball.queue_free())


## Descarga + fogo: o raio cai, incendeia quem pula e deixa uma poça de plasma. Três
## Relâmpagos: mais um igual de cada lado. Queda de Tensão: cai na hora e trava.
static func ember_bolt(world: Node, center: Vector3, dir: Vector3, area: float, damage: float) -> void:
	const TENSION := 1.25
	const HOLD := 0.8
	var sudden := Combat.on(&"plasma/queda")
	var strength := damage * (TENSION if sudden else 1.0)
	_ember_fall(world, center, area, strength, 0.03 if sudden else 0.16, HOLD if sudden else 0.0, true)
	if Combat.on(&"plasma/tres"):
		var side := Vector3(-dir.z, 0.0, dir.x) * 2.4 * area
		for i in 2:
			ElementFx.after(world, 0.12 * (i + 1), _ember_fall.bind(world, center + side * (1 - 2 * i), area,
					strength, 0.03 if sudden else 0.16, HOLD if sudden else 0.0, false))


static func _ember_fall(world: Node, center: Vector3, area: float, damage: float, warn: float, hold: float, arcs: bool) -> void:
	const POOL := 0.07       # dano de cada pulso da poça
	const POOL_TIME := 2.4
	const BOIL := 0.75       # Poça Fervente: a explosão do fim
	var radius := Constellations.size(E, &"q") * area
	var pos := ElementFx.on_floor(center)
	ElementFx.telegraph(world, pos, radius, E, warn, func() -> void:
		SheetFx.play(world, &"plasma_queda", pos, {bias = 0.3})
		Sfx.at(&"magia/plasma_raio", pos)
		ElementFx.explosion(world, pos, radius, E)
		ScreenFx.flash(Color(1.0, 0.8, 0.6), 0.22, 0.2)
		PixelCamera.shake(4.0, 0.25)
		if Combat.on(&"plasma/ligada"):
			Combat.mage.refund(&"q", Combat.in_radius(world, pos, radius).filter(
					func(t: Node3D) -> bool: return Combat.status(t).burn_stacks > 0).size())
		if arcs:
			scatter_from(world, pos, radius, area, damage)
		for t: Node3D in Combat.area(world, pos, radius, damage, RAIO):
			Combat.status(t).hold(hold)
		pool(world, pos, radius * 0.9, POOL_TIME, damage * POOL)
		if Combat.on(&"plasma/fervente"):
			ElementFx.after(world, POOL_TIME, func() -> void:
				ElementFx.explosion(world, pos, radius, E)
				SheetFx.many(world, &"plasma_labareda", SheetFx.ring(pos, radius * 0.6, 1.0))
				Sfx.at(&"estouro/plasma", pos, 0.0, 0.85)
				PixelCamera.shake(2.5, 0.18)
				Combat.area(world, pos, radius, damage * BOIL, FOGO)))


static func scatter_from(world: Node, pos: Vector3, radius: float, area: float, damage: float) -> void:
	const ARC := 0.4
	StormSpells.scatter_arcs(world, pos, 5.0 * area, 4, Combat.in_radius(world, pos, radius), E,
			func(t: Node3D) -> void:
				Combat.hit(t, damage * ARC, FOGO, Combat.away(pos, t))
				Combat.status(t).apply(FOGO))


## Poça de plasma: chão em brasa com raios estalando dentro. A que nasce de uma
## Sobrecarga não deixa marcas (`reacts` falso): senão uma puxaria a outra sem fim.
static func pool(world: Node, pos: Vector3, radius: float, time: float, damage: float, reacts := true) -> void:
	ElementFx.ground(world, pos, radius, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), time)
	SheetFx.many(world, SheetFx.pick(&"plasma_chama", 0.75),
			SheetFx.scatter(pos, radius * 0.8, maxi(4, roundi(3.0 * radius * radius))), {time = time})
	ArcField.circle(world, pos, radius, E, time)
	var zone := SpellZone.spawn(world, pos, radius, time, 0.4, damage, E)
	if reacts:
		zone.marks = [FOGO, RAIO]


## Nova + raio: a coroa de chamas se abre e em seguida descarrega na borda. Coroa Dupla:
## outra, maior, logo depois. Coroa Solar: o anel fica aceso em volta do mago.
static func crown(world: Node, player: Node3D, center: Vector3, area: float, damage: float) -> void:
	const SECOND := 0.55
	const ENOUGH := 3       # Ciclo Quente
	const SUN_TIME := 3.0
	const SUN_TICK := 0.08
	var radius := Constellations.size(E, &"e") * area
	var pos := ElementFx.on_floor(center)
	_crown_ring(world, pos, radius, damage)
	if Combat.on(&"plasma/ciclo") and Combat.in_radius(world, pos, radius).size() >= ENOUGH:
		Combat.mage.refund(&"e", INF)
	if Combat.on(&"plasma/coroa"):
		ElementFx.after(world, 0.5, _crown_ring.bind(world, pos, radius * 1.4, damage * SECOND))
	if Combat.on(&"plasma/ronda"):
		var sun := Node3D.new()
		player.add_child(sun)
		SheetFx.many(sun, &"plasma_chama_m", SheetFx.ring(Vector3.ZERO, radius * 0.8, 1.1),
				{time = SUN_TIME, spin = 1.6, center = Vector3.ZERO}).position = Vector3.ZERO
		ElementFx.after(sun, SUN_TIME + 0.4, sun.queue_free)
		var zone := SpellZone.spawn(world, pos, radius, SUN_TIME, 0.4, damage * SUN_TICK, E)
		zone.marks = [FOGO, RAIO]
		zone.follow = player


static func _crown_ring(world: Node, pos: Vector3, radius: float, damage: float) -> void:
	const TIME := 0.28
	const EDGE := 0.5       # dano da descarga da borda
	const RIM := 0.6        # Borda Viva: onde a borda começa, em parte do raio
	ElementFx.crowns(world, &"plasma_labareda", pos, radius, TIME)
	Sfx.at(&"magia/plasma_fogo", pos)  # a descarga da borda já vem dentro dele
	ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 7.0, 4.0 + radius * 1.2, 0.6)
	ElementFx.scar(world, pos, radius, E)
	PixelCamera.shake(3.0, 0.25)
	Combat.wave(world, pos, radius, TIME, func(t: Node3D) -> void:
		var rim := Combat.on(&"plasma/borda") and Combat.flat_distance(pos, t.global_position) >= radius * RIM
		Combat.hit(t, damage * (2.0 if rim else 1.0), FOGO, Combat.away(pos, t))
		Combat.status(t).apply(FOGO))
	ElementFx.after(world, TIME + 0.12, func() -> void:
		var edge := SheetFx.ring(pos, radius * 0.92, 2.2)
		ArcField.fence(world, edge, RAIO, 0.35, 0.5)
		for i in edge.size():
			LightningArc.spawn(world, pos + Vector3.UP * 0.8, edge[i] + Vector3.UP * 0.5, E, 0.07, 0.3)
			SheetFx.play(world, &"raio_estalo", edge[i] + Vector3.UP * 0.5, {stand = 0.0, bias = 0.4})
		PixelCamera.shake(3.0, 0.2)
		Combat.area(world, pos, radius, damage * EDGE, RAIO))


## Quanto o feixe dura (o Feixe Solar dura mais).
static func beam_time() -> float:
	return 3.0 if Combat.on(&"plasma/solar") else 2.0


## Os dois cajados juntam um feixe que segue a mira. Tesoura de Plasma: dois, em V.
static func beam(world: Node, player: Node3D, area: float, damage: float) -> void:
	const TWIN := 0.7
	var twin := Combat.on(&"plasma/tesoura")
	for turn: float in ([0.2, -0.2] if twin else [0.0]):
		var b := PlasmaBeam.new()
		b.player = player
		b.turn = turn
		b.damage = damage * (TWIN if twin else 1.0)
		b.area = area * (1.4 if Combat.on(&"plasma/solar") else 1.0)
		b.time = beam_time()
		world.add_child(b)
	Sfx.play(&"magia/plasma")


class PlasmaBeam extends Node3D:
	const REACH := 9.0
	const HEIGHT := 0.95
	const END := 3.0         # dano da explosão no fim, em pulsos do feixe
	const HEAT := 0.09       # Ponto Crítico: o que cada pulso no mesmo alvo soma, até onde...
	const HEAT_MOST := 0.9
	const COOLING := 2       # ...e quantos pulsos ele perde por vez se sair do feixe

	var player: Node3D
	var area := 1.0
	var time := 2.0
	var turn := 0.0      # quanto ele abre para o lado da mira
	var damage := 14.0
	var _heat := {}      # alvo -> pulsos que já levou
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
			Combat.area(self, pos, 2.0 * area, damage * END, RAIO)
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
			var width := Constellations.size(E, &"r") * 0.5 * area
			for t: Node3D in Combat.targets(self):
				var to := t.global_position - from
				to.y = 0.0
				var along := clampf(to.dot(_dir), 0.0, from.distance_to(_end))
				if (to - _dir * along).length() <= width:
					_heat[t] = _heat.get(t, 0) + 1
					var hot := minf(HEAT_MOST, HEAT * (_heat[t] - 1)) if Combat.on(&"plasma/critico") else 0.0
					Combat.hit(t, damage * (1.0 + hot), mark, _dir, true, _count % 3 != 0)
				elif _heat.has(t):
					_heat[t] = maxi(0, _heat[t] - COOLING)


## O dash deixa chamas de plasma ligadas por um fio. Fio Duplo: dois rastros, um de cada lado,
## um pouco mais fracos.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float, damage: float) -> void:
	const TIME := 2.0
	const EACH := 0.85      # dano de cada rastro do Fio Duplo
	var time := TIME * area
	var width := Constellations.size(E, &"dash") * 0.5 * area
	var dir := Combat.flat_dir(from, to)
	var twin := Combat.on(&"plasma/duplo")
	var side := Vector3(-dir.z, 0.0, dir.x) * width * 0.9  # Fio Duplo: os dois se cruzam no meio
	for shift: Vector3 in ([side, -side] if twin else [Vector3.ZERO]):
		var points: Array = []
		var fires := PackedVector3Array()
		for i in 6:
			var p := ElementFx.on_floor(from.lerp(to, i / 5.0) + shift)
			points.append(p)
			ElementFx.ground(world, p, width + 0.05, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), time)
			for k in maxi(2, roundi(2.0 * area)):
				fires.append(p + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-width, width) * 0.7))
		SheetFx.many(world, SheetFx.pick(&"plasma_chama", 0.7 * area), fires, {time = time})
		LightningArc.spawn(world, from + shift + Vector3.UP * 0.4, to + shift + Vector3.UP * 0.4, E, 0.075, time * 0.5).jitter = 0.4
		SpellZone.line(world, points, width, time, 0.35, damage * (EACH if twin else 1.0), E).marks = [FOGO, RAIO]
	StormSpells.spark(world, to + Vector3.UP * 0.4, E)


## Curto-circuito: o fio do dash anterior explode inteiro.
static func short_circuit(world: Node, from: Vector3, to: Vector3, area: float, damage: float) -> void:
	const BLAST := 3.2
	var radius := 1.3 * area
	ArcField.fence(world, PackedVector3Array([from, to]), E, 0.25, 0.4)
	for i in 3:
		ElementFx.explosion(world, ElementFx.on_floor(from.lerp(to, i * 0.5)), radius, E)
	Sfx.at(&"estouro/plasma", from.lerp(to, 0.5), 2.0, 0.9)
	PixelCamera.shake(3.0, 0.2)
	for t: Node3D in Combat.in_line(world, from, to, radius):
		Combat.hit(t, damage * BLAST, RAIO, Combat.away(from.lerp(to, 0.5), t))
