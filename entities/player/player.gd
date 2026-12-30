class_name Player
extends CharacterBody3D
## O mago controlado pelo jogador: anda nas 8 direções (teclado ou controle),
## vira suavemente para onde está indo, dá dash e anima o modelo 3D.
##
## O movimento roda em _process (a cada quadro da tela) para ficar liso em
## monitores de 144 Hz ou mais; move_and_slide() usa o delta do quadro.

@export var speed := 4.2
@export var acceleration := 30.0
@export var friction := 38.0
@export var turn_speed := 14.0

@export_group("Vida")
## Vida cheia. Nada fere o mago ainda; a barra já mostra `health`.
@export var max_health := 100

@export_group("Mana")
## Mana cheia. Só as habilidades (Q, E e R) gastam; quanto cada uma custa está em
## constellations.gd (MANA).
@export var max_mana := 100.0
## Para ela voltar, o mago fica este tempo sem atacar nem usar habilidade...
@export var mana_rest := 1.0
## ...e aí a barra vazia leva este tempo para encher.
@export var mana_refill := 0.45

@export_group("Dash")
## Distância percorrida no dash, em blocos.
@export var dash_distance := 3.2
## Quanto tempo o dash leva para percorrer essa distância.
@export var dash_time := 0.18
## Tempo invulnerável, contado do início do dash. Referência: no Enter the
## Gungeon o rolamento dura ~0,7 s e só a primeira metade (~0,35 s) protege.
@export var dash_iframes := 0.35
## Espera entre um dash e outro, contada do início do dash. Quando acaba, o
## mago brilha na cor do rastro para avisar que o dash voltou.
@export var dash_cooldown := 1.5
## Rastro: de quanto em quanto tempo deixa uma silhueta para trás...
@export var trail_interval := 0.035
## ...e quanto tempo cada silhueta leva para sumir.
@export var trail_life := 0.22

@export_group("Ataque básico")
## Dano de cada disparo.
@export var attack_damage := 10
## Alcance em blocos. Em 1080p a tela mostra ~20 blocos de largura, então 9
## é quase metade da tela (média distância).
@export var attack_range := 9.0
## Velocidade do projétil (blocos por segundo).
@export var attack_speed := 15.0
## Tempo entre um disparo e outro (segurar o botão atira sem parar).
@export var attack_interval := 0.35
## Altura em que o projétil voa.
@export var attack_height := 0.9

@export_group("Habilidades")
## Área de todas as magias: 1 = normal, 1.5 = 50% maior. Aumenta o alcance do
## dano e o desenho juntos. É aqui que uma futura melhoria de área mexe.
@export_range(0.5, 3.0, 0.05) var spell_area := 1.0:
	set(value):
		spell_area = clampf(value, 0.1, 5.0)
		Combat.area_mult = spell_area

## O dash recarregou e pode ser usado de novo.
signal dash_recharged
## Saiu um ataque básico (raio, sopro e disco não são projétil: bolt = null).
signal attacked(bolt: ManaBolt)
## A mana voltou inteira.
signal mana_filled

const GHOST_SHADER := preload("res://shaders/dash_ghost.gdshader")
const MageTalents := preload("res://systems/talents/mage_talents.gd")
const Sfx := preload("res://systems/audio/sfx.gd")
## Grupo das silhuetas do rastro (para achar todas, por exemplo nos testes).
const TRAIL_GROUP := &"dash_trail"
## Velocidade enquanto finca o pé (parte da normal).
const PLANT_SPEED := 0.35
## Quem fica a até tanto do mago deixa de trombar com ele enquanto ele atravessa os inimigos.
const PASS_REACH := 2.5
## Altura do salto do Cometa, em blocos.
const HOP := 1.1

@onready var model: MageModel = $Mage

## Vida agora, de 0 a max_health.
var health := 0:
	set(value):
		health = clampi(value, 0, max_health)
## Mana agora, de 0 a max_mana.
var mana := 0.0:
	set(value):
		mana = clampf(value, 0.0, max_mana)
var _rested := 0.0      # há quanto tempo não ataca nem usa habilidade

var _dash_left := 0.0
var _dash_dir := Vector3.FORWARD
var _iframes_left := 0.0
var _cooldown_left := 0.0
var _dashes := 1        # dashes guardados
var _since_dash := 10.0 # segundos desde o começo do último dash
var _free_dash := false # este dash não gastou a recarga
var _trail_timer := 0.0
var _ghost_mats: Array[ShaderMaterial] = []
var _puff: CPUParticles3D
var _sparkle: CPUParticles3D

## Elementos, habilidades e recargas.
var caster: ElementCaster
## Árvore básica: velocidade, dash e tiro.
var talents := MageTalents.new()
## Valores sem elemento nem árvore (os dois mudam os de cima).
var base_speed := 0.0
var base_dash_cooldown := 0.0
var base_attack_interval := 0.0
var base_attack_range := 0.0
var base_max_health := 0
var base_max_mana := 0.0
## Alcance a mais do ataque, para os golpes que não usam attack_range.
var reach_mult := 1.0
## Multiplica a velocidade (conjurando um feixe, anda devagar).
var move_mult := 1.0
var _plant_left := 0.0  # descarregando uma magia, o mago finca o pé
var _dash_from := Vector3.ZERO
var _trail_colors: Array[Color] = []
var _trail_count := 0

var _attack_cd := 0.0
var _attack_buffer := 0.0
var _hastened := false  # o próximo ataque já foi adiantado
var _shots := 0         # ataques até o Quinto Tiro
var _passing := {}      # quem o mago está atravessando
var _touched := {}      # quem ele já tocou neste dash
var _pass_left := 0.0   # por quanto tempo ainda atravessa todos depois do dash
var _aim_yaw := 0.0
var _aim_face_left := 0.0
var _aim_with_pad := false
## Se não for null, mira neste ponto em vez do mouse/controle (para testes).
var aim_target_override: Variant = null


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	health = max_health
	mana = max_mana
	model.footsteps = true
	_puff = _make_puff()
	add_child(_puff)
	_sparkle = _make_sparkle()
	add_child(_sparkle)
	Combat.area_mult = spell_area
	base_speed = speed
	base_dash_cooldown = dash_cooldown
	base_attack_interval = attack_interval
	base_attack_range = attack_range
	base_max_health = max_health
	base_max_mana = max_mana
	caster = ElementCaster.new()
	caster.name = "Elements"
	caster.player = self
	add_child(caster)
	talents.changed.connect(caster.refresh_stats)
	_warm_up_shaders()


## Desenha por um instante, invisíveis (fade 0), uma silhueta do rastro e as
## peças da magia: os shaders compilam já aqui e o primeiro dash/ataque não
## engasga.
func _warm_up_shaders() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("fade", 0.0)
	var warm := model.make_silhouette(mat)
	add_child(warm)
	var ring := ShaderMaterial.new()
	ring.shader = ElementFx.RING
	for flat: ShaderMaterial in [ElementFx.flat_material(Color.WHITE), ring]:
		flat.set_shader_parameter("fade", 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = QuadMesh.new()
		mi.material_override = flat
		mi.position = Vector3.UP
		warm.add_child(mi)
	# as pegadas, a fita de gelo e as chamas dos magos (invisíveis: menores que um pixel)
	for path: String in ["fx_footprint", "fx_ice_trail", "fx_flame"]:
		var mark := ShaderMaterial.new()
		mark.shader = load("res://shaders/%s.gdshader" % path)
		var speck := MeshInstance3D.new()
		speck.mesh = QuadMesh.new()
		speck.material_override = mark
		speck.scale = Vector3.ONE * 0.002
		speck.position = Vector3.UP
		warm.add_child(speck)
	var floor_mark := ElementFx.ground(warm, Vector3.ZERO, 0.2, 0, Color.WHITE, Color.WHITE, 0.0)
	(floor_mark.material_override as ShaderMaterial).set_shader_parameter("fade", 0.0)
	# folhas animadas e brilho dos arcos (invisíveis: opacidade zero)
	SheetFx.attach(warm, &"mana_bola", Vector3.UP, {opacity = 0.0})
	LightningArc.spawn(warm, global_position, global_position + Vector3.UP, &"mana", 0.02, 0.1).scale = Vector3.ONE * 0.01
	var specks := ElementFx.particles([Color(0, 0, 0, 0), Color(0, 0, 0, 0)], 2, 0.2, 0.05)
	specks.position = Vector3.UP
	warm.add_child(specks)
	specks.emitting = true
	get_tree().create_timer(0.3).timeout.connect(warm.queue_free)


func _input(event: InputEvent) -> void:
	# mira pelo mouse ou pelo analógico direito, o que foi usado por último
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_aim_with_pad = false
	elif event is InputEventJoypadMotion:
		var axis := (event as InputEventJoypadMotion).axis
		if (axis == JOY_AXIS_RIGHT_X or axis == JOY_AXIS_RIGHT_Y) and absf(event.axis_value) > 0.35:
			_aim_with_pad = true
	elif event is InputEventJoypadButton:
		_aim_with_pad = true


## Direção (no chão) para onde o ataque vai: mouse, analógico direito ou,
## sem nenhum dos dois, para onde o mago está olhando.
func aim_direction() -> Vector3:
	var target: Variant = aim_target_override
	if target == null and not _aim_with_pad and PixelView.current:
		target = PixelView.current.mouse_to_world(attack_height)
	if target != null:
		var d: Vector3 = target - global_position
		d.y = 0.0
		if d.length() > 0.05:
			return d.normalized()
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.35:
		return Vector3(stick.x, 0.0, stick.y).normalized()
	var yaw := model.rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw))


## Verdadeiro durante a janela de invulnerabilidade do dash. O sistema de
## dano (quando existir) deve ignorar golpes enquanto isso for verdade.
func is_invulnerable() -> bool:
	return _iframes_left > 0.0


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_dash_ready() -> bool:
	return _dashes > 0 and not is_dashing()


func _process(delta: float) -> void:
	_iframes_left = maxf(0.0, _iframes_left - delta)
	_plant_left = maxf(0.0, _plant_left - delta)
	_pass_left = maxf(0.0, _pass_left - delta)
	_since_dash += delta
	_recover_mana(delta)
	_recharge_dash(delta)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if Input.is_action_just_pressed("dash") and is_dash_ready():
		_start_dash(input)
	if _passes():
		_open_way()

	if is_dashing():
		var step := minf(delta, _dash_left)
		_dash_left -= delta
		# no último quadro anda só o pedaço que falta (distância sempre igual)
		velocity = _dash_dir * (dash_distance / dash_time) * (step / maxf(delta, 0.0001))
		move_and_slide()
		_touch_passed()
		if caster.on(&"fogo/cometa"):  # um salto: o corpo passa por cima de todos
			model.position.y = sin(PI * maxf(0.0, _dash_left / dash_time)) * HOP
		if not is_dashing():
			velocity = _dash_dir * speed  # sai do dash já andando
			model.position.y = 0.0
			caster.dash_finished(_dash_from, global_position * Vector3(1, 0, 1))
			if _free_dash:
				_on_dash_recharged()
	else:
		var wish := Vector3(input.x, 0.0, input.y) * speed * move_mult * (PLANT_SPEED if _plant_left > 0.0 else 1.0)
		var rate := acceleration if input != Vector2.ZERO else friction
		velocity = velocity.move_toward(wish, rate * delta)
		move_and_slide()
		if _pass_left > 0.0:
			_touch_passed()
	global_position.y = 0.0
	if not _passes() and not _passing.is_empty():
		_release_passed()

	# ataque básico: funciona andando, parado e no meio do dash
	_update_attack(delta)

	# para onde o mago olha: logo depois de atacar, para o alvo; senão, para
	# onde está andando (no dash, a direção do dash)
	_aim_face_left = maxf(0.0, _aim_face_left - delta)
	if _aim_face_left > 0.0:
		model.rotation.y = lerp_angle(model.rotation.y, _aim_yaw, 1.0 - exp(-30.0 * delta))
	elif not is_dashing() and input.length() > 0.1:
		var yaw := atan2(input.x, input.y)
		model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-turn_speed * delta))

	model.dash = 1.0 - _dash_left / dash_time if is_dashing() else 0.0
	model.animate(delta, Vector2(velocity.x, velocity.z).length(), speed)

	if is_dashing():
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer += trail_interval
			_spawn_ghost()
	for m in _ghost_mats:
		m.set_shader_parameter("mage_pos", global_position)


func _update_attack(delta: float) -> void:
	_attack_cd -= delta
	_attack_buffer = maxf(0.0, _attack_buffer - delta)
	# um toque um pouco antes de liberar ainda conta (não "come" o clique)
	if Input.is_action_just_pressed("attack"):
		_attack_buffer = 0.15
	if _attack_cd > 0.0:
		return
	if Input.is_action_pressed("attack") or _attack_buffer > 0.0:
		_fire()
	else:
		_attack_cd = 0.0


## Adianta o próximo ataque: 0.2 = 20% da espera. Só uma vez por ataque.
func hasten(part: float) -> void:
	if not _hastened:
		_hastened = true
		_attack_cd -= attack_interval * part


## Devolve `seconds` da recarga do dash. Ele nunca volta antes de MIN_DASH_COOLDOWN desde o último.
func refund_dash(seconds: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = minf(_cooldown_left, maxf(_cooldown_left - seconds, MageTalents.MIN_DASH_COOLDOWN - _since_dash))


## Recarrega um dash de cada vez, até encher.
func _recharge_dash(delta: float) -> void:
	var most := talents.max_dashes()
	if _dashes >= most:
		_dashes = most
		_cooldown_left = 0.0
		return
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if caster.on(&"gelo/sopro") and caster.anyone_frozen():  # volta duas vezes mais rápido
		refund_dash(delta)
	if _cooldown_left <= 0.0:
		_dashes += 1
		if _dashes < most:
			_cooldown_left = dash_cooldown
		_on_dash_recharged()


## Muda a vida e a mana máximas. O que aumenta já vem cheio; ao diminuir, o que
## passa do novo máximo se perde.
func set_limits(life: int, most_mana: float) -> void:
	var more_life := maxi(0, life - max_health)
	var more_mana := maxf(0.0, most_mana - max_mana)
	max_health = life
	max_mana = most_mana
	health += more_life
	mana += more_mana


## Atacou ou usou habilidade: o descanso da mana recomeça.
func break_rest() -> void:
	_rested = 0.0


## Descansado, a mana volta inteira. Atacar no meio interrompe.
func _recover_mana(delta: float) -> void:
	if mana >= max_mana:
		return
	_rested += delta
	if _rested < mana_rest:
		return
	mana += max_mana / mana_refill * delta
	if mana >= max_mana:
		mana_filled.emit()


## Um ataque na direção da mira (a árvore básica pode somar um segundo tiro).
func _fire() -> void:
	break_rest()
	var dir := aim_direction()
	# o que passou da hora neste quadro conta: a cadência é a mesma em qualquer FPS
	_attack_cd = maxf(_attack_cd, -attack_interval * 0.5) + attack_interval
	_attack_buffer = 0.0
	_hastened = false
	_aim_yaw = atan2(dir.x, dir.z)
	_aim_face_left = 0.35
	model.rotation.y = _aim_yaw  # vira na hora: o disparo sai do lado certo
	var look := caster.attack_id()
	var cone := look == Elements.VAPOR
	if not cone:  # a chama é contínua: tremeria sem parar
		PixelCamera.push(dir, 1.6)

	var power := 1.0
	if talents.has(MageTalents.QUINTO):
		_shots += 1
		if _shots >= 5:
			_shots = 0
			power = MageTalents.STRONG_SHOT
			PixelCamera.push(dir, 4.0)
			ElementFx.shockwave(get_parent(), global_position, 1.0, look, 0.25)
			Sfx.play(&"ataque/forte")
	_shoot(dir, power)
	if talents.has(MageTalents.TIRO_DUPLO):
		var second := -dir if cone else dir
		ElementFx.after(self, MageTalents.SECOND_DELAY, func() -> void:
			_shoot(second, power * MageTalents.SECOND_SHOT, false))
	if caster.lucky(ElementCaster.ATTACK):  # um golpe a mais, de graça
		ElementFx.after(self, ElementCaster.EXTRA_SHOT, func() -> void: _shoot(dir, 1.0, false))


## Um tiro. `power` multiplica o dano; `gesture` = o mago faz o golpe.
func _shoot(dir: Vector3, power := 1.0, gesture := true) -> void:
	if not caster.elements.is_empty():
		attacked.emit(caster.basic_attack(dir, power, gesture))
		return
	if gesture:
		model.cast()
	Sfx.play(&"ataque/mana", 0.0 if gesture else -5.0, 1.0 if gesture else 1.12)

	var bolt := ManaBolt.new()
	bolt.direction = dir
	bolt.speed = attack_speed
	bolt.max_distance = attack_range
	bolt.damage = roundi(attack_damage * power)
	bolt.exclude.append(get_rid())
	# sai do centro do mago (o alcance conta daqui); o corpo dele esconde o
	# primeiro instante
	bolt.position = get_parent().to_local(global_position + Vector3.UP * attack_height)
	get_parent().add_child(bolt)
	MagicFx.muzzle(get_parent(), global_position + Vector3.UP * (attack_height + 0.15) + dir * 0.55)
	attacked.emit(bolt)


## Finca o pé por `time` segundos (anda devagar). O dash continua livre.
func plant(time: float) -> void:
	_plant_left = maxf(_plant_left, time)


## Vira o mago na hora para `dir` (habilidades).
func face_aim(dir: Vector3) -> void:
	_aim_yaw = atan2(dir.x, dir.z)
	_aim_face_left = 0.45
	model.rotation.y = _aim_yaw


## Ponto no chão onde as habilidades mirando caem (no máximo a `reach`).
func aim_point(reach: float) -> Vector3:
	var target: Variant = aim_target_override
	if target == null and not _aim_with_pad and PixelView.current:
		target = PixelView.current.mouse_to_world(0.0)
	if target == null:
		target = global_position + aim_direction() * 5.0
	var d: Vector3 = target - global_position
	d.y = 0.0
	return global_position * Vector3(1, 0, 1) + d.limit_length(reach)


## Rastro do dash na cor dos elementos (duas cores alternadas na fusão).
func set_trail_colors(elements: Array) -> void:
	_trail_colors.clear()
	var spark := Color(0.85, 0.97, 1.0)
	var old := Color(0.22, 0.36, 0.92)
	for element: StringName in elements:
		_trail_colors.append(Elements.color(element, "core"))
		_trail_colors.append(Elements.color(element))
	if not elements.is_empty():
		spark = Elements.color(elements[0], "core")
		old = Elements.color(elements[-1])
	var grad: Gradient = _sparkle.color_ramp
	grad.set_color(0, spark)
	grad.set_color(1, old)


## Deixa uma silhueta brilhante parada onde o mago está; ela some sozinha.
func _spawn_ghost() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("mage_pos", global_position)
	if not _trail_colors.is_empty():
		var i := (_trail_count % (_trail_colors.size() / 2)) * 2
		mat.set_shader_parameter("color_new", _trail_colors[i])
		mat.set_shader_parameter("color_old", _trail_colors[i + 1])
	_trail_count += 1
	var ghost := model.make_silhouette(mat)
	ghost.add_to_group(TRAIL_GROUP)
	get_parent().add_child(ghost)
	ghost.global_transform = model.global_transform
	_ghost_mats.append(mat)
	var tw := ghost.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, trail_life)
	tw.tween_callback(func() -> void:
		_ghost_mats.erase(mat)
		ghost.queue_free())


func _start_dash(input: Vector2) -> void:
	if input.length() > 0.1:
		_dash_dir = Vector3(input.x, 0.0, input.y).normalized()
	else:
		# parado: vai para onde o mago está olhando
		var yaw := model.rotation.y
		_dash_dir = Vector3(sin(yaw), 0.0, cos(yaw))
	model.rotation.y = atan2(_dash_dir.x, _dash_dir.z)
	_dash_from = global_position * Vector3(1, 0, 1)
	_dash_left = dash_time
	_iframes_left = dash_iframes
	_since_dash = 0.0
	_pass_left = 0.0
	_touched.clear()
	caster.dash_started()
	_free_dash = caster.lucky(ElementCaster.DASH)
	if not _free_dash:
		if _cooldown_left <= 0.0:  # com um já recarregando, o tempo dele continua
			_cooldown_left = dash_cooldown
		_dashes -= 1
	_trail_timer = 0.0
	_puff.global_position = global_position + Vector3.UP * 0.08
	_puff.direction = -_dash_dir + Vector3.UP * 0.4
	_puff.restart()
	Sfx.play(StringName("dash/" + model.kind))


## O mago atravessa os inimigos agora? No dash, com o Passo Fantasma ou uma estrela que deixe.
func _passes() -> bool:
	return _pass_left > 0.0 or is_dashing() and (talents.has(MageTalents.FANTASMA) or caster.dash_passes())


## Continua atravessando todos por mais `time` segundos (Forma de Raio).
func pass_through(time: float) -> void:
	_pass_left = time


## Quem está por perto deixa de trombar com o mago.
func _open_way() -> void:
	for t: Node3D in Combat.in_radius(self, global_position, PASS_REACH):
		if t is PhysicsBody3D and not _passing.has(t):
			_passing[t] = true
			add_collision_exception_with(t)


## O que acontece, uma vez por dash, com quem o mago atravessa.
func _touch_passed() -> void:
	if _passing.is_empty():
		return
	for t: Node3D in Combat.in_radius(self, global_position, 0.5):
		if not _passing.has(t) or _touched.has(t):
			continue
		_touched[t] = true
		if talents.has(MageTalents.FANTASMA) and is_dashing():
			Combat.hit(t, MageTalents.GHOST_DAMAGE, &"" if caster.elements.is_empty() else caster.elements[0], _dash_dir)
			MagicFx.impact(get_parent(), t.global_position + Vector3.UP * 0.8)
		caster.dash_through(t, _dash_dir)


## Volta a trombar com quem ficou para trás (se o dash parou em cima de
## alguém, só depois de o mago sair de dentro dele).
func _release_passed() -> void:
	for t: Variant in _passing.keys():
		if not is_instance_valid(t):
			_passing.erase(t)
		elif Combat.flat_distance(t.global_position, global_position) > 0.7:
			remove_collision_exception_with(t)
			_passing.erase(t)


## Dash de volta: o mago brilha e solta faíscas, na cor do rastro.
func _on_dash_recharged() -> void:
	model.flash_ready()
	_sparkle.restart()
	Sfx.play(&"dash/pronto")
	dash_recharged.emit()


## Faíscas azul-claras subindo em volta do mago (aviso de "dash pronto").
## Seguem o mago (local_coords) para não ficarem para trás se ele andar.
func _make_sparkle() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "DashReadySparkle"
	p.emitting = false
	p.one_shot = true
	p.local_coords = true
	p.position = Vector3(0.0, 0.45, 0.0)
	p.amount = 12
	p.lifetime = 0.55
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.48
	p.emission_ring_inner_radius = 0.38
	p.emission_ring_height = 0.8
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.9
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.gravity = Vector3.ZERO
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.6, 0.8))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.97, 1.0))
	grad.set_color(1, Color(0.22, 0.36, 0.92))
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	p.mesh = quad
	return p


## Nuvenzinha de poeira que sai dos pés quando o dash começa.
func _make_puff() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "DashPuff"
	p.emitting = false
	p.one_shot = true
	p.amount = 18
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.local_coords = false
	p.spread = 55.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.damping_min = 5.0
	p.damping_max = 7.0
	p.gravity = Vector3(0.0, 0.6, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.16
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color("b08a68")
	quad.material = mat
	p.mesh = quad
	return p
