class_name FrostSpells
extends RefCounted
## Gelo: Estacas Glaciais (Q), Nevasca (E), Zero Absoluto (R) e o rastro do
## dash. `area` multiplica o tamanho de tudo, dano e desenho (1 = normal).

const E := Elements.GELO
const Sfx := preload("res://systems/audio/sfx.gd")


## Linha de estacas na direção da mira, cada vez maiores.
static func spikes(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	const COUNT := 8
	var radius := 0.75 * area
	var done := {}
	for i in COUNT:
		var pos := ElementFx.on_floor(center) + dir * (0.9 + i * 0.75 * area)
		var wait := i * 0.045
		SheetFx.play(world, SheetFx.pick(&"gelo_cristal", (1.0 + i * 0.15) * area), pos, {delay = wait, time = 1.1})
		ElementFx.after(world, wait, func() -> void:
			ElementFx.scar(world, pos, radius, E, 2.4)
			PixelCamera.shake(1.5, 0.08)
			for t: Node3D in Combat.in_radius(world, pos, radius):
				if not done.has(t):
					done[t] = true
					Combat.hit(t, 22.0, E, dir)
					Combat.status(t).apply(E))
	ElementFx.light(world, center + dir * 3.0 + Vector3.UP, Elements.color(E), 4.0, 7.0 * area, 0.6)
	Sfx.at(&"magia/gelo_q", center + dir * 3.0)


## Nevasca parada onde o mago mirou.
static func blizzard(world: Node, center: Vector3, area: float) -> void:
	const TIME := 4.0
	var radius := 3.0 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.shockwave(world, pos, radius, E, 0.4)
	Sfx.at(&"magia/gelo_e", pos)
	ElementFx.scar(world, pos, radius, E, TIME)
	ElementFx.light(world, pos + Vector3.UP * 1.5, Elements.color(E), 3.5, 3.0 + radius, TIME)
	# rajadas girando em dois anéis, um mais rápido que o outro
	for ring: Array in [[0.68, 1.5, 1.6], [0.25, 1.2, 3.0]]:
		var middle := pos + Vector3.UP * 0.5
		SheetFx.many(world, &"gelo_rajada", SheetFx.ring(middle, radius * ring[0], ring[1]),
				{time = TIME, spin = ring[2], center = middle, bias = 0.3})
	# cristais que brotam e quebram por toda a área
	var sprouts := SheetFx.scatter(pos, radius * 0.88, roundi(9.0 * area * area))
	var delays := PackedFloat32Array()
	for i in sprouts.size():
		delays.append(randf_range(0.1, TIME - 0.9))
	SheetFx.many(world, &"gelo_cristal_p", sprouts, {time = 0.4}, delays)
	# neve em diagonal
	var snow := ElementFx.particles([Color(1, 1, 1, 0.0), Color(1, 1, 1), Color(0.6, 0.85, 1.0), Color(0.4, 0.6, 1.0, 0.0)],
			mini(400, roundi(110 * area * area)), 0.9, 0.09, ElementFx.Shape.DOT, 1.5)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(radius * 0.8, 0.5, radius * 0.8)
	snow.direction = Vector3(1.0, -1.0, 0.2)
	snow.spread = 12.0
	snow.initial_velocity_min = 3.0
	snow.initial_velocity_max = 4.5
	world.add_child(snow)
	snow.global_position = pos + Vector3(-1.0, 2.6, -0.2)
	snow.emitting = true
	var tw := snow.create_tween()
	tw.tween_interval(TIME - 0.4)
	tw.tween_callback(func() -> void: snow.emitting = false)
	tw.tween_interval(1.1)
	tw.tween_callback(snow.queue_free)
	SpellZone.spawn(world, pos, radius, TIME, 0.5, 6.0, E)


## Congela tudo ao redor e depois estilhaça.
static func absolute_zero(world: Node, center: Vector3, area: float) -> void:
	const SPREAD := 0.45   # tempo do gelo até a borda
	const BREAK := 1.95    # quando tudo quebra
	var radius := 9.0 * area
	var pos := ElementFx.on_floor(center)
	ScreenFx.flash(Color(0.8, 0.95, 1.0), 0.8, 0.6)
	Sfx.at(&"magia/gelo_r", pos)
	ElementFx.after(world, BREAK - 0.3, Sfx.hush.bind(0.3))
	ScreenFx.darken(0.28, 1.9, 0.25)
	ElementFx.shockwave(world, pos, radius, E, 0.55, 0.12)
	ElementFx.scar(world, pos, radius, E, 3.4)
	ElementFx.light(world, pos + Vector3.UP * 2.0, Elements.color(E), 6.0, 2.0 + radius, 2.4)
	PixelCamera.shake(3.0, 0.3)
	# anéis de cristal que crescem até a borda e quebram todos na mesma hora
	var rings := maxi(3, roundi(radius / 2.2))
	for i in rings:
		var k := (i + 0.95) / rings
		var points := SheetFx.ring(pos, radius * k, 2.3, i * 0.8)
		var delays := PackedFloat32Array()
		for j in points.size():
			points[j] += Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
			delays.append(randf() * 0.06)
		var wait := SPREAD * i / rings
		SheetFx.many(world, &"gelo_cristal_m" if i % 2 == 0 else &"gelo_cristal_g", points,
				{delay = wait, time = BREAK - wait - 0.22, together = true}, delays)
	var caught: Array[int] = []
	Combat.wave(world, pos, radius, SPREAD, func(t: Node3D) -> void:
		caught.append(t.get_instance_id())
		Combat.status(t).freeze(2.6))
	ElementFx.after(world, BREAK, func() -> void:
		Sfx.at(&"magia/gelo_r_quebra", pos)
		ScreenFx.flash(Color(0.85, 0.97, 1.0), 0.55, 0.3)
		PixelCamera.shake(6.0, 0.45)
		ElementFx.shockwave(world, pos, radius, E, 0.4, 0.06)
		for id in caught:
			var t := instance_from_id(id) as Node3D
			if t == null:
				continue
			Combat.hit(t, 80.0, E, Combat.away(pos, t), false)
			Combat.status(t).thaw()
			SheetFx.play(world, &"gelo_explosao_p", t.global_position, {bias = 0.5}))


## Gelo no chão por onde o mago passou.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.2
	var width := 0.55 * area
	var points: Array = []
	var sprouts := PackedVector3Array()
	var delays := PackedFloat32Array()
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		ElementFx.scar(world, p, width + 0.1, E, TIME)
		sprouts.append(p + Vector3(randf_range(-0.15, 0.15), 0.0, (0.5 if i % 2 == 0 else -0.5) * width))
		delays.append(i * 0.03)
	SheetFx.many(world, SheetFx.pick(&"gelo_cristal", 0.9 * area), sprouts, {time = TIME - 0.6}, delays)
	SpellZone.line(world, points, width, TIME, 0.55, 3.0, E)
