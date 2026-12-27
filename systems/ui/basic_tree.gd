extends "res://systems/ui/tree_screen.gd"
## Tela da árvore básica: três ramos (Movimento, Tiro e Destino) que mudam como
## o mago joga. Clique sobe um nível; no máximo, volta a zero. No topo de cada
## ramo há dois nós finais e só um fica ligado.

const Talents := preload("res://systems/talents/mage_talents.gd")

const BRANCH_X := {&"movimento": 250.0, &"tiro": 650.0, &"destino": 1050.0}
const ROOT := Vector2(650, 978)
const SMALL_Y := 780.0
const MIDDLE_Y := 570.0
const FINAL_Y := 368.0

var _spots := {}  # nó -> posição


func _ready() -> void:
	super()
	player.talents.changed.connect(_refresh)
	player.talents.message.connect(func(text: String) -> void: _status.text = text)


func _press(id: StringName) -> void:
	_status.text = ""
	var ok := player.talents.press(id)
	Sfx.play((&"ui/liga" if player.talents.has(id) else &"ui/desliga") if ok else &"ui/negado")


func _clear() -> void:
	if player.talents.count() > 0:
		Sfx.play(&"ui/desliga")
	player.talents.clear()


func _build() -> void:
	_label(Vector2(40, 24), Vector2(520, 50), "Árvore básica", 42, GOLD)
	_label(Vector2(40, 80), Vector2(700, 30), "Clique sobe um nível · no máximo 2 nós finais", 22, MUTED)

	var root := _node(ROOT, 70, Shape.TRIANGLE, Color("8f5cf0"))
	root.state = 1
	root.pressed.connect(_clear)
	_hook_info(root, "O Mago", "Início", "Como ele joga. Clique para desligar tudo.", Color("b59cff"))
	_label(ROOT + Vector2(50, 0), Vector2(220, 30), "O Mago", 24, Color("b59cff"))

	for branch: Dictionary in Talents.BRANCHES:
		var x: float = BRANCH_X[branch.id]
		_label(Vector2(x - 190, 170), Vector2(380, 44), branch.name, 34, branch.color, true)
		_label(Vector2(x - 190, 216), Vector2(380, 30), "escolha 1 dos 2", 19, MUTED, true)
		var row := {Talents.Kind.SMALL: 0, Talents.Kind.MIDDLE: 0, Talents.Kind.FINAL: 0}
		for id: StringName in Talents.NODES:
			var data: Dictionary = Talents.NODES[id]
			if data.branch != branch.id:
				continue
			var side := -1.0 if row[data.kind] == 0 else 1.0
			row[data.kind] += 1
			match data.kind:
				Talents.Kind.SMALL: _add(id, Vector2(x + 88.0 * side, SMALL_Y), 68, Shape.CIRCLE, branch)
				Talents.Kind.MIDDLE: _add(id, Vector2(x, MIDDLE_Y), 84, Shape.DIAMOND_BIG, branch)
				Talents.Kind.FINAL: _add(id, Vector2(x + 95.0 * side, FINAL_Y), 104, Shape.STAR, branch)
	_side_panel(_clear)


func _add(id: StringName, at: Vector2, side: float, shape: Shape, branch: Dictionary) -> void:
	var data: Dictionary = Talents.NODES[id]
	var node := _node(at, side, shape, branch.color)
	node.set_meta("talent", id)
	node.levels = data.max
	node.pressed.connect(_press.bind(id))
	_spots[id] = at
	var ready := Talents.is_ready(id)
	var kind: String = ["Nó pequeno · até %d níveis" % data.max, "Nó médio", "Nó final"][data.kind]
	_hook_info(node, data.name, "%s · %s%s" % [branch.name, kind, "" if ready else " · em breve"],
			data.text if ready else "%s\n%s" % [data.text, data.needs], branch.color)
	# o nome fica onde nenhuma linha passa: embaixo, do lado ou em cima
	var spot := Vector2(-90, side * 0.5 + 14.0)
	if data.kind == Talents.Kind.MIDDLE:
		spot = Vector2(side * 0.5 + 16.0, -14.0 if ready else -26.0)
	elif data.kind == Talents.Kind.FINAL:
		spot = Vector2(-90, -side * 0.5 - (30.0 if ready else 58.0))
	_label(at + spot, Vector2(180, 24), data.name if ready else data.name + "\n(em breve)", 18,
			TEXT if ready else MUTED, data.kind != Talents.Kind.MIDDLE)
	if _first == null:
		_first = node


func _refresh() -> void:
	var talents := player.talents
	for n in _nodes:
		if n.has_meta("talent"):
			var id: StringName = n.get_meta("talent")
			n.level = talents.level(id)
			n.state = 3 if not Talents.is_ready(id) else (1 if n.level > 0 else 0)
			n.queue_redraw()
	_lines.queue_redraw()
	_preview.set_elements(player.caster.elements)

	var on := talents.count()
	_summary_title.text = "Sem melhorias" if on == 0 else ("1 nó ligado" if on == 1 else "%d nós ligados" % on)
	var second := "sim, com metade do dano" if talents.has(Talents.TIRO_DUPLO) else "não"
	_summary.text = "\n".join([
		"Velocidade: %.1f blocos por segundo" % player.speed,
		"Dash: %d guardado%s, volta em %.2f s" % [talents.max_dashes(), "s" if talents.max_dashes() > 1 else "",
				player.dash_cooldown],
		"Ataques por segundo: %.1f" % (1.0 / player.attack_interval),
		"Alcance do ataque: +%d%%" % roundi((talents.reach_mult() - 1.0) * 100.0),
		"Segundo tiro: %s" % second,
		"",
		"Nós finais: %d de %d" % [talents.finals().size(), Talents.MAX_FINALS],
	]).replace(".", ",")


func _draw_lines() -> void:
	for branch: Dictionary in Talents.BRANCHES:
		var x: float = BRANCH_X[branch.id]
		var fork := Vector2(x, SMALL_Y)
		var small: Array = []
		var middle: StringName
		var finals: Array = []
		for id: StringName in Talents.NODES:
			if Talents.NODES[id].branch == branch.id:
				match Talents.NODES[id].kind:
					Talents.Kind.SMALL: small.append(id)
					Talents.Kind.MIDDLE: middle = id
					Talents.Kind.FINAL: finals.append(id)
		var lit := small.any(player.talents.has)
		_line(ROOT, Vector2(x, 900), branch.color, lit)
		_line(Vector2(x, 900), fork, branch.color, lit)
		for id: StringName in small:
			_line(fork, _spots[id], branch.color, player.talents.has(id))
			_line(_spots[id], _spots[middle], branch.color, player.talents.has(id) and player.talents.has(middle))
		for id: StringName in finals:
			_line(_spots[middle], _spots[id], branch.color, player.talents.has(id) and player.talents.has(middle))


func _line(from: Vector2, to: Vector2, color: Color, lit: bool) -> void:
	_lines.draw_line(from, to, Color(color, 0.9 if lit else 0.22), 6.0 if lit else 3.0)
