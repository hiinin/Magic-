class_name ElementTree
extends "res://systems/ui/tree_screen.gd"
## Tela da árvore de elementos (aberta na deusa): um céu com seis constelações em
## volta da Mana Pura. Cada estrela é escolhida sozinha: clique acende, se ela
## estiver presa a uma que já está acesa; clique de novo apaga, e leva junto só o
## que ficou solto. Nas estrelas duplas só uma das duas fica acesa: clicar na outra
## troca. À direita, o mago como está agora e a estrela apontada.
##
## O céu é desenhado numa tela pequena (um pixel dela = ZOOM na tela), para ter o
## mesmo pixel do jogo; os textos vão por cima, nítidos. Quem está preso a quem
## vem de ElementSky; aqui só há onde cada uma fica.

const ElementSky := preload("res://systems/elements/element_sky.gd")
const NEBULA := preload("res://shaders/sky_nebula.gdshader")
const ZOOM := 3.0
const CENTER := Vector2(735, 575)
const PANEL_X := 1462.0

enum Look { LOCKED, READY, LIT, ASLEEP }

## Cada constelação. `spots` = onde fica cada estrela, em 1920x1080, na ordem de
## ElementSky; as duas de uma estrela dupla têm o mesmo lugar, e a tela afasta uma da
## outra. `names` = de que lado vai o nome de cada uma (R direita, L esquerda, U em
## cima, D embaixo). `figure` = o desenho apagado atrás dela, em [ao longo, de lado] a
## partir de `at`, crescendo para `angle` (graus) na escala `grow`.
const CHARTS := {
	Elements.FOGO: {name_at = Vector2(905, 88), names = "RRLRRLRRLLLLRRRRR",
		spots = [[735, 502], [741, 447], [674, 394], [802, 394], [735, 338], [652, 276], [820, 280], [741, 222], [556, 334], [556, 334], [562, 214], [562, 214], [894, 222], [894, 222], [741, 146], [741, 146], [735, 68]],
		at = CENTER, angle = -90.0, grow = Vector2(0.765, 1.0), smooth = true,
		figure = [[[60, 0], [140, -95], [262, -150], [390, -172], [590, -196], [500, -106], [560, -58], [712, 0], [560, 60],
				[500, 108], [586, 198], [390, 172], [262, 150], [140, 95], [60, 0]]]},
	Elements.RAIO: {name_at = Vector2(130, 1000), names = "LRDDLLDDLLLLRRLLL",
		spots = [[654, 628], [590, 660], [499, 644], [566, 752], [474, 742], [350, 708], [452, 848], [342, 806], [398, 622], [398, 622], [188, 684], [188, 684], [424, 944], [424, 944], [228, 806], [228, 806], [236, 934]],
		at = CENTER, angle = 148.0, grow = Vector2.ONE, smooth = false,
		figure = [[[62, 0], [214, -112], [262, -30], [424, -176], [470, -44], [712, 34], [480, 120], [440, 44], [300, 164],
				[232, 74], [62, 0]]]},
	Elements.GELO: {name_at = Vector2(1345, 1010), names = "RLDDDDDDRRRRLLRRR",
		spots = [[816, 625], [877, 664], [971, 648], [904, 757], [1000, 740], [1122, 706], [1018, 850], [1132, 808], [1072, 630], [1072, 630], [1286, 682], [1286, 682], [1046, 946], [1046, 946], [1240, 804], [1240, 804], [1234, 932]],
		at = CENTER, angle = 32.0, grow = Vector2.ONE, smooth = false, figure = []},
	Elements.PLASMA: {name_at = Vector2(130, 140), names = "DRDLDLLLLL",
		spots = [[490, 432], [428, 366], [336, 448], [348, 326], [264, 388], [404, 262], [404, 262], [182, 346], [182, 346], [238, 192]],
		at = Vector2(478, 418), angle = -151.0, grow = Vector2(1.42, 1.42), smooth = false, figure = []},
	Elements.VAPOR: {name_at = Vector2(1320, 118), names = "DLRDDRRRRR",
		spots = [[980, 432], [1042, 366], [1122, 326], [1128, 450], [1206, 388], [1048, 258], [1048, 258], [1300, 352], [1300, 352], [1234, 190]],
		at = Vector2(992, 418), angle = -29.0, grow = Vector2(1.42, 1.42), smooth = true,
		figure = [[[-34, 0], [10, -64], [82, -104], [178, -112], [150, -66], [258, 2], [156, 62], [190, 112], [84, 102],
				[12, 62], [-34, 0]]]},
	Elements.TORMENTA: {name_at = Vector2(600, 1046), names = "RLLRLRRRRR",
		spots = [[735, 742], [735, 806], [662, 866], [806, 886], [735, 936], [862, 832], [862, 832], [800, 1012], [800, 1012], [912, 936]],
		at = Vector2(735, 752), angle = 90.0, grow = Vector2(1.3, 1.9), smooth = false, figure = []},
}
## Quanto as duas de uma estrela dupla ficam longe do meio, para cima e para baixo.
const PAIR_GAP := 19.0
## As faixas do céu, do centro para fora: meio eixo da elipse de cada anel.
const RINGS := [Vector2(322, 207), Vector2(570, 366), Vector2(812, 520)]
const RING_NAMES := [["Base", "1 ou 2 elementos"], ["Puro", "só com 1"], ["Ascensão", "só com 1"]]
## Estrelas maiores que as outras, em pixels do céu.
const SIZES := {&"ataque": 6, &"pureza": 5, &"r": 6, &"supernova": 7, &"furia": 7, &"era": 7,
		&"reator": 7, &"estouro": 7, &"partido": 7}

## O anel de uma estrela dupla, em pixels do céu.
const ORBIT := Vector2(10, 14)

## A deusa do lobby: perto dela, a tecla abre esta tela.
var goddess: Node3D

var _sky_view: SubViewport
var _picture: TextureRect
var _nebula: ShaderMaterial
var _glow: Control      # luz somada, embaixo
var _space: Control     # linhas e estrelas
var _halo: GradientTexture2D
var _spots := {}        # estrela -> lugar no céu, em pixels dele
var _figures := {}      # constelação -> traços do desenho
var _buttons := {}      # estrela -> área de clique
var _names := {}        # estrela -> texto
var _titles := {}       # constelação -> nome dela
var _looks := {}        # estrela -> Look
var _shine := {}        # estrela -> 0 apagada, 1 acesa (acompanha aos poucos)
var _born := {}         # estrela -> segundos desde que acendeu
var _force := {}        # constelação -> quanto a nuvem dela está acesa
var _note: Label         # a quem a estrela está presa e o que o clique faz
var _hover: StringName = &""
var _t := 0.0


func _ready() -> void:
	super()
	player.caster.changed.connect(_refresh)
	player.caster.message.connect(func(text: String) -> void: _status.text = text)


func _input(event: InputEvent) -> void:
	if event.is_echo():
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
	_sky_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	super(from)


func _hide() -> void:
	super()
	_sky_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ---------------------------------------------------------------- escolha

## Acende ou apaga uma estrela.
func _press(id: StringName) -> void:
	_status.text = ""
	var sky := player.caster.sky
	if id == ElementSky.ROOT:
		_clear()
		return
	var before := player.caster.elements
	var was_lit := sky.has(id)
	if not sky.press(id):
		Sfx.play(&"ui/negado")
		return
	if was_lit:
		Sfx.play(&"ui/desliga")
	else:
		_born[id] = 0.0
		# quanto mais longe do centro, mais agudo
		Sfx.play(&"ui/estrela", 0.0, 1.0 + 0.055 * _depth(id))
		if player.caster.elements != before or id == ElementSky.id_of(player.caster.fusion(), &"ataque"):
			_chime()
	_show_star(id)


## A quantos passos do centro ela está.
func _depth(id: StringName) -> int:
	return 0 if id == ElementSky.ROOT else 1 + _depth(ElementSky.stars[id].from[0])


## Cada elemento, e cada fusão, tem o seu acorde.
func _chime() -> void:
	var caster := player.caster
	Sfx.play(StringName("ui/no_" + (caster.elements[0] if caster.is_pure() else caster.fusion())))


func _clear() -> void:
	if player.caster.sky.count() > 0:
		Sfx.play(&"ui/no_mana")
	player.caster.sky.clear()


# ---------------------------------------------------------------- estado

func _refresh() -> void:
	var caster := player.caster
	for id: StringName in _buttons:
		if caster.sky.has(id):
			_looks[id] = Look.LIT if caster.sky.awake(id) else Look.ASLEEP
		else:
			_looks[id] = Look.READY if caster.sky.can_light(id) else Look.LOCKED
			_born.erase(id)
	_refresh_names()
	_preview.show_elements(caster.elements)
	_refresh_summary()
	if _hover != &"":  # o que está escrito da estrela apontada também muda
		_show_star(_hover)


## Só têm nome as que valem agora, as que já podem acender e a apontada: o resto do
## céu ainda é desconhecido, e o que dorme não atrapalha a leitura.
func _refresh_names() -> void:
	for id: StringName in _names:
		var label: Label = _names[id]
		var look: Look = _looks[id]
		label.visible = look in [Look.LIT, Look.READY] or id == _hover
		var color := Elements.color(ElementSky.stars[id].owner)
		label.add_theme_color_override("font_color", Color.WHITE if id == _hover else (
				color.lightened(0.45) if look == Look.LIT else MUTED))
		label.z_index = 1 if id == _hover else 0
	for owner: StringName in _titles:
		var on: bool = owner in player.caster.elements or owner == player.caster.fusion()
		(_titles[owner] as Label).add_theme_color_override("font_color", Color(Elements.color(owner), 1.0 if on else 0.5))


func _refresh_summary() -> void:
	var caster := player.caster
	var lines := PackedStringArray()
	if caster.elements.is_empty():
		_summary_title.text = "Mana pura"
		_summary_title.add_theme_color_override("font_color", Elements.color(&"mana"))
		lines.append("Nenhuma estrela acesa.")
		lines.append("")
		lines.append("Comece por uma das três estrelas perto do centro. Cada uma abre as que estão presas a ela.")
		lines.append("")
		lines.append("Com 1 elemento dá para ir até a Ascensão. Com 2, abre-se a fusão deles.")
	else:
		var id: StringName = caster.elements[0] if caster.is_pure() else caster.fusion()
		_summary_title.text = Elements.TITLES[id]
		_summary_title.add_theme_color_override("font_color", Elements.color(id))
		lines.append("Ataque: %s" % caster.attack_name())
		lines.append("Dash: %s" % caster.dash_name())
		for slot: StringName in ElementCaster.SLOTS:
			var skill := caster.skill_id(slot)
			lines.append("%s %s" % [_key(slot), "ainda apagada" if skill == &"" else
					"%s (%d s, %d mana)" % [caster.skill_name(skill), int(Elements.COOLDOWNS[skill]), int(ElementCaster.MANA[slot])]])
		lines.append("")
		var on := caster.sky.count()
		var asleep: int = _looks.values().count(Look.ASLEEP)
		lines.append("%d estrela%s acesa%s" % [on, "s" if on > 1 else "", "s" if on > 1 else ""])
		if Combat.damage_mult > 1.0:
			lines.append("Dano: +%d%%" % roundi((Combat.damage_mult - 1.0) * 100.0))
		if Combat.fusion != &"":
			lines.append("Reação: %s" % Elements.FUSIONS[Combat.fusion].reaction.name)
		if asleep > 0:
			lines.append("%d adormecida%s (só com 1 elemento)" % [asleep, "s" if asleep > 1 else ""])
	_summary.text = "\n".join(lines)


## A tecla de uma habilidade, para o meio do texto.
func _key(slot: StringName) -> String:
	return KeyFont.inline(InputSetup.event_text(InputSetup.get_binding(ElementCaster.ACTIONS[slot], 0)))


## "Suprema R" com a R trocada pela tecla de verdade.
func _with_keys(text: String) -> String:
	var words := text.split(" ")
	for i in words.size():
		for slot: StringName in ElementCaster.SLOTS:
			if words[i] == String(slot).to_upper():
				words[i] = _key(slot)
	return " ".join(words)


## A estrela apontada, no painel: o que faz, a quem está presa e o que o clique faz.
func _show_star(id: StringName) -> void:
	_hover = id
	_refresh_names()
	if id == ElementSky.ROOT:
		_show_info("Mana Pura", "O centro do céu", "O começo do mago, sempre acesa.", Elements.color(&"mana"))
		_note.text = "Clique para apagar todas as outras."
		return
	var star: Dictionary = ElementSky.stars[id]
	var sky := player.caster.sky
	var from: Array = star.from.map(func(f: StringName) -> String:
		return "Mana Pura" if f == ElementSky.ROOT else ElementSky.stars[f].name)
	var note := "Presa a: %s." % (" e " if star.all else " ou ").join(from)
	if from.size() > 2:  # o ápice: tantas que a lista não caberia
		note = "Presa a qualquer melhoria do último anel."
	var rival := ElementSky.rival_of(id)
	if rival != &"":
		note = "Escolha entre ela e %s." % ElementSky.stars[rival].name
	match _looks[id]:
		Look.READY: note += "\nClique para %s." % ("trocar" if sky.has(rival) else "acender")
		Look.ASLEEP: note = "Adormecida: volta a valer com 1 elemento só."
		Look.LIT:
			var gone := sky.would_drop(id).size() - 1
			note = "Acesa. Clique para apagar%s." % ("" if gone == 0 else
					(", junto com a que depende dela" if gone == 1 else ", junto com as %d que dependem dela" % gone))
	_show_info(star.name, "%s · %s" % [Elements.NAMES[star.owner], _with_keys(star.key)], star.text,
			Elements.color(star.owner).lightened(0.15))
	_note.text = note


# ---------------------------------------------------------------- montagem

func _build() -> void:
	_sky_view = SubViewport.new()
	_sky_view.disable_3d = true
	_sky_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_sky_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sky_view)
	_nebula = ShaderMaterial.new()
	_nebula.shader = NEBULA
	var back := ColorRect.new()
	back.material = _nebula
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky_view.add_child(back)
	_halo = GradientTexture2D.new()
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.0)])
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 48
	_halo.height = 48
	_glow = Control.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	_sky_view.add_child(_glow)
	_space = Control.new()
	_space.draw.connect(_draw_space)
	_sky_view.add_child(_space)
	_picture = TextureRect.new()
	_picture.texture = _sky_view.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	move_child(_picture, _frame.get_index())  # atrás dos textos

	_label(Vector2(40, 8), Vector2(640, 86), "Céu dos elementos", UiFonts.HUGE, GOLD)
	_label(Vector2(40, 96), Vector2(560, 21), "Clique acende e apaga uma estrela · até 2 elementos", UiFonts.SMALL, MUTED)
	for i in RINGS.size():
		var inner: float = RINGS[i - 1].x if i > 0 else 130.0
		var at := CENTER + Vector2((inner + minf(RINGS[i].x, 720.0)) * 0.5, -16)
		_label(at - Vector2(90, 32), Vector2(180, 43), RING_NAMES[i][0], UiFonts.TITLE, Color(GOLD, 0.8), true)
		_label(at - Vector2(90, -12), Vector2(180, 21), RING_NAMES[i][1], UiFonts.SMALL, Color(MUTED, 0.8), true)

	_star_button(ElementSky.ROOT, CENTER, 64)
	for owner: StringName in CHARTS:
		_chart(owner)
	_side_panel(_clear, PANEL_X, 434.0, Vector2i(140, 84), ZOOM)
	# este painel é estreito: o resumo vai na letra pequena e a estrela, na grande
	UiFonts.apply(_summary, UiFonts.SMALL)
	for label: Label in [_info_title, _info_sub, _info_text]:
		label.position.y -= 80.0
	_note = _label(Vector2(_info_text.position.x, 886), Vector2(_info_text.size.x, 63), "", UiFonts.SMALL, MUTED)
	_info_title.text = "Aponte uma estrela"
	_first = _buttons[ElementSky.id_of(Elements.FOGO, &"ataque")]


## Põe no céu as estrelas e o desenho de uma constelação.
func _chart(owner: StringName) -> void:
	var chart: Dictionary = CHARTS[owner]
	var axis := Vector2.from_angle(deg_to_rad(chart.angle))
	var side := axis.orthogonal() * -1.0
	var place := func(p: Array) -> Vector2:
		return chart.at + axis * p[0] * chart.grow.x + side * p[1] * chart.grow.y
	var i := 0
	for id: StringName in ElementSky.stars:
		if ElementSky.stars[id].owner != owner:
			continue
		var at := Vector2(chart.spots[i][0], chart.spots[i][1])
		var rival := ElementSky.rival_of(id)
		if rival != &"":
			at.y += PAIR_GAP if _spots.has(rival) else -PAIR_GAP
		var tag := StringName(String(id).get_slice("/", 1))
		_star_button(id, at, 38 if rival != &"" else (58 if SIZES.has(tag) else 48))
		_name_star(id, at, chart.names[i])
		i += 1

	var strokes: Array = []
	for line: Array in chart.figure if not chart.figure.is_empty() else _figure_of(owner):
		var points := PackedVector2Array(line.map(func(p: Array) -> Vector2: return place.call(p) / ZOOM))
		strokes.append(_smooth(points) if chart.smooth else points)
	_figures[owner] = strokes
	var title := _label(chart.name_at - Vector2(170, 22), Vector2(340, 43), Elements.NAMES[owner], UiFonts.TITLE,
			Elements.color(owner), true)
	_titles[owner] = title


func _name_star(id: StringName, at: Vector2, side: String) -> void:
	const WIDE := 190.0
	var label := _label(Vector2.ZERO, Vector2(WIDE, 20), ElementSky.stars[id].name, UiFonts.SMALL, TEXT)
	label.horizontal_alignment = {"R": HORIZONTAL_ALIGNMENT_LEFT, "L": HORIZONTAL_ALIGNMENT_RIGHT}.get(side, HORIZONTAL_ALIGNMENT_CENTER)
	label.position = at + {"R": Vector2(22, -11), "L": Vector2(-22 - WIDE, -11), "U": Vector2(-WIDE * 0.5, -42),
			"D": Vector2(-WIDE * 0.5, 18)}[side]
	_names[id] = label


## Área de clique invisível: quem desenha a estrela é o céu.
func _star_button(id: StringName, at: Vector2, side: float) -> void:
	var b := Button.new()
	b.flat = true
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.size = Vector2(side, side)
	b.position = at - b.size * 0.5
	b.set_meta("star", id)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Sfx.wire(b, &"")
	b.pressed.connect(_press.bind(id))
	b.mouse_entered.connect(_show_star.bind(id))
	b.focus_entered.connect(_show_star.bind(id))
	_frame.add_child(b)
	_buttons[id] = b
	_spots[id] = (at / ZOOM).round()
	_shine[id] = 0.0
	_looks[id] = Look.LOCKED


## Desenhos que saem de conta: floco, sol e redemoinho.
func _figure_of(owner: StringName) -> Array:
	var out: Array = []
	match owner:
		Elements.GELO:
			for i in 6:
				var a := TAU * i / 6.0
				var tip := func(k: float, turn := 0.0) -> Array:
					var p := Vector2(372, 0) + Vector2.from_angle(a + turn) * 270.0 * k
					return [p.x, p.y]
				out.append([tip.call(0.1), tip.call(1.0)])
				for k: float in [0.34, 0.56, 0.76]:
					out.append([tip.call(k + 0.17, 0.32), tip.call(k), tip.call(k + 0.17, -0.32)])
		Elements.PLASMA:
			var ring: Array = []
			for i in 37:
				var a := TAU * i / 36.0
				ring.append([104 + cos(a) * 112.0, sin(a) * 100.0])
				if i % 3 == 0:
					out.append([[104 + cos(a) * 124.0, sin(a) * 111.0], [104 + cos(a) * (158.0 if i % 6 == 0 else 140.0), sin(a) * (141.0 if i % 6 == 0 else 125.0)]])
			out.append(ring)
		Elements.TORMENTA:
			for arm in 3:
				var line: Array = []
				for i in 26:
					var a := TAU * (arm / 3.0 + i / 26.0 * 0.8)
					var r := 14.0 + i * 4.2
					line.append([100 + cos(a) * r, sin(a) * r * 0.8])
				out.append(line)
	return out


static func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 2, points.size() - 1)]
		for k in 8:
			out.append(points[i].cubic_interpolate(points[i + 1], before, after, k / 8.0))
	out.append(points[-1])
	return out


## O céu cobre a janela inteira, mesmo quando ela não é 16:9.
func _fit() -> void:
	super()
	if _sky_view == null:
		return
	var win := get_viewport().get_visible_rect().size
	var pixel := ZOOM * _frame.scale.x
	var cells := Vector2i((win / pixel).ceil())
	var shift := (_frame.position / pixel).floor()
	_sky_view.size = cells
	_picture.size = Vector2(cells) * pixel
	_picture.position = _frame.position - shift * pixel
	_glow.position = shift
	_space.position = shift
	_nebula.set_shader_parameter("view_size", Vector2(cells))
	_nebula.set_shader_parameter("shift", shift)


# ---------------------------------------------------------------- céu

func _process(delta: float) -> void:
	super(delta)
	if goddess:
		player.caster.claim(&"goddess", goddess.near)
	if not visible:
		return
	_t += delta
	for id: StringName in _buttons:
		_shine[id] = move_toward(_shine[id], 1.0 if id == ElementSky.ROOT or _looks[id] == Look.LIT else
				(0.25 if _looks[id] == Look.ASLEEP else 0.0), delta * 4.0)
		if _born.has(id):
			_born[id] += delta
	var spots := PackedVector3Array()
	var tints := PackedVector3Array()
	for owner: StringName in CHARTS:
		var on: bool = owner in player.caster.elements or (owner == player.caster.fusion() and Combat.fusion == owner)
		_force[owner] = move_toward(_force.get(owner, 0.0), 1.0 if on else 0.0, delta * 1.6)
		var middle := Vector2.ZERO
		for p: PackedVector2Array in _figures[owner]:
			middle += p[p.size() / 2] / _figures[owner].size()
		if owner in Elements.NODES:
			middle = CENTER / ZOOM + Vector2.from_angle(deg_to_rad(CHARTS[owner].angle)) * Vector2(135, 108)
		spots.append(Vector3(middle.x, middle.y, _force[owner]))
		var c := Elements.color(owner)
		tints.append(Vector3(c.r, c.g, c.b))
	spots.append(Vector3(CENTER.x / ZOOM, CENTER.y / ZOOM, 0.35))
	tints.append(Vector3(0.45, 0.35, 0.95))
	_nebula.set_shader_parameter("spot", spots)
	_nebula.set_shader_parameter("tint", tints)
	_glow.queue_redraw()
	_space.queue_redraw()


func _dot(at: Vector2, color: Color) -> void:
	_space.draw_rect(Rect2(at.round(), Vector2.ONE), color)


func _draw_glow() -> void:
	for id: StringName in _buttons:
		var k: float = _shine[id]
		if k <= 0.02 and id != _hover:
			continue
		var color := Elements.color(&"mana") if id == ElementSky.ROOT else Elements.color(ElementSky.stars[id].owner)
		var r := (float(_size_of(id)) * 3.2 + sin(_t * 2.0 + _spots[id].x) * 1.5) * (0.6 + 0.4 * k)
		if _born.get(id, 9.0) < 0.9:
			r += 26.0 * maxf(0.0, _born[id] - 0.22) * (0.9 - _born[id]) * 4.0
		var box := Rect2(_spots[id] - Vector2(r, r), Vector2(r, r) * 2.0)
		_glow.draw_texture_rect(_halo, box, false, Color(color, 0.75 * maxf(k, 0.35 if id == _hover else 0.0)))


func _draw_space() -> void:
	_draw_rings()
	for owner: StringName in _figures:
		var color := Color(Elements.color(owner), 0.10 + 0.24 * _force.get(owner, 0.0))
		for line: PackedVector2Array in _figures[owner]:
			_space.draw_polyline(line, color, 1.0)
	for id: StringName in ElementSky.stars:
		if not _is_front(id):
			continue
		if ElementSky.rival_of(id) != &"":
			_draw_orbit(id)
		for from: StringName in ElementSky.stars[id].from:
			if _is_front(from):
				_draw_link(from, id)
	for id: StringName in _buttons:
		_draw_star(id)


## Anéis de astrolábio: marcam as faixas do céu e giram bem devagar.
func _draw_rings() -> void:
	for i in RINGS.size():
		var axis: Vector2 = RINGS[i] / ZOOM
		var turn := _t * 0.02 * (1.0 if i % 2 == 0 else -1.0)
		var dots := 120 + i * 60
		for k in dots:
			var a := TAU * k / dots + turn
			var out := Vector2.from_angle(a)
			var at := CENTER / ZOOM + out * axis
			if k % 15 == 0:
				for j in 4:
					_dot(at + out * (j - 1.5), Color(GOLD, 0.85))
			else:
				_dot(at, Color(GOLD, 0.6 if k % 3 == 0 else 0.34))
	# e um marcador que corre em cada um, como um planeta
	for i in RINGS.size():
		var a := _t * (0.09 - 0.02 * i) + i * 2.2
		var at: Vector2 = CENTER / ZOOM + Vector2.from_angle(a) * RINGS[i] / ZOOM
		for off: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_dot(at + off, Color("ffe7a8") if off == Vector2.ZERO else Color(GOLD, 0.8))


## Uma estrela dupla conta como uma só nas ligações: quem a representa é a acesa, ou a
## primeira das duas.
func _is_front(id: StringName) -> bool:
	var rival := ElementSky.rival_of(id)
	if rival == &"":
		return true
	var sky := player.caster.sky
	return sky.has(id) or (not sky.has(rival) and _spots[id].y < _spots[rival].y)


## Onde a ligação encosta: [ponto, folga]. Numa dupla, o anel em volta das duas.
func _anchor(id: StringName) -> Array:
	var rival := ElementSky.rival_of(id)
	return [_spots[id], _size_of(id) + 1.0] if rival == &"" else [(_spots[id] + _spots[rival]) * 0.5, ORBIT.y + 1.0]


## O anel de uma estrela dupla: as duas giram juntas, e só uma pode brilhar.
func _draw_orbit(id: StringName) -> void:
	var middle: Vector2 = _anchor(id)[0]
	var open: bool = _looks[id] in [Look.READY, Look.LIT]
	var color := Color(Elements.color(ElementSky.stars[id].owner), 1.0 if _looks[id] == Look.LIT else (0.6 if open else 0.3))
	for i in 26:
		var a := TAU * i / 26.0 + _t * 0.25
		if i % 13 < 10:  # duas falhas que correm em volta
			_dot(middle + Vector2.from_angle(a) * ORBIT, color)


func _draw_link(from: StringName, to: StringName) -> void:
	var start := _anchor(from)
	var goal := _anchor(to)
	var a: Vector2 = start[0]
	var b: Vector2 = goal[0]
	var way := (b - a).normalized()
	a += way * start[1]
	b -= way * goal[1]
	var length := a.distance_to(b)
	var color := Elements.color(ElementSky.stars[to].owner)
	var sky := player.caster.sky
	var joined: bool = sky.has(from) and sky.has(to)
	var pointed := to == _hover or (_hover != &"" and ElementSky.rival_of(to) == _hover)
	if not joined:
		# só pontinhos; correm na direção da estrela que já pode acender
		var open: bool = _looks[to] == Look.READY and sky.has(from)
		var step := 4.0
		var d := fmod(_t * 7.0, step) if open else 0.0
		while d < length:
			_dot(a + way * d, Color(Color.WHITE if pointed else color, 0.9 if pointed or open else 0.5))
			d += step
		return
	var asleep: bool = _looks[to] == Look.ASLEEP
	# ao acender, a luz sai da estrela de trás e corre até a nova
	var reach := clampf(_born.get(to, 1.0) / 0.22, 0.0, 1.0) * length
	_space.draw_line(a + Vector2(0.5, 0.5), a + way * reach + Vector2(0.5, 0.5), Color(color, 0.3 if asleep else 0.85), 1.0)
	if asleep:
		return
	if reach < length:
		for i in 5:
			_dot(a + way * maxf(0.0, reach - i), Color(Color.WHITE, 1.0 - i * 0.18))
		return
	# e depois continua passando, de tempos em tempos
	var head := fmod(_t * 26.0 + a.x * 3.0 + a.y, 110.0)
	for i in 7:
		if head - i > 0.0 and head - i < length:
			_dot(a + way * (head - i), Color(color.lerp(Color.WHITE, 0.85), 1.0 - i * 0.14))


func _size_of(id: StringName) -> int:
	return 8 if id == ElementSky.ROOT else SIZES.get(StringName(String(id).get_slice("/", 1)), 4)


func _draw_star(id: StringName) -> void:
	var at: Vector2 = _spots[id]
	var size := _size_of(id)
	var root := id == ElementSky.ROOT
	var color := Elements.color(&"mana") if root else Elements.color(ElementSky.stars[id].owner)
	var core := Elements.color(&"mana", "core") if root else Elements.color(ElementSky.stars[id].owner, "core")
	var look: Look = Look.LIT if root else _looks[id]
	match look:
		Look.LOCKED:
			for off: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				_dot(at + off, Color(color, 0.55))
			_dot(at, color.lightened(0.45))
			_diamond(at, 3 if size > 4 else 2, Color(color, 0.45))
		Look.READY:
			var beat := 0.5 + 0.5 * sin(_t * 4.0 + at.x)
			_diamond(at, 2, color)
			_dot(at, Color.WHITE)
			_diamond(at, size + roundi(beat * 2.0), Color(color.lightened(0.3), 0.85 - 0.45 * beat))
		Look.ASLEEP:
			var grey := color.lerp(Color("8a86a8"), 0.6)
			_diamond(at, size, Color(grey, 0.6))
			_diamond(at, 1, Color(grey, 0.5 + 0.2 * sin(_t * 1.2 + at.y)))
		Look.LIT:
			var age: float = _born.get(id, 9.0)
			var k := clampf((age - 0.2) / 0.12, 0.0, 1.0)
			if k <= 0.0:
				_dot(at, Color(color, 0.6))
				return
			var ray := size + 1 + roundi(1.2 * sin(_t * 2.6 + at.x * 0.7))
			if age < 0.75:
				ray += roundi(7.0 * (0.75 - age))
			_sparkle(at, ray, size, color, core)
			if age < 0.8:  # o anel do instante em que ela nasce
				var r := (age - 0.2) * 34.0
				for i in 28:
					_dot(at + Vector2.from_angle(TAU * i / 28.0) * r, Color(core, 1.0 - age / 0.8))
	if root:
		var spin := _t * 0.35
		for i in 24:
			var a := TAU * i / 24.0 + spin
			_dot(at + Vector2.from_angle(a) * 15.0, Color(color, 0.8 if i % 3 != 0 else 0.25))
		for i in 4:
			_diamond(at + Vector2.from_angle(TAU * i / 4.0 - spin) * 15.0, 1, Color("c8b4ff"))
	if id == _hover:
		var far := size + 6 + roundi(sin(_t * 5.0))
		for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			for i in 4:
				_dot(at + s * far - Vector2(s.x * i, 0), Color.WHITE)
				_dot(at + s * far - Vector2(0, s.y * i), Color.WHITE)


## Estrela acesa: quatro pontas compridas, quatro curtas e o miolo claro.
func _sparkle(at: Vector2, ray: int, size: int, color: Color, core: Color) -> void:
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for i in range(1, ray + 1):
			_dot(at + dir * i, Color(core.lerp(color, float(i) / ray), 1.0 - 0.75 * i / (ray + 1.0)))
	for dir: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		for i in range(1, size / 2 + 1):
			_dot(at + dir * i, Color(color, 1.0 - 0.3 * i))
	var half := 1 if size < 6 else 2
	for y in range(-half, half + 1):
		for x in range(-half, half + 1):
			if absi(x) + absi(y) <= half + (1 if half > 1 else 0):
				_dot(at + Vector2(x, y), Color.WHITE if absi(x) + absi(y) < 2 else core)


## Losango vazado de um pixel de traço.
func _diamond(at: Vector2, r: int, color: Color) -> void:
	for i in r:
		_dot(at + Vector2(i, i - r), color)
		_dot(at + Vector2(r - i, i), color)
		_dot(at + Vector2(-i, r - i), color)
		_dot(at + Vector2(i - r, -i), color)
