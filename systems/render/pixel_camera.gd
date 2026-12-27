class_name PixelCamera
extends Camera3D
## Câmera ortográfica inclinada (vista de cima na diagonal, como no Core
## Keeper) que só anda em passos de 1 pixel do jogo. Assim o cenário em
## resolução baixa não "tremula" quando ela se move.
##
## O pedaço de pixel que sobra fica em `subpixel`, e a PixelView desloca a
## imagem na tela para compensar: a rolagem continua suave.

@export var target: Node3D
## Inclinação: 90 = de cima, valores menores mostram mais a frente das coisas.
@export_range(30.0, 75.0) var pitch_deg := 50.0
## Quantos pixels do jogo cabem em 1 unidade (1 bloco) do mundo.
@export var pixels_per_unit := 24.0
## Ponto do jogador que a câmera mira (altura acima do chão).
@export var focus_height := 0.6
## Quanto maior, mais grudada no jogador.
@export var follow_sharpness := 9.0
@export var distance := 30.0
## Pedaço do mapa (x, z) com um filtro amarelado de leve, e a força dele (0 desliga).
@export var warm_zone := Rect2()
@export var warm_amount := 0.0

## Resto da posição, em pixels do jogo (x para a direita, y para cima).
var subpixel := Vector2.ZERO
var _focus := Vector3.ZERO
var _shake := 0.0       # força do tremor, em pixels do jogo
var _shake_left := 0.0
var _shake_time := 0.0
var _push := Vector3.ZERO  # tranco numa direção, em pixels do jogo

## A câmera em uso (para os efeitos poderem tremer a tela).
static var current_camera: PixelCamera


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	keep_aspect = KEEP_HEIGHT
	near = 0.05
	far = distance * 2.0 + 40.0
	current = true
	current_camera = self
	process_priority = 100
	RenderingServer.global_shader_parameter_set("pixel_ppu", pixels_per_unit)
	RenderingServer.global_shader_parameter_set("pixel_pitch", pitch_deg)
	_add_outline()
	if target:
		_focus = target.global_position + Vector3.UP * focus_height
	_place()


## Chamado pela PixelView: altura da imagem em pixels do jogo.
func set_view_height(pixels: int) -> void:
	size = pixels / pixels_per_unit


## Treme a tela por `time` segundos, com `pixels` pixels de força.
static func shake(pixels: float, time: float) -> void:
	var cam := current_camera
	if cam == null or (cam._shake_left > 0.0 and pixels < cam._shake):
		return
	cam._shake = pixels
	cam._shake_time = time
	cam._shake_left = time


## Dá um tranco na imagem para o lado de `dir` (coice das magias).
static func push(dir: Vector3, pixels: float) -> void:
	if current_camera and pixels > current_camera._push.length():
		current_camera._push = dir * pixels


## Pula direto para o alvo (sem a suavização), por exemplo ao trocar de mapa.
func snap_to_target() -> void:
	if target:
		_focus = target.global_position + Vector3.UP * focus_height
	_place()


func _process(delta: float) -> void:
	if target:
		var goal := target.global_position + Vector3.UP * focus_height
		_focus = _focus.lerp(goal, 1.0 - exp(-follow_sharpness * delta))
	_shake_left = maxf(0.0, _shake_left - delta)
	_push *= exp(-14.0 * delta)
	_place()


func _place() -> void:
	var b := Basis.from_euler(Vector3(deg_to_rad(-pitch_deg), 0.0, 0.0))
	var texel := 1.0 / pixels_per_unit
	var right := b.x
	var up := b.y
	var fwd := -b.z
	var a := _focus.dot(right)
	var c := _focus.dot(up)
	var a_snap := roundf(a / texel) * texel
	var c_snap := roundf(c / texel) * texel
	subpixel = Vector2((a - a_snap) / texel, (c - c_snap) / texel)
	var depth := _focus.dot(fwd) - distance
	if _shake_left > 0.0:
		var k := _shake * _shake_left / _shake_time
		a_snap += roundf(randf_range(-k, k)) * texel
		c_snap += roundf(randf_range(-k, k)) * texel
	a_snap += roundf(_push.dot(right)) * texel
	c_snap += roundf(_push.dot(up)) * texel
	global_transform = Transform3D(b, right * a_snap + up * c_snap + fwd * depth)


## Quadrado que cobre a tela e aplica o contorno de 1 pixel (outline_post).
func _add_outline() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/outline_post.gdshader")
	mat.render_priority = Material.RENDER_PRIORITY_MIN
	var middle := warm_zone.get_center()
	mat.set_shader_parameter("warm_zone", Vector4(middle.x, middle.y, warm_zone.size.x * 0.5, warm_zone.size.y * 0.5))
	mat.set_shader_parameter("warm_amount", warm_amount)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "OutlinePost"
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	mi.position = Vector3(0.0, 0.0, -1.0)
	add_child(mi)
