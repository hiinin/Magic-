extends CanvasLayer
## Base das telas de árvore (elementos, básica e a escolha do cristal): pausa
## o jogo, encaixa o desenho de 1920x1080 na janela e tem as peças prontas
## (nós, textos, painel da direita com o mago).
##
## Aberta pelo cristal, o Esc volta para a escolha; Tab, a tecla de interagir
## e o botão "Testar no jogo" fecham tudo.
##
## Sem class_name de propósito: quem usa estende ou faz preload deste arquivo.

const Sfx := preload("res://systems/audio/sfx.gd")
const DESIGN := Vector2(1920, 1080)
const BG := Color("120a1a")
const PANEL := Color("1d1430")
const GOLD := Color("e8b13a")
const TEXT := Color("f3e9d2")
const MUTED := Color("a99ec0")

enum Shape { CIRCLE, DIAMOND_SMALL, DIAMOND_BIG, STAR, TRIANGLE }

var player: Player
## Barra de baixo, escondida enquanto a tela está aberta.
var hud: CanvasLayer
## Transparência do fundo.
var dim := 0.96

var _frame: Control
var _lines: Control
var _nodes: Array[TreeNode] = []
var _info_title: Label
var _info_sub: Label
var _info_text: Label
var _summary_title: Label
var _summary: Label
var _preview: MageModel
var _preview_view: SubViewport
var _status: Label
var _hint: Label
## Quem recebe o foco ao abrir (teclado e controle).
var _first: Control
## A escolha do cristal, se foi ela que abriu esta tela.
var _back: Node


class TreeNode extends Button:
	var shape := Shape.CIRCLE
	var color := Color.WHITE
	var state := 0        # 0 apagado, 1 ligado, 2 bloqueado (precisa ser puro), 3 em breve
	var level := 0        # nós com níveis: quantos já tem...
	var levels := 1       # ...de quantos

	func _ready() -> void:
		flat = true
		for s in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := size * 0.5
		var line := color if state == 1 else Color(color.darkened([0.35, 0.0, 0.6, 0.65][state]), 1.0)
		var fill := Color(color.darkened(0.45), 1.0) if state == 1 else Color(0.07, 0.04, 0.1, 1.0)
		var r := size.x * 0.5 - 6.0
		var hot := is_hovered() or has_focus()
		var points := PackedVector2Array()
		match shape:
			Shape.CIRCLE:
				for i in 25:
					points.append(c + Vector2.from_angle(TAU * i / 24.0) * r * 0.8)
			Shape.DIAMOND_SMALL, Shape.DIAMOND_BIG:
				points = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 1.15, 0),
						c + Vector2(0, r), c + Vector2(-r * 1.15, 0), c + Vector2(0, -r)])
			Shape.STAR:
				for i in 11:
					var a := TAU * i / 10.0 - PI / 2.0
					points.append(c + Vector2.from_angle(a) * r * (1.05 if i % 2 == 0 else 0.48))
			Shape.TRIANGLE:
				points = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.75),
						c + Vector2(-r, r * 0.75), c + Vector2(0, -r)])
		draw_colored_polygon(points.slice(0, points.size() - 1), fill)
		draw_polyline(points, line, 7.0 if state == 1 else 5.0)
		if hot:
			var ring := PackedVector2Array()
			for p in points:
				ring.append(c + (p - c) * 1.28)
			draw_polyline(ring, Color.WHITE, 3.0)
		if state == 1:
			draw_circle(c, 5.0, color.lightened(0.6))
		elif state == 2:
			draw_line(c + Vector2(-8, -8), c + Vector2(8, 8), line, 4.0)
			draw_line(c + Vector2(8, -8), c + Vector2(-8, 8), line, 4.0)
		elif state == 3:
			for i: int in [-1, 0, 1]:
				draw_circle(c + Vector2(i * 9.0, 0), 3.0, line)
		if levels > 1:
			for i in levels:
				var pip := Rect2(c + Vector2((i - (levels - 1) * 0.5) * 13.0 - 5.0, r + 5.0), Vector2(10, 8))
				draw_rect(pip, color if i < level else Color(line, 0.35))


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.color = Color(BG, dim)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_frame = Control.new()
	_frame.size = DESIGN
	add_child(_frame)
	_lines = Control.new()
	_lines.size = DESIGN
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_frame.add_child(_lines)
	_build()
	visible = false
	get_viewport().size_changed.connect(_fit)
	_fit()


## Cada tela monta e atualiza o que é dela.
func _build() -> void:
	pass


func _refresh() -> void:
	pass


func _draw_lines() -> void:
	pass


func is_open() -> bool:
	return visible


## `from` = a escolha do cristal, quando é ela que abre.
func open(from: Node = null) -> void:
	_back = from
	visible = true
	Sfx.play(&"ui/abre")
	get_tree().paused = true
	if hud:
		hud.visible = false
	if _preview:
		_preview.rotation.y = 0.35
		_preview_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _status:
		_status.text = ""
	if _hint:
		_hint.text = "Esc: outra árvore" if from else ""
	_refresh()
	if _first:
		_first.grab_focus.call_deferred()


## Fecha tudo e volta ao jogo.
func close() -> void:
	_hide()
	Sfx.play(&"ui/fecha")
	get_tree().paused = false
	if hud:
		hud.visible = true
	if _back:
		_back.leave()
		_back = null


## Um passo para trás: a escolha do cristal, ou o jogo.
func go_back() -> void:
	if _back == null:
		close()
		return
	var menu := _back
	_back = null
	_hide()
	menu.open()


func _hide() -> void:
	visible = false
	if _preview_view:
		_preview_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed(InputSetup.PAUSE):
		get_viewport().set_input_as_handled()
		go_back()
	elif event.is_action_pressed(&"elements_menu") or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if not visible or _preview == null:
		return
	_preview.rotation.y += delta * 0.8
	_preview.animate(delta, 0.0, 1.0)


func _show_info(title: String, sub: String, text: String, color: Color) -> void:
	_info_title.text = title
	_info_title.add_theme_color_override("font_color", color)
	_info_sub.text = sub
	_info_text.text = text


# ---------------------------------------------------------------- peças

## Painel da direita: o mago como está, o resumo, o nó apontado e os botões.
## `x` e `wide` = onde ele começa e a largura; `zoom` = tamanho do mago nele.
func _side_panel(on_clear: Callable, x := 1280.0, wide := 610.0, zoom := 4.0) -> void:
	_panel(Rect2(x, 24, wide, 1032))
	_preview_view = _make_preview()
	_preview_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_frame.add_child(_preview_view)
	var picture := TextureRect.new()
	picture.texture = _preview_view.get_texture()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(_preview_view.size) * zoom
	picture.position = Vector2(x + (wide - picture.size.x) * 0.5, 36)
	_frame.add_child(picture)

	var left := x + 30.0
	var inner := wide - 58.0
	var top := 44.0 + picture.size.y
	_summary_title = _label(Vector2(x + 20, top), Vector2(wide - 40, 44), "", 34, GOLD, true)
	_summary = _label(Vector2(left, top + 56), Vector2(inner, 250), "", 21, TEXT)
	_info_title = _label(Vector2(left, top + 328), Vector2(inner, 36), "Passe o mouse num nó", 28, GOLD)
	_info_sub = _label(Vector2(left, top + 368), Vector2(inner, 26), "", 19, MUTED)
	_info_text = _label(Vector2(left, top + 402), Vector2(inner, 100), "", 21, TEXT)
	_status = _label(Vector2(left, 948), Vector2(inner, 30), "", 20, GOLD)
	_hint = _label(Vector2(40, 112), Vector2(520, 30), "", 22, MUTED)

	var clear := _button("Limpar", on_clear)
	clear.position = Vector2(left, 984)
	clear.size.x = minf(170.0, inner * 0.36)
	var back := _button("Testar no jogo", close)
	back.position = Vector2(left + clear.size.x + 20.0, 984)
	back.size.x = inner - clear.size.x - 20.0


func _node(center: Vector2, side: float, shape: Shape, color: Color) -> TreeNode:
	var n := TreeNode.new()
	n.shape = shape
	n.color = color
	n.size = Vector2(side, side)
	n.position = center - n.size * 0.5
	Sfx.wire(n, &"")  # o clique de cada nó depende do que ele faz
	_frame.add_child(n)
	_nodes.append(n)
	return n


func _hook_info(node: TreeNode, title: String, sub: String, text: String, color: Color) -> void:
	var show := _show_info.bind(title, sub, text, color)
	node.mouse_entered.connect(show)
	node.focus_entered.connect(show)


func _label(pos: Vector2, size: Vector2, text: String, font_size: int, color: Color, centered := false) -> Label:
	var l := Label.new()
	l.position = pos
	l.custom_minimum_size = Vector2(size.x, 0)
	l.size = size
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", BG)
	l.add_theme_constant_override("outline_size", 6)
	_frame.add_child(l)
	return l


func _panel(rect: Rect2) -> void:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = GOLD.darkened(0.3)
	s.set_border_width_all(4)
	p.add_theme_stylebox_override("panel", s)
	_frame.add_child(p)


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.size = Vector2(170, 56)
	b.add_theme_font_size_override("font_size", 26)
	Sfx.wire(b)
	b.pressed.connect(on_press)
	_frame.add_child(b)
	return b


## O mago numa cena própria, desenhado pequeno e ampliado (mesmo pixel).
func _make_preview() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(110, 100)
	view.own_world_3d = true
	view.transparent_bg = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.04, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.32, 0.46)
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	view.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 0.9
	view.add_child(sun)
	_preview = MageModel.new()
	view.add_child(_preview)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.35
	cam.rotation_degrees = Vector3(-18, 0, 0)
	cam.position = Vector3(0, 0.95, 0) + Basis.from_euler(Vector3(deg_to_rad(-18), 0, 0)).z * 8.0
	view.add_child(cam)
	cam.current = true
	return view


func _fit() -> void:
	var win := get_viewport().get_visible_rect().size
	var s := minf(win.x / DESIGN.x, win.y / DESIGN.y)
	_frame.scale = Vector2(s, s)
	_frame.position = ((win - DESIGN * s) * 0.5).floor()
