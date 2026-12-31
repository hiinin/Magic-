class_name ElementTree
extends "res://systems/ui/tree_screen.gd"
## Tela da árvore de elementos (aberta na deusa). São três céus, um dentro do outro:
##  - Level.SKY: as seis constelações em volta da Mana Pura. Clicar numa entra nela.
##  - Level.OWNER: a classe no meio e as seis habilidades em volta. Clicar no meio escolhe ou
##    larga a classe; clicar numa habilidade entra nela.
##  - Level.SKILL: os quatro caminhos da habilidade, de três estrelas. Clique acende e apaga.
## O Esc e o botão Voltar saem para o céu de fora; a tecla da deusa fecha tudo. À direita ficam
## o mago como está agora, os números e o que está apontado.
##
## As regras vêm de ElementSky, os textos e os números de Constellations, os lugares de
## sky_chart.gd e o desenho de star_sky.gd.

const ElementSky := preload("res://systems/elements/element_sky.gd")
const Constellations := preload("res://systems/elements/constellations.gd")
const Chart := preload("res://systems/ui/sky_chart.gd")
const StarSky := preload("res://systems/ui/star_sky.gd")
const Look := ElementSky.Look
const Path := Constellations.Path
const ZOOM := StarSky.ZOOM

enum Level { SKY, OWNER, SKILL }

## O que dá para apontar além das constelações, das habilidades e das estrelas ("caminho/passo").
const MANA := &"mana"
const CLASS := &"classe"

const PANEL_X := 1462.0
const LEFT := 1493.0          # os textos do painel
const WIDE := 372.0
const ROWS_Y := 340.0         # primeira linha de número
const INFO_Y := 574.0         # o que está apontado
const WARNING := Color("ff8f7a")
const FADE := 0.16            # segundos dos textos sumindo e aparecendo
const ENTER := 1.8            # quanto da viagem anda por segundo, até a constelação...
const DEEPEN := 1.9           # ...e até a habilidade
## Com nada apontado, estas teclas mostram por onde começar.
const NAVIGATION: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept",
		&"ui_focus_next", &"ui_focus_prev"]


## Um lugar para clicar. Não desenha nada: quem desenha a estrela é o céu.
class Spot extends Button:
	var oval := true

	func _has_point(point: Vector2) -> bool:
		var p := point / size * 2.0 - Vector2.ONE
		return p.length() <= 1.0 if oval else absf(p.x) <= 1.0 and absf(p.y) <= 1.0


## Um céu visto neste quadro: o ponto `from` dele aparece em `to`, tudo `zoom` vezes maior.
class Lens:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var zoom := 1.0

	func at(point: Vector2) -> Vector2:
		return (to + (point - from) * zoom) / ZOOM


## A deusa do lobby: perto dela, a tecla abre esta tela.
var goddess: Node3D

var _level := Level.SKY
var _owner := Elements.FOGO      # em que constelação se entrou por último
var _skill := &"q"               # e em que habilidade
var _pointed := &""
var _start := &""                # por onde o teclado e o controle começam neste céu
var _enter := 0.0                # 0 = no céu de fora, 1 = dentro da constelação
var _deepen := 0.0               # 1 = dentro da habilidade
var _moving := false             # indo de um céu para o outro: os textos estão sumidos
var _keys := false               # o último comando veio do teclado ou do controle

var _sky := StarSky.new()
var _far := Lens.new()           # o céu de fora
var _near := Lens.new()          # dentro da constelação
var _force := {}                 # constelação -> quanto a nuvem dela está acesa
var _born := {}                  # estrela -> quando ela acendeu

var _layer: Control              # os textos e lugares de clicar deste céu
var _spots := {}                 # o que dá para clicar -> Spot
var _names := {}                 # -> Label com o nome
var _head: Label
var _sub: Label
var _foot: Label
var _rows: Array = []            # linhas de número do painel: [nome, valor, valor de antes]
var _note: Label                 # o que o clique faz


func _ready() -> void:
	super()
	player.caster.changed.connect(_refresh)
	player.caster.message.connect(_warn)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event is InputEventMouse:
		_keys = false
	elif not event is InputEventJoypadMotion or absf(event.axis_value) > 0.5:
		_keys = true
		if visible and not _moving and get_viewport().gui_get_focus_owner() == null \
				and NAVIGATION.any(func(a: StringName) -> bool: return event.is_action_pressed(a)):
			_focus_start()
			get_viewport().set_input_as_handled()
			return
	# vinda do cristal, quem fecha é a tecla dele
	if event.is_action_pressed(&"goddess") and _back == null:
		if visible:
			get_viewport().set_input_as_handled()
			close()
			return
		if goddess and goddess.near and not get_tree().paused:
			get_viewport().set_input_as_handled()
			open()
			return
	super(event)


func open(from: Node = null) -> void:
	_level = Level.SKY
	_enter = 0.0
	_deepen = 0.0
	_moving = false
	_pointed = &""
	_start = _owner
	_back = from
	_sky.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_build_level()
	super(from)
	_hint.text = ""  # o que ela diria já está embaixo do título
	if _keys:
		_focus_start.call_deferred()


func _hide() -> void:
	super()
	_sky.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Um céu para fora; do último, volta para o jogo ou para a escolha do cristal.
func go_back() -> void:
	if _level == Level.SKY:
		super()
	else:
		_go((_level - 1) as Level)


func _leave() -> void:
	if _level == Level.SKY:
		close()
	else:
		go_back()


## Ainda está indo de um céu para o outro? Os testes e as ferramentas esperam por isto.
func is_moving() -> bool:
	return _moving


# ---------------------------------------------------------------- cliques

func _press(id: StringName) -> void:
	_status.text = ""
	match _level:
		Level.SKY when id == MANA: _clear()
		Level.SKY: _go(Level.OWNER, id)
		Level.OWNER when id == CLASS: _press_class()
		Level.OWNER: _go(Level.SKILL, _owner, id)
		Level.SKILL: _press_star(_path_of(id), _step_of(id))
	_refresh_panel()


## Entra ou sai de um céu: os textos somem, as estrelas andam, os textos novos aparecem.
func _go(level: Level, owner := _owner, skill := _skill) -> void:
	Sfx.play(&"ui/clica", 0.0, 0.85 if level < _level else 1.0 + 0.12 * (level - 1))
	if owner != _owner:
		_enter = 0.0
		_deepen = 0.0
	elif skill != _skill:
		_deepen = 0.0
	# ao sair, o teclado fica onde se estava dentro; ao entrar, começa pelo meio
	_start = [owner, skill if level < _level else CLASS, &"0/0"][level]
	_level = level
	_owner = owner
	_skill = skill
	_pointed = &""
	_status.text = ""
	_moving = true
	_layer.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_layer.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_refresh_panel()


func _press_class() -> void:
	var sky := player.caster.sky
	var before := sky.class_id()
	if sky.has(_owner) and _owner in Elements.FUSIONS:
		_warn("A fusão vem dos dois elementos: para desfazer, largue um deles.")
	if not sky.press_class(_owner):
		Sfx.play(&"ui/negado")
	elif sky.has(_owner):
		_born[_owner] = _sky.time
		_chime(before)
	else:
		Sfx.play(&"ui/desliga" if sky.class_id() != &"" else &"ui/no_mana")


func _press_star(path: int, step: int) -> void:
	var sky := player.caster.sky
	var before := sky.class_id()
	var lit := sky.level(_owner, _skill, path)
	if not sky.press(_owner, _skill, path, step):
		Sfx.play(&"ui/negado")
		return
	if step < lit:
		Sfx.play(&"ui/desliga")
		return
	for i in range(lit, step + 1):  # as de antes acendem junto
		_born[_star_key(path, i)] = _sky.time
	# quanto mais longe do centro, mais agudo
	Sfx.play(&"ui/estrela", 0.0, 1.0 + 0.16 * step)
	if before != sky.class_id():  # a classe veio junto
		_born[_owner] = _sky.time
		_chime(before)


## Cada elemento, e cada fusão, tem o seu acorde.
func _chime(before: StringName) -> void:
	var now := player.caster.sky.class_id()
	if now == before:
		return
	Sfx.play(StringName("ui/no_%s" % now))
	if now in Elements.FUSIONS:
		_born[now] = _sky.time


## Apaga só o que está na tela: tudo, a constelação ou a habilidade.
func _clear() -> void:
	var sky := player.caster.sky
	_status.text = ""
	if _level == Level.SKY:
		if not sky.elements().is_empty():
			Sfx.play(&"ui/no_mana")
		sky.clear()
		return
	var skill := _skill if _level == Level.SKILL else &""
	if sky.count(_owner, skill) > 0:
		Sfx.play(&"ui/desliga")
	sky.clear(_owner, skill)


func _point(id: StringName) -> void:
	if id == _pointed:
		return
	_pointed = id
	_status.text = ""
	_refresh_names()
	_refresh_panel()


func _warn(text: String) -> void:
	_status.text = text
	_note.text = ""


func _focus_start() -> void:
	var id := _pointed if _pointed != &"" else _start
	if visible and _spots.has(id):
		(_spots[id] as Spot).grab_focus()


static func _path_of(id: StringName) -> int:
	return String(id).get_slice("/", 0).to_int()


static func _step_of(id: StringName) -> int:
	return String(id).get_slice("/", 1).to_int()


func _star_key(path: int, step: int) -> String:
	return "%s/%s/%d/%d" % [_owner, _skill, path, step]


# ---------------------------------------------------------------- textos do céu

func _refresh() -> void:
	_refresh_names()
	_refresh_panel()


## Monta os textos e os lugares de clicar do céu em que a tela está.
func _build_level() -> void:
	if _layer:
		_layer.queue_free()
	_layer = Control.new()
	_layer.size = DESIGN
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.modulate.a = 0.0
	_frame.add_child(_layer)
	_frame.move_child(_layer, _lines.get_index() + 1)
	_spots.clear()
	_names.clear()
	match _level:
		Level.SKY:
			for owner: StringName in Chart.CHARTS:
				_spot(owner, Chart.at(owner), Chart.CHARTS[owner].half * 2.0)
				_name(owner, Chart.CHARTS[owner].name_at - Vector2(0, 22), 0, Elements.NAMES[owner], UiFonts.TITLE)
			_spot(MANA, Chart.MIDDLE[0], Vector2(110, 110))
			_head.text = "Céu dos elementos"
			_sub.text = "Clique numa constelação para entrar nela · até 2 elementos%s" % (" · Esc: outra árvore" if _back else "")
			_foot.text = ""
		Level.OWNER:
			_spot(CLASS, Chart.MIDDLE[1], Vector2(124, 124))
			_name(CLASS, Chart.MIDDLE[1] + Vector2(70, -11), 1, _class_text(), UiFonts.SMALL)
			for skill: StringName in Elements.SKILLS:
				var at := Chart.skill_inside(_owner, skill)
				_spot(skill, at, Vector2(150, 150))
				_name(skill, at + Vector2(0, -104 if at.y < Chart.MIDDLE[1].y else 60), 0,
						Constellations.skill_of(_owner, skill).name, UiFonts.TITLE, _key(skill, _owner))
			_head.text = Elements.NAMES[_owner]
			_sub.text = "Clique numa habilidade para entrar nela · Esc volta"
			_foot.text = Constellations.SKY[_owner].text
		Level.SKILL:
			for path in 4:
				var end := Chart.star(_owner, path, 2) - Vector2(150, 112)
				_label(end, Vector2(300, 43), Constellations.PATHS[path][0], UiFonts.TITLE, GOLD, true, _layer)
				_label(end + Vector2(0, 46), Vector2(300, 21), Constellations.PATHS[path][1], UiFonts.SMALL, MUTED, true, _layer)
				for step in Constellations.STEPS:
					var id := StringName("%d/%d" % [path, step])
					var at := Chart.star(_owner, path, step)
					var side := 0 if [_owner, path, step] in Chart.NAME_ABOVE else (-1 if path < 2 else 1)
					_spot(id, at, Vector2(92, 92))
					_name(id, at + Vector2(side * (44 if step == 2 else 34), -11 if side != 0 else -50), side,
							Constellations.star(_owner, _skill, path, step).name, UiFonts.SMALL)
			var data := Constellations.skill_of(_owner, _skill)
			_head.text = data.name
			_sub.text = "%s de %s · clique acende e apaga uma estrela · Esc volta" % [_key(_skill, _owner), Elements.NAMES[_owner]]
			_foot.text = data.text
	_head.add_theme_color_override("font_color", GOLD if _level == Level.SKY else Elements.color(_owner).lightened(0.15))
	_balance(_foot, Vector2(735, 950), 1200.0)
	_exit.text = "Testar no jogo" if _level == Level.SKY else "Voltar"
	_refresh_names()


## Como a tela chama cada habilidade: pela tecla dela, ou pelo que ela é.
static func _key(skill: StringName, owner: StringName) -> String:
	match skill:
		Elements.ATTACK: return "Ataque"
		Elements.DASH: return "Dash"
		Elements.MARK: return "Reação" if owner in Elements.FUSIONS else "Marca"
	return InputSetup.event_text(InputSetup.get_binding(ElementCaster.ACTIONS[skill], 0))


## O que está escrito ao lado da classe, dentro da constelação.
func _class_text() -> String:
	var sky := player.caster.sky
	if sky.has(_owner):
		return Elements.TITLES[_owner]
	if _owner in Elements.FUSIONS:
		return "Precisa de %s" % _pair(_owner)
	return "Clique para escolher" if sky.refusal(_owner) == "" else "Já são 2 elementos"


static func _pair(fusion: StringName) -> String:
	return " e ".join(Elements.FUSIONS[fusion].map(func(e: StringName) -> String: return Elements.NAMES[e]))


func _spot(id: StringName, center: Vector2, size: Vector2) -> void:
	var spot := _area(id, center - size * 0.5, size)
	_spots[id] = spot
	spot.focus_entered.connect(_point.bind(id))
	Sfx.wire(spot, &"")


## O nome de um lugar, clicável como ele. `side` = para onde o texto cresce a partir de `at`: 0
## para os dois lados, -1 para a esquerda, 1 para a direita.
func _name(id: StringName, at: Vector2, side: int, text: String, font_size: int, key := "") -> void:
	var lead := 0.0 if key == "" else _width(key + " ", font_size)
	var wide := _width(text, font_size)
	var from := Vector2(at.x - (lead + wide) * [1.0, 0.5, 0.0][side + 1], at.y).round()
	if key != "":
		_label(from, Vector2(lead, font_size), key, font_size, GOLD, false, _layer).autowrap_mode = TextServer.AUTOWRAP_OFF
	var label := _label(from + Vector2(lead, 0), Vector2(wide, font_size), text, font_size, TEXT, false, _layer)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_names[id] = label
	var area := _area(id, from, Vector2(lead + wide, font_size))
	area.oval = false
	area.focus_mode = Control.FOCUS_NONE


func _area(id: StringName, at: Vector2, size: Vector2) -> Spot:
	var spot := Spot.new()
	spot.flat = true
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		spot.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	spot.position = at.round()
	spot.size = size
	spot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	spot.pressed.connect(_press.bind(id))
	spot.mouse_entered.connect(func() -> void:
		_point(id)
		(_spots[id] as Spot).grab_focus())
	_layer.add_child(spot)
	return spot


static func _width(text: String, font_size: int) -> float:
	return ceilf(UiFonts.of(font_size).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)


## Centra um texto em `at`; se não couber numa linha, reparte as palavras por igual.
static func _balance(label: Label, at: Vector2, most: float) -> void:
	var size := label.get_theme_font_size("font_size")
	var wide := _width(label.text, size)
	if wide > most:
		var lines := ceilf(wide / most)
		wide /= lines
		while wide < most and UiFonts.of(size).get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, wide, size).y > size * (lines + 0.5):
			wide += 12.0
	wide = minf(wide + 4.0, most)
	label.custom_minimum_size.x = wide
	label.size = Vector2(wide, size)
	label.position = Vector2(at.x - roundf(wide * 0.5), at.y)


## Cores dos nomes: o apontado branco, o que está aceso claro, o resto apagado. Das estrelas, só
## têm nome as acesas, as que já podem acender e a apontada: o resto ainda é desconhecido.
func _refresh_names() -> void:
	var sky := player.caster.sky
	for id: StringName in _names:
		var label: Label = _names[id]
		var here := id == _pointed
		var color := MUTED
		match _level:
			Level.SKY:
				color = Color(Elements.color(id), 1.0 if sky.has(id) else 0.6)
			Level.OWNER when id == CLASS:
				label.text = _class_text()
				if sky.has(_owner):
					color = Elements.color(_owner).lightened(0.45)
			Level.OWNER:
				var on := sky.count(_owner, id) > 0 and sky.awake(_owner, id)
				color = Color(Elements.color(_owner).lightened(0.45 if on else 0.1), 1.0 if _open(_owner, id) else 0.6)
			Level.SKILL:
				var look := sky.look(_owner, _skill, _path_of(id), _step_of(id))
				label.visible = here or look != Look.LOCKED
				if look == Look.LIT:
					color = Elements.color(_owner).lightened(0.45)
		label.add_theme_color_override("font_color", Color.WHITE if here else color)
		label.z_index = 1 if here else 0


## Dá para pôr estrelas nesta habilidade? Ela é da classe de agora, ou a classe ainda cabe.
func _open(owner: StringName, skill: StringName) -> bool:
	var sky := player.caster.sky
	return sky.refusal(owner) == "" and (sky.awake(owner, skill) or not sky.has(owner))


# ---------------------------------------------------------------- painel da direita

func _refresh_panel() -> void:
	var sky := player.caster.sky
	var who := sky.class_id() if _level == Level.SKY else _owner
	_preview.show_elements([] if who == &"" else Elements.FUSIONS.get(who, [who]))
	_summary_title.text = "Mana pura" if who == &"" else Elements.TITLES[who]
	_summary_title.add_theme_color_override("font_color", Elements.color(who if who != &"" else MANA))
	for row: Array in _rows:
		for label: Label in row:
			label.text = ""
	_summary.text = ""
	match _level:
		Level.SKY: _panel_sky(who)
		Level.OWNER: _panel_owner()
		Level.SKILL: _panel_skill()


func _panel_sky(who: StringName) -> void:
	var sky := player.caster.sky
	if who == &"":
		_summarize(0, ["Nenhuma classe escolhida.", "",
				"Entre em Fogo, Raio ou Gelo e escolha a sua. Com dois elementos, abre também a fusão deles."])
	else:
		var lines := []
		for skill: StringName in Elements.SKILLS:
			var line := "%s: %s" % [_key(skill, who), Constellations.skill_of(who, skill).name]
			if Constellations.MANA.has(skill):
				line += " (%s s, %d mana)" % [Constellations.number(player.caster.cooldown_of(skill)), roundi(player.caster.mana_of(skill))]
			lines.append(line)
		lines.append_array(["", _used() + ".", _harmony()])
		var asleep := _asleep()
		if asleep > 0:
			lines.append("%s com 1 elemento só." % ("1 dorme: volta" if asleep == 1 else "%d dormem: voltam" % asleep))
		_summarize(0, lines)
	if _pointed == MANA:
		_info("Mana Pura", "O centro do céu", "O começo do mago, sempre acesa.", "Clique para apagar todas as outras.", Elements.color(MANA))
	elif _pointed != &"":
		var here := sky.count(_pointed)
		_info(Elements.NAMES[_pointed], "Fusão de " + _pair(_pointed) if _pointed in Elements.FUSIONS else "Elemento",
				Constellations.SKY[_pointed].text, ("" if here == 0 else _stars(here, "acesa") + " aqui.\n") + "Clique para entrar.",
				Elements.color(_pointed).lightened(0.15))
	else:
		_info("Aponte uma constelação", "", "Clique nela para entrar e ver as habilidades.", "")


func _panel_owner() -> void:
	var sky := player.caster.sky
	var active := sky.class_id() == _owner
	var bonuses: Dictionary = Constellations.SKY[_owner].bonus
	for i in bonuses.size():
		var what: StringName = bonuses.keys()[i]
		_row(i, Constellations.BONUS_NAMES[what], "+%d%%" % bonuses[what], "", MUTED, GOLD if active else TEXT)
	_summarize(bonuses.size(), ["Bônus da classe, valendo." if active else ("Com dois elementos, vale o bônus da fusão."
			if sky.has(_owner) else "Bônus de quem tem esta classe."), "", _used() + ".", _harmony()])
	var tint := Elements.color(_owner).lightened(0.15)
	if _pointed == CLASS:
		var text := "Escolher a classe já dá o bônus e as seis habilidades."
		var note := sky.refusal(_owner)
		if note == "":
			note = "Clique para escolher."
		if sky.has(_owner):
			text = "Classe escolhida. As seis habilidades já funcionam." if active else "Escolhida. Com dois elementos, quem manda é a fusão deles."
			var gone := sky.would_drop(_owner)
			note = "Clique para largar%s." % ("" if gone == 0 else ", junto com " + _stars(gone))
			if _owner in Elements.FUSIONS:
				note = "Acesa enquanto você tiver os dois elementos."
		_info(Elements.NAMES[_owner] if _owner in Elements.FUSIONS else Elements.TITLES[_owner], "A classe", text, note, tint)
	elif _pointed != &"":
		var data := Constellations.skill_of(_owner, _pointed)
		_info(data.name, "%s · %d de 12 estrelas" % [_key(_pointed, _owner), sky.count(_owner, _pointed)], data.text,
				"Dormindo: com dois elementos vale a da fusão." if sky.has(_owner) and not sky.awake(_owner, _pointed) else "Clique para entrar.", tint)
	else:
		_info("Aponte uma habilidade", "", "Cada habilidade com %d estrelas, depois da primeira, dá +%d%% de dano em tudo." % [
				Constellations.HARMONY_FROM, Constellations.HARMONY], sky.refusal(_owner))


func _panel_skill() -> void:
	var sky := player.caster.sky
	_summary_title.text = Constellations.skill_of(_owner, _skill).name
	# na fusão, as marcas dos dois elementos usam o bônus dela
	var by := sky.class_id() if sky.has(_owner) and sky.awake(_owner, _skill) else _owner
	var path := -1 if _pointed == &"" else _path_of(_pointed)
	var step := _step_of(_pointed)
	for i in 4:
		var lit := sky.level(_owner, _skill, i)
		var now := Constellations.value(_owner, _skill, i, lit, by)
		var then := Constellations.value(_owner, _skill, i, maxi(lit, step + 1), by) if i == path else now
		_row(i, Constellations.label(_owner, _skill, i), then, "" if then == now else now,
				TEXT if i == path else MUTED, Color.WHITE if i == path else (GOLD if lit > 0 else TEXT))
	if Constellations.MANA.has(_skill):
		var lit := sky.level(_owner, _skill, Path.RATE)
		var now := str(roundi(Constellations.mana(_owner, _skill, lit)))
		var then := str(roundi(Constellations.mana(_owner, _skill, maxi(lit, step + 1)))) if path == Path.RATE else now
		_row(4, "Mana", then, "" if then == now else now, TEXT if then != now else MUTED,
				Color.WHITE if then != now else (GOLD if lit > 0 else TEXT))
	if path < 0:
		var why := sky.refusal(_owner)
		_info("Aponte uma estrela", "", "Cada caminho melhora uma coisa. Dá para misturar os quatro.", why if why != "" else _used() + ".")
		return
	var star := Constellations.star(_owner, _skill, path, step)
	var note := ""
	match sky.look(_owner, _skill, path, step):
		Look.LIT:
			note = "Acesa. Clique para apagar%s." % ["", ", junto com a seguinte", ", junto com as 2 seguintes"][sky.level(_owner, _skill, path) - step - 1]
		Look.ASLEEP: note = "Dormindo: volta a valer com 1 elemento só."
		Look.READY: note = "Clique para acender.\n%s." % _used()
		_:
			var why := sky.refusal_star(_owner, _skill, path, step)
			var more := step + 1 - sky.level(_owner, _skill, path)
			note = "%s\n%s." % ["Clique para acender as %d de uma vez." % more if why == "" else why, _used()]
	_info(star.name, "%s · %d de 3" % [Constellations.PATHS[path][0], step + 1], star.text, note, Elements.color(_owner).lightened(0.15))


## Quantas escolhidas não estão valendo por causa da fusão.
func _asleep() -> int:
	var sky := player.caster.sky
	var sum := 0
	for owner: StringName in sky.elements():
		for skill: StringName in Elements.SKILLS:
			if not sky.awake(owner, skill):
				sum += sky.count(owner, skill)
	return sum


func _used() -> String:
	return "%d de %d estrelas acesas" % [player.caster.sky.count(), ElementSky.LIMIT]


func _harmony() -> String:
	return "Harmonia: +%d%% de dano em tudo." % player.caster.sky.harmony()


static func _stars(amount: int, what := "") -> String:
	var s := "" if amount == 1 else "s"
	return "%d estrela%s%s" % [amount, s, "" if what == "" else " %s%s" % [what, s]]


## Texto pequeno do resumo, embaixo de `rows` linhas de número.
func _summarize(rows: int, lines: Array) -> void:
	_summary.position.y = ROWS_Y + 42.0 * rows
	_summary.text = "\n".join(lines)


func _row(i: int, title: String, value: String, before: String, title_color: Color, value_color: Color) -> void:
	var row: Array = _rows[i]
	var texts := [title, value, "" if before == "" else before.get_slice(" bloco", 0) + " ›"]
	var colors := [title_color, value_color, MUTED]
	for k in 3:
		(row[k] as Label).text = texts[k]
		(row[k] as Label).add_theme_color_override("font_color", colors[k])
	row[2].position.x = LEFT + WIDE - _width(value, UiFonts.TEXT) - 8.0 - row[2].size.x


func _info(title: String, sub: String, text: String, note: String, color := GOLD) -> void:
	_show_info(title, sub, text, color)
	_note.text = note if _status.text == "" else ""


# ---------------------------------------------------------------- montagem

func _build() -> void:
	add_child(_sky)
	_sky.drawing.connect(_draw_sky)
	add_child(_sky.picture)
	move_child(_sky.picture, _frame.get_index())  # atrás dos textos
	_head = _label(Vector2(40, 8), Vector2(1200, 86), "", UiFonts.HUGE, GOLD)
	_sub = _label(Vector2(40, 96), Vector2(1200, 21), "", UiFonts.SMALL, MUTED)
	_foot = _label(Vector2(135, 950), Vector2(1200, 42), "", UiFonts.TEXT, TEXT, true)

	_side_panel(_clear, PANEL_X, 434.0, Vector2i(140, 84), ZOOM)
	UiFonts.apply(_summary, UiFonts.SMALL)  # este painel é estreito
	for part: Array in [[_info_title, 0.0], [_info_sub, 46.0], [_info_text, 70.0]]:
		part[0].position.y = INFO_Y + part[1]
	_note = _label(Vector2(LEFT, 888), Vector2(WIDE, 63), "", UiFonts.SMALL, MUTED)
	_status.position.y = 888.0  # um aviso toma o lugar dela
	_status.add_theme_color_override("font_color", WARNING)
	var small_down := UiFonts.TEXT_FONT.get_ascent(UiFonts.TEXT) - UiFonts.TEXT_FONT.get_ascent(UiFonts.SMALL)
	for i in 5:
		var y := ROWS_Y + 42.0 * i
		var row := [_label(Vector2(LEFT, y), Vector2(WIDE, 42), "", UiFonts.TEXT, MUTED),
				_label(Vector2(LEFT, y), Vector2(WIDE, 42), "", UiFonts.TEXT, TEXT),
				_label(Vector2(LEFT, y + small_down), Vector2(160, 21), "", UiFonts.SMALL, MUTED)]
		row[1].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row[2].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.append(row)
	_build_level()


## O céu cobre a janela inteira, mesmo quando ela não é 16:9.
func _fit() -> void:
	super()
	_sky.fit(get_viewport().get_visible_rect().size, _frame.position, _frame.scale.x)


# ---------------------------------------------------------------- céu

func _process(delta: float) -> void:
	super(delta)
	if goddess:
		player.caster.claim(&"goddess", goddess.near)
	if not visible:
		return
	_sky.time += delta
	_deepen = move_toward(_deepen, 1.0 if _level == Level.SKILL else 0.0, delta * DEEPEN)
	# saindo de tudo de uma vez, uma viagem espera a outra
	if _level != Level.SKY or _deepen < 0.4:
		_enter = move_toward(_enter, 0.0 if _level == Level.SKY else 1.0, delta * ENTER)
	if _moving and absf(_enter - minf(_level, 1.0)) < 0.2 and absf(_deepen - maxf(_level - 1.0, 0.0)) < 0.2:
		_moving = false
		_build_level()
		if _keys:
			_focus_start()
	_layer.modulate.a = move_toward(_layer.modulate.a, 0.0 if _moving else 1.0, delta / FADE)
	for label: Label in [_head, _sub, _foot]:
		label.modulate.a = _layer.modulate.a
	for owner: StringName in Chart.CHARTS:
		var goal := 1.0 if player.caster.sky.has(owner) else (0.45 if _level == Level.SKY and _pointed == owner else 0.0)
		_force[owner] = move_toward(_force.get(owner, 0.0), goal, delta * 1.6)
	_look_at()
	_paint()
	_sky.redraw()


static func _soft(t: float) -> float:
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(2.0 - 2.0 * t, 3.0) / 2.0


## Para onde os céus foram neste quadro: ao entrar, o resto se afasta de onde se clicou.
func _look_at() -> void:
	var e := _soft(_enter)
	var d := _soft(_deepen)
	_far.from = Chart.at(_owner)
	_far.to = _far.from.lerp(Chart.MIDDLE[1], e)
	_far.zoom = lerpf(1.0, 3.2, e)
	_near.from = Chart.skill_inside(_owner, _skill)
	_near.to = _near.from.lerp(Chart.MIDDLE[2], d)
	_near.zoom = lerpf(1.0, 2.6, d)


## Onde aparece agora um ponto da constelação `owner`, que lá fora fica em `outside` e dentro
## dela, em `inside`.
func _place(owner: StringName, outside: Vector2, inside: Vector2) -> Vector2:
	return _near.at(outside.lerp(inside, _soft(_enter))) if owner == _owner else _far.at(outside)


func _center_of(owner: StringName) -> Vector2:
	return _place(owner, Chart.at(owner), Chart.MIDDLE[1])


func _tone(id: StringName) -> Array:
	return [Elements.color(id), Elements.color(id, "core")]


## Segundos desde que ela acendeu.
func _age(id: Variant) -> float:
	return _sky.time - _born[id] if _born.has(id) else 9.0


## Quanto se vê do céu de fora: some logo que se entra numa constelação.
func _outer_alpha() -> float:
	return clampf(1.0 - _enter * 1.7, 0.0, 1.0)


func _look_of_class(owner: StringName) -> Look:
	var sky := player.caster.sky
	if sky.has(owner):
		return Look.LIT
	return Look.READY if sky.refusal(owner) == "" else Look.LOCKED


func _look_of_skill(owner: StringName, skill: StringName) -> Look:
	var sky := player.caster.sky
	if sky.count(owner, skill) > 0:
		return Look.LIT if sky.awake(owner, skill) else Look.ASLEEP
	var inside := owner == _owner and _enter > 0.5
	return Look.READY if _open(owner, skill) and (sky.has(owner) or inside) else Look.LOCKED


func _draw_sky() -> void:
	var e := _soft(_enter)
	var d := _soft(_deepen)
	var middle := Chart.MIDDLE[0].lerp(Chart.MIDDLE[1], e).lerp(Chart.MIDDLE[2], d) / ZOOM
	var axes := []
	for i in 3:
		axes.append((Chart.RINGS[0][i] as Vector2).lerp(Chart.RINGS[1][i], e).lerp(Chart.RINGS[2][i], d) / ZOOM)
	_sky.rings(middle, axes, lerpf(1000.0, 293.0, sqrt(d)))
	for owner: StringName in Chart.CHARTS:
		_draw_figure(owner)
	_draw_mana()
	for owner: StringName in Chart.CHARTS:
		_draw_constellation(owner)
	if _deepen > 0.1:
		_draw_paths()


## O desenho apagado atrás de cada constelação.
func _draw_figure(owner: StringName) -> void:
	var e := _soft(_enter)
	var here := owner == _owner
	var alpha := 0.5 if _level == Level.SKY and _pointed == owner else 0.1 + 0.24 * float(_force.get(owner, 0.0))
	alpha = lerpf(alpha, lerpf(0.2, 0.1, _soft(_deepen)), e) if here else alpha * _outer_alpha()
	if alpha < 0.01:
		return
	var small := Chart.figure(owner, false)
	var big := Chart.figure(owner, true)
	for i in small.size():
		var line := small[i].duplicate()
		for k in line.size():
			line[k] = line[k].lerp(big[i][k], e) / ZOOM if here else _far.at(line[k])
		_sky.stroke(line, Color(Elements.color(owner), alpha))


## A Mana Pura e as ligações do céu de fora: dela até os elementos, e deles até as fusões.
func _draw_mana() -> void:
	var alpha := _outer_alpha()
	if alpha < 0.02:
		return
	var mana := _far.at(Chart.MIDDLE[0])
	for owner: StringName in Chart.CHARTS:
		var hot := _level == Level.SKY and _pointed == owner
		var look := _look_of_class(owner)
		if owner in Elements.ORDER:
			_sky.link(mana, _center_of(owner), 16.0, 9.0, look, Elements.color(owner), alpha, _age(owner), hot)
			continue
		for e: StringName in Elements.FUSIONS[owner]:
			_sky.link(_center_of(e), _center_of(owner), 9.0, 9.0, look, Elements.color(owner), alpha, _age(owner), hot)
	var pointed := _level == Level.SKY and _pointed == MANA
	_sky.star(mana, 9, Look.LIT, _tone(MANA), alpha, 9.0, pointed)
	_sky.wheel(mana, 15.0, Elements.color(MANA), alpha)
	if pointed:
		_sky.aim(mana, 21)


## A classe no meio e as seis habilidades em volta.
func _draw_constellation(owner: StringName) -> void:
	var here := owner == _owner
	var e := _soft(_enter) if here else 0.0
	var d := _soft(_deepen) if here else 0.0
	var inner := clampf(1.0 - _deepen * 1.7, 0.0, 1.0)
	var alpha := lerpf(1.0, inner, e) if here else _outer_alpha()
	if alpha < 0.02 and not (here and _deepen > 0.0):
		return
	var color := Elements.color(owner)
	var center := _center_of(owner)
	var around := {}
	for skill: StringName in Elements.SKILLS:
		var at := _place(owner, Chart.skill_outside(owner, skill), Chart.skill_inside(owner, skill))
		around[skill] = at
		var entered := here and skill == _skill  # a habilidade em que se entra não some
		if not entered and alpha < 0.02:
			continue
		var look := _look_of_skill(owner, skill)
		var hot := here and _level == Level.OWNER and _pointed == skill
		var orbit := lerpf(7.4, 15.0, e)
		var size := lerpf(4.0, 6.0, e)
		_sky.link(center, at, lerpf(8.0, 17.0, e), orbit + 2.0, look, color, alpha * (inner if entered else 1.0), 9.0, hot)
		if entered:
			orbit = lerpf(orbit, 20.0, d)
			size = lerpf(size, 8.0, d)
			if _deepen > 0.3 and _open(owner, skill):
				look = Look.LIT  # é dela que saem os caminhos
		_sky.orbit(at, orbit, player.caster.sky.levels(owner, skill), color, 1.0 if entered else alpha, hot)
		_sky.star(at, roundi(size) + 1, look, _tone(owner), 1.0 if entered else alpha, 9.0, hot)
		if hot:
			_sky.aim(at, 18)
	var chosen := _look_of_class(owner)
	var pointed := here and _level == Level.OWNER and _pointed == CLASS
	_sky.star(center, roundi(lerpf(6.0, 8.0, e)) + 1, chosen, _tone(owner), alpha, _age(owner), pointed)
	if e > 0.05:
		_sky.wheel(center, lerpf(8.0, 17.0, e), color, alpha * e * (1.0 if chosen == Look.LIT else 0.6))
	if pointed:
		_sky.aim(center, 23)
	if _level == Level.SKY and _pointed == owner:
		_sky.aim(center, 13)
	if e < 0.5:
		for i in 6:
			_sky.link(around[Chart.AROUND[i]], around[Chart.AROUND[(i + 1) % 6]], 10.0, 10.0, Look.LOCKED, color, 0.7 * alpha * (1.0 - 2.0 * e))


## Dentro da habilidade: quatro caminhos de três estrelas.
func _draw_paths() -> void:
	var d := _soft(_deepen)
	var alpha := clampf((_deepen - 0.2) / 0.6, 0.0, 1.0)
	for path in 4:
		var from := _near.to / ZOOM
		for step in Constellations.STEPS:
			var at := _near.to.lerp(Chart.star(_owner, path, step), d) / ZOOM
			var look := player.caster.sky.look(_owner, _skill, path, step)
			var hot := _level == Level.SKILL and _pointed == StringName("%d/%d" % [path, step])
			var size := 8 if step == 2 else 5
			var age := _age(_star_key(path, step))
			_sky.link(from, at, 23.0 if step == 0 else 6.0, size + 2.0, look, Elements.color(_owner), alpha, age, hot)
			_sky.star(at, size, look, _tone(_owner), alpha, age, hot)
			if hot:
				_sky.aim(at, size + 6)
			from = at


## As nuvens: cada constelação tinge o céu em volta dela, e enche a tela quando se entra.
func _paint() -> void:
	var e := _soft(_enter)
	var d := _soft(_deepen)
	var outer := _outer_alpha()
	var clouds := []
	for owner: StringName in Chart.CHARTS:
		var at := Chart.cloud(owner)
		if owner == _owner:
			at = at.lerp(Chart.MIDDLE[1], e).lerp(Vector2(735, 560), d) / ZOOM
			clouds.append([at, lerpf(_force[owner], 0.85, e), lerpf(1.0, 2.3, e), Elements.color(owner)])
		elif outer > 0.01:
			clouds.append([_far.at(at), _force[owner] * outer, _far.zoom, Elements.color(owner)])
	if outer > 0.01:
		clouds.append([_far.at(Chart.MIDDLE[0]), 0.35 * outer, 1.0, Color(0.45, 0.35, 0.95)])
	# a câmera olha para a constelação e, depois, para o lado da habilidade
	var home := Chart.at(_owner) / ZOOM
	var skill := home + (Chart.skill_inside(_owner, _skill) - Chart.MIDDLE[1]) / ZOOM * 0.5
	var goal := StarSky.REST.lerp(home.lerp(skill, d), e)
	_sky.paint(Vector3(goal.x, goal.y, lerpf(lerpf(1.0, 1.7, e), 2.5, d)), clouds)
