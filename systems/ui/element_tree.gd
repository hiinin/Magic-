class_name ElementTree
extends CanvasLayer
## Tela da árvore de elementos (Tab). Pausa o jogo. Clique em qualquer nó de
## uma coluna liga ou desliga o elemento; clique numa estrela liga os dois
## daquela fusão. À direita, o mago como está agora e o que ele faz.

const DESIGN := Vector2(1920, 1080)
const BG := Color("120a1a")
const PANEL := Color("1d1430")
const GOLD := Color("e8b13a")
const TEXT := Color("f3e9d2")
const MUTED := Color("a99ec0")

const COLUMN_X := {Elements.RAIO: 230.0, Elements.FOGO: 650.0, Elements.GELO: 1070.0}
const NODE_Y := [860.0, 780.0, 700.0, 604.0, 500.0, 418.0, 336.0, 234.0]
const STARS := {
	Elements.PLASMA: Vector2(490, 440),
	Elements.VAPOR: Vector2(910, 440),
	Elements.TORMENTA: Vector2(650, 96),
}
enum Shape { CIRCLE, DIAMOND_SMALL, DIAMOND_BIG, STAR, TRIANGLE }
const SHAPES := [Shape.CIRCLE, Shape.DIAMOND_SMALL, Shape.CIRCLE, Shape.DIAMOND_BIG,
		Shape.CIRCLE, Shape.DIAMOND_SMALL, Shape.CIRCLE, Shape.DIAMOND_BIG]

var player: Player
## Barra de baixo, escondida enquanto a árvore está aberta.
var hud: CanvasLayer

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
var _first: TreeNode


class TreeNode extends Button:
	var shape := Shape.CIRCLE
	var color := Color.WHITE
	var state := 0        # 0 apagado, 1 ligado, 2 bloqueado (precisa ser puro)
	var caption := ""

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
		var line := color if state == 1 else Color(color.darkened(0.35 if state == 0 else 0.6), 1.0)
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


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	_preview_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_viewport().size_changed.connect(_fit)
	_fit()
	player.caster.changed.connect(_refresh)
	player.caster.message.connect(func(text: String) -> void: _status.text = text)


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	get_tree().paused = true
	if hud:
		hud.visible = false
	_preview.rotation.y = 0.35
	_preview_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_status.text = ""
	_refresh()
	_first.grab_focus.call_deferred()


func close() -> void:
	visible = false
	get_tree().paused = false
	if hud:
		hud.visible = true
	_preview_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if not visible:
		# com o menu do Esc aberto, o Tab é do menu
		if event.is_action_pressed(&"elements_menu") and not get_tree().paused:
			get_viewport().set_input_as_handled()
			open()
		return
	if event.is_action_pressed(&"elements_menu") or event.is_action_pressed(InputSetup.PAUSE):
		get_viewport().set_input_as_handled()
		close()
		return
	for action: StringName in ElementCaster.TOGGLES:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_toggle(ElementCaster.TOGGLES[action])


func _process(delta: float) -> void:
	if not visible or _preview == null:
		return
	_preview.rotation.y += delta * 0.8
	_preview.animate(delta, 0.0, 1.0)


func _toggle(element: StringName) -> void:
	_status.text = ""
	player.caster.toggle(element)


func _pick_fusion(id: StringName) -> void:
	_status.text = ""
	var list: Array = Elements.FUSIONS[id].elements
	player.caster.set_elements([] if player.caster.fusion() == id else list)


# ---------------------------------------------------------------- estado

func _refresh() -> void:
	var caster := player.caster
	for n in _nodes:
		var element: StringName = n.get_meta("element", &"")
		var fusion_id: StringName = n.get_meta("fusion", &"")
		if fusion_id != &"":
			n.state = 1 if caster.fusion() == fusion_id else 0
		elif element != &"":
			var on := element in caster.elements
			var pure_only: bool = n.get_meta("pure", false)
			n.state = 0 if not on else (2 if pure_only and not caster.is_pure() else 1)
		else:
			n.state = 1 if caster.elements.is_empty() else 0
		n.queue_redraw()
	_lines.queue_redraw()
	_preview.set_elements(caster.elements)
	_refresh_summary()


func _refresh_summary() -> void:
	var caster := player.caster
	var lines := PackedStringArray()
	if caster.elements.is_empty():
		_summary_title.text = "Mana pura"
		_summary_title.add_theme_color_override("font_color", Elements.color(&"mana"))
		lines.append("Sem elemento. Escolha 1 ou 2 colunas.")
		lines.append("")
		lines.append("1 elemento: mais dano, E e Suprema.")
		lines.append("2 elementos: ataque, Q, E e R viram outros.")
	else:
		var pure := caster.is_pure()
		var id: StringName = caster.elements[0] if pure else caster.fusion()
		_summary_title.text = "%s · %s" % [Elements.TITLES[id], "PURO" if pure else "FUSÃO"]
		_summary_title.add_theme_color_override("font_color", Elements.color(id))
		var first := caster.elements[0]
		lines.append("Ataque: %s" % caster.attack_name())
		for slot: StringName in ElementCaster.SLOTS:
			var key := InputSetup.event_text(InputSetup.get_binding(ElementCaster.ACTIONS[slot], 0))
			var skill := caster.skill_id(slot)
			lines.append("%s: %s (%d s)" % [key, caster.skill_name(skill), int(Elements.COOLDOWNS[skill])])
		lines.append("")
		if pure:
			lines.append("%s: %s" % [Elements.NODES[first][4].name, Elements.NODES[first][4].text])
		else:
			var reaction: Dictionary = Elements.FUSIONS[id].reaction
			lines.append("%s: %s" % [reaction.name, reaction.text])
	_summary.text = "\n".join(lines)


func _show_info(title: String, sub: String, text: String, color: Color) -> void:
	_info_title.text = title
	_info_title.add_theme_color_override("font_color", color)
	_info_sub.text = sub
	_info_text.text = text


# ---------------------------------------------------------------- montagem

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(BG, 0.96)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_frame = Control.new()
	_frame.size = DESIGN
	add_child(_frame)

	_lines = Control.new()
	_lines.size = DESIGN
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_frame.add_child(_lines)

	_label(Vector2(40, 24), Vector2(520, 50), "Árvore de elementos", 42, GOLD)
	_label(Vector2(40, 80), Vector2(520, 30), "Clique liga e desliga · máximo 2", 22, MUTED)

	var root := _node(Vector2(650, 978), 70, Shape.TRIANGLE, Color("8f5cf0"))
	root.pressed.connect(func() -> void: player.caster.set_elements([]))
	_hook_info(root, "Mana Pura", "Sem elemento", "O começo do mago. Clique para desligar tudo.", Color("b59cff"))
	_label(Vector2(700, 978), Vector2(220, 30), "Mana Pura", 24, Color("b59cff"))

	for element: StringName in Elements.ORDER:
		var x: float = COLUMN_X[element]
		var color := Elements.color(element)
		var index := Elements.ORDER.find(element) + 1
		var column := _label(Vector2(x - 210, 842), Vector2(160, 36), "%s  [%d]" % [Elements.NAMES[element], index], 28, color)
		column.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for i in 8:
			var data: Dictionary = Elements.NODES[element][i]
			var shape: Shape = SHAPES[i]
			var side := 84.0 if shape == Shape.DIAMOND_BIG else (48.0 if shape == Shape.DIAMOND_SMALL else 62.0)
			var node := _node(Vector2(x, NODE_Y[i]), side, shape, color)
			node.set_meta("element", element)
			node.set_meta("pure", data.get("pure", false))
			node.pressed.connect(_toggle.bind(element))
			var sub := "%s · %s%s" % [Elements.NAMES[element], data.key,
					" · só com 1 elemento" if data.get("pure", false) else (" · vira outro na fusão" if i in [0, 2] else "")]
			_hook_info(node, data.name, sub, data.text, color)
			_label(Vector2(x + 48, NODE_Y[i] - 14), Vector2(200, 28), data.name, 17, TEXT)
			if _first == null:
				_first = node
		# os dois losangos pequenos do topo (como no desenho)
		for s: int in [-1, 1]:
			var gem := _node(Vector2(x + 52 * s, NODE_Y[7] - 46), 34, Shape.DIAMOND_SMALL, color)
			gem.set_meta("element", element)
			gem.set_meta("pure", true)
			gem.focus_mode = Control.FOCUS_NONE
			gem.pressed.connect(_toggle.bind(element))

	for id: StringName in STARS:
		var at: Vector2 = STARS[id]
		var color := Elements.color(id)
		var data: Dictionary = Elements.FUSIONS[id]
		var pair := "%s + %s" % [Elements.NAMES[data.elements[0]], Elements.NAMES[data.elements[1]]]
		var star := _node(at, 92, Shape.STAR, color)
		star.set_meta("fusion", id)
		star.pressed.connect(_pick_fusion.bind(id))
		_hook_info(star, data.skill.name, "%s = %s · R" % [pair, Elements.NAMES[id]], data.skill.text, color)
		var below := _node(at + Vector2(0, 66), 40, Shape.DIAMOND_SMALL, color)
		below.set_meta("fusion", id)
		below.pressed.connect(_pick_fusion.bind(id))
		_hook_info(below, data.reaction.name, "%s · reação automática" % pair, data.reaction.text, color)
		# os golpes que mudam: ataque e a Q de cada elemento
		var row := at + (Vector2(390, -46) if id == Elements.TORMENTA else Vector2(0, 208))
		var golpes: Array = [["Ataque", data.attack], [Elements.NAMES[data.elements[0]], data.skills[data.elements[0]]],
				[Elements.NAMES[data.elements[1]], data.skills[data.elements[1]]]]
		for k in 3:
			var hit := _node(row + Vector2((k - 1) * 62, 0), 40, Shape.CIRCLE, color)
			hit.set_meta("fusion", id)
			hit.pressed.connect(_pick_fusion.bind(id))
			var what := "ataque" if k == 0 else "Q de %s transformada" % golpes[k][0]
			_hook_info(hit, golpes[k][1].name, "%s · %s" % [pair, what], golpes[k][1].text, color)
			_label(row + Vector2((k - 1) * 62 - 31, 18), Vector2(62, 22), golpes[k][0], 15, MUTED, true)
		if id == Elements.TORMENTA:
			_label(at + Vector2(62, -18), Vector2(220, 30), Elements.NAMES[id], 24, color)
		else:
			_label(at + Vector2(-90, -84), Vector2(180, 30), Elements.NAMES[id], 24, color, true)

	_label(Vector2(40, 510), Vector2(170, 60), "PURO\nsó 1 elemento", 20, GOLD)
	_label(Vector2(40, 700), Vector2(170, 60), "BASE\n1 ou 2", 20, MUTED)

	# painel da direita
	_panel(Rect2(1280, 24, 610, 1032))
	_preview_view = _make_preview()
	_frame.add_child(_preview_view)
	var picture := TextureRect.new()
	picture.texture = _preview_view.get_texture()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(1365, 36)
	picture.size = Vector2(440, 400)
	_frame.add_child(picture)

	_summary_title = _label(Vector2(1300, 444), Vector2(570, 44), "", 34, GOLD, true)
	_summary = _label(Vector2(1310, 500), Vector2(552, 250), "", 21, TEXT)
	_info_title = _label(Vector2(1310, 772), Vector2(552, 36), "Passe o mouse num nó", 28, GOLD)
	_info_sub = _label(Vector2(1310, 812), Vector2(552, 26), "", 19, MUTED)
	_info_text = _label(Vector2(1310, 846), Vector2(552, 100), "", 21, TEXT)
	_status = _label(Vector2(1310, 948), Vector2(552, 30), "", 20, GOLD)

	var clear := _button("Limpar", func() -> void: player.caster.set_elements([]))
	clear.position = Vector2(1310, 984)
	var back := _button("Testar no jogo (Tab)", close)
	back.position = Vector2(1500, 984)
	back.size.x = 362


func _draw_lines() -> void:
	var caster := player.caster
	for element: StringName in Elements.ORDER:
		var x: float = COLUMN_X[element]
		var on := element in caster.elements
		var color := Elements.color(element)
		_lines.draw_line(Vector2(650, 978), Vector2(x, NODE_Y[0]), Color(color, 0.9 if on else 0.22), 6.0 if on else 3.0)
		for i in 7:
			var lit := on and (i < 3 or caster.is_pure())
			_lines.draw_line(Vector2(x, NODE_Y[i]), Vector2(x, NODE_Y[i + 1]),
					Color(color, 0.9 if lit else 0.22), 6.0 if lit else 3.0)
	for id: StringName in STARS:
		var at: Vector2 = STARS[id]
		var on := caster.fusion() == id
		for element: StringName in Elements.FUSIONS[id].elements:
			var x: float = COLUMN_X[element]
			# a tormenta sai do topo das colunas, para não riscar os nomes
			var from := Vector2(x, NODE_Y[7] - 46.0 if id == Elements.TORMENTA else NODE_Y[3])
			var to := at + Vector2(0, 66 if id != Elements.TORMENTA else 0)
			_lines.draw_dashed_line(from, to, Color(Elements.color(id), 1.0 if on else 0.25), 5.0 if on else 3.0, 14.0)
	_lines.draw_dashed_line(Vector2(40, 552), Vector2(1250, 552), Color(GOLD, 0.35), 3.0, 18.0)


func _node(center: Vector2, side: float, shape: Shape, color: Color) -> TreeNode:
	var n := TreeNode.new()
	n.shape = shape
	n.color = color
	n.size = Vector2(side, side)
	n.position = center - n.size * 0.5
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
