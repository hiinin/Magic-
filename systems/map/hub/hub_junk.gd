extends "res://entities/vendors/sculpt.gd"
## A sala de tralhas do mercador: um monte de coisas no meio e mais coisas
## encostadas nas paredes. fill() monta tudo dentro de `room` e devolve o que é
## sólido: [posição, raio].

const CLOTH := [Color("6b2430"), Color("2f3f6e"), Color("4a2a5e"), Color("2c5a48"), Color("7a5a2a")]
const GLOWS := [Color("59c0ff"), Color("ff6a4a"), Color("8affa0"), Color("c890ff"), Color("ffd04a")]
## O monte: metade da largura, metade da profundidade e altura.
const HEAP := Vector3(2.4, 1.25, 1.75)

var _rng := RandomNumberGenerator.new()


func fill(room: Node3D) -> Array:
	_rng.seed = 23
	var solid := []
	_heap(room)
	for x: float in [-1.0, 0.0, 1.0]:
		solid.append([Vector3(x, 0, 0), 1.35])

	# estante torta na parede do fundo
	_shelf(room, Vector3(0.6, 0, -4.85))
	for x: float in [-0.4, 0.6, 1.6]:
		solid.append([Vector3(x, 0, -4.9), 0.5])
	# pilhas encostadas: [o quê, x, z, giro, inclinação, tamanho, raio sólido]
	for t: Array in [
		["caixa", -2.4, -4.5, 8.0, 0.0, 1.25, 0.55], ["caixa", -1.55, -4.7, -14.0, 0.0, 0.95, 0.45], ["bau", 3.0, -4.3, -24.0, 0.0, 1.1, 0.55],
		["barril", 3.35, -2.9, 0.0, 0.0, 1.2, 0.4], ["barril", 3.45, -2.1, 0.0, 0.0, 1.0, 0.36], ["roda", 3.55, -0.9, -70.0, -14.0, 1.1, 0.4],
		["vaso", 3.35, 0.7, 0.0, 0.0, 1.25, 0.34], ["vaso", 2.75, 1.6, 0.0, 0.0, 0.95, 0.3], ["caixa", 3.4, 2.2, 20.0, 0.0, 1.0, 0.5],
		["gaiola", -2.7, -2.9, 0.0, 0.0, 1.1, 0.42], ["livros", -2.1, 2.6, 0.0, 0.0, 1.3, 0.34], ["elmo", 1.4, 2.9, 24.0, 0.0, 1.1, 0.0],
		# a passagem até a sala, só pelos cantos
		["caixa", -4.2, -2.6, -10.0, 0.0, 1.15, 0.52], ["barril", -5.1, -2.8, 0.0, 0.0, 1.1, 0.38], ["quadro", -6.3, -3.05, 0.0, -12.0, 1.2, 0.4],
		["tapete", -5.2, 1.55, 84.0, 90.0, 1.0, 0.0], ["livros", -5.8, 1.35, 0.0, 0.0, 1.1, 0.3], ["escudo", -3.2, 1.9, 30.0, -70.0, 1.0, 0.0],
	]:
		_drop(room, t[0], Vector3(t[1], 0, t[2]), Vector3(t[4], t[3], 0), t[5])
		if t[6] > 0.0:
			solid.append([Vector3(t[1], 0, t[2]), t[6]])
	# miudezas soltas no chão
	for t: Array in [
		["cranio", -6.5, 1.6], ["frasco", -4.0, 0.6], ["moedas", -2.9, 1.2], ["espada", -5.8, -1.9], ["frasco", -3.4, -1.7], ["elmo", -2.6, -0.6],
		["moedas", 1.8, 2.2], ["frasco", 0.2, 2.5], ["cranio", 2.6, -1.6], ["espada", 0.2, -2.7], ["moedas", -1.2, -2.6], ["frasco", 1.9, -3.6],
		["livro", -0.9, 2.3], ["livro", 2.5, -3.5], ["cristal", -1.9, -3.5], ["cristal", 2.9, 0.0],
	]:
		var flat := 90.0 if t[0] == "espada" else 0.0
		_drop(room, t[0], Vector3(t[1], 0.03, t[2]), Vector3(flat, _rng.randf_range(-180, 180), 0), 1.0)

	for t: Array in [[-1.9, 0.74, -4.6, 0.2], [3.4, 0.78, -2.9, 0.18], [-4.2, 0.72, -2.6, 0.22], [3.4, 0.66, 2.2, 0.16]]:
		_candle(room, Vector3(t[0], t[1], t[2]), t[3])
	glow_light(room, Vector3(0.0, 2.9, 1.9), Color("ffc890"), 2.6, 6.5)
	glow_light(room, Vector3(0.8, 2.2, -3.3), Color("ffb070"), 1.9, 4.8)
	glow_light(room, Vector3(-5.0, 2.2, 0.0), Color("c8a0ff"), 1.9, 5.5)
	sparkles(room, Vector3(0, 1.4, 0), Vector3(2.4, 0.8, 1.8), [Color("ffd890"), Color("c890ff")], 18, 0.05, 4.0, 0.1)
	return solid


## O monte: um miolo escuro coberto de coisas, das grandes para as pequenas.
func _heap(room: Node3D) -> void:
	_ball(room, Vector3(0, 0.0, 0), 1.0, INK.lightened(0.06), Vector3(HEAP.x * 0.86, HEAP.y * 0.82, HEAP.z * 0.86))
	for t: Array in [
		["relogio", -0.75, -0.55, 12.0, -6.0, -13.0, 1.15], ["roda", 1.25, -0.6, -24.0, -16.0, 0.0, 1.15], ["bau", 0.35, 0.85, -12.0, 14.0, 0.0, 1.15],
		["tapete", 0.2, -0.3, 40.0, 58.0, 0.0, 1.15], ["cadeira", -1.45, 0.45, 60.0, 34.0, 38.0, 1.0], ["quadro", 0.55, -0.15, 8.0, -18.0, 7.0, 1.0],
		["globo", -0.3, 0.35, 0.0, 0.0, -16.0, 1.1], ["escudo", 1.3, 0.55, 22.0, -28.0, 0.0, 1.15], ["barril", -1.75, -0.35, 0.0, 74.0, 20.0, 1.0],
		["caixa", 1.85, 0.0, 30.0, 12.0, -14.0, 0.85], ["espada", -0.25, -0.1, 30.0, 14.0, 12.0, 1.25], ["espada", 0.95, 0.1, -20.0, -10.0, -24.0, 1.1],
	]:
		var at := _on_heap(Vector2(t[1], t[2]))
		_drop(room, t[0], at, Vector3(t[4], t[3], t[5]), t[6])
	var small := ["frasco", "livro", "cranio", "vaso", "moedas", "elmo", "lanterna", "livro", "frasco", "cristal", "pano", "moedas"]
	for i in 60:
		var a := i * 2.4
		var k := sqrt((i + 0.5) / 60.0)
		var at := _on_heap(Vector2(cos(a) * HEAP.x, sin(a) * HEAP.z) * k * 0.98)
		var lean := Vector3(sin(a) * 26.0 * k, _rng.randf_range(-180, 180), -cos(a) * 26.0 * k)
		_drop(room, small[i % small.size()], at, lean, _rng.randf_range(0.85, 1.2))


func _on_heap(p: Vector2) -> Vector3:
	var r := Vector2(p.x / HEAP.x, p.y / HEAP.z).length()
	return Vector3(p.x, HEAP.y * 0.8 * sqrt(maxf(0.0, 1.0 - r * r)), p.y)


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
	for x: float in [-1.4, 0.0, 1.4]:
		_crate(r, Vector3(0.1, 1.9, 0.5), at + Vector3(x, 0.95, 0), WOOD_DARK)
	_crate(r, Vector3(2.9, 1.8, 0.06), at + Vector3(0, 0.92, -0.24), INK)
	for i in 3:
		var y := 0.22 + i * 0.66
		_crate(r, Vector3(2.96, 0.08, 0.56), at + Vector3(0, y, 0), WOOD, Vector3(0, 0, [0.0, 1.6, -1.2][i]))
		for k in 7:
			var what: String = ["livro", "frasco", "vaso", "cranio", "livros", "frasco", "lanterna"][(k * 3 + i * 2) % 7]
			_drop(r, what, at + Vector3(-1.2 + k * 0.4, y + 0.05, 0.06), Vector3(0, _rng.randf_range(-40, 40), 0), 0.72)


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
