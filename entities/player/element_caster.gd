class_name ElementCaster
extends Node
## Os elementos do mago: o ataque básico, as habilidades (Q, E, R) com recarga, o
## efeito no dash e os atributos que mudam. O que ele tem depende das estrelas
## acesas no céu (`sky`): sem a estrela da Q não há Q. Filho do Player.
##
## Área: todo golpe pega o tamanho em area_of(id) na hora de sair e usa esse
## mesmo número no dano e no desenho. Uma melhoria futura só precisa mexer em
## Player.spell_area (tudo) ou em area_bonus[id] (um golpe só).

const Sfx := preload("res://systems/audio/sfx.gd")
const ElementSky := preload("res://systems/elements/element_sky.gd")
const TrueFire := preload("res://entities/spells/true_fire_spells.gd")

signal changed
signal message(text: String)
signal casted(id: StringName)
## Tentou usar uma habilidade sem mana para ela.
signal out_of_mana

const SLOTS: Array[StringName] = [&"q", &"e", &"r"]
const ACTIONS := {&"q": &"skill_q", &"e": &"skill_e", &"r": &"ultimate"}
## Ids do ataque e do dash em area_of / area_bonus.
const ATTACK := &"ataque"
const DASH := &"dash"

## O gesto de cada habilidade: crava o cajado (SLAM), empurra (THRUST) ou
## ergue os braços (CALL), e por quanto tempo segura a pose.
const GESTURES := {
	&"fogo_q": [MageModel.Gesture.SLAM, 0.16], &"fogo_e": [MageModel.Gesture.CALL, 0.25], &"fogo_r": [MageModel.Gesture.CALL, 0.9],
	&"gelo_q": [MageModel.Gesture.SLAM, 0.24], &"gelo_e": [MageModel.Gesture.CALL, 0.35], &"gelo_r": [MageModel.Gesture.SLAM, 1.1],
	&"raio_q": [MageModel.Gesture.CALL, 0.2], &"raio_e": [MageModel.Gesture.THRUST, 0.2], &"raio_r": [MageModel.Gesture.CALL, 2.1],
	&"plasma_raio": [MageModel.Gesture.CALL, 0.2], &"plasma_fogo": [MageModel.Gesture.SLAM, 0.22], &"plasma": [MageModel.Gesture.THRUST, 1.9],
	&"vapor_fogo": [MageModel.Gesture.SLAM, 0.22], &"vapor_gelo": [MageModel.Gesture.SLAM, 0.24], &"vapor": [MageModel.Gesture.CALL, 0.8],
	&"tormenta_gelo": [MageModel.Gesture.CALL, 0.3], &"tormenta_raio": [MageModel.Gesture.CALL, 0.2], &"tormenta": [MageModel.Gesture.THRUST, 0.45],
}
## Quanto a Fúria Elétrica adianta por golpe, e quantos golpes contam por segundo.
const FURY_STEP := 0.15
const FURY_HITS := 8.0
## Cada disco dos Discos Gêmeos causa esta parte do dano.
const TWIN_DISC := 0.7
## Quanto cada habilidade gasta de mana. As três seguidas esvaziam a barra (100).
const MANA := {&"q": 20.0, &"e": 30.0, &"r": 50.0}
## O corpo se arma por este tempo antes de a magia sair (Q e E; suprema R).
const WINDUP := 0.12
const WINDUP_ULTIMATE := 0.22

var player: Player
## As estrelas que o jogador acendeu. Mude por aqui; o resto se atualiza sozinho.
var sky := ElementSky.new()
## Os elementos ligados (0 a 2), na ordem em que foram acesos.
var elements: Array[StringName] = []

## Área a mais de um golpe só: 0.3 = 30% maior, por cima da área geral.
var area_bonus := {}

var _claimed := {}     # ações que mandam na tecla agora (veja claim)

var _cooldowns := {}
var _shot := 0         # ataques já feitos com estes elementos
var _orbit: OrbitShards
var _slow_left := 0.0
var _change: Node3D    # efeitos da última troca de elementos
var _fury := 0.0       # golpes que a Fúria Elétrica ainda aceita agora


func _init() -> void:
	sky.changed.connect(_on_sky_changed)
	sky.message.connect(func(text: String) -> void: message.emit(text))


## A estrela está acesa e valendo?
func on(star: StringName) -> bool:
	return Combat.on(star)


## O portão e a deusa dividem a tecla com uma habilidade: com `held`, apertar a tecla
## de `action` é só para eles, nada de magia.
func claim(action: StringName, held: bool) -> void:
	if held:
		_claimed[action] = true
	else:
		_claimed.erase(action)


func is_pure() -> bool:
	return elements.size() == 1


## Tamanho da área de um golpe (id da habilidade, ATTACK ou DASH). 1 = normal.
func area_of(id: StringName) -> float:
	return Combat.area_mult * (1.0 + area_bonus.get(id, 0.0))


func fusion() -> StringName:
	return Elements.fusion_of(elements[0], elements[1]) if elements.size() == 2 else &""


## Acende de uma vez tudo dos elementos pedidos, menos a Ascensão e as pontas das
## fusões. Para testes e ferramentas: no jogo, as estrelas acendem uma a uma.
func set_elements(list: Array) -> void:
	var clean: Array[StringName] = []
	for id: StringName in list:
		if id in Elements.ORDER and not id in clean and clean.size() < 2:
			clean.append(id)
	sky.fill(clean)


func _on_sky_changed() -> void:
	var before := elements
	elements = sky.elements()
	if elements != before:
		_cooldowns.clear()
		_shot = 0
		# o Fogo Verdadeiro é uma cor só, a dele; as outras fusões alternam as duas
		player.set_trail_colors([Elements.VAPOR] if fusion() == Elements.VAPOR else elements)
		player.model.set_elements(elements)
	_apply()
	if elements != before:
		_transform_fx()
	changed.emit()


func _apply() -> void:
	Combat.stars = sky.awake_set()
	Combat.unmarked.clear()
	for id in elements:
		if not on(ElementSky.id_of(id, &"marca")):
			Combat.unmarked.append(id)
	Combat.damage_mult = Elements.PURE_DAMAGE if _purity() != &"" else 1.0
	Combat.burn_cap = 10 if _purity() == Elements.FOGO else 5
	Combat.freeze_time = 3.0 if _purity() == Elements.GELO else 2.0
	Combat.fusion = fusion() if on(ElementSky.id_of(fusion(), &"reacao")) else &""
	refresh_stats()

	var shards := 0
	if _purity() == Elements.GELO:
		shards = 6 if on(&"gelo/coroa") else 3
	if _orbit and _orbit.count != shards:
		_orbit.queue_free()
		_orbit = null
	if _orbit == null and shards > 0:
		_orbit = OrbitShards.new()
		_orbit.count = shards
		player.add_child(_orbit)


## O elemento cuja Pureza está acesa (+40% de dano e o bônus dele), ou &"".
func _purity() -> StringName:
	return elements[0] if is_pure() and on(ElementSky.id_of(elements[0], &"pureza")) else &""


## Velocidade, dash, ataque, vida e mana: o elemento dá a base e a árvore básica soma.
func refresh_stats() -> void:
	var talents := player.talents
	var conductor := _purity() == Elements.RAIO
	player.speed = player.base_speed * (1.18 if conductor else 1.0) * talents.speed_mult()
	player.dash_cooldown = talents.dash_cooldown(1.0 if conductor else player.base_dash_cooldown)
	player.attack_interval = attack_interval() / talents.rate_mult()
	player.reach_mult = talents.reach_mult()
	player.attack_range = player.base_attack_range * player.reach_mult
	player.set_limits(roundi(player.base_max_health * talents.life_mult()), player.base_max_mana * talents.mana_mult())


## Tempo entre ataques: o do golpe que vai sair agora.
func attack_interval() -> float:
	match attack_id():
		Elements.PLASMA: return 0.34
		Elements.VAPOR: return 0.2
		Elements.TORMENTA: return 0.42
		Elements.FOGO: return 0.42
		Elements.RAIO: return 0.26 if _purity() == Elements.RAIO else 0.32
		Elements.GELO: return 0.35
	return player.base_attack_interval


## Explosão de transformação em volta do mago: um golpe de cada elemento e, na
## fusão, o dos dois juntos.
func _transform_fx() -> void:
	# com a árvore aberta o jogo está parado: só a última troca aparece ao voltar
	if is_instance_valid(_change):
		_change.queue_free()
	var world := Node3D.new()
	_change = world
	player.get_parent().add_child(world)
	get_tree().create_timer(2.0, false).timeout.connect(world.queue_free)
	var pos := ElementFx.on_floor(player.global_position)
	var last: StringName = &"mana" if elements.is_empty() else (fusion() if elements.size() == 2 else elements[0])
	if elements.is_empty():
		for p in SheetFx.ring(pos + Vector3.UP * 0.6, 0.6, 1.0):
			SheetFx.play(world, &"mana_estalo", p, {stand = 0.0, delay = randf() * 0.1})
	for i in elements.size():
		# na fusão cada elemento ocupa metade da volta
		var ring := SheetFx.ring(pos, 0.95, 0.75)
		var half := PackedVector3Array()
		for k in ring.size():
			if elements.size() == 1 or k % 2 == i:
				half.append(ring[k])
		match elements[i]:
			Elements.FOGO: SheetFx.many(world, &"fogo_labareda", half)
			Elements.GELO: SheetFx.stakes(world, &"gelo_estaca_p", half, SheetFx.outward(pos, half), {time = 0.25})
			Elements.RAIO:
				SheetFx.play(world, &"raio_queda", pos, {bias = 0.6})
				for p in half:
					SheetFx.play(world, &"raio_estalo", p + Vector3.UP * 0.4, {stand = 0.0, delay = randf() * 0.12})
	if elements.size() == 2:
		SheetFx.play(world, StringName(String(last) + "_explosao_p"), pos,
				{delay = 0.14, bias = -0.3})
	ElementFx.shockwave(world, pos, 1.6, last, 0.4)
	# espera a árvore fechar, junto com o desenho
	ElementFx.after(world, 0.01, func() -> void: Sfx.play(StringName("transforma/" + last)))
	ElementFx.light(world, pos + Vector3.UP * 1.2, Elements.color(last), 6.0, 6.0, 0.6)
	PixelCamera.shake(2.0, 0.2)


# ---------------------------------------------------------------- ataque

## De quem é o próximo ataque: um elemento, uma fusão ou &"mana". Com dois
## elementos e sem o ataque da fusão, os dois se revezam.
func attack_id() -> StringName:
	if elements.is_empty():
		return &"mana"
	if on(ElementSky.id_of(fusion(), &"ataque")):
		return fusion()
	return elements[_shot % elements.size()]


## Nome do ataque básico de agora (para a barra e a árvore).
func attack_name() -> String:
	var id := attack_id()
	if id == &"mana":
		return "Mana"
	if id in Elements.FUSIONS:
		return Elements.FUSIONS[id].attack.name
	if elements.size() == 2:
		return "%s + %s" % [Elements.NAMES[elements[0]], Elements.NAMES[elements[1]]]
	return Elements.NODES[id][6 if on(ElementSky.id_of(id, &"mais")) else 0].name


## Nome do rastro que o dash deixa agora.
func dash_name() -> String:
	if on(ElementSky.id_of(fusion(), &"ataque")):
		return Elements.DASHES[fusion()]
	return " + ".join(elements.map(func(id: StringName) -> String:
		return Elements.DASHES[id] if elements.size() == 1 else Elements.NAMES[id]))


## Ataque básico com elemento. Devolve o projétil, ou null para os que não
## são projétil (raio, chama em cone, disco). `power` multiplica o dano (tiro
## forte ou segundo tiro) e `gesture` = o corpo faz o golpe.
func basic_attack(dir: Vector3, power := 1.0, gesture := true) -> ManaBolt:
	var world: Node3D = player.get_parent()
	var origin := ElementFx.on_floor(player.global_position)
	var area := area_of(ATTACK) * (Player.MageTalents.STRONG_AREA if power > 1.0 else 1.0)
	var id := attack_id()
	var better := on(ElementSky.id_of(id, &"mais"))
	var shot := _shot
	_shot += 1
	if gesture:
		# na fusão os dois cajados batem juntos; se revezam, bate o do elemento
		player.model.cast(0 if id in Elements.FUSIONS else (-1 if elements.find(id) == 0 else 1))
	Sfx.play(StringName("ataque/" + id), 0.0 if gesture else -5.0, 1.0 if gesture else 1.12)
	if elements.size() == 2:
		refresh_stats.call_deferred()  # o próximo golpe pode ter outro ritmo

	match id:
		Elements.PLASMA:
			var orb := PlasmaSpells.attack(world, player.model, origin, player.attack_height, dir,
					player.attack_range, shot, area, power)
			orb.exclude.append(player.get_rid())
			world.add_child(orb)
			return orb
		Elements.VAPOR:
			TrueFire.attack(world, player, dir, shot, area, power)
			return null
		Elements.TORMENTA:
			var twin := on(&"tormenta/discos")
			for angle: float in ([0.22, -0.22] if twin else [0.0]):
				TempestSpells.attack(world, player, dir.rotated(Vector3.UP, angle), area, power * (TWIN_DISC if twin else 1.0))
			return null

	MagicFx.muzzle(world, origin + Vector3.UP * (player.attack_height + 0.15) + dir * 0.55, id)
	if id == Elements.RAIO:
		StormSpells.attack(world, player.model.staff_tip(), origin, dir, player.attack_range, 9.0 * power,
				5 if better else 2, area, on(&"raio/ceu") and shot % 4 == 3)
		if on(&"raio/tridente"):
			for angle: float in [0.38, -0.38]:
				StormSpells.attack(world, player.model.staff_tip(), origin, dir.rotated(Vector3.UP, angle),
						player.attack_range, 4.5 * power, 1, area)
		return null

	var bolt: ElementBolt
	for angle: float in ([0.0, 0.2, -0.2] if better and id == Elements.GELO else [0.0]):
		bolt = ElementBolt.new()
		bolt.element = id
		bolt.mark = id
		bolt.direction = dir.rotated(Vector3.UP, angle)
		bolt.max_distance = player.attack_range
		if id == Elements.FOGO:
			bolt.speed = 12.0
			bolt.damage = roundi(14 * power)
			bolt.blast = (1.8 if better else 1.2) * area
			bolt.burning_ground = better and power >= 1.0
			if on(&"fogo/quica"):
				var radius := bolt.blast
				var damage := bolt.damage * 0.6
				bolt.on_blast = func(pos: Vector3) -> void:
					FireSpells.bounce(world, pos, dir, 1.4 + radius, radius * 0.9, damage)
		else:
			bolt.speed = 18.0
			bolt.damage = roundi(10 * power)
			bolt.pierce = 2
			bolt.width = 0.35 * (area - 1.0)
			bolt.splinter = 1.1 * area if on(&"gelo/lasca") else 0.0
			if on(&"gelo/semfim"):
				bolt.pierce = 99
				bolt.speed = 24.0
				bolt.max_distance *= 1.5
		bolt.exclude.append(player.get_rid())
		bolt.position = world.to_local(origin + Vector3.UP * player.attack_height)
		world.add_child(bolt)
	return bolt


# ---------------------------------------------------------------- habilidades

## Id da habilidade de um espaço (&"q", &"e", &"r"), ou &"" se a estrela dela
## não está acesa.
func skill_id(slot: StringName) -> StringName:
	if elements.is_empty():
		return &""
	if is_pure():
		return StringName("%s_%s" % [elements[0], slot]) if on(ElementSky.id_of(elements[0], slot)) else &""
	var fused := fusion()
	if slot == &"r":
		return fused if on(ElementSky.id_of(fused, &"r")) else &""
	# dois elementos: Q é a do primeiro e E a do segundo, transformadas se a
	# estrela da fusão estiver acesa
	var element := elements[0 if slot == &"q" else 1]
	if on(ElementSky.id_of(fused, element)):
		return StringName("%s_%s" % [fused, element])
	return StringName("%s_q" % element) if on(ElementSky.id_of(element, &"q")) else &""


func skill_name(id: StringName) -> String:
	if id in Elements.FUSIONS:
		return Elements.FUSIONS[id].skill.name
	var parts := String(id).split("_")
	if parts.size() != 2:
		return ""
	var owner_id := StringName(parts[0])
	if owner_id in Elements.FUSIONS:
		return Elements.FUSIONS[owner_id].skills[StringName(parts[1])].name
	return Elements.NODES[owner_id][{"q": 2, "e": 5, "r": 7}[parts[1]]].name


func cooldown_left(id: StringName) -> float:
	return _cooldowns.get(id, 0.0)


func has_mana(slot: StringName) -> bool:
	return player.mana >= MANA[slot]


## Zera as recargas e enche a mana. Para testes e ferramentas.
func refresh() -> void:
	_cooldowns.clear()
	player.mana = player.max_mana


func try_cast(slot: StringName) -> bool:
	var id := skill_id(slot)
	if id == &"" or cooldown_left(id) > 0.0:
		Sfx.play(&"ui/negado", -6.0)
		return false
	if not has_mana(slot):
		Sfx.play(&"ui/sem_mana")
		out_of_mana.emit()
		return false
	player.mana -= MANA[slot]
	player.break_rest()
	_cooldowns[id] = Elements.COOLDOWNS[id]
	var windup := WINDUP_ULTIMATE if slot == &"r" else WINDUP
	var used := elements
	player.face_aim(player.aim_direction())
	player.plant(windup + 0.12)
	player.model.skill(GESTURES[id][0], windup, GESTURES[id][1])
	# o ar é sugado para o cajado; na suprema o resto do mundo se cala
	Sfx.play(&"corpo/succao_suprema" if slot == &"r" else &"corpo/succao")
	if slot == &"r":
		Sfx.hush(windup + 0.05)
	ElementFx.after(self, windup, func() -> void:
		if elements == used:  # trocou de elemento no meio: a magia se perde
			_cast(id))
	casted.emit(id)
	return true


func _cast(id: StringName) -> void:
	var world: Node3D = player.get_parent()
	var center := ElementFx.on_floor(player.global_position)
	var dir := player.aim_direction()
	var area := area_of(id)
	player.face_aim(dir)
	player.model.strike()
	match id:
		&"fogo_q": FireSpells.nova(world, center, area)
		&"fogo_e": FireSpells.wall(world, player.aim_point(7.0), dir, area)
		&"fogo_r":
			FireSpells.meteor(world, player.aim_point(8.0), area, dir)
		&"gelo_q": FrostSpells.spikes(world, center, dir, area)
		&"gelo_e": FrostSpells.blizzard(world, player.aim_point(8.0), area, dir)
		&"gelo_r":
			FrostSpells.absolute_zero(world, center, area)
		&"raio_q": StormSpells.discharge(world, player.aim_point(8.0), area)
		&"raio_e": StormSpells.orb(world, center, dir, area, player if on(&"raio/guardia") else null)
		&"raio_r":
			StormSpells.judgment(world, center, area, player if on(&"raio/olho") else null)
		&"plasma_raio": PlasmaSpells.ember_bolt(world, player.aim_point(8.0), area)
		&"plasma_fogo": PlasmaSpells.crown(world, center, area)
		&"plasma":
			PlasmaSpells.beam(world, player, area)
			_slow_left = PlasmaSpells.beam_time()
			player.move_mult = 0.4
		&"vapor_fogo": TrueFire.nova(world, center, area)
		&"vapor_gelo": TrueFire.spikes(world, center, dir, area)
		&"vapor":
			TrueFire.pyre(world, player.aim_point(8.0), dir, area)
		&"tormenta_gelo": TempestSpells.cage(world, player.aim_point(8.0), area)
		&"tormenta_raio": TempestSpells.frozen_thunder(world, player.aim_point(8.0), area)
		&"tormenta":
			if on(&"tormenta/furacao"):
				TempestSpells.vortex(world, player.aim_point(8.0), Vector3.ZERO, area * 1.4)
			else:
				for angle: float in ([0.35, -0.35] if on(&"tormenta/gemeos") else [0.0]):
					TempestSpells.vortex(world, center, dir.rotated(Vector3.UP, angle), area)
	if on(&"plasma/reator"):
		PlasmaSpells.reactor(world, center, area)
	_impact(world, center, dir, id)


## O que o próprio mago sente quando a magia sai: tranco na tela, clarão e o
## chão respondendo. A suprema (R) bate mais forte.
func _impact(world: Node3D, center: Vector3, dir: Vector3, id: StringName) -> void:
	var element := Elements.of_skill(id)
	var power := 1.6 if id == skill_id(&"r") else 1.0
	ElementFx.light(world, center + Vector3.UP * 0.9, Elements.color(element), 5.0 * power, 4.5, 0.25)
	match GESTURES[id][0]:
		MageModel.Gesture.SLAM:
			Sfx.play(&"corpo/crava")
			PixelCamera.push(Vector3.DOWN, 5.0 * power)
			ElementFx.shockwave(world, center, 1.5 * power, element, 0.28, 0.24)
			_debris(world, center, Vector3.UP, 16)
		MageModel.Gesture.THRUST:
			Sfx.play(&"corpo/empurra")
			PixelCamera.push(dir, 5.0 * power)
			ElementFx.shockwave(world, center, 1.0, element, 0.25)
			_debris(world, center, Vector3.UP * 0.5 - dir, 12)
		_:
			Sfx.play(&"corpo/ergue")
			PixelCamera.push(Vector3.UP, 4.0 * power)
			ElementFx.shockwave(world, center, 1.2 * power, element, 0.3)
			_debris(world, center, Vector3.UP, 10)


## Pedrinhas e poeira que pulam dos pés do mago.
func _debris(world: Node3D, center: Vector3, dir: Vector3, amount: int) -> void:
	var p := ElementFx.particles([Color("b08a68"), Color("7a5a44"), Color("5a4234")], amount, 0.5, 0.12, ElementFx.Shape.DOT, 0.8)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = dir
	p.spread = 55.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -11.0, 0)
	ElementFx.shrink(p, 1.0, 0.3)
	ElementFx.puff(world, center + Vector3.UP * 0.1, p)


## O dash deixa o rastro da fusão; sem ela, o de cada elemento. Ele vem na mesma estrela
## do ataque; a estrela do dash acrescenta um golpe na saída ou na chegada, também na fusão.
func dash_finished(from: Vector3, to: Vector3) -> void:
	var world := player.get_parent()
	var area := area_of(DASH)
	var trails := elements
	if on(ElementSky.id_of(fusion(), &"ataque")):
		trails = [fusion()]
	if on(&"fogo/dash"):
		FireSpells.dash_burst(world, from, area)
	if on(&"gelo/dash"):
		FrostSpells.dash_statue(world, from, area)
	if on(&"raio/dash"):
		StormSpells.dash_strike(world, to, area)
	for id in trails:
		match id:
			Elements.FOGO: FireSpells.dash_trail(world, from, to, area)
			Elements.GELO: FrostSpells.dash_trail(world, from, to, area)
			Elements.RAIO: StormSpells.dash_trail(world, from, to, area)
			Elements.PLASMA: PlasmaSpells.dash_trail(world, from, to, area)
			Elements.VAPOR: TrueFire.dash_trail(world, from, to, area)
			Elements.TORMENTA: TempestSpells.dash_trail(world, from, to, area)


## Fúria Elétrica: cada golpe em quem está em choque adianta as recargas, até um
## limite por segundo (a Tempestade sozinha acerta dezenas).
func _feed_fury(delta: float) -> void:
	_fury = minf(FURY_HITS, _fury + FURY_HITS * delta)
	var hits := minf(floorf(_fury), Combat.shocked_hits)
	Combat.shocked_hits = 0
	if hits <= 0.0 or not on(&"raio/furia"):
		return
	_fury -= hits
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - hits * FURY_STEP)


func _process(delta: float) -> void:
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
	_feed_fury(delta)
	if _slow_left > 0.0:
		player.break_rest()  # o feixe ainda está saindo
		_slow_left -= delta
		if _slow_left <= 0.0:
			player.move_mult = 1.0
	if _claimed.keys().any(func(action: StringName) -> bool: return Input.is_action_just_pressed(action)):
		return
	for slot: StringName in SLOTS:
		if Input.is_action_just_pressed(ACTIONS[slot]):
			try_cast(slot)
