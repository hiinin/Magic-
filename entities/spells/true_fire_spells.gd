extends RefCounted
## Fogo Verdadeiro (fogo + gelo): Chama Verdadeira (ataque), Nova Verdadeira (a
## Nova transformada), Estacas em Chamas (as Estacas transformadas), Pira
## Verdadeira (R) e o rastro do dash. Uma chama ROXA que não esfria em fumaça,
## esfria em gelo lilás: tudo o que ela pega queima e congela ao mesmo tempo
## (StatusEffects.ignite_true). `area` multiplica dano e desenho; `damage` é o da
## tabela (constellations.gd), já com as estrelas.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

const E := Elements.VAPOR
const FOGO := Elements.FOGO
const GELO := Elements.GELO
const Sfx := preload("res://systems/audio/sfx.gd")
const Constellations := preload("res://systems/elements/constellations.gd")
## Meia abertura da chama, em radianos (a mesma do desenho).
const SPREAD := 0.34


## Ataque: um jato contínuo em cone, curto e largo, que pega todo mundo. Um
## toque queima, o outro esfria. Sopro Longo: vai mais longe e abre mais.
static func attack(world: Node3D, player: Player, dir: Vector3, shot: int, area: float, damage: float) -> void:
	const LONG := 1.5
	const WIDE := 1.7
	const DEEP := 1.4       # Chama Funda: em quem está em Queima Gelada
	var long := Combat.on(&"vapor/longo")
	var spread := SPREAD * (WIDE if long else 1.0)
	var length := Constellations.size(E, &"ataque") * area * player.reach_mult * (LONG if long else 1.0)
	var origin := ElementFx.on_floor(player.global_position)
	var muzzle := origin + Vector3.UP * player.attack_height + dir * 0.6
	var reach := Combat.reach_to_wall(world, origin + Vector3.UP * player.attack_height, dir, length, player)
	var drawn := length - 0.6
	var sheet := SheetFx.pick(&"vapor_sopro", drawn)
	for turn: float in ([0.2, -0.2] if long else [0.0]):  # mais aberto: dois jatos lado a lado
		SheetFx.play(world, sheet, muzzle, {direction = dir.rotated(Vector3.UP, turn), reach = true, stand = 0.0, bias = 0.3,
				stretch = drawn / SheetFx.size_of(sheet)})
	MagicFx.muzzle(world, muzzle, E)
	if shot % 3 == 0:  # o chão embaixo do jato fica aceso
		ElementFx.scar(world, origin + dir * reach * 0.72, 0.9 * area, E, 1.1)
	for t: Node3D in Combat.targets(world):
		var to := t.global_position - origin
		to.y = 0.0
		var along := to.dot(dir)
		if along <= 0.0 or along > reach + 0.3 or (to - dir * along).length() > along * tan(spread) + 0.35:
			continue
		var deep := Combat.on(&"vapor/funda") and Combat.status(t).true_fire > 0.0
		Combat.hit(t, damage * (DEEP if deep else 1.0), FOGO if shot % 2 == 0 else GELO, dir, true, shot % 2 == 0)
		if shot % 2 == 1:
			StormSpells.spark(world, t.global_position + Vector3.UP * 0.8, E)


## Chão aceso: queima e esfria quem pisa.
static func embers(world: Node, pos: Vector3, radius: float, time: float, damage: float) -> void:
	ElementFx.scar(world, pos, radius, E, time)
	SheetFx.many(world, SheetFx.pick(&"vapor_chama", 0.4 + radius * 0.2),
			SheetFx.scatter(pos, radius * 0.85, maxi(3, roundi(1.1 * radius * radius))), {time = time})
	SpellZone.spawn(world, pos, radius, time, 0.5, damage, E).marks = [FOGO, GELO]


## Nova + gelo: o anel de chamas congela e queima quem estiver em volta. Nova Gêmea: outro,
## maior, logo depois. Sopro Verdadeiro: abre de uma vez e prende por mais tempo.
static func nova(world: Node, center: Vector3, area: float, damage: float) -> void:
	const SECOND := 0.6
	const SUDDEN := 1.5     # dano e segundos a mais do Sopro Verdadeiro
	const HOLD := 0.8
	const GROUND := 0.08
	var radius := Constellations.size(E, &"q") * area
	var pos := ElementFx.on_floor(center)
	var sudden := Combat.on(&"vapor/sopro")
	var time := 0.06 if sudden else 0.28
	_nova_ring(world, pos, radius, area, damage * (SUDDEN if sudden else 1.0), time, HOLD if sudden else 0.0, true)
	if Combat.on(&"vapor/gemea"):
		ElementFx.after(world, 0.5, _nova_ring.bind(world, pos, radius * 1.4, area, damage * SECOND, 0.28, 0.0, false))
	ElementFx.after(world, time, func() -> void: embers(world, pos, radius * 0.92, 3.0, damage * GROUND))


static func _nova_ring(world: Node, pos: Vector3, radius: float, area: float, damage: float, time: float, hold: float,
		first: bool) -> void:
	const HUNGRY := 2.0     # Anel Faminto: em quem já queimava ou estava com frio
	ElementFx.crowns(world, &"vapor_labareda", pos, radius, time, {}, 1.25)
	ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
	ElementFx.light(world, pos + Vector3.UP, Elements.color(E), 7.0, 4.0 + radius * 1.2, 0.5)
	PixelCamera.shake(3.0, 0.25)
	Sfx.at(&"magia/vapor_fogo", pos)
	# na borda, estacas em chamas apontadas para fora
	var border := SheetFx.ring(pos, radius * 0.88, 2.1 * area, 0.3)
	SheetFx.stakes(world, SheetFx.pick(&"vapor_estaca", 1.2 * area), border, SheetFx.outward(pos, border), {delay = time * 0.8, time = 1.5})
	Combat.wave(world, pos, radius, time, func(t: Node3D) -> void:
		var st := Combat.status(t)
		if first and Combat.on(&"vapor/geada") and st.true_fire > 0.0:
			Combat.mage.refund(&"q", 1.0)
		var marked := st.burn_stacks > 0 or st.chill > 0 or st.frozen > 0.0
		Combat.hit(t, damage * (HUNGRY if marked and Combat.on(&"vapor/faminto") else 1.0), FOGO, Combat.away(pos, t))
		st.ignite_true(StatusEffects.TRUE_TIME + hold))


## Estacas + fogo: brotam em linha já em chamas, inclinadas para a mira, queimam quem
## está perto e, no fim, estouram todas. Bosque em Chamas: três fileiras.
static func spikes(world: Node, center: Vector3, dir: Vector3, area: float, damage: float) -> void:
	const BURN := 1.7
	var done := {}
	var burst := {}
	Sfx.at(&"magia/vapor_gelo", center + dir * 3.0)  # brotam, ardem e estouram
	for angle: float in ([0.0, 0.45, -0.45] if Combat.on(&"vapor/bosque") else [0.0]):
		_spike_row(world, center, dir.rotated(Vector3.UP, angle), area, damage, BURN, done, burst)
	ElementFx.light(world, center + dir * 3.0 + Vector3.UP, Elements.color(E), 4.0, 7.0 * area, BURN)


## Uma fileira. `done` e `burst`: quem já levou a estaca e o estouro, para duas não
## ferirem o mesmo.
static func _spike_row(world: Node, center: Vector3, dir: Vector3, area: float, damage: float, burn: float,
		done: Dictionary, burst: Dictionary) -> void:
	const COUNT := 6
	const BURST := 0.8
	const EARLY := 0.5      # Brotar Súbito: o estouro da chegada
	const ENOUGH := 3       # Lenha Fria
	const GROUND := 0.12
	var radius := 0.85 * area
	var blast := 1.2 * area
	var length := Constellations.size(E, &"e") * area
	var side := Vector3(-dir.z, 0.0, dir.x) * 0.7 * area
	var sudden := Combat.on(&"vapor/subito")
	var points: Array = []
	for i in COUNT:
		var pos := ElementFx.on_floor(center) + dir * length * (i + 1.0) / COUNT
		var wait := 0.0 if sudden else i * 0.05
		points.append(pos)
		var sheet := SheetFx.pick(&"vapor_estaca", (1.4 + i * 0.12) * area)
		var out := 0.2 if i % 2 == 0 else -0.2
		SheetFx.stakes(world, sheet, [pos], [dir.rotated(Vector3.UP, out)], {delay = wait, time = burn - 0.2})
		if area > 1.35:
			SheetFx.stakes(world, sheet, [pos + side, pos - side], [dir.rotated(Vector3.UP, -0.3), dir.rotated(Vector3.UP, 0.3)],
					{delay = wait, time = burn - 0.2})
		ElementFx.after(world, wait, func() -> void:
			ElementFx.scar(world, pos, radius, E, burn + 0.4)
			PixelCamera.shake(1.5, 0.08)
			if sudden:
				ElementFx.shockwave(world, pos, blast, E, 0.25)
				SheetFx.play(world, &"vapor_labareda", pos, {bias = 0.4})
			for t: Node3D in Combat.in_radius(world, pos, blast if sudden else radius):
				if not done.has(t):
					done[t] = true
					if done.size() == ENOUGH and Combat.on(&"vapor/lenha"):
						Combat.mage.refund(&"e", INF)
					Combat.hit(t, damage * (1.0 + EARLY if sudden else 1.0), GELO, dir)
					Combat.status(t).ignite_true(burn))
		ElementFx.after(world, wait + burn, func() -> void:
			ElementFx.shockwave(world, pos, blast, E, 0.3)
			SheetFx.play(world, &"vapor_explosao_p", pos, {bias = 0.4})
			PixelCamera.shake(2.0, 0.12)
			for t: Node3D in Combat.in_radius(world, pos, blast):
				if not burst.has(t):
					burst[t] = true
					Combat.hit(t, damage * BURST * (2.0 if Combat.on(&"vapor/roxo") else 1.0), FOGO, Combat.away(pos, t)))
	SpellZone.line(world, points, radius, burn, 0.4, damage * GROUND, E).marks = [FOGO, GELO]


## Pira: uma coluna de fogo no meio e uma roda de colunas menores. Prende todos no gelo,
## queima e estilhaça de uma vez. Três Piras: uma menor de cada lado (`dir` = a mira).
static func pyre(world: Node, center: Vector3, dir: Vector3, area: float, damage: float) -> void:
	const SIDE := 1.0       # Três Piras: dano e tamanho das duas do lado
	const SIDE_AREA := 0.8
	var radius := Constellations.size(E, &"r") * area
	_pyre(world, center, radius, damage, 1.0)
	if Combat.on(&"vapor/tres"):
		var side := Vector3(-dir.z, 0.0, dir.x) * 3.4 * area
		for i in 2:
			ElementFx.after(world, 0.2 + i * 0.15, _pyre.bind(world, center + side * (1 - 2 * i), radius * SIDE_AREA, damage * SIDE, 0.5))


## Uma Pira. A Perpétua queima por mais tempo e deixa o chão aceso. Coração da Pira: o meio
## fere mais. `drawn` = tamanho da coluna do meio.
static func _pyre(world: Node, center: Vector3, radius: float, damage: float, drawn: float) -> void:
	const WARN := 0.55
	const TICK := 0.16      # dano de cada pulso e da explosão do fim, em partes da subida
	const END := 1.4
	const HEART := 0.4      # Coração da Pira: até onde é o meio, e o dano nele
	const HOTTER := 1.6
	const LASTING := 0.75   # Pira Perpétua: cada pulso é mais fraco, mas há quase o dobro
	var lasting := Combat.on(&"vapor/perpetua")
	var burning := 4.0 if lasting else 2.2
	var pos := ElementFx.on_floor(center)
	var strong := func(t: Node3D) -> float:
		return HOTTER if Combat.on(&"vapor/coracao") and Combat.flat_distance(pos, t.global_position) <= radius * HEART else 1.0
	Sfx.at(&"magia/vapor", pos)
	ElementFx.telegraph(world, pos, radius, E, WARN, func() -> void:
		Sfx.at(&"magia/pira", pos)
		ScreenFx.flash(Color(0.8, 0.62, 1.0), 0.4, 0.3)
		PixelCamera.shake(5.0, 0.4)
		ElementFx.shockwave(world, pos, radius, E, 0.4, 0.2)
		ElementFx.scar(world, pos, radius, E, burning + 0.6)
		SheetFx.play(world, SheetFx.pick(&"vapor_pira", SheetFx.size_of(&"vapor_pira_g") * drawn), pos, {time = burning - 0.3, bias = 0.3})
		var around := maxi(3, roundi(radius * 1.58))
		SheetFx.many(world, &"vapor_pira_p", SheetFx.ring(pos, radius * 0.72, TAU * radius * 0.72 / around, 0.5),
				{time = burning - 0.4, together = true}, PackedFloat32Array(range(around).map(func(i: int) -> float: return i * 0.035)))
		SheetFx.many(world, &"vapor_chama_p", SheetFx.ring(pos, radius * 0.95, 0.8), {time = burning})
		ElementFx.light(world, pos + Vector3.UP * 2.0, Elements.color(E), 7.0, 4.0 + radius, burning)
		ElementFx.light(world, pos + Vector3.UP * 0.6, Elements.color(E, "dark"), 5.0, 2.0 + radius, burning)
		if Combat.on(&"vapor/faminta"):
			Combat.mage.refund(&"r", Combat.in_radius(world, pos, radius).size())
		Combat.wave(world, pos, radius, 0.2, func(t: Node3D) -> void:
			Combat.hit(t, damage * strong.call(t), FOGO, Combat.away(pos, t))
			Combat.status(t).ignite_true(burning))
		var zone := SpellZone.spawn(world, pos, radius, burning, 0.35, damage * TICK * (LASTING if lasting else 1.0), E)
		zone.marks = [FOGO, GELO]
		zone.weigh = func(t: Node3D, _before: int) -> float: return strong.call(t)
		ElementFx.after(world, burning - 0.12, Sfx.hush.bind(0.12))
		ElementFx.after(world, burning, func() -> void:
			Sfx.at(&"magia/pira_quebra", pos)
			ElementFx.explosion(world, pos, radius, E)
			ScreenFx.flash(Color(0.93, 0.78, 1.0), 0.45, 0.3)
			PixelCamera.shake(6.0, 0.45)
			for t: Node3D in Combat.in_radius(world, pos, radius):
				Combat.hit(t, damage * END * strong.call(t), GELO, Combat.away(pos, t))
			if lasting:
				embers(world, pos, radius * 0.9, 3.0, damage * 0.06)))


## Estátua Ardente: em cada ponta do dash fica um mago de gelo em chamas, que logo explode.
static func statue(world: Node, at: Vector3, area: float, damage: float) -> void:
	const WAIT := 0.6
	const BLAST := 2.2
	var radius := 1.6 * area
	var pos := ElementFx.on_floor(at)
	SheetFx.play(world, &"vapor_prisao", pos, {time = WAIT, bias = 0.4})
	SheetFx.many(world, &"vapor_chama_m", SheetFx.ring(pos, 0.45, 0.9), {time = WAIT})
	ElementFx.telegraph(world, pos, radius, E, WAIT, func() -> void:
		ElementFx.explosion(world, pos, radius, E)
		ElementFx.shards(world, pos + Vector3.UP * 0.5, Elements.color(E), 18, 6.0)
		Sfx.at(&"efeito/gelo_explosivo", pos)
		PixelCamera.shake(2.5, 0.18)
		Combat.area(world, pos, radius, damage * BLAST, FOGO))


## O dash deixa chamas roxas no caminho. Pegadas Eternas: pelo dobro do tempo.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float, damage: float) -> void:
	const TIME := 2.2
	const ETERNAL := 2.0
	var lasting := Combat.on(&"vapor/pegadas")
	var time := TIME * area * (ETERNAL if lasting else 1.0)
	var width := Constellations.size(E, &"dash") * 0.5 * area
	var points: Array = []
	var fires := PackedVector3Array()
	for i in 6:
		var p := ElementFx.on_floor(from.lerp(to, i / 5.0))
		points.append(p)
		ElementFx.scar(world, p, width + 0.05, E, time)
		for k in maxi(2, roundi(1.6 * area)):
			fires.append(p + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-width, width) * 0.75))
	SheetFx.many(world, SheetFx.pick(&"vapor_chama", 0.7 * area), fires, {time = time})
	SheetFx.play(world, &"vapor_labareda", ElementFx.on_floor(to))
	SpellZone.line(world, points, width, time, 0.4, damage, E).marks = [FOGO, GELO]
