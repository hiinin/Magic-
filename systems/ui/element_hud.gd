class_name ElementHud
extends CanvasLayer
## Barra do canto de baixo, à esquerda: o retrato do mago e as habilidades (Q, E, R) em
## molduras do elemento, com a vida e a mana por cima. Pronta, a habilidade fica erguida e
## colorida; em recarga, desce e fica cinza, com os segundos que faltam; sem mana para ela,
## fica azul escura. A barra de mana pisca quando enche. Também mostra avisos curtos e as
## teclas do cristal, do portão e da deusa.

const Sfx := preload("res://systems/audio/sfx.gd")
const MageView := preload("res://systems/ui/mage_view.gd")
const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const DESIGN := Vector2(1920, 1080)
const SLOT := 144.0
const LEFT := 36.0           # do canto da tela até a barra
const TOP := 879.0           # alto do retrato
const SLOT_Y := TOP - 6.0    # alto da moldura com a habilidade pronta
const DOWN := 24.0           # quanto ela desce na recarga
const LIFE_Y := TOP - 84.0
const MANA_Y := TOP - 42.0
const BG := Color("140b1c")
const TEXT := Color("f3e9d2")
const MUTED := Color("a99ec0")
const NO_MANA := Color(0.36, 0.44, 0.9)   # o ícone de quem não tem mana para sair
const BLINK := 0.5                        # quanto dura a piscada da mana cheia

var player: Player
## Cristal do meio do mapa: perto dele aparece a tecla de interagir.
var crystal: Node3D
## Portão da partida: perto dele aparece a tecla de iniciar.
var gate: Node3D
## Deusa: perto dela aparece a tecla da árvore de elementos.
var goddess: Node3D
var fountain: Node3D

var _canvas: Control
var _face: MageView
var _life := 1.0   # vida na barra, de 0 a 1: acompanha a do mago aos poucos
var _mana := 1.0
var _blink := 0.0  # segundos que faltam da piscada: a mana encheu
var _lack := 0.0   # 1 = acabou de faltar mana; o vazio da barra fica vermelho
var _toast := ""
var _toast_left := 0.0
var _lift := {}    # espaço -> 0 embaixo, 1 erguido
var _flash := {}   # espaço -> clarão de quando ela volta
var _waiting := {} # espaço -> habilidade que está recarregando
var _elements: Array = []


func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.size = DESIGN
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	_face = MageView.new(Vector2i(46, 43), 1.12, 0.95)
	_face.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_face)
	visibility_changed.connect(func() -> void:
		_face.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED)
	get_viewport().size_changed.connect(_fit)
	_fit()
	player.caster.message.connect(show_message)
	player.caster.out_of_mana.connect(func() -> void: _lack = 1.0)
	player.mana_filled.connect(func() -> void:
		_blink = BLINK
		if visible:
			Sfx.play(&"ui/mana_cheia"))
	player.caster.changed.connect(func() -> void:
		# cada estrela acesa também avisa; só troca de elemento merece letreiro
		var list := player.caster.elements
		if list == _elements:
			return
		_elements = list.duplicate()
		_face.mage.set_elements(_elements)
		# este anda curvado: sobe para o rosto ficar no meio
		_face.mage.position.y = 0.2 if player.caster.fusion() == Elements.PLASMA else 0.0
		if list.is_empty():
			show_message("Mana pura")
		elif list.size() == 1:
			show_message("%s: elemento puro" % Elements.TITLES[list[0]])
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
	_canvas.position = Vector2(0, win.y - DESIGN.y * s).floor()  # sempre no canto, em qualquer janela


func _process(delta: float) -> void:
	_toast_left = maxf(0.0, _toast_left - delta)
	_life = lerpf(_life, float(player.health) / player.max_health, 1.0 - exp(-10.0 * delta))
	var mana := player.mana / player.max_mana
	_mana = maxf(mana, lerpf(_mana, mana, 1.0 - exp(-10.0 * delta)))  # sobe junto, desce aos poucos
	_blink = maxf(0.0, _blink - delta)
	_lack = maxf(0.0, _lack - delta * 2.5)
	if not get_tree().paused:
		_face.mage.animate(delta, 0.0, 1.0)
	for slot: StringName in ElementCaster.SLOTS:
		var id := player.caster.skill_id(slot)
		var ready := id != &"" and player.caster.cooldown_left(id) <= 0.0
		var before: float = _lift.get(slot, 0.0)
		# desce de uma vez, sobe com calma
		_lift[slot] = move_toward(before, 1.0 if ready else 0.0, delta * (4.0 if ready else 8.0))
		if ready and before == 0.0:
			_flash[slot] = 1.0
		# avisa quem recarregou, não quem acabou de ser escolhida na árvore
		if not ready:
			_waiting[slot] = id
		elif _waiting.get(slot, &"") != &"":
			if _waiting[slot] == id and visible:
				Sfx.play(&"ui/suprema_pronta" if slot == &"r" else &"ui/pronta")
			_waiting[slot] = &""
		_flash[slot] = maxf(0.0, _flash.get(slot, 0.0) - delta * 2.8)
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var caster := player.caster
	var font := UiFonts.TEXT_FONT
	var fused := caster.fusion()
	var look: StringName = fused if fused != &"" else (&"mana" if caster.elements.is_empty() else caster.elements[0])
	_bar(LIFE_Y, look, &"vida", _life)
	_bar(MANA_Y, look, &"mana", _mana, _is_blinking(), _lack)
	var x := LEFT
	_canvas.draw_texture_rect(_face.get_texture(), Rect2(Vector2(x, TOP) + UiIcons.FACE_AT, UiIcons.FACE), false)
	_canvas.draw_texture_rect(UiIcons.portrait(look), Rect2(Vector2(x, TOP), UiIcons.PORTRAIT), false)
	x += UiIcons.PORTRAIT.x
	for slot: StringName in ElementCaster.SLOTS:
		var id := caster.skill_id(slot)
		var theme: StringName = Elements.of_skill(id) if id != &"" else &""
		_slot(font, x, ElementCaster.ACTIONS[slot], id, theme, caster.cooldown_left(id), not caster.has_mana(slot),
				_lift.get(slot, 0.0), _flash.get(slot, 0.0))
		x += SLOT

	if crystal and crystal.near and PixelView.current:
		_label(font, "%s: abrir o cristal" % _key(&"interact"), _on_screen(crystal.global_position + Vector3.UP * 2.3) - Vector2(250, 0), 500, UiFonts.TEXT, TEXT)
	if gate and gate.near and PixelView.current:
		_prompt(font, _key(&"start_game"), "Iniciar o jogo", _on_screen(gate.global_position + Vector3(0, 0, 0.7)))
	if goddess and goddess.near and PixelView.current:
		_prompt(font, _key(&"goddess"), "Árvore de elementos", _on_screen(goddess.global_position + Vector3(0, 0, 1.3)))
	if fountain and fountain.near and PixelView.current:
		_prompt(font, _key(&"fountain"), "Árvore de passivas", _on_screen(fountain.global_position + Vector3(0, 0, 1.2)))
	if _toast_left > 0.0:
		var wide := get_viewport().get_visible_rect().size.x / _canvas.scale.x
		_label(UiFonts.TITLE_FONT, _toast, Vector2(0, 960), wide, UiFonts.TITLE, Color(TEXT, minf(1.0, _toast_left * 2.0)))


## A piscada da mana cheia: dois clarões secos, sem meio-tom.
func _is_blinking() -> bool:
	var part := 1.0 - _blink / BLINK
	return _blink > 0.0 and (part < 0.35 or (part > 0.55 and part < 0.85))


## Barra de vida ou de mana. `part`: quanto está cheia, de 0 a 1. `white` = tudo aceso;
## `red` = quanto o vazio está vermelho.
func _bar(y: float, theme: StringName, what: StringName, part: float, white := false, red := 0.0) -> void:
	var inside := Rect2(Vector2(LEFT, y) + UiIcons.LIQUID_AT, UiIcons.LIQUID)
	_canvas.draw_rect(inside, BG.lerp(Color("c22840"), 0.85 * red))
	var full := UiIcons.liquid(what)
	# anda de pixel em pixel da arte
	var filled := Vector2(roundf(full.get_width() * part), full.get_height())
	if filled.x > 0.0:
		_canvas.draw_texture_rect_region(full, Rect2(inside.position, Vector2(inside.size.x * filled.x / full.get_width(), inside.size.y)), Rect2(Vector2.ZERO, filled))
	if white:
		_canvas.draw_rect(inside, Color("eafaff"))
	_canvas.draw_texture_rect(UiIcons.bar(theme), Rect2(Vector2(LEFT, y), UiIcons.BAR), false,
			Color(2.2, 2.2, 2.2) if white else Color.WHITE)


func _on_screen(point: Vector3) -> Vector2:
	return (PixelView.current.world_to_screen(point) - _canvas.position) / _canvas.scale


## Tecla e o que ela faz, numa plaquinha centrada em `at`.
func _prompt(font: Font, key: String, text: String, at: Vector2) -> void:
	var cap := maxf(44.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x + 22.0)
	var wide := cap + 16.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x
	var box := Rect2(at - Vector2(wide * 0.5 + 16, 34), Vector2(wide + 32, 68)).abs()
	_canvas.draw_rect(box, Color(BG, 0.9))
	_canvas.draw_rect(box.grow(-3), Color("8f6cff"), false, 3.0)
	_cap(font, key, Vector2(box.position.x + 16, at.y - 22), Vector2(cap, 44), UiFonts.TEXT, TEXT)
	_label(font, text, Vector2(box.position.x + 32 + cap, at.y + 10), wide, UiFonts.TEXT, TEXT, HORIZONTAL_ALIGNMENT_LEFT)


## Desenho de uma tecla.
func _cap(font: Font, key: String, pos: Vector2, size: Vector2, letter: int, color: Color) -> void:
	_canvas.draw_rect(Rect2(pos, size), BG)
	_canvas.draw_rect(Rect2(pos + Vector2(3, 3), size - Vector2(6, 9)), Color("453a5c"))
	_canvas.draw_rect(Rect2(pos + Vector2(3, 3), Vector2(size.x - 6, 3)), Color("7a6c9c"))
	_canvas.draw_rect(Rect2(pos + Vector2(3, size.y - 6), Vector2(size.x - 6, 3)), Color("2a2238"))
	_canvas.draw_string(font, pos + Vector2(0, size.y * 0.5 + letter * 0.33 - 2), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, letter, color)


## `left`: segundos que faltam; `poor`: falta mana; `lift`: 1 erguida e colorida, 0 embaixo e cinza.
func _slot(font: Font, x: float, action: StringName, icon: StringName, theme: StringName, left: float, poor: bool,
		lift: float, flash: float) -> void:
	var empty := icon == &""
	if empty:  # só desce quem está recarregando
		lift = 1.0
	# sobe passando um pouco do ponto
	var k := lift + 0.35 * sin(lift * PI) * lift
	var pos := Vector2(x, SLOT_Y + DOWN * (1.0 - k)).round()
	var grey := left > 0.0 or empty
	var inside := Rect2(pos + UiIcons.ICON_AT, Vector2.ONE * UiIcons.SIZE)
	if not empty:
		_canvas.draw_texture_rect(UiIcons.icon(icon, grey), inside, false, NO_MANA if poor and not grey else Color.WHITE)
	_canvas.draw_texture_rect(UiIcons.frame(theme, grey), Rect2(pos, UiIcons.FRAME), false)
	if left > 0.0:
		_number(ceili(left), inside.get_center())
	elif flash > 0.0:
		_canvas.draw_rect(inside, Color(Elements.color(theme, "core"), 0.75 * flash))
	var key := _key(action)
	# nome comprido ("Clique dir.") não cabe embaixo da moldura na letra grande
	var letter := UiFonts.TEXT if font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.TEXT).x < SLOT - 24.0 else UiFonts.SMALL
	var wide := maxf(42.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x + 18.0)
	_cap(font, key, pos + Vector2((SLOT - wide) * 0.5, 130), Vector2(wide, 42), letter, MUTED if grey or poor else TEXT)


## Número com o meio em `at`, no mesmo pixel dos ícones: a Jacquard 12 no triplo.
func _number(value: int, at: Vector2) -> void:
	const BIG := UiFonts.SMALL * 3
	var pos := Vector2(at.x - UiIcons.FRAME.x * 0.5, at.y + BIG * 0.27).round()
	_label(UiFonts.TEXT_FONT, str(value), pos, UiIcons.FRAME.x, BIG, Color.WHITE)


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
