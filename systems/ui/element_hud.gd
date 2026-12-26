class_name ElementHud
extends CanvasLayer
## Barra de baixo: os três elementos (1, 2, 3), o ataque, as habilidades
## (Q, E, R) com a recarga e avisos curtos.

const DESIGN := Vector2(1920, 1080)
const SLOT := 92.0
const BG := Color("140b1c")
const FRAME := Color("4a3c6a")
const TEXT := Color("f3e9d2")
const MUTED := Color("a99ec0")

var player: Player
## Cristal do meio do mapa: perto dele aparece a tecla de interagir.
var crystal: Node3D

var _canvas: Control
var _toast := ""
var _toast_left := 0.0


func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.size = DESIGN
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	get_viewport().size_changed.connect(_fit)
	_fit()
	player.caster.message.connect(show_message)
	player.caster.changed.connect(func() -> void:
		var list := player.caster.elements
		if list.is_empty():
			show_message("Mana pura")
		elif list.size() == 1:
			show_message("%s: elemento PURO" % Elements.TITLES[list[0]])
		else:
			var f := player.caster.fusion()
			show_message("%s: %s + %s" % [Elements.TITLES[f], Elements.NAMES[list[0]], Elements.NAMES[list[1]]]))


func show_message(text: String) -> void:
	_toast = text
	_toast_left = 2.6


func _fit() -> void:
	var win := get_viewport().get_visible_rect().size
	var s := minf(win.x / DESIGN.x, win.y / DESIGN.y)
	_canvas.scale = Vector2(s, s)
	_canvas.position = Vector2((win.x - DESIGN.x * s) * 0.5, win.y - DESIGN.y * s).floor()


func _process(delta: float) -> void:
	_toast_left = maxf(0.0, _toast_left - delta)
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var caster := player.caster
	var font := ThemeDB.fallback_font
	var y := DESIGN.y - SLOT - 62.0

	# elementos ligados
	for i in Elements.ORDER.size():
		var element := Elements.ORDER[i]
		var rect := Rect2(560.0 + i * 74.0, y + 24.0, 64, 64)
		var on := element in caster.elements
		_box(rect, Elements.color(element) if on else FRAME, 0.95 if on else 0.6)
		UiIcons.draw(_canvas, element, rect.position + Vector2(8, 8), 4.0, element, 1.0 if on else 0.4)
		_label(font, _key(StringName("element_%d" % (i + 1))), Vector2(rect.position.x, rect.end.y + 24), 64, 20,
				TEXT if on else MUTED)

	# ataque + habilidades
	var x := 830.0
	var fused := caster.fusion()
	var look: StringName = fused if fused != &"" else (&"mana" if caster.elements.is_empty() else caster.elements[0])
	_slot(font, Vector2(x, y), &"attack", StringName(String(fused) + "_ataque") if fused != &"" else look, look,
			caster.attack_name(), 0.0, 1.0)
	x += SLOT + 22.0
	for slot: StringName in ElementCaster.SLOTS:
		var id := caster.skill_id(slot)
		var tint: StringName = &"mana"
		var name := "—"
		var left := 0.0
		var total := 1.0
		if id != &"":
			tint = Elements.of_skill(id)
			name = caster.skill_name(id)
			left = caster.cooldown_left(id)
			total = Elements.COOLDOWNS[id]
		_slot(font, Vector2(x, y), ElementCaster.ACTIONS[slot], id, tint, name, left, total)
		x += SLOT + 22.0

	_label(font, "%s: árvore de elementos" % _key(&"elements_menu"), Vector2(1310, y + 62), 420, 24, MUTED,
			HORIZONTAL_ALIGNMENT_LEFT)
	if crystal and crystal.near and PixelView.current:
		var at := PixelView.current.world_to_screen(crystal.global_position + Vector3.UP * 2.3)
		at = (at - _canvas.position) / _canvas.scale
		_label(font, "%s: abrir o cristal" % _key(&"interact"), at - Vector2(250, 0), 500, 30, TEXT)
	if _toast_left > 0.0:
		_label(font, _toast, Vector2(360, y - 54), 1200, 34,
				Color(TEXT, minf(1.0, _toast_left * 2.0)))


func _slot(font: Font, pos: Vector2, action: StringName, icon: StringName, tint: StringName,
		title: String, left: float, total: float) -> void:
	var rect := Rect2(pos, Vector2(SLOT, SLOT))
	var empty := icon == &""
	_box(rect, FRAME if empty else Elements.color(tint, "dark" if left > 0.0 else "main"), 0.9)
	if not empty:
		UiIcons.draw(_canvas, icon, pos + Vector2(16, 16), 5.0, tint, 0.35 if left > 0.0 else 1.0)
	if left > 0.0:
		var h := SLOT * clampf(left / total, 0.0, 1.0)
		_canvas.draw_rect(Rect2(pos.x, pos.y + SLOT - h, SLOT, h), Color(0, 0, 0, 0.55))
		_label(font, str(ceili(left)), pos + Vector2(0, 60), SLOT, 38, TEXT)
	_label(font, _key(action), pos + Vector2(0, -8), SLOT, 22, TEXT if not empty else MUTED)
	var lines := _split(font, title, SLOT + 14.0, 16)
	for i in lines.size():
		_label(font, lines[i], pos + Vector2(-11, SLOT + 22 + i * 18), SLOT + 22, 16, TEXT if not empty else MUTED)


## Nome comprido vira duas linhas, cortado onde elas ficam mais parecidas.
func _split(font: Font, text: String, width: float, size: int) -> PackedStringArray:
	var wide := func(t: String) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var words := text.split(" ")
	if words.size() < 2 or wide.call(text) <= width:
		return [text]
	var best := PackedStringArray()
	var least := INF
	for i in range(1, words.size()):
		var pair: PackedStringArray = [" ".join(words.slice(0, i)), " ".join(words.slice(i))]
		var longest := maxf(wide.call(pair[0]), wide.call(pair[1]))
		if longest < least:
			least = longest
			best = pair
	return best


func _box(rect: Rect2, border: Color, alpha: float) -> void:
	_canvas.draw_rect(rect, Color(BG, 0.82))
	_canvas.draw_rect(rect.grow(-2), Color(border, alpha), false, 4.0)


func _label(font: Font, text: String, pos: Vector2, width: float, size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	_canvas.draw_string_outline(font, pos, text, align, width, size, 6, Color(BG, color.a))
	_canvas.draw_string(font, pos, text, align, width, size, color)


func _key(action: StringName) -> String:
	var event := InputSetup.get_binding(action, 0)
	if event == null:
		event = InputSetup.get_binding(action, 1)
	var text := InputSetup.event_text(event)
	return {"Mouse esquerdo": "Clique", "Mouse direito": "Clique dir."}.get(text, text)
