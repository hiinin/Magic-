extends CanvasLayer
## Placa preta com o nome de quem está mais perto (vendedor ou Fonte), como um
## borrão de tinta em cima dele. Desligada: por enquanto o lobby não tem
## interface. Para usar, ponha um CanvasLayer com este script no main.tscn.

const Vendor := preload("res://entities/vendors/vendor.gd")
const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const INK := Color("0d0a12")
const TEXT := Color("f3e9d2")
const GOLD := Color("e8b13a")

@export var hub: Node3D
@export var player: Node3D

var _plate: Control
var _title := ""
var _job := ""
var _line := ""
var _show := 0.0
var _at := Vector3.ZERO


func _ready() -> void:
	layer = 2
	_plate = Control.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.draw.connect(_draw_plate)
	add_child(_plate)


func _process(delta: float) -> void:
	var best := 99.0
	for v in hub.find_children("*", "StaticBody3D", false, false):
		if not v is Vendor or not (v as Vendor).near:
			continue
		var d := (v as Node3D).global_position.distance_to(player.global_position)
		if d < best:
			best = d
			var info: Dictionary = Vendor.INFO[v.kind]
			_title = info.name
			_job = info.job + " (em breve)"
			_line = "“%s”" % info.line
			_at = (v as Node3D).global_position + Vector3(0, 3.5, 0)
	var fountain: Node3D = hub.get_node_or_null("Fonte")
	if fountain and best > 90.0 and Combat.flat_distance(player.global_position, fountain.global_position) < 5.4:
		best = 5.4
		_title = "Fonte"
		_job = ""
		_line = ""
		_at = fountain.global_position + Vector3(0, 0, 1.9)
	_show = move_toward(_show, 1.0 if best < 90.0 else 0.0, delta * 6.0)
	_plate.visible = _show > 0.0
	_plate.modulate.a = _show
	if _plate.visible and PixelView.current:
		_plate.position = PixelView.current.world_to_screen(_at).round()
		_plate.queue_redraw()


## O texto que está na tela (para os testes).
func shown() -> String:
	return _title if _show > 0.0 else ""


func _draw_plate() -> void:
	var s := get_viewport().get_visible_rect().size.y / 1080.0
	var rows := [[_title, UiFonts.TITLE, TEXT]]
	if _job != "":
		rows.append([_job, UiFonts.TEXT, GOLD])
	if _line != "":
		rows.append([_line, UiFonts.TEXT, Color(TEXT, 0.8)])
	var wide := 0.0
	var high := 18.0 * s
	for r: Array in rows:
		wide = maxf(wide, UiFonts.of(r[1]).get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(r[1] * s)).x)
		high += r[1] * 1.3 * s
	wide += 56.0 * s
	# nunca sai da tela
	var win := get_viewport().get_visible_rect().size
	_plate.position.x = clampf(_plate.position.x, wide * 0.5 + 12.0 * s, win.x - wide * 0.5 - 12.0 * s)
	_plate.position.y = maxf(_plate.position.y, high + 12.0 * s)
	# borda rasgada: sempre a mesma para o mesmo tamanho
	var pts := PackedVector2Array()
	var n := 12
	for side in 4:
		for i in n:
			var k := float(i) / n
			var jag := 5.0 * s * sin(i * 12.9 + side * 7.1)
			match side:
				0: pts.append(Vector2(-wide * 0.5 + wide * k, -high + jag))
				1: pts.append(Vector2(wide * 0.5 + jag, -high + high * k))
				2: pts.append(Vector2(wide * 0.5 - wide * k, jag))
				3: pts.append(Vector2(-wide * 0.5 + jag, -high * k))
	_plate.draw_colored_polygon(pts, Color(INK, 0.93))
	var y := -high + 8.0 * s
	for r: Array in rows:
		y += r[1] * 1.12 * s
		_plate.draw_string(UiFonts.of(r[1]), Vector2(-wide * 0.5, y), r[0], HORIZONTAL_ALIGNMENT_CENTER, wide, int(r[1] * s), r[2])
		y += r[1] * 0.18 * s
