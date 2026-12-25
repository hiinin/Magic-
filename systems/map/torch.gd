@tool
class_name Torch
extends Node3D
## Tocha de chão: cabo de madeira, chama em pixel, luz quente que tremula
## (com sombra) e brasas subindo.

const FLAME := preload("res://shaders/flame.gdshader")
const TOON := preload("res://shaders/toon_char.gdshader")

@export var light_color := Color("ff9a4a")
@export var light_energy := 3.2
@export var light_range := 9.0

var _light: OmniLight3D
var _t := 0.0
var _seed := 0.0


func _ready() -> void:
	_seed = absf(position.x * 12.9898 + position.z * 78.233)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_build()


func _process(delta: float) -> void:
	_t += delta
	var f := 0.84 + 0.09 * sin(_t * 9.1 + _seed) + 0.07 * sin(_t * 23.7 + _seed * 2.0)
	_light.light_energy = light_energy * f


func _build() -> void:
	var wood := ShaderMaterial.new()
	wood.shader = TOON
	wood.set_shader_parameter("albedo", Color("6b4426"))
	var iron := ShaderMaterial.new()
	iron.shader = TOON
	iron.set_shader_parameter("albedo", Color("3b3440"))

	var stick := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.62, 0.08)
	stick.mesh = box
	stick.material_override = wood
	stick.position.y = 0.31
	add_child(stick)

	var cup := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.05
	cyl.height = 0.08
	cyl.radial_segments = 8
	cup.mesh = cyl
	cup.material_override = iron
	cup.position.y = 0.64
	add_child(cup)

	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.36, 0.5)
	var fmat := ShaderMaterial.new()
	fmat.shader = FLAME
	fmat.set_shader_parameter("seed", fmod(_seed, 100.0))
	quad.material = fmat
	flame.mesh = quad
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position.y = 0.9
	add_child(flame)

	_light = OmniLight3D.new()
	_light.light_color = light_color
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.omni_attenuation = 0.9
	_light.shadow_enabled = true
	_light.shadow_bias = 0.08
	_light.shadow_normal_bias = 1.5
	_light.position.y = 1.05
	add_child(_light)

	add_child(_make_embers())


func _make_embers() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 6
	p.lifetime = 1.2
	p.randomness = 0.5
	p.local_coords = false
	p.position.y = 0.95
	p.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 3, 2))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.07
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, 0.25, 0)
	pm.damping_min = 0.2
	pm.damping_max = 0.6
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
	grad.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.045
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(3.0, 1.8, 0.8)
	quad.material = mat
	p.draw_pass_1 = quad
	return p
