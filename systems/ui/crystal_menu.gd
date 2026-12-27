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

	func _ready() -> void:
		flat = true
		for s in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			event.connect(queue_redraw)
		mouse_entered.connect(grab_focus)

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		var font := get_theme_default_font()
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(PANEL.lightened(0.06) if hot else PANEL, 0.96))
		draw_rect(rect.grow(-3), color if hot else GOLD.darkened(0.4), false, 7.0 if hot else 4.0)
		for s: Array in strokes:
			draw_line(s[0], s[1], Color(s[2], 1.0 if hot else 0.65), 5.0)
		for d: Array in dots:
			draw_circle(d[0], d[1], BG)
			draw_circle(d[0], d[1] - 4.0, d[2] if hot else (d[2] as Color).darkened(0.25))
		draw_string(font, Vector2(0, 470), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, color)
		draw_multiline_string(font, Vector2(35, 516), about, HORIZONTAL_ALIGNMENT_CENTER, size.x - 70, 23, -1, TEXT)
		draw_string(font, Vector2(0, size.y - 34), now, HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, GOLD)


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
	_label(Vector2(460, 40), Vector2(1000, 60), "Cristal do Mago", 52, GOLD, true)
	_label(Vector2(460, 108), Vector2(1000, 34), "Escolha uma árvore", 26, TEXT, true)
	_label(Vector2(460, 1010), Vector2(1000, 34), "Esc: voltar ao jogo", 22, MUTED, true)

	var elements := _card(150, "Elementos", "O que o mago lança:\nataque, habilidades e fusões.", Color("b59cff"), element_tree)
	var top := {}
	for i in Elements.ORDER.size():
		var element := Elements.ORDER[i]
		var color := Elements.color(element)
		var x := 130.0 + 130.0 * i
		elements.strokes.append([Vector2(260, 390), Vector2(x, 310), color])
		elements.strokes.append([Vector2(x, 310), Vector2(x, 130), color])
		for y: float in [310.0, 220.0, 130.0]:
			elements.dots.append([Vector2(x, y), 20.0 if y > 200.0 else 26.0, color])
		top[element] = x
	for id: StringName in [Elements.PLASMA, Elements.VAPOR]:
		var pair: Array = Elements.FUSIONS[id].elements
		var at := Vector2((top[pair[0]] + top[pair[1]]) * 0.5, 172)
		elements.dots.append([at, 15.0, Elements.color(id)])
	elements.dots.append([Vector2(260, 60), 15.0, Elements.color(Elements.TORMENTA)])
	elements.dots.append([Vector2(260, 390), 22.0, Color("8f5cf0")])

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
