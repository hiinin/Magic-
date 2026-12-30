class_name StatusEffects
extends Node3D
## Marcas num alvo (queimando, com frio, congelado, em choque), os efeitos
## visíveis de cada uma e as reações das fusões.

const Sfx := preload("res://systems/audio/sfx.gd")

const BURN_TIME := 3.0
const BURN_TICK := 0.5
const CHILL_TIME := 3.0
const CHILL_TO_FREEZE := 3
const SHOCK_TIME := 3.0
const REACTION_COOLDOWN := 1.2
## Fogo Verdadeiro: quanto dura, quanto a queimadura aumenta e de quanto em
## quanto tempo o mesmo alvo pode acender de novo.
const TRUE_TIME := 1.6
const TRUE_BURN := 3
const TRUE_COOLDOWN := 2.4
const TRUE_EXTRA := 1.5        # com o Gelo que Não Derrete
const SUPERNOVA_COOLDOWN := 3.0
const SPREAD_REACH := 2.4      # até onde o fogo pula (Contágio)

var burn_stacks := 0
var chill := 0
var frozen := 0.0
var shock := 0.0
## Fogo Verdadeiro: segundos em que o alvo fica congelado E queimando.
var true_fire := 0.0
var reactions := 0        # quantas reações já aconteceram (para os testes)

var _burn_left := 0.0
var _burn_tick := 0.0
var _chill_left := 0.0
var _reaction_cd := 0.0
var _arc_timer := 0.0
var _flames: Array[SheetFx] = []
var _flame_size := 0      # 0 apagado; cresce com os acúmulos
var _flame_true := false  # as chamas de agora são as do Fogo Verdadeiro
var _ice: SheetFx
var _tinted := false
var _ticks := 0           # pulsos de queimadura desde que pegou fogo
var _nova_cd := 0.0
var _was_true := false     # o gelo de agora é o do Fogo Verdadeiro
var _can_spread := true   # quem recebeu o Fogo Verdadeiro de um vizinho não passa adiante


func apply(element: StringName) -> void:
	match element:
		Elements.FOGO:
			if burn_stacks == 0:
				Sfx.at(&"efeito/pega_fogo", _center())
			burn_stacks = mini(Combat.burn_cap, burn_stacks + 1)
			if _burn_left <= 0.0:
				_burn_tick = BURN_TICK
				_ticks = 0
			_burn_left = BURN_TIME
			if burn_stacks >= Combat.burn_cap and _nova_cd <= 0.0 and Combat.on(&"fogo/supernova"):
				_supernova()
		Elements.GELO:
			if frozen <= 0.0:
				chill += 1
				_chill_left = CHILL_TIME
				if chill >= (CHILL_TO_FREEZE - 1 if Combat.on(&"gelo/era") else CHILL_TO_FREEZE):
					freeze(Combat.freeze_time)
		Elements.RAIO:
			if shock <= 0.0:
				Sfx.at(&"efeito/choque", _center())
			shock = SHOCK_TIME


func freeze(time: float) -> void:
	chill = 0
	frozen = maxf(frozen, time)
	if _ice == null:
		# um cristal em volta do corpo; o alvo aparece lá dentro
		var look := String(Combat.look(Elements.GELO))
		_ice = SheetFx.attach(self, StringName(look + "_prisao"), Vector3(0.0, 0.0, 0.12), {bias = 0.55, energy = 0.95, light = 0.4})
		Sfx.at(&"efeito/congela", _center())
		# três estacas fecham em cima dele
		var feet := SheetFx.ring(_target().global_position + Vector3(0.0, 0.0, 0.15), 0.4, 0.85, PI / 6.0)
		SheetFx.stakes(_world(), StringName(look + "_estaca_p"), feet, SheetFx.outward(_target().global_position, feet, 0.0, true),
				{bias = 0.6, speed = 1.5}, PackedFloat32Array(), 48.0)
		StormSpells.spark(_world(), _center(), StringName(look))


## Acende o Fogo Verdadeiro: congela sem apagar o fogo. As duas marcas ficam.
func ignite_true(time := TRUE_TIME, spreads := true) -> void:
	if Combat.on(&"vapor/eterno"):
		time += TRUE_EXTRA
	if true_fire <= 0.0:
		_can_spread = spreads
		_burn_tick = BURN_TICK
		_ticks = 0
	true_fire = maxf(true_fire, time)
	_was_true = true
	burn_stacks = maxi(burn_stacks, 3)
	_burn_left = maxf(BURN_TIME, true_fire)
	freeze(true_fire)


func thaw(burst := true) -> void:
	frozen = 0.0
	true_fire = 0.0
	_was_true = false
	if _ice:
		_ice.queue_free()
		_ice = null
		if burst:
			var id := Combat.look(Elements.GELO)
			SheetFx.play(_world(), &"vapor_geada_p" if id == Elements.VAPOR else &"gelo_explosao_p", _target().global_position, {bias = 0.5})
			ElementFx.shards(_world(), _center(), Elements.color(id), 14, 5.0)
			Sfx.at(&"efeito/descongela", _center())


func clear() -> void:
	burn_stacks = 0
	chill = 0
	shock = 0.0
	_reaction_cd = 0.0
	_nova_cd = 0.0
	thaw(false)


## Se o golpe de `element` combina com uma marca que o alvo já tem, estoura
## a reação da fusão ativa.
func try_reaction(element: StringName) -> bool:
	if _reaction_cd > 0.0:
		return false
	var cold := chill > 0 or frozen > 0.0
	match Combat.fusion:
		Elements.VAPOR:
			if (element == Elements.FOGO and cold) or (element == Elements.GELO and burn_stacks > 0):
				_true_fire()
				return true
		Elements.PLASMA:
			if (element == Elements.RAIO and burn_stacks > 0) or (element == Elements.FOGO and shock > 0.0):
				_overload()
				return true
		Elements.TORMENTA:
			if (element == Elements.RAIO and cold) or (element == Elements.GELO and shock > 0.0):
				_superconduct()
				return true
	return false


## Fogo Verdadeiro: o fogo e o frio não se apagam, um prende o outro. O alvo
## congela com a chama dentro e queima bem mais forte até o gelo quebrar.
func _true_fire() -> void:
	_start_reaction()
	_reaction_cd = TRUE_COOLDOWN
	ignite_true()
	var pos := _target().global_position
	SheetFx.play(_world(), &"vapor_explosao_p", pos, {bias = 0.6})
	ElementFx.shockwave(_world(), pos, 1.1, Elements.VAPOR, 0.3)
	ElementFx.light(_world(), _center(), Elements.color(Elements.VAPOR), 4.0, 4.0, 0.35)
	Sfx.at(&"efeito/fogo_verdadeiro", pos)
	_hit_reaction(_target(), 20.0, Elements.VAPOR)
	_reaction_cd = TRUE_COOLDOWN


## Contágio e Contágio Verdadeiro: a chama pula para quem está perto.
func _spread() -> void:
	if true_fire > 0.0:
		if not (_can_spread and Combat.on(&"vapor/contagio")):
			return
		_can_spread = false
		for t in _neighbors(2, func(st: StatusEffects) -> bool: return st.true_fire <= 0.0):
			_leap(t, &"vapor_chama_p", func(st: StatusEffects) -> void: st.ignite_true(TRUE_TIME, false))
	elif _ticks % 2 == 0 and Combat.on(&"fogo/contagio"):
		for t in _neighbors(1, func(st: StatusEffects) -> bool: return st.burn_stacks == 0):
			_leap(t, &"fogo_chama_p", func(st: StatusEffects) -> void: st.apply(Elements.FOGO))


func _neighbors(count: int, wants: Callable) -> Array:
	var me := _target()
	return Combat.in_radius(me, me.global_position, SPREAD_REACH * Combat.area_mult).filter(
			func(t: Node3D) -> bool: return t != me and wants.call(Combat.status(t))).slice(0, count)


## Uma chama salta deste alvo até `other` e, ao chegar, chama `then`.
func _leap(other: Node3D, sheet: StringName, then: Callable) -> void:
	var flame := Node3D.new()
	_world().add_child(flame)
	var from := _center()
	flame.global_position = from
	SheetFx.attach(flame, sheet, Vector3.ZERO, {stand = 0.0, bias = 0.7})
	var id := other.get_instance_id()
	var to := other.global_position + Vector3.UP * 0.6
	var tw := flame.create_tween()
	tw.tween_method(func(k: float) -> void:
		flame.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.7, 0.0, 1.0, 0.22)
	tw.tween_callback(func() -> void:
		var alive := instance_from_id(id) as Node3D
		if alive:
			then.call(Combat.status(alive))
		flame.queue_free())


## Supernova: a queimadura cheia explode em volta. O alvo continua queimando.
func _supernova() -> void:
	_nova_cd = SUPERNOVA_COOLDOWN
	var pos := _target().global_position
	var radius := 2.2 * Combat.area_mult
	ElementFx.explosion(_world(), pos, radius, Elements.FOGO)
	SheetFx.many(_world(), &"fogo_labareda", SheetFx.ring(pos, radius * 0.75, 1.1), {delay = 0.06})
	Sfx.at(&"efeito/supernova", pos)
	PixelCamera.shake(2.5, 0.2)
	_reaction_damage(pos, radius, 40.0, Elements.FOGO)


## Gelo Explosivo: o gelo do Fogo Verdadeiro quebra em chamas e fere em volta.
func _burst_ice() -> void:
	var pos := _target().global_position
	var radius := 2.0 * Combat.area_mult
	ElementFx.explosion(_world(), pos, radius, Elements.VAPOR)
	SheetFx.many(_world(), &"vapor_labareda", SheetFx.ring(pos, radius * 0.7, 1.2), {delay = 0.05})
	Sfx.at(&"efeito/gelo_explosivo", pos)
	PixelCamera.shake(2.5, 0.2)
	_reaction_damage(pos, radius, 32.0, Elements.VAPOR)


## Plasma: consome fogo e choque numa explosão.
func _overload() -> void:
	_start_reaction()
	burn_stacks = 0
	shock = 0.0
	var chain := Combat.on(&"plasma/cadeia")
	var pos := _target().global_position
	var radius := (2.6 if chain else 2.0) * Combat.area_mult
	ElementFx.explosion(_world(), pos, radius, Elements.PLASMA, false)
	Sfx.at(&"efeito/sobrecarga", pos)
	PixelCamera.shake(2.0, 0.18)
	_reaction_damage(pos, radius, 35.0, Elements.PLASMA)
	if Combat.on(&"plasma/poca"):
		PlasmaSpells.pool(_world(), ElementFx.on_floor(pos), 1.6 * Combat.area_mult, 2.0, false)
	if chain:
		StormSpells.scatter_arcs(_world(), pos, radius + 3.0, 4, Combat.in_radius(_target(), pos, radius), Elements.PLASMA,
				func(t: Node3D) -> void:
					_hit_reaction(t, 25.0, Elements.PLASMA)
					Combat.status(t).apply(Elements.FOGO))


## Tormenta: arcos saltam do alvo frio para os vizinhos.
func _superconduct() -> void:
	_start_reaction()
	shock = 0.0
	var me := _target()
	SheetFx.play(_world(), &"tormenta_explosao_p", me.global_position, {bias = 0.5})
	Sfx.at(&"efeito/superconducao", me.global_position)
	ElementFx.light(_world(), _center(), Elements.color(Elements.TORMENTA), 4.0, 5.0, 0.3)
	_hit_reaction(me, 20.0, Elements.TORMENTA)
	StormSpells.scatter_arcs(_world(), me.global_position, 4.0 * Combat.area_mult, 4, [me], Elements.TORMENTA,
			func(t: Node3D) -> void:
				_hit_reaction(t, 20.0, Elements.TORMENTA)
				Combat.status(t).apply(Elements.GELO))
	if Combat.on(&"tormenta/partido"):
		TempestSpells.sky_break(_world(), ElementFx.on_floor(me.global_position), Combat.area_mult)


func _start_reaction() -> void:
	_reaction_cd = REACTION_COOLDOWN
	reactions += 1


func _reaction_damage(pos: Vector3, radius: float, damage: float, id: StringName) -> void:
	for t: Node3D in Combat.in_radius(_target(), pos, radius):
		_hit_reaction(t, damage, id)


## Quem leva uma reação também espera para disparar a sua: num grupo grande,
## um golpe não vira uma explosão por inimigo.
func _hit_reaction(t: Node3D, damage: float, id: StringName) -> void:
	Combat.status(t)._reaction_cd = REACTION_COOLDOWN
	t.take_hit(roundi(damage * Combat.damage_mult), (t.global_position - _target().global_position).normalized(),
			t.global_position + Vector3.UP * 0.8, Elements.color(id), true)


func _process(delta: float) -> void:
	_reaction_cd = maxf(0.0, _reaction_cd - delta)
	_nova_cd = maxf(0.0, _nova_cd - delta)
	shock = maxf(0.0, shock - delta)

	if burn_stacks > 0:
		_burn_left -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick += BURN_TICK
			_ticks += 1
			var hot := true_fire > 0.0
			_target().take_hit(maxi(1, roundi(burn_stacks * Combat.damage_mult * (TRUE_BURN if hot else 1))), Vector3.ZERO,
					_center(), Elements.color(Elements.VAPOR if hot else Combat.look(Elements.FOGO)), true)
			_spread()
		if _burn_left <= 0.0:
			burn_stacks = 0

	if chill > 0:
		_chill_left -= delta
		if _chill_left <= 0.0:
			chill = 0

	true_fire = maxf(0.0, true_fire - delta)
	if frozen > 0.0:
		frozen -= delta
		if frozen <= 0.0:
			var bursts := _was_true and Combat.on(&"vapor/estouro")
			thaw()
			if bursts:
				_burst_ice()

	_update_looks(delta)


func _update_looks(delta: float) -> void:
	var target := _target()
	var size := 0 if burn_stacks == 0 else (1 if burn_stacks <= 2 else (2 if burn_stacks <= 5 else 3))
	if size != _flame_size or (true_fire > 0.0) != _flame_true:
		_flame_size = size
		_flame_true = true_fire > 0.0
		_light_up(size)

	var cold := frozen > 0.0 or chill > 0
	if target.has_method("set_tint"):
		if cold:
			target.set_tint(Elements.color(Combat.look(Elements.GELO)), 0.6 if frozen > 0.0 else 0.18 * chill)
			_tinted = true
		elif _tinted:
			target.set_tint(Color.WHITE, 0.0)
			_tinted = false
	if target.has_method("set_frozen"):
		target.set_frozen(frozen > 0.0)

	if shock > 0.0:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = 0.13
			var a := _center() + Vector3(randf_range(-0.35, 0.35), randf_range(-0.5, 0.4), randf_range(-0.2, 0.35))
			var b := a + Vector3(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35), 0.0)
			LightningArc.spawn(_world(), a, b, Elements.RAIO, 0.03, 0.09).jitter = 0.12


## Chamas no corpo do alvo: quanto mais acúmulos, maiores.
func _light_up(size: int) -> void:
	for f in _flames:
		f.stop(0.2)
	_flames.clear()
	if size == 0:
		return
	if _flame_true:
		# o gelo pega fogo por fora: chamas nos dois lados, no topo e no pé
		for spot: Array in [[&"vapor_chama_g", Vector3(-0.42, 0.1, 0.2)], [&"vapor_chama_m", Vector3(0.45, 0.2, 0.2)],
				[&"vapor_chama_m", Vector3(0.02, 1.35, 0.1)], [&"vapor_chama_p", Vector3(0.1, 0.0, 0.4)]]:
			_flames.append(SheetFx.attach(self, spot[0], spot[1], {bias = 0.75}))
		return
	var fire := String(Combat.look(Elements.FOGO)) + "_chama_"
	_flames.append(SheetFx.attach(self, StringName(fire + ["p", "m", "g"][size - 1]), Vector3(-0.08, 0.35, 0.0), {bias = 0.5}))
	_flames.append(SheetFx.attach(self, StringName(fire + "p"), Vector3(0.2, 0.75, 0.0), {bias = 0.5}))


func _target() -> Node3D:
	return get_parent() as Node3D


func _world() -> Node:
	return get_parent().get_parent()


func _center() -> Vector3:
	return _target().global_position + Vector3.UP * 0.75
