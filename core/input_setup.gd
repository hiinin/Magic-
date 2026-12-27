class_name InputSetup
extends RefCounted
## Todos os atalhos do jogo. Cada ação de ACTIONS aparece sozinha em
## Configurações > Atalhos, onde o jogador troca a tecla, e a troca fica
## salva em SAVE_PATH.
##
## REGRA DO PROJETO: toda funcionalidade nova que o jogador aciona com uma
## tecla entra em ACTIONS (id, nome na tela, teclas padrão). Nada de tecla
## fixa no código fora daqui, a não ser o Esc, que é sempre o menu.
##
## Cada ação tem SLOTS teclas de teclado/mouse (principal e alternativa).
## O controle usa os botões padrão (ainda não dá para trocar no menu).

const SLOTS := 2
## Menu de pausa: fixo (Esc e Start), não aparece na lista.
const PAUSE := &"pause"

const ACTIONS := [
	{id = &"move_up", name = "Andar para cima", keys = [KEY_W, KEY_UP],
			axis = JOY_AXIS_LEFT_Y, dir = -1.0, button = JOY_BUTTON_DPAD_UP},
	{id = &"move_down", name = "Andar para baixo", keys = [KEY_S, KEY_DOWN],
			axis = JOY_AXIS_LEFT_Y, dir = 1.0, button = JOY_BUTTON_DPAD_DOWN},
	{id = &"move_left", name = "Andar para a esquerda", keys = [KEY_A, KEY_LEFT],
			axis = JOY_AXIS_LEFT_X, dir = -1.0, button = JOY_BUTTON_DPAD_LEFT},
	{id = &"move_right", name = "Andar para a direita", keys = [KEY_D, KEY_RIGHT],
			axis = JOY_AXIS_LEFT_X, dir = 1.0, button = JOY_BUTTON_DPAD_RIGHT},
	{id = &"attack", name = "Ataque básico", mouse = [MOUSE_BUTTON_LEFT], keys = [KEY_J],
			axis = JOY_AXIS_TRIGGER_RIGHT, dir = 1.0, button = JOY_BUTTON_X},
	{id = &"dash", name = "Dash", keys = [KEY_SHIFT], button = JOY_BUTTON_A},
	{id = &"skill_q", name = "Habilidade 1", keys = [KEY_Q],
			button = JOY_BUTTON_LEFT_SHOULDER},
	{id = &"skill_e", name = "Habilidade 2", keys = [KEY_E], button = JOY_BUTTON_RIGHT_SHOULDER},
	{id = &"ultimate", name = "Suprema / Fusão", keys = [KEY_R], button = JOY_BUTTON_Y},
	{id = &"interact", name = "Interagir (cristal)", keys = [KEY_F], button = JOY_BUTTON_B},
	# só valem perto do portão, da deusa e da fonte, no lugar da habilidade: por isso podem repetir a tecla
	{id = &"start_game", name = "Iniciar o jogo (portão)", keys = [KEY_E], button = JOY_BUTTON_B, shared = true},
	{id = &"goddess", name = "Árvore de elementos (deusa)", keys = [KEY_E], button = JOY_BUTTON_B, shared = true},
	{id = &"fountain", name = "Árvore de passivas (fonte)", keys = [KEY_E], button = JOY_BUTTON_B, shared = true},
	{id = &"toggle_fullscreen", name = "Tela cheia", keys = [KEY_F11]},
]

## Onde os atalhos ficam salvos. Os testes trocam para não mexer no arquivo
## do jogador.
static var save_path := "user://atalhos.cfg"

## action id -> Array de SLOTS eventos (InputEventKey/InputEventMouseButton ou null)
static var _slots := {}


## Cria as ações e carrega o que o jogador salvou. Seguro chamar várias vezes.
static func setup() -> void:
	if not InputMap.has_action(PAUSE):
		InputMap.add_action(PAUSE)
		InputMap.action_add_event(PAUSE, _key(KEY_ESCAPE))
		var start := InputEventJoypadButton.new()
		start.button_index = JOY_BUTTON_START
		InputMap.action_add_event(PAUSE, start)
	for a: Dictionary in ACTIONS:
		if InputMap.has_action(a.id):
			continue
		InputMap.add_action(a.id, 0.25)
		if a.has("axis"):
			var m := InputEventJoypadMotion.new()
			m.axis = a.axis
			m.axis_value = a.dir
			InputMap.action_add_event(a.id, m)
		if a.has("button"):
			var b := InputEventJoypadButton.new()
			b.button_index = a.button
			InputMap.action_add_event(a.id, b)
		_slots[a.id] = _defaults(a)
		_apply(a.id)
	_load()


static func get_binding(action: StringName, slot: int) -> InputEvent:
	return _slots[action][slot]


## Põe `event` no slot. Se outra ação já usava essa tecla, ela perde a tecla,
## a não ser que uma das duas seja `shared` (só vale num lugar do mapa).
## Devolve os nomes das ações que perderam (para avisar o jogador).
static func set_binding(action: StringName, slot: int, event: InputEvent) -> PackedStringArray:
	var lost := PackedStringArray()
	var clean := _clean(event)
	if clean == null:
		return lost
	var shared := {}
	for a: Dictionary in ACTIONS:
		shared[a.id] = a.get("shared", false)
	for a: Dictionary in ACTIONS:
		if a.id != action and (shared[a.id] or shared[action]):
			continue
		var list: Array = _slots[a.id]
		for i in SLOTS:
			if (a.id != action or i != slot) and same(list[i], clean):
				list[i] = null
				_apply(a.id)
				if a.id != action:
					lost.append(a.name)
	_slots[action][slot] = clean
	_apply(action)
	save()
	return lost


static func clear_binding(action: StringName, slot: int) -> void:
	_slots[action][slot] = null
	_apply(action)
	save()


static func reset_defaults() -> void:
	for a: Dictionary in ACTIONS:
		_slots[a.id] = _defaults(a)
		_apply(a.id)
	save()


## Teclas que não podem virar atalho (o Esc é sempre o menu).
static func is_reserved(event: InputEvent) -> bool:
	var k := event as InputEventKey
	return k != null and _code(k) == KEY_ESCAPE


static func same(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	if a is InputEventKey and b is InputEventKey:
		return _code(a as InputEventKey) == _code(b as InputEventKey)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	return false


## Nome da tecla para mostrar na tela, no layout do teclado do jogador.
static func event_text(event: InputEvent) -> String:
	if event == null:
		return "—"
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: return "Mouse esquerdo"
			MOUSE_BUTTON_RIGHT: return "Mouse direito"
			MOUSE_BUTTON_MIDDLE: return "Mouse meio"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %d" % event.button_index
	var code := _code(event as InputEventKey)
	var names := {
		KEY_UP: "Seta para cima", KEY_DOWN: "Seta para baixo",
		KEY_LEFT: "Seta esquerda", KEY_RIGHT: "Seta direita",
		KEY_SPACE: "Espaço", KEY_ENTER: "Enter", KEY_KP_ENTER: "Enter (num.)",
		KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab",
		KEY_BACKSPACE: "Backspace", KEY_CAPSLOCK: "Caps Lock",
		KEY_DELETE: "Delete", KEY_INSERT: "Insert", KEY_HOME: "Home",
		KEY_END: "End", KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down",
	}
	if names.has(code):
		return names[code]
	var label := DisplayServer.keyboard_get_keycode_from_physical(code)
	var text := OS.get_keycode_string(label if label != KEY_NONE else code)
	return text if text != "" else "Tecla %d" % code


static func save() -> void:
	var cfg := ConfigFile.new()
	for a: Dictionary in ACTIONS:
		var out := PackedStringArray()
		for e: InputEvent in _slots[a.id]:
			out.append(_to_text(e))
		cfg.set_value("atalhos", String(a.id), out)
	cfg.save(save_path)


# ---------------------------------------------------------------- interno

static func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	for a: Dictionary in ACTIONS:
		# ação nova que ainda não estava no arquivo: fica com o padrão
		if not cfg.has_section_key("atalhos", String(a.id)):
			continue
		var saved: PackedStringArray = cfg.get_value("atalhos", String(a.id), PackedStringArray())
		var list := []
		for i in SLOTS:
			list.append(_from_text(saved[i]) if i < saved.size() else null)
		_slots[a.id] = list
		_apply(a.id)


## Padrão da ação: primeiro os botões do mouse (campo `mouse`), depois as
## teclas (campo `keys`), até encher os SLOTS.
static func _defaults(a: Dictionary) -> Array:
	var list := []
	for b in a.get("mouse", []):
		var m := InputEventMouseButton.new()
		m.button_index = b
		list.append(m)
	for k in a.get("keys", []):
		list.append(_key(k as Key))
	list.resize(SLOTS)
	return list


## Troca os eventos de teclado/mouse da ação no InputMap (os do controle ficam).
## Também solta a ação: a tecla que acabou de ser trocada não fica "presa".
static func _apply(action: StringName) -> void:
	Input.action_release(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventKey or e is InputEventMouseButton:
			InputMap.action_erase_event(action, e)
	for e: InputEvent in _slots[action]:
		if e != null:
			InputMap.action_add_event(action, e)


## Cópia só com o que importa (sem modificadores nem lado esquerdo/direito).
static func _clean(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var code := _code(event as InputEventKey)
		return _key(code) if code != KEY_NONE else null
	if event is InputEventMouseButton:
		var m := InputEventMouseButton.new()
		m.button_index = (event as InputEventMouseButton).button_index
		return m
	return null


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _code(k: InputEventKey) -> Key:
	return k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode


static func _to_text(e: InputEvent) -> String:
	if e is InputEventKey:
		return "key:%d" % _code(e as InputEventKey)
	if e is InputEventMouseButton:
		return "mouse:%d" % e.button_index
	return ""


static func _from_text(s: String) -> InputEvent:
	var parts := s.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	var n := parts[1].to_int()
	match parts[0]:
		"key":
			return _key(n as Key)
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = n
			return m
	return null
