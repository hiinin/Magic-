class_name PauseMenu
extends CanvasLayer
## Menu do Esc: pausa o jogo e abre Continuar / Configurações / Sair.
##
## Configurações tem as abas Atalhos e Som. A lista de atalhos é montada a
## partir de InputSetup.ACTIONS: ação nova entra lá e aparece aqui sozinha.
## Clique num atalho e aperte a nova tecla (ou botão do mouse); botão direito
## apaga; Esc cancela. O volume de cada canal fica salvo em Sfx.save_path.
##
## A tela é desenhada em 1920x1080 e escalada para caber na janela. O pergaminho
## e as peças são pixel art de art/pergaminho, feita por tools/pergaminho/pintar.mjs.

const Sfx := preload("res://systems/audio/sfx.gd")
const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const ART := "res://art/pergaminho/"
const PIXEL := 4            # cada pixel do desenho na tela: o mesmo do mundo
const ROLL := 120.0         # altura do rolo de cima, onde fica o título
const HINT := "Clique para trocar  ·  botão direito apaga  ·  Esc é sempre o menu"
const ACTION_WIDE := 440.0  # coluna dos nomes, nos atalhos
const DESIGN := Vector2(1920, 1080)
## Canais da aba Som: [canal, nome, o que entra nele].
const VOLUMES := [
	[&"Master", "Geral", "Tudo"],
	[&"Efeitos", "Efeitos", "Magias, tiros, passos, dash e golpes"],
	[&"Ambiente", "Ambiente", "O fundo de cada sala, tochas, lava e o mago parado"],
	[&"Interface", "Interface", "Menus, árvores e avisos"],
]

const C_INK := Color("35170f")     # textos
const C_MUTED := Color("74401f")   # detalhes
const C_WAX := Color("7a1324")     # títulos de coluna, números e avisos
const C_LIGHT := Color("fdf0d0")   # texto sobre a cera e a tinta roxa

var _frame: Control
var _main_panel: Control
var _settings_panel: Control
var _grid: GridContainer
var _status: Label
var _continue_btn: Button
var _slot_buttons := {}       # "acao:slot" -> Button
var _sliders := {}            # canal -> HSlider
var _tabs: TabContainer
var _filling := false         # pondo os valores nos controles, sem tocar nada
var _capture := {}            # {action, slot} enquanto espera a tecla
var _capture_frame := -1


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	get_viewport().size_changed.connect(_fit)
	_fit()


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	Sfx.play(&"ui/abre")
	get_tree().paused = true
	_show_main()


func close() -> void:
	_cancel_capture()
	visible = false
	Sfx.play(&"ui/fecha")
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not _capture.is_empty():
		_handle_capture(event)
		return
	if event.is_action_pressed(InputSetup.PAUSE) and not event.is_echo():
		get_viewport().set_input_as_handled()
		if not visible:
			open()
		elif _settings_panel.visible:
			_show_main()
		else:
			close()


# ---------------------------------------------------------------- telas

func _show_main() -> void:
	_cancel_capture()
	_main_panel.visible = true
	_settings_panel.visible = false
	_continue_btn.grab_focus.call_deferred()


func _show_settings() -> void:
	_main_panel.visible = false
	_settings_panel.visible = true
	_refresh_bindings()
	_refresh_volumes()
	_set_status("")
	_focus_tab.call_deferred()


## O foco (teclado e controle) vai para o primeiro item da aba aberta.
func _focus_tab() -> void:
	var first: Control = _slot_buttons.values()[0] if _tabs.current_tab == 0 else _sliders.values()[0]
	first.grab_focus()


func _on_tab_changed(_tab: int) -> void:
	_cancel_capture()
	_set_status("")
	Sfx.play(&"ui/clica")


# ---------------------------------------------------------------- volume

func _refresh_volumes() -> void:
	_filling = true
	for bus: StringName in _sliders:
		_sliders[bus].value = roundf(Sfx.levels[bus] * 100.0)
	_filling = false


func _on_volume(value: float, bus: StringName, number: Label) -> void:
	number.text = "%d%%" % roundi(value)
	if _filling:
		return
	Sfx.set_level(bus, value / 100.0)
	Sfx.save_levels()
	Sfx.sample(bus)


# ---------------------------------------------------------------- atalhos

func _start_capture(action: StringName, slot: int) -> void:
	_cancel_capture()
	_capture = {action = action, slot = slot}
	_capture_frame = Engine.get_process_frames()
	var b: Button = _slot_buttons["%s:%d" % [action, slot]]
	b.text = "Aperte a tecla…"
	_set_status("Aperte a nova tecla ou botão do mouse. Esc cancela.")


func _cancel_capture() -> void:
	if _capture.is_empty():
		return
	_capture = {}
	_refresh_bindings()
	_set_status("")


func _handle_capture(event: InputEvent) -> void:
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	if key and key.pressed and not key.echo:
		get_viewport().set_input_as_handled()
		if InputSetup.is_reserved(key):
			_cancel_capture()
			return
		_assign(key)
	elif mouse and mouse.pressed:
		get_viewport().set_input_as_handled()
		# ignora o próprio clique que abriu a espera e a rodinha
		if Engine.get_process_frames() == _capture_frame:
			return
		if mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN,
				MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return
		_assign(mouse)
	elif event is InputEventJoypadButton and event.is_pressed():
		# controle ainda não troca atalho: qualquer botão cancela a espera
		get_viewport().set_input_as_handled()
		_cancel_capture()
	elif event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()


func _assign(event: InputEvent) -> void:
	var action: StringName = _capture.action
	var slot: int = _capture.slot
	_capture = {}
	var lost := InputSetup.set_binding(action, slot, event)
	Sfx.play(&"ui/tecla")
	_refresh_bindings()
	var text := InputSetup.event_text(InputSetup.get_binding(action, slot))
	if lost.is_empty():
		_set_status("%s agora é %s." % [_action_name(action), text])
	else:
		_set_status("%s: %s (era de %s)" % [_action_name(action), text, ", ".join(lost)])
	_slot_buttons["%s:%d" % [action, slot]].grab_focus()


func _on_slot_gui_input(event: InputEvent, action: StringName, slot: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index == MOUSE_BUTTON_RIGHT and _capture.is_empty():
		InputSetup.clear_binding(action, slot)
		_refresh_bindings()
		_set_status("Atalho de %s apagado." % _action_name(action))


func _reset_all() -> void:
	_cancel_capture()
	if _tabs.current_tab == 1:
		for bus: StringName in _sliders:
			Sfx.set_level(bus, Sfx.DEFAULTS[bus])
		Sfx.save_levels()
		_refresh_volumes()
		_set_status("Volumes de volta ao padrão.")
		return
	InputSetup.reset_defaults()
	_refresh_bindings()
	_set_status("Atalhos de volta ao padrão.")


func _refresh_bindings() -> void:
	for a: Dictionary in InputSetup.ACTIONS:
		for i in InputSetup.SLOTS:
			var b: Button = _slot_buttons["%s:%d" % [a.id, i]]
			b.text = InputSetup.event_text(InputSetup.get_binding(a.id, i))


func _action_name(action: StringName) -> String:
	for a: Dictionary in InputSetup.ACTIONS:
		if a.id == action:
			return a.name
	return String(action)


## O aviso de baixo. Sem aviso, a aba Atalhos mostra como se troca uma tecla.
func _set_status(text: String) -> void:
	var hint := text == "" and _tabs.current_tab == 0
	_status.text = HINT if hint else text
	_status.add_theme_color_override("font_color", C_MUTED if hint else C_WAX)


# ---------------------------------------------------------------- montagem

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_frame = Control.new()
	_frame.size = DESIGN
	_frame.theme = _make_theme()
	add_child(_frame)

	# --- menu principal
	_main_panel = _scroll("menu", 180, 100)
	var box := _column(_main_panel)
	box.add_child(_title("Pausado", 42))
	_continue_btn = _button("Continuar", close)
	box.add_child(_continue_btn)
	box.add_child(_button("Configurações", _show_settings))
	box.add_child(_button("Sair do jogo", get_tree().quit))

	# --- configurações
	_settings_panel = _scroll("configuracoes", 160, 156)
	var sbox := _column(_settings_panel)
	sbox.add_child(_title("Configurações", 28))
	sbox.add_theme_constant_override("separation", 12)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sbox.add_child(tabs)
	_tabs = tabs

	var keys_tab := VBoxContainer.new()
	keys_tab.name = "Atalhos"
	keys_tab.add_theme_constant_override("separation", 14)
	tabs.add_child(keys_tab)

	var header := GridContainer.new()
	header.columns = 3
	header.add_theme_constant_override("h_separation", 16)
	for t in ["Ação", "Principal", "Alternativa"]:
		var label := _cell_label(t, C_WAX)
		label.custom_minimum_size.x = ACTION_WIDE if t == "Ação" else 0.0
		if t != "Ação":
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_child(label)
	keys_tab.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	keys_tab.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)

	for a: Dictionary in InputSetup.ACTIONS:
		var action := _cell_label(a.name, C_INK)
		action.custom_minimum_size.x = ACTION_WIDE
		_grid.add_child(action)
		for i in InputSetup.SLOTS:
			var b := Button.new()
			b.theme_type_variation = &"KeyButton"
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # texto longo não estica a folha
			b.custom_minimum_size = Vector2(280, 46)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Sfx.wire(b)
			b.pressed.connect(_start_capture.bind(a.id, i))
			b.gui_input.connect(_on_slot_gui_input.bind(a.id, i))
			_grid.add_child(b)
			_slot_buttons["%s:%d" % [a.id, i]] = b

	tabs.add_child(_sound_tab())
	tabs.tab_changed.connect(_on_tab_changed)

	_status = Label.new()
	_status.custom_minimum_size = Vector2(0, 40)
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sbox.add_child(_status)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 20)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	var reset := _button("Restaurar padrão", _reset_all)
	var back := _button("Voltar", _show_main)
	reset.custom_minimum_size.x = 340
	back.custom_minimum_size.x = 220
	reset.custom_minimum_size.y = 64
	back.custom_minimum_size.y = 64
	bottom.add_child(reset)
	bottom.add_child(back)
	sbox.add_child(bottom)


## Aba Som: um controle por canal. Arrastar já muda e toca um exemplo.
func _sound_tab() -> Control:
	var tab := VBoxContainer.new()
	tab.name = "Som"
	tab.add_theme_constant_override("separation", 30)
	for v: Array in VOLUMES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		var text := VBoxContainer.new()
		text.custom_minimum_size = Vector2(530, 0)
		text.add_theme_constant_override("separation", 0)
		text.add_child(_cell_label(v[1], C_INK))
		var about := _cell_label(v[2], C_MUTED)
		UiFonts.apply(about, UiFonts.SMALL)
		text.add_child(about)
		row.add_child(text)
		var slider := HSlider.new()
		slider.max_value = 100.0
		slider.step = 5.0
		slider.custom_minimum_size = Vector2(0, 60)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.focus_entered.connect(Sfx.hover)
		row.add_child(slider)
		var number := _cell_label("", C_WAX)
		number.custom_minimum_size = Vector2(110, 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		slider.value_changed.connect(_on_volume.bind(v[0], number))
		_sliders[v[0]] = slider
		tab.add_child(row)
	return tab


## Tela centralizada: CenterContainer > PanelContainer > VBox. Devolve o
## CenterContainer (é ele que liga e desliga a tela); a coluna é _column().
## O painel tem o tamanho exato do desenho: o conteúdo precisa caber na folha.
func _scroll(art: String, side: float, bottom: float) -> CenterContainer:
	var center := CenterContainer.new()
	center.size = DESIGN
	_frame.add_child(center)
	var paper := StyleBoxTexture.new()
	paper.texture = _art(art)
	paper.content_margin_left = side
	paper.content_margin_right = side
	paper.content_margin_top = 3 * PIXEL
	paper.content_margin_bottom = bottom
	var p := PanelContainer.new()
	p.custom_minimum_size = paper.texture.get_size()
	p.add_theme_stylebox_override("panel", paper)
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	p.add_child(box)
	return center


func _column(screen: Control) -> VBoxContainer:
	return screen.get_child(0).get_child(0) as VBoxContainer


## O nome da tela, escrito no rolo de cima. gap: do rolo até o conteúdo.
func _title(text: String, gap: float) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = ROLL + gap
	var below := StyleBoxEmpty.new()
	below.content_margin_bottom = gap
	l.add_theme_stylebox_override("normal", below)
	UiFonts.apply(l, UiFonts.HUGE)
	return l


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	Sfx.wire(b)
	b.pressed.connect(on_press)
	return b


func _cell_label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(380, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	return l


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = UiFonts.TEXT_FONT
	t.default_font_size = UiFonts.TEXT

	t.set_color("font_color", "Label", C_INK)

	t.set_stylebox("normal", "Button", _box("botao"))
	t.set_stylebox("hover", "Button", _box("botao_sobre"))
	t.set_stylebox("pressed", "Button", _box("botao_apertado"))
	t.set_stylebox("focus", "Button", _box("foco"))
	t.set_color("font_color", "Button", C_INK)
	t.set_color("font_focus_color", "Button", C_INK)
	t.set_color("font_hover_color", "Button", C_LIGHT)
	t.set_color("font_pressed_color", "Button", C_LIGHT)
	t.set_color("font_hover_pressed_color", "Button", C_LIGHT)
	# as teclas da lista: mais leves que os botões
	t.set_type_variation("KeyButton", "Button")
	t.set_stylebox("normal", "KeyButton", _box("tecla", 8))
	t.set_stylebox("hover", "KeyButton", _box("botao_sobre", 8))
	t.set_stylebox("pressed", "KeyButton", _box("botao_apertado", 8))

	var rail := _box("trilho", 0, 12, 2)
	var filled := _box("trilho_cheio", 0, 12, 2)
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_stylebox("focus", "HSlider", _box("foco"))
	t.set_icon("grabber", "HSlider", _art("puxador"))
	t.set_icon("grabber_highlight", "HSlider", _art("puxador_sobre"))

	t.set_stylebox("scroll", "VScrollBar", _box("rolagem", 10, 8, 2))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", _box("rolagem_barra", 10, 8, 2))
	t.set_constant("scrollbar_h_separation", "ScrollContainer", 12)

	t.set_stylebox("tab_selected", "TabContainer", _box("aba", 28, 10))
	t.set_stylebox("tab_unselected", "TabContainer", _box("aba_fechada", 28, 10))
	t.set_stylebox("tab_hovered", "TabContainer", _box("aba_fechada", 28, 10))
	t.set_stylebox("tab_focus", "TabContainer", _box("foco"))
	# a folha já é o fundo: embaixo das abas só corre um risco de tinta
	var page := StyleBoxFlat.new()
	page.draw_center = false
	page.border_color = C_INK
	page.border_width_top = PIXEL
	page.content_margin_left = 8
	page.content_margin_right = 0
	page.content_margin_top = 16
	page.content_margin_bottom = 0
	t.set_stylebox("panel", "TabContainer", page)
	t.set_color("font_selected_color", "TabContainer", C_LIGHT)
	t.set_color("font_unselected_color", "TabContainer", C_MUTED)
	t.set_color("font_hovered_color", "TabContainer", C_INK)
	return t


## Um desenho de art/pergaminho no tamanho da tela. Lê o PNG direto: numa cópia do
## projeto que o Godot ainda não importou, load() falha, o menu não é montado e o Esc
## só congela o jogo. No jogo exportado o PNG não vai junto, e aí vale o importado.
func _art(id: String) -> ImageTexture:
	var path := ART + id + ".png"
	var img := Image.new()
	if not FileAccess.file_exists(path) or img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		img = (load(path) as Texture2D).get_image()
	img.resize(img.get_width() * PIXEL, img.get_height() * PIXEL, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


## Caixa de qualquer tamanho: os cantos ficam e o meio se repete. corner: pixels do canto.
func _box(id: String, side := 20.0, tall := 8.0, corner := 4) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _art(id)
	s.set_texture_margin_all(corner * PIXEL)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = tall
	s.content_margin_bottom = tall
	return s


## Escala a tela de 1920x1080 para caber na janela, centralizada.
func _fit() -> void:
	var win := get_viewport().get_visible_rect().size
	var s := minf(win.x / DESIGN.x, win.y / DESIGN.y)
	_frame.scale = Vector2(s, s)
	_frame.position = ((win - DESIGN * s) * 0.5).floor()
