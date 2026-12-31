class_name StatusEffects
extends Node3D
## Marcas num alvo (queimando, com frio, congelado, em choque), os efeitos
## visíveis de cada uma e as reações das fusões.

const Sfx := preload("res://systems/audio/sfx.gd")
const Constellations := preload("res://systems/elements/constellations.gd")

const BURN_TIME := 3.0
const CHILL_TIME := 3.0
const SHOCK_TIME := 3.0
## Fogo Verdadeiro: quanto prende, de quanto em quanto tempo fere, o que o Gelo que Não Derrete
## soma e quanto o alvo sempre fica solto antes de poder ser preso de novo.
const TRUE_TIME := 1.6
const TRUE_TICK := 0.5
const TRUE_EXTRA := 1.5
const TRUE_GAP := 0.4
## Até onde o fogo, o frio e o choque pulam para um vizinho.
const SPREAD_REACH := 2.4
## O mesmo alvo só espalha a marca com alcance (as estrelas de Área) de tanto em tanto tempo.
const SHARE_WAIT := 0.4
## Explosões que nascem de uma marca (Supernova, Caco de Gelo, Gelo Explosivo). Quem está
## em volta também espera: num grupo sai uma de cada vez, e não uma por inimigo.
const BURST_WAIT := 3.0
const SUPERNOVA := 20.0
const SHARD_BURST := 26.0
const ICE_BURST := 24.0
## Contágio e Choque em Cadeia: o dano do que pula para o vizinho a cada segundo. Era Glacial: o
## dano de congelar. Frio que Espalha: o que os vizinhos levam, e de quanto em quanto tempo cada um
## aceita: num grupo junto, a onda de cada congelado não pode somar com a de todos os outros.
const CONTAGION := 5.0
const CHAIN_SPARK := 8.0
const ICE_BITE := 18.0
const COLD_WAVE := 12.0
const COLD_WAIT := 1.0
## Combustão: quantas vezes mais rápido queima. Alta Tensão: quanto cada golpe soma e até onde.
const COMBUSTION := 1.5
const TENSION_STEP := 0.01
const TENSION_MOST := 0.12
## Paralisia: a quantos golpes ela vem, o dano, quanto trava e a espera até a próxima.
const STUN_HITS := 8
const STUN_DAMAGE := 16.0
const STUN_TIME := 1.0
const STUN_WAIT := 4.0
## Sobrecarga com a Reação em Cadeia: tamanho, raios e o dano deles (parte da explosão).
const CHAIN_AREA := 1.3
const CHAIN_ARCS := 0.35
## Supercondução: em quantos vizinhos os arcos pulam. Rede de Arcos: em quantos, e o dano deles.
const ARCS := 4
const WEB_ARCS := 8
const WEB_DAMAGE := 1.4
## Massa Crítica: o que cada inimigo na explosão soma, e até quanto.
const MASS_STEP := 0.12
const MASS_MOST := 0.6

var burn_stacks := 0
var chill := 0
var frozen := 0.0
var shock := 0.0
## Travado por um golpe (Paralisia, Queda de Tensão): não anda nem ataca, como o congelado.
var stun := 0.0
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
var _mine := {}           # marca -> segundos desde que o mago a renovou: só essa passa adiante
var _jump := 0.0          # quanto falta para o Contágio e o Choque em Cadeia pularem de novo
var _true_tick := 0.0
var _true_power := 1.0    # 2 = a reação saiu em dobro
var _burst_cd := 0.0
var _share_cd := 0.0
var _cold_cd := 0.0
var _was_true := false    # o gelo de agora é o do Fogo Verdadeiro
var _can_spread := true   # quem recebeu o Fogo Verdadeiro de um vizinho não passa adiante
var _tension := 0.0       # Alta Tensão: o que já somou neste choque
var _shocks := 0          # golpes levados em choque (Paralisia)
var _stun_cd := 0.0
var _rest := 0.0          # o que o arredondamento deixou para o próximo golpe


## Quanto este alvo toma a mais agora (congelado, em choque). Conta o golpe.
func weakness() -> float:
	var mult := 1.0
	if frozen > 0.0:
		mult += Combat.freeze_bonus
	if shock > 0.0:
		var more := Combat.shock_bonus + _tension
		mult *= 1.0 + more * (2.0 if Combat.lucky(&"choque", Combat.mark_luck.get(Elements.RAIO, 0.0)) else 1.0)
		Combat.shocked_hits += 1
		if Combat.on(&"raio/tensao"):
			_tension = minf(TENSION_MOST, _tension + TENSION_STEP)
		_shocks += 1
		if _shocks >= STUN_HITS and _stun_cd <= 0.0 and Combat.on(&"raio/paralisia"):
			_paralyze.call_deferred()
	return mult


## Arredonda sem perder nada: o que sobra vai para o próximo golpe.
func whole(amount: float) -> int:
	var total := maxi(1, roundi(amount + _rest))
	_rest = clampf(amount + _rest - total, -1.0, 1.0)
	return total


## A marca de um golpe do mago, com o alcance e a chance de sair em dobro das estrelas.
func mark(element: StringName) -> void:
	if not element in Elements.ORDER:  # a cor de uma fusão não marca
		return
	apply(element, 2 if element == Elements.GELO and Combat.lucky(element, Combat.mark_luck.get(element, 0.0)) else 1)
	_mine[element] = BURN_TIME
	var reach: float = Combat.mark_reach.get(element, 0.0)
	if reach > 0.0 and _share_cd <= 0.0:
		_share_cd = SHARE_WAIT
		for t in _neighbors(99, reach):
			Combat.status(t).apply(element)


func apply(element: StringName, times := 1) -> void:
	match element:
		Elements.FOGO:
			if burn_stacks == 0:
				Sfx.at(&"efeito/pega_fogo", _center())
			burn_stacks = mini(Combat.burn_cap, burn_stacks + times)
			if _burn_left <= 0.0:
				_burn_tick = Combat.burn_tick
			_burn_left = BURN_TIME
			if burn_stacks >= Combat.burn_cap and _burst_cd <= 0.0 and Combat.on(&"fogo/supernova"):
				_supernova()
		Elements.GELO:
			if frozen <= 0.0:
				chill += times
				_chill_left = CHILL_TIME
				if chill >= Combat.chill_to_freeze:
					freeze(Combat.freeze_time)
		Elements.RAIO:
			var fresh := shock <= 0.0
			shock = SHOCK_TIME
			if fresh:
				_tension = 0.0
				_shocks = 0
				Sfx.at(&"efeito/choque", _center())


func freeze(time: float) -> void:
	var fresh := frozen <= 0.0
	chill = 0
	frozen = maxf(frozen, time)
	if fresh:
		if Combat.on(&"gelo/maos"):
			Combat.mage.froze()
		if Combat.on(&"gelo/era"):
			_sting(ICE_BITE, Combat.look(Elements.GELO))
		if Combat.on(&"gelo/espalha"):  # o frio passa para quem está em volta
			ElementFx.shockwave(_world(), _target().global_position, SPREAD_REACH * Combat.mark_area, Combat.look(Elements.GELO), 0.3)
			for t in _neighbors(99, SPREAD_REACH * Combat.mark_area):
				var st := Combat.status(t)
				if st._cold_cd <= 0.0:
					st._cold_cd = COLD_WAIT
					Combat.hit(t, COLD_WAVE, Elements.GELO, Vector3.ZERO, false, true)
				st.apply(Elements.GELO, 2)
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
		_true_tick = TRUE_TICK * Combat.reaction_pace
		_true_power = 1.0
		_jump = minf(_jump, 0.5)
	true_fire = maxf(true_fire, time)
	_was_true = true
	burn_stacks = maxi(burn_stacks, 3)
	_burn_left = maxf(BURN_TIME, true_fire)
	freeze(true_fire)


func thaw(burst := true) -> void:
	var shatters := burst and _ice != null and Combat.on(&"gelo/caco")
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
	if shatters and _burst_cd <= 0.0:
		_burst_shards()


func clear() -> void:
	burn_stacks = 0
	chill = 0
	shock = 0.0
	stun = 0.0
	_reaction_cd = 0.0
	_burst_cd = 0.0
	_share_cd = 0.0
	_cold_cd = 0.0
	_stun_cd = 0.0
	_rest = 0.0
	_mine.clear()
	thaw(false)


## Trava o alvo no lugar por um instante, sem gelo.
func hold(time: float) -> void:
	stun = maxf(stun, time)


## Não pode andar nem atacar.
func is_held() -> bool:
	return frozen > 0.0 or stun > 0.0


## Se o golpe de `element` combina com uma marca que o alvo já tem, estoura
## a reação da fusão ativa.
func try_reaction(element: StringName) -> bool:
	if _reaction_cd > 0.0:
		return false
	var cold := chill > 0 or frozen > 0.0
	match Combat.fusion:
		Elements.VAPOR:
			if (element == Elements.FOGO and cold) or (element == Elements.GELO and burn_stacks > 0):
				react()
				return true
		Elements.PLASMA:
			if (element == Elements.RAIO and burn_stacks > 0) or (element == Elements.FOGO and shock > 0.0):
				react()
				return true
		Elements.TORMENTA:
			if (element == Elements.RAIO and cold) or (element == Elements.GELO and shock > 0.0):
				react()
				return true
	return false


## Dispara a reação da fusão neste alvo, com ou sem marcas (o Passo Nuclear chama direto).
func react() -> void:
	reactions += 1
	Combat.mage.reacted()
	var again := Combat.lucky(&"reacao", Combat.mark_luck.get(Combat.fusion, 0.0))
	match Combat.fusion:
		Elements.VAPOR:
			_true_fire(again)
			for t in _neighbors(99, Combat.mark_reach.get(Elements.VAPOR, 0.0)):
				var st := Combat.status(t)
				if st._reaction_cd <= 0.0:
					st._true_fire(false)
		Elements.PLASMA:
			_overload()
			if again:
				_twice(Elements.PLASMA, _overload)
		Elements.TORMENTA:
			shock = 0.0
			_superconduct()
			if again:
				_twice(Elements.TORMENTA, _superconduct)


## A reação em dobro sai um instante depois, se a fusão ainda for a mesma.
func _twice(fusion: StringName, reaction: Callable) -> void:
	ElementFx.after(self, 0.25, func() -> void:
		if Combat.fusion == fusion:
			reaction.call())


## Fogo Verdadeiro: o fogo e o frio não se apagam, um prende o outro. O alvo
## congela com a chama dentro e queima bem mais forte até o gelo quebrar. `twice` = fere em
## dobro (Reação em dobro).
func _true_fire(twice: bool) -> void:
	# quem prende por mais tempo também espera mais: sempre sobra um instante solto
	var extra := TRUE_EXTRA if Combat.on(&"vapor/eterno") else 0.0
	ignite_true(minf(TRUE_TIME, Combat.reaction_wait - TRUE_GAP))
	var pos := _target().global_position
	SheetFx.play(_world(), &"vapor_explosao_p", pos, {bias = 0.6})
	ElementFx.shockwave(_world(), pos, 1.1, Elements.VAPOR, 0.3)
	ElementFx.light(_world(), _center(), Elements.color(Elements.VAPOR), 4.0, 4.0, 0.35)
	Sfx.at(&"efeito/fogo_verdadeiro", pos)
	_true_power = 2.0 if twice else 1.0
	_hit_reaction(_target(), _power() * _true_power, Elements.VAPOR)
	_reaction_cd = Combat.reaction_wait + extra


## Dano da reação da fusão de agora, já com as estrelas.
static func _power() -> float:
	return Constellations.damage(Combat.fusion, Elements.MARK) * Combat.reaction_power


## Contágio, Contágio Verdadeiro e Choque em Cadeia: o que o alvo tem pula para quem está perto.
## Só passa adiante o que o próprio mago acendeu: assim nada fica pulando para sempre.
func _spread() -> void:
	var reach := SPREAD_REACH * Combat.mark_area
	if true_fire > 0.0 and _can_spread and Combat.on(&"vapor/contagio"):
		_can_spread = false
		for t in _neighbors(3, reach, func(st: StatusEffects) -> bool: return st.true_fire <= 0.0):
			_leap(t, &"vapor_chama_p", func(st: StatusEffects) -> void: st.ignite_true(TRUE_TIME, false))
	if burn_stacks > 0 and _mine.has(Elements.FOGO) and Combat.on(&"fogo/contagio"):
		for t in _neighbors(1, reach):
			_leap(t, StringName(String(Combat.look(Elements.FOGO)) + "_chama_p"), func(st: StatusEffects) -> void:
				st.apply(Elements.FOGO)
				Combat.hit(st._target(), CONTAGION, Elements.FOGO, Vector3.ZERO, false, true))
	if shock > 0.0 and _mine.has(Elements.RAIO) and Combat.on(&"raio/cadeia"):
		for t in _neighbors(1, reach):
			var point: Vector3 = t.global_position + Vector3.UP * 0.8
			LightningArc.spawn(_world(), _center(), point, Elements.RAIO, 0.06, 0.2)
			StormSpells.spark(_world(), point, Elements.RAIO)
			Combat.hit(t, CHAIN_SPARK, Elements.RAIO, Vector3.ZERO, false, true)
			Combat.status(t).apply(Elements.RAIO)


## Os `count` vizinhos mais perto, a até `reach` blocos; com `wants`, só os que servem.
func _neighbors(count: int, reach: float, wants := Callable()) -> Array:
	if reach <= 0.0:
		return []
	var me := _target()
	return Combat.in_radius(me, me.global_position, reach).filter(func(t: Node3D) -> bool:
		return t != me and (not wants.is_valid() or wants.call(Combat.status(t)))).slice(0, count)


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


## Paralisia: o choque trava o corpo por um instante.
func _paralyze() -> void:
	if _stun_cd > 0.0:
		return
	_stun_cd = STUN_WAIT
	_shocks = 0
	hold(STUN_TIME)
	var pos := _target().global_position
	SheetFx.play(_world(), &"raio_explosao_p", pos, {bias = 0.6})
	ArcField.fence(_world(), SheetFx.ring(pos, 0.5, 0.8), Elements.RAIO, STUN_TIME, 0.6)
	Sfx.at(&"magia/raio_e_fim", pos, -4.0, 1.2)
	Combat.hit(_target(), STUN_DAMAGE, Elements.RAIO, Vector3.ZERO)


## Explosão que nasce de uma marca: fere em volta e faz quem está perto esperar também.
func _burst(id: StringName, damage: float, radius: float, sound: StringName) -> void:
	var pos := _target().global_position
	radius *= Combat.mark_area
	ElementFx.explosion(_world(), pos, radius, id)
	Sfx.at(sound, pos)
	PixelCamera.shake(2.5, 0.2)
	for t: Node3D in Combat.in_radius(_target(), pos, radius):
		Combat.status(t)._burst_cd = BURST_WAIT
		_hit_reaction(t, damage, id, false)


## Supernova: a queimadura cheia explode em volta. O alvo continua queimando.
func _supernova() -> void:
	var pos := _target().global_position
	SheetFx.many(_world(), &"fogo_labareda", SheetFx.ring(pos, 1.65 * Combat.mark_area, 1.1), {delay = 0.06})
	_burst(Elements.FOGO, SUPERNOVA, 2.2, &"efeito/supernova")


## Gelo Explosivo: o gelo do Fogo Verdadeiro quebra em chamas e fere em volta.
func _burst_ice() -> void:
	SheetFx.many(_world(), &"vapor_labareda", SheetFx.ring(_target().global_position, 1.4 * Combat.mark_area, 1.2), {delay = 0.05})
	_burst(Elements.VAPOR, ICE_BURST, 2.0, &"efeito/gelo_explosivo")


## Caco de Gelo: o gelo comum quebra em lascas, que ferem e esfriam em volta.
func _burst_shards() -> void:
	ElementFx.shards(_world(), _center(), Elements.color(Combat.look(Elements.GELO)), 26, 8.0)
	_burst(Combat.look(Elements.GELO), SHARD_BURST, 1.8, &"efeito/freada")


## Plasma: o fogo encontra o choque e estoura em volta do alvo.
func _overload() -> void:
	var chain := Combat.on(&"plasma/cadeia")
	var pos := _target().global_position
	var radius := Constellations.size(Elements.PLASMA, Elements.MARK) * (CHAIN_AREA if chain else 1.0) * Combat.mark_area
	var caught := Combat.in_radius(_target(), pos, radius)
	var damage := _power()
	ElementFx.explosion(_world(), pos, radius, Elements.PLASMA, false)
	Sfx.at(&"efeito/sobrecarga", pos)
	PixelCamera.shake(2.0, 0.18)
	var mass := minf(MASS_MOST, MASS_STEP * caught.size()) if Combat.on(&"plasma/massa") else 0.0
	# só quem está no tamanho normal dela espera: a explosão maior não pode render menos
	var near := Constellations.size(Elements.PLASMA, Elements.MARK) + 0.3
	for t: Node3D in caught:
		_hit_reaction(t, damage * (1.0 + mass), Elements.PLASMA, Combat.flat_distance(pos, t.global_position) <= near)
	if Combat.on(&"plasma/poca"):
		PlasmaSpells.pool(_world(), ElementFx.on_floor(pos), radius * 0.8, 2.0, damage * 0.07, false)
	if chain:
		StormSpells.scatter_arcs(_world(), pos, radius + 3.0, 4, caught, Elements.PLASMA, func(t: Node3D) -> void:
			_hit_reaction(t, damage * CHAIN_ARCS, Elements.PLASMA)
			Combat.status(t).apply(Elements.FOGO))


## Tormenta: arcos saltam do alvo frio para os vizinhos.
func _superconduct() -> void:
	var me := _target()
	var reach := Constellations.size(Elements.TORMENTA, Elements.MARK) * Combat.mark_area
	var damage := _power()
	SheetFx.play(_world(), &"tormenta_explosao_p", me.global_position, {bias = 0.5})
	Sfx.at(&"efeito/superconducao", me.global_position)
	ElementFx.light(_world(), _center(), Elements.color(Elements.TORMENTA), 4.0, 5.0, 0.3)
	_hit_reaction(me, damage, Elements.TORMENTA)
	var sent := [0]  # só os primeiros esperam: pegar mais alvos não pode render menos
	var web := Combat.on(&"tormenta/rede")
	var on_arc := func(t: Node3D) -> void:
		sent[0] += 1
		_hit_reaction(t, damage * (WEB_DAMAGE if web else 1.0), Elements.TORMENTA, sent[0] <= ARCS)
		Combat.status(t).apply(Elements.GELO)
		if Combat.on(&"tormenta/no"):
			Combat.status(t).freeze(1.0)
	if web:  # de vizinho em vizinho
		StormSpells.chain_arcs(_world(), me, reach, WEB_ARCS, Elements.TORMENTA, on_arc)
	else:
		var more := Constellations.more_targets(Elements.TORMENTA, Elements.MARK, Combat.mage.level(Elements.MARK, Constellations.Path.AREA))
		StormSpells.scatter_arcs(_world(), me.global_position, reach, ARCS + more, [me], Elements.TORMENTA, on_arc)
	if Combat.on(&"tormenta/no"):
		freeze(1.0)
	if Combat.on(&"tormenta/partido"):
		TempestSpells.sky_break(_world(), ElementFx.on_floor(me.global_position), Combat.mark_area, damage)


## Quem leva uma reação também espera para disparar a sua: num grupo grande,
## um golpe não vira uma explosão por inimigo.
func _hit_reaction(t: Node3D, damage: float, id: StringName, waits := true) -> void:
	var st := Combat.status(t)
	if waits:
		st._reaction_cd = maxf(st._reaction_cd, Combat.reaction_wait)
	t.take_hit(st.whole(damage * Combat.damage_mult), Combat.away(_target().global_position, t),
			t.global_position + Vector3.UP * 0.8, Elements.color(id), true)


## Um pulso da queimadura.
func _burn() -> void:
	var twice := Combat.lucky(Elements.FOGO, Combat.mark_luck.get(Elements.FOGO, 0.0))
	_sting(burn_stacks * Combat.burn_power * (2.0 if twice else 1.0), Combat.look(Elements.FOGO))


## O dano que a própria marca causa, sem golpe nenhum.
func _sting(damage: float, id: StringName) -> void:
	_target().take_hit(whole(damage * Combat.damage_mult), Vector3.ZERO, _center(), Elements.color(id), true)


func _process(delta: float) -> void:
	_reaction_cd = maxf(0.0, _reaction_cd - delta)
	_burst_cd = maxf(0.0, _burst_cd - delta)
	_share_cd = maxf(0.0, _share_cd - delta)
	_cold_cd = maxf(0.0, _cold_cd - delta)
	_stun_cd = maxf(0.0, _stun_cd - delta)
	shock = maxf(0.0, shock - delta)
	stun = maxf(0.0, stun - delta)

	for element: StringName in _mine.keys():
		_mine[element] -= delta
		if _mine[element] <= 0.0:
			_mine.erase(element)
	_jump -= delta
	if _jump <= 0.0:
		_jump = 1.0
		_spread()

	if burn_stacks > 0:
		_burn_left -= delta
		# Combustão: no máximo, queima mais rápido
		_burn_tick -= delta * (COMBUSTION if burn_stacks >= Combat.burn_cap and Combat.on(&"fogo/combustao") else 1.0)
		if _burn_tick <= 0.0:
			_burn_tick += Combat.burn_tick
			_burn()
		if _burn_left <= 0.0:
			burn_stacks = 0
	if true_fire > 0.0:
		_true_tick -= delta
		if _true_tick <= 0.0:
			_true_tick += TRUE_TICK * Combat.reaction_pace
			_sting(Constellations.damage(Elements.VAPOR, Elements.MARK) * Combat.reaction_power * _true_power, Elements.VAPOR)

	if chill > 0:
		_chill_left -= delta
		if _chill_left <= 0.0:
			chill = 0

	true_fire = maxf(0.0, true_fire - delta)
	if frozen > 0.0:
		frozen -= delta
		if frozen <= 0.0:
			var bursts := _was_true and _burst_cd <= 0.0 and Combat.on(&"vapor/estouro")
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
		target.set_frozen(is_held())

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
