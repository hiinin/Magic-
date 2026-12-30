class_name ManaBolt
extends Node3D
## Projétil do ataque básico do mago: uma estrelinha de mana pura (sem
## elemento) que voa reto e some no fim do alcance. Acerta paredes e qualquer
## corpo com o método take_hit(dano, direção, ponto).
##
## A colisão é um raio do ponto anterior até o novo a cada quadro: não
## atravessa nada mesmo se o jogo engasgar.

const GROUP := &"mana_bolt"

var direction := Vector3.FORWARD
var speed := 15.0
var max_distance := 9.0
var damage := 10.0
## Corpos que o projétil ignora (quem atirou).
var exclude: Array[RID] = []
## Camadas de física que o projétil acerta.
var collision_mask := 1

var _traveled := 0.0
var _dead := false
var _fx: SheetFx


func _ready() -> void:
	add_to_group(GROUP)
	_build_visual()


## Aparência do projétil (os de elemento trocam esta função).
func _build_visual() -> void:
	_show_sheet(&"mana_bola", Elements.color(&"mana"))


func _show_sheet(sheet: StringName, light_color: Color) -> void:
	_fx = SheetFx.attach(self, sheet, Vector3.ZERO, {direction = direction, stand = 0.0, bias = 0.3})
	var glow := OmniLight3D.new()
	glow.light_color = light_color
	glow.light_energy = 1.6
	glow.omni_range = 3.0
	_fx.add_child(glow)


## Distância já percorrida (para os testes conferirem o alcance).
func traveled() -> float:
	return _traveled


func _process(delta: float) -> void:
	if _dead:
		return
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


## Acertou algo. Devolve verdadeiro se o projétil acaba aqui.
func _on_hit(body: Object, point: Vector3, _rid: RID) -> bool:
	if body and body.has_method("take_hit"):
		body.take_hit(roundi(damage), direction, point)
	MagicFx.impact(get_parent(), point)
	return true


## Chegou no fim do alcance sem acertar.
func _on_expire() -> void:
	MagicFx.fizzle(get_parent(), global_position)


## Para de voar; o desenho se desfaz num instante e o nó se apaga.
func _die() -> void:
	_dead = true
	remove_from_group(GROUP)
	_fx.stop(0.1)
	get_tree().create_timer(0.2, false).timeout.connect(queue_free)
