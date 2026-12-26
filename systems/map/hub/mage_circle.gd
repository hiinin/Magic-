@tool
extends Node3D
## Círculo dos magos, onde os jogadores nascem: sete estátuas de pedra em volta,
## uma por personagem. A do mago que está em uso acende em azul, como um espírito.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const HubProps := preload("res://systems/map/hub/hub_props.gd")
const TOON := preload("res://shaders/toon_char.gdshader")

## [elementos, ângulo] (graus; 90 = embaixo, na frente da câmera).
const STATUES := [
	[[&"raio"], 212.0], [[&"fogo"], 176.0], [[&"gelo"], 140.0],
	[[&"raio", &"fogo"], -32.0], [[&"fogo", &"gelo"], 4.0], [[&"gelo", &"raio"], 40.0],
	[[], 90.0],
]
const RING := Vector2(3.95, 3.35)
const STATUE_SCALE := 1.3

@export var player: Player

var _statues: Array[Dictionary] = []
var _t := 0.0
var _stone: ShaderMaterial
var _spirit: ShaderMaterial


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_statues.clear()
	_stone = _material(Color("77768a"))
	_spirit = _material(Color("3f5cff"))
	_spirit.set_shader_parameter("emission_color", Color("3a55ff"))
	_spirit.set_shader_parameter("emission_energy", 0.75)
	HubProps.decal(self, position, Vector3.ZERO, Vector2(2.75, 2.75), 0, {})
	Sculpt.glow_light(self, Vector3(0, 3.6, 0.6), Color("a8b8ff"), 2.6, 6.5)
	var kit := Sculpt.new()
	for s: Array in STATUES:
		_build_statue(kit, s)
	Sculpt.merge(self)


static func _material(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	return m


func _build_statue(kit: Sculpt, info: Array) -> void:
	var a := deg_to_rad(info[1])
	var at := Vector3(cos(a) * RING.x, 0, sin(a) * RING.y)
	if (info[0] as Array).is_empty():
		at.z += 0.6  # a da frente recua para não tapar o mago
	var spot := Node3D.new()
	spot.position = at
	add_child(spot)
	# pedestal octogonal com runas acesas
	kit._tube(spot, [Vector3.ZERO, Vector3(0, 0.14, 0)], [0.74, 0.7], HubProps.STONE_DARK, 8)
	kit._tube(spot, [Vector3(0, 0.14, 0), Vector3(0, 0.5, 0)], [0.56, 0.54], HubProps.STONE, 8)
	kit._tube(spot, [Vector3(0, 0.5, 0), Vector3(0, 0.62, 0)], [0.66, 0.68], HubProps.STONE_LIGHT.darkened(0.12), 8)
	var runes := Node3D.new()
	spot.add_child(runes)
	for i in 7:
		var r := TAU * i / 7.0 + 0.22
		var p := Vector3(cos(r) * 0.52, 0.63, sin(r) * 0.52)
		var turn := Vector3(0, -rad_to_deg(r) + 90.0, 0)
		kit._crate(runes, Vector3(0.15, 0.02, 0.05), p, Color("6f8cff"), turn + Vector3(0, 24, 0), 1.3)
		if i % 2 == 0:
			kit._crate(runes, Vector3(0.05, 0.02, 0.13), p + Vector3(0.03, 0, 0), Color("6f8cff"), turn, 1.3)

	# o próprio modelo do mago, virado pedra
	var mage := MageModel.new()
	mage.elements.assign(info[0])
	spot.add_child(mage)
	var statue := mage.make_silhouette(_stone)
	var kind := mage.kind
	spot.remove_child(mage)
	mage.free()
	for mi: MeshInstance3D in statue.get_children():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Sculpt.merge(statue)
	statue.position.y = 0.62
	statue.scale = Vector3.ONE * STATUE_SCALE
	statue.rotation.y = atan2(-at.x * 0.55, maxf(-at.z, 0.0) + 3.0)
	spot.add_child(statue)

	# o fogo azul e a luz, só na estátua acesa
	var aura := Node3D.new()
	aura.position.y = 0.62
	spot.add_child(aura)
	for i in 7:
		var r := TAU * i / 7.0
		kit._flame(aura, Vector3(cos(r) * 0.56, 0.2, sin(r) * 0.56), Vector2(0.3, 0.62), [Color("2038ff"), Color("3f8cff"), Color("a8d8ff")], 1.7)
	Sculpt.glow_light(aura, Vector3(0, 1.2, 0.7), Color("4a7aff"), 2.8, 4.5)
	Sculpt.sparkles(aura, Vector3(0, 0.6, 0), Vector3(0.4, 0.4, 0.4), [Color("6fb0ff"), Color("b090ff")], 14, 0.06, 1.6, 0.9)
	aura.visible = false

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.68
	shape.height = 2.0
	cs.shape = shape
	cs.position.y = 1.0
	body.add_child(cs)
	spot.add_child(body)
	_statues.append({kind = kind, mesh = statue.get_child(0), aura = aura, statue = statue, lit = false})


func _process(delta: float) -> void:
	_t += delta
	# no editor o jogador é só um boneco sem script: não tem `model`
	if Engine.is_editor_hint() or not is_instance_valid(player) or player.model == null:
		return
	for s in _statues:
		var on: bool = s.kind == player.model.kind
		if on != s.lit:
			s.lit = on
			(s.mesh as MeshInstance3D).material_override = _spirit if on else _stone
			(s.aura as Node3D).visible = on
		# acesa, ela sai um pouco do pedestal
		var rise := 0.12 + 0.05 * sin(_t * 1.8) if on else 0.0
		(s.statue as Node3D).position.y = lerpf((s.statue as Node3D).position.y, 0.62 + rise, 1.0 - exp(-6.0 * delta))


## Qual estátua está acesa (para os testes).
func lit_kind() -> StringName:
	for s in _statues:
		if s.lit:
			return s.kind
	return &""
