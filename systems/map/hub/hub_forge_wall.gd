extends "res://entities/vendors/sculpt.gd"
## O alto da forja: um paredão de basalto atrás do ferreiro, com a fornalha acesa,
## a cabeça de pedra que cospe a lava, chaminés, engrenagens e as armas prontas,
## grandes como ele, penduradas numa viga. raise() monta tudo em `r` (o centro da
## forja) e devolve o que é sólido: [posição, raio].

const ROCK := [Color("2a2530"), Color("382f3a"), Color("1c1822"), Color("443740")]
const EMBER := Color("ff7a1f")
const HOT := Color("ffc04a")
const STEEL := Color("666c84")
const STEEL_LIGHT := Color("a3adc8")
const RUST := Color("7a3a24")
## Onde a lava cai, e a altura da boca de onde ela sai.
const FALL_X := 2.3
const MOUTH_Y := 4.3
## Viga das armas: altura e pontas.
const BEAM_Y := 6.7
const BEAM := Vector2(-3.5, 0.9)
const FURNACE := Vector3(-2.0, 0, -3.55)

var _rng := RandomNumberGenerator.new()


func raise(r: Node3D) -> Array:
	_rng.seed = 31
	var solid := _cliff(r)
	_furnace(r)
	_head(r)
	_arms(r)
	_machines(r)
	glow_light(r, Vector3(-2.0, 2.3, -2.3), Color("ff7a2a"), 2.6, 5.0)
	glow_light(r, Vector3(-2.2, 6.0, -1.6), Color("ff8a3a"), 2.7, 5.6)
	glow_light(r, Vector3(FALL_X, 4.9, -1.5), Color("ff6a22"), 2.6, 4.6)
	glow_light(r, Vector3(-5.0, 3.6, -0.6), Color("ff8a3a"), 1.9, 4.6)
	sparkles(r, Vector3(-1.6, 4.2, -2.4), Vector3(3.2, 1.8, 0.4), [Color("ffb03a"), Color("ff6a1f")], 34, 0.06, 4.0, 0.8)
	return solid


## Colunas de basalto em volta da poça, da esquerda até perto do portão.
func _cliff(r: Node3D) -> Array:
	var solid := []
	var count := 74
	for i in count:
		var k := float(i) / (count - 1)
		var a := deg_to_rad(lerpf(182.0, 316.0, k))
		var deep := 0.42 * (i % 2)
		var at := Vector3(cos(a) * (5.6 + deep), 0, 0.8 + sin(a) * (5.25 + deep))
		var high := 7.7 + 0.8 * sin(i * 2.7) + 0.5 * sin(i * 1.3)
		high *= lerpf(0.26, 1.0, smoothstep(0.0, 0.24, k)) * lerpf(1.0, 0.55, smoothstep(0.8, 1.0, k))
		var col: Color = ROCK[(i * 7) % 4]
		_tube(r, [at, at + Vector3(0.03, high, 0)], [0.31, 0.27], col, 6)
		_tube(r, [at + Vector3(0.03, high, 0), at + Vector3(0.03, high + 0.05, 0)], [0.24, 0.22], col.lightened(0.12), 6)
		# quebras na pedra e, em algumas, brasa correndo na fenda
		for n in 3:
			var y := _rng.randf_range(0.8, high - 0.4)
			_tube(r, [at + Vector3(0.02, y, 0), at + Vector3(0.02, y + 0.05, 0)], [0.305, 0.305], INK, 6)
		if i % 6 == 3:
			var y := _rng.randf_range(2.6, high - 2.0)
			var face := at + Vector3(-cos(a), 0, -sin(a)) * 0.29
			_tube(r, [face + Vector3(-0.04, y, 0), face + Vector3(0.07, y + 0.5, 0), face + Vector3(-0.05, y + 0.9, 0), face + Vector3(0.05, y + 1.5, 0)],
					[0.02, 0.05, 0.035, 0.01], EMBER, 4, 1.5)
		if i % 3 == 0:
			solid.append([at, 0.42])
	return solid


## Boca de fornalha atrás do ferreiro, com grade e carvão aceso.
func _furnace(r: Node3D) -> void:
	var f := _joint(r, FURNACE)
	_crate(f, Vector3(3.3, 3.5, 0.5), Vector3(0, 1.75, -0.3), INK)
	# fundo em brasa, mais claro embaixo
	for t: Array in [[2.1, 0.75, 0.75, "ffd060", 1.7], [2.1, 0.8, 1.45, "ff8a24", 1.6], [1.9, 0.6, 2.1, "d8420e", 1.3], [1.3, 0.35, 2.55, "8a1e08", 1.0]]:
		_crate(f, Vector3(t[0], t[1], 0.08), Vector3(0, t[2], -0.02), Color(t[3]), Vector3.ZERO, t[4])
	for i in 9:
		_ball(f, Vector3(-0.95 + i * 0.24, 0.55 + 0.13 * (i % 3), 0.08), 0.17, ROCK[i % 4] if i % 3 else EMBER, Vector3(1.2, 0.8, 0.7), 0.0 if i % 3 else 1.4)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			_crate(f, Vector3(0.44 + 0.08 * (k % 2), 0.44, 0.5), Vector3(1.28 * s, 0.24 + k * 0.46, 0.05), ROCK[1] if k % 2 else ROCK[3].lightened(0.08))
	for i in 7:  # arco
		var a := PI * (i + 0.5) / 7.0
		_crate(f, Vector3(0.58, 0.44, 0.54), Vector3(cos(a) * 1.28, 2.3 + sin(a) * 0.95, 0.05), ROCK[1] if i % 2 else ROCK[3].lightened(0.08), Vector3(0, 0, rad_to_deg(a) - 90.0))
	for i in 5:
		_tube(f, [Vector3(-0.84 + i * 0.42, 0.3, 0.16), Vector3(-0.84 + i * 0.42, 2.9, 0.16)], [0.045, 0.04], INK, 5)
	for y: float in [1.1, 2.0]:
		_crate(f, Vector3(2.2, 0.08, 0.08), Vector3(0, y, 0.18), INK)
	# prateleira de ferro em cima, com lingotes, elmo e potes de brasa
	_crate(f, Vector3(4.1, 0.14, 0.8), Vector3(0, 3.62, 0.1), IRON)
	_crate(f, Vector3(4.1, 0.05, 0.05), Vector3(0, 3.7, 0.5), IRON_LIGHT)
	for i in 6:
		_crate(f, Vector3(0.4, 0.13, 0.2), Vector3(-1.62 + (i % 3) * 0.44 + 0.22 * int(i / 3), 3.77 + 0.14 * int(i / 3), 0.2), BRASS if i % 2 else STEEL, Vector3(0, 6.0 * (i % 3 - 1), 0))
	for t: Array in [[0.05, 0.2], [1.5, 0.17]]:
		_tube(f, [Vector3(t[0], 3.7, 0.15), Vector3(t[0], 3.95, 0.15)], [t[1], float(t[1]) * 1.35], IRON_LIGHT, 8)
		_tube(f, [Vector3(t[0], 3.95, 0.15), Vector3(t[0], 3.98, 0.15)], [float(t[1]) * 1.15, float(t[1]) * 1.05], HOT, 8, 1.6)
		_flame(f, Vector3(t[0], 4.3, 0.17), Vector2(0.42, 0.7))
	_ball(f, Vector3(0.8, 3.95, 0.15), 0.27, STEEL, Vector3(1, 1.1, 1))
	_crate(f, Vector3(0.36, 0.06, 0.06), Vector3(0.8, 3.95, 0.41), INK)
	for s: float in [-1.0, 1.0]:
		_spike(f, Vector3(0.8 + 0.22 * s, 4.08, 0.15), Vector3(0.8 + 0.5 * s, 4.42, 0.18), 0.08, BONE)


## A cabeça de pedra no alto da queda: a lava sai da boca dela.
func _head(r: Node3D) -> void:
	var h := _joint(r, Vector3(FALL_X, MOUTH_Y, -3.35))
	var skin: Color = ROCK[3].lightened(0.1)
	var dark: Color = ROCK[1]
	_crate(h, Vector3(2.5, 1.5, 0.8), Vector3(0, 1.25, -0.25), dark)
	_crate(h, Vector3(1.75, 0.62, 0.3), Vector3(0, 0.12, 0.25), INK)
	_crate(h, Vector3(1.5, 0.3, 0.12), Vector3(0, -0.02, 0.4), HOT, Vector3.ZERO, 1.5)
	# faces, nariz e testa
	for s: float in [-1.0, 1.0]:
		_crate(h, Vector3(0.55, 1.5, 0.75), Vector3(1.05 * s, 0.55, 0.1), skin, Vector3(0, 0, 7.0 * s))
		_crate(h, Vector3(0.7, 0.5, 0.5), Vector3(0.72 * s, 0.72, 0.4), skin.lightened(0.06), Vector3(0, 0, -10.0 * s))
		_crate(h, Vector3(0.7, 0.36, 0.3), Vector3(0.55 * s, 1.1, 0.5), INK)
		_crate(h, Vector3(0.5, 0.2, 0.12), Vector3(0.55 * s, 1.06, 0.68), HOT, Vector3(0, 0, 14.0 * s), 1.9)
		_crate(h, Vector3(1.05, 0.34, 0.55), Vector3(0.6 * s, 1.52, 0.38), skin, Vector3(0, 0, 16.0 * s))
		# chifres de pedra
		_tube(h, [Vector3(1.05 * s, 1.8, 0.0), Vector3(1.75 * s, 2.0, 0.15), Vector3(1.95 * s, 2.7, 0.3), Vector3(1.6 * s, 3.25, 0.4)], [0.34, 0.28, 0.18, 0.02], dark.lightened(0.12), 7)
		for k in 2:  # dentes ao lado da lava
			_spike(h, Vector3((0.42 + k * 0.32) * s, 0.42, 0.45), Vector3((0.42 + k * 0.32) * s, -0.02 + 0.1 * k, 0.52), 0.13, BONE)
	_crate(h, Vector3(0.36, 0.7, 0.45), Vector3(0, 0.95, 0.5), skin.lightened(0.1))
	_crate(h, Vector3(2.1, 0.5, 0.7), Vector3(0, 1.95, 0.08), dark.lightened(0.05))
	# coroa de pontas com um aro de latão
	_crate(h, Vector3(2.2, 0.16, 0.76), Vector3(0, 2.2, 0.1), BRASS_DARK)
	for i in 5:
		_spike(h, Vector3(-0.8 + i * 0.4, 2.25, 0.12), Vector3(-0.8 + i * 0.4, 2.8 + 0.3 * (1.0 - absf(i - 2.0) * 0.5), 0.12), 0.17, IRON_LIGHT)


## As armas prontas, em correntes, na viga lá no alto.
func _arms(r: Node3D) -> void:
	var z := -2.95
	var mid := (BEAM.x + BEAM.y) * 0.5
	_crate(r, Vector3(BEAM.y - BEAM.x + 0.5, 0.24, 0.26), Vector3(mid, BEAM_Y, z), IRON)
	_crate(r, Vector3(BEAM.y - BEAM.x + 0.5, 0.05, 0.3), Vector3(mid, BEAM_Y + 0.14, z), IRON_LIGHT)
	for x: float in [BEAM.x, mid, BEAM.y]:
		_crate(r, Vector3(0.3, 0.42, 0.7), Vector3(x, BEAM_Y, z - 0.15), RUST)
	var i := 0
	for x: float in [-3.4, -2.45, -1.35, -0.25, 0.75]:
		var drop: float = [0.55, 0.35, 0.6, 0.3, 0.5][i]
		_chain(r, Vector3(x, BEAM_Y - 0.1, z + 0.12), Vector3(x, BEAM_Y - drop, z + 0.16), IRON_LIGHT)
		var item := _joint(r, Vector3(x, BEAM_Y - drop, z + 0.18))
		item.rotation_degrees.z = [3.0, -4.0, 2.0, 5.0, -3.0][i]
		item.scale = Vector3.ONE * 0.9
		call(["_sword", "_axe", "_shield", "_hammer", "_cleaver"][i], item)
		i += 1


# As armas pendem de y = 0 para baixo.

func _sword(w: Node3D) -> void:
	_ball(w, Vector3(0, -0.06, 0), 0.1, BRASS)
	_tube(w, [Vector3(0, -0.1, 0), Vector3(0, -0.5, 0)], [0.055, 0.055], RUST, 6)
	_crate(w, Vector3(0.72, 0.13, 0.14), Vector3(0, -0.54, 0), BRASS)
	_slab(w, [Vector2(-0.17, -0.6), Vector2(0.17, -0.6), Vector2(0.15, -1.9), Vector2(0, -2.25), Vector2(-0.15, -1.9)], 0.07, STEEL)
	_slab(w, [Vector2(-0.04, -0.6), Vector2(0.04, -0.6), Vector2(0.03, -1.85), Vector2(-0.03, -1.85)], 0.1, EMBER.darkened(0.1))
	_slab(w, [Vector2(-0.17, -0.6), Vector2(-0.12, -0.6), Vector2(-0.1, -1.9), Vector2(-0.15, -1.9)], 0.09, STEEL_LIGHT)


func _axe(w: Node3D) -> void:
	_tube(w, [Vector3(0, 0, 0), Vector3(0, -2.0, 0)], [0.055, 0.065], WOOD, 6)
	for y: float in [-0.25, -1.75]:
		_tube(w, [Vector3(0, y, 0), Vector3(0, y - 0.12, 0)], [0.085, 0.085], BRASS, 6)
	for s: float in [-1.0, 1.0]:
		_slab(w, [Vector2(0.03 * s, -0.55), Vector2(0.3 * s, -0.42), Vector2(0.52 * s, -0.2), Vector2(0.62 * s, -0.75), Vector2(0.5 * s, -1.3), Vector2(0.28 * s, -1.05), Vector2(0.03 * s, -0.95)], 0.1, STEEL)
		_slab(w, [Vector2(0.52 * s, -0.2), Vector2(0.62 * s, -0.75), Vector2(0.5 * s, -1.3), Vector2(0.5 * s, -0.75)], 0.13, STEEL_LIGHT)
	_ball(w, Vector3(0, -0.75, 0.05), 0.12, EMBER, Vector3.ONE, 1.2)


func _shield(w: Node3D) -> void:
	_ball(w, Vector3(0, -0.72, 0), 0.68, BRASS_DARK, Vector3(1, 1.05, 0.16))
	_ball(w, Vector3(0, -0.72, 0.03), 0.57, Color("6b2430"), Vector3(1, 1.05, 0.17))
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		_crate(w, Vector3(0.1, 0.52, 0.06), Vector3(cos(a) * 0.32, -0.72 + sin(a) * 0.33, 0.12), BRASS, Vector3(0, 0, rad_to_deg(a) - 90.0))
	_ball(w, Vector3(0, -0.72, 0.1), 0.2, BRASS, Vector3(1, 1, 0.7))
	_spike(w, Vector3(0, -0.72, 0.18), Vector3(0, -0.74, 0.5), 0.1, STEEL_LIGHT)


func _hammer(w: Node3D) -> void:
	_tube(w, [Vector3(0, 0, 0), Vector3(0, -1.5, 0)], [0.06, 0.07], WOOD, 6)
	_crate(w, Vector3(0.98, 0.56, 0.5), Vector3(0, -1.62, 0), IRON_LIGHT)
	for s: float in [-1.0, 1.0]:
		_crate(w, Vector3(0.16, 0.66, 0.6), Vector3(0.46 * s, -1.62, 0), STEEL)
	_crate(w, Vector3(0.18, 0.6, 0.54), Vector3(0, -1.62, 0), BRASS)
	_crate(w, Vector3(0.09, 0.32, 0.05), Vector3(0, -1.62, 0.28), HOT, Vector3(0, 0, 45), 1.4)


func _cleaver(w: Node3D) -> void:
	_tube(w, [Vector3(0, -0.02, 0), Vector3(0, -0.55, 0)], [0.05, 0.06], RUST, 6)
	_slab(w, [Vector2(-0.12, -0.55), Vector2(0.14, -0.55), Vector2(0.4, -0.85), Vector2(0.46, -1.7), Vector2(0.18, -2.05), Vector2(-0.16, -1.8)], 0.08, STEEL)
	_slab(w, [Vector2(0.14, -0.55), Vector2(0.4, -0.85), Vector2(0.46, -1.7), Vector2(0.18, -2.05), Vector2(0.33, -1.6), Vector2(0.28, -0.95)], 0.11, STEEL_LIGHT)
	_ball(w, Vector3(0.05, -1.6, 0), 0.09, INK, Vector3(1, 1, 0.8))


## Chaminés de ferro e engrenagens que movem o fole.
func _machines(r: Node3D) -> void:
	for t: Array in [[-5.35, -2.35, 8.6, 0.34], [0.95, -3.75, 9.0, 0.27]]:
		var at := Vector3(t[0], 0, t[1])
		var high: float = t[2]
		var wide: float = t[3]
		_tube(r, [at, at + Vector3(0, high, 0)], [wide, wide * 0.92], IRON, 9)
		_tube(r, [at + Vector3(0, high, 0), at + Vector3(0, high + 0.02, 0)], [wide * 0.7, wide * 0.6], EMBER, 9, 1.3)
		var y := 0.9
		while y < high:
			_tube(r, [at + Vector3(0, y, 0), at + Vector3(0, y + 0.13, 0)], [wide * 1.18, wide * 1.18], RUST, 9)
			y += 1.25
		for k in 3:  # respiros em brasa
			_crate(r, Vector3(wide * 0.8, 0.07, 0.06), at + Vector3(0, 4.3 + k * 0.17, wide * 0.97), EMBER, Vector3.ZERO, 1.6)
	for t: Array in [[Vector3(-4.1, 3.3, -1.85), 0.8, 10, BRASS_DARK], [Vector3(-4.75, 4.45, -1.05), 0.55, 8, IRON_LIGHT]]:
		_gear(r, t[0], t[1], t[2], t[3])


func _gear(r: Node3D, at: Vector3, radius: float, teeth: int, col: Color) -> void:
	var g := _joint(r, at)
	g.rotation_degrees.y = 42.0  # o paredão faz a curva ali
	var pts: Array = []
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4.0)
		pts.append(Vector2(cos(a), sin(a)) * radius * (1.0 if i % 4 < 2 else 0.8))
	_slab(g, pts, 0.2, col)
	_ball(g, Vector3(0, 0, 0.09), radius * 0.58, INK, Vector3(1, 1, 0.08))
	for i in 2:
		_crate(g, Vector3(radius * 1.2, radius * 0.2, 0.06), Vector3(0, 0, 0.14), col.lightened(0.12), Vector3(0, 0, 90.0 * i + 20.0))
	_ball(g, Vector3(0, 0, 0.18), radius * 0.2, IRON_LIGHT, Vector3(1, 1, 0.8))
