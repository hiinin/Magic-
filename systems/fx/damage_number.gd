class_name DamageNumber
extends Label3D
## Número de dano na Jacquard 12, com contorno, que sobe e
## some. Cada pixel da fonte é exatamente 1 pixel do jogo, então fica nítido
## como o resto do visual.

const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const GROUP := &"damage_number"
const PPU := 24.0  # pixels do jogo por unidade (igual à câmera)
const LIFE := 0.7
const RISE := 0.7

var _t := 0.0
var _start := Vector3.ZERO


## Cria o número `amount` em `pos` (coordenadas do mundo).
static func spawn(parent: Node, pos: Vector3, amount: int, color := Color(0.85, 0.96, 1.0)) -> DamageNumber:
	var n := DamageNumber.new()
	n.text = str(amount)
	n.modulate = color
	parent.add_child(n)
	n.global_position = pos
	n._start = pos
	return n


func _ready() -> void:
	add_to_group(GROUP)
	font = UiFonts.TEXT_FONT
	font_size = UiFonts.SMALL
	outline_size = 2
	outline_modulate = Color("120a26")
	pixel_size = 1.0 / PPU
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	no_depth_test = true
	# sem alpha_cut: assim é desenhado depois das magias, e nenhuma cobre o número
	render_priority = 10
	outline_render_priority = 9
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_t += delta
	var k := _t / LIFE
	if k >= 1.0:
		queue_free()
		return
	# sobe rápido e freia; no fim pisca antes de sumir
	global_position = _start + Vector3.UP * RISE * (1.0 - pow(1.0 - k, 3.0))
	visible = k < 0.75 or fmod(_t * 20.0, 2.0) < 1.0
