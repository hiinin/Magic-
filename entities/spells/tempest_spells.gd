class_name TempestSpells
extends RefCounted
## Tormenta Glacial (gelo + raio): Disco Glacial (ataque), Jaula Elétrica (as
## Estacas transformadas), Trovão Congelante (a Descarga transformada),
## Vórtice Glacial (R) e o rastro do dash. Os golpes alternam as marcas de
## frio e raio para a Supercondução saltar. `area` multiplica dano e desenho.

const E := Elements.TORMENTA
const GELO := Elements.GELO
const RAIO := Elements.RAIO
const Sfx := preload("res://systems/audio/sfx.gd")


## Ataque: um disco que atravessa tudo, vai até o fim e volta para o mago.
static func attack(world: Node3D, player: Player, dir: Vector3, area: float, power := 1.0) -> void:
	var disc := FrostDisc.new()
	disc.player = player
	disc.direction = dir
	disc.area = area
	disc.power = power
	disc.reach = FrostDisc.RANGE * player.reach_mult
	world.add_child(disc)
	disc.global_position = ElementFx.on_floor(player.global_position) + Vector3.UP * player.attack_height + dir * 0.5
	MagicFx.muzzle(world, disc.global_position + dir * 0.2, E)
	Sfx.loop(&"ataque/tormenta_voo", disc, 3.0)


class FrostDisc extends Node3D:
	const RANGE := 7.5
	const GO := 0.5        # segundos até a ponta
	const BACK_SPEED := 17.0
	const SAW := 0.8       # Disco Serra: quanto ele fica girando na ponta
	const BITE := 0.16     # e de quanto em quanto tempo corta

	var player: Player
	var direction := Vector3.FORWARD
	var area := 1.0
	var power := 1.0
	var reach := RANGE
	var _t := 0.0
	var _gone := 0.0
	var _back := false
	var _hit := {}
	var _frost := 0.0
	var _saw := 0.0        # quanto falta da serra
	var _bite := 0.0
	var _bites := 0

	func _ready() -> void:
		var radius := 0.75 * area
		var sheet := SheetFx.pick(&"tormenta_disco", radius)
		SheetFx.attach(self, sheet, Vector3.ZERO, {stand = 0.0, bias = 0.4, flip = false})
		var drawn := SheetFx.size_of(sheet)
		if radius > drawn * 1.25:
			# área grande: discos menores giram em volta e completam o tamanho
			var ring := SheetFx.many(self, &"tormenta_disco_p", SheetFx.ring(Vector3.ZERO, radius - 0.5, 1.6),
					{stand = 0.0, bias = 0.4, flip = false, spin = 9.0, center = Vector3.ZERO})
			ring.position = Vector3.ZERO
		var glow := OmniLight3D.new()
		glow.light_color = Elements.color(E)
		glow.light_energy = 2.2
		glow.omni_range = 3.0 * area
		add_child(glow)

	func _process(delta: float) -> void:
		_t += delta
		if not _back:
			# sai rápido e freia até parar na ponta
			var k := minf(_t / GO, 1.0)
			var goal := reach * (1.0 - (1.0 - k) * (1.0 - k))
			var free := Combat.reach_to_wall(self, global_position, direction, goal - _gone + 0.3, player) - 0.3
			var step := minf(goal - _gone, maxf(free, 0.0))
			global_position += direction * step
			var blocked := step < goal - _gone - 0.001
			_gone = goal
			if blocked:
				StormSpells.spark(get_parent(), global_position, E)
			if k >= 1.0 or blocked:
				_back = true
				_hit.clear()
				if Combat.on(&"tormenta/serra"):
					_saw = SAW
					Sfx.at(&"ataque/tormenta_serra", global_position)
		elif _saw > 0.0:
			_saw -= delta
			_t = GO  # a volta só começa a contar depois
			_grind(delta)
			return
		else:
			var home := ElementFx.on_floor(player.global_position) + Vector3.UP * player.attack_height
			var speed := BACK_SPEED * minf(1.0, 0.25 + (_t - GO) * 3.0)
			global_position = global_position.move_toward(home, maxf(speed, 4.0) * delta)
			if global_position.distance_to(home) < 0.45:
				MagicFx.muzzle(get_parent(), home, E)
				Sfx.play(&"ataque/tormenta_volta")
				queue_free()
				return
		_frost -= delta
		if _frost <= 0.0:
			_frost = 0.07
			ElementFx.scar(get_parent(), ElementFx.on_floor(global_position), 0.45 * area, E, 0.7)
		for t: Node3D in Combat.in_radius(self, global_position, 0.75 * area):
			if _hit.has(t):
				continue
			_hit[t] = true
			var dir := direction if not _back else -direction
			Combat.hit(t, 8.0 * power, RAIO if _back else GELO, dir)
			StormSpells.spark(get_parent(), t.global_position + Vector3.UP * 0.8, E)
			if _back:
				StormSpells.scatter_arcs(get_parent(), t.global_position, 2.8 * area, 1, [t], E,
						func(n: Node3D) -> void: Combat.hit(n, 5.0 * power, RAIO, Vector3.ZERO, true, true))


	## Disco Serra: parado na ponta, corta quem estiver em volta.
	func _grind(delta: float) -> void:
		_bite -= delta
		if _bite > 0.0:
			return
		_bite = BITE
		_bites += 1
		var radius := 1.25 * area
		var a := _bites * 1.9
		var edge := Vector3(cos(a), 0.0, sin(a)) * radius
		LightningArc.spawn(get_parent(), global_position - edge, global_position + edge, E, 0.05, 0.14)
		SheetFx.play(get_parent(), &"tormenta_estalo", global_position + edge, {stand = 0.0, bias = 0.4})
		ElementFx.scar(get_parent(), ElementFx.on_floor(global_position), radius, E, 0.5)
		Combat.area(self, global_position, radius, 4.0 * power, GELO if _bites % 2 == 0 else RAIO, true, true)


## Céu Partido: um raio congelante cai em cima de quem disparou a Supercondução. Não
## deixa marcas: senão um puxaria o outro sem fim.
static func sky_break(world: Node, pos: Vector3, area: float) -> void:
	var radius := 1.5 * area
	ElementFx.telegraph(world, pos, radius, E, 0.25, func() -> void:
		SheetFx.play(world, &"tormenta_queda", pos, {bias = 0.4})
		ElementFx.explosion(world, pos, radius, E)
		var spikes := SheetFx.ring(pos, radius * 0.7, 1.0)
		SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", 1.1 * area), spikes, SheetFx.outward(pos, spikes), {time = 0.5, together = true})
		Sfx.at(&"efeito/ceu_partido", pos)
		PixelCamera.shake(2.5, 0.16)
		Combat.area(world, pos, radius, 30.0, E))


## Estacas + raio: cinco garras de cristal cercam a mira, curvadas para dentro, e prendem
## todos numa jaula de raios.
static func cage(world: Node, center: Vector3, area: float) -> void:
	const TIME := 2.6
	const CORNERS := 5
	const LEAN := 50.0     # graus que as garras levantam do chão
	var radius := 2.4 * area
	var pos := ElementFx.on_floor(center)
	var corners := PackedVector3Array()
	var delays := PackedFloat32Array()
	for i in CORNERS:
		var a := TAU * i / CORNERS - PI / 2.0
		corners.append(pos + Vector3(cos(a), 0.0, sin(a)) * radius * 0.92)
		delays.append(i * 0.05)
	var claws := SheetFx.outward(pos, corners, 0.0, true)
	SheetFx.stakes(world, &"tormenta_estaca", corners, claws, {time = TIME - 0.3, together = true}, delays, LEAN)
	var size := SheetFx.size_of(&"tormenta_estaca")
	var tips := PackedVector3Array()
	for i in CORNERS:
		var tip := SheetFx.slant(claws[i], LEAN)
		tips.append(corners[i] + (tip - Vector3(tip.x, 0.0, tip.z) * 0.45) * size)
	ElementFx.shockwave(world, pos, radius, E, 0.35)
	ElementFx.scar(world, pos, radius, E, TIME)
	ElementFx.light(world, pos + Vector3.UP * 1.2, Elements.color(E), 4.0, 3.0 + radius, TIME)
	PixelCamera.shake(2.5, 0.2)
	Sfx.at(&"magia/tormenta_gelo", pos)
	Combat.area(world, pos, radius, 22.0, GELO)
	ElementFx.after(world, 0.25, func() -> void:
		ArcField.fence(world, tips, E, TIME - 0.35, 0.0)  # de ponta a ponta
		# e a estrela por dentro, ligando um canto sim, um não
		var star := PackedVector3Array()
		for i in CORNERS:
			star.append(corners[(i * 2) % CORNERS])
		ArcField.fence(world, star, RAIO, TIME - 0.35, 0.35)
		PixelCamera.shake(2.0, 0.15)
		SpellZone.spawn(world, pos, radius, TIME - 0.35, 0.35, 7.0, E).marks = [RAIO, GELO])
	ElementFx.after(world, TIME, func() -> void: ElementFx.shockwave(world, pos, radius, E, 0.3))


## Descarga + gelo: o trovão cai e o gelo salta dele em coroas de estacas, para fora.
static func frozen_thunder(world: Node, center: Vector3, area: float) -> void:
	var radius := 1.9 * area
	var outer := 3.4 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.telegraph(world, pos, radius, E, 0.16, func() -> void:
		SheetFx.play(world, &"tormenta_queda", pos, {bias = 0.3})
		Sfx.at(&"magia/tormenta_raio", pos)
		ElementFx.explosion(world, pos, radius, E, false)
		ScreenFx.flash(Color(0.75, 1.0, 0.95), 0.35, 0.2)
		PixelCamera.shake(4.0, 0.25)
		Combat.area(world, pos, radius, 40.0, RAIO)
		ElementFx.after(world, 0.1, func() -> void:
			ElementFx.shockwave(world, pos, outer, GELO, 0.35)
			ElementFx.scar(world, pos, outer, E, 2.2)
			for i in 2:
				var ring := SheetFx.ring(pos, outer * (0.5 + i * 0.4), 1.7 * area, i * 0.5)
				SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", (1.3 + i * 0.4) * area), ring, SheetFx.outward(pos, ring),
						{delay = i * 0.08, time = 0.7})
			Combat.wave(world, pos, outer, 0.2, func(t: Node3D) -> void:
				Combat.hit(t, 20.0, GELO, Combat.away(pos, t))
				Combat.status(t).apply(GELO))))


## Um ciclone de gelo e raios que avança na direção da mira. Sem direção (Olho do
## Furacão), fica parado em `center` e dura mais.
static func vortex(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	var v := Vortex.new()
	v.direction = dir
	v.area = area
	world.add_child(v)
	v.global_position = ElementFx.on_floor(center) + dir * 1.6
	v.time = Vortex.TIME + (1.5 if dir == Vector3.ZERO else 0.0)
	ElementFx.shockwave(world, v.global_position, 1.8 * area, E, 0.3)
	Sfx.at(&"magia/tormenta", v.global_position)
	Sfx.loop(&"magia/tormenta_giro", v, v.time + 0.2)


class Vortex extends Node3D:
	const TIME := 3.5
	const SPEED := 2.2

	var direction := Vector3.FORWARD
	var area := 1.0
	var time := TIME
	var _t := 0.0
	var _tick := 0.0
	var _arc := 0.0
	var _mark := 0.0
	var _count := 0
	var _radius := 1.8
	var _sheets: Array[SheetFx] = []

	func _ready() -> void:
		_radius = 1.8 * area
		_sheets.append(SheetFx.attach(self, SheetFx.pick(&"tormenta_ciclone", _radius), Vector3.ZERO,
				{flip = false, bias = 0.3}))
		var gusts := SheetFx.many(self, &"gelo_rajada", SheetFx.ring(Vector3.ZERO, _radius * 0.7, 1.6),
				{spin = 5.0, center = Vector3.ZERO, bias = 0.2})
		gusts.position = Vector3.UP * 0.3
		_sheets.append(gusts)
		var light := OmniLight3D.new()
		light.light_color = Elements.color(E)
		light.light_energy = 3.5
		light.omni_range = 4.0 + _radius
		light.position.y = 1.5
		add_child(light)

	func _process(delta: float) -> void:
		_t += delta
		global_position += direction * SPEED * delta
		for fx in _sheets:
			fx.set_fade(minf(1.0, _t / 0.25))
		_arc -= delta
		if _arc <= 0.0:
			_arc = 0.1
			var a := randf() * TAU
			var edge := global_position + Vector3(cos(a), 0.0, sin(a)) * _radius
			LightningArc.spawn(get_parent(), global_position + Vector3.UP * randf_range(0.8, 2.2), edge, E, 0.05, 0.12)
		_mark -= delta
		if _mark <= 0.0:
			_mark = 0.25
			ElementFx.scar(get_parent(), global_position, _radius, E, 1.4)
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.3
			_count += 1
			var mark: StringName = GELO if _count % 2 == 0 else RAIO
			for t: Node3D in Combat.in_radius(self, global_position, _radius):
				var point := t.global_position + Vector3.UP * 0.8
				LightningArc.spawn(get_parent(), global_position + Vector3.UP * 1.8, point, E, 0.05, 0.14)
				StormSpells.spark(get_parent(), point, E)
				Combat.hit(t, 13.0, mark, direction, true, _count % 2 != 0)
		PixelCamera.shake(1.0, 0.05)
		if _t >= time:
			ElementFx.explosion(get_parent(), global_position, 2.2 * area, E, false)
			Sfx.at(&"magia/tormenta_fim", global_position)
			PixelCamera.shake(4.0, 0.3)
			Combat.area(self, global_position, 2.2 * area, 35.0, GELO)
			queue_free()


## O dash deixa gelo eletrificado: estacas no rumo dele, ligadas por um fio.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.0
	var width := 0.55 * area
	var up := Vector3.UP * 0.45
	var points: Array = []
	for i in 6:
		points.append(ElementFx.on_floor(from.lerp(to, i / 5.0)))
		ElementFx.scar(world, points[i], width + 0.1, E, TIME)
	var posts := PackedVector3Array([points[0], points[2], points[5]])
	SheetFx.stakes(world, &"tormenta_estaca" if area > 1.3 else &"gelo_estaca_p", posts, [Combat.flat_dir(from, to)], {time = TIME - 0.5})
	LightningArc.spawn(world, posts[0] + up, posts[1] + up, E, 0.07, TIME - 0.2)
	LightningArc.spawn(world, posts[1] + up, posts[2] + up, E, 0.07, TIME - 0.2)
	StormSpells.spark(world, to + up, E)
	SpellZone.line(world, points, width, TIME, 0.35, 5.0, E).marks = [RAIO, GELO]
