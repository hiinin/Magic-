class_name StormSpells
extends RefCounted
## Raio: Faísca Saltadora (ataque), Descarga (Q), Esfera Voltaica (E),
## Tempestade do Juízo (R) e o fio elétrico do dash. `area` multiplica o
## tamanho de tudo, dano e desenho (1 = normal); `damage` é o da tabela
## (constellations.gd), já com as estrelas.

const E := Elements.RAIO
const Sfx := preload("res://systems/audio/sfx.gd")
const Constellations := preload("res://systems/elements/constellations.gd")


## Ataque instantâneo: pega o alvo mais próximo na linha da mira e pula.
## `sky` = o Dedo do Céu: um raio também cai do teto em cima dele.
static func attack(world: Node3D, from: Vector3, origin: Vector3, dir: Vector3, reach: float,
		damage: float, jumps: int, area: float, sky := false) -> void:
	const FINGER := 0.9     # Dedo do Céu: dano do raio que cai
	const FALLOFF := 0.85   # quanto sobra do dano a cada pulo
	var best: Node3D = null
	var best_along := reach + 0.4
	for t: Node3D in Combat.targets(world):
		var to := t.global_position - origin
		to.y = 0.0
		var along := to.dot(dir)
		if along > 0.0 and along < best_along and (to - dir * along).length() < 0.75 * area:
			best = t
			best_along = along
	if best == null:
		var end := origin + dir * reach
		var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.8, end + Vector3.UP * 0.8, 1)
		var wall := world.get_world_3d().direct_space_state.intersect_ray(query)
		end = wall.position if not wall.is_empty() else end + Vector3.UP * 0.6
		LightningArc.spawn(world, from, end, E, 0.075, 0.16)
		spark(world, end, E)
		return
	if sky:
		var spot := ElementFx.on_floor(best.global_position)
		Sfx.at(&"magia/raio_queda", spot)
		strike(world, spot, 1.1 * area, damage * FINGER)
		PixelCamera.shake(1.5, 0.12)
	var hit := [best]
	var last := from
	var target := best
	var amount := damage
	for i in jumps + 1:
		var point := target.global_position + Vector3.UP * 0.8
		LightningArc.spawn(world, last, point, E, 0.085 if i == 0 else 0.06, 0.18)
		spark(world, point, E)
		if i == 0 and Combat.on(&"raio/pulso") and Combat.status(target).shock > 0.0:
			Combat.mage.pulse()
		Combat.hit(target, amount, E, target.global_position - origin)
		amount *= FALLOFF
		last = point
		var next: Node3D = null
		for t: Node3D in Combat.in_radius(world, target.global_position, Constellations.size(E, &"ataque") * area):
			if not t in hit:
				next = t
				break
		if next == null:
			break
		hit.append(next)
		target = next


## Estalo onde um raio encosta.
static func spark(world: Node, point: Vector3, element: StringName) -> void:
	SheetFx.play(world, StringName(String(element) + "_estalo"), point, {stand = 0.0, bias = 0.5})
	Sfx.at(StringName("acerto/" + element), point)
	ElementFx.light(world, point, Elements.color(element), 3.0, 3.5, 0.18)


## Raios que saltam de `pos` para até `count` alvos em volta, fora os de `skip`.
static func scatter_arcs(world: Node, pos: Vector3, reach: float, count: int, skip: Array, element: StringName,
		on_hit: Callable) -> void:
	for t: Node3D in Combat.in_radius(world, pos, reach).filter(
			func(n: Node3D) -> bool: return not n in skip).slice(0, count):
		var point := t.global_position + Vector3.UP * 0.8
		LightningArc.spawn(world, pos + Vector3.UP * 0.5, point, element, 0.07, 0.25)
		spark(world, point, element)
		on_hit.call(t)


## Um arco que vai de vizinho em vizinho, sem repetir, até `count` alvos (Rede de Arcos).
static func chain_arcs(world: Node, first: Node3D, reach: float, count: int, element: StringName, on_hit: Callable) -> void:
	var seen := [first]
	var from := first
	for i in count:
		var near := Combat.in_radius(world, from.global_position, reach).filter(func(t: Node3D) -> bool: return not t in seen)
		if near.is_empty():
			return
		var to: Node3D = near[0]
		var point := to.global_position + Vector3.UP * 0.8
		LightningArc.spawn(world, from.global_position + Vector3.UP * 0.8, point, element, 0.07, 0.25)
		spark(world, point, element)
		on_hit.call(to)
		seen.append(to)
		from = to


## Um raio grosso cai do teto na mira e se espalha. Trovoada: mais dois caem nos alvos
## mais perto. Campo Elétrico: o chão continua ligado. Para-raios: dobra num alvo sozinho.
static func discharge(world: Node, center: Vector3, area: float, damage: float) -> void:
	const ARC := 0.4
	const FIELD := 0.09
	var radius := Constellations.size(E, &"q") * area
	var spread := 5.0 * area
	var pos := ElementFx.on_floor(center)
	ElementFx.telegraph(world, pos, radius, E, 0.16, func() -> void:
		Sfx.at(&"magia/raio_q", pos)
		var caught := Combat.in_radius(world, pos, radius)
		if Combat.on(&"raio/bateria"):
			Combat.mage.refund(&"q", 0.5 * caught.filter(func(t: Node3D) -> bool: return Combat.status(t).shock > 0.0).size())
		var alone := Combat.on(&"raio/para") and Combat.in_radius(world, pos, spread).size() == 1
		strike(world, pos, radius, damage * (2.0 if alone else 1.0))
		ScreenFx.flash(Color(1.0, 0.97, 0.7), 0.35, 0.2)
		PixelCamera.shake(3.0, 0.2)
		scatter_arcs(world, pos, spread, 4, caught, E,
				func(t: Node3D) -> void: Combat.hit(t, damage * ARC, E, Combat.away(pos, t)))
		if Combat.on(&"raio/campo"):
			field(world, pos, radius * 1.25, 3.0, damage * FIELD)
		if Combat.on(&"raio/trovoada"):
			for i in 2:
				ElementFx.after(world, 0.28 * (i + 1), _follow_bolt.bind(world, pos, i, area, damage)))


## Trovoada: um raio menor no alvo da vez; sem alvo, ao lado do primeiro.
static func _follow_bolt(world: Node, center: Vector3, i: int, area: float, damage: float) -> void:
	var near := Combat.in_radius(world, center, 6.0 * area)
	var spot := center + Vector3.RIGHT.rotated(Vector3.UP, i * PI + 0.6) * 2.2 * area
	if not near.is_empty():
		spot = ElementFx.on_floor(near[(i + 1) % near.size()].global_position)
	Sfx.at(&"magia/raio_queda", spot)
	strike(world, spot, 1.4 * area, damage * 0.3)
	PixelCamera.shake(2.5, 0.15)


## Chão eletrificado, com arcos correndo dentro.
static func field(world: Node, pos: Vector3, radius: float, time: float, damage: float) -> void:
	ElementFx.scar(world, pos, radius, E, time)
	ArcField.circle(world, pos, radius, E, time)
	ArcField.fence(world, SheetFx.ring(pos, radius * 0.95, 1.4), E, time, 0.25)
	SpellZone.spawn(world, pos, radius, time, 0.4, damage, E)


## Raio do teto até `pos`, com dano em volta.
static func strike(world: Node, pos: Vector3, radius: float, damage: float) -> Array:
	SheetFx.play(world, &"raio_queda", pos, {bias = 0.3})
	ElementFx.explosion(world, pos, radius, E)
	return Combat.area(world, pos, radius, damage, E)


## Esfera lenta que dispara raios em quem está perto. Com as Esferas Gêmeas,
## saem duas, abrindo para os lados. Com `guard` (Esfera Guardiã) ela gira em volta dele.
static func orb(world: Node, center: Vector3, dir: Vector3, area: float, damage: float, guard: Node3D = null) -> void:
	const TWIN := 0.75     # dano de cada uma das Gêmeas
	const GUARDS := &"guardia"
	const MOST_GUARDS := 3
	const GUARD := 0.7     # e o da Guardiã, que dura quase o dobro
	var twins := Combat.on(&"raio/gemeas")
	for angle: float in ([0.4, -0.4] if twins else [0.0]):
		var o := SparkOrb.new()
		o.damage = damage * (TWIN if twins else 1.0) * (GUARD if guard else 1.0)
		o.guard = guard
		o.time = 6.0 if guard else SparkOrb.TIME
		o.direction = dir.rotated(Vector3.UP, angle)
		o.area = area
		world.add_child(o)
		o.global_position = center + Vector3.UP * 0.9 + o.direction * 0.9
		if guard:
			o.add_to_group(GUARDS)
	# com recarga curta elas se acumulariam sem fim: as mais velhas estouram antes
	var orbs := world.get_tree().get_nodes_in_group(GUARDS)
	for i in orbs.size() - MOST_GUARDS:
		(orbs[i] as SparkOrb).time = 0.0


class SparkOrb extends Node3D:
	const TIME := 3.2
	const SPEED := 2.8
	const ORBIT := 2.0       # distância e giro quando guarda o mago
	const TURN := 2.4
	const END := 3.0         # dano da explosão no fim, em raios da esfera
	const SURGE := 1.5       # Sobretensão: em quem está em choque
	const BATTERY := 0.1     # Pilha Eterna: segundos que cada raio devolve

	var direction := Vector3.FORWARD
	var area := 1.0
	var damage := 11.0
	var reach := 3.0
	var time := TIME
	var guard: Node3D
	var _most := 3           # alvos por vez
	var _t := 0.0
	var _zap := 0.0
	var _arc := 0.0

	func _ready() -> void:
		reach = Constellations.size(E, &"e") * area
		_most += Constellations.more_targets(E, &"e", Combat.mage.level(&"e", Constellations.Path.AREA))
		SheetFx.attach(self, SheetFx.pick(&"raio_orbe", 0.5 * area), Vector3.ZERO, {stand = 0.0, bias = 0.4})
		var light := OmniLight3D.new()
		light.light_color = Elements.color(E)
		light.light_energy = 3.5
		light.omni_range = 5.0 * area
		add_child(light)
		Sfx.loop(&"magia/raio_e", self, time + 0.2)

	func _process(delta: float) -> void:
		_t += delta
		if is_instance_valid(guard):
			var out := direction.rotated(Vector3.UP, _t * TURN) * ORBIT * minf(1.0, 0.45 + _t * 2.0)
			global_position = ElementFx.on_floor(guard.global_position) + Vector3.UP * 0.9 + out
		else:
			global_position += direction * SPEED * delta
		_arc -= delta
		if _arc <= 0.0:
			# fios até o chão, na borda do alcance: mostram até onde ela pega
			_arc = 0.11
			var a := randf() * TAU
			var end := global_position + Vector3(cos(a), 0.0, sin(a)) * reach * randf_range(0.45, 0.95)
			LightningArc.spawn(get_parent(), global_position, ElementFx.on_floor(end) + Vector3.UP * 0.05, E, 0.035, 0.1)
		_zap -= delta
		if _zap <= 0.0:
			_zap = 0.25
			for t: Node3D in Combat.in_radius(self, global_position, reach).slice(0, _most):
				var point := t.global_position + Vector3.UP * 0.8
				LightningArc.spawn(get_parent(), global_position, point, E, 0.06, 0.15)
				StormSpells.spark(get_parent(), point, E)
				var surge := Combat.on(&"raio/sobretensao") and Combat.status(t).shock > 0.0
				Combat.hit(t, damage * (SURGE if surge else 1.0), E, Vector3.ZERO, true, true)
				if Combat.on(&"raio/pilha"):
					Combat.mage.refund(&"e", BATTERY)
		if _t >= time:
			var pos := ElementFx.on_floor(global_position)
			Sfx.at(&"magia/raio_e_fim", pos)
			ElementFx.explosion(get_parent(), pos, 1.4 * area, E, false)
			Combat.area(self, pos, 1.4 * area, damage * END, E)
			queue_free()


## Chuva de raios em volta do mago por alguns segundos: quanto maior ela for, mais raios caem
## no mesmo tempo. Com o Olho da Tempestade ela acompanha `follow` e dura mais. Com o Juízo
## Final, acaba num raio gigante. Dilúvio de Raios: caem dois de cada vez.
static func judgment(world: Node, center: Vector3, area: float, damage: float, follow: Node3D = null) -> void:
	const STEP := 0.095
	const LAST := 3.5       # Juízo Final, em raios
	const FLOOD := 0.65     # o segundo raio do Dilúvio
	const CHARGE := 0.2     # Céu Carregado: segundos que cada raio devolve
	var dense := 1.0 + 0.5 * (area - 1.0)
	var bolts := roundi((40 if follow else 30) * dense)
	var step := STEP / dense
	var time := 0.35 + bolts * step
	var radius := Constellations.size(E, &"r") * area
	var pos := ElementFx.on_floor(center)
	ScreenFx.darken(0.55, time - 0.5, 0.3)
	Sfx.at(&"magia/raio_r", pos)
	var rune := ElementFx.ground(world, pos, radius, ElementFx.Ground.RUNE, Elements.color(E),
			Elements.color(E, "dark"), time, 0.04)
	(rune.material_override as ShaderMaterial).set_shader_parameter("progress", 0.2)
	if follow:
		rune.create_tween().set_loops().tween_callback(func() -> void:
			if is_instance_valid(follow):
				rune.global_position = Vector3(follow.global_position.x, rune.global_position.y, follow.global_position.z)).set_delay(0.016)
	if Combat.on(&"raio/juizo"):
		ElementFx.after(world, time - 0.35, _last_bolt.bind(world, pos, 4.0 * area, damage * LAST))
	for i in bolts:
		ElementFx.after(world, 0.25 + i * step, func() -> void:
			var middle := ElementFx.on_floor(follow.global_position) if is_instance_valid(follow) else pos
			var near := Combat.in_radius(world, middle, radius)
			for k in (2 if Combat.on(&"raio/diluvio") else 1):
				var p: Vector3
				if not near.is_empty() and i % 3 != 2:
					p = near[(i * 7 + k * 3) % near.size()].global_position
				else:
					var a := randf() * TAU
					p = middle + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * radius
				Sfx.at(&"magia/raio_queda", p, -4.0 * k)
				var caught := strike(world, ElementFx.on_floor(p), 1.0 * area, damage * (1.0 if k == 0 else FLOOD))
				if not caught.is_empty() and Combat.on(&"raio/carregado"):
					Combat.mage.refund(&"r", CHARGE)
			if i % 5 == 0:
				ScreenFx.flash(Color(0.9, 0.9, 1.0), 0.3, 0.12)
			PixelCamera.shake(2.5, 0.12))


## Juízo Final: um silêncio, e o céu inteiro cai no meio.
static func _last_bolt(world: Node, pos: Vector3, radius: float, damage: float) -> void:
	Sfx.hush(0.45)
	ElementFx.telegraph(world, pos, radius, E, 0.45, func() -> void:
		Sfx.at(&"magia/raio_juizo", pos)
		ScreenFx.flash(Color(1.0, 0.98, 0.85), 0.7, 0.45)
		PixelCamera.shake(8.0, 0.6)
		SheetFx.many(world, &"raio_queda", SheetFx.ring(pos, 0.5, 0.9), {bias = 0.6})
		SheetFx.many(world, &"raio_queda", SheetFx.ring(pos, radius * 0.7, 2.0), {delay = 0.08, bias = 0.3})
		ElementFx.explosion(world, pos, radius, E)
		ArcField.fence(world, SheetFx.ring(pos, radius * 0.95, 1.6), E, 0.6, 0.6)
		Combat.area(world, pos, radius, damage, E))


## Chegada do Trovão: um raio cai onde o dash termina.
static func dash_strike(world: Node, to: Vector3, area: float, damage: float) -> void:
	var pos := ElementFx.on_floor(to)
	Sfx.at(&"magia/raio_queda", pos)
	strike(world, pos, 1.4 * area, damage * 2.6)
	PixelCamera.shake(3.0, 0.18)


## Fio elétrico que fica um instante no caminho do dash. Fio Vivo: fere mais quem está em choque.
static func dash_trail(world: Node, from: Vector3, to: Vector3, area: float, damage: float) -> void:
	const TIME := 0.9
	var time := TIME * area
	var width := Constellations.size(E, &"dash") * 0.5 * area
	var up := Vector3.UP * 0.35
	LightningArc.spawn(world, from + up, to + up, E, 0.08, time).jitter = 0.4
	LightningArc.spawn(world, from + up * 2.0, to + up * 2.0, E, 0.035, time)
	spark(world, to + up, E)
	var points: Array = []
	for i in 7:
		points.append(ElementFx.on_floor(from.lerp(to, i / 6.0)))
		ElementFx.scar(world, points[i], width + 0.1, E, time)
	var zone := SpellZone.line(world, points, width, time, 0.3, damage, E)
	if Combat.on(&"raio/vivo"):
		zone.weigh = func(t: Node3D, _before: int) -> float: return 1.5 if Combat.status(t).shock > 0.0 else 1.0
