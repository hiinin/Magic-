extends CanvasLayer
## Plaquinha de madeira embaixo de cada boneco de treino: o DPS e o dano total da
## luta de agora. Quem conta é o boneco (training_dummy.gd); aqui só se desenha.
## Fica por cima das magias, então dá para ler com qualquer coisa explodindo.
##
## Quando os bonecos se amontoam (a Jaula Elétrica puxa todos para o meio), as
## plaquinhas se abrem lado a lado, e os números de dano vão junto com cada uma.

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
const GAP := 16.0     # entre duas plaquinhas lado a lado
const EASE := 18.0    # quão depressa elas abrem e voltam

var player: Node3D
## Onde está cada plaquinha desenhada agora (para os testes).
var boxes := {}

var _canvas: Control


func _ready() -> void:
	layer = 1
	_canvas = Control.new()
	_canvas.size = DESIGN
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_plates)
	add_child(_canvas)


func _process(delta: float) -> void:
	var win := get_viewport().get_visible_rect().size
	_canvas.scale = Vector2.ONE * minf(win.x / DESIGN.x, win.y / DESIGN.y)
	_layout(delta)
	_canvas.queue_redraw()


## Decide o lugar de cada plaquinha. As que se cobririam viram uma fileira, centrada no
## meio delas, na ordem dos lugares dos bonecos (assim não trocam de lado a cada tremida).
func _layout(delta: float) -> void:
	boxes.clear()
	if PixelView.current == null or not is_instance_valid(player):
		return
	var groups: Array = []  # cada grupo: os bonecos que dividem uma fileira
	var free := {}          # onde cada plaquinha ficaria se estivesse sozinha
	for d: TrainingDummy in get_tree().get_nodes_in_group(TrainingDummy.GROUP):
		if d.is_visible_in_tree() and Combat.flat_distance(d.global_position, player.global_position) < REACH:
			var size := _size(_rows(d))
			var at := PixelView.current.world_to_screen(d.global_position + Vector3(0, 0, 0.38)) / _canvas.scale
			free[d] = Rect2(at - Vector2(size.x * 0.5, 0), size)
			groups.append([d])
		else:
			d.tag_shift = 0.0

	var placed := free.duplicate()
	var merged := true
	while merged:
		merged = false
		for i in groups.size():
			for j in range(i + 1, groups.size()):
				if _touch(groups[i], groups[j], placed):
					groups[i].append_array(groups[j])
					groups.remove_at(j)
					_row(groups[i], free, placed)
					merged = true
					break
			if merged:
				break

	for d: TrainingDummy in free:
		var shift: float = (placed[d].position.x - free[d].position.x) * _canvas.scale.x
		d.tag_shift = lerpf(d.tag_shift, shift, 1.0 - exp(-EASE * delta))
		var box: Rect2 = free[d]
		box.position.x += d.tag_shift / _canvas.scale.x
		boxes[d] = Rect2(box.position.round(), box.size.round())


static func _touch(a: Array, b: Array, placed: Dictionary) -> bool:
	for one: TrainingDummy in a:
		for other: TrainingDummy in b:
			if (placed[one] as Rect2).grow(GAP * 0.5).intersects((placed[other] as Rect2).grow(GAP * 0.5)):
				return true
	return false


static func _row(group: Array, free: Dictionary, placed: Dictionary) -> void:
	group.sort_custom(func(a: TrainingDummy, b: TrainingDummy) -> bool:
		var one := a.home()
		var other := b.home()
		return one.x < other.x if absf(one.x - other.x) > 0.1 else one.z < other.z)
	var wide := -GAP
	var middle := 0.0
	for d: TrainingDummy in group:
		wide += free[d].size.x + GAP
		middle += free[d].get_center().x / group.size()
	var x := middle - wide * 0.5
	for d: TrainingDummy in group:
		var box: Rect2 = free[d]
		box.position.x = x
		placed[d] = box
		x += box.size.x + GAP


## 12345 vira 12.345.
static func dotted(value: int) -> String:
	var text := str(value)
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ".")
		at -= 3
	return text


func _draw_plates() -> void:
	for d: Variant in boxes:
		if is_instance_valid(d):
			_plate(d, boxes[d])


## As duas linhas da plaquinha: nome, valor e cor do valor.
func _rows(d: TrainingDummy) -> Array:
	var live := d.is_fighting()
	return [["DPS", dotted(roundi(d.dps())), GOLD if live else GOLD.lerp(MUTED, 0.6)], ["Total", dotted(d.fight_damage), TEXT if live else MUTED]]


func _size(rows: Array) -> Vector2:
	var font := UiFonts.TEXT_FONT
	var names := 0.0
	var values := 58.0  # largura mínima: a placa não fica pulando nos números pequenos
	for r: Array in rows:
		names = maxf(names, font.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x)
		values = maxf(values, font.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x)
	return Vector2(names + values + 14.0 + PAD * 2.0, ROW * 2.0 + 14.0)


func _plate(d: TrainingDummy, box: Rect2) -> void:
	var font := UiFonts.TEXT_FONT
	var rows := _rows(d)
	var size := box.size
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
