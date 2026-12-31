extends "res://entities/vendors/sculpt.gd"
## O treino: um pátio de Velho Oeste abandonado, embaixo do salão, com os bonecos.
## A rocha em volta é toda recortada (outline()); aqui ficam a cerca de tábuas
## podres, a tralha e as luzes. As posições são as do mapa, sem conta nenhuma.
## A portinha do corredor é o saloon_door.gd.

## Corredor que desce do salão: x, z, largura, profundidade.
const LANE := Rect2(-4.0, 7.0, 3.0, 6.0)
## O contorno, em volta toda; outline() ainda quebra cada lado em lascas.
const EDGE := [Vector2(-20.3, 13.3), Vector2(-18.7, 11.8), Vector2(-16.2, 12.4), Vector2(-14.1, 11.5), Vector2(-11.6, 12.0), Vector2(-9.3, 11.3),
		Vector2(-6.9, 12.1), Vector2(-5.2, 11.5), Vector2(-4.0, 11.9), Vector2(-1.0, 11.9), Vector2(0.0, 13.0), Vector2(0.7, 14.7), Vector2(-0.5, 16.2),
		Vector2(0.3, 17.8), Vector2(-1.0, 19.8), Vector2(-3.3, 20.3), Vector2(-5.0, 21.8), Vector2(-7.7, 21.0), Vector2(-10.1, 22.3), Vector2(-12.4, 21.3),
		Vector2(-15.0, 22.1), Vector2(-17.0, 20.6), Vector2(-19.5, 20.9), Vector2(-20.4, 18.9), Vector2(-21.8, 17.3), Vector2(-20.8, 15.5)]
const OLD := [Color("6e5d4c"), Color("57493d"), Color("82705c"), Color("4a3e35")]
const STRAW := Color("b8955a")
const STRAW_DARK := Color("8a6b3c")
const PAPER := Color("c9b78e")
const ROCK := [Color("4b4a58"), Color("3a3843"), Color("5c5661")]

var _rng := RandomNumberGenerator.new()
var _solid: Array = []


## Contorno do pátio no mapa, com as lascas. É sempre o mesmo.
static func outline() -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := PackedVector2Array()
	for i in EDGE.size():
		var a: Vector2 = EDGE[i]
		var b: Vector2 = EDGE[(i + 1) % EDGE.size()]
		var side := (b - a).orthogonal().normalized()
		var parts := maxi(2, roundi(a.distance_to(b) / 0.8))
		out.append(a)
		for k in range(1, parts):
			out.append(a.lerp(b, (k + rng.randf_range(-0.2, 0.2)) / parts) + side * rng.randf_range(-0.2, 0.2))
	return out


## Monta tudo em `room` (na origem do mapa) e devolve o que é sólido: [posição, raio].
func fill(room: Node3D) -> Array:
	_rng.seed = 41
	_fence(room)
	_posters(room)
	_lane(room)
	_rubble(room)
	_target(room, Vector3(-15.4, 0, 12.95), -7.0)
	_fallen_target(room, Vector3(-3.4, 0, 18.9))
	_cart(room, Vector3(-18.3, 0, 19.1))
	_hay(room, Vector3(-19.3, 0, 14.4), 12.0, 1.0)
	_hay(room, Vector3(-18.5, 0, 13.4), -20.0, 0.9)
	_hay(room, Vector3(-19.0, 0.52, 13.9), 34.0, 0.85)
	_hay(room, Vector3(-6.1, 0, 12.9), 8.0, 0.9)
	_barrel(room, Vector3(-5.0, 0, 12.7), 1.05)
	_barrel(room, Vector3(-0.4, 0, 14.4), 1.15)
	_barrel(room, Vector3(-0.9, 0, 13.6), 0.95)
	_lying_barrel(room, Vector3(-1.5, 0, 19.0), 35.0)
	_box_of_wood(room, Vector3(-12.6, 0, 20.9), 18.0, 0.8)
	_box_of_wood(room, Vector3(-11.8, 0, 21.4), -9.0, 0.62)
	_box_of_wood(room, Vector3(-0.6, 0, 17.6), 31.0, 0.7)
	_dead_tree(room, Vector3(-7.4, 0, 20.3))
	_hitching_rail(room, Vector3(-14.9, 0, 20.0))
	_wheel(room, Vector3(-11.4, 0.62, 12.35), 0.62, Vector3(-14, 6, 0))
	_skull(room, Vector3(-9.3, 1.75, 11.75), 1.0)
	_beam(room, Vector3(-20.6, 0, 16.3), Vector3(-18.9, 1.7, 15.3))
	_beam(room, Vector3(-0.3, 1.8, 15.6), Vector3(-1.9, 0.06, 16.4))
	_tumbleweed(room, Vector3(-9.0, 0.32, 18.9), 0.34)
	_tumbleweed(room, Vector3(-16.4, 0.24, 17.6), 0.25)
	_floor_mess(room)
	_lights(room)
	return _solid


# ---------------------------------------------------------------- a cerca

## Tábua em pé de topo lascado, no ponto `at`, girada `turn` graus e tombada `lean`.
func _plank(parent: Node3D, at: Vector3, wide: float, high: float, turn: float, lean: float) -> void:
	var w := wide * 0.5
	var pts := [Vector2(-w, 0), Vector2(-w, high - _rng.randf_range(0.0, 0.18))]
	if _rng.randf() < 0.45:  # quebrada: termina em farpas
		pts.append(Vector2(-w * 0.45, high - _rng.randf_range(0.0, 0.1)))
		pts.append(Vector2(-w * 0.1, high - _rng.randf_range(0.2, 0.4)))
		pts.append(Vector2(w * 0.4, high + _rng.randf_range(0.0, 0.16)))
	pts.append(Vector2(w, high - _rng.randf_range(0.0, 0.3)))
	pts.append(Vector2(w, 0))
	_slab(parent, pts, 0.09, OLD[_rng.randi() % OLD.size()])
	var mi := parent.get_child(-1) as Node3D
	mi.position = at
	mi.rotation_degrees = Vector3(0, turn, lean)


## Paliçada torta contra a parede do fundo, com buracos por onde se vê a rocha.
func _fence(room: Node3D) -> void:
	for i in EDGE.size():
		var a: Vector2 = EDGE[i]
		var b: Vector2 = EDGE[(i + 1) % EDGE.size()]
		if a.x > -4.5 or b.x < a.x or a.y > 13.4:  # só o fundo, à esquerda do corredor
			continue
		var along := (b - a).normalized()
		var turn := -rad_to_deg(along.angle())
		var inward := Vector2(-along.y, along.x)
		var length := a.distance_to(b)
		var tall := _rng.randf_range(1.9, 2.5)
		var at := 0.12
		while at < length - 0.05:
			var wide := _rng.randf_range(0.24, 0.36)
			if _rng.randf() > 0.1:
				var p := a + along * (at + wide * 0.5) + inward * (0.3 + _rng.randf_range(-0.03, 0.03))
				var high := tall + _rng.randf_range(-0.35, 0.35)
				if _rng.randf() < 0.14:
					high *= 0.5
				_plank(room, Vector3(p.x, 0, p.y), wide, high, turn, _rng.randf_range(-3.5, 3.5) if _rng.randf() > 0.12 else 11.0)
			at += wide + 0.03
		for y: float in [0.55, 1.4]:
			var mid := (a + b) * 0.5 + inward * 0.38
			_crate(room, Vector3(length * 0.96, 0.13, 0.07), Vector3(mid.x, y, mid.y), OLD[3], Vector3(0, turn, _rng.randf_range(-3.0, 3.0)))
		for k in ceili(length / 0.8) + 1:
			var p := a.lerp(b, float(k) / ceili(length / 0.8)) + inward * 0.15
			_solid.append([Vector3(p.x, 0, p.y), 0.32])


## Cartazes de procurado, desbotados.
func _posters(room: Node3D) -> void:
	for t: Array in [[-17.3, 12.62, 1.25, 5.0, 13.5], [-12.7, 12.3, 1.3, -6.0, -11.3], [-8.2, 12.2, 1.2, 9.0, -18.4]]:
		var p := _joint(room, Vector3(t[0], t[2], t[1]))
		p.rotation_degrees = Vector3(0, t[4], t[3])
		_crate(p, Vector3(0.5, 0.64, 0.03), Vector3.ZERO, PAPER)
		_crate(p, Vector3(0.38, 0.07, 0.04), Vector3(0, 0.23, 0.0), INK)
		_crate(p, Vector3(0.26, 0.22, 0.04), Vector3(0, 0.02, 0.0), STRAW_DARK)
		_crate(p, Vector3(0.36, 0.05, 0.04), Vector3(0, 0.12, 0.004), INK)  # a aba do chapéu
		_crate(p, Vector3(0.18, 0.1, 0.04), Vector3(0, 0.16, 0.004), INK)
		_crate(p, Vector3(0.3, 0.05, 0.04), Vector3(0, -0.2, 0.0), Color("7a2a24"))


## No corredor: escoras tortas nas duas paredes e tábuas soltas no chão.
func _lane(room: Node3D) -> void:
	for t: Array in [[-3.86, 8.35, 3.0], [-1.14, 8.3, -4.0], [-3.84, 11.1, -5.0], [-1.16, 11.2, 4.0]]:
		_crate(room, Vector3(0.2, 1.75, 0.2), Vector3(t[0], 0.86, t[1]), OLD[1], Vector3(t[2], 8.0, t[2] * 0.6))
		_crate(room, Vector3(0.3, 0.12, 0.3), Vector3(t[0], 1.74, t[1]), OLD[0], Vector3(0, 14, 0))
	for t: Array in [[-1.9, 10.9, 97.0, 1.3], [-2.7, 11.7, 78.0, 1.6]]:
		_crate(room, Vector3(t[3], 0.05, 0.26), Vector3(t[0], 0.03, t[1]), OLD[_rng.randi() % 3], Vector3(0, t[2] - 90.0, 0))


# ---------------------------------------------------------------- a borda e o chão

## Pedras caídas ao pé da rocha: quebram a linha da parede.
func _rubble(room: Node3D) -> void:
	var ring := outline()
	for i in ring.size():
		var p := ring[i]
		if LANE.grow(0.7).has_point(p) or _rng.randf() < 0.35:
			continue
		var inward := (Vector2(-10.5, 16.8) - p).normalized()
		var at := p + inward * _rng.randf_range(0.0, 0.35)
		var size := _rng.randf_range(0.22, 0.6)
		_crate(room, Vector3(size * 1.2, size * 0.8, size), Vector3(at.x, size * 0.3, at.y), ROCK[i % 3],
				Vector3(_rng.randf_range(-16, 16), _rng.randf_range(-80, 80), _rng.randf_range(-16, 16)))
		if size > 0.4:
			_solid.append([Vector3(at.x, 0, at.y), size * 0.5])
		if _rng.randf() < 0.6:
			_grass(room, Vector3(at.x, 0, at.y) + Vector3(inward.x, 0, inward.y) * 0.45, 5)


## Touceira de capim seco.
func _grass(parent: Node3D, at: Vector3, blades: int) -> void:
	for i in blades:
		var a := TAU * i / blades + _rng.randf()
		var out := Vector3(cos(a), 0, sin(a) * 0.6)
		_spike(parent, at + out * 0.05, at + out * _rng.randf_range(0.12, 0.26) + Vector3(0, _rng.randf_range(0.22, 0.46), 0), 0.03, STRAW_DARK if i % 2 else Color("6f6238"))


func _floor_mess(room: Node3D) -> void:
	# tábuas soltas, algumas partidas
	for t: Array in [[-13.8, 18.6, 14.0, 1.7], [-13.2, 19.0, -22.0, 1.1], [-5.6, 17.6, 40.0, 1.4], [-3.4, 14.4, -12.0, 1.6], [-16.6, 15.9, 63.0, 1.2], [-9.9, 20.6, -8.0, 1.5], [-2.4, 16.9, 21.0, 0.9]]:
		_crate(room, Vector3(t[3], 0.05, 0.27), Vector3(t[0], 0.03, t[1]), OLD[_rng.randi() % 3], Vector3(0, t[2], 0))
		_crate(room, Vector3(0.05, 0.06, 0.29), Vector3(t[0], 0.03, t[1]) + Vector3(t[3] * 0.3, 0, 0).rotated(Vector3.UP, deg_to_rad(t[2])), INK, Vector3(0, float(t[2]) + 12.0, 0))
	# palha em volta dos bonecos e dos fardos
	for t: Array in [[-17.9, 14.8, 16], [-12.6, 15.0, 14], [-10.3, 14.4, 14], [-8.0, 15.2, 14], [-18.6, 15.2, 12], [-6.0, 13.8, 10]]:
		for i: int in t[2]:
			var a := _rng.randf() * TAU
			var r := sqrt(_rng.randf()) * 0.95
			_crate(room, Vector3(_rng.randf_range(0.14, 0.26), 0.02, 0.035), Vector3(float(t[0]) + cos(a) * r, 0.02, float(t[1]) + sin(a) * r * 0.8), STRAW if i % 3 else STRAW_DARK,
					Vector3(0, _rng.randf_range(0, 180), 0))
	for t: Array in [[-14.4, 15.8], [-5.0, 15.9], [-11.0, 17.6], [-16.9, 18.9], [-3.0, 13.3], [-8.2, 17.2]]:
		_grass(room, Vector3(t[0], 0, t[1]), 6)
	# ossos de bicho e uma ferradura
	for i in 4:
		var x := -5.3 + i * 0.17
		_tube(room, [Vector3(x, 0.02, 19.0), Vector3(x + 0.03, 0.26 - i * 0.03, 19.12), Vector3(x + 0.02, 0.03, 19.34)], [0.025, 0.03, 0.02], BONE.darkened(0.15), 4)
	_skull(room, Vector3(-5.75, 0.17, 19.2), 0.85)
	_tube(room, [Vector3(-14.2, 0.04, 17.2), Vector3(-14.28, 0.04, 17.4), Vector3(-14.1, 0.04, 17.52), Vector3(-13.92, 0.04, 17.4), Vector3(-14.0, 0.04, 17.2)],
			[0.035, 0.035, 0.035, 0.035, 0.035], IRON_LIGHT, 4)


# ---------------------------------------------------------------- a tralha

## Fardo de feno amarrado.
func _hay(parent: Node3D, at: Vector3, turn: float, size: float) -> void:
	var n := _joint(parent, at)
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	_crate(n, Vector3(1.15, 0.56, 0.7), Vector3(0, 0.28, 0), STRAW)
	for x: float in [-0.32, 0.32]:
		_crate(n, Vector3(0.05, 0.59, 0.73), Vector3(x, 0.28, 0), Color("5a3a26"))
	for i in 14:
		var way := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1), 1.0).normalized()
		var p := Vector3(_rng.randf_range(-0.55, 0.55), _rng.randf_range(0.08, 0.55), 0.35)
		_crate(n, Vector3(0.18, 0.025, 0.025), p + way * 0.03, STRAW_DARK if i % 2 else STRAW.lightened(0.2), Vector3(0, _rng.randf_range(-30, 30), _rng.randf_range(-40, 40)))
	if at.y < 0.1:
		_solid.append([at, 0.52 * size])


func _barrel(parent: Node3D, at: Vector3, size: float) -> void:
	_tube(parent, [at, at + Vector3(0, 0.36, 0) * size, at + Vector3(0, 0.74, 0) * size], [0.26 * size, 0.33 * size, 0.26 * size], OLD[1], 9)
	_tube(parent, [at + Vector3(0, 0.74, 0) * size, at + Vector3(0, 0.75, 0) * size], [0.2 * size, 0.19 * size], INK, 9)
	for y: float in [0.12, 0.54]:
		_tube(parent, [at + Vector3(0, y, 0) * size, at + Vector3(0, y + 0.08, 0) * size], [0.32 * size, 0.33 * size], Color("6a4030"), 9)
	_solid.append([at, 0.34 * size])


func _lying_barrel(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := _joint(parent, at + Vector3(0, 0.3, 0))
	n.rotation_degrees.y = turn
	_tube(n, [Vector3(-0.38, 0, 0), Vector3.ZERO, Vector3(0.38, 0, 0)], [0.25, 0.32, 0.25], OLD[0], 9)
	_tube(n, [Vector3(0.38, 0, 0), Vector3(0.39, 0, 0)], [0.2, 0.19], INK, 9)
	for x: float in [-0.26, 0.18]:
		_tube(n, [Vector3(x, 0, 0), Vector3(x + 0.08, 0, 0)], [0.315, 0.32], Color("6a4030"), 9)
	_solid.append([at, 0.4])


func _box_of_wood(parent: Node3D, at: Vector3, turn: float, size: float) -> void:
	var n := _joint(parent, at)
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	_crate(n, Vector3(0.92, 0.9, 0.92), Vector3(0, 0.46, 0), INK)
	for i in 4:
		if i == 2:  # falta uma ripa
			continue
		_crate(n, Vector3(1.0, 0.2, 1.0), Vector3(0, 0.12 + i * 0.235, 0), OLD[i % 3])
	_crate(n, Vector3(0.14, 1.2, 0.05), Vector3(0, 0.47, 0.52), OLD[3], Vector3(0, 0, 42))
	_solid.append([at, 0.6 * size])


func _wheel(parent: Node3D, at: Vector3, radius: float, turn: Vector3) -> void:
	var n := _joint(parent, at)
	n.rotation_degrees = turn
	var rim: Array = []
	for i in 13:
		var a := TAU * i / 12.0
		rim.append(Vector3(cos(a), sin(a), 0) * radius)
	var thick: Array = []
	thick.resize(13)
	thick.fill(0.055)
	_tube(n, rim, thick, OLD[2], 5)
	for i in 8:
		if i == 3:  # um raio quebrado
			continue
		var a := TAU * i / 8.0 + 0.2
		_tube(n, [Vector3.ZERO, Vector3(cos(a), sin(a), 0) * radius], [0.04, 0.032], OLD[0], 4)
	_ball(n, Vector3.ZERO, 0.11, OLD[3], Vector3(1, 1, 0.9))


## Carroça sem uma roda, tombada para o lado.
func _cart(parent: Node3D, at: Vector3) -> void:
	var n := _joint(parent, at + Vector3(0, 0.42, 0))
	n.rotation_degrees = Vector3(0, 14, -13)
	for i in 5:
		if i != 3:
			_crate(n, Vector3(2.0, 0.08, 0.2), Vector3(0, 0, -0.44 + i * 0.22), OLD[i % 4])
	for s: float in [-1.0, 1.0]:
		_crate(n, Vector3(2.05, 0.2, 0.07), Vector3(0, 0.2, 0.56 * s), OLD[1])
		_crate(n, Vector3(2.05 if s < 0.0 else 1.1, 0.16, 0.07), Vector3(0.0 if s < 0.0 else -0.45, 0.42, 0.56 * s), OLD[2])
		for x: float in [-0.9, 0.0, 0.9]:
			_crate(n, Vector3(0.09, 0.62, 0.1), Vector3(x, 0.24, 0.58 * s), OLD[3])
	_crate(n, Vector3(0.07, 0.4, 1.1), Vector3(-1.0, 0.22, 0), OLD[0])
	_tube(n, [Vector3(0.95, -0.02, 0.3), Vector3(2.0, 0.12, 0.34)], [0.05, 0.04], OLD[1], 5)
	_wheel(n, Vector3(-0.45, 0.02, 0.7), 0.5, Vector3.ZERO)
	_wheel(parent, at + Vector3(1.35, 0.09, 0.75), 0.48, Vector3(-82, 0, 0))
	for t: Array in [[-0.7, 0.0], [0.1, 0.0], [0.85, -0.2]]:
		_solid.append([at + Vector3(t[0], 0, t[1]), 0.55])


## Alvo de palha num cavalete, com flechas velhas.
func _target(parent: Node3D, at: Vector3, turn: float) -> void:
	var n := _joint(parent, at)
	n.rotation_degrees.y = turn
	for s: float in [-1.0, 1.0]:
		_tube(n, [Vector3(0.5 * s, 0, 0.2), Vector3(0.12 * s, 1.75, -0.1)], [0.05, 0.045], OLD[1], 5)
	_tube(n, [Vector3(0, 0, -0.5), Vector3(0, 1.7, -0.12)], [0.05, 0.045], OLD[3], 5)
	_rings(n, Vector3(0, 1.02, 0.1), 0.62)
	for t: Array in [[0.12, 1.1, 14.0], [-0.3, 0.8, -20.0], [0.36, 1.32, 30.0]]:
		_arrow(n, Vector3(t[0], t[1], 0.2), Vector3(sin(deg_to_rad(t[2])) * 0.3, 0.12, 0.55))
	_solid.append([at, 0.55])


## Os anéis do alvo, virados para +Z.
func _rings(n: Node3D, at: Vector3, radius: float) -> void:
	_tube(n, [at - Vector3(0, 0, 0.14), at], [radius, radius], STRAW_DARK, 14)
	var tones := [PAPER, Color("7a2a24"), PAPER, Color("7a2a24")]
	for i in 4:
		var r := radius * (0.94 - i * 0.25)
		_tube(n, [at + Vector3(0, 0, i * 0.012), at + Vector3(0, 0, 0.014 + i * 0.012)], [r, r], tones[i], 14)


func _arrow(n: Node3D, tip: Vector3, way: Vector3) -> void:
	_tube(n, [tip, tip + way], [0.018, 0.018], WOOD, 4)
	for s: float in [-1.0, 1.0]:
		_crate(n, Vector3(0.05, 0.02, 0.14), tip + way * 0.92 + Vector3(0.03 * s, 0, 0), Color("a89f94"), Vector3(-12, 0, 40 * s))


func _fallen_target(parent: Node3D, at: Vector3) -> void:
	var n := _joint(parent, at + Vector3(0, 0.18, 0))
	n.rotation_degrees = Vector3(-74, 20, 8)
	_rings(n, Vector3.ZERO, 0.55)
	_arrow(n, Vector3(0.15, 0.1, 0.06), Vector3(0.2, 0.05, 0.4))
	_solid.append([at, 0.5])


func _dead_tree(parent: Node3D, at: Vector3) -> void:
	var bark := Color("4d423c")
	_tube(parent, [at, at + Vector3(0.05, 0.6, 0), at + Vector3(-0.12, 1.25, 0.02), at + Vector3(0.06, 1.95, 0)], [0.24, 0.16, 0.13, 0.08], bark, 7)
	for t: Array in [[0.95, Vector3(0.75, 0.65, 0.05), Vector3(1.0, 1.2, 0.0)], [1.25, Vector3(-0.7, 0.5, 0.1), Vector3(-1.15, 0.6, 0.1)],
			[1.7, Vector3(0.35, 0.55, -0.1), Vector3(0.3, 1.0, -0.1)], [1.85, Vector3(-0.4, 0.45, 0.0), Vector3(-0.35, 0.95, 0.05)]]:
		var from := at + Vector3(0, t[0], 0)
		_tube(parent, [from, from + t[1], from + t[2]], [0.08, 0.05, 0.015], bark, 5)
		_tube(parent, [from + t[1], from + (t[1] as Vector3) * 1.2 + Vector3(0.18, 0.02, 0.1)], [0.035, 0.01], bark, 4)
	for i in 5:
		var a := TAU * i / 5.0
		_tube(parent, [at + Vector3(0, 0.14, 0), at + Vector3(cos(a) * 0.5, 0.01, sin(a) * 0.4)], [0.09, 0.02], bark, 5)
	_solid.append([at, 0.3])


## Onde se amarravam os cavalos.
func _hitching_rail(parent: Node3D, at: Vector3) -> void:
	for x: float in [-0.85, 0.85]:
		_tube(parent, [at + Vector3(x, 0, 0), at + Vector3(x + 0.05, 0.85, 0)], [0.075, 0.065], OLD[1], 6)
		_solid.append([at + Vector3(x, 0, 0), 0.14])
	_tube(parent, [at + Vector3(-1.1, 0.82, 0.02), at + Vector3(0.2, 0.74, 0.02), at + Vector3(0.95, 0.45, 0.06)], [0.055, 0.055, 0.05], OLD[2], 6)
	_solid.append([at, 0.2])
	_solid.append([at + Vector3(0.42, 0, 0), 0.2])
	_solid.append([at + Vector3(-0.42, 0, 0), 0.2])
	_tube(parent, [at + Vector3(-0.4, 0.8, 0.07), at + Vector3(-0.42, 0.4, 0.13), at + Vector3(-0.3, 0.05, 0.2), at + Vector3(0.05, 0.03, 0.4)], [0.025, 0.025, 0.025, 0.02], STRAW_DARK, 4)


## Caveira de boi, de frente para a câmera.
func _skull(parent: Node3D, at: Vector3, size: float) -> void:
	_ball(parent, at + Vector3(0, 0.08, 0) * size, 0.17 * size, BONE, Vector3(1.05, 0.9, 0.8))
	_tube(parent, [at + Vector3(0, 0.06, 0.04) * size, at + Vector3(0, -0.24, 0.1) * size], [0.13 * size, 0.075 * size], BONE.darkened(0.08), 6)
	for s: float in [-1.0, 1.0]:
		_ball(parent, at + Vector3(0.085 * s, 0.06, 0.13) * size, 0.05 * size, INK)
		_ball(parent, at + Vector3(0.035 * s, -0.22, 0.17) * size, 0.022 * size, INK)
		_tube(parent, [at + Vector3(0.13 * s, 0.14, 0) * size, at + Vector3(0.36 * s, 0.16, 0.02) * size, at + Vector3(0.46 * s, 0.38, 0.04) * size], [0.055 * size, 0.045 * size, 0.0], BONE.darkened(0.22), 5)


func _beam(parent: Node3D, from: Vector3, to: Vector3) -> void:
	_tube(parent, [from, to], [0.12, 0.11], OLD[3], 4)
	_spike(parent, to, to + (to - from).normalized() * 0.3 + Vector3(0.05, 0.05, 0), 0.08, OLD[0])
	_solid.append([Vector3(from.x, 0, from.z), 0.25])


## Bola de mato seco.
func _tumbleweed(parent: Node3D, at: Vector3, radius: float) -> void:
	for i in 9:
		var turn := Basis.from_euler(Vector3(i * 0.9, i * 1.7, i * 0.5))
		var pts: Array = []
		var thick: Array = []
		for k in 9:
			var a := TAU * k / 8.0
			pts.append(at + turn * (Vector3(cos(a), sin(a), 0.25 * sin(a * 3.0)) * radius * (0.8 + 0.05 * (i % 4))))
			thick.append(0.017)
		_tube(parent, pts, thick, STRAW_DARK if i % 3 else Color("6f5a34"), 3)


# ---------------------------------------------------------------- luz e poeira

func _lights(room: Node3D) -> void:
	# lampiões velhos: um no poste perto da entrada, outro no chão, junto da carroça
	for t: Array in [[Vector3(-5.3, 0, 14.0), 1.35, 2.2], [Vector3(-16.2, 0, 19.4), 0.0, 1.7]]:
		var at: Vector3 = t[0]
		var high: float = t[1]
		if high > 0.0:
			_tube(room, [at, at + Vector3(0.06, high + 0.3, 0)], [0.07, 0.055], OLD[1], 5)
			_tube(room, [at + Vector3(0.06, high + 0.25, 0), at + Vector3(0.34, high + 0.28, 0.06)], [0.035, 0.03], OLD[3], 4)
			_solid.append([at, 0.16])
			at += Vector3(0.32, high - 0.2, 0.08)
		_crate(room, Vector3(0.22, 0.05, 0.22), at + Vector3(0, 0.03, 0), IRON)
		_crate(room, Vector3(0.13, 0.2, 0.13), at + Vector3(0, 0.16, 0), Color("ffae4a"), Vector3.ZERO, 1.5)
		_crate(room, Vector3(0.2, 0.06, 0.2), at + Vector3(0, 0.3, 0), IRON)
		_flame(room, at + Vector3(0, 0.17, 0.1), Vector2(0.14, 0.22))
		glow_light(room, at + Vector3(0, 0.55, 0.4), Color("ffa552"), t[2], 5.0)
	# luar empoeirado sobre os bonecos: aqui se treina, então dá para ver bem
	for t: Array in [[-17.9, 14.9, 2.6, 5.4], [-10.3, 15.3, 3.1, 6.6], [-13.6, 18.6, 1.7, 5.6], [-4.6, 17.6, 1.7, 5.4], [-2.5, 11.2, 2.0, 4.6]]:
		glow_light(room, Vector3(t[0], 3.3, t[1]), Color("dcc7a4"), t[2], t[3])
	for t: Array in [[60, 0.05, 0.22], [26, 0.08, 0.34]]:
		var p := sparkles(room, Vector3(-10.5, 1.3, 16.8), Vector3(9.6, 1.2, 4.4), [Color("cdb58a"), Color("8f7d62")], t[0], t[1], 7.0, 0.0)
		p.direction = Vector3(1, 0.1, 0.1)  # o vento leva a poeira para a direita
		p.spread = 20.0
		p.initial_velocity_min = float(t[2]) * 0.6
		p.initial_velocity_max = t[2]
