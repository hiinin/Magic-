extends "res://entities/vendors/sculpt.gd"
## A sala de tralhas do mercador, redonda: montes de coisas em arco, encostados
## em toda a parede, e o meio livre, onde o mago anda. fill() monta tudo dentro
## de `room` (o centro da sala; a passagem chega pela esquerda) e devolve o que é
## sólido: [posição, raio].

## Raios da sala, em x e z. Na tela ela fica quase um círculo.
const HALF := Vector2(5.6, 6.2)
const CLOTH := [Color("6b2430"), Color("2f3f6e"), Color("4a2a5e"), Color("2c5a48"), Color("7a5a2a")]
const GLOWS := [Color("59c0ff"), Color("ff6a4a"), Color("8affa0"), Color("c890ff"), Color("ffd04a")]
const SMALL := ["frasco", "livro", "cranio", "vaso", "moedas", "elmo", "lanterna", "livro", "frasco", "cristal", "pano", "moedas"]
## Os montes: [ângulo, distância da parede, metade do tamanho (ao longo da parede,
## altura, para dentro), miudezas, peças grandes]. Ângulo: 0 direita, 90 frente,
## 180 esquerda (a entrada), -90 fundo.
## Peça grande: [o quê, ao longo, para dentro, giro, inclinação, tombo, tamanho].
const MOUNDS := [
	# fundo à esquerda
	[-134.0, 0.95, Vector3(1.6, 1.35, 1.15), 50, [
		["relogio", 0.5, -0.5, 14.0, -4.0, 6.0, 1.15], ["bau", 0.0, 0.5, 24.0, 12.0, 0.0, 1.05], ["tapete", -0.4, -0.3, 0.0, 8.0, 12.0, 1.1],
		["escudo", 0.9, 0.3, 18.0, -24.0, 0.0, 1.0], ["espada", 0.9, -0.2, 20.0, -10.0, -14.0, 1.2]]],
	# entrada, em cima
	[-157.0, 0.85, Vector3(0.95, 0.95, 0.9), 30, [
		["gaiola", -0.1, 0.3, 0.0, 0.0, 4.0, 1.05], ["caixa", 0.2, -0.3, 28.0, 0.0, 6.0, 0.95]]],
	# fundo à direita
	[-45.0, 0.95, Vector3(1.7, 1.5, 1.2), 54, [
		["roda", 0.1, -0.5, -34.0, -10.0, 0.0, 1.25], ["globo", -0.5, 0.45, 0.0, 0.0, -12.0, 1.1], ["cadeira", 0.8, 0.0, -50.0, 26.0, 24.0, 1.0],
		["quadro", -0.9, -0.3, -12.0, -14.0, 4.0, 1.0], ["bau", 0.6, 0.6, -36.0, 14.0, 0.0, 1.0]]],
	# parede da direita
	[-6.0, 0.85, Vector3(2.3, 1.05, 0.95), 56, [
		["barril", -1.2, 0.0, 0.0, 0.0, 6.0, 1.15], ["quadro", -0.3, 0.0, -62.0, -12.0, 0.0, 1.0], ["caixa", 0.7, 0.0, 24.0, 6.0, -8.0, 1.05],
		["espada", 0.2, 0.3, 40.0, 12.0, 16.0, 1.1], ["escudo", 1.4, 0.2, -50.0, -22.0, 0.0, 0.95]]],
	# frente à direita
	[37.0, 1.05, Vector3(2.0, 0.95, 1.05), 52, [
		["bau", -0.2, 0.2, -40.0, 10.0, 0.0, 1.15], ["barril", -1.0, 0.0, 0.0, 70.0, 20.0, 1.0], ["globo", 0.9, 0.1, 0.0, 0.0, 14.0, 0.9]]],
	# parede da frente: baixo, para não tapar o mago
	[86.0, 1.25, Vector3(3.0, 0.6, 0.85), 58, [
		["caixa", 1.5, 0.1, 14.0, 0.0, 0.0, 0.8], ["tapete", -0.4, 0.1, 84.0, 88.0, 0.0, 0.95], ["caixa", -1.7, 0.0, -28.0, 8.0, 0.0, 0.75]]],
	# entrada, embaixo
	[129.0, 1.05, Vector3(1.4, 0.85, 0.95), 38, [
		["barril", 0.4, 0.0, 0.0, 0.0, -6.0, 1.0], ["cadeira", -0.4, 0.2, 40.0, 30.0, 34.0, 0.9], ["livros", -0.6, 0.6, 0.0, 0.0, 0.0, 1.0]]],
]
## Estantes altas em volta do fundo, coladas na parede: ângulo de cada quina e a
## altura do vão entre uma quina e a seguinte. Cada andar tem ROW de altura.
const CASES := [[-161.0, 5.6], [-138.0, 6.4], [-114.0, 7.2], [-90.0, 7.2], [-66.0, 6.4], [-42.0, 5.6], [-19.0, 0.0]]
const ROW := 0.8
## O que cabe numa prateleira: [o quê, largura, tamanho].
const WARES := [["fileira", 0.86, 1.0], ["frasco", 0.3, 1.0], ["vaso", 0.46, 0.95], ["cranio", 0.36, 1.0], ["livros", 0.48, 0.85], ["fileira", 0.86, 1.0], ["lanterna", 0.32, 1.0],
		["elmo", 0.5, 0.95], ["frasco", 0.28, 0.85], ["moedas", 0.5, 1.2], ["gaiola", 0.5, 0.66], ["cristal", 0.38, 1.1], ["globo", 0.5, 0.62], ["cofre", 0.56, 1.0], ["rolos", 0.6, 1.0], ["frasco", 0.3, 1.1]]

var _rng := RandomNumberGenerator.new()


func fill(room: Node3D) -> Array:
	_rng.seed = 23
	var solid := []
	for m: Array in MOUNDS:
		solid.append_array(_mound(room, m[0], m[1], m[2], m[3], m[4]))

	solid.append_array(_cases(room))
	# aos lados do mercador
	for t: Array in [["barril", -2.0, -3.6, 0.0, 1.05, 0.36], ["caixa", 2.0, -3.7, 16.0, 0.95, 0.45], ["vaso", -1.45, -4.3, 0.0, 1.1, 0.0], ["livros", 1.4, -4.4, 0.0, 1.2, 0.0],
			# na passagem, só de um lado e do outro
			["caixa", -7.7, -0.95, -10.0, 1.0, 0.45], ["barril", -6.8, -1.0, 0.0, 1.0, 0.36], ["vaso", -6.2, -0.9, 0.0, 1.0, 0.0], ["vaso", -7.2, 2.5, 0.0, 1.1, 0.3], ["livros", -6.4, 2.4, 0.0, 1.0, 0.3]]:
		_drop(room, t[0], Vector3(t[1], 0, t[2]), Vector3(0, t[3], 0), t[4])
		if t[5] > 0.0:
			solid.append([Vector3(t[1], 0, t[2]), t[5]])
	# o que escorregou dos montes: só na beira, o meio fica limpo
	for t: Array in [[-146.0, 2.5, "moedas"], [-165.0, 2.0, "livro"], [-22.0, 2.1, "frasco"], [6.0, 2.1, "moedas"], [20.0, 2.0, "cranio"], [52.0, 2.4, "livro"],
			[76.0, 2.5, "moedas"], [100.0, 2.4, "frasco"], [118.0, 2.5, "cranio"], [140.0, 1.9, "moedas"]]:
		_drop(room, t[2], rim(t[0], t[1]) + Vector3.UP * 0.03, Vector3(0, _rng.randf_range(-180, 180), 0), 1.0)
	_drop(room, "frasco", Vector3(-5.5, 0.03, 1.9), Vector3.ZERO, 1.0)

	for t: Array in [[-2.0, 0.72, -3.6, 0.2], [2.0, 0.58, -3.7, 0.22], [-7.7, 0.6, -0.95, 0.2]]:
		_candle(room, Vector3(t[0], t[1], t[2]), t[3])
	glow_light(room, Vector3(0.0, 3.2, 1.2), Color("ffd684"), 2.6, 8.0)
	glow_light(room, Vector3(-3.2, 2.4, -3.2), Color("ffc05a"), 1.8, 4.8)
	glow_light(room, Vector3(3.3, 2.4, -2.9), Color("ffc05a"), 1.8, 4.8)
	glow_light(room, Vector3(3.2, 2.0, 3.0), Color("ffc870"), 1.5, 4.6)
	glow_light(room, Vector3(-6.6, 2.3, 0.8), Color("ffc890"), 1.9, 5.5)
	# as estantes, do meio para cima
	for t: Array in [[-3.6, 4.4, -2.6], [0.0, 5.0, -3.4], [3.6, 4.4, -2.6]]:
		glow_light(room, Vector3(t[0], t[1], t[2]), Color("ffc468"), 2.3, 5.2)
	_pollen(room)
	return solid


## Pólen que cai devagar do alto, na sala inteira, balançando um pouco.
func _pollen(room: Node3D) -> void:
	for t: Array in [[150, 0.07, 0.42], [70, 0.11, 0.6]]:  # o miúdo e o graúdo, que cai mais rápido
		var p := sparkles(room, Vector3(0, 4.3, 0.6), Vector3(4.6, 1.2, 4.8), [Color("ffe27a"), Color("f2c04a")], t[0], t[1], 8.0, 0.0)
		p.direction = Vector3.DOWN
		p.spread = 16.0
		p.initial_velocity_min = float(t[2]) * 0.7
		p.initial_velocity_max = t[2]
		p.tangential_accel_min = -0.03
		p.tangential_accel_max = 0.03


## Ponto a `inset` blocos da parede, no ângulo dado (graus).
static func rim(deg: float, inset: float) -> Vector3:
	var c := Vector2.from_angle(deg_to_rad(deg))
	var p := c * HALF - (c / HALF).normalized() * inset
	return Vector3(p.x, 0, p.y)


## Um monte: miolo escuro coberto de coisas, das grandes para as pequenas.
func _mound(room: Node3D, deg: float, inset: float, half: Vector3, count: int, big: Array) -> Array:
	# uma fila de círculos em arco cobre o comprimento dele
	var out := []
	var thin := half.z * 0.88
	var steps := maxi(2, ceili((half.x - thin) * 2.0 / thin) + 1)
	for i in steps:
		var u := lerpf(-1.0, 1.0, float(i) / (steps - 1)) * maxf(0.0, half.x - thin)
		var at := _on_mound(deg, inset, half, Vector2(u, 0.0))
		out.append([Vector3(at.x, 0, at.z), thin])
		_ball(room, Vector3(at.x, 0, at.z), 1.0, INK.lightened(0.06), Vector3(thin, at.y, thin))
	for t: Array in big:
		_drop(room, t[0], _on_mound(deg, inset, half, Vector2(t[1], t[2])), Vector3(t[4], t[3], t[5]), t[6])
	var middle := rim(deg, inset)
	for i in count:
		var a := i * 2.4
		var k := sqrt((i + 0.5) / count)
		var at := _on_mound(deg, inset, half, Vector2(cos(a) * half.x, sin(a) * half.z) * k * 0.98)
		var away := Vector3(at.x - middle.x, 0, at.z - middle.z).normalized() * 26.0 * k
		_drop(room, SMALL[_rng.randi() % SMALL.size()], at, Vector3(away.z, _rng.randf_range(-180, 180), -away.x), _rng.randf_range(0.85, 1.2))
	return out


## Ponto na superfície do monte: `p` é [ao longo da parede, para dentro].
func _on_mound(deg: float, inset: float, half: Vector3, p: Vector2) -> Vector3:
	var r := Vector2(p.x / half.x, p.y / half.z).length()
	var at := rim(deg + rad_to_deg(p.x / (HALF.x + HALF.y) * 2.0), maxf(0.35, inset + p.y))
	at.y = half.y * 0.8 * sqrt(maxf(0.0, 1.0 - r * r))
	return at


## Monta uma peça e a passa para a sala já no lugar: sem junta sobrando, tudo da
## mesma cor vira uma malha só.
func _drop(room: Node3D, what: String, at: Vector3, turn: Vector3, size: float) -> void:
	var spot := Node3D.new()
	call("_" + what, spot)
	_move_in(room, spot, Transform3D(Basis.from_euler(turn * PI / 180.0).scaled(Vector3.ONE * size), at))


## Passa as peças de `spot` para a sala, já no lugar, e descarta `spot`.
func _move_in(room: Node3D, spot: Node3D, place: Transform3D) -> void:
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


## As estantes altas: um vão entre cada duas quinas, virado para o meio da sala.
func _cases(room: Node3D) -> Array:
	var solid := []
	var tops := [["bau", 0.95], ["globo", 1.1], ["caixa", 0.9], ["gaiola", 1.0], ["elmo", 1.3], ["vaso", 1.3], ["livros", 1.2], ["caixa", 0.75]]
	var n := 0
	for i in CASES.size() - 1:
		var a := rim(CASES[i][0], 0.12)
		var b := rim(CASES[i + 1][0], 0.12)
		var wide := a.distance_to(b)
		var place := Transform3D(Basis(Vector3.UP, -Vector2(b.x - a.x, b.z - a.z).angle()), (a + b) * 0.5)
		var high: float = CASES[i][1]
		var spot := Node3D.new()
		_case(spot, wide, high, 0 if i in [2, 3] else 2)
		for k in 2:  # em cima, o que não coube
			_drop(spot, tops[n][0], Vector3((k - 0.5) * wide * 0.46, high + 0.12, 0), Vector3(0, _rng.randf_range(-22, 22), 0), tops[n][1])
			n = (n + 1) % tops.size()
		_move_in(room, spot, place)
		for k: float in [-0.33, 0.0, 0.33]:
			solid.append([place * Vector3(k * wide, 0, 0), 0.42])
	# escada encostada, para alcançar o alto
	var ladder := Node3D.new()
	for s: float in [-1.0, 1.0]:
		_tube(ladder, [Vector3(0.26 * s, 0, 0), Vector3(0.22 * s, 6.3, 0)], [0.05, 0.045], WOOD.lightened(0.12), 5)
	for k in 15:
		_crate(ladder, Vector3(0.5, 0.06, 0.08), Vector3(0, 0.3 + k * 0.41, 0), WOOD.lightened(0.05))
	_move_in(room, ladder, Transform3D(Basis.from_euler(Vector3(-0.1, 0.42, 0.03)), rim(-122.0, 1.0)))
	return solid


## Um vão de estante, com a frente em +Z. As fileiras abaixo de `first` ficam
## vazias: os montes de tralha tapam.
func _case(r: Node3D, wide: float, high: float, first: int) -> void:
	_crate(r, Vector3(wide, high, 0.06), Vector3(0, high * 0.5, -0.24), Color("1d1216"))
	for s: float in [-1.0, 1.0]:
		_crate(r, Vector3(0.13, high + 0.1, 0.62), Vector3((wide * 0.5 - 0.03) * s, high * 0.5, 0), WOOD_DARK)
		_crate(r, Vector3(0.17, high + 0.1, 0.05), Vector3((wide * 0.5 - 0.03) * s, high * 0.5, 0.32), WOOD)
	_crate(r, Vector3(wide + 0.16, 0.14, 0.74), Vector3(0, high + 0.04, 0.02), WOOD)
	_crate(r, Vector3(wide + 0.1, 0.05, 0.05), Vector3(0, high - 0.05, 0.38), BRASS_DARK)
	for row in int(high / ROW):
		var y := row * ROW + 0.08
		var tilt := _rng.randf_range(-1.3, 1.3)
		_crate(r, Vector3(wide - 0.08, 0.08, 0.58), Vector3(0, y, 0.01), WOOD, Vector3(0, 0, tilt))
		_crate(r, Vector3(wide - 0.12, 0.03, 0.03), Vector3(0, y + 0.03, 0.31), WOOD.lightened(0.2), Vector3(0, 0, tilt))
		if row < first:
			continue
		var x := -wide * 0.5 + 0.12
		var i := _rng.randi() % WARES.size()
		while true:
			var ware: Array = WARES[i % WARES.size()]
			i += 1 + _rng.randi() % 4
			if x + float(ware[1]) > wide * 0.5 - 0.08:
				break
			var at := Vector3(x + float(ware[1]) * 0.5, y + 0.05, 0.08)
			at.y += tan(deg_to_rad(tilt)) * at.x
			_drop(r, ware[0], at, Vector3(0, _rng.randf_range(-9, 9) if ware[0] in ["fileira", "rolos"] else _rng.randf_range(-35, 35), 0), ware[2])
			x += float(ware[1]) + _rng.randf_range(0.0, 0.07)


# ---------------------------------------------------------------- coisas pequenas

func _livro(r: Node3D) -> void:
	_crate(r, Vector3(0.36, 0.11, 0.27), Vector3(0, 0.055, 0), _pick(CLOTH))
	_crate(r, Vector3(0.33, 0.07, 0.285), Vector3(0.01, 0.055, 0), Color("cdbf98"))


func _livros(r: Node3D) -> void:
	for i in 5:
		var turn := Vector3(0, _rng.randf_range(-35, 35), 0)
		_crate(r, Vector3(0.42, 0.11, 0.3), Vector3(0, 0.055 + i * 0.115, 0), CLOTH[(i * 2) % 5], turn)
		_crate(r, Vector3(0.39, 0.07, 0.315), Vector3(0, 0.055 + i * 0.115, 0), Color("cdbf98"), turn)


## Livros em pé, lado a lado, com um tombado no fim.
func _fileira(r: Node3D) -> void:
	var x := -0.4
	while x < 0.24:
		var w := _rng.randf_range(0.08, 0.14)
		var h := _rng.randf_range(0.38, 0.56)
		var col := _pick(CLOTH).lightened(0.08)
		_crate(r, Vector3(w - 0.012, h, 0.32), Vector3(x + w * 0.5, h * 0.5, 0), col)
		if h > 0.44:
			_crate(r, Vector3(w, 0.04, 0.325), Vector3(x + w * 0.5, h * 0.75, 0), BRASS)
		x += w
	_crate(r, Vector3(0.1, 0.46, 0.3), Vector3(x + 0.12, 0.23, 0), _pick(CLOTH), Vector3(0, 0, 20))


## Cofrinho de ferro com fecho de latão.
func _cofre(r: Node3D) -> void:
	_crate(r, Vector3(0.48, 0.26, 0.34), Vector3(0, 0.13, 0), WOOD.lightened(0.06))
	_crate(r, Vector3(0.5, 0.14, 0.36), Vector3(0, 0.32, 0), WOOD_DARK)
	for x: float in [-0.17, 0.17]:
		_crate(r, Vector3(0.06, 0.4, 0.38), Vector3(x, 0.2, 0), BRASS)
	_crate(r, Vector3(0.1, 0.12, 0.05), Vector3(0, 0.24, 0.19), Color("e0a83a"), Vector3.ZERO, 0.25)


## Mapas enrolados, empilhados de ponta para fora.
func _rolos(r: Node3D) -> void:
	for t: Array in [[-0.18, 0.08], [0.0, 0.08], [0.18, 0.08], [-0.09, 0.23], [0.09, 0.23], [0.0, 0.38]]:
		var at := Vector3(t[0], t[1], 0)
		_tube(r, [at + Vector3(0, 0, -0.15), at + Vector3(0, 0, 0.2)], [0.085, 0.085], Color("cdbf98"), 7)
		_tube(r, [at + Vector3(0, 0, 0.0), at + Vector3(0, 0, 0.07)], [0.092, 0.092], _pick(CLOTH), 7)
		_ball(r, at + Vector3(0, 0, 0.2), 0.045, INK, Vector3(1, 1, 0.3))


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
