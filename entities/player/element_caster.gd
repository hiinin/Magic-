class_name ElementCaster
extends Node
## Os elementos do mago: quais estão ligados, o ataque básico, as habilidades
## (Q, E, R) com recarga, o efeito no dash e os atributos que mudam. Com dois
## elementos os golpes são outros: os da fusão. Filho do Player.
##
## Área: todo golpe pega o tamanho em area_of(id) na hora de sair e usa esse
## mesmo número no dano e no desenho. Uma melhoria futura só precisa mexer em
## Player.spell_area (tudo) ou em area_bonus[id] (um golpe só).

const Sfx := preload("res://systems/audio/sfx.gd")

signal changed
signal message(text: String)
signal casted(id: StringName)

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
## O corpo se arma por este tempo antes de a magia sair (Q e E; suprema R).
const WINDUP := 0.12
const WINDUP_ULTIMATE := 0.22

var player: Player
var elements: Array[StringName] = []

## Área a mais de um golpe só: 0.3 = 30% maior, por cima da área geral.
var area_bonus := {}

## Ação que manda na tecla agora (o portão): se ela foi apertada, nada de magia.
var busy_action := &""

var _cooldowns := {}
var _shot := 0         # ataques já feitos com estes elementos
var _orbit: OrbitShards
var _slow_left := 0.0
var _change: Node3D    # efeitos da última troca de elementos


func is_pure() -> bool:
	return elements.size() == 1


## Tamanho da área de um golpe (id da habilidade, ATTACK ou DASH). 1 = normal.
func area_of(id: StringName) -> float:
	return Combat.area_mult * (1.0 + area_bonus.get(id, 0.0))


func fusion() -> StringName:
	return Elements.fusion_of(elements[0], elements[1]) if elements.size() == 2 else &""


## Liga ou desliga um elemento. Falso se já há dois ligados.
func toggle(element: StringName) -> bool:
	var list := elements.duplicate()
	if element in list:
		list.erase(element)
	elif list.size() >= 2:
		message.emit("Só dá para ter 2 elementos: desligue um primeiro.")
		return false
	else:
		list.append(element)
	set_elements(list)
	return true


func set_elements(list: Array) -> void:
	var clean: Array[StringName] = []
	for id: StringName in list:
		if id in Elements.ORDER and not id in clean and clean.size() < 2:
			clean.append(id)
	if clean == elements:
		return
	elements = clean
	_cooldowns.clear()
	_shot = 0
	_apply()
	_transform_fx()
	changed.emit()


func _apply() -> void:
	var pure := is_pure()
	Combat.damage_mult = Elements.PURE_DAMAGE if pure else 1.0
	Combat.burn_cap = 10 if pure and elements[0] == Elements.FOGO else 5
	Combat.freeze_time = 3.0 if pure and elements[0] == Elements.GELO else 2.0
	Combat.fusion = fusion()

	refresh_stats()
	player.set_trail_colors(elements)
	player.model.set_elements(elements)

	var frost := pure and elements[0] == Elements.GELO
	if frost and _orbit == null:
		_orbit = OrbitShards.new()
		player.add_child(_orbit)
	elif not frost and _orbit:
		_orbit.queue_free()
		_orbit = null


## Velocidade, dash e ataque: o elemento dá a base e a árvore básica soma.
func refresh_stats() -> void:
	var talents := player.talents
	var conductor := is_pure() and elements[0] == Elements.RAIO
	player.speed = player.base_speed * (1.18 if conductor else 1.0) * talents.speed_mult()
	player.dash_cooldown = talents.dash_cooldown(1.0 if conductor else player.base_dash_cooldown)
	player.attack_interval = attack_interval() / talents.rate_mult()
	player.reach_mult = talents.reach_mult()
	player.attack_range = player.base_attack_range * player.reach_mult


## Tempo entre ataques conforme os elementos.
func attack_interval() -> float:
	if elements.is_empty():
		return player.base_attack_interval
	match fusion():
		Elements.PLASMA: return 0.34
		Elements.VAPOR: return 0.2
		Elements.TORMENTA: return 0.42
	match elements[0]:
		Elements.FOGO: return 0.42
		Elements.RAIO: return 0.26
		_: return 0.35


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
			Elements.GELO: SheetFx.many(world, &"gelo_cristal_p", half, {time = 0.25})
			Elements.RAIO:
				SheetFx.play(world, &"raio_queda", pos, {bias = 0.6})
				for p in half:
					SheetFx.play(world, &"raio_estalo", p + Vector3.UP * 0.4, {stand = 0.0, delay = randf() * 0.12})
	if elements.size() == 2:
		SheetFx.play(world, StringName(String(last) + "_explosao_p"), pos,
				{delay = 0.14, bias = -0.3}.merged(ElementFx.STEAM if last == Elements.VAPOR else {}))
	ElementFx.shockwave(world, pos, 1.6, last, 0.4)
	# espera a árvore fechar, junto com o desenho
	ElementFx.after(world, 0.01, func() -> void: Sfx.play(StringName("transforma/" + last)))
	ElementFx.light(world, pos + Vector3.UP * 1.2, Elements.color(last), 6.0, 6.0, 0.6)
	PixelCamera.shake(2.0, 0.2)


# ---------------------------------------------------------------- ataque

## Nome do ataque básico de agora (para a barra e a árvore).
func attack_name() -> String:
	if elements.is_empty():
		return "Mana"
	if is_pure():
		return Elements.NODES[elements[0]][6].name
	return Elements.FUSIONS[fusion()].attack.name


## Ataque básico com elemento. Devolve o projétil, ou null para os que não
## são projétil (raio, sopro de vapor, disco). `power` multiplica o dano (tiro
## forte ou segundo tiro) e `gesture` = o corpo faz o golpe.
func basic_attack(dir: Vector3, power := 1.0, gesture := true) -> ManaBolt:
	var world: Node3D = player.get_parent()
	var origin := ElementFx.on_floor(player.global_position)
	var area := area_of(ATTACK) * (Player.MageTalents.STRONG_AREA if power > 1.0 else 1.0)
	var pure := is_pure()
	var shot := _shot
	_shot += 1
	if gesture:
		player.model.cast(-1 if pure else 0)  # na fusão os dois cajados batem juntos
	Sfx.play(StringName("ataque/" + (elements[0] if pure else fusion())), 0.0 if gesture else -5.0, 1.0 if gesture else 1.12)

	match fusion():
		Elements.PLASMA:
			var orb := PlasmaSpells.attack(world, player.model, origin, player.attack_height, dir,
					player.attack_range, shot, area, power)
			orb.exclude.append(player.get_rid())
			world.add_child(orb)
			return orb
		Elements.VAPOR:
			SteamSpells.attack(world, player, dir, shot, area, power)
			return null
		Elements.TORMENTA:
			TempestSpells.attack(world, player, dir, area, power)
			return null

	var element := elements[0]
	MagicFx.muzzle(world, origin + Vector3.UP * (player.attack_height + 0.15) + dir * 0.55, element)
	if element == Elements.RAIO:
		StormSpells.attack(world, player.model.staff_tip(), origin, dir, player.attack_range, 9.0 * power, 5, area)
		return null

	var bolt: ElementBolt
	for angle: float in ([0.0] if element == Elements.FOGO else [0.0, 0.2, -0.2]):
		bolt = ElementBolt.new()
		bolt.element = element
		bolt.mark = element
		bolt.direction = dir.rotated(Vector3.UP, angle)
		bolt.max_distance = player.attack_range
		if element == Elements.FOGO:
			bolt.speed = 12.0
			bolt.damage = roundi(14 * power)
			bolt.blast = 1.8 * area
			bolt.burning_ground = power >= 1.0
		else:
			bolt.speed = 18.0
			bolt.damage = roundi(10 * power)
			bolt.pierce = 2
			bolt.width = 0.35 * (area - 1.0)
		bolt.exclude.append(player.get_rid())
		bolt.position = world.to_local(origin + Vector3.UP * player.attack_height)
		world.add_child(bolt)
	return bolt


# ---------------------------------------------------------------- habilidades

## Id da habilidade de um espaço (&"q", &"e", &"r"), ou &"" se vazio.
func skill_id(slot: StringName) -> StringName:
	if elements.is_empty():
		return &""
	if is_pure():
		return StringName("%s_%s" % [elements[0], slot])
	# fusão: Q = a do primeiro elemento transformada, E = a do segundo
	match slot:
		&"q": return StringName("%s_%s" % [fusion(), elements[0]])
		&"e": return StringName("%s_%s" % [fusion(), elements[1]])
		_: return fusion()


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


func reset_cooldowns() -> void:
	_cooldowns.clear()


func try_cast(slot: StringName) -> bool:
	var id := skill_id(slot)
	if id == &"" or cooldown_left(id) > 0.0:
		Sfx.play(&"ui/negado", -6.0)
		return false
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
			FireSpells.meteor(world, player.aim_point(8.0), area)
		&"gelo_q": FrostSpells.spikes(world, center, dir, area)
		&"gelo_e": FrostSpells.blizzard(world, player.aim_point(8.0), area)
		&"gelo_r":
			FrostSpells.absolute_zero(world, center, area)
		&"raio_q": StormSpells.discharge(world, player.aim_point(8.0), area)
		&"raio_e": StormSpells.orb(world, center, dir, area)
		&"raio_r":
			StormSpells.judgment(world, center, area)
		&"plasma_raio": PlasmaSpells.ember_bolt(world, player.aim_point(8.0), area)
		&"plasma_fogo": PlasmaSpells.crown(world, center, area)
		&"plasma":
			PlasmaSpells.beam(world, player, area)
			_slow_left = 2.0
			player.move_mult = 0.4
		&"vapor_fogo": SteamSpells.scald(world, center, area)
		&"vapor_gelo": SteamSpells.boiling_spikes(world, center, dir, area)
		&"vapor":
			SteamSpells.geysers(world, player.aim_point(8.0), area)
		&"tormenta_gelo": TempestSpells.cage(world, player.aim_point(8.0), area)
		&"tormenta_raio": TempestSpells.frozen_thunder(world, player.aim_point(8.0), area)
		&"tormenta":
			TempestSpells.vortex(world, center, dir, area)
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


## O dash deixa o rastro do elemento, ou o da fusão.
func dash_finished(from: Vector3, to: Vector3) -> void:
	if elements.is_empty():
		return
	var world := player.get_parent()
	var area := area_of(DASH)
	match elements[0] if is_pure() else fusion():
		Elements.FOGO: FireSpells.dash_trail(world, from, to, area)
		Elements.GELO: FrostSpells.dash_trail(world, from, to, area)
		Elements.RAIO: StormSpells.dash_trail(world, from, to, area)
		Elements.PLASMA: PlasmaSpells.dash_trail(world, from, to, area)
		Elements.VAPOR: SteamSpells.dash_trail(world, from, to, area)
		Elements.TORMENTA: TempestSpells.dash_trail(world, from, to, area)


func _process(delta: float) -> void:
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			player.move_mult = 1.0
	if busy_action != &"" and Input.is_action_just_pressed(busy_action):
		return
	for slot: StringName in SLOTS:
		if Input.is_action_just_pressed(ACTIONS[slot]):
			try_cast(slot)
