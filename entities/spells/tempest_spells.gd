class_name TempestSpells
extends RefCounted
## Tormenta Glacial (gelo + raio): Disco Glacial (ataque), Jaula Elétrica (as
## Estacas transformadas), Trovão Congelante (a Descarga transformada),
## Vórtice Glacial (R) e o rastro do dash. Os golpes alternam as marcas de
## frio e raio para a Supercondução saltar. `area` multiplica dano e desenho; `damage` é o
## da tabela (constellations.gd), já com as estrelas.

const E := Elements.TORMENTA
const GELO := Elements.GELO
const RAIO := Elements.RAIO
const Sfx := preload("res://systems/audio/sfx.gd")
const Constellations := preload("res://systems/elements/constellations.gd")


## Ataque: um disco que atravessa tudo, vai até o fim e volta para o mago. Disco Serra: vai
## só até onde o mago mira e fica cortando ali antes de voltar.
static func attack(world: Node3D, player: Player, dir: Vector3, area: float, damage: float) -> void:
	var disc := FrostDisc.new()
	disc.player = player
	disc.direction = dir
	disc.area = area
	disc.damage = damage
	disc.reach = FrostDisc.RANGE * player.reach_mult
	if Combat.on(&"tormenta/serra"):
		var aimed := Combat.flat_distance(player.global_position, player.aim_point(disc.reach))
		disc.reach = maxf(FrostDisc.NEAR, aimed)
	world.add_child(disc)
	disc.global_position = ElementFx.on_floor(player.global_position) + Vector3.UP * player.attack_height + dir * 0.5
	MagicFx.muzzle(world, disc.global_position + dir * 0.2, E)
	Sfx.loop(&"ataque/tormenta_voo", disc, 3.0)


class FrostDisc extends Node3D:
	const RANGE := 7.5
	const NEAR := 1.6
	const GO := 0.5        # segundos até a ponta
	const BACK_SPEED := 17.0
	const SAW := 0.8       # Disco Serra: quanto ele fica girando na ponta,
	const BITE := 0.16     # de quanto em quanto tempo corta
	const TOOTH := 0.06    # e o dano de cada corte
	const ARC := 0.6       # dano do arco que ele solta na volta
	const CATCH := 0.15    # Mão Certeira: quanto o próximo ataque se adianta

	var player: Player
	var direction := Vector3.FORWARD
	var area := 1.0
	var damage := 8.0
	var reach := RANGE
	var _t := 0.0
	var _gone := 0.0
	var _back := false
	var _hit := {}
	var _frost := 0.0
	var _saw := 0.0        # quanto falta da serra
	var _bite := 0.0
	var _bites := 0
	var _drawn: Array[SheetFx] = []
	var _grown := 1.0      # Disco Crescente: 1 na mão, 2 na ponta e na volta

	func _ready() -> void:
		_draw_disc()
		var glow := OmniLight3D.new()
		glow.light_color = Elements.color(E)
		glow.light_energy = 2.2
		glow.omni_range = 3.0 * area
		add_child(glow)

	func _radius() -> float:
		return Constellations.size(E, &"ataque") * 0.5 * area * _grown

	func _draw_disc() -> void:
		for fx in _drawn:
			fx.queue_free()
		_drawn.clear()
		var radius := _radius()
		var sheet := SheetFx.pick(&"tormenta_disco", radius)
		_drawn.append(SheetFx.attach(self, sheet, Vector3.ZERO, {stand = 0.0, bias = 0.4, flip = false}))
		if radius > SheetFx.size_of(sheet) * 1.25:
			# área grande: discos menores giram em volta e completam o tamanho
			var ring := SheetFx.many(self, &"tormenta_disco_p", SheetFx.ring(Vector3.ZERO, radius - 0.5, 1.6),
					{stand = 0.0, bias = 0.4, flip = false, spin = 9.0, center = Vector3.ZERO})
			ring.position = Vector3.ZERO
			_drawn.append(ring)

	func _process(delta: float) -> void:
		_t += delta
		if Combat.on(&"tormenta/crescente") and _grown < 2.0:
			var before := floori(_grown * 3.0)
			_grown = minf(2.0, 1.0 + _t / GO)
			if floori(_grown * 3.0) != before:  # o desenho cresce em três passos
				_draw_disc()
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
				if Combat.on(&"tormenta/mao"):
					player.hasten(CATCH)
				queue_free()
				return
		_frost -= delta
		if _frost <= 0.0:
			_frost = 0.07
			ElementFx.scar(get_parent(), ElementFx.on_floor(global_position), 0.45 * area, E, 0.7)
		for t: Node3D in Combat.in_radius(self, global_position, _radius()):
			if _hit.has(t):
				continue
			_hit[t] = true
			var dir := direction if not _back else -direction
			Combat.hit(t, damage, RAIO if _back else GELO, dir)
			StormSpells.spark(get_parent(), t.global_position + Vector3.UP * 0.8, E)
			if _back:
				StormSpells.scatter_arcs(get_parent(), t.global_position, 2.8 * area, 1, [t], E,
						func(n: Node3D) -> void: Combat.hit(n, damage * ARC, RAIO, Vector3.ZERO, true, true))


	## Disco Serra: parado na ponta, corta quem estiver em volta.
	func _grind(delta: float) -> void:
		_bite -= delta
		if _bite > 0.0:
			return
		_bite = BITE
		_bites += 1
		var radius := 1.25 * area * _grown
		var a := _bites * 1.9
		var edge := Vector3(cos(a), 0.0, sin(a)) * radius
		LightningArc.spawn(get_parent(), global_position - edge, global_position + edge, E, 0.05, 0.14)
		SheetFx.play(get_parent(), &"tormenta_estalo", global_position + edge, {stand = 0.0, bias = 0.4})
		ElementFx.scar(get_parent(), ElementFx.on_floor(global_position), radius, E, 0.5)
		Combat.area(self, global_position, radius, damage * TOOTH, GELO if _bites % 2 == 0 else RAIO, true, true)


## Céu Partido: um raio congelante cai em cima de quem disparou a Supercondução. Não
## deixa marcas: senão um puxaria o outro sem fim.
static func sky_break(world: Node, pos: Vector3, area: float, damage: float) -> void:
	const BREAK := 0.45
	var radius := 1.5 * area
	ElementFx.telegraph(world, pos, radius, E, 0.25, func() -> void:
		SheetFx.play(world, &"tormenta_queda", pos, {bias = 0.4})
		ElementFx.explosion(world, pos, radius, E)
		var spikes := SheetFx.ring(pos, radius * 0.7, 1.0)
		SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", 1.1 * area), spikes, SheetFx.outward(pos, spikes), {time = 0.5, together = true})
		Sfx.at(&"efeito/ceu_partido", pos)
		PixelCamera.shake(2.5, 0.16)
		Combat.area(world, pos, radius, damage * BREAK, E))


## Estacas + raio: cinco garras de cristal cercam a mira, curvadas para dentro, e prendem
## todos numa jaula de raios. Duas Jaulas: outra fecha em volta do mago.
static func cage(world: Node, center: Vector3, mage: Vector3, area: float, damage: float) -> void:
	const SECOND := 0.5
	_cage(world, center, area, damage, true)
	if Combat.on(&"tormenta/duas"):
		ElementFx.after(world, 0.15, _cage.bind(world, mage, area, damage * SECOND, false))


static func _cage(world: Node, center: Vector3, area: float, damage: float, first: bool) -> void:
	const TIME := 2.6
	const CORNERS := 5
	const LEAN := 50.0     # graus que as garras levantam do chão
	const SHUT := 2.0      # dano do fechar, em pulsos
	const QUICK := 1.25    # Armadilha Rápida
	const CROWD := 0.12    # Cristal Condutor: o que cada preso soma, e até quanto
	const CROWD_MOST := 0.6
	var radius := Constellations.size(E, &"q") * area
	var quick := Combat.on(&"tormenta/armadilha")
	var strength := damage * (QUICK if quick else 1.0)
	var close := 0.05 if quick else 0.25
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
	var caught := Combat.area(world, pos, radius, strength * SHUT, GELO)
	if first and Combat.on(&"tormenta/fechadura"):
		Combat.mage.refund(&"q", caught.size())
	if quick:
		for t: Node3D in caught:
			Combat.push(t, (pos - t.global_position) * 0.7)
	ElementFx.after(world, close, func() -> void:
		ArcField.fence(world, tips, E, TIME - 0.35, 0.0)  # de ponta a ponta
		# e a estrela por dentro, ligando um canto sim, um não
		var star := PackedVector3Array()
		for i in CORNERS:
			star.append(corners[(i * 2) % CORNERS])
		ArcField.fence(world, star, RAIO, TIME - 0.35, 0.35)
		PixelCamera.shake(2.0, 0.15)
		var zone := SpellZone.spawn(world, pos, radius, TIME - 0.1 - close, 0.35, strength, E)
		zone.marks = [RAIO, GELO]
		if Combat.on(&"tormenta/condutor"):
			zone.weigh = func(_t: Node3D, _before: int) -> float:
				return 1.0 + minf(CROWD_MOST, CROWD * Combat.in_radius(world, pos, radius).size()))
	ElementFx.after(world, TIME, func() -> void: ElementFx.shockwave(world, pos, radius, E, 0.3))


## Descarga + gelo: o trovão cai e o gelo salta dele em coroas de estacas, para fora.
## Trovões em Fila: mais dois na direção da mira.
static func frozen_thunder(world: Node, center: Vector3, dir: Vector3, area: float, damage: float) -> void:
	const NEXT := 0.75
	_thunder(world, center, area, damage)
	if Combat.on(&"tormenta/fila"):
		for i: int in [1, 2]:
			ElementFx.after(world, 0.28 * i, _thunder.bind(world, center + dir * i * 2.2 * area, area, damage * NEXT))


static func _thunder(world: Node, center: Vector3, area: float, damage: float) -> void:
	const CROWN := 0.5        # dano das coroas de estacas
	const TRAPPED := 0.5      # Raio Cativo: o estouro, e quanto demora
	const TRAPPED_WAIT := 0.9
	const FLOOR_TIME := 4.0   # Chão de Cristal
	const FLOOR_TICK := 0.06
	var radius := Constellations.size(E, &"e") * area
	var outer := radius * 1.8
	var pos := ElementFx.on_floor(center)
	ElementFx.telegraph(world, pos, radius, E, 0.16, func() -> void:
		SheetFx.play(world, &"tormenta_queda", pos, {bias = 0.3})
		Sfx.at(&"magia/tormenta_raio", pos)
		ElementFx.explosion(world, pos, radius, E, false)
		ScreenFx.flash(Color(0.75, 1.0, 0.95), 0.35, 0.2)
		PixelCamera.shake(4.0, 0.25)
		for t: Node3D in Combat.area(world, pos, radius, damage, RAIO):
			if Combat.on(&"tormenta/cativo"):
				Combat.later(world, TRAPPED_WAIT, t, func(alive: Node3D) -> void: _trapped_bolt(world, alive, area, damage * TRAPPED))
		if Combat.on(&"tormenta/chao"):
			ElementFx.scar(world, pos, outer, E, FLOOR_TIME)
			ArcField.circle(world, pos, outer, E, FLOOR_TIME, 0.2)
			SpellZone.spawn(world, pos, outer, FLOOR_TIME, 0.5, damage * FLOOR_TICK, E).marks = [GELO]
		ElementFx.after(world, 0.1, func() -> void:
			ElementFx.shockwave(world, pos, outer, GELO, 0.35)
			ElementFx.scar(world, pos, outer, E, 2.2)
			for i in 2:
				var ring := SheetFx.ring(pos, outer * (0.5 + i * 0.4), 1.7 * area, i * 0.5)
				SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", (1.3 + i * 0.4) * area), ring, SheetFx.outward(pos, ring),
						{delay = i * 0.08, time = 0.7})
			Combat.wave(world, pos, outer, 0.2, func(t: Node3D) -> void:
				Combat.hit(t, damage * CROWN, GELO, Combat.away(pos, t))
				Combat.status(t).apply(GELO))))


## Raio Cativo: o raio que ficou dentro do gelo estoura.
static func _trapped_bolt(world: Node, target: Node3D, area: float, damage: float) -> void:
	var pos := ElementFx.on_floor(target.global_position)
	ElementFx.explosion(world, pos, 0.9 * area, E, false)
	StormSpells.spark(world, target.global_position + Vector3.UP * 0.8, E)
	Combat.hit(target, damage, RAIO, Vector3.ZERO)


## Um ciclone de gelo e raios que avança na direção da mira. Sem direção (Olho do
## Furacão), fica parado em `center`, por menos tempo.
static func vortex(world: Node, center: Vector3, dir: Vector3, area: float, damage: float) -> void:
	var v := Vortex.new()
	v.direction = dir
	v.area = area
	v.damage = damage
	world.add_child(v)
	v.global_position = ElementFx.on_floor(center) + dir * 1.6
	if dir == Vector3.ZERO:
		v.time = Vortex.STILL
	ElementFx.shockwave(world, v.global_position, Constellations.size(E, &"r") * area, E, 0.3)
	Sfx.at(&"magia/tormenta", v.global_position)
	Sfx.loop(&"magia/tormenta_giro", v, v.time + 0.2)


class Vortex extends Node3D:
	const TIME := 3.5
	const STILL := 2.0     # Olho do Furacão: parado ele pega o alvo o tempo todo, e dura menos
	const SPEED := 2.2
	const END := 2.5       # dano da explosão no fim, em pulsos
	const EYE := 0.45      # Centro da Tormenta: até onde é o meio, e o dano nele
	const FIERCE := 1.6

	var direction := Vector3.FORWARD
	var area := 1.0
	var damage := 16.0
	var time := TIME
	var _seen := {}
	var _t := 0.0
	var _tick := 0.0
	var _arc := 0.0
	var _mark := 0.0
	var _count := 0
	var _radius := 1.8
	var _sheets: Array[SheetFx] = []

	func _ready() -> void:
		_radius = Constellations.size(E, &"r") * area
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
				if not _seen.has(t):
					_seen[t] = true
					if Combat.on(&"tormenta/fechado"):
						Combat.mage.refund(&"r", 1.0)
				var middle := Combat.on(&"tormenta/centro") and Combat.flat_distance(t.global_position, global_position) <= _radius * EYE
				Combat.hit(t, damage * (FIERCE if middle else 1.0), mark, direction, true, _count % 2 != 0)
		PixelCamera.shake(1.0, 0.05)
		if _t >= time:
			ElementFx.explosion(get_parent(), global_position, _radius * 1.2, E, false)
			Sfx.at(&"magia/tormenta_fim", global_position)
			PixelCamera.shake(4.0, 0.3)
			Combat.area(self, global_position, _radius * 1.2, damage * END, GELO)
			queue_free()


## O dash deixa gelo eletrificado: estacas no rumo dele, ligadas por um fio. Cristal Vivo: as
## estacas estouram quando o fio some.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float, damage: float) -> void:
	const TIME := 2.0
	const BURST := 2.6
	var time := TIME * area
	var width := Constellations.size(E, &"dash") * 0.5 * area
	var up := Vector3.UP * 0.45
	var points: Array = []
	for i in 6:
		points.append(ElementFx.on_floor(from.lerp(to, i / 5.0)))
		ElementFx.scar(world, points[i], width + 0.1, E, time)
	var posts := PackedVector3Array([points[0], points[2], points[5]])
	SheetFx.stakes(world, &"tormenta_estaca" if area > 1.3 else &"gelo_estaca_p", posts, [Combat.flat_dir(from, to)], {time = time - 0.5})
	LightningArc.spawn(world, posts[0] + up, posts[1] + up, E, 0.07, time - 0.2)
	LightningArc.spawn(world, posts[1] + up, posts[2] + up, E, 0.07, time - 0.2)
	StormSpells.spark(world, to + up, E)
	SpellZone.line(world, points, width, time, 0.35, damage, E).marks = [RAIO, GELO]
	if Combat.on(&"tormenta/cristal"):
		ElementFx.after(world, time, func() -> void:
			var caught := {}
			for p in posts:
				ElementFx.explosion(world, p, 1.3 * area, E, false)
				ElementFx.shards(world, p + Vector3.UP * 0.4, Elements.color(E), 12, 6.0)
				for t: Node3D in Combat.in_radius(world, p, 1.3 * area):
					caught[t] = p
			Sfx.at(&"efeito/ceu_partido", posts[1])
			PixelCamera.shake(2.5, 0.18)
			for t: Node3D in caught:
				Combat.hit(t, damage * BURST, RAIO, Combat.away(caught[t], t)))


## Teia Elétrica: fios entre os lugares onde os últimos dashes terminaram.
static func web(world: Node, ends: Array[Vector3], area: float, damage: float) -> void:
	const TIME := 2.0
	const WIRE := 0.6
	const STEP := 0.7
	var points: Array = []
	for i in ends.size():
		var a := ends[i]
		var b := ends[(i + 1) % ends.size()]
		var up := Vector3.UP * 0.45
		LightningArc.spawn(world, a + up, b + up, E, 0.06, TIME).jitter = 0.3
		SheetFx.play(world, &"tormenta_estalo", a + up, {stand = 0.0, bias = 0.4})
		for k in ceili(a.distance_to(b) / STEP):
			points.append(ElementFx.on_floor(a.move_toward(b, k * STEP)))
	SpellZone.line(world, points, Constellations.size(E, &"dash") * 0.5 * area, TIME, 0.35, damage * WIRE, E).marks = [RAIO, GELO]
