class_name ElementTree
extends "res://systems/ui/tree_screen.gd"
## Tela da árvore de elementos (cristal ou Tab). Pausa o jogo. Clique em qualquer nó de
## uma coluna liga ou desliga o elemento; clique numa estrela liga os dois
## daquela fusão. À direita, o mago como está agora e o que ele faz.

const COLUMN_X := {Elements.RAIO: 230.0, Elements.FOGO: 650.0, Elements.GELO: 1070.0}
const NODE_Y := [860.0, 780.0, 700.0, 604.0, 500.0, 418.0, 336.0, 234.0]
const STARS := {
	Elements.PLASMA: Vector2(490, 440),
	Elements.VAPOR: Vector2(910, 440),
	Elements.TORMENTA: Vector2(650, 96),
}
const SHAPES := [Shape.CIRCLE, Shape.DIAMOND_SMALL, Shape.CIRCLE, Shape.DIAMOND_BIG,
		Shape.CIRCLE, Shape.DIAMOND_SMALL, Shape.CIRCLE, Shape.DIAMOND_BIG]


func _ready() -> void:
	super()
	player.caster.changed.connect(_refresh)
	player.caster.message.connect(func(text: String) -> void: _status.text = text)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if not visible:
		# com o menu do Esc aberto, o Tab é do menu
		if event.is_action_pressed(&"elements_menu") and not get_tree().paused:
			get_viewport().set_input_as_handled()
			open()
		return
	super(event)


func _toggle(element: StringName) -> void:
	_status.text = ""
	if not player.caster.toggle(element):
		Sfx.play(&"ui/negado")
	elif element in player.caster.elements:
		_chime()
	else:
		Sfx.play(&"ui/desliga")


## Cada elemento, e cada fusão, tem o seu acorde.
func _chime() -> void:
	var caster := player.caster
	Sfx.play(StringName("ui/no_" + (caster.elements[0] if caster.is_pure() else caster.fusion())))


func _clear() -> void:
	if not player.caster.elements.is_empty():
		Sfx.play(&"ui/no_mana")
	player.caster.set_elements([])


func _pick_fusion(id: StringName) -> void:
	_status.text = ""
	var list: Array = Elements.FUSIONS[id].elements
	player.caster.set_elements([] if player.caster.fusion() == id else list)
	if player.caster.elements.is_empty():
		Sfx.play(&"ui/desliga")
	else:
		_chime()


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


# ---------------------------------------------------------------- montagem

func _build() -> void:
	_label(Vector2(40, 24), Vector2(520, 50), "Árvore de elementos", 42, GOLD)
	_label(Vector2(40, 80), Vector2(520, 30), "Clique liga e desliga · máximo 2", 22, MUTED)

	var root := _node(Vector2(650, 978), 70, Shape.TRIANGLE, Color("8f5cf0"))
	root.pressed.connect(_clear)
	_hook_info(root, "Mana Pura", "Sem elemento", "O começo do mago. Clique para desligar tudo.", Color("b59cff"))
	_label(Vector2(700, 978), Vector2(220, 30), "Mana Pura", 24, Color("b59cff"))

	for element: StringName in Elements.ORDER:
		var x: float = COLUMN_X[element]
		var color := Elements.color(element)
		var column := _label(Vector2(x - 210, 842), Vector2(160, 36), Elements.NAMES[element], 28, color)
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

	_side_panel(_clear)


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
