class_name UiIcons
extends RefCounted
## Ícones das habilidades (32x32) e molduras da barra (48x56), pintados em pixel
## por código. Cada um é pintado uma vez e guardado; a versão cinza é a da recarga.
##
## Um ícone novo é uma função _<id> que pinta em `_img` com as peças de baixo
## (_orb, _flame, _true_flame, _bolt, _shard...). Toda peça já vem com contorno de tinta.

const SIZE := 32
const FRAME := Vector2i(48, 56)
## Onde o ícone entra na moldura.
const ICON_AT := Vector2(8, 16)
const INK := Color("0c0714")
const STONE := Color("4b4658")
const BRASS := Color("b8893a")

## id -> ImageTexture. A cinza fica em "<id>/cinza".
static var _cache := {}

var _img: Image


## Ícone de uma habilidade ou ataque.
static func icon(id: StringName, grey := false) -> ImageTexture:
	return _painted(id, grey, func(b: UiIcons) -> void:
		b._img = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		b._ground(b._pal(Elements.of_skill(id)))
		b.call("_" + id))


## Moldura do tema do elemento; &"" = vazia.
static func frame(theme: StringName, grey := false) -> ImageTexture:
	return _painted(StringName("moldura_" + theme), grey, func(b: UiIcons) -> void:
		b._img = Image.create(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
		b._frame(theme))


static func _painted(key: StringName, grey: bool, paint: Callable) -> ImageTexture:
	if not _cache.has(key):
		var b := UiIcons.new()
		paint.call(b)
		_cache[key] = ImageTexture.create_from_image(b._img)
		_cache[StringName(key + "/cinza")] = ImageTexture.create_from_image(_greyed(b._img))
	return _cache[StringName(key + "/cinza") if grey else key]


static func _greyed(img: Image) -> Image:
	var out := img.duplicate() as Image
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			var g := c.get_luminance() * 0.62 + 0.03
			out.set_pixel(x, y, Color(g, g, g * 1.08, c.a))
	return out


# ---------------------------------------------------------------- peças

## Tons de um elemento: d escuro, s sombra, m principal, l claro, c miolo.
func _pal(element: StringName) -> Dictionary:
	var m := Elements.color(element)
	var c := Elements.color(element, "core")
	var d := Elements.color(element, "dark")
	return {d = d, s = m.lerp(d, 0.55), m = m, l = m.lerp(c, 0.5), c = c}


func _dot(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < _img.get_width() and y < _img.get_height():
		_img.set_pixel(x, y, c)


## Fundo: um clarão do elemento no meio, em xadrez de pixels, e o canto escuro.
func _ground(p: Dictionary) -> void:
	var tones := [INK, (p.d as Color).lerp(INK, 0.8), (p.d as Color).lerp(INK, 0.62), (p.d as Color).lerp(INK, 0.42)]
	var bayer := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for y in SIZE:
		for x in SIZE:
			var v: float = 3.6 - Vector2(x - 15.5, y - 15.5).length() / 5.6 + (bayer[(y & 3) * 4 + (x & 3)] / 16.0 - 0.5)
			_dot(x, y, tones[clampi(int(v), 0, 3)])


func _disk(at: Vector2, r: Vector2, c: Color) -> void:
	for y in range(floori(at.y - r.y), ceili(at.y + r.y) + 1):
		for x in range(floori(at.x - r.x), ceili(at.x + r.x) + 1):
			if ((Vector2(x, y) - at) / r).length_squared() <= 1.0:
				_dot(x, y, c)


func _ring(at: Vector2, r: Vector2, wide: float, c: Color) -> void:
	for y in range(floori(at.y - r.y), ceili(at.y + r.y) + 1):
		for x in range(floori(at.x - r.x), ceili(at.x + r.x) + 1):
			var v := Vector2(x, y) - at
			if (v / r).length_squared() <= 1.0 and (v / (r - Vector2.ONE * wide)).length_squared() > 1.0:
				_dot(x, y, c)


func _poly(points: PackedVector2Array, c: Color) -> void:
	var box := Rect2(points[0], Vector2.ZERO)
	for q in points:
		box = box.expand(q)
	for y in range(floori(box.position.y), ceili(box.end.y) + 1):
		for x in range(floori(box.position.x), ceili(box.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), points):
				_dot(x, y, c)


func _line(a: Vector2, b: Vector2, wide: float, c: Color) -> void:
	var r := wide * 0.5
	var low := a.min(b) - Vector2(r, r)
	var high := a.max(b) + Vector2(r, r)
	for y in range(floori(low.y), ceili(high.y) + 1):
		for x in range(floori(low.x), ceili(high.x) + 1):
			var q := Vector2(x, y)
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)) <= r:
				_dot(x, y, c)


func _path(points: Array, wide: float, c: Color) -> void:
	for i in points.size() - 1:
		_line(points[i], points[i + 1], wide, c)


## Raio em zigue-zague: tinta, cor e miolo.
func _bolt(points: Array, p: Dictionary, wide := 2.4) -> void:
	_path(points, wide + 2.4, INK)
	_path(points, wide, p.m)
	_path(points, maxf(1.0, wide * 0.42), p.c)


func _orb(at: Vector2, r: float, p: Dictionary) -> void:
	_disk(at, Vector2.ONE * (r + 1.2), INK)
	_disk(at, Vector2.ONE * r, p.s)
	_disk(at + Vector2(-0.12, -0.12) * r, Vector2.ONE * r * 0.84, p.m)
	_disk(at + Vector2(-0.2, -0.2) * r, Vector2.ONE * r * 0.56, p.l)
	_disk(at + Vector2(-0.28, -0.28) * r, Vector2.ONE * r * 0.3, p.c)


## Labareda com a base em `at`; `lean` tomba a ponta para o lado.
func _flame(at: Vector2, high: float, wide: float, p: Dictionary, lean := 0.0) -> void:
	var shape := [Vector2(0.08, -1.0), Vector2(0.3, -0.62), Vector2(0.26, -0.5), Vector2(0.5, -0.32), Vector2(0.4, -0.06), Vector2(0.15, 0.04), Vector2(-0.2, 0.04),
			Vector2(-0.44, -0.1), Vector2(-0.5, -0.36), Vector2(-0.3, -0.62), Vector2(-0.22, -0.46)]
	for t: Array in [[1.0, 1.3, INK], [1.0, 0.0, p.m], [0.7, 0.0, p.l], [0.4, 0.0, p.c]]:
		var out := PackedVector2Array()
		for q: Vector2 in shape:
			out.append(at + Vector2(q.x * wide + lean * -q.y * high, q.y * high) * float(t[0]))
		if t[1] > 0.0:
			var grown := Geometry2D.offset_polygon(out, t[1])
			if not grown.is_empty():
				out = grown[0]
		_poly(out, t[2])


## Cristal da base `from` até a ponta `to`, com um lado claro e outro escuro.
func _shard(from: Vector2, to: Vector2, wide: float, p: Dictionary) -> void:
	var side := (to - from).orthogonal().normalized() * wide * 0.5
	if side.x > 0.0:
		side = -side
	var mid := from.lerp(to, 0.35)
	var whole := PackedVector2Array([from + side * 0.55, mid + side, to, mid - side, from - side * 0.55])
	var grown := Geometry2D.offset_polygon(whole, 1.3)
	_poly(grown[0] if not grown.is_empty() else whole, INK)
	_poly(whole, p.s)
	_poly(PackedVector2Array([from + side * 0.55, mid + side, to, from]), p.l)
	_line(mid + side * 0.35, to.lerp(mid, 0.3), 1.0, p.c)


## Nuvem redonda.
func _puff(at: Vector2, r: float, p: Dictionary) -> void:
	_disk(at, Vector2.ONE * (r + 1.1), INK)
	_disk(at, Vector2.ONE * r, p.s)
	_disk(at + Vector2(-0.1, -0.2) * r, Vector2.ONE * r * 0.8, p.m)
	_disk(at + Vector2(-0.2, -0.36) * r, Vector2.ONE * r * 0.48, p.c)


func _flake(at: Vector2, r: float, p: Dictionary) -> void:
	for t: Array in [[3.0, INK], [1.2, p.c]]:
		for i in 6:
			var d := Vector2.from_angle(TAU * i / 6.0 + PI / 2.0)
			_line(at, at + d * r, t[0], t[1])
			if r > 4.0:
				for s: float in [-1.0, 1.0]:
					_line(at + d * r * 0.55, at + d * r * 0.55 + d.rotated(0.95 * s) * r * 0.36, t[0], t[1] if t[0] > 2.0 else p.m)


func _stars(points: Array, c: Color) -> void:
	for q: Array in points:
		_dot(q[0], q[1], c)
		if q.size() > 2:
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				_dot(int(q[0]) + d.x, int(q[1]) + d.y, Color(c.darkened(0.25)))


func _v(list: Array) -> Array:
	var out := []
	for i in range(0, list.size(), 2):
		out.append(Vector2(list[i], list[i + 1]))
	return out


# ---------------------------------------------------------------- sem elemento

func _mana() -> void:
	var p := _pal(&"mana")
	_ring(Vector2(15.5, 15.5), Vector2(14, 5), 1.6, p.d)
	_orb(Vector2(15.5, 15.5), 7.5, p)
	for x in range(3, 29):  # a frente do anel passa por cima da esfera
		var y := 15.5 + 4.4 * sqrt(maxf(0.0, 1.0 - pow((x - 15.5) / 13.2, 2.0)))
		_dot(x, roundi(y) + 1, INK)
		_dot(x, roundi(y), p.m if x % 5 else p.c)
	_stars([[5, 6, 1], [26, 5], [25, 25, 1], [7, 26]], p.c)


# ---------------------------------------------------------------- fogo

func _fogo() -> void:
	var p := _pal(&"fogo")
	for t: Array in [[3, 25, 12, 20, 4.0], [5, 29, 14, 22, 3.4], [2, 20, 11, 16, 3.0]]:
		_line(Vector2(t[0], t[1]), Vector2(t[2], t[3]), float(t[4]) + 2.4, INK)
	for t: Array in [[3, 25, 12, 20, 4.0], [5, 29, 14, 22, 3.4], [2, 20, 11, 16, 3.0]]:
		_line(Vector2(t[0], t[1]), Vector2(t[2], t[3]), t[4], p.s)
		_line(Vector2(float(t[0]) + 3, float(t[1]) - 2), Vector2(t[2], t[3]), float(t[4]) * 0.5, p.m)
	_orb(Vector2(19, 13), 8.6, p)
	_line(Vector2(9, 20), Vector2(15, 17), 1.4, p.l)
	_stars([[27, 24, 1], [23, 27], [6, 9], [11, 5]], p.l)


func _fogo_q() -> void:
	var p := _pal(&"fogo")
	for i in 5:  # as de trás primeiro
		var a := PI + PI * (i + 0.5) / 5.0
		_flame(Vector2(15.5 + cos(a) * 11.5, 18 + sin(a) * 7.0), 9.0, 6.0, p, cos(a) * 0.3)
	_disk(Vector2(15.5, 18), Vector2(11, 6.6), INK)
	_disk(Vector2(15.5, 18), Vector2(10, 5.6), p.s)
	_disk(Vector2(15.5, 18), Vector2(7.5, 3.8), p.m)
	_disk(Vector2(15.5, 18), Vector2(4.6, 2.2), p.c)
	for i in 5:
		var a := PI * (i + 0.5) / 5.0
		_flame(Vector2(15.5 + cos(a) * 12.0, 24 + sin(a) * 6.0), 8.0, 6.0, p, cos(a) * 0.3)


func _fogo_e() -> void:
	var p := _pal(&"fogo")
	for t: Array in [[8, 22, 17.0, 8.0], [23, 22, 18.0, 8.0], [15.5, 22, 21.0, 9.0], [3, 24, 13.0, 7.0], [28, 24, 13.0, 7.0], [11, 25, 12.0, 7.0], [20, 25, 12.0, 7.0]]:
		_flame(Vector2(t[0], t[1]), t[2], t[3], p)
	for row in 2:  # a mureta de onde elas saem
		for i in 5:
			var x := -3 + i * 8 + 4 * row
			for y in 3:
				for k in 7:
					_dot(x + k, 25 + row * 4 + y, Color("5a2a22") if y > 0 else Color("a5452c"))
			_dot(x + 7, 25 + row * 4, INK)
			_dot(x + 7, 26 + row * 4, INK)
			_dot(x + 7, 27 + row * 4, INK)
		for x in 32:
			_dot(x, 24 + row * 4, INK)


func _fogo_r() -> void:
	var p := _pal(&"fogo")
	for t: Array in [[29, 1, 16, 14, 9.0, p.d], [30, 3, 16, 15, 7.0, p.s], [27, 1, 15, 14, 5.0, p.m], [27, 4, 16, 15, 2.4, p.l]]:
		_line(Vector2(t[0], t[1]), Vector2(t[2], t[3]), t[4], t[5])
	_disk(Vector2(12.5, 18), Vector2(9.4, 9.2), INK)
	_disk(Vector2(12.5, 18), Vector2(8.2, 8), Color("3a2230"))
	_disk(Vector2(11.5, 17), Vector2(6.4, 6), Color("5c3640"))
	_path(_v([6, 15, 10, 17, 12, 21, 17, 22]), 1.6, p.m)
	_path(_v([10, 17, 15, 13, 18, 14]), 1.6, p.m)
	_path(_v([9, 17, 12, 20]), 1.0, p.c)
	_disk(Vector2(8, 28), Vector2(8, 2.2), p.s)
	_disk(Vector2(8, 28), Vector2(5, 1.2), p.c)
	_stars([[3, 9, 1], [5, 23], [24, 22, 1], [21, 27]], p.l)


# ---------------------------------------------------------------- raio

func _raio() -> void:
	var p := _pal(&"raio")
	_bolt(_v([2, 25, 9, 21, 7, 16, 15, 14]), p, 3.0)
	_bolt(_v([15, 14, 20, 18, 19, 9, 28, 5]), p, 3.0)
	_bolt(_v([15, 14, 18, 22, 22, 20, 27, 26]), p, 2.2)
	for t: Array in [[15, 14, 3.2], [28, 5, 2.4], [27, 26, 2.4], [3, 25, 2.4]]:
		_disk(Vector2(t[0], t[1]), Vector2.ONE * (float(t[2]) + 1.2), INK)
		_disk(Vector2(t[0], t[1]), Vector2.ONE * float(t[2]), p.d)
		_disk(Vector2(t[0], t[1]), Vector2.ONE * (float(t[2]) - 1.0), p.c)


func _raio_q() -> void:
	var p := _pal(&"raio")
	_disk(Vector2(15.5, 27), Vector2(12, 3.4), p.d)
	_disk(Vector2(15.5, 27), Vector2(7, 2.0), p.m)
	_bolt(_v([15, 26, 8, 28, 3, 25]), p, 1.4)
	_bolt(_v([16, 26, 23, 28, 28, 24]), p, 1.4)
	var big := PackedVector2Array(_v([17, 0, 25, 0, 19, 10, 24, 10, 14, 27, 16, 15, 10, 15]))
	_poly(Geometry2D.offset_polygon(big, 1.5)[0], INK)
	_poly(big, p.m)
	_poly(PackedVector2Array(_v([19, 1, 23, 1, 17, 11, 21, 12, 15, 23, 18, 13, 13, 13])), p.c)


func _raio_e() -> void:
	var p := _pal(&"raio")
	for t: Array in [[15, 15, 9, 8, 10, 4, 3, 3], [16, 15, 22, 10, 21, 5, 28, 2], [16, 16, 23, 20, 22, 25, 29, 28], [15, 16, 8, 21, 9, 26, 2, 29]]:
		_bolt(_v(t), p, 1.6)
	_orb(Vector2(15.5, 15.5), 8.0, {d = p.d, s = Color("4a2a9a"), m = p.d, l = p.m, c = p.c})
	_path(_v([9, 18, 13, 16, 14, 20, 20, 17, 22, 13]), 1.4, p.m)


func _raio_r() -> void:
	var p := _pal(&"raio")
	_bolt(_v([7, 12, 4, 19, 8, 20, 4, 30]), p, 2.0)
	_bolt(_v([25, 12, 28, 18, 24, 20, 27, 30]), p, 2.0)
	_bolt(_v([17, 12, 13, 19, 19, 20, 14, 31]), p, 3.4)
	var cloud := {s = Color("2a1c48"), m = Color("4a3578"), c = Color("8a6cc8")}
	for t: Array in [[5, 9, 5.0], [27, 9, 5.0], [11, 6, 6.0], [21, 6, 6.0], [16, 9, 6.0]]:
		_puff(Vector2(t[0], t[1]), t[2], cloud)


# ---------------------------------------------------------------- gelo

func _gelo() -> void:
	var p := _pal(&"gelo")
	_shard(Vector2(8, 26), Vector2(6, 3), 6.0, p)
	_shard(Vector2(12, 28), Vector2(29, 16), 6.0, p)
	_shard(Vector2(6, 28), Vector2(26, 4), 8.0, p)
	_stars([[28, 27, 1], [17, 4], [29, 9], [3, 14]], p.c)


func _gelo_q() -> void:
	var p := _pal(&"gelo")
	_shard(Vector2(25, 28), Vector2(28, 2), 9.0, p)
	_shard(Vector2(18, 28), Vector2(18, 7), 8.0, p)
	_shard(Vector2(11, 28), Vector2(9, 13), 7.0, p)
	_shard(Vector2(5, 29), Vector2(2, 19), 5.0, p)
	for x in 32:
		var y := 27 + int(1.5 * sin(x * 0.8))
		for k in range(y, 32):
			_dot(x, k, p.c if k == y else (p.m if k < y + 2 else p.d))


func _gelo_e() -> void:
	var p := _pal(&"gelo")
	for t: Array in [[14.0, 5.0, 0.2], [11.0, 9.0, 2.4], [13.0, 12.0, 4.2]]:  # vento em volta
		for i in 26:
			var a := float(t[2]) + i * 0.1
			var at := Vector2(15.5 + cos(a) * float(t[0]), 15.5 + sin(a) * float(t[1]))
			_disk(at, Vector2.ONE * (1.4 - absf(i - 13) * 0.05), p.s if i % 9 else p.m)
	_flake(Vector2(15.5, 15.5), 10.5, p)
	_disk(Vector2(15.5, 15.5), Vector2(2, 2), p.c)
	_flake(Vector2(26, 5), 3.4, p)
	_flake(Vector2(5, 26), 3.4, p)


func _gelo_r() -> void:
	var p := _pal(&"gelo")
	var c := Vector2(15.5, 15.5)
	for i in 4:
		var d := Vector2.from_angle(TAU * (i + 0.5) / 4.0)
		_shard(c + d * 3.0, c + d * 15.0, 6.0, p)
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0)
		_shard(c + d * 2.0, c + d * 15.5, 6.5, p)
	_disk(c, Vector2.ONE * 5.4, INK)
	_disk(c, Vector2.ONE * 4.2, p.m)
	_disk(c, Vector2.ONE * 2.8, p.c)


# ---------------------------------------------------------------- plasma

func _plasma_ataque() -> void:
	var p := _pal(&"plasma")
	var r := _pal(&"raio")
	_ring(Vector2(15.5, 15.5), Vector2(13.6, 13.6), 1.6, p.d)
	_orb(Vector2(15.5, 15.5), 9.0, {d = p.d, s = p.d, m = p.m, l = p.l, c = p.c})
	_bolt(_v([8, 21, 13, 18, 11, 14, 17, 13]), r, 1.4)
	_bolt(_v([22, 10, 26, 8, 25, 4, 30, 2]), r, 1.8)
	_bolt(_v([22, 21, 26, 22, 26, 27, 30, 29]), r, 1.8)
	_bolt(_v([9, 9, 5, 9, 5, 4, 1, 3]), r, 1.8)


func _plasma_raio() -> void:
	var f := _pal(&"plasma")
	for t: Array in [[5, 28, 12.0], [26, 28, 13.0]]:
		_flame(Vector2(t[0], t[1]), t[2], 7.0, f)
	var big := PackedVector2Array(_v([15, 0, 23, 0, 18, 9, 23, 9, 14, 26, 15, 14, 9, 14]))
	var r := _pal(&"raio")
	_poly(Geometry2D.offset_polygon(big, 1.5)[0], INK)
	_poly(big, r.m)
	_poly(PackedVector2Array(_v([17, 1, 21, 1, 16, 10, 20, 11, 15, 22, 17, 12, 12, 12])), r.c)
	for t: Array in [[10, 30, 9.0], [21, 30, 9.0], [15.5, 31, 7.0]]:
		_flame(Vector2(t[0], t[1]), t[2], 7.0, f)


func _plasma_fogo() -> void:
	var f := _pal(&"plasma")
	var r := _pal(&"raio")
	var c := Vector2(15.5, 15.5)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0 + 0.39)
		_bolt([c + d * 10.0, c + d.rotated(0.16) * 12.5, c + d.rotated(-0.08) * 16.0], r, 1.5)
	_ring(c, Vector2.ONE * 11.6, 5.4, INK)
	_ring(c, Vector2.ONE * 10.6, 3.4, f.m)
	_ring(c, Vector2.ONE * 9.4, 1.2, f.c)
	_flame(Vector2(15.5, 20.5), 11.0, 7.5, f)


func _plasma() -> void:
	var p := _pal(&"plasma")
	var a := Vector2(3, 28)
	var b := Vector2(31, 0)
	for t: Array in [[13.0, INK], [10.5, p.d], [7.5, p.m], [4.6, p.l], [2.2, Color.WHITE]]:
		_line(a, b, t[0], t[1])
	_bolt(_v([1, 17, 8, 17, 8, 11, 15, 10, 15, 3, 21, 1]), _pal(&"raio"), 1.5)
	_bolt(_v([14, 30, 15, 24, 21, 24, 22, 17, 29, 16, 31, 10]), _pal(&"raio"), 1.5)
	_orb(Vector2(5, 26.5), 6.0, p)


# ---------------------------------------------------------------- fogo verdadeiro

## Chama de casca azul e miolo quente.
func _true_flame(at: Vector2, high: float, wide: float, lean := 0.0) -> void:
	_flame(at, high, wide, {m = Color("2f5fe8"), l = Color("5f9dff"), c = Color("5f9dff")}, lean)
	_flame_core(at, high * 0.66, wide * 0.68, lean)


func _flame_core(at: Vector2, high: float, wide: float, lean: float) -> void:
	for t: Array in [[1.0, Color("ff7a22")], [0.72, Color("ffb43a")], [0.42, Color("fff0b8")]]:
		var out := PackedVector2Array()
		for q: Vector2 in [Vector2(0.06, -1.0), Vector2(0.34, -0.5), Vector2(0.46, -0.2), Vector2(0.2, 0.0), Vector2(-0.2, 0.0), Vector2(-0.46, -0.24), Vector2(-0.26, -0.6)]:
			out.append(at + Vector2(q.x * wide + lean * -q.y * high, q.y * high) * float(t[0]) + Vector2(0, 0.4) * (1.0 - float(t[0])))
		_poly(out, t[1])


func _vapor_ataque() -> void:
	# jato que sai do canto; as pontas viraram cristal
	var g := _pal(&"gelo")
	for t: Array in [[17, 19, 30, 3], [21, 21, 31, 13], [12, 15, 19, 1]]:
		_shard(Vector2(t[0], t[1]), Vector2(t[2], t[3]), 6.5, g)
	for t: Array in [[7.5, INK, 24, 9], [5.6, Color("2f5fe8"), 23, 10], [4.0, Color("5f9dff"), 21, 12], [3.2, Color("ff7a22"), 18, 14.5], [1.8, Color("fff0b8"), 13, 19]]:
		_line(Vector2(2, 29), Vector2(t[2], t[3]), t[0], t[1])
	for t: Array in [[INK, 4.6], [Color("2f5fe8"), 2.6]]:
		_line(Vector2(6, 25), Vector2(12, 8), t[1], t[0])
		_line(Vector2(8, 26), Vector2(25, 21), t[1], t[0])
	_line(Vector2(5, 26), Vector2(11, 13), 1.4, Color("ff9a2a"))
	_line(Vector2(6, 27), Vector2(20, 22), 1.4, Color("ff9a2a"))
	_stars([[25, 26, 1], [6, 5], [28, 29]], g.c)


func _vapor_fogo() -> void:
	# anel de chamas que congela em volta
	var g := _pal(&"gelo")
	for i in 5:
		var a := PI + PI * (i + 0.5) / 5.0
		_shard(Vector2(15.5 + cos(a) * 8.0, 18 + sin(a) * 5.0), Vector2(15.5 + cos(a) * 14.5, 15 + sin(a) * 13.0), 5.5, g)
	_true_flame(Vector2(15.5, 22), 17.0, 11.0)
	for i in 5:
		var a := PI * (i + 0.5) / 5.0
		_true_flame(Vector2(15.5 + cos(a) * 12.0, 25 + sin(a) * 4.5), 8.5, 6.0, cos(a) * 0.3)


func _vapor_gelo() -> void:
	# estacas de gelo com fogo no pé
	var g := _pal(&"gelo")
	_shard(Vector2(24, 27), Vector2(28, 2), 9.5, g)
	_shard(Vector2(15.5, 28), Vector2(16, 7), 8.5, g)
	_shard(Vector2(7, 29), Vector2(5, 14), 7.0, g)
	for t: Array in [[28, 30, 11.0], [20, 30, 13.0], [11, 31, 10.0], [3, 31, 7.0]]:
		_true_flame(Vector2(t[0], t[1]), t[2], 6.5)


func _vapor() -> void:
	# a pira: um pilar de fogo com gelo cercando o pé
	var g := _pal(&"gelo")
	_true_flame(Vector2(6, 27), 15.0, 7.0)
	_true_flame(Vector2(26, 27), 13.0, 7.0)
	_true_flame(Vector2(15.5, 28), 26.0, 14.0)
	_shard(Vector2(4, 30), Vector2(1, 20), 5.0, g)
	_shard(Vector2(27, 30), Vector2(31, 19), 5.0, g)
	_shard(Vector2(10, 31), Vector2(8, 23), 5.0, g)
	_shard(Vector2(21, 31), Vector2(23, 24), 5.0, g)


# ---------------------------------------------------------------- tormenta

func _tormenta_ataque() -> void:
	var p := _pal(&"tormenta")
	var c := Vector2(15.5, 15.5)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0)
		_shard(c + d * 7.0, c + d.rotated(0.42) * 15.0, 5.0, _pal(&"gelo"))
	_disk(c, Vector2.ONE * 9.6, INK)
	_disk(c, Vector2.ONE * 8.4, p.d)
	_ring(c, Vector2.ONE * 8.4, 1.8, p.m)
	_disk(c, Vector2.ONE * 2.6, p.c)
	_bolt(_v([9, 19, 14, 17, 17, 14, 22, 12]), _pal(&"raio"), 1.5)


func _tormenta_gelo() -> void:
	var g := _pal(&"gelo")
	_ring(Vector2(15.5, 24), Vector2(13, 5.4), 1.4, _pal(&"tormenta").m)
	_shard(Vector2(10, 21), Vector2(9, 5), 5.0, g)
	_shard(Vector2(21, 21), Vector2(22, 5), 5.0, g)
	_bolt(_v([3, 16, 9, 12, 13, 19, 18, 11, 22, 18, 28, 14]), _pal(&"raio"), 2.6)
	_shard(Vector2(4, 27), Vector2(3, 7), 5.5, g)
	_shard(Vector2(27, 27), Vector2(28, 7), 5.5, g)
	_shard(Vector2(15.5, 30), Vector2(15.5, 21), 5.0, g)


func _tormenta_raio() -> void:
	var g := _pal(&"gelo")
	var r := _pal(&"raio")
	_shard(Vector2(9, 28), Vector2(4, 13), 6.0, g)
	_shard(Vector2(22, 28), Vector2(27, 13), 6.0, g)
	var big := PackedVector2Array(_v([15, 0, 23, 0, 18, 9, 23, 9, 14, 26, 15, 14, 9, 14]))
	_poly(Geometry2D.offset_polygon(big, 1.5)[0], INK)
	_poly(big, r.m)
	_poly(PackedVector2Array(_v([17, 1, 21, 1, 16, 10, 20, 11, 15, 22, 17, 12, 12, 12])), r.c)
	for t: Array in [[5, 30, 1, 22], [26, 30, 30, 22], [11, 31, 8, 21], [20, 31, 23, 21], [15.5, 31, 15.5, 23]]:
		_shard(Vector2(t[0], t[1]), Vector2(t[2], t[3]), 5.0, g)


func _tormenta() -> void:
	var p := _pal(&"tormenta")
	for i in range(7, -1, -1):  # anéis do ciclone, do pé para a boca
		var y := 5.0 + i * 3.4
		var r := 13.0 - i * 1.55
		var at := Vector2(15.5 + 1.8 * sin(i * 1.1), y)
		_disk(at, Vector2(r + 1.2, 3.6), INK)
		_disk(at, Vector2(r, 2.6), p.s if i % 2 else p.m)
		_disk(at + Vector2(-r * 0.25, 0.6), Vector2(r * 0.5, 1.2), p.l)
	_disk(Vector2(15.5, 4.6), Vector2(9.5, 1.5), p.d)
	_bolt(_v([28, 9, 23, 14, 26, 17, 19, 23]), _pal(&"raio"), 1.6)
	for t: Array in [[3, 17, 1, 11], [7, 27, 3, 23], [27, 28, 30, 23]]:
		_shard(Vector2(t[0], t[1]), Vector2(t[2], t[3]), 4.0, _pal(&"gelo"))


# ---------------------------------------------------------------- molduras

## Pedra e latão, com um enfeite no alto e runas acesas do elemento.
func _frame(theme: StringName) -> void:
	var p := _pal(theme if theme != &"" else &"mana")
	var stone := STONE.lerp(p.d, 0.38) if theme != &"" else STONE.darkened(0.25)
	match theme:
		&"fogo":
			for t: Array in [[10, 9.0], [38, 9.0], [17, 11.0], [31, 11.0], [24, 14.0]]:
				_flame(Vector2(t[0], 15), t[1], 7.5, p)
		&"gelo":
			for t: Array in [[8, 3, 5], [40, 45, 5], [14, 12, 5], [34, 36, 5], [24, 24, 1]]:
				_shard(Vector2(t[0], 15), Vector2(t[1], t[2]), 6.0, p)
		&"raio":
			for s: float in [-1.0, 1.0]:
				_bolt([Vector2(24 + 4 * s, 14), Vector2(24 + 9 * s, 8), Vector2(24 + 13 * s, 10), Vector2(24 + 21 * s, 2)], p, 2.0)
			_shard(Vector2(24, 15), Vector2(24, 1), 7.0, p)
		&"plasma":
			for t: Array in [[11, 10.0], [37, 10.0], [24, 14.0]]:
				_flame(Vector2(t[0], 15), t[1], 8.0, p)
			for s: float in [-1.0, 1.0]:
				_bolt([Vector2(24 + 5 * s, 14), Vector2(24 + 8 * s, 8), Vector2(24 + 10 * s, 9), Vector2(24 + 13 * s, 2)], _pal(&"raio"), 1.5)
		&"vapor":
			for t: Array in [[8, 3, 5], [40, 45, 5]]:
				_shard(Vector2(t[0], 15), Vector2(t[1], t[2]), 6.0, _pal(&"gelo"))
			for t: Array in [[16, 10.0], [32, 10.0], [24, 14.5]]:
				_true_flame(Vector2(t[0], 15), t[1], 8.5)
		&"tormenta":
			for t: Array in [[8, 3, 5], [40, 45, 5], [24, 24, 1]]:
				_shard(Vector2(t[0], 15), Vector2(t[1], t[2]), 6.0, _pal(&"gelo"))
			for s: float in [-1.0, 1.0]:
				_bolt([Vector2(24 + 5 * s, 14), Vector2(24 + 8 * s, 8), Vector2(24 + 10 * s, 10), Vector2(24 + 13 * s, 3)], _pal(&"raio"), 1.5)
		&"mana":
			for s: float in [-1.0, 1.0]:
				_shard(Vector2(24 + 14 * s, 15), Vector2(24 + 19 * s, 5), 5.0, p)
			_shard(Vector2(24, 15), Vector2(24, 2), 8.0, p)

	# o aro: 4 pixels de pedra em volta do ícone, luz em cima e à esquerda
	for y in range(12, 52):
		for x in range(4, 44):
			var edge := mini(mini(x - 4, 43 - x), mini(y - 12, 51 - y))
			if edge >= 4:
				if theme == &"":
					_dot(x, y, INK.lerp(STONE, 0.12))
				continue
			var lit := x - 4 == edge or y - 12 == edge
			var c := INK
			if edge == 1:
				c = stone.lightened(0.28) if lit else stone.darkened(0.3)
			elif edge == 2:
				c = stone if lit else stone.darkened(0.42)
			if edge in [1, 2] and (x * 7 + y * 13) % 17 == 0:  # lascas
				c = stone.darkened(0.5)
			_dot(x, y, c)
	if theme != &"":
		for i in 3:  # runas acesas nos lados
			for x: int in [6, 41]:
				_dot(x, 24 + i * 8, p.l)
				_dot(x, 25 + i * 8, p.m)
	var metal := BRASS if theme != &"" else STONE
	for at: Vector2 in [Vector2(6, 14), Vector2(41, 14), Vector2(6, 49), Vector2(41, 49)]:  # cantoneiras
		for t: Array in [[5.2, INK], [4.0, metal.darkened(0.45)], [2.9, metal]]:
			for y in range(-6, 7):
				for x in range(-6, 7):
					if absi(x) + absi(y) <= float(t[0]):
						_dot(int(at.x) + x, int(at.y) + y, t[1])
		_dot(int(at.x) - 1, int(at.y) - 1, metal.lightened(0.5))
		if theme != &"":
			_dot(int(at.x), int(at.y), p.c)
