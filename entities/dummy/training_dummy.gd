@tool
class_name TrainingDummy
extends StaticBody3D
## Boneco de treino: saco de palha num poste, montado com formas simples no
## mesmo estilo do mago. Não morre. Ao levar um golpe pisca branco, balança
## para trás, solta palha e mostra o dano.
##
## Também mede a luta: o dano total e o DPS desde o primeiro golpe. Depois de REST
## segundos sem levar nada a conta para, e o próximo golpe começa outra. Quem
## mostra os números embaixo dele é a dummy_meter.gd.
##
## Os pés ficam em y = 0. Bloqueia o jogador (camada 1).

const TOON := preload("res://shaders/toon_char.gdshader")
const BLOB := preload("res://shaders/blob_shadow.gdshader")
const Sfx := preload("res://systems/audio/sfx.gd")
## Empurrado, ele desliza até MOST_PUSH blocos do lugar e, depois de um tempo, volta.
const MOST_PUSH := 2.5
const PUSH_SPEED := 14.0
const BACK_WAIT := 1.2
const BACK_SPEED := 1.5
const GROUP := &"boneco"
## Sem apanhar por este tempo (segundos), a luta acabou.
const REST := 4.0
## Golpes a menos disso um do outro contam como um só no ritmo do DPS.
const SAME_BEAT := 0.1
const NUMBER_AT := Vector3(0, 1.45, 0)

@export var wood_color := Color("7a5032")
@export var straw_color := Color("c9a25e")
@export var sack_color := Color("d8bb8a")
@export var rope_color := Color("6b4a2a")
@export var stitch_color := Color("3a2418")

## Golpes e dano recebidos desde o começo (para testes e para conferir).
var hits := 0
var total_damage := 0
## Dano da luta de agora (ou da última, até o próximo golpe).
var fight_damage := 0
## Quanto a plaquinha e os números saem para o lado, em pixels da tela, para não cobrir os
## de outro boneco. Quem calcula é a dummy_meter.gd.
var tag_shift := 0.0

var _pivot: Node3D
var _mats: Array[ShaderMaterial] = []
var _flash := 0.0
var _tilt := 0.0         # ângulo do balanço (rad)
var _tilt_vel := 0.0
var _tilt_axis := Vector3.RIGHT
var _straw: CPUParticles3D
var _frozen := false
var _slide := Vector3.ZERO    # quanto ainda vai deslizar
var _shift := Vector3.ZERO    # quanto está fora do lugar
var _back_wait := 0.0
var _number: Variant          # o último número de dano; pode já ter sumido
var _clock := 0.0
var _fight_start := 0.0
var _last_hit := -1000.0
var _last_beat := 0.0
var _beats := 0


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		add_to_group(Combat.GROUP)
		add_to_group(GROUP)
		_warm_up()


## Desenha a palha por um instante, escondida: o shader compila já aqui e o
## primeiro golpe não engasga o jogo.
func _warm_up() -> void:
	var straw := MeshInstance3D.new()
	straw.mesh = _straw.mesh
	straw.position = Vector3(0, 1.0, 0)
	straw.scale = Vector3.ONE * 0.01
	add_child(straw)
	get_tree().create_timer(0.3).timeout.connect(straw.queue_free)


## Chamado por quem acerta (o projétil do mago, por exemplo). `leve` é o
## dano contínuo (queimadura, nevasca): não balança nem solta palha.
func take_hit(damage: int, dir: Vector3, point: Vector3,
		color := Color(0.85, 0.96, 1.0), soft := false) -> void:
	hits += 1
	total_damage += damage
	_count(damage)
	_flash = maxf(_flash, 0.35 if soft else 1.0)
	Sfx.at(&"boneco/leve" if soft else &"boneco/golpe", point)
	var flat := Vector3(dir.x, 0.0, dir.z)
	if not soft and not _frozen and flat.length() > 0.01:
		_tilt_axis = Vector3.UP.cross(flat.normalized()).normalized()
		_tilt_vel += 3.0
		if randf() < 0.35:  # a madeira reclama do balanço
			Sfx.at(&"boneco/range", point)
	if not soft:
		_straw.global_position = point
		_straw.restart()
	_number = DamageNumber.hit(_number, get_parent(), self, NUMBER_AT, damage, color)


func _count(damage: int) -> void:
	if not is_fighting():
		fight_damage = 0
		_beats = 0
		_fight_start = _clock
	fight_damage += damage
	_last_hit = _clock
	if _beats == 0 or _clock - _last_beat > SAME_BEAT:
		_beats += 1
		_last_beat = _clock


## Ainda na mesma luta?
func is_fighting() -> bool:
	return _clock - _last_hit < REST


## Dano por segundo da luta. O tempo vai do primeiro ao último golpe, mais um
## intervalo: 10 de dano a cada segundo dá 10, com 2 golpes ou com 50.
func dps() -> float:
	if _beats == 0:
		return 0.0
	var time := (_last_beat - _fight_start) * _beats / maxf(_beats - 1.0, 1.0)
	return fight_damage / maxf(time, 1.0)


## O lugar dele, sem o empurrão de agora.
func home() -> Vector3:
	return global_position - _shift


## Empurrado ou puxado pelo chão, em blocos. A parede segura.
func push(by: Vector3) -> void:
	var want := (_shift + _slide + by).limit_length(MOST_PUSH) - _shift
	var free := Combat.reach_to_wall(self, global_position + Vector3.UP * 0.5, want.normalized(), want.length() + 0.4, self) - 0.4
	_slide = want.limit_length(maxf(0.0, free))
	_back_wait = BACK_WAIT


func _move(delta: float) -> void:
	var step := _slide.limit_length(PUSH_SPEED * delta)
	_slide -= step
	_back_wait -= delta
	if _back_wait <= 0.0:
		step = -_shift.limit_length(BACK_SPEED * delta)
	_shift += step
	global_position += step


## Cor por cima do boneco (frio e gelo).
func set_tint(color: Color, amount: float) -> void:
	for m in _mats:
		m.set_shader_parameter("glow_color", color)
		m.set_shader_parameter("glow", amount)


## Congelado não balança.
func set_frozen(value: bool) -> void:
	_frozen = value
	if value:
		_tilt = 0.0
		_tilt_vel = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	if _slide != Vector3.ZERO or _shift != Vector3.ZERO:
		_move(delta)
	# balanço de mola amortecida
	_tilt_vel += (-70.0 * _tilt - 7.0 * _tilt_vel) * delta
	_tilt += _tilt_vel * delta
	_pivot.basis = Basis(_tilt_axis, _tilt) if absf(_tilt) > 0.0001 else Basis.IDENTITY
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta / 0.12)
		for m in _mats:
			m.set_shader_parameter("flash", _flash)


# ---------------------------------------------------------------- montagem

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_mats.clear()

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 1.4
	col.shape = shape
	col.position = Vector3(0, 0.7, 0)
	add_child(col)

	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = BLOB
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.62, 0.5)
	plane.material = shadow_mat
	var shadow := MeshInstance3D.new()
	shadow.mesh = plane
	shadow.position.y = 0.015
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

	_part(self, _cyl(0.2, 0.24, 0.06), wood_color.darkened(0.25), Vector3(0, 0.03, 0))
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	_part(_pivot, _cyl(0.045, 0.05, 1.2), wood_color, Vector3(0, 0.6, 0))
	# corpo: saco de palha amarrado com corda
	_part(_pivot, _cyl(0.19, 0.23, 0.5), straw_color, Vector3(0, 0.66, 0))
	_part(_pivot, _cyl(0.235, 0.235, 0.04), rope_color, Vector3(0, 0.52, 0))
	_part(_pivot, _cyl(0.205, 0.205, 0.04), rope_color, Vector3(0, 0.8, 0))
	# braço de madeira atravessado
	_part(_pivot, _box(Vector3(0.72, 0.07, 0.07)), wood_color, Vector3(0, 0.86, 0))
	for s: int in [1, -1]:
		_part(_pivot, _cyl(0.05, 0.04, 0.1), straw_color, Vector3(0.36 * s, 0.86, 0), Vector3(0, 0, 90))
	# cabeça de saco com olhos em X costurados
	_part(_pivot, _sph(0.17), sack_color, Vector3(0, 1.1, 0))
	_part(_pivot, _cyl(0.07, 0.09, 0.05), rope_color, Vector3(0, 0.96, 0))
	for s: int in [1, -1]:
		for r: float in [45.0, -45.0]:
			_part(_pivot, _box(Vector3(0.075, 0.018, 0.02)), stitch_color,
					Vector3(0.065 * s, 1.13, 0.162), Vector3(0, 0, r))

	_straw = CPUParticles3D.new()
	_straw.emitting = false
	_straw.one_shot = true
	_straw.local_coords = false
	_straw.amount = 8
	_straw.lifetime = 0.5
	_straw.explosiveness = 1.0
	_straw.spread = 70.0
	_straw.direction = Vector3.UP
	_straw.initial_velocity_min = 1.0
	_straw.initial_velocity_max = 2.2
	_straw.gravity = Vector3(0, -6.0, 0)
	_straw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = straw_color
	quad.material = m
	_straw.mesh = quad
	add_child(_straw)


func _part(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	_mats.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 12
	m.rings = 1
	return m


static func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m
