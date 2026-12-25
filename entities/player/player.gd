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

## O dash recarregou e pode ser usado de novo.
signal dash_recharged

const GHOST_SHADER := preload("res://shaders/dash_ghost.gdshader")
## Grupo das silhuetas do rastro (para achar todas, por exemplo nos testes).
const TRAIL_GROUP := &"dash_trail"

@onready var model: MageModel = $Mage

var _dash_left := 0.0
var _dash_dir := Vector3.FORWARD
var _iframes_left := 0.0
var _cooldown_left := 0.0
var _trail_timer := 0.0
var _ghost_mats: Array[ShaderMaterial] = []
var _puff: CPUParticles3D
var _sparkle: CPUParticles3D


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_puff = _make_puff()
	add_child(_puff)
	_sparkle = _make_sparkle()
	add_child(_sparkle)
	_warm_up_trail()


## Desenha uma silhueta invisível (fade 0) por um instante ao começar, para
## o shader do rastro compilar já aqui e o primeiro dash não engasgar.
func _warm_up_trail() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("fade", 0.0)
	var warm := model.make_silhouette(mat)
	add_child(warm)
	get_tree().create_timer(0.3).timeout.connect(warm.queue_free)


## Verdadeiro durante a janela de invulnerabilidade do dash. O sistema de
## dano (quando existir) deve ignorar golpes enquanto isso for verdade.
func is_invulnerable() -> bool:
	return _iframes_left > 0.0


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_dash_ready() -> bool:
	return _cooldown_left <= 0.0 and not is_dashing()


func _process(delta: float) -> void:
	_iframes_left = maxf(0.0, _iframes_left - delta)
	var was_cooling := _cooldown_left > 0.0
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if was_cooling and _cooldown_left <= 0.0:
		_on_dash_recharged()
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if Input.is_action_just_pressed("dash") and _cooldown_left <= 0.0 and not is_dashing():
		_start_dash(input)

	if is_dashing():
		var step := minf(delta, _dash_left)
		_dash_left -= delta
		# no último quadro anda só o pedaço que falta (distância sempre igual)
		velocity = _dash_dir * (dash_distance / dash_time) * (step / maxf(delta, 0.0001))
		move_and_slide()
		if not is_dashing():
			velocity = _dash_dir * speed  # sai do dash já andando
	else:
		var wish := Vector3(input.x, 0.0, input.y) * speed
		var rate := acceleration if input != Vector2.ZERO else friction
		velocity = velocity.move_toward(wish, rate * delta)
		move_and_slide()
		if input.length() > 0.1:
			var yaw := atan2(input.x, input.y)
			model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-turn_speed * delta))
	global_position.y = 0.0

	model.dash = 1.0 - _dash_left / dash_time if is_dashing() else 0.0
	model.animate(delta, Vector2(velocity.x, velocity.z).length(), speed)

	if is_dashing():
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer += trail_interval
			_spawn_ghost()
	for m in _ghost_mats:
		m.set_shader_parameter("mage_pos", global_position)


## Deixa uma silhueta brilhante parada onde o mago está; ela some sozinha.
func _spawn_ghost() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("mage_pos", global_position)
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
	_dash_left = dash_time
	_iframes_left = dash_iframes
	_cooldown_left = dash_cooldown
	_trail_timer = 0.0
	_puff.global_position = global_position + Vector3.UP * 0.08
	_puff.direction = -_dash_dir + Vector3.UP * 0.4
	_puff.restart()


## Dash de volta: o mago brilha e solta faíscas, na cor do rastro.
func _on_dash_recharged() -> void:
	model.flash_ready()
	_sparkle.restart()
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
