extends "res://entities/vendors/sculpt.gd"
## A sala de tralhas do mercador: montes de coisas encostados em todas as
## paredes e o meio livre, onde o mago anda. fill() monta tudo dentro de `room`
## (x -4,5 a 4,5 e z -5,5 a 5,5; a passagem chega pela esquerda) e devolve o que
## é sólido: [posição, raio].

const CLOTH := [Color("6b2430"), Color("2f3f6e"), Color("4a2a5e"), Color("2c5a48"), Color("7a5a2a")]
const GLOWS := [Color("59c0ff"), Color("ff6a4a"), Color("8affa0"), Color("c890ff"), Color("ffd04a")]
const SMALL := ["frasco", "livro", "cranio", "vaso", "moedas", "elmo", "lanterna", "livro", "frasco", "cristal", "pano", "moedas"]
## Até onde uma peça pode ir sem entrar na parede.
const INSIDE := Vector2(4.2, 5.1)
## Os montes: [centro, metade do tamanho (x, altura, z), miudezas, peças grandes].
## Peça grande: [o quê, x e z a partir do centro, giro, inclinação, tombo, tamanho].
const MOUNDS := [
	# canto do fundo à esquerda
	[Vector3(-3.7, 0, -4.3), Vector3(1.35, 1.35, 1.35), 30, [
		["relogio", -0.2, -0.5, 14.0, -4.0, 9.0, 1.15], ["bau", 0.35, 0.5, 20.0, 12.0, 0.0, 1.05], ["tapete", 0.0, 0.1, 0.0, 8.0, 12.0, 1.1],
		["escudo", 0.8, 0.1, 18.0, -24.0, 0.0, 1.0], ["espada", 0.5, -0.2, 20.0, -10.0, -18.0, 1.2]]],
	# canto do fundo à direita
	[Vector3(3.6, 0, -4.2), Vector3(1.4, 1.5, 1.5), 32, [
		["roda", 0.1, -0.5, -20.0, -12.0, 0.0, 1.25], ["globo", -0.5, 0.45, 0.0, 0.0, -12.0, 1.1], ["cadeira", 0.5, 0.3, -50.0, 26.0, 24.0, 1.0],
		["quadro", -0.7, -0.4, 10.0, -14.0, 6.0, 1.0], ["bau", 0.3, 0.9, -28.0, 14.0, 0.0, 1.0]]],
	# parede da direita, de ponta a ponta
	[Vector3(4.0, 0, -0.6), Vector3(0.95, 1.05, 2.1), 34, [
		["barril", 0.1, -1.1, 0.0, 0.0, 6.0, 1.15], ["quadro", -0.1, -0.2, -58.0, -12.0, 0.0, 1.0], ["caixa", -0.15, 0.7, 24.0, 6.0, -8.0, 1.05],
		["espada", -0.3, 0.2, 40.0, 12.0, 16.0, 1.1], ["escudo", -0.3, 1.3, -40.0, -22.0, 0.0, 0.95]]],
	# canto da frente à direita
	[Vector3(3.7, 0, 3.5), Vector3(1.3, 0.95, 1.4), 28, [
		["bau", -0.2, -0.2, -30.0, 10.0, 0.0, 1.15], ["barril", 0.45, -0.8, 0.0, 70.0, 20.0, 1.0], ["globo", 0.4, 0.5, 0.0, 0.0, 14.0, 0.9]]],
	# parede da frente: baixo, para não tapar o mago
	[Vector3(0.0, 0, 4.4), Vector3(2.7, 0.6, 0.75), 34, [
		["caixa", -1.5, -0.1, 14.0, 0.0, 0.0, 0.8], ["tapete", 0.4, -0.1, 84.0, 88.0, 0.0, 0.95], ["caixa", 1.6, 0.0, -20.0, 8.0, 0.0, 0.75]]],
	# dos dois lados da entrada
	[Vector3(-3.7, 0, 3.8), Vector3(1.25, 0.85, 1.0), 24, [
		["barril", -0.4, 0.0, 0.0, 0.0, -6.0, 1.0], ["cadeira", 0.4, -0.1, 40.0, 30.0, 34.0, 0.9], ["livros", 0.6, 0.5, 0.0, 0.0, 0.0, 1.0]]],
	[Vector3(-4.3, 0, -2.2), Vector3(0.9, 0.95, 0.8), 18, [
		["gaiola", 0.3, 0.1, 0.0, 0.0, 4.0, 1.05], ["caixa", -0.4, -0.1, 18.0, 0.0, 6.0, 0.95]]],
	# a passagem, encostado nas duas paredes
	[Vector3(-7.0, 0, -1.9), Vector3(1.6, 0.8, 0.65), 18, [
		["caixa", -0.8, 0.0, -10.0, 0.0, 0.0, 1.1], ["barril", 0.2, 0.0, 0.0, 0.0, 0.0, 1.05], ["quadro", 1.0, 0.0, 6.0, -12.0, 0.0, 1.05]]],
	[Vector3(-6.4, 0, 3.7), Vector3(1.5, 0.5, 0.6), 18, [
		["tapete", -0.5, 0.0, 84.0, 88.0, 0.0, 0.95], ["escudo", 0.9, 0.0, 30.0, -60.0, 0.0, 0.95]]],
]

var _rng := RandomNumberGenerator.new()


func fill(room: Node3D) -> Array:
	_rng.seed = 23
	var solid := []
	for m: Array in MOUNDS:
		solid.append_array(_mound(room, m[0], m[1], m[2], m[3]))

	# estantes tortas na parede do fundo, uma de cada lado do mercador
	for x: float in [-1.35, 1.45]:
		_shelf(room, Vector3(x, 0, -5.0))
		for k: float in [-0.9, 0.0, 0.9]:
			solid.append([Vector3(x + k, 0, -5.05), 0.5])
	# em cima delas
	for t: Array in [["bau", -2.0, 9.0, 0.8], ["vaso", -1.2, 0.0, 1.0], ["livros", -0.6, 0.0, 0.9], ["gaiola", 0.6, 0.0, 0.75], ["caixa", 1.5, -12.0, 0.75], ["elmo", 2.3, 16.0, 1.1]]:
		_drop(room, t[0], Vector3(t[1], 1.9, -5.0), Vector3(0, t[2], 0), t[3])
	# aos lados do mercador
	for t: Array in [["barril", -2.0, -3.6, 0.0, 1.05, 0.36], ["caixa", 2.0, -3.7, 16.0, 0.95, 0.45], ["vaso", -1.45, -4.1, 0.0, 1.1, 0.0], ["livros", 1.4, -4.2, 0.0, 1.2, 0.0]]:
		_drop(room, t[0], Vector3(t[1], 0, t[2]), Vector3(0, t[3], 0), t[4])
		if t[5] > 0.0:
			solid.append([Vector3(t[1], 0, t[2]), t[5]])
	# o que escorregou dos montes: só na beira, o meio fica limpo
	for t: Array in [
		["moedas", -2.6, -2.5], ["livro", -2.9, -1.3], ["frasco", 2.7, -2.2], ["moedas", 2.75, 0.2], ["cranio", 2.6, 1.7], ["livro", 2.2, 2.7],
		["moedas", 0.9, 3.3], ["frasco", -0.7, 3.4], ["cranio", -2.2, 3.2], ["frasco", -5.2, 2.9], ["livro", -5.3, -1.0], ["moedas", -7.7, 2.9],
	]:
		_drop(room, t[0], Vector3(t[1], 0.03, t[2]), Vector3(0, _rng.randf_range(-180, 180), 0), 1.0)

	for t: Array in [[-2.0, 0.72, -3.6, 0.2], [2.0, 0.58, -3.7, 0.22], [-1.3, 0.5, 4.2, 0.14], [-7.8, 0.68, -1.9, 0.2], [4.1, 1.7, -1.7, 0.16]]:
		_candle(room, Vector3(t[0], t[1], t[2]), t[3])
	glow_light(room, Vector3(0.0, 3.2, 1.2), Color("ffd684"), 2.6, 7.5)
	glow_light(room, Vector3(-3.0, 2.4, -3.0), Color("ffc05a"), 1.8, 4.6)
	glow_light(room, Vector3(3.0, 2.4, -2.6), Color("ffc05a"), 1.8, 4.6)
	glow_light(room, Vector3(2.8, 2.0, 3.0), Color("ffc870"), 1.5, 4.2)
	glow_light(room, Vector3(-6.4, 2.3, 0.8), Color("ffc890"), 1.9, 5.5)
	sparkles(room, Vector3(0, 1.3, 0.5), Vector3(3.6, 0.9, 3.6), [Color("ffd890"), Color("e0a850")], 26, 0.05, 5.0, 0.08)
	return solid


## Um monte: miolo escuro coberto de coisas, das grandes para as pequenas.
func _mound(room: Node3D, at: Vector3, half: Vector3, count: int, big: Array) -> Array:
	_ball(room, at, 1.0, INK.lightened(0.06), Vector3(half.x * 0.86, half.y * 0.82, half.z * 0.86))
	for t: Array in big:
		_drop(room, t[0], _on_mound(at, half, Vector2(t[1], t[2])), Vector3(t[4], t[3], t[5]), t[6])
	for i in count:
		var a := i * 2.4
		var k := sqrt((i + 0.5) / count)
		var lean := Vector3(sin(a) * 26.0 * k, _rng.randf_range(-180, 180), -cos(a) * 26.0 * k)
		_drop(room, SMALL[_rng.randi() % SMALL.size()], _on_mound(at, half, Vector2(cos(a) * half.x, sin(a) * half.z) * k * 0.98), lean, _rng.randf_range(0.85, 1.2))
	# uma fila de círculos cobre o comprimento dele
	var out := []
	var thin := minf(half.x, half.z) * 0.88
	var spare := Vector3(half.x - thin, 0, half.z - thin) * 0.92
	var steps := ceili(spare.length() / thin) + 1
	for i in steps:
		out.append([at + spare * (0.0 if steps == 1 else lerpf(-1.0, 1.0, float(i) / (steps - 1))), thin])
	return out


## Ponto na superfície do monte, sem entrar na parede.
func _on_mound(at: Vector3, half: Vector3, p: Vector2) -> Vector3:
	var r := Vector2(p.x / half.x, p.y / half.z).length()
	var x := at.x + p.x
	if at.x > -4.5:
		x = clampf(x, -INSIDE.x - 0.6, INSIDE.x)
	return Vector3(x, half.y * 0.8 * sqrt(maxf(0.0, 1.0 - r * r)), clampf(at.z + p.y, -INSIDE.y, INSIDE.y))


## Monta uma peça e a passa para a sala já no lugar: sem junta sobrando, tudo da
## mesma cor vira uma malha só.
func _drop(room: Node3D, what: String, at: Vector3, turn: Vector3, size: float) -> void:
	var spot := Node3D.new()
	call("_" + what, spot)
	var place := Transform3D(Basis.from_euler(turn * PI / 180.0).scaled(Vector3.ONE * size), at)
	for child: Node3D in spot.get_children():
		spot.remove_child(child)
		child.transform = place * child.transform
		room.add_child(child)
	spot.free()


func _pick(list: Array) -> Color:
	return list[_rng.randi() % list.size()]


# ---------------------------------------------------------------- coisas grandes

func _caixa(r: Node3D) -> void:
	_crate(r, Vector3(0.78, 0.6, 0.7), Vector3(0, 0.3, 0), WOOD)
	for y: float in [0.06, 0.54]:
		_crate(r, Vector3(0.84, 0.1, 0.76), Vector3(0, y, 0), WOOD_DARK)
	_crate(r, Vector3(0.1, 0.62, 0.05), Vector3(0, 0.3, 0.36), WOOD_DARK, Vector3(0, 0, 48))


func _barril(r: Node3D) -> void:
	_tube(r, [Vector3.ZERO, Vector3(0, 0.34, 0), Vector3(0, 0.68, 0)], [0.25, 0.32, 0.25], WOOD, 9)
	for y: float in [0.12, 0.52]:
		_tube(r, [Vector3(0, y, 0), Vector3(0, y + 0.07, 0)], [0.31, 0.315], IRON_LIGHT, 9)


func _bau(r: Node3D) -> void:
	_crate(r, Vector3(0.95, 0.42, 0.6), Vector3(0, 0.21, 0), WOOD)
	_crate(r, Vector3(0.85, 0.06, 0.5), Vector3(0, 0.42, 0), BRASS_DARK)
	_crate(r, Vector3(0.95, 0.3, 0.12), Vector3(0, 0.58, -0.34), WOOD_DARK, Vector3(-16, 0, 0))
	for x: float in [-0.4, 0.0, 0.4]:
		_crate(r, Vector3(0.09, 0.46, 0.64), Vector3(x, 0.22, 0), BRASS)
	for i in 12:
		var a := i * 2.4
		_crate(r, Vector3(0.1, 0.04, 0.1), Vector3(cos(a) * 0.1 * sqrt(i), 0.47 + 0.02 * (i % 3), sin(a) * 0.055 * sqrt(i)), Color("e0a83a"), Vector3(0, i * 40, 12), 0.25)
	_ball(r, Vector3(0.2, 0.52, 0.06), 0.07, _pick(GLOWS), Vector3.ONE, 0.9)


## Relógio de pé, parado.
func _relogio(r: Node3D) -> void:
	_crate(r, Vector3(0.5, 1.7, 0.32), Vector3(0, 0.85, 0), WOOD_DARK)
	_crate(r, Vector3(0.6, 0.12, 0.42), Vector3(0, 1.72, 0), WOOD)
	_spike(r, Vector3(0, 1.76, 0), Vector3(0, 2.05, 0), 0.16, WOOD)
	_crate(r, Vector3(0.3, 0.72, 0.03), Vector3(0, 0.68, 0.17), INK)
	_tube(r, [Vector3(0, 0.98, 0.19), Vector3(0.05, 0.5, 0.19)], [0.015, 0.015], BRASS, 4)
	_ball(r, Vector3(0.05, 0.46, 0.19), 0.07, BRASS)
	_ball(r, Vector3(0, 1.38, 0.15), 0.19, BONE, Vector3(1, 1, 0.25))
	_crate(r, Vector3(0.03, 0.15, 0.02), Vector3(0, 1.44, 0.21), INK)
	_crate(r, Vector3(0.12, 0.03, 0.02), Vector3(0.05, 1.38, 0.21), INK)


func _roda(r: Node3D) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		_tube(r, [Vector3(cos(a) * 0.6, 0.62 + sin(a) * 0.6, 0), Vector3(cos(b) * 0.6, 0.62 + sin(b) * 0.6, 0)], [0.06, 0.06], WOOD, 5)
		if i % 2 == 0:
			_tube(r, [Vector3(0, 0.62, 0), Vector3(cos(a) * 0.57, 0.62 + sin(a) * 0.57, 0)], [0.04, 0.035], WOOD_DARK, 4)
	_ball(r, Vector3(0, 0.62, 0), 0.13, IRON_LIGHT, Vector3(1, 1, 0.8))


func _cadeira(r: Node3D) -> void:
	_crate(r, Vector3(0.5, 0.07, 0.48), Vector3(0, 0.46, 0), CLOTH[0])
	for x: float in [-0.21, 0.21]:
		_crate(r, Vector3(0.07, 0.46, 0.07), Vector3(x, 0.23, 0.2), WOOD)
		_crate(r, Vector3(0.07, 1.1, 0.07), Vector3(x, 0.55, -0.2), WOOD)
	for y: float in [0.7, 0.98]:
		_crate(r, Vector3(0.42, 0.12, 0.05), Vector3(0, y, -0.2), WOOD_DARK)


## Tapete enrolado, de pé.
func _tapete(r: Node3D) -> void:
	var col := _pick(CLOTH)
	_tube(r, [Vector3.ZERO, Vector3(0, 1.5, 0)], [0.17, 0.17], col, 9)
	for y: float in [0.08, 0.3, 1.14, 1.36]:
		_tube(r, [Vector3(0, y, 0), Vector3(0, y + 0.07, 0)], [0.18, 0.18], BRASS, 9)
	_tube(r, [Vector3(0, 1.5, 0), Vector3(0, 1.51, 0)], [0.1, 0.09], INK, 7)


## Retrato de alguém sem rosto, em moldura dourada.
func _quadro(r: Node3D) -> void:
	_crate(r, Vector3(0.86, 1.06, 0.08), Vector3(0, 0.55, 0), BRASS_DARK)
	_crate(r, Vector3(0.68, 0.88, 0.09), Vector3(0, 0.55, 0.01), Color("2a2436"))
	for s: float in [-1.0, 1.0]:
		_crate(r, Vector3(0.05, 1.06, 0.1), Vector3(0.4 * s, 0.55, 0.01), BRASS)
	_ball(r, Vector3(0, 0.4, 0.05), 0.24, Color("4a2a3a"), Vector3(1, 0.9, 0.2))
	_ball(r, Vector3(0, 0.68, 0.06), 0.13, BONE.darkened(0.2), Vector3(0.9, 1.15, 0.25))


func _gaiola(r: Node3D) -> void:
	_tube(r, [Vector3.ZERO, Vector3(0, 0.06, 0)], [0.34, 0.34], BRASS_DARK, 9)
	for i in 8:
		var out := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		_tube(r, [out * 0.31, out * 0.32 + Vector3(0, 0.6, 0), Vector3(0, 0.92, 0)], [0.022, 0.022, 0.022], BRASS, 4)
	_ball(r, Vector3(0, 0.36, 0), 0.12, GLOWS[0], Vector3.ONE, 1.1)


func _escudo(r: Node3D) -> void:
	_ball(r, Vector3(0, 0.42, 0), 0.42, IRON_LIGHT, Vector3(1, 1, 0.18))
	_ball(r, Vector3(0, 0.42, 0.03), 0.34, _pick(CLOTH), Vector3(1, 1, 0.18))
	_ball(r, Vector3(0, 0.42, 0.08), 0.11, BRASS, Vector3(1, 1, 0.7))


func _globo(r: Node3D) -> void:
	_tube(r, [Vector3.ZERO, Vector3(0, 0.08, 0), Vector3(0, 0.26, 0)], [0.22, 0.07, 0.05], BRASS_DARK, 8)
	_ball(r, Vector3(0, 0.56, 0), 0.3, Color("2f5a7a"))
	for t: Array in [[-0.12, 0.66, 0.22], [0.14, 0.52, 0.24], [0.0, 0.42, 0.24]]:
		_ball(r, Vector3(t[0], t[1], t[2]), 0.1, Color("7a8a4a"), Vector3(1.2, 0.8, 0.5))
	_tube(r, [Vector3(0, 0.22, 0), Vector3(-0.35, 0.56, 0), Vector3(0, 0.9, 0)], [0.03, 0.03, 0.03], BRASS, 5)


## Estante com o que coube nela.
func _shelf(r: Node3D, at: Vector3) -> void:
	for x: float in [-1.3, 0.0, 1.3]:
		_crate(r, Vector3(0.1, 1.9, 0.5), at + Vector3(x, 0.95, 0), WOOD_DARK)
	_crate(r, Vector3(2.7, 1.8, 0.06), at + Vector3(0, 0.92, -0.24), INK)
	for i in 3:
		var y := 0.22 + i * 0.66
		_crate(r, Vector3(2.74, 0.08, 0.56), at + Vector3(0, y, 0), WOOD, Vector3(0, 0, [0.0, 1.6, -1.2][i]))
		for k in 7:
			var what: String = ["livro", "frasco", "vaso", "cranio", "livros", "frasco", "lanterna"][(k * 3 + i * 2) % 7]
			_drop(r, what, at + Vector3(-1.11 + k * 0.37, y + 0.05, 0.06), Vector3(0, _rng.randf_range(-40, 40), 0), 0.72)


# ---------------------------------------------------------------- coisas pequenas

func _livro(r: Node3D) -> void:
	_crate(r, Vector3(0.36, 0.11, 0.27), Vector3(0, 0.055, 0), _pick(CLOTH))
	_crate(r, Vector3(0.33, 0.07, 0.285), Vector3(0.01, 0.055, 0), Color("cdbf98"))


func _livros(r: Node3D) -> void:
	for i in 5:
		var turn := Vector3(0, _rng.randf_range(-35, 35), 0)
		_crate(r, Vector3(0.42, 0.11, 0.3), Vector3(0, 0.055 + i * 0.115, 0), CLOTH[(i * 2) % 5], turn)
		_crate(r, Vector3(0.39, 0.07, 0.315), Vector3(0, 0.055 + i * 0.115, 0), Color("cdbf98"), turn)


func _frasco(r: Node3D) -> void:
	var col := _pick(GLOWS)
	_ball(r, Vector3(0, 0.13, 0), 0.13, col, Vector3.ONE, 0.6)
	_tube(r, [Vector3(0, 0.22, 0), Vector3(0, 0.34, 0)], [0.05, 0.045], col.lightened(0.4), 6)
	_tube(r, [Vector3(0, 0.33, 0), Vector3(0, 0.4, 0)], [0.05, 0.045], WOOD, 6)


func _vaso(r: Node3D) -> void:
	var col: Color = [Color("8a5236"), Color("3f5a7a"), Color("6a5a7e")][_rng.randi() % 3]
	_tube(r, [Vector3.ZERO, Vector3(0, 0.2, 0), Vector3(0, 0.4, 0), Vector3(0, 0.5, 0)], [0.12, 0.22, 0.11, 0.16], col, 9)
	_tube(r, [Vector3(0, 0.18, 0), Vector3(0, 0.23, 0)], [0.225, 0.225], BRASS, 9)


func _cranio(r: Node3D) -> void:
	_ball(r, Vector3(0, 0.14, 0), 0.15, BONE, Vector3(1, 1, 1.1))
	_crate(r, Vector3(0.16, 0.08, 0.1), Vector3(0, 0.03, 0.1), BONE.darkened(0.15))
	for e: float in [-0.055, 0.055]:
		_ball(r, Vector3(e, 0.14, 0.14), 0.042, INK)


func _elmo(r: Node3D) -> void:
	_ball(r, Vector3(0, 0.2, 0), 0.2, IRON_LIGHT, Vector3(1, 1.1, 1.05))
	_crate(r, Vector3(0.28, 0.05, 0.06), Vector3(0, 0.2, 0.19), INK)
	_crate(r, Vector3(0.05, 0.24, 0.05), Vector3(0, 0.14, 0.2), IRON)
	for s: float in [-1.0, 1.0]:
		_spike(r, Vector3(0.17 * s, 0.3, 0), Vector3(0.34 * s, 0.5, 0.02), 0.06, BONE)


## De pé, com a ponta para baixo.
func _espada(r: Node3D) -> void:
	_crate(r, Vector3(0.09, 0.95, 0.03), Vector3(0, 0.5, 0), Color("9aa2b4"))
	_crate(r, Vector3(0.025, 0.9, 0.04), Vector3(0, 0.5, 0), Color("d5dbe8"))
	_crate(r, Vector3(0.36, 0.07, 0.08), Vector3(0, 1.0, 0), BRASS)
	_tube(r, [Vector3(0, 1.02, 0), Vector3(0, 1.26, 0)], [0.035, 0.035], WOOD_DARK, 5)
	_ball(r, Vector3(0, 1.29, 0), 0.06, BRASS)


func _moedas(r: Node3D) -> void:
	for i in 11:
		var a := i * 2.4
		_crate(r, Vector3(0.1, 0.035, 0.1), Vector3(cos(a) * 0.075 * sqrt(i), 0.02 + 0.03 * (i % 3), sin(a) * 0.075 * sqrt(i)), Color("e0a83a"), Vector3(0, i * 40, 0), 0.25)


func _lanterna(r: Node3D) -> void:
	_crate(r, Vector3(0.24, 0.05, 0.24), Vector3(0, 0.03, 0), IRON)
	_crate(r, Vector3(0.15, 0.24, 0.15), Vector3(0, 0.17, 0), Color("ffb84a"), Vector3.ZERO, 1.1)
	for x: float in [-0.09, 0.09]:
		for z: float in [-0.09, 0.09]:
			_crate(r, Vector3(0.03, 0.26, 0.03), Vector3(x, 0.17, z), IRON)
	_spike(r, Vector3(0, 0.3, 0), Vector3(0, 0.44, 0), 0.15, IRON)


func _cristal(r: Node3D) -> void:
	for t: Array in [[0.0, 0.0, 0.42], [0.1, 0.05, 0.28], [-0.09, 0.03, 0.24]]:
		_spike(r, Vector3(t[0], 0, t[1]), Vector3(float(t[0]) * 1.8, t[2], t[1]), 0.08, Color("9a5cff"))


func _pano(r: Node3D) -> void:
	var col := _pick(CLOTH)
	_ball(r, Vector3(0, 0.04, 0), 0.3, col, Vector3(1.2, 0.35, 0.8))
	_ball(r, Vector3(0.2, 0.05, 0.12), 0.2, col.darkened(0.25), Vector3(1.1, 0.4, 0.8))
