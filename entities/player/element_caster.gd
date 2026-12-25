class_name ElementCaster
extends Node
## Os elementos do mago: quais estão ligados, o ataque básico de cada um, as
## habilidades (Q, E, R) com recarga, o efeito no dash e os atributos que
## mudam. Filho do Player.

signal changed
signal message(text: String)
signal casted(id: StringName)

const SLOTS: Array[StringName] = [&"q", &"e", &"r"]
const ACTIONS := {&"q": &"skill_q", &"e": &"skill_e", &"r": &"ultimate"}
const TOGGLES := {&"element_1": Elements.RAIO, &"element_2": Elements.FOGO, &"element_3": Elements.GELO}

var player: Player
var elements: Array[StringName] = []

var _cooldowns := {}
var _hand := -1        # próxima mão na fusão
var _orbit: OrbitShards
var _slow_left := 0.0


func is_pure() -> bool:
	return elements.size() == 1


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
	_hand = -1
	_apply()
	_transform_fx()
	changed.emit()


func _apply() -> void:
	var pure := is_pure()
	Combat.damage_mult = Elements.PURE_DAMAGE if pure else 1.0
	Combat.burn_cap = 10 if pure and elements[0] == Elements.FOGO else 5
	Combat.freeze_time = 3.0 if pure and elements[0] == Elements.GELO else 2.0
	Combat.fusion = fusion()

	var conductor := pure and elements[0] == Elements.RAIO
	player.speed = player.base_speed * (1.18 if conductor else 1.0)
	player.dash_cooldown = 1.0 if conductor else player.base_dash_cooldown
	player.attack_interval = attack_interval()
	player.set_trail_colors(elements)
	player.model.set_elements(elements)

	var frost := pure and elements[0] == Elements.GELO
	if frost and _orbit == null:
		_orbit = OrbitShards.new()
		player.add_child(_orbit)
	elif not frost and _orbit:
		_orbit.queue_free()
		_orbit = null


## Tempo entre ataques conforme os elementos.
func attack_interval() -> float:
	if elements.is_empty():
		return player.base_attack_interval
	if elements.size() == 2:
		return 0.27
	match elements[0]:
		Elements.FOGO: return 0.42
		Elements.RAIO: return 0.26
		_: return 0.35


## Explosão de transformação em volta do mago.
func _transform_fx() -> void:
	var world := player.get_parent()
	var pos := player.global_position * Vector3(1, 0, 1)
	var ids: Array = [&"mana"] if elements.is_empty() else elements.duplicate()
	if elements.size() == 2:
		ids.append(fusion())
	for i in ids.size():
		var id: StringName = ids[i]
		var column := ElementFx.particles([Elements.color(id, "core"), Elements.color(id),
				Color(Elements.color(id, "dark"), 0.0)], 34, 0.7, 0.18, ElementFx.Shape.DIAMOND, 1.7)
		column.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		column.emission_ring_axis = Vector3.UP
		column.emission_ring_radius = 0.55 + i * 0.12
		column.emission_ring_inner_radius = 0.35
		column.emission_ring_height = 0.2
		column.direction = Vector3.UP
		column.spread = 4.0
		column.initial_velocity_min = 2.0
		column.initial_velocity_max = 5.5
		column.explosiveness = 0.6
		column.local_coords = false
		ElementFx.shrink(column, 1.0, 0.1)
		ElementFx.puff(world, pos + Vector3.UP * 0.15, column)
		ElementFx.shockwave(world, pos, 1.3 + i * 0.6, id, 0.35 + i * 0.08)
	ElementFx.light(world, pos + Vector3.UP * 1.2, Elements.color(ids[-1]), 6.0, 6.0, 0.6)
	PixelCamera.shake(2.0, 0.2)


# ---------------------------------------------------------------- ataque

## Ataque básico com elemento. Devolve o projétil, ou null (raio).
func basic_attack(dir: Vector3) -> ManaBolt:
	var hand := -1
	var element := elements[0]
	if elements.size() == 2:
		# na fusão os cajados alternam
		hand = _hand
		element = elements[0] if hand < 0 else elements[1]
		_hand = -_hand
	var pure := is_pure()
	player.model.cast(hand)
	var world: Node3D = player.get_parent()
	var origin := player.global_position * Vector3(1, 0, 1)
	var muzzle := origin + Vector3.UP * (player.attack_height + 0.15) + dir * 0.55
	MagicFx.burst(world, muzzle, 0.55, 0.14, 4, Elements.color(element, "core"), Elements.color(element))
	ElementFx.light(world, muzzle, Elements.color(element), 2.0, 3.0, 0.15)

	if element == Elements.RAIO:
		StormSpells.attack(world, player.model.staff_tip(hand), origin, dir, player.attack_range,
				9.0, 5 if pure else 2)
		return null

	var bolt: ElementBolt
	var angles := [0.0]
	if element == Elements.GELO and pure:
		angles = [0.0, 0.2, -0.2]
	for angle: float in angles:
		bolt = ElementBolt.new()
		bolt.element = element
		bolt.direction = dir.rotated(Vector3.UP, angle)
		bolt.max_distance = player.attack_range
		if element == Elements.FOGO:
			bolt.speed = 12.0
			bolt.damage = 14
			bolt.blast = 1.8 if pure else 1.1
			bolt.burning_ground = pure
		else:
			bolt.speed = 18.0
			bolt.damage = 10
		bolt.exclude.append(player.get_rid())
		bolt.position = world.to_local(origin + Vector3.UP * player.attack_height)
		world.add_child(bolt)
	return bolt


# ---------------------------------------------------------------- habilidades

## Id da habilidade de um espaço (&"q", &"e", &"r"), ou &"" se vazio.
func skill_id(slot: StringName) -> StringName:
	if elements.is_empty():
		return &""
	var first := String(elements[0])
	match slot:
		&"q":
			return StringName(first + "_q")
		&"e":
			return StringName(first + "_e") if is_pure() else StringName(String(elements[1]) + "_q")
		_:
			return StringName(first + "_r") if is_pure() else fusion()


func skill_name(id: StringName) -> String:
	if id in Elements.FUSIONS:
		return Elements.FUSIONS[id].skill.name
	var parts := String(id).split("_")
	if parts.size() != 2:
		return ""
	var index: int = {"q": 2, "e": 5, "r": 7}[parts[1]]
	return Elements.NODES[StringName(parts[0])][index].name


func cooldown_left(id: StringName) -> float:
	return _cooldowns.get(id, 0.0)


func reset_cooldowns() -> void:
	_cooldowns.clear()


func try_cast(slot: StringName) -> bool:
	var id := skill_id(slot)
	if id == &"" or cooldown_left(id) > 0.0:
		return false
	_cooldowns[id] = Elements.COOLDOWNS[id]
	_cast(id)
	casted.emit(id)
	return true


func _cast(id: StringName) -> void:
	var world: Node3D = player.get_parent()
	var center := player.global_position * Vector3(1, 0, 1)
	var dir := player.aim_direction()
	player.face_aim(dir)
	var channel := 0.35
	match id:
		&"fogo_q": FireSpells.nova(world, center)
		&"fogo_e": FireSpells.wall(world, player.aim_point(7.0), dir)
		&"fogo_r":
			FireSpells.meteor(world, player.aim_point(8.0))
			channel = 1.0
		&"gelo_q": FrostSpells.spikes(world, center, dir)
		&"gelo_e": FrostSpells.blizzard(world, player.aim_point(8.0))
		&"gelo_r":
			FrostSpells.absolute_zero(world, center)
			channel = 1.4
		&"raio_q": StormSpells.discharge(world, player.aim_point(8.0))
		&"raio_e": StormSpells.orb(world, center, dir)
		&"raio_r":
			StormSpells.judgment(world, center)
			channel = 2.2
		Elements.VAPOR:
			FusionSpells.geysers(world, player.aim_point(8.0))
			channel = 0.9
		Elements.PLASMA:
			FusionSpells.plasma_beam(world, player)
			channel = 0.0
			_slow_left = 2.0
			player.move_mult = 0.4
		Elements.TORMENTA:
			FusionSpells.vortex(world, center, dir)
			channel = 0.6
	if channel > 0.0:
		player.model.channel(channel)
	# brilho no chão de quem conjurou
	var tint := fusion() if id == fusion() else StringName(String(id).split("_")[0])
	ElementFx.shockwave(world, center, 1.0, tint, 0.25)


## O dash deixa o rastro de cada elemento ligado.
func dash_finished(from: Vector3, to: Vector3) -> void:
	var world := player.get_parent()
	for element: StringName in elements:
		match element:
			Elements.FOGO: FireSpells.dash_trail(world, from, to)
			Elements.GELO: FrostSpells.dash_trail(world, from, to)
			Elements.RAIO: StormSpells.dash_trail(world, from, to)


func _process(delta: float) -> void:
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			player.move_mult = 1.0
	for action: StringName in TOGGLES:
		if Input.is_action_just_pressed(action):
			toggle(TOGGLES[action])
	for slot: StringName in SLOTS:
		if Input.is_action_just_pressed(ACTIONS[slot]):
			try_cast(slot)
