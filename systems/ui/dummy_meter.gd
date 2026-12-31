extends CanvasLayer
## Plaquinha de madeira embaixo de cada boneco de treino: o DPS e o dano total da
## luta de agora. Quem conta é o boneco (training_dummy.gd); aqui só se desenha.
## Fica por cima das magias, então dá para ler com qualquer coisa explodindo.

const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const DESIGN := Vector2(1920, 1080)
const INK := Color("120a14")
const WOOD := Color("4a3a30")
const WOOD_LIGHT := Color("6e5846")
const WOOD_DARK := Color("33271f")
const TEXT := Color("f3e9d2")
const GOLD := Color("ffc24a")
const MUTED := Color("a8988a")
const ROW := 38.0
const PAD := 16.0
## Só aparece com o mago perto: do salão não se vê placa nenhuma.
const REACH := 13.0

var player: Node3D

var _canvas: Control


func _ready() -> void:
	layer = 1
	_canvas = Control.new()
	_canvas.size = DESIGN
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_plates)
	add_child(_canvas)


func _process(_delta: float) -> void:
	var win := get_viewport().get_visible_rect().size
	_canvas.scale = Vector2.ONE * minf(win.x / DESIGN.x, win.y / DESIGN.y)
	_canvas.queue_redraw()


## 12345 vira 12.345.
static func dotted(value: int) -> String:
	var text := str(value)
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ".")
		at -= 3
	return text


func _draw_plates() -> void:
	if PixelView.current == null or not is_instance_valid(player):
		return
	for d: TrainingDummy in get_tree().get_nodes_in_group(TrainingDummy.GROUP):
		if d.is_visible_in_tree() and Combat.flat_distance(d.global_position, player.global_position) < REACH:
			_plate(d)


func _plate(d: TrainingDummy) -> void:
	var font := UiFonts.TEXT_FONT
	var live := d.is_fighting()
	var rows := [["DPS", dotted(roundi(d.dps())), GOLD if live else GOLD.lerp(MUTED, 0.6)], ["Total", dotted(d.fight_damage), TEXT if live else MUTED]]
	var names := 0.0
	var values := 58.0  # largura mínima: a placa não fica pulando nos números pequenos
	for r: Array in rows:
		names = maxf(names, font.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x)
		values = maxf(values, font.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x)
	var size := Vector2(names + values + 14.0 + PAD * 2.0, ROW * 2.0 + 14.0)
	var at := PixelView.current.world_to_screen(d.global_position + Vector3(0, 0, 0.38)) / _canvas.scale
	var box := Rect2((at - Vector2(size.x * 0.5, 0)).round(), size.round())
	# duas tábuas tortas com pregos
	_canvas.draw_rect(box.grow(4), INK)
	_canvas.draw_rect(box, WOOD)
	_canvas.draw_rect(Rect2(box.position, Vector2(box.size.x, 4)), WOOD_LIGHT)
	_canvas.draw_rect(Rect2(box.position + Vector2(0, box.size.y * 0.5 - 2), Vector2(box.size.x, 4)), WOOD_DARK)
	_canvas.draw_rect(Rect2(box.position + Vector2(0, box.size.y - 4), Vector2(box.size.x, 4)), WOOD_DARK)
	for y: float in [0.25, 0.75]:
		for x: float in [6.0, box.size.x - 10.0]:
			_canvas.draw_rect(Rect2(box.position + Vector2(x, box.size.y * y - 2), Vector2(4, 4)), INK)
	for i in 2:
		var base := box.position + Vector2(PAD, 32.0 + i * (ROW + 6.0))
		_text(font, rows[i][0], base, size.x, HORIZONTAL_ALIGNMENT_LEFT, MUTED.lightened(0.25))
		_text(font, rows[i][1], base, size.x - PAD * 2.0, HORIZONTAL_ALIGNMENT_RIGHT, rows[i][2])


func _text(font: Font, text: String, at: Vector2, wide: float, align: HorizontalAlignment, color: Color) -> void:
	_canvas.draw_string_outline(font, at, text, align, wide, UiFonts.TEXT, 6, INK)
	_canvas.draw_string(font, at, text, align, wide, UiFonts.TEXT, color)
