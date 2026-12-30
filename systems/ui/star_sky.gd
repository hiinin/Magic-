extends SubViewport
## O desenho do céu dos elementos: estrelas, ligações, anéis e nuvens. É uma tela pequena (um
## pixel dela = ZOOM na tela), para ter o mesmo pixel do jogo; os textos vão por cima, nítidos.
##
## Aqui só se desenha. Quem usa liga `drawing` e, lá dentro, chama star(), link(), rings()...
## com o lugar de cada coisa em pixels do céu (element_tree.gd).
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

signal drawing

const ElementSky := preload("res://systems/elements/element_sky.gd")
const NEBULA := preload("res://shaders/sky_nebula.gdshader")
const Look := ElementSky.Look
const ZOOM := 3.0
const GOLD := Color("e8b13a")
## O meio da tela de 640x360, para onde a câmera da nebulosa olha parada. O mesmo do shader.
const REST := Vector2(245, 180)
## Nuvens que a nebulosa aceita.
const CLOUDS := 8
const SIDES: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
const CORNERS: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
const HALF := Vector2(0.5, 0.5)

## Segundos desde que a tela abriu: move os brilhos.
var time := 0.0
## A imagem pronta, já ampliada e no lugar.
var picture := TextureRect.new()

var _nebula := ShaderMaterial.new()
var _glow := Control.new()      # luz somada, embaixo
var _space := Control.new()     # pontos e linhas
var _halo := GradientTexture2D.new()
var _halos: Array = []          # [centro, raio, cor] de cada luz deste quadro


func _init() -> void:
	disable_3d = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_nebula.shader = NEBULA
	var back := ColorRect.new()
	back.material = _nebula
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.0)])
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 48
	_halo.height = 48
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_space.draw.connect(func() -> void:
		_halos.clear()
		drawing.emit())
	add_child(_space)
	picture.texture = get_texture()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Cobre a janela inteira, mesmo quando ela não é 16:9. `at` e `zoom` = onde ficou e quanto
## cresceu o desenho de 1920x1080.
func fit(window: Vector2, at: Vector2, zoom: float) -> void:
	var pixel := ZOOM * zoom
	var cells := Vector2i((window / pixel).ceil()) + Vector2i.ONE
	var shift := (at / pixel).ceil()
	size = cells
	picture.size = Vector2(cells) * pixel
	picture.position = at - shift * pixel
	_glow.position = shift
	_space.position = shift
	_nebula.set_shader_parameter("view_size", Vector2(cells))
	_nebula.set_shader_parameter("shift", shift)


func redraw() -> void:
	_space.queue_redraw()  # antes: é quem diz onde há luz
	_glow.queue_redraw()


## A nebulosa: para onde a câmera olha (x, y, aproximação) e as nuvens, cada uma
## [centro, força, tamanho, cor].
func paint(cam: Vector3, clouds: Array) -> void:
	var spots: Array[Vector4] = []
	var tints := PackedVector3Array()
	for i in CLOUDS:
		var c: Array = clouds[i] if i < clouds.size() else [Vector2.ZERO, 0.0, 0.0, Color.BLACK]
		spots.append(Vector4(c[0].x, c[0].y, c[1], c[2]))
		tints.append(Vector3(c[3].r, c[3].g, c[3].b))
	_nebula.set_shader_parameter("cam", cam)
	_nebula.set_shader_parameter("spot", spots)
	_nebula.set_shader_parameter("tint", tints)


func _draw_glow() -> void:
	for h: Array in _halos:
		_glow.draw_texture_rect(_halo, Rect2(h[0] - Vector2(h[1], h[1]), Vector2(h[1], h[1]) * 2.0), false, h[2])


# ---------------------------------------------------------------- peças

func dot(at: Vector2, color: Color) -> void:
	_space.draw_rect(Rect2(at.round(), Vector2.ONE), color)


## Um traço fino: o desenho apagado atrás de cada constelação.
func stroke(points: PackedVector2Array, color: Color) -> void:
	_space.draw_polyline(points, color, 1.0)


## Losango vazado de um pixel de traço.
func diamond(at: Vector2, r: int, color: Color) -> void:
	for i in r:
		dot(at + Vector2(i, i - r), color)
		dot(at + Vector2(r - i, i), color)
		dot(at + Vector2(-i, r - i), color)
		dot(at + Vector2(i - r, -i), color)


## Uma estrela e a luz dela. `tone` = [cor, miolo]; `age` = segundos desde que acendeu;
## `pointed` = é a que está apontada.
func star(at: Vector2, size_: int, look: Look, tone: Array, alpha: float, age := 9.0, pointed := false) -> void:
	if alpha < 0.02:
		return
	at = at.round()
	var color: Color = tone[0]
	var core: Color = tone[1]
	_light(at, size_, look, color, alpha, age, pointed)
	match look:
		Look.LOCKED:
			for off in SIDES:
				dot(at + off, Color(color, 0.55 * alpha))
			dot(at, Color(color.lightened(0.45), alpha))
			diamond(at, 4 if size_ > 5 else 3, Color(color, 0.45 * alpha))
		Look.READY:
			var beat := 0.5 + 0.5 * sin(time * 4.0 + at.x)
			diamond(at, 3, Color(color, alpha))
			dot(at, Color(1, 1, 1, alpha))
			diamond(at, size_ + roundi(beat * 2.0), Color(color.lightened(0.3), (0.85 - 0.45 * beat) * alpha))
		Look.ASLEEP:
			var grey := color.lerp(Color("8a86a8"), 0.6)
			diamond(at, size_, Color(grey, 0.6 * alpha))
			diamond(at, 1, Color(grey, (0.5 + 0.2 * sin(time * 1.2 + at.y)) * alpha))
		Look.LIT:
			if age < 0.2:
				dot(at, Color(color, 0.6 * alpha))
				return
			var ray := size_ + 1 + roundi(1.2 * sin(time * 2.6 + at.x * 0.7))
			if age < 0.75:
				ray += roundi(7.0 * (0.75 - age))
			_sparkle(at, ray, size_, color, core, alpha)
			if age < 0.8:  # o anel do instante em que ela nasce
				for i in 28:
					dot(at + Vector2.from_angle(TAU * i / 28.0) * (age - 0.2) * 34.0, Color(core, (1.0 - age / 0.8) * alpha))


func _light(at: Vector2, size_: int, look: Look, color: Color, alpha: float, age: float, pointed: bool) -> void:
	var on := clampf((age - 0.2) / 0.25, 0.0, 1.0) if look == Look.LIT else 0.0
	var r := (size_ * 3.2 + sin(time * 2.0 + at.x) * 1.5) * (0.6 + 0.4 * on)
	if age < 0.9:
		r += 26.0 * maxf(0.0, age - 0.22) * (0.9 - age) * 4.0
	var force := 0.75 * maxf(on, 0.35 if pointed else 0.0) * alpha
	if force > 0.01:
		_halos.append([at, r, Color(color, force)])


## Estrela acesa: quatro pontas compridas, quatro curtas e o miolo claro.
func _sparkle(at: Vector2, ray: int, size_: int, color: Color, core: Color, alpha: float) -> void:
	for dir in SIDES:
		for i in range(1, ray + 1):
			dot(at + dir * i, Color(core.lerp(color, float(i) / ray), (1.0 - 0.75 * i / (ray + 1.0)) * alpha))
	for dir in CORNERS:
		for i in range(1, size_ / 2 + 1):
			dot(at + dir * i, Color(color, (1.0 - 0.3 * i) * alpha))
	var half := 1 if size_ < 6 else 2
	for y in range(-half, half + 1):
		for x in range(-half, half + 1):
			if absi(x) + absi(y) <= half + (1 if half > 1 else 0):
				dot(at + Vector2(x, y), Color(Color.WHITE if absi(x) + absi(y) < 2 else core, alpha))


## Ligação entre duas estrelas, a `gap_a` de uma e `gap_b` da outra. Acesa, é uma linha por onde
## passa luz; pronta para acender, os pontinhos correm; fechada, ficam parados.
func link(a: Vector2, b: Vector2, gap_a: float, gap_b: float, look: Look, color: Color, alpha: float, age := 9.0,
		pointed := false) -> void:
	var length := a.distance_to(b) - gap_a - gap_b
	if length <= 0.0 or alpha < 0.02:
		return
	var way := (b - a).normalized()
	a += way * gap_a
	match look:
		Look.LOCKED, Look.READY:
			var d := fmod(time * 7.0, 4.0) if look == Look.READY else 0.0
			var tint := Color(Color.WHITE if pointed else color, (0.9 if pointed or look == Look.READY else 0.5) * alpha)
			while d < length:
				dot(a + way * d, tint)
				d += 4.0
		Look.ASLEEP:
			_space.draw_line(a + HALF, a + way * length + HALF, Color(color, 0.3 * alpha), 1.0)
		Look.LIT:
			# ao acender, a luz sai da estrela de trás e corre até a nova
			var reach := clampf(age / 0.22, 0.0, 1.0) * length
			_space.draw_line(a + HALF, a + way * reach + HALF, Color(color, 0.85 * alpha), 1.0)
			if reach < length:
				for i in 5:
					dot(a + way * maxf(0.0, reach - i), Color(1, 1, 1, 1.0 - i * 0.18))
				return
			# e depois continua passando, de tempos em tempos
			var head := fmod(time * 26.0 + a.x * 3.0 + a.y, 110.0)
			for i in 7:
				if head - i > 0.0 and head - i < length:
					dot(a + way * (head - i), Color(color.lerp(Color.WHITE, 0.85), (1.0 - i * 0.14) * alpha))


## Os 12 pontinhos em volta de uma habilidade: um por estrela, em quatro grupos de três.
## `lit` = quantas acesas em cada caminho.
func orbit(at: Vector2, radius: float, lit: Array, color: Color, alpha: float, pointed: bool) -> void:
	if alpha < 0.02:
		return
	for path in 4:
		for step in 3:
			var p := at + Vector2.from_angle(PI / 2.0 * path + 0.37 + step * 0.42 - PI + time * 0.1) * radius
			var on: bool = step < lit[path]
			dot(p, Color(Color.WHITE if on else color, (1.0 if on else (0.8 if pointed else 0.5)) * alpha))
			if on and radius > 11.0:
				for off in SIDES:
					dot(p + off, Color(color, 0.9 * alpha))


## A estrela do meio: anel de pontinhos girando, com quatro losangos.
func wheel(at: Vector2, radius: float, color: Color, alpha: float) -> void:
	var spin := time * 0.35
	var dots := roundi(radius * 1.6)
	for i in dots:
		dot(at + Vector2.from_angle(TAU * i / dots + spin) * radius, Color(color, (0.8 if i % 3 != 0 else 0.25) * alpha))
	for i in 4:
		diamond((at + Vector2.from_angle(TAU * i / 4.0 - spin) * radius).round(), 1, Color(color.lightened(0.35), alpha))


## Anéis de astrolábio: giram bem devagar, com um marcador que corre em cada um. Abaixo de
## `cut` eles somem, para não riscar o texto do pé da tela.
func rings(center: Vector2, axes: Array, cut: float) -> void:
	for i in axes.size():
		var axis: Vector2 = axes[i]
		var turn := time * 0.02 * (1.0 if i % 2 == 0 else -1.0)
		var dots := 120 + i * 60
		for k in dots:
			var out := Vector2.from_angle(TAU * k / dots + turn)
			var at := center + out * axis
			if at.y > cut:
				continue
			if k % 15 == 0:
				for j in 4:
					dot(at + out * (j - 1.5), Color(GOLD, 0.85))
			else:
				dot(at, Color(GOLD, 0.6 if k % 3 == 0 else 0.34))
		var mark := center + Vector2.from_angle(time * (0.09 - 0.02 * i) + i * 2.2) * axis
		if mark.y < cut:
			dot(mark, Color("ffe7a8"))
			for off in SIDES:
				dot(mark.round() + off, Color(GOLD, 0.8))


## Quatro cantos brancos em volta do que está apontado.
func aim(at: Vector2, r: int) -> void:
	at = at.round()
	var far := r + roundi(sin(time * 5.0))
	for s in CORNERS:
		for i in 4:
			dot(at + s * far - Vector2(s.x * i, 0), Color.WHITE)
			dot(at + s * far - Vector2(0, s.y * i), Color.WHITE)
