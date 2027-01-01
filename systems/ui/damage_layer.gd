extends CanvasLayer
## Desenha os números de dano (DamageNumber) por cima do mundo: o clarão das magias não
## lava a cor deles, e o contorno grosso separa o número de qualquer fundo.

const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const INK := Color("120a1c")
const SIZE := UiFonts.SMALL * 4   # em 1080p, cada pixel da letra é 1 pixel do jogo
const OUTLINE := 18

var _canvas: Control
var _warm := 3    # os primeiros quadros desenham os algarismos sem cor, para o primeiro golpe não engasgar


func _ready() -> void:
	layer = 1
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_numbers)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.scale = Vector2.ONE * get_viewport().get_visible_rect().size.y / 1080.0
	_canvas.queue_redraw()


func _draw_numbers() -> void:
	if _warm > 0:
		_warm -= 1
		_number("0123456789", Vector2(400, 200), Color.WHITE, 0.0)
	if PixelView.current == null:
		return
	var list := get_tree().get_nodes_in_group(DamageNumber.GROUP).filter(func(n: DamageNumber) -> bool: return n.is_visible_in_tree())
	# o mais novo por cima
	for n: DamageNumber in list:
		var at := PixelView.current.world_to_screen(n.global_position)
		var dummy := n.target() as TrainingDummy
		if dummy:  # com bonecos amontoados, cada um fica em cima da própria plaquinha
			at.x += dummy.tag_shift
		_number(str(n.amount), at / _canvas.scale, n.color(), 1.0)


func _number(text: String, at: Vector2, color: Color, alpha: float) -> void:
	var font := UiFonts.TEXT_FONT
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var pos := (at + Vector2(-wide * 0.5, SIZE * 0.24)).round()
	_canvas.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, OUTLINE, Color(INK, alpha))
	_canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(color, alpha))
