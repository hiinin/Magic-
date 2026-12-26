class_name DamageNumber
extends Sprite3D
## Número de dano em fonte de pixel própria (3x5, com contorno), que sobe e
## some. Cada pixel da fonte é exatamente 1 pixel do jogo, então fica nítido
## como o resto do visual.

const GROUP := &"damage_number"
const PPU := 24.0  # pixels do jogo por unidade (igual à câmera)
const LIFE := 0.7
const RISE := 0.7

## Dígitos 0-9, 3 colunas x 5 linhas (1 = pixel aceso).
const GLYPHS := [
	"111101101101111", "010110010010111", "111001111100111", "111001111001111",
	"101101111001001", "111100111001111", "111100111101111", "111001001001001",
	"111101111101111", "111101111001111",
]

var _t := 0.0
var _start := Vector3.ZERO


## Cria o número `amount` em `pos` (coordenadas do mundo).
static func spawn(parent: Node, pos: Vector3, amount: int, color := Color(0.85, 0.96, 1.0)) -> DamageNumber:
	var n := DamageNumber.new()
	n.texture = _make_texture(str(amount), color, Color("120a26"))
	parent.add_child(n)
	n.global_position = pos
	n._start = pos
	return n


func _ready() -> void:
	add_to_group(GROUP)
	pixel_size = 1.0 / PPU
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	no_depth_test = true
	# sem alpha_cut: assim é desenhado depois das magias, e nenhuma cobre o número
	render_priority = 10
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_t += delta
	var k := _t / LIFE
	if k >= 1.0:
		queue_free()
		return
	# sobe rápido e freia; no fim pisca antes de sumir
	global_position = _start + Vector3.UP * RISE * (1.0 - pow(1.0 - k, 3.0))
	visible = k < 0.75 or fmod(_t * 20.0, 2.0) < 1.0


static func _make_texture(text: String, fill: Color, outline: Color) -> ImageTexture:
	var w := text.length() * 4 - 1 + 2
	var h := 5 + 2
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var lit := []
	for i in text.length():
		var g: String = GLYPHS[text.unicode_at(i) - 48]
		for y in 5:
			for x in 3:
				if g[y * 3 + x] == "1":
					lit.append(Vector2i(1 + i * 4 + x, 1 + y))
	# contorno nos 8 vizinhos, depois o preenchimento por cima
	for p: Vector2i in lit:
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				img.set_pixel(p.x + ox, p.y + oy, outline)
	for p: Vector2i in lit:
		img.set_pixel(p.x, p.y, fill)
	return ImageTexture.create_from_image(img)
