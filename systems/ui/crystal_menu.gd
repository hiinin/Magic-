extends "res://systems/ui/tree_screen.gd"
## A escolha que o cristal do meio do mapa abre: árvore de elementos ou árvore
## básica. O jogo fica visível atrás, com a câmera no cristal se abrindo.

const TreeCrystal := preload("res://systems/map/tree_crystal.gd")
const Talents := preload("res://systems/talents/mage_talents.gd")

var crystal: TreeCrystal
var camera: PixelCamera
var element_tree: CanvasLayer
var basic_tree: CanvasLayer

var _cards: Array[Card] = []


## Cartão grande de uma árvore, com um desenho pequeno dela.
class Card extends Button:
	var title := ""
	var about := ""
	var now := ""          # o que está ligado
	var color := Color.WHITE
	## Traços [de, para, cor] e pontos [onde, raio, cor] do desenho.
	var strokes: Array = []
	var dots: Array = []
	var sky := false       # estrelas de quatro pontas em vez de bolas

	func _ready() -> void:
		flat = true
		for s in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			event.connect(queue_redraw)
		mouse_entered.connect(grab_focus)

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(PANEL.lightened(0.06) if hot else PANEL, 0.96))
		draw_rect(rect.grow(-3), color if hot else GOLD.darkened(0.4), false, 7.0 if hot else 4.0)
		if sky:  # poeira de estrelas no fundo
			for i in 46:
				var at := Vector2(fposmod(i * 137.5, 470.0) + 25.0, fposmod(i * 83.7, 400.0) + 25.0).snapped(Vector2(3, 3))
				draw_rect(Rect2(at, Vector2(3, 3)), Color(TEXT, 0.16 + 0.3 * fposmod(i * 0.37, 1.0)))
		for s: Array in strokes:
			draw_line(s[0], s[1], Color(s[2], 1.0 if hot else 0.65), 3.0 if sky else 5.0)
		for d: Array in dots:
			if sky:
				_star(d[0], d[1], d[2] if hot else (d[2] as Color).darkened(0.2))
				continue
			draw_circle(d[0], d[1], BG)
			draw_circle(d[0], d[1] - 4.0, d[2] if hot else (d[2] as Color).darkened(0.25))
		draw_string(UiFonts.TITLE_FONT, Vector2(0, 470), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, UiFonts.TITLE, color)
		draw_multiline_string(UiFonts.TEXT_FONT, Vector2(15, 524), about, HORIZONTAL_ALIGNMENT_CENTER, size.x - 30, UiFonts.TEXT, -1, TEXT)
		draw_string(UiFonts.TEXT_FONT, Vector2(0, size.y - 34), now, HORIZONTAL_ALIGNMENT_CENTER, size.x, UiFonts.TEXT, GOLD)

	func _star(at: Vector2, r: float, tint: Color) -> void:
		draw_circle(at, r * 1.9, Color(tint, 0.16))
		var out := PackedVector2Array()
		for i in 8:
			out.append(at + Vector2.from_angle(TAU * i / 8.0) * (r * 1.7 if i % 2 == 0 else r * 0.52))
		draw_colored_polygon(out, tint)
		draw_circle(at, r * 0.42, Color.WHITE)


func _init() -> void:
	dim = 0.35


func _process(_delta: float) -> void:
	# mesmo pausado: com o jogo parado ninguém está "perto"
	crystal.near = crystal.visible and not get_tree().paused \
			and Combat.flat_distance(player.global_position, crystal.global_position) <= TreeCrystal.REACH


func _input(event: InputEvent) -> void:
	if visible:
		super(event)
	elif crystal.near and not get_tree().paused and not event.is_echo() and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		open()


func open(from: Node = null) -> void:
	super(from)
	if not crystal.opened:
		Sfx.play(&"mundo/cristal_abre")
	crystal.opened = true
	# a câmera vai até o cristal, que fica entre os dois cartões
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	camera.target = crystal


func close() -> void:
	super()
	leave()


## Voltou ao jogo (daqui ou de uma das árvores).
func leave() -> void:
	crystal.opened = false
	camera.process_mode = Node.PROCESS_MODE_INHERIT
	camera.target = player


func _pick(tree: CanvasLayer) -> void:
	_hide()
	tree.open(self)


func _build() -> void:
	_label(Vector2(460, 14), Vector2(1000, 86), "Cristal do Mago", UiFonts.HUGE, GOLD, true)
	_label(Vector2(460, 108), Vector2(1000, 34), "Escolha uma árvore", UiFonts.TEXT, TEXT, true)
	_label(Vector2(460, 1010), Vector2(1000, 34), "%s voltar ao jogo" % KeyFont.inline("Esc"), UiFonts.TEXT, MUTED, true)

	var elements := _card(150, "Elementos", "O que o mago lança:\nataque, habilidades e fusões.", Color("b59cff"), element_tree)
	# um pedaço do céu: três constelações saindo da mesma estrela
	var middle := Vector2(260, 262)
	for i in Elements.ORDER.size():
		var color := Elements.color(Elements.ORDER[i])
		var spin := Transform2D(TAU / 3.0 * ([2, 0, 1][i] as int) - PI / 2.0, middle)
		var at: Array = []
		for p: Array in [[0, 0], [52, 0], [92, -30], [96, 26], [140, -44], [134, 6], [152, 46], [186, -8]]:
			at.append(spin * Vector2(p[0], p[1]))
		for link: Array in [[0, 1], [1, 2], [1, 3], [2, 4], [2, 5], [3, 5], [3, 6], [4, 7], [5, 7], [6, 7]]:
			elements.strokes.append([at[link[0]], at[link[1]], color])
		for n in range(1, at.size()):
			elements.dots.append([at[n], 13.0 if n == 7 else 8.0, color])
	for id: StringName in Elements.FUSIONS:
		var pair: Array = Elements.FUSIONS[id].elements
		var side := Vector2.ZERO
		for e: StringName in pair:
			side += Vector2.from_angle(TAU / 3.0 * ([2, 0, 1][Elements.ORDER.find(e)] as int) - PI / 2.0)
		elements.dots.append([middle + side.normalized() * 128.0, 10.0, Elements.color(id)])
	elements.dots.append([middle, 17.0, Color("e6dcff")])
	elements.sky = true

	var basic := _card(1250, "Básica", "Como o mago joga:\nmovimento, dash e tiro.", Color("5fd6a8"), basic_tree)
	for i in Talents.BRANCHES.size():
		var color: Color = Talents.BRANCHES[i].color
		var x := 105.0 + 155.0 * i
		basic.strokes.append([Vector2(260, 390), Vector2(x, 320), color])
		basic.strokes.append([Vector2(x, 320), Vector2(x, 210), color])
		for side: float in [-38.0, 38.0]:
			basic.strokes.append([Vector2(x, 210), Vector2(x + side, 110), color])
			basic.dots.append([Vector2(x + side, 110), 24.0, color])
		basic.dots.append([Vector2(x, 320), 20.0, color])
		basic.dots.append([Vector2(x, 210), 24.0, color])
	basic.dots.append([Vector2(260, 390), 22.0, Color("8f5cf0")])
	_first = elements


func _card(x: float, title: String, text: String, color: Color, tree: CanvasLayer) -> Card:
	var card := Card.new()
	card.title = title
	card.about = text
	card.color = color
	card.position = Vector2(x, 190)
	card.size = Vector2(520, 700)
	Sfx.wire(card)
	card.pressed.connect(_pick.bind(tree))
	_frame.add_child(card)
	_cards.append(card)
	return card


func _refresh() -> void:
	var list := player.caster.elements
	if list.is_empty():
		_cards[0].now = "Sem elemento"
	else:
		_cards[0].now = " + ".join(list.map(func(id: StringName) -> String: return Elements.NAMES[id]))
	var on := player.talents.count()
	_cards[1].now = "Nenhum nó ligado" if on == 0 else ("1 nó ligado" if on == 1 else "%d nós ligados" % on)
	for card in _cards:
		card.queue_redraw()
