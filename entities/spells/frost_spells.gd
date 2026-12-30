class_name FrostSpells
extends RefCounted
## Gelo: Estacas Glaciais (Q), Nevasca (E), Zero Absoluto (R) e o rastro do
## dash. `area` multiplica o tamanho de tudo, dano e desenho (1 = normal).
##
## Gelo que fere nunca fica em pé: sai do chão em diagonal, com a ponta para onde o
## golpe vai (SheetFx.stakes).

const E := Elements.GELO
const Sfx := preload("res://systems/audio/sfx.gd")


## Linha de estacas na direção da mira, cada vez maiores. O gelo do chão corre na
## frente e elas brotam atrás dele, inclinadas para a mira, abrindo um pouco para cada
## lado como uma ponta de flecha. Estacas em Leque:
## mais duas fileiras. Jardim de Gelo: elas ficam de pé e estouram no fim.
static func spikes(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	var done := {}
	_spike_row(world, center, dir, area, 22.0, done)
	if Combat.on(&"gelo/leque"):
		for angle: float in [0.5, -0.5]:
			_spike_row(world, center, dir.rotated(Vector3.UP, angle), area, 13.0, done)
	ElementFx.light(world, center + dir * 3.0 + Vector3.UP, Elements.color(E), 4.0, 7.0 * area, 0.6)
	Sfx.at(&"magia/gelo_q", center + dir * 3.0)


## Uma fileira. `done`: quem já levou, para duas fileiras não ferirem o mesmo.
static func _spike_row(world: Node, center: Vector3, dir: Vector3, area: float, damage: float, done: Dictionary) -> void:
	const COUNT := 8
	const GARDEN := 2.5
	var radius := 0.75 * area
	var side := Vector3(-dir.z, 0.0, dir.x)
	var garden := Combat.on(&"gelo/jardim")
	var points: Array = []
	for i in COUNT:
		var pos := ElementFx.on_floor(center) + dir * (0.9 + i * 0.75 * area)
		var wait := i * 0.045
		var size := (1.0 + i * 0.15) * area
		points.append(pos)
		var out := 1.0 if i % 2 == 0 else -1.0
		SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", size * 1.1), [pos + side * 0.16 * out * area],
				[dir.rotated(Vector3.UP, -0.2 * out)], {delay = wait, time = GARDEN if garden else 1.1 - wait * 0.6})
		ElementFx.after(world, wait, func() -> void:
			ElementFx.scar(world, pos, radius, E, 2.4)
			ElementFx.shards(world, pos + Vector3.UP * 0.3, Elements.color(E), 5, 4.5)
			PixelCamera.shake(1.5, 0.08)
			for t: Node3D in Combat.in_radius(world, pos, radius):
				if not done.has(t):
					done[t] = true
					Combat.hit(t, damage, E, dir)
					Combat.status(t).apply(E))
		if garden:
			ElementFx.after(world, wait + GARDEN, func() -> void:
				SheetFx.play(world, &"gelo_explosao_p", pos, {bias = 0.4})
				ElementFx.shockwave(world, pos, radius * 1.4, E, 0.3)
				if i % 2 == 0:
					Sfx.at(&"efeito/descongela", pos)
				Combat.area(world, pos, radius * 1.4, 12.0, E))
	if garden:
		for p: Vector3 in points:
			ElementFx.scar(world, p, radius, E, GARDEN)
		SpellZone.line(world, points, radius, GARDEN, 0.5, 4.0, E)


## Nevasca parada onde o mago mirou: o chão vira placa de gelo, véus de vento giram
## em volta e estacas brotam na borda, apontadas para quem está dentro. O meio fica limpo
## para se ver quem é. `dir` = a mira: de lá vem o granizo.
static func blizzard(world: Node, center: Vector3, area: float, dir := Vector3.RIGHT) -> void:
	const TIME := 4.0
	var radius := 3.0 * area
	var pos := ElementFx.on_floor(center)
	var middle := pos + Vector3.UP * 0.5
	SheetFx.play(world, SheetFx.fit(&"gelo_explosao", radius * 0.8), pos, {bias = -0.2})
	ElementFx.shockwave(world, pos, radius, E, 0.4)
	Sfx.at(&"magia/gelo_e", pos)
	ElementFx.scar(world, pos, radius, E, TIME)
	ElementFx.light(world, pos + Vector3.UP * 1.5, Elements.color(E), 3.5, 3.0 + radius, TIME)
	# o vento: um anel lento na borda e um rápido por dentro
	for ring: Array in [[0.74, 2.1, 1.5], [0.3, 1.9, 3.2]]:
		SheetFx.many(world, &"gelo_rajada", SheetFx.ring(middle, radius * ring[0], ring[1]),
				{time = TIME, spin = ring[2], center = middle, bias = 0.3})
	# estacas que brotam em ondas, cada vez num pedaço da borda, no rumo do vento
	var sprouts := PackedVector3Array()
	var delays := PackedFloat32Array()
	var amount := roundi(8.0 * area)
	for i in amount:
		var a := TAU * i * 0.382
		sprouts.append(pos + Vector3(cos(a), 0.0, sin(a)) * radius * (0.88 if i % 3 != 0 else 0.45))
		delays.append(0.15 + (TIME - 1.2) * i / amount)
	SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", 1.1 * area), sprouts, SheetFx.outward(pos, sprouts, 0.5, true), {time = 0.7}, delays)
	_snowfall(world, pos, radius, TIME)
	SpellZone.spawn(world, pos, radius, TIME, 0.5, 6.0, E)
	if Combat.on(&"gelo/granizo"):
		for i in 11:
			ElementFx.after(world, 0.3 + i * 0.32, _hail.bind(world, pos, radius, i, area, dir))
	if Combat.on(&"gelo/olho"):
		ElementFx.after(world, TIME, func() -> void: _close_eye(world, pos, radius))


## Granizo: uma lança de gelo cai em diagonal em alguém dentro da Nevasca, ou num canto dela.
static func _hail(world: Node, center: Vector3, reach: float, i: int, area: float, dir: Vector3) -> void:
	const FALL := 0.24
	var inside := Combat.in_radius(world, center, reach)
	var a := i * 2.4
	var pos := center + Vector3(cos(a), 0.0, sin(a)) * reach * sqrt((i % 5 + 0.5) / 5.0) * 0.85
	if not inside.is_empty() and i % 3 != 2:
		pos = ElementFx.on_floor(inside[i % inside.size()].global_position)
	var start := pos + Vector3(-4.4 if dir.x >= 0.0 else 4.4, 4.4, -0.6)
	var stone := Node3D.new()
	world.add_child(stone)
	stone.global_position = start
	SheetFx.attach(stone, &"gelo_lanca", Vector3.ZERO, {direction = (pos - start).normalized(), stand = 0.0, bias = 0.7})
	var tw := stone.create_tween()
	tw.tween_method(func(k: float) -> void: stone.global_position = start.lerp(pos, k), 0.0, 1.0, FALL)
	tw.tween_callback(func() -> void:
		SheetFx.play(world, SheetFx.fit(&"gelo_explosao", 1.1 * area), pos, {bias = 0.4})
		ElementFx.shards(world, pos + Vector3.UP * 0.4, Elements.color(E), 7, 4.5)
		Sfx.at(&"acerto/gelo", pos, 5.0, 0.7)
		PixelCamera.shake(1.5, 0.08)
		Combat.area(world, pos, 1.1 * area, 14.0, E)
		stone.queue_free())


## Neve em diagonal: poucos flocos grandes, que caem devagar.
static func _snowfall(world: Node, pos: Vector3, radius: float, time: float) -> void:
	var snow := ElementFx.particles([Color(1, 1, 1, 0.0), Color(1, 1, 1), Color(0.75, 0.93, 1.0), Color(0.5, 0.75, 1.0, 0.0)],
			mini(160, roundi(12.0 * radius * radius)), 1.1, 0.085, ElementFx.Shape.DIAMOND, 1.5)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(radius * 0.8, 0.5, radius * 0.8)
	snow.direction = Vector3(1.0, -1.0, 0.2)
	snow.spread = 12.0
	snow.initial_velocity_min = 2.2
	snow.initial_velocity_max = 3.4
	world.add_child(snow)
	snow.global_position = pos + Vector3(-1.0, 2.6, -0.2)
	snow.emitting = true
	var tw := snow.create_tween()
	tw.tween_interval(time - 0.4)
	tw.tween_callback(func() -> void: snow.emitting = false)
	tw.tween_interval(1.3)
	tw.tween_callback(snow.queue_free)


## Olho da Nevasca: ela se fecha no meio e prende quem ainda está dentro.
static func _close_eye(world: Node, pos: Vector3, radius: float) -> void:
	var jaws := SheetFx.ring(pos, radius * 0.6, 1.5)
	SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", radius * 0.55), jaws, SheetFx.outward(pos, jaws, 0.0, true), {time = 0.5, together = true})
	ElementFx.explosion(world, pos, radius, E)
	Sfx.at(&"magia/gelo_olho", pos)
	PixelCamera.shake(3.5, 0.3)
	for t: Node3D in Combat.in_radius(world, pos, radius):
		Combat.hit(t, 40.0, E, Combat.away(pos, t), false)
		Combat.status(t).freeze(Combat.freeze_time)


## Congela tudo ao redor e depois estilhaça. Com o Segundo Inverno, o gelo cresce de
## novo dos cacos e quebra outra vez.
static func absolute_zero(world: Node, center: Vector3, area: float) -> void:
	const BREAK := 1.95    # quando tudo quebra
	const AGAIN := 1.15
	var radius := 9.0 * area
	var pos := ElementFx.on_floor(center)
	ScreenFx.flash(Color(0.8, 0.95, 1.0), 0.8, 0.6)
	Sfx.at(&"magia/gelo_r", pos)
	ScreenFx.darken(0.28, 1.9, 0.25)
	_winter(world, pos, radius, 0.45, BREAK, 80.0)
	if Combat.on(&"gelo/segundo"):
		ElementFx.after(world, BREAK + 0.3, func() -> void:
			Sfx.at(&"magia/gelo_segundo", pos)
			ScreenFx.flash(Color(0.8, 0.95, 1.0), 0.45, 0.35)
			_winter(world, pos, radius, 0.3, AGAIN, 40.0))


## Um inverno: em `spread` segundos o gelo chega à borda e em `breaks` tudo quebra.
static func _winter(world: Node, pos: Vector3, radius: float, spread: float, breaks: float, damage: float) -> void:
	ElementFx.after(world, breaks - 0.3, Sfx.hush.bind(0.3))
	ElementFx.shockwave(world, pos, radius, E, 0.55, 0.12)
	ElementFx.scar(world, pos, radius, E, breaks + 1.45)
	ElementFx.light(world, pos + Vector3.UP * 2.0, Elements.color(E), 6.0, 2.0 + radius, 2.4)
	PixelCamera.shake(3.0, 0.3)
	SheetFx.play(world, &"gelo_explosao_g", pos, {bias = -0.3})
	# coroas de estacas que correm até a borda, apontadas para fora, cada uma maior que a
	# de dentro, e quebram todas na mesma hora
	var rings := maxi(3, roundi(radius / 2.6))
	for i in rings:
		var k := (i + 0.95) / rings
		var points := SheetFx.ring(pos, radius * k, 2.7, i * 0.8)
		var delays := PackedFloat32Array()
		for j in points.size():
			points[j] += Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2))
			delays.append(randf() * 0.06)
		var wait := spread * i / rings
		SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", 1.2 + 1.2 * k), points, SheetFx.outward(pos, points, 0.18 if i % 2 == 0 else -0.18),
				{delay = wait, time = breaks - wait - 0.22, together = true}, delays)
	var caught: Array[int] = []
	Combat.wave(world, pos, radius, spread, func(t: Node3D) -> void:
		caught.append(t.get_instance_id())
		Combat.status(t).freeze(breaks + 0.65))
	ElementFx.after(world, breaks, func() -> void:
		Sfx.at(&"magia/gelo_r_quebra", pos)
		ScreenFx.flash(Color(0.85, 0.97, 1.0), 0.55, 0.3)
		PixelCamera.shake(6.0, 0.45)
		ElementFx.shockwave(world, pos, radius, E, 0.4, 0.06)
		for id in caught:
			var t := instance_from_id(id) as Node3D
			if t == null:
				continue
			Combat.hit(t, damage, E, Combat.away(pos, t), false)
			Combat.status(t).thaw()
			SheetFx.play(world, &"gelo_explosao_p", t.global_position, {bias = 0.5}))


## Freada de Gelo: o dash termina numa freada e o gelo salta para todos os lados. Estacas
## baixas, de ponta para fora, ferem e congelam na hora quem estiver perto e logo se quebram.
static func dash_brake(world: Node, to: Vector3, area: float) -> void:
	const HOLD := 0.35
	var radius := 1.8 * area
	var pos := ElementFx.on_floor(to)
	var look := Combat.look(E)
	# uma roda de estacas baixas na borda e, por trás dele, três grandes: o mago fica à vista
	var low := SheetFx.pick(StringName(look + "_estaca"), area)
	var rim := SheetFx.ring(pos, radius - SheetFx.size_of(low) * 0.5, 0.85 * area)
	SheetFx.stakes(world, low, rim, SheetFx.outward(pos, rim), {time = HOLD}, PackedFloat32Array(), 22.0)
	var big := SheetFx.pick(StringName(look + "_estaca"), 1.5 * area)
	var crest := PackedVector3Array()
	for angle: float in [-0.75, 0.0, 0.75]:
		crest.append(pos + Vector3.FORWARD.rotated(Vector3.UP, angle) * (radius - SheetFx.size_of(big) * 0.5))
	SheetFx.stakes(world, big, crest, SheetFx.outward(pos, crest), {time = HOLD})
	ElementFx.shockwave(world, pos, radius, look, 0.32)
	ElementFx.scar(world, pos, radius, look)
	ElementFx.light(world, pos + Vector3.UP * 0.8, Elements.color(look), 5.0, 3.0 + radius * 2.0, 0.4)
	ElementFx.shards(world, pos + Vector3.UP * 0.3, Elements.color(look), 18, 6.0)
	Sfx.at(&"efeito/freada", pos)
	PixelCamera.shake(2.5, 0.18)
	for t: Node3D in Combat.in_radius(world, pos, radius):
		Combat.hit(t, 18.0, E, Combat.away(pos, t), false)
		Combat.status(t).freeze(1.2)


## Gelo no chão por onde o mago passou, com estacas no rumo do dash.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.2
	var width := 0.55 * area
	var points: Array = []
	var sprouts := PackedVector3Array()
	var aims := PackedVector3Array()
	var delays := PackedFloat32Array()
	var dir := Combat.flat_dir(from, to)
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		aims.append(dir.rotated(Vector3.UP, 0.25 if i % 2 == 0 else -0.25))
		ElementFx.scar(world, p, width + 0.1, E, TIME)
		sprouts.append(p + Vector3(randf_range(-0.15, 0.15), 0.0, (0.5 if i % 2 == 0 else -0.5) * width))
		delays.append(i * 0.03)
	SheetFx.stakes(world, SheetFx.pick(&"gelo_estaca", area), sprouts, aims, {time = TIME - 0.6}, delays)
	SpellZone.line(world, points, width, TIME, 0.55, 3.0, E)
