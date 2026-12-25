class_name ManaBolt
extends Node3D
## Projétil do ataque básico do mago: uma bolinha de mana pura (sem
## elemento), azul-clara com borda azul-escura, que voa reto, deixa um
## rastrinho e some no fim do alcance. Acerta paredes e qualquer corpo com
## o método take_hit(dano, direção, ponto).
##
## A colisão é um raio do ponto anterior até o novo a cada quadro: não
## atravessa nada mesmo se o jogo engasgar.

const GROUP := &"mana_bolt"

var direction := Vector3.FORWARD
var speed := 15.0
var max_distance := 9.0
var damage := 10
## Corpos que o projétil ignora (quem atirou).
var exclude: Array[RID] = []
## Camadas de física que o projétil acerta.
var collision_mask := 1

var _traveled := 0.0
var _dead := false
var _orb: MeshInstance3D
var _trail: CPUParticles3D


func _ready() -> void:
	add_to_group(GROUP)
	_build_visual()


## Aparência do projétil (os de elemento trocam esta função).
func _build_visual() -> void:
	var mat := MagicFx.material()
	mat.set_shader_parameter("energy", 1.7)
	mat.set_shader_parameter("rim", 0.45)
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	sphere.radial_segments = 10
	sphere.rings = 6
	_orb = MeshInstance3D.new()
	_orb.mesh = sphere
	_orb.material_override = mat
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orb)

	_trail = MagicFx.spark_particles(18, 0.2)
	_trail.one_shot = false
	_trail.explosiveness = 0.0
	_trail.spread = 25.0
	_trail.direction = -direction
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.7
	_trail.gravity = Vector3.ZERO
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.emission_sphere_radius = 0.06
	add_child(_trail)
	_trail.emitting = true


## Distância já percorrida (para os testes conferirem o alcance).
func traveled() -> float:
	return _traveled


func _process(delta: float) -> void:
	if _dead:
		return
	# pulsa de leve (1 pixel a mais ou a menos)
	_pulse()
	var step := minf(speed * delta, max_distance - _traveled)
	var from := global_position
	var to := from + direction * step
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		if _on_hit(hit.collider, hit.position, hit.rid):
			_die()
		else:
			_traveled += from.distance_to(hit.position)
		return
	global_position = to
	_traveled += step
	if _traveled >= max_distance - 0.001:
		_on_expire()
		_die()


func _pulse() -> void:
	_orb.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.03))


## Acertou algo. Devolve verdadeiro se o projétil acaba aqui.
func _on_hit(body: Object, point: Vector3, _rid: RID) -> bool:
	if body and body.has_method("take_hit"):
		body.take_hit(damage, direction, point)
	MagicFx.impact(get_parent(), point)
	return true


## Chegou no fim do alcance sem acertar.
func _on_expire() -> void:
	MagicFx.fizzle(get_parent(), global_position)


## Some na hora, mas deixa o rastro terminar antes de apagar o nó.
func _die() -> void:
	_dead = true
	remove_from_group(GROUP)
	_orb.visible = false
	_trail.emitting = false
	get_tree().create_timer(_trail.lifetime + 0.05, false).timeout.connect(queue_free)
