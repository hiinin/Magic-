class_name SteamSpells
extends RefCounted
## Vapor (fogo + gelo): Sopro Escaldante (ataque), Nova Escaldante (a Nova
## transformada), Estacas Ferventes (as Estacas transformadas), Gêiseres
## Escaldantes (R) e o rastro do dash. Os golpes alternam as marcas de fogo e
## frio para o Choque Térmico estourar. `area` multiplica dano e desenho.

const E := Elements.VAPOR
const FOGO := Elements.FOGO
const GELO := Elements.GELO
const STEAM := ElementFx.STEAM
const Sfx := preload("res://systems/audio/sfx.gd")
## Meia abertura do sopro, em radianos (a mesma do desenho).
const SPREAD := 0.34


## Ataque: um jato contínuo em cone, curto e largo, que pega todo mundo.
static func attack(world: Node3D, player: Player, dir: Vector3, shot: int, area: float,
		power := 1.0) -> void:
	var length := 5.4 * area * player.reach_mult
	var origin := ElementFx.on_floor(player.global_position)
	var muzzle := origin + Vector3.UP * player.attack_height + dir * 0.6
	var reach := Combat.reach_to_wall(world, origin + Vector3.UP * player.attack_height, dir, length, player)
	var drawn := length - 0.6
	var sheet := SheetFx.pick(&"vapor_sopro", drawn)
	SheetFx.play(world, sheet, muzzle, STEAM.merged({direction = dir, reach = true, stand = 0.0, bias = 0.3,
			stretch = drawn / SheetFx.size_of(sheet)}))
	MagicFx.muzzle(world, muzzle, E)
	for t: Node3D in Combat.targets(world):
		var to := t.global_position - origin
		to.y = 0.0
		var along := to.dot(dir)
		if along <= 0.0 or along > reach + 0.3 or (to - dir * along).length() > along * tan(SPREAD) + 0.35:
			continue
		# três toques de um lado, três do outro: fogo e gelo se encontram
		Combat.hit(t, 7.0 * power, FOGO if shot % 6 < 3 else GELO, dir, true, shot % 2 == 0)
		if shot % 2 == 1:
			StormSpells.spark(world, t.global_position + Vector3.UP * 0.8, E)


## Névoa na altura do joelho (não esconde ninguém): fere e esfria, ou queima,
## quem está dentro.
static func fog(world: Node, pos: Vector3, radius: float, time: float, damage: float, marks: Array[StringName]) -> void:
	var up := Vector3.UP * 0.35
	var puffs := SheetFx.scatter(pos + up, radius * 0.75, maxi(2, roundi(1.5 * radius * radius)))
	SheetFx.many(world, &"vapor_nevoa", puffs, STEAM.merged({time = time, center = pos + up, spin = 0.25, stand = -1.0}))
	SpellZone.spawn(world, pos, radius, time, 0.5, damage, E).marks = marks


## Nova + gelo: o vapor estoura em volta e a névoa que fica esfria quem escapou.
static func scald(world: Node, center: Vector3, area: float) -> void:
	const TIME := 0.25
	var radius := 3.7 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.explosion(world, pos, radius, E)
	SheetFx.many(world, &"vapor_coluna_p", SheetFx.ring(pos, radius * 0.72, 2.6, 0.5), STEAM.merged({delay = 0.12}))
	PixelCamera.shake(3.0, 0.25)
	Sfx.at(&"magia/vapor_fogo", pos)
	Combat.wave(world, pos, radius, TIME, func(t: Node3D) -> void:
		Combat.hit(t, 26.0, FOGO, Combat.away(pos, t)))
	ElementFx.after(world, 0.4, func() -> void:
		fog(world, pos, radius * 0.92, 3.0, 5.0, [GELO, GELO, FOGO]))


## Estacas + fogo: o gelo brota em linha e, meio segundo depois, ferve.
static func boiling_spikes(world: Node, center: Vector3, dir: Vector3, area: float) -> void:
	const COUNT := 6
	const BOIL := 0.5
	var radius := 0.85 * area
	var blast := 1.2 * area
	var done := {}
	Sfx.at(&"magia/vapor_gelo", center + dir * 3.0)  # o gelo e, meio segundo depois, a fervura
	for i in COUNT:
		var pos := ElementFx.on_floor(center) + dir * (1.0 + i * 1.0 * area)
		var wait := i * 0.05
		SheetFx.play(world, &"vapor_cristal", pos, {delay = wait, time = BOIL - 0.16})
		if area > 1.35:
			var side := Vector3(-dir.z, 0.0, dir.x) * 0.7 * area
			SheetFx.many(world, &"vapor_cristal", PackedVector3Array([pos + side, pos - side]), {delay = wait, time = BOIL - 0.16})
		ElementFx.after(world, wait, func() -> void:
			ElementFx.scar(world, pos, radius, GELO, 1.0)
			PixelCamera.shake(1.5, 0.08)
			for t: Node3D in Combat.in_radius(world, pos, radius):
				if not done.has(t):
					done[t] = true
					Combat.hit(t, 18.0, GELO, dir))
		ElementFx.after(world, wait + BOIL, func() -> void: erupt(world, pos, blast, 2.6 * area, 22.0, FOGO))


## Coluna de vapor de `height` unidades que rebenta do chão.
static func erupt(world: Node, pos: Vector3, radius: float, height: float, damage: float, mark: StringName) -> void:
	var sheet := SheetFx.pick(&"vapor_coluna", height)
	SheetFx.play(world, sheet, pos, STEAM.merged({opacity = 0.75}, true))
	if radius > 1.7:
		SheetFx.many(world, &"vapor_coluna_p", SheetFx.ring(pos, radius * 0.7, 1.6), STEAM.merged({delay = 0.06}))
	ElementFx.shockwave(world, pos, radius, E, 0.35)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 5.0, 3.5 + radius, 0.4)
	PixelCamera.shake(2.5, 0.15)
	Combat.area(world, pos, radius, damage, mark)


## Sete gêiseres estouram em volta da mira e deixam nuvens de vapor.
static func geysers(world: Node, center: Vector3, area: float) -> void:
	var pos := ElementFx.on_floor(center)
	var radius := 1.4 * area
	Sfx.at(&"magia/vapor", pos)
	var spots := PackedVector3Array([pos])
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		spots.append(pos + Vector3(cos(a), 0, sin(a)) * 2.4 * area)
	for i in spots.size():
		var p := spots[i]
		var mark: StringName = GELO if i % 2 == 0 else FOGO
		ElementFx.after(world, i * 0.13, func() -> void:
			ElementFx.telegraph(world, p, radius, E, 0.3, func() -> void:
				Sfx.at(&"magia/geiser", p)
				erupt(world, p, radius, 4.0 * area, 32.0, mark)
				fog(world, p, radius, 2.5, 4.0, [mark])))


## O dash deixa uma trilha de névoa quente e fria.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float) -> void:
	const TIME := 2.2
	var width := 0.6 * area
	var points: Array = []
	var puffs := PackedVector3Array()
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		for k in maxi(1, roundi(area * 1.2)):
			puffs.append(p + Vector3(0.0, 0.35, randf_range(-0.6, 0.6) * width))
	SheetFx.many(world, &"vapor_nevoa", puffs, STEAM.merged({time = TIME, stand = -1.0}))
	SheetFx.play(world, &"vapor_explosao_p", ElementFx.on_floor(from), STEAM)
	SpellZone.line(world, points, width, TIME, 0.4, 4.0, E).marks = [GELO, FOGO]
