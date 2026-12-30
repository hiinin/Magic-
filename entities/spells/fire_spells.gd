class_name FireSpells
extends RefCounted
## Fogo: Nova de Brasas (Q), Muralha de Fogo (E), Meteoro (R) e o rastro do
## dash. `area` multiplica o tamanho de tudo, dano e desenho (1 = normal).

const E := Elements.FOGO
const Sfx := preload("res://systems/audio/sfx.gd")


## Chão em chamas: fere quem pisa e mostra o fogo até onde ele alcança.
static func embers(world: Node, pos: Vector3, radius: float, time: float, damage: float) -> void:
	ElementFx.ground(world, pos, radius, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), time)
	SheetFx.many(world, SheetFx.pick(&"fogo_chama", 0.4 + radius * 0.2),
			SheetFx.scatter(pos, radius * 0.8, maxi(3, roundi(3.2 * radius * radius))), {time = time})
	SpellZone.spawn(world, pos, radius, time, 0.5, damage, E)


## Anel de fogo que se abre em volta do mago. Nova Dupla: outro, bem maior, logo
## depois. Terra em Brasa: o chão continua queimando.
static func nova(world: Node, center: Vector3, area: float) -> void:
	var radius := 3.5 * area
	var pos := ElementFx.on_floor(center)
	_nova_ring(world, pos, radius, 25.0)
	if Combat.on(&"fogo/dupla"):
		ElementFx.after(world, 0.45, func() -> void: _nova_ring(world, pos, radius * 1.45, 20.0))
	if Combat.on(&"fogo/brasas"):
		ElementFx.after(world, 0.3, func() -> void: embers(world, pos, radius * 0.92, 3.0, 5.0))


static func _nova_ring(world: Node, pos: Vector3, radius: float, damage: float) -> void:
	const TIME := 0.28
	ElementFx.crowns(world, &"fogo_labareda", pos, radius, TIME)
	ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 7.0, 4.0 + radius * 1.2, 0.5)
	ElementFx.scar(world, pos, radius, E)
	PixelCamera.shake(3.0, 0.25)
	Sfx.at(&"magia/fogo_q", pos)
	Combat.wave(world, pos, radius, TIME, func(t: Node3D) -> void:
		Combat.hit(t, damage, E, Combat.away(pos, t))
		Combat.status(t).apply(E))


## Parede de chamas atravessada na direção da mira. Com a Muralha em Cruz, sobe
## outra no sentido da mira; com a Muralha em Marcha, mais duas à frente.
static func wall(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	var pos := ElementFx.on_floor(center)
	_wall_line(world, pos, Vector3(-dir.z, 0.0, dir.x).normalized(), area)
	if Combat.on(&"fogo/cruz"):
		_wall_line(world, pos, dir, area)
	if Combat.on(&"fogo/marcha"):
		for i: int in [1, 2]:
			ElementFx.after(world, i * 0.5, func() -> void:
				var next := pos + dir * i * 1.5 * area
				_wall_line(world, next, Vector3(-dir.z, 0.0, dir.x).normalized(), area)
				PixelCamera.shake(1.5, 0.15)
				Sfx.at(&"estouro/fogo", next, -3.0, 0.85))
	PixelCamera.shake(1.5, 0.2)
	Sfx.at(&"magia/fogo_e", pos)


static func _wall_line(world: Node, pos: Vector3, across: Vector3, area: float) -> void:
	const TIME := 3.5
	var half := 2.2 * area
	var width := 0.45 * area
	var count := roundi(half * 2.0 / 0.55) + 1
	var points := PackedVector3Array()
	for i in count:
		points.append(pos + across * lerpf(-half, half, float(i) / (count - 1)))
		ElementFx.ground(world, points[i], width + 0.12, ElementFx.Ground.FIRE, Elements.color(E),
				Elements.color(E, "dark"), TIME)
	# fileiras: labaredas altas atrás, chamas menores na frente e nos vãos
	var rows := maxi(2, roundi(width / 0.24))
	for row in rows:
		var line := PackedVector3Array()
		var shift := across * (0.27 if row % 2 == 1 else 0.0)
		shift += Vector3(0.0, 0.0, lerpf(-width, width, (row + 0.5) / rows) * 0.8)
		for p in points:
			line.append(p + shift)
		SheetFx.many(world, SheetFx.pick(&"fogo_chama", 0.75 if row == rows - 1 else 1.35), line, {time = TIME})
	SheetFx.many(world, &"fogo_labareda", points)
	for k: float in [0.25, 0.75]:
		ElementFx.light(world, points[int(k * (count - 1))] + Vector3.UP, Elements.color(E), 4.0, 5.0 * area, TIME)
	SpellZone.line(world, Array(points), width, TIME, 0.35, 6.0, E)


## Marca o chão e derruba um meteoro em diagonal, no sentido da mira (`dir`).
static func meteor(world: Node, center: Vector3, area: float, dir := Vector3.RIGHT) -> void:
	const FALL := 0.9
	var radius := 3.5 * area
	var pos := ElementFx.on_floor(center)
	_rock(world, &"fogo_meteoro_g", pos, FALL, 0.0, dir)
	Sfx.at(&"magia/fogo_r_queda", pos)
	# um instante de silêncio logo antes de bater: o estouro parece maior
	ElementFx.after(world, FALL - 0.14, Sfx.hush.bind(0.14))
	# área maior: pedras menores caem junto, no resto do círculo
	for i in roundi((area - 1.0) * 5.0):
		var a := TAU * i * 0.382 + 0.6
		_rock(world, &"fogo_meteoro_p", pos + Vector3(cos(a), 0.0, sin(a)) * radius * 0.65, FALL - 0.12, randf() * 0.12, dir)
	ElementFx.telegraph(world, pos, radius, E, FALL, func() -> void:
		Sfx.at(&"magia/fogo_r", pos)
		ElementFx.explosion(world, pos, radius, E)
		ElementFx.shards(world, pos + Vector3.UP * 0.4, Color(0.5, 0.2, 0.12), 30, 9.0)
		SheetFx.many(world, &"fogo_labareda", SheetFx.ring(pos, radius * 0.8, 1.2), {delay = 0.08})
		ScreenFx.flash(Color(1.0, 0.65, 0.3), 0.5, 0.4)
		PixelCamera.shake(7.0, 0.6)
		Combat.area(world, pos, radius, 150.0, E)
		if Combat.on(&"fogo/lava"):
			_lake(world, pos, radius)
		else:
			embers(world, pos, radius * 0.7, 3.0, 5.0)
		if Combat.on(&"fogo/chuva"):
			_shower(world, pos, radius, area, dir))


## Lago de Lava: a cratera inteira ferve, com labaredas que pulam dela.
static func _lake(world: Node, pos: Vector3, radius: float) -> void:
	const TIME := 6.0
	embers(world, pos, radius, TIME, 9.0)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 5.0, 3.0 + radius * 1.4, TIME)
	Sfx.at(&"magia/fogo_lava", pos)
	for i in 14:
		var a := i * 2.4
		var spot := pos + Vector3(cos(a), 0.0, sin(a)) * radius * sqrt((i + 0.5) / 14.0) * 0.85
		ElementFx.after(world, 0.4 + i * 0.38, func() -> void:
			SheetFx.play(world, &"fogo_labareda", spot)
			SheetFx.play(world, &"fogo_explosao_p", spot, {bias = 0.2}))


## Chuva de Meteoros: mais cinco pedras, menores, na borda da cratera.
static func _shower(world: Node, center: Vector3, reach: float, area: float, dir: Vector3) -> void:
	const FALL := 0.55
	var radius := 1.6 * area
	var turn := randf() * TAU
	for i in 5:
		var a := turn + TAU * i * 0.4
		var pos := center + Vector3(cos(a), 0.0, sin(a)) * reach
		ElementFx.after(world, 0.2 + i * 0.22, func() -> void:
			_rock(world, &"fogo_meteoro_p", pos, FALL, 0.0, dir)
			ElementFx.telegraph(world, pos, radius, E, FALL, func() -> void:
				Sfx.at(&"estouro/fogo", pos)
				ElementFx.explosion(world, pos, radius, E)
				PixelCamera.shake(3.0, 0.2)
				Combat.area(world, pos, radius, 45.0, E)))


static func _rock(world: Node, sheet: StringName, pos: Vector3, time: float, delay: float, dir: Vector3) -> void:
	var start := pos + Vector3(-9.0 if dir.x >= 0.0 else 9.0, 9.0, -1.5)
	var rock := Node3D.new()
	world.add_child(rock)
	rock.global_position = start
	SheetFx.attach(rock, sheet, Vector3.ZERO, {direction = (pos - start).normalized(), stand = 0.0, bias = 0.6})
	var glow := OmniLight3D.new()
	glow.light_color = Elements.color(E)
	glow.light_energy = 6.0
	glow.omni_range = 7.0
	rock.add_child(glow)
	var tw := rock.create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_method(func(t: float) -> void:
		rock.global_position = start.lerp(pos + Vector3.UP * 0.4, t * t), 0.0, 1.0, time)
	tw.tween_callback(rock.queue_free)


## Bola que Quica: do lugar da explosão ela pula para a frente e explode de novo.
static func bounce(world: Node, from: Vector3, dir: Vector3, reach: float, radius: float, damage: float) -> void:
	const HOP := 0.3
	var to := from + dir * reach
	var ball := Node3D.new()
	world.add_child(ball)
	ball.global_position = from + Vector3.UP * 0.4
	SheetFx.attach(ball, &"fogo_bola", Vector3.ZERO, {direction = dir, stand = 0.0, bias = 0.6})
	var tw := ball.create_tween()
	tw.tween_method(func(k: float) -> void:
		ball.global_position = from.lerp(to, k) + Vector3.UP * (0.4 + sin(k * PI) * 1.1), 0.0, 1.0, HOP)
	tw.tween_callback(func() -> void:
		ElementFx.explosion(world, to, radius, E)
		Sfx.at(&"estouro/fogo", to, -3.0, 1.15)
		Combat.area(world, to, radius, damage, E)
		ball.queue_free())


## Chegada Explosiva: estoura o lugar onde o dash termina, com o mago no meio.
static func dash_burst(world: Node, to: Vector3, area: float) -> void:
	var radius := 1.7 * area
	var pos := ElementFx.on_floor(to)
	var look := Combat.look(E)
	ElementFx.explosion(world, pos, radius, look, true, &"", true)
	# as labaredas abrem na frente dele, para o mago não sumir atrás do fogo
	var fires := PackedVector3Array()
	for p in SheetFx.ring(pos, radius * 0.75, 0.9):
		if p.z < pos.z + 0.35 * radius:
			fires.append(p)
	SheetFx.many(world, StringName(look + "_labareda"), fires, {delay = 0.05})
	Sfx.at(&"estouro/fogo", pos, 0.0, 0.9)
	PixelCamera.shake(2.5, 0.18)
	Combat.area(world, pos, radius, 22.0, E)


## Rastro em chamas entre o começo e o fim do dash.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.0
	var width := 0.45 * area
	var points: Array = []
	var fires := PackedVector3Array()
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		ElementFx.ground(world, p, width + 0.05, ElementFx.Ground.FIRE, Elements.color(E), Elements.color(E, "dark"), TIME)
		for k in maxi(2, roundi(2.0 * area)):
			fires.append(p + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-width, width) * 0.7))
	SheetFx.many(world, SheetFx.pick(&"fogo_chama", 0.7 * area), fires, {time = TIME})
	SpellZone.line(world, points, width, TIME, 0.4, 4.0, E)
