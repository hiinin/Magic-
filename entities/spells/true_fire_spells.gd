extends RefCounted
## Fogo Verdadeiro (fogo + gelo): Chama Verdadeira (ataque), Nova Verdadeira (a
## Nova transformada), Estacas em Chamas (as Estacas transformadas), Pira
## Verdadeira (R) e o rastro do dash. Uma chama ROXA que não esfria em fumaça,
## esfria em gelo lilás: tudo o que ela pega queima e congela ao mesmo tempo
## (StatusEffects.ignite_true). `area` multiplica dano e desenho.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

const E := Elements.VAPOR
const FOGO := Elements.FOGO
const GELO := Elements.GELO
const Sfx := preload("res://systems/audio/sfx.gd")
## Meia abertura da chama, em radianos (a mesma do desenho).
const SPREAD := 0.34


## Ataque: um jato contínuo em cone, curto e largo, que pega todo mundo. Um
## toque queima, o outro esfria.
static func attack(world: Node3D, player: Player, dir: Vector3, shot: int, area: float, power := 1.0) -> void:
	var length := 5.4 * area * player.reach_mult
	var origin := ElementFx.on_floor(player.global_position)
	var muzzle := origin + Vector3.UP * player.attack_height + dir * 0.6
	var reach := Combat.reach_to_wall(world, origin + Vector3.UP * player.attack_height, dir, length, player)
	var drawn := length - 0.6
	var sheet := SheetFx.pick(&"vapor_sopro", drawn)
	SheetFx.play(world, sheet, muzzle, {direction = dir, reach = true, stand = 0.0, bias = 0.3,
			stretch = drawn / SheetFx.size_of(sheet)})
	MagicFx.muzzle(world, muzzle, E)
	if shot % 3 == 0:  # o chão embaixo do jato fica aceso
		ElementFx.scar(world, origin + dir * reach * 0.72, 0.9 * area, E, 1.1)
	for t: Node3D in Combat.targets(world):
		var to := t.global_position - origin
		to.y = 0.0
		var along := to.dot(dir)
		if along <= 0.0 or along > reach + 0.3 or (to - dir * along).length() > along * tan(SPREAD) + 0.35:
			continue
		Combat.hit(t, 7.0 * power, FOGO if shot % 2 == 0 else GELO, dir, true, shot % 2 == 0)
		if shot % 2 == 1:
			StormSpells.spark(world, t.global_position + Vector3.UP * 0.8, E)


## Chão aceso: queima e esfria quem pisa.
static func embers(world: Node, pos: Vector3, radius: float, time: float, damage: float) -> void:
	ElementFx.scar(world, pos, radius, E, time)
	SheetFx.many(world, SheetFx.pick(&"vapor_chama", 0.4 + radius * 0.2),
			SheetFx.scatter(pos, radius * 0.85, maxi(3, roundi(1.1 * radius * radius))), {time = time})
	SpellZone.spawn(world, pos, radius, time, 0.5, damage, E).marks = [FOGO, GELO]


## Nova + gelo: o anel de chamas congela e queima quem estiver em volta.
static func nova(world: Node, center: Vector3, area: float) -> void:
	const TIME := 0.28
	var radius := 3.7 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.crowns(world, &"vapor_labareda", pos, radius, TIME, {}, 1.25)
	ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 7.0, 4.0 + radius * 1.2, 0.5)
	PixelCamera.shake(3.0, 0.25)
	Sfx.at(&"magia/vapor_fogo", pos)
	# na borda, estacas em chamas apontadas para fora
	var border := SheetFx.ring(pos, radius * 0.88, 2.1 * area, 0.3)
	SheetFx.stakes(world, SheetFx.pick(&"vapor_estaca", 1.2 * area), border, SheetFx.outward(pos, border), {delay = TIME * 0.8, time = 1.5})
	Combat.wave(world, pos, radius, TIME, func(t: Node3D) -> void:
		Combat.hit(t, 26.0, FOGO, Combat.away(pos, t))
		Combat.status(t).ignite_true())
	ElementFx.after(world, TIME, func() -> void: embers(world, pos, radius * 0.92, 3.0, 4.0))


## Estacas + fogo: brotam em linha já em chamas, inclinadas para a mira, queimam quem
## está perto e, no fim, estouram todas.
static func spikes(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	const COUNT := 6
	const BURN := 1.7
	var radius := 0.85 * area
	var blast := 1.2 * area
	var side := Vector3(-dir.z, 0.0, dir.x) * 0.7 * area
	var done := {}
	var points: Array = []
	Sfx.at(&"magia/vapor_gelo", center + dir * 3.0)  # brotam, ardem e estouram
	for i in COUNT:
		var pos := ElementFx.on_floor(center) + dir * (1.0 + i * 1.0 * area)
		var wait := i * 0.05
		points.append(pos)
		var sheet := SheetFx.pick(&"vapor_estaca", (1.4 + i * 0.12) * area)
		var out := 0.2 if i % 2 == 0 else -0.2
		SheetFx.stakes(world, sheet, [pos], [dir.rotated(Vector3.UP, out)], {delay = wait, time = BURN - 0.2})
		if area > 1.35:
			SheetFx.stakes(world, sheet, [pos + side, pos - side], [dir.rotated(Vector3.UP, -0.3), dir.rotated(Vector3.UP, 0.3)],
					{delay = wait, time = BURN - 0.2})
		ElementFx.after(world, wait, func() -> void:
			ElementFx.scar(world, pos, radius, E, BURN + 0.4)
			PixelCamera.shake(1.5, 0.08)
			for t: Node3D in Combat.in_radius(world, pos, radius):
				if not done.has(t):
					done[t] = true
					Combat.hit(t, 18.0, GELO, dir)
					Combat.status(t).ignite_true(BURN))
		ElementFx.after(world, wait + BURN, func() -> void:
			ElementFx.shockwave(world, pos, blast, E, 0.3)
			SheetFx.play(world, &"vapor_explosao_p", pos, {bias = 0.4})
			PixelCamera.shake(2.0, 0.12)
			Combat.area(world, pos, blast, 22.0, FOGO))
	ElementFx.light(world, center + dir * 3.0 + Vector3.UP, Elements.color(E), 4.0, 7.0 * area, BURN)
	SpellZone.line(world, points, radius, BURN, 0.4, 4.0, E).marks = [FOGO, GELO]


## Pira: uma coluna de fogo no meio e uma roda de colunas menores. Prende todos no gelo,
## queima e estilhaça de uma vez. Três Piras: uma menor de cada lado (`dir` = a mira).
static func pyre(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	_pyre(world, center, 3.8 * area, 1.0)
	if Combat.on(&"vapor/tres"):
		var side := Vector3(-dir.z, 0.0, dir.x) * 5.2 * area
		for i in 2:
			ElementFx.after(world, 0.2 + i * 0.15, _pyre.bind(world, center + side * (1 - 2 * i), 2.2 * area, 0.5))


## Uma Pira. A Perpétua queima por mais tempo e deixa o chão aceso.
static func _pyre(world: Node, center: Vector3, radius: float, power: float) -> void:
	const WARN := 0.55
	var lasting := Combat.on(&"vapor/perpetua")
	var burning := 4.0 if lasting else 2.2
	var pos := ElementFx.on_floor(center)
	Sfx.at(&"magia/vapor", pos)
	ElementFx.telegraph(world, pos, radius, E, WARN, func() -> void:
		Sfx.at(&"magia/pira", pos)
		ScreenFx.flash(Color(0.8, 0.62, 1.0), 0.4, 0.3)
		PixelCamera.shake(5.0, 0.4)
		ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
		ElementFx.scar(world, pos, radius, E, burning + 0.6)
		SheetFx.play(world, SheetFx.pick(&"vapor_pira", SheetFx.size_of(&"vapor_pira_g") * power), pos, {time = burning - 0.3, bias = 0.3})
		var around := maxi(3, roundi(radius * 1.58))
		SheetFx.many(world, &"vapor_pira_p", SheetFx.ring(pos, radius * 0.72, TAU * radius * 0.72 / around, 0.5),
				{time = burning - 0.4, together = true}, PackedFloat32Array(range(around).map(func(i: int) -> float: return i * 0.035)))
		SheetFx.many(world, &"vapor_chama_p", SheetFx.ring(pos, radius * 0.95, 0.8), {time = burning})
		ElementFx.light(world, pos + Vector3.UP * 2.0, Elements.color(E), 7.0, 4.0 + radius, burning)
		ElementFx.light(world, pos + Vector3.UP * 0.6, Elements.color(E, "dark"), 5.0, 2.0 + radius, burning)
		Combat.wave(world, pos, radius, 0.2, func(t: Node3D) -> void:
			Combat.hit(t, 45.0 * power, FOGO, Combat.away(pos, t))
			Combat.status(t).ignite_true(burning))
		SpellZone.spawn(world, pos, radius, burning, 0.35, 8.0 * power, E).marks = [FOGO, GELO]
		ElementFx.after(world, burning - 0.12, Sfx.hush.bind(0.12))
		ElementFx.after(world, burning, func() -> void:
			Sfx.at(&"magia/pira_quebra", pos)
			ElementFx.explosion(world, pos, radius, E)
			ScreenFx.flash(Color(0.93, 0.78, 1.0), 0.45, 0.3)
			PixelCamera.shake(6.0, 0.45)
			Combat.area(world, pos, radius, 70.0 * power, GELO)
			if lasting:
				embers(world, pos, radius * 0.9, 3.0, 5.0)))


## O dash deixa chamas roxas no caminho.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.2
	var width := 0.6 * area
	var points: Array = []
	var fires := PackedVector3Array()
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		ElementFx.scar(world, p, width + 0.05, E, TIME)
		for k in maxi(2, roundi(1.6 * area)):
			fires.append(p + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-width, width) * 0.75))
	SheetFx.many(world, SheetFx.pick(&"vapor_chama", 0.7 * area), fires, {time = TIME})
	SheetFx.play(world, &"vapor_labareda", ElementFx.on_floor(from))
	SpellZone.line(world, points, width, TIME, 0.4, 4.0, E).marks = [FOGO, GELO]
