class_name PauseMenu
extends CanvasLayer
## Menu do Esc: pausa o jogo e abre Continuar / Configurações / Sair.
##
## Configurações tem as abas Atalhos e Som. A lista de atalhos é montada a
## partir de InputSetup.ACTIONS: ação nova entra lá e aparece aqui sozinha.
## Clique num atalho e aperte a nova tecla (ou botão do mouse); botão direito
## apaga; Esc cancela. O volume de cada canal fica salvo em Sfx.save_path.
##
## A tela é desenhada em 1920x1080 e escalada para caber na janela.

const Sfx := preload("res://systems/audio/sfx.gd")
const UiFonts := preload("res://systems/ui/ui_fonts.gd")
const KeyFont := preload("res://systems/ui/key_font.gd")
const ACTION_WIDE := 440.0  # coluna dos nomes, nos atalhos
const KEY_WIDE := 240.0     # o que cabe do nome da tecla num botão
const DESIGN := Vector2(1920, 1080)
## Canais da aba Som: [canal, nome, o que entra nele].
const VOLUMES := [
	[&"Master", "Geral", "Tudo"],
	[&"Efeitos", "Efeitos", "Magias, tiros, passos, dash e golpes"],
	[&"Ambiente", "Ambiente", "O fundo de cada sala, tochas, lava e o mago parado"],
	[&"Interface", "Interface", "Menus, árvores e avisos"],
]

const C_BG := Color("140b1c")
const C_PANEL := Color("1d1430")
const C_GOLD := Color("e8b13a")
const C_BLUE := Color("3352b8")
const C_BUTTON := Color("2a2142")
const C_TEXT := Color("f3e9d2")
const C_MUTED := Color("a99ec0")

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
	UiFonts.apply(b, UiFonts.TEXT)
	b.text = "Aperte uma tecla…"
	_set_status("Aperte a nova tecla ou botão do mouse. %s cancela." % KeyFont.inline("Esc"))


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
	var text := KeyFont.inline(InputSetup.event_text(InputSetup.get_binding(action, slot)))
	if lost.is_empty():
		_set_status("%s agora é %s." % [_action_name(action), text])
	else:
		_set_status("%s agora é %s (tirado de: %s)." % [_action_name(action), text, ", ".join(lost)])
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
			KeyFont.write(b, InputSetup.event_text(InputSetup.get_binding(a.id, i)), KEY_WIDE)


func _action_name(action: StringName) -> String:
	for a: Dictionary in InputSetup.ACTIONS:
		if a.id == action:
			return a.name
	return String(action)


func _set_status(text: String) -> void:
	_status.text = text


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
	_main_panel = _panel(Vector2(620, 0))
	var box := _column(_main_panel)
	box.add_child(_title("Pausado"))
	_continue_btn = _button("Continuar", close)
	box.add_child(_continue_btn)
	box.add_child(_button("Configurações", _show_settings))
	box.add_child(_button("Sair do jogo", get_tree().quit))

	# --- configurações
	_settings_panel = _panel(Vector2(1180, 0))
	var sbox := _column(_settings_panel)
	sbox.add_child(_title("Configurações"))

	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(0, 690)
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
		var label := _cell_label(t, C_GOLD)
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
		var action := _cell_label(a.name, C_TEXT)
		action.custom_minimum_size.x = ACTION_WIDE
		_grid.add_child(action)
		for i in InputSetup.SLOTS:
			var b := Button.new()
			b.custom_minimum_size = Vector2(280, 46)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Sfx.wire(b)
			b.pressed.connect(_start_capture.bind(a.id, i))
			b.gui_input.connect(_on_slot_gui_input.bind(a.id, i))
			_grid.add_child(b)
			_slot_buttons["%s:%d" % [a.id, i]] = b

	var hint := Label.new()
	hint.text = "Clique para trocar  ·  botão direito apaga  ·  %s é sempre o menu" % KeyFont.inline("Esc")
	hint.add_theme_color_override("font_color", C_MUTED)
	keys_tab.add_child(hint)
	tabs.add_child(_sound_tab())
	tabs.tab_changed.connect(_on_tab_changed)

	_status = Label.new()
	_status.custom_minimum_size = Vector2(0, 40)
	_status.add_theme_color_override("font_color", C_GOLD)
	sbox.add_child(_status)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 20)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	var reset := _button("Restaurar padrão", _reset_all)
	var back := _button("Voltar", _show_main)
	reset.custom_minimum_size.x = 340
	back.custom_minimum_size.x = 220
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
		text.add_child(_cell_label(v[1], C_TEXT))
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
		var number := _cell_label("", C_GOLD)
		number.custom_minimum_size = Vector2(110, 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		slider.value_changed.connect(_on_volume.bind(v[0], number))
		_sliders[v[0]] = slider
		tab.add_child(row)
	return tab


## Tela centralizada: CenterContainer > PanelContainer > VBox. Devolve o
## CenterContainer (é ele que liga e desliga a tela); a coluna é _column().
func _panel(min_size: Vector2) -> CenterContainer:
	var center := CenterContainer.new()
	center.size = DESIGN
	_frame.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	p.add_child(box)
	return center


func _column(screen: Control) -> VBoxContainer:
	return screen.get_child(0).get_child(0) as VBoxContainer


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiFonts.apply(l, UiFonts.HUGE)
	l.add_theme_color_override("font_color", C_GOLD)
	l.add_theme_color_override("font_outline_color", C_BG)
	l.add_theme_constant_override("outline_size", 10)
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

	var panel := _box(C_PANEL, C_GOLD, 4)
	panel.content_margin_left = 48
	panel.content_margin_right = 48
	panel.content_margin_top = 36
	panel.content_margin_bottom = 40
	panel.shadow_color = Color(0, 0, 0, 0.5)
	panel.shadow_size = 0
	panel.shadow_offset = Vector2(10, 10)
	t.set_stylebox("panel", "PanelContainer", panel)

	t.set_stylebox("normal", "Button", _box(C_BUTTON, C_BUTTON.lightened(0.15), 3))
	t.set_stylebox("hover", "Button", _box(C_BLUE, C_BLUE.lightened(0.3), 3))
	t.set_stylebox("pressed", "Button", _box(C_BLUE.darkened(0.25), C_GOLD, 3))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), C_GOLD, 3))
	t.set_stylebox("disabled", "Button", _box(C_BUTTON.darkened(0.3), C_BUTTON, 3))
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", C_GOLD)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_color", "Label", C_TEXT)

	var rail := _box(C_BUTTON, C_BUTTON.lightened(0.15), 3)
	var filled := _box(C_BLUE, C_BLUE.lightened(0.3), 3)
	for s: StyleBoxFlat in [rail, filled]:
		s.content_margin_top = 9
		s.content_margin_bottom = 9
		s.content_margin_left = 0
		s.content_margin_right = 0
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_stylebox("focus", "HSlider", _box(Color(0, 0, 0, 0), C_GOLD, 3))
	t.set_icon("grabber", "HSlider", _knob(C_GOLD))
	t.set_icon("grabber_highlight", "HSlider", _knob(C_GOLD.lightened(0.4)))

	var tab_sel := _box(C_PANEL.lightened(0.08), C_GOLD, 3)
	var tab_off := _box(C_BG, C_BUTTON, 3)
	for s: StyleBoxFlat in [tab_sel, tab_off]:
		s.content_margin_left = 28
		s.content_margin_right = 28
		s.content_margin_top = 10
		s.content_margin_bottom = 10
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_off)
	t.set_stylebox("tab_hovered", "TabContainer", tab_off)
	var tab_panel := _box(C_BG, C_GOLD.darkened(0.4), 3)
	tab_panel.content_margin_left = 28
	tab_panel.content_margin_right = 28
	tab_panel.content_margin_top = 24
	tab_panel.content_margin_bottom = 20
	t.set_stylebox("panel", "TabContainer", tab_panel)
	t.set_color("font_selected_color", "TabContainer", C_GOLD)
	t.set_color("font_unselected_color", "TabContainer", C_MUTED)
	return t


## O botão que corre no controle de volume.
func _knob(color: Color) -> ImageTexture:
	var img := Image.create(22, 46, false, Image.FORMAT_RGBA8)
	img.fill(C_BG)
	img.fill_rect(Rect2i(4, 4, 14, 38), color)
	return ImageTexture.create_from_image(img)


func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## Escala a tela de 1920x1080 para caber na janela, centralizada.
func _fit() -> void:
	var win := get_viewport().get_visible_rect().size
	var s := minf(win.x / DESIGN.x, win.y / DESIGN.y)
	_frame.scale = Vector2(s, s)
	_frame.position = ((win - DESIGN * s) * 0.5).floor()
