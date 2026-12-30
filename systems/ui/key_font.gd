extends RefCounted
## A letra das teclas. A Jacquard é gótica: nela o E parece um C e o Q, um U. A tecla que
## se tem de apertar precisa ser lida de relance, então tem letra própria: reta, grossa e só
## maiúscula, desenhada aqui embaixo em pixel. Todo o resto continua na Jacquard.
##
##   KeyFont.cap(canvas, "E", meio)      a tecla inteira, na barra e nos avisos do mapa
##   KeyFont.write(botao, "Shift")       só o nome dela, num botão
##   KeyFont.inline("E")                 numa plaquinha, no meio de um texto da Jacquard

const UiFonts := preload("res://systems/ui/ui_fonts.gd")

## Tamanhos: quantos pixels da tela cada pixel da letra ocupa.
const SMALL := 21    # 1
const MEDIUM := 42   # 2
const BIG := 63      # 3, o mesmo dos ícones

const PIXEL := 3.0   # a tecla desenhada usa o pixel dos ícones
const HIGH := 17     # altura dela, nesses pixels
const EDGE := Color("140b1c")
## Tampa, brilho de cima, lado e letra: pronta e apagada (em recarga ou sem mana).
const LIGHT := [Color("f3e9d2"), Color("ffffff"), Color("a8927a"), Color("1d1430")]
const DIM := [Color("8d84a3"), Color("a9a0be"), Color("564d6e"), Color("241b38")]

const RISE := 10       # linhas acima da base; as que sobram ficam embaixo (a vírgula, o Ç)
const INLINE := 0xE000 # daqui para a frente, a letra já na plaquinha da tecla
const OPEN := INLINE + 1   # as duas pontas da plaquinha
const CLOSE := INLINE + 2

## Cada grupo: as letras e o desenho delas, lado a lado.
const DRAWN := [
	["ABCDEFG", """
..###.. ######. .#####. #####.. ###### ###### .#####.
.#####. ####### ####### ######. ###### ###### #######
##...## ##...## ##...## ##..### ##.... ##.... ##...##
##...## ##...## ##..... ##...## ##.... ##.... ##.....
##...## ######. ##..... ##...## #####. #####. ##.####
####### ######. ##..... ##...## #####. #####. ##.####
####### ##...## ##..... ##...## ##.... ##.... ##...##
##...## ##...## ##...## ##..### ##.... ##.... ##...##
##...## ####### ####### ######. ###### ##.... #######
##...## ######. .#####. #####.. ###### ##.... .#####.
"""],
	["HIJKLMN", """
##...## ###### ...#### ##...## ##.... ##....## ##...##
##...## ###### ...#### ##..### ##.... ###..### ###..##
##...## ..##.. ....##. ##.###. ##.... ######## ###..##
##...## ..##.. ....##. #####.. ##.... ######## ####.##
####### ..##.. ....##. ####... ##.... ##.##.## ####.##
####### ..##.. ....##. ####... ##.... ##.##.## ##.####
##...## ..##.. ##..##. #####.. ##.... ##....## ##.####
##...## ..##.. ##..##. ##.###. ##.... ##....## ##..###
##...## ###### ######. ##..### ###### ##....## ##..###
##...## ###### .####.. ##...## ###### ##....## ##...##
"""],
	["OPQRSTU", """
.#####. ######. .#####.. ######. .#####. ######## ##...##
####### ####### #######. ####### ####### ######## ##...##
##...## ##...## ##...##. ##...## ##...## ...##... ##...##
##...## ##...## ##...##. ##...## ##..... ...##... ##...##
##...## ####### ##...##. ####### ######. ...##... ##...##
##...## ######. ##.#.##. ######. .###### ...##... ##...##
##...## ##..... ##.####. ##.##.. .....## ...##... ##...##
##...## ##..... ##..###. ##.###. ##...## ...##... ##...##
####### ##..... ######## ##..### ####### ...##... #######
.#####. ##..... .####.## ##...## .#####. ...##... .#####.
"""],
	["VWXYZ", """
##....## ##......## ##....## ##....## #######
##....## ##......## ##....## ##....## #######
##....## ##..##..## .##..##. .##..##. ....###
##....## ##..##..## ..####.. .##..##. ...###.
.##..##. ##..##..## ...##... ..####.. ..###..
.##..##. ##..##..## ...##... ..####.. .###...
.##..##. ##.####.## ..####.. ...##... ###....
..####.. ########## .##..##. ...##... ##.....
..####.. .###..###. ##....## ...##... #######
...##... .##....##. ##....## ...##... #######
"""],
	["0123456789", """
.#####. ..##.. .#####. .#####. ....### ####### .#####. ####### .#####. .#####.
####### .###.. ####### ####### ...#### ####### ####### ####### ####### #######
##...## ####.. ##...## ##...## ..##.## ##..... ##..... .....## ##...## ##...##
##..### ..##.. .....## .....## .##..## ##..... ##..... ....##. ##...## ##...##
##.#### ..##.. ....### ..####. ##...## ######. ######. ....##. .#####. #######
####.## ..##.. ..####. ..####. ##...## ####### ####### ...##.. .#####. .######
###..## ..##.. .###... .....## ####### .....## ##...## ...##.. ##...## .....##
##...## ..##.. ###.... ##...## ####### ##...## ##...## ..##... ##...## .....##
####### ###### ####### ####### .....## ####### ####### ..##... ####### #######
.#####. ###### ####### .#####. .....## .#####. .#####. ..##... .#####. .#####.
"""],
	["Ç,.-—()/+'", """
.#####. .. .. ..... ........ ..## ##.. ....## ...... ##
####### .. .. ..... ........ .##. .##. ....## ...... ##
##...## .. .. ..... ........ ##.. ..## ...##. ..##.. ##
##..... .. .. ..... ........ ##.. ..## ...##. ..##.. ..
##..... .. .. ##### ######## ##.. ..## ..##.. ###### ..
##..... .. .. ##### ######## ##.. ..## ..##.. ###### ..
##..... .. .. ..... ........ ##.. ..## .##... ..##.. ..
##...## .. .. ..... ........ ##.. ..## .##... ..##.. ..
####### ## ## ..... ........ .##. .##. ##.... ...... ..
.#####. ## ## ..... ........ ..## ##.. ##.... ...... ..
..##... .# .. ..... ........ .... .... ...... ...... ..
.##.... #. .. ..... ........ .... .... ...... ...... ..
"""],
]

static var _font: FontFile
static var _known := {}   # letra maiúscula -> as linhas do desenho


static func font() -> FontFile:
	if _font == null:
		_build()
	return _font


## A tecla com o meio em `at`. `room` = a largura que ela pode ocupar; `dim` = apagada;
## `down` = com o dedo em cima.
static func cap(canvas: CanvasItem, key: String, at: Vector2, room := 400.0, dim := false, down := false) -> void:
	var letter := _size_for(key, room)
	var size := cap_size(key, room)
	var tones: Array = DIM if dim else LIGHT
	var pos := ((at - size * 0.5) / PIXEL).round() * PIXEL
	var sunk := 2.0 * PIXEL if down else 0.0
	var side := Vector2(PIXEL, 0)
	# contorno com os cantos cortados, o lado e, por cima, a tampa: apertada, ela encosta na base
	canvas.draw_rect(Rect2(pos + Vector2(PIXEL, sunk), Vector2(size.x - 2.0 * PIXEL, size.y - sunk)), EDGE)
	canvas.draw_rect(Rect2(pos + Vector2(0, PIXEL + sunk), Vector2(size.x, size.y - 2.0 * PIXEL - sunk)), EDGE)
	canvas.draw_rect(Rect2(pos + side + Vector2(0, size.y - 4.0 * PIXEL), Vector2(size.x - 2.0 * PIXEL, 3.0 * PIXEL)), tones[2])
	var top := Rect2(pos + side + Vector2(0, PIXEL + sunk), Vector2(size.x - 2.0 * PIXEL, size.y - 4.0 * PIXEL))
	canvas.draw_rect(top, tones[0])
	canvas.draw_rect(Rect2(top.position, Vector2(top.size.x, PIXEL)), tones[1])
	var wide := font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x - letter / SMALL
	var base := top.get_center() + Vector2(-wide * 0.5, RISE * letter / SMALL * 0.5 + PIXEL * 0.5)
	canvas.draw_string(font(), base.round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, letter, tones[3])


static func cap_size(key: String, room := 400.0) -> Vector2:
	var wide := font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, _size_for(key, room)).x
	return Vector2(maxf(16.0, ceilf(wide / PIXEL) + 7.0), HIGH) * PIXEL


## O nome da tecla num botão, na letra média, ou na pequena se não couber em `room`.
static func write(button: Button, key: String, room: float) -> void:
	var wide := font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, MEDIUM).x
	button.add_theme_font_override("font", font())
	button.add_theme_font_size_override("font_size", MEDIUM if wide <= room else SMALL)
	button.text = key


## A tecla para pôr no meio de um texto da Jacquard, já dentro de uma plaquinha.
static func inline(key: String) -> String:
	font()  # é ela que ensina as plaquinhas à Jacquard
	var plate := String.chr(OPEN)
	for letter in key.to_upper():
		var code := letter.unicode_at(0)
		if letter != " " and (code > 0xFF or not _known.has(letter)):
			return key
		plate += String.chr(INLINE + code)
	return plate + String.chr(CLOSE)


## Letra grande para tecla de nome curto; as compridas vão na média, e na pequena se não couber.
static func _size_for(key: String, room: float) -> int:
	var wide := font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
	if wide * 3.0 <= minf(78.0, room - 21.0):
		return BIG
	return MEDIUM if wide * 2.0 <= room - 21.0 else SMALL


# ---------------------------------------------------------------- montagem

static func _build() -> void:
	for group: Array in DRAWN:
		for line: String in (group[1] as String).strip_edges().split("\n"):
			var pieces := line.split(" ", false)
			for i in pieces.size():
				var letter: String = group[0][i]
				if not _known.has(letter):
					_known[letter] = PackedStringArray()
				_known[letter].append(pieces[i])
	var strip := Image.create(1024, 32, false, Image.FORMAT_LA8)
	_font = FontFile.new()
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_font.allow_system_fallback = false
	_font.fixed_size = SMALL
	_font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	_font.set_cache_ascent(0, SMALL, 12)
	_font.set_cache_descent(0, SMALL, 3)
	var x := 0
	for letter: String in _known:
		var rows: PackedStringArray = _known[letter]
		var wide := rows[0].length()
		for y in rows.size():
			for k in wide:
				if rows[y][k] == "#":
					strip.set_pixel(x + k, y, Color.WHITE)
		var codes := [letter.unicode_at(0), letter.to_lower().unicode_at(0)]
		for code: int in codes:
			_glyph(code, Rect2(x, 0, wide, rows.size()), Vector2(0, -RISE), wide + 1)
		if codes[0] <= 0xFF:
			_plate(strip, x, codes[0], wide + 1, rows)
		x += wide + 2
	_glyph(32, Rect2(1020, 0, 1, 1), Vector2.ZERO, 4)
	_plate(strip, x, 32, 4)
	_plate(strip, x + 8, OPEN - INLINE, 3)
	_plate(strip, x + 16, CLOSE - INLINE, 2)
	for corner: Vector2i in [Vector2i(x + 8, 14), Vector2i(x + 8, 27), Vector2i(x + 8, 29), Vector2i(x + 17, 14), Vector2i(x + 17, 27), Vector2i(x + 17, 29)]:
		strip.set_pixelv(corner, Color(1, 1, 1, 0))
	_font.set_texture_image(0, Vector2i(SMALL, 0), 0, strip)
	# as plaquinhas entram na Jacquard, e a letra que não está aqui vem da fonte do projeto
	var jacquard: Font = UiFonts.TEXT_FONT
	jacquard.fallbacks = [_font]
	if ThemeDB.fallback_font != jacquard:
		_font.fallbacks = [ThemeDB.fallback_font]


## Um pedaço da plaquinha, com a letra vazada; o fio de baixo é o lado da tecla. Os pedaços
## se encostam: ponta, letras, ponta.
static func _plate(strip: Image, x: int, code: int, wide: int, rows := PackedStringArray()) -> void:
	strip.fill_rect(Rect2i(x, 14, wide, 14), Color.WHITE)
	strip.fill_rect(Rect2i(x, 29, wide, 1), Color.WHITE)
	for y in mini(rows.size(), RISE + 2):
		for k in rows[y].length():
			if rows[y][k] == "#":
				strip.set_pixel(x + k, 16 + y, Color(1, 1, 1, 0))
	_glyph(INLINE + code, Rect2(x, 14, wide, 16), Vector2(0, -RISE - 2), wide)


static func _glyph(code: int, uv: Rect2, offset: Vector2, advance: float) -> void:
	var size := Vector2i(SMALL, 0)
	_font.set_glyph_advance(0, SMALL, code, Vector2(advance, 0))
	_font.set_glyph_offset(0, size, code, offset)
	_font.set_glyph_size(0, size, code, uv.size)
	_font.set_glyph_uv_rect(0, size, code, uv)
	_font.set_glyph_texture_idx(0, size, code, 0)
