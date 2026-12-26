extends "res://entities/vendors/sculpt.gd"
## Os cinco vendedores do lobby, em 3D. Mesmo clima dos inimigos: ninguém tem
## um rosto humano à mostra. A silhueta e a cabeça dizem o que cada um vende.
##
##   var v := VendorModels.make(&"crupie")
##
## Frente em +Z, pés em y = 0. As juntas que se mexem ficam em
## get_meta("joints") e quem anima é o vendor.gd.

const KINDS: Array[StringName] = [&"penhorista", &"boticaria", &"ferreiro", &"crupie", &"escriba"]

var _j := {}


static func make(kind: StringName) -> Node3D:
	var b := new()
	var root := Node3D.new()
	root.name = String(kind).to_pascal_case()
	match kind:
		&"penhorista": b._pawnbroker(root)
		&"boticaria": b._apothecary(root)
		&"ferreiro": b._smith(root)
		&"crupie": b._dealer(root)
		&"escriba": b._scribe(root)
	merge(root)
	root.set_meta("joints", b._j)
	return root


func _part(parent: Node3D, id: String, pos: Vector3) -> Node3D:
	var n := _joint(parent, pos)
	n.name = id
	_j[id] = n
	return n


## Mão ossuda: palma e dedos compridos abertos na direção `dir`.
func _hand(parent: Node3D, at: Vector3, dir: Vector3, col: Color, reach := 0.2) -> void:
	_ball(parent, at, 0.062, col)
	var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT
	for i in 4:
		var k := (i - 1.5) / 1.5
		var mid := at + dir * reach * 0.55 + side * k * 0.075
		_tube(parent, [at, mid, mid + dir * reach * 0.5 + Vector3.DOWN * 0.035], [0.026, 0.02, 0.008], col, 5)


# ---------------------------------------------------------------- penhorista
# Loja. Alto e curvado, com um armário inteiro nas costas. O rosto some atrás
# de fios de moedas; numa mão a balança pesa uma alma, a outra fica pedindo.

func _pawnbroker(r: Node3D) -> void:
	var coat := Color("36474a")
	var dark := Color("141a20")
	var skin := Color("9c927c")
	_shadow(r, Vector2(1.9, 1.35))
	var body := _part(r, "body", Vector3.ZERO)
	_lathe(body, [[0.0, 0.56, 0.46], [0.35, 0.43, 0.36], [0.95, 0.31, 0.27, 0.02], [1.4, 0.36, 0.27, 0.08],
			[1.72, 0.3, 0.23, 0.17], [1.86, 0.14, 0.13, 0.26]], coat, dark, 20, 7, 0.13)
	# abas do casaco abertas, forro vermelho
	_slab(body, [Vector2(-0.1, 1.25), Vector2(0.1, 1.25), Vector2(0.17, 0.12), Vector2(0.05, 0.02), Vector2(-0.15, 0.1)],
			0.03, Color("6b2420"), Vector3(0, 0, 0.36))
	for i in 5:
		_ball(body, Vector3(0.0, 0.42 + i * 0.18, 0.4), 0.032, BRASS, Vector3.ONE, 0.15)
	# xale remendado nos ombros
	_lathe(body, [[1.36, 0.46, 0.38, 0.08], [1.62, 0.4, 0.33, 0.12], [1.84, 0.2, 0.18, 0.22]],
			Color("6a2a3a"), Color("341420"), 16, 8, 0.1)
	# cinto de coisas penhoradas: relógios, chaves, um olho de vidro
	_tube(body, [Vector3(-0.33, 0.93, 0.06), Vector3(0, 0.86, 0.36), Vector3(0.33, 0.93, 0.06)], [0.035, 0.035, 0.035], BRASS_DARK)
	for t: Array in [[-0.24, 0.24, BRASS], [-0.12, 0.33, BONE], [0.13, 0.33, Color("7fb4c8")], [0.25, 0.23, BRASS]]:
		_chain(body, Vector3(t[0], 0.88, t[1]), Vector3(t[0], 0.72, t[1] + 0.05), IRON)
		_ball(body, Vector3(t[0], 0.66, t[1] + 0.06), 0.06, t[2], Vector3(1, 1, 0.6), 0.1)

	# o armário
	var pack := _part(body, "pack", Vector3(0, 0.95, -0.44))
	_crate(pack, Vector3(1.36, 1.5, 0.42), Vector3(0, 0.55, 0), WOOD_DARK)
	_crate(pack, Vector3(1.5, 0.09, 0.52), Vector3(0, 1.32, 0), WOOD)
	_crate(pack, Vector3(1.5, 0.09, 0.52), Vector3(0, -0.2, 0), WOOD)
	for x: float in [-0.68, 0.68]:
		_crate(pack, Vector3(0.09, 1.5, 0.48), Vector3(x, 0.56, 0.02), WOOD)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var at := Vector3(0.49 * s, 0.02 + i * 0.32, 0.23)
			_crate(pack, Vector3(0.3, 0.26, 0.07), at, WOOD if i % 2 == 0 else Color("6e4a2c"), Vector3(0, 0, 3.0 * s * (i % 2)))
			_ball(pack, at + Vector3(0, 0, 0.06), 0.034, BRASS, Vector3.ONE, 0.25)
	# uma gaveta aberta com uma alma presa
	_crate(pack, Vector3(0.32, 0.2, 0.26), Vector3(0.5, 0.68, 0.33), Color("6e4a2c"))
	_ball(pack, Vector3(0.5, 0.8, 0.35), 0.085, Color("a78bff"), Vector3(1, 1.2, 1), 1.6)
	# tralha em cima: gaiola, crânio, rolo, baú
	for i in 6:
		var a := TAU * i / 6.0
		_tube(pack, [Vector3(-0.42 + cos(a) * 0.16, 1.36, sin(a) * 0.16), Vector3(-0.42 + cos(a) * 0.15, 1.6, sin(a) * 0.15),
				Vector3(-0.42, 1.78, 0)], [0.014, 0.014, 0.014], BRASS, 4)
	_ball(pack, Vector3(-0.42, 1.47, 0), 0.07, Color("7be0ff"), Vector3.ONE, 1.4)
	_ball(pack, Vector3(0.05, 1.47, 0.05), 0.12, BONE, Vector3(1, 0.95, 1.1))
	for x: float in [0.0, 0.1]:
		_ball(pack, Vector3(x, 1.49, 0.16), 0.032, INK)
	_crate(pack, Vector3(0.36, 0.2, 0.28), Vector3(0.45, 1.46, 0), Color("6b2420"), Vector3(0, 14, 0))
	_crate(pack, Vector3(0.38, 0.05, 0.3), Vector3(0.45, 1.5, 0), BRASS, Vector3(0, 14, 0))
	_tube(pack, [Vector3(-0.2, 1.4, -0.12), Vector3(0.3, 1.64, -0.14)], [0.06, 0.06], Color("a99a78"))
	# lanterna pendurada na ponta de um gancho
	_tube(pack, [Vector3(0.66, 1.3, 0.1), Vector3(0.84, 1.72, 0.2), Vector3(1.0, 1.66, 0.34)], [0.035, 0.03, 0.018], IRON)
	var lamp := _part(pack, "lamp", Vector3(1.0, 1.64, 0.34))
	_chain(lamp, Vector3.ZERO, Vector3(0, -0.16, 0), IRON)
	_crate(lamp, Vector3(0.2, 0.04, 0.2), Vector3(0, -0.19, 0), BRASS_DARK)
	_crate(lamp, Vector3(0.13, 0.2, 0.13), Vector3(0, -0.31, 0), Color("ffb347"), Vector3.ZERO, 1.7)
	_crate(lamp, Vector3(0.2, 0.04, 0.2), Vector3(0, -0.43, 0), BRASS_DARK)
	glow_light(lamp, Vector3(0, -0.3, 0.35), Color("ffb060"), 2.2, 5.5)

	# cabeça: chapéu largo e a cortina de moedas
	var head := _part(body, "head", Vector3(0, 1.88, 0.32))
	head.rotation_degrees.x = -24.0
	_tube(body, [Vector3(0, 1.72, 0.2), Vector3(0, 1.94, 0.33)], [0.09, 0.07], skin)
	_ball(head, Vector3(0, 0.1, 0.02), 0.17, INK, Vector3(1, 1.15, 1))
	_lathe(head, [[0.24, 0.42, 0.36, -0.06], [0.275, 0.41, 0.35, -0.06], [0.3, 0.2, 0.18, -0.06], [0.52, 0.17, 0.15, -0.08], [0.62, 0.1, 0.09, -0.12],
			[0.7, 0.0, 0.0, -0.18]], Color("2b2233"), Color("17101d"), 16, 5, 0.07)
	_lathe(head, [[0.31, 0.212, 0.195, -0.06], [0.38, 0.2, 0.185, -0.06]], BRASS, BRASS_DARK, 14)
	var coins := _part(head, "coins", Vector3(0, 0.24, 0.02))
	for i in 9:
		var a := lerpf(-1.25, 1.25, i / 8.0)
		var at := Vector3(sin(a) * 0.27, 0, cos(a) * 0.27)
		var count := 6 - absi(i - 4) / 2
		for k in count:
			_crate(coins, Vector3(0.062, 0.062, 0.022), at + Vector3(0, -0.05 - k * 0.075, 0), Color("a8752a") if (i + k) % 2 == 0 else Color("ffd873"),
					Vector3(0, rad_to_deg(a), 45.0), 0.42)

	# braço da balança
	var left := _part(body, "arm_l", Vector3(-0.36, 1.58, 0.14))
	var grip := Vector3(-0.3, -0.18, 0.52)
	_tube(left, [Vector3.ZERO, Vector3(-0.3, -0.36, 0.2)], [0.13, 0.11], coat)
	_tube(left, [Vector3(-0.3, -0.36, 0.2), grip], [0.12, 0.09], coat)
	_hand(left, grip + Vector3(0, 0.02, 0.05), Vector3(0, 0.4, 0.9).normalized(), skin, 0.1)
	var scale := _part(left, "scale", grip + Vector3(0, 0.1, 0.1))
	_tube(scale, [Vector3(0, -0.1, 0), Vector3(0, 0.36, 0)], [0.022, 0.018], BRASS)
	_tube(scale, [Vector3(-0.32, 0.3, 0), Vector3(0, 0.36, 0), Vector3(0.32, 0.38, 0)], [0.018, 0.026, 0.018], BRASS)
	for s: float in [-1.0, 1.0]:
		var top := Vector3(0.32 * s, 0.34 + 0.04 * s, 0)
		var pan := top + Vector3(0, -0.34, 0)
		for dx: float in [-0.11, 0.11]:
			_tube(scale, [top, pan + Vector3(dx, 0, 0)], [0.008, 0.008], BRASS_DARK, 3)
		_lathe(scale, [[pan.y - 0.04, 0.06, 0.06], [pan.y, 0.14, 0.14], [pan.y + 0.015, 0.14, 0.14]], BRASS, BRASS_DARK, 10)
		var last := scale.get_child(scale.get_child_count() - 1) as Node3D
		last.position.x = pan.x
		if s < 0.0:
			_ball(scale, pan + Vector3(0, 0.09, 0), 0.08, Color("a78bff"), Vector3(1, 1.25, 1), 1.7)
		else:
			for c: Vector3 in [Vector3(-0.04, 0.03, 0.02), Vector3(0.05, 0.03, 0), Vector3(0, 0.07, 0.02)]:
				_ball(scale, pan + c, 0.045, Color("e0b85a"), Vector3(1, 0.6, 1), 0.3)
	# braço que pede
	var right := _part(body, "arm_r", Vector3(0.36, 1.56, 0.14))
	var palm := Vector3(0.16, -0.52, 0.56)
	_tube(right, [Vector3.ZERO, Vector3(0.24, -0.46, 0.14)], [0.13, 0.11], coat)
	_tube(right, [Vector3(0.24, -0.46, 0.14), palm], [0.12, 0.09], coat)
	_hand(right, palm + Vector3(0, 0, 0.06), Vector3(0, 0.12, 1).normalized(), skin, 0.26)


# ---------------------------------------------------------------- boticária
# Poções. No lugar da cabeça há uma redoma de vidro com uma chama roxa: o que
# sobrou dela. Nas mãos, um frasco com o mesmo fogo.

func _apothecary(r: Node3D) -> void:
	var robe := Color("3b2f3f")
	var dark := Color("17111c")
	var cape := Color("5b4c70")
	_shadow(r, Vector2(1.35, 1.1))
	var body := _part(r, "body", Vector3.ZERO)
	_lathe(body, [[0.0, 0.5, 0.44], [0.3, 0.4, 0.36], [0.85, 0.24, 0.21], [1.1, 0.25, 0.2], [1.38, 0.29, 0.2],
			[1.52, 0.14, 0.13]], robe, dark, 20, 8, 0.12)
	# manto cor de ferrugem, aberto na frente
	for s: float in [-1.0, 1.0]:
		_slab(body, [Vector2(0.1 * s, 1.44), Vector2(0.33 * s, 1.38), Vector2(0.6 * s, 0.05), Vector2(0.42 * s, 0.0),
				Vector2(0.3 * s, 0.1), Vector2(0.2 * s, 0.02)], 0.05, cape, Vector3(0, 0, 0.2))
		_slab(body, [Vector2(0.2 * s, 1.3), Vector2(0.24 * s, 1.3), Vector2(0.34 * s, 0.06), Vector2(0.27 * s, 0.08)], 0.07,
				BRASS_DARK, Vector3(0, 0, 0.2))
	_lathe(body, [[0.0, 0.62, 0.4, -0.12], [0.7, 0.45, 0.3, -0.1], [1.4, 0.33, 0.21, -0.05]], cape.darkened(0.2), dark, 16, 6, 0.1)
	# avental manchado e cinto de frascos
	_slab(body, [Vector2(-0.16, 0.98), Vector2(0.16, 0.98), Vector2(0.2, 0.3), Vector2(0.06, 0.2), Vector2(-0.05, 0.28),
			Vector2(-0.2, 0.22)], 0.03, Color("8a7f6c"), Vector3(0, 0, 0.33))
	_crate(body, Vector3(0.12, 0.16, 0.04), Vector3(0.05, 0.55, 0.335), Color("5c2f6e"), Vector3(0, 0, 12))
	_tube(body, [Vector3(-0.27, 0.93, 0.05), Vector3(0, 0.88, 0.35), Vector3(0.27, 0.93, 0.05)], [0.035, 0.035, 0.035], BRASS_DARK)
	for v: Array in [[-0.2, Color("4be08a")], [-0.08, Color("ff5a4a")], [0.08, Color("5ab8ff")], [0.2, Color("ffcf4a")]]:
		var at := Vector3(v[0], 0.8, 0.37 - absf(v[0]) * 0.55)
		_ball(body, at, 0.058, v[1], Vector3(1, 1.15, 1), 0.75)
		_crate(body, Vector3(0.035, 0.05, 0.035), at + Vector3(0, 0.085, 0), BONE)
	# gola de pele
	for i in 12:
		var a := TAU * i / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		_spike(body, out * Vector3(0.14, 0, 0.12) + Vector3(0, 1.5, 0), out * Vector3(0.36, 0, 0.3) + Vector3(0, 1.4 + 0.05 * (i % 2), 0),
				0.085, Color("cfc6b4") if i % 2 == 0 else Color("8f8676"))

	# a redoma
	var head := _part(body, "head", Vector3(0, 1.55, 0.02))
	_lathe(head, [[-0.04, 0.19, 0.19], [0.05, 0.22, 0.22], [0.08, 0.2, 0.2]], BRASS, BRASS_DARK, 14)
	_ball(head, Vector3(0, 0.13, 0), 0.1, Color("3a1f66"), Vector3(1.3, 0.6, 1.3), 0.6)
	var soul := _part(head, "soul", Vector3(0, 0.33, 0))
	_flame(soul, Vector3.ZERO, Vector2(0.36, 0.5), [Color("5a22d8"), Color("a35cff"), Color("f0d8ff")], 2.0)
	for e: float in [-0.055, 0.055]:  # dois vazios que parecem olhos
		var eye := _flame(soul, Vector3(e, 0.0, 0.16), Vector2(0.06, 0.09), [INK, INK, INK], 1.0)
		eye.sorting_offset = 1.0
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		_tube(head, [out * 0.2 + Vector3(0, 0.06, 0), out * 0.245 + Vector3(0, 0.26, 0), out * 0.2 + Vector3(0, 0.47, 0),
				Vector3(0, 0.6, 0)], [0.013, 0.012, 0.012, 0.014], Color("a9c4e8") if i % 2 == 0 else Color("6f86b8"), 4, 0.25)
	_ball(head, Vector3(0, 0.62, 0), 0.05, BRASS)
	_tube(head, [Vector3(0, 0.62, 0), Vector3(0, 0.74, 0)], [0.03, 0.012], BRASS)
	# capuz de cobre atrás do vidro
	_lathe(head, [[-0.08, 0.27, 0.16, -0.17], [0.25, 0.3, 0.17, -0.19], [0.5, 0.24, 0.13, -0.17], [0.66, 0.1, 0.08, -0.12]],
			Color("3f8a78"), Color("1c4440"), 14, 6, 0.08)
	glow_light(head, Vector3(0, 0.35, 0.45), Color("a060ff"), 1.7, 4.0)

	# braços juntos, segurando o frasco
	for s: float in [-1.0, 1.0]:
		_tube(body, [Vector3(0.28 * s, 1.34, 0.04), Vector3(0.36 * s, 1.04, 0.24), Vector3(0.14 * s, 1.06, 0.46)],
				[0.1, 0.11, 0.09], robe.lightened(0.08))
		_tube(body, [Vector3(0.16 * s, 1.06, 0.44), Vector3(0.09 * s, 1.07, 0.5)], [0.05, 0.05], Color("b9a88c"))
	var flask := _part(body, "flask", Vector3(0, 1.1, 0.54))
	_ball(flask, Vector3(0, 0.02, 0), 0.13, Color("7a3cf0"), Vector3(1.1, 0.85, 1.1), 1.5)
	_tube(flask, [Vector3(0, 0.08, 0), Vector3(0, 0.24, 0)], [0.05, 0.04], Color("a9c4e8"), 6, 0.3)
	_lathe(flask, [[-0.1, 0.1, 0.1], [-0.05, 0.14, 0.14]], BONE, BONE, 10)
	_flame(flask, Vector3(0, 0.42, 0), Vector2(0.24, 0.42), [Color("4a2cff"), Color("a35cff"), Color("e8d0ff")], 2.0)


# ---------------------------------------------------------------- ferreiro
# Upar as coisas. Um colosso de escória, preso até a cintura na lava e
# acorrentado à parede. Balde de ferro na cabeça, chaminés nas costas.

func _smith(r: Node3D) -> void:
	var slag := Color("4d4c62")
	var dark := Color("1b1826")
	var hot := Color("ff7a1f")
	var rust := Color("7a3f24")
	var body := _part(r, "body", Vector3.ZERO)
	# tronco de pedra rachada
	_blob(body, func(d: Vector3) -> Array:
		var k := 1.0 + 0.1 * _noise(d, 3.0)
		var wide := 0.72 + 0.3 * maxf(0.0, d.y)
		var p := Vector3(d.x * 1.12 * wide, 0.72 + d.y * 0.98, d.z * 0.68) * Vector3(k, 1, k)
		return [p, 1 if _noise(d * 1.4, 7.0) > 0.42 else 0], [slag, dark], 11, 18)
	# veias de lava
	for v: Array in [[Vector3(-0.55, 0.2, 0.52), Vector3(-0.35, 0.55, 0.66), Vector3(-0.5, 0.95, 0.6)],
			[Vector3(0.6, 0.15, 0.48), Vector3(0.42, 0.5, 0.64), Vector3(0.62, 0.9, 0.55), Vector3(0.45, 1.25, 0.5)],
			[Vector3(-0.2, 1.3, 0.55), Vector3(-0.5, 1.4, 0.42), Vector3(-0.8, 1.32, 0.25)]]:
		var radii := []
		for i in v.size():
			radii.append(0.035 if i > 0 and i < v.size() - 1 else 0.012)
		_tube(body, v, radii, hot, 5, 1.7)
	# porta de fornalha no peito
	_crate(body, Vector3(0.6, 0.56, 0.16), Vector3(0, 0.95, 0.66), rust)
	_crate(body, Vector3(0.44, 0.4, 0.12), Vector3(0, 0.95, 0.71), Color("ffae3a"), Vector3.ZERO, 1.9)
	for i in 4:
		_crate(body, Vector3(0.05, 0.44, 0.1), Vector3(-0.18 + i * 0.12, 0.95, 0.76), INK)
	for p: Vector2 in [Vector2(-0.26, 0.24), Vector2(0.26, 0.24), Vector2(-0.26, -0.24), Vector2(0.26, -0.24)]:
		_ball(body, Vector3(p.x, 0.95 + p.y, 0.75), 0.04, IRON_LIGHT)
	# chaminés
	for s: Array in [[-0.42, 0.62], [0.3, 0.85]]:
		var top := Vector3(float(s[0]) * 1.25, 1.55 + float(s[1]), -0.5)
		_tube(body, [Vector3(s[0], 1.35, -0.35), top], [0.17, 0.13], IRON, 8)
		_tube(body, [top - Vector3(0, 0.08, 0), top + Vector3(0, 0.04, 0)], [0.18, 0.18], rust, 8)
		_flame(body, top + Vector3(0, 0.2, 0), Vector2(0.3, 0.45))
	# ombreiras de bigorna
	for s: float in [-1.0, 1.0]:
		_blob(body, func(d: Vector3) -> Array:
			return [Vector3(0.98 * s, 1.36, 0.05) + d * Vector3(0.36, 0.3, 0.36) * (1.0 + 0.12 * _noise(d, 5.0 + s)), 0],
			[IRON], 7, 10)
		_spike(body, Vector3(1.0 * s, 1.55, 0.05), Vector3(1.2 * s, 1.98, 0.0), 0.11, rust)
		_spike(body, Vector3(1.18 * s, 1.45, 0.1), Vector3(1.52 * s, 1.66, 0.08), 0.09, rust)

	# balde na cabeça, com a fresta acesa
	var head := _part(body, "head", Vector3(0, 1.72, 0.26))
	_lathe(head, [[-0.12, 0.29, 0.29], [0.02, 0.32, 0.32], [0.38, 0.27, 0.27], [0.44, 0.2, 0.2]], IRON_LIGHT, IRON, 8, 4, 0.03)
	_crate(head, Vector3(0.5, 0.085, 0.12), Vector3(0, 0.17, 0.26), INK)
	_crate(head, Vector3(0.42, 0.05, 0.14), Vector3(0, 0.17, 0.27), Color("ffb84a"), Vector3.ZERO, 2.4)
	for i in 4:
		_crate(head, Vector3(0.028, 0.16, 0.05), Vector3(-0.12 + i * 0.08, 0.0, 0.32), INK)
	_crate(head, Vector3(0.06, 0.5, 0.06), Vector3(0, 0.24, 0.3), rust)
	for s: float in [-1.0, 1.0]:
		_tube(head, [Vector3(0.26 * s, 0.28, 0), Vector3(0.52 * s, 0.38, 0.02), Vector3(0.6 * s, 0.66, 0.1)],
				[0.085, 0.07, 0.0], BONE.darkened(0.25))

	# braço do martelo (junta no ombro)
	var right := _part(body, "arm_r", Vector3(1.02, 1.28, 0.1))
	_tube(right, [Vector3.ZERO, Vector3(0.18, -0.42, 0.3)], [0.24, 0.2], slag, 8)
	_tube(right, [Vector3(0.18, -0.42, 0.3), Vector3(-0.06, -0.42, 0.86)], [0.2, 0.24], dark.lightened(0.12), 8)
	_tube(right, [Vector3(0.12, -0.42, 0.42), Vector3(-0.0, -0.42, 0.74)], [0.225, 0.255], rust, 8)
	_ball(right, Vector3(-0.08, -0.4, 0.95), 0.2, slag)
	var hammer := _part(right, "hammer", Vector3(-0.08, -0.38, 0.98))
	_tube(hammer, [Vector3(0.0, -0.25, 0), Vector3(-0.08, 0.86, 0.05)], [0.055, 0.05], WOOD)
	_crate(hammer, Vector3(0.7, 0.36, 0.36), Vector3(-0.09, 0.92, 0.06), IRON_LIGHT)
	for s: float in [-1.0, 1.0]:
		_crate(hammer, Vector3(0.08, 0.42, 0.42), Vector3(-0.09 + 0.34 * s, 0.92, 0.06), IRON)
	_crate(hammer, Vector3(0.2, 0.38, 0.38), Vector3(-0.09, 0.92, 0.06), rust)
	# braço que segura a tenaz
	var left := _part(body, "arm_l", Vector3(-1.02, 1.28, 0.1))
	_tube(left, [Vector3.ZERO, Vector3(-0.12, -0.5, 0.42)], [0.24, 0.2], slag, 8)
	_tube(left, [Vector3(-0.12, -0.5, 0.42), Vector3(0.3, -0.62, 1.0)], [0.2, 0.22], dark.lightened(0.12), 8)
	_ball(left, Vector3(0.34, -0.62, 1.06), 0.19, slag)
	_tube(left, [Vector3(0.2, -0.62, 1.05), Vector3(0.95, -0.54, 1.32)], [0.035, 0.028], IRON_LIGHT)
	_tube(left, [Vector3(0.22, -0.54, 1.12), Vector3(0.95, -0.5, 1.36)], [0.035, 0.028], IRON_LIGHT)
	# correntes até a parede
	for s: float in [-1.0, 1.0]:
		var from := Vector3(1.05 * s, 0.9, -0.1)
		_tube(body, [from + Vector3(-0.1 * s, 0.06, 0.2), from + Vector3(0.05 * s, 0.0, -0.1)], [0.28, 0.28], IRON, 8)
		for i in 9:
			var a := from.lerp(Vector3(2.1 * s, 1.5, -1.7), i / 8.0) + Vector3(0, -0.3 * sin(PI * i / 8.0), 0)
			_crate(body, Vector3(0.17, 0.09, 0.09) if i % 2 == 0 else Vector3(0.08, 0.16, 0.16), a, IRON_LIGHT if i % 2 == 0 else IRON,
					Vector3(0, 40.0 * s, 20.0 * s))
	glow_light(body, Vector3(0, 1.1, 1.5), Color("ff8a3a"), 2.4, 5.0)


# ---------------------------------------------------------------- crupiê
# Aposta. Colete listrado, quatro braços e uma caça-níquel no lugar do rosto.

func _dealer(r: Node3D) -> void:
	var coat := Color("2f2438")
	var dark := Color("130d1a")
	var red := Color("8e2230")
	var glove := Color("e6dfcc")
	_shadow(r, Vector2(1.2, 0.95))
	var body := _part(r, "body", Vector3.ZERO)
	# calça e casaca de cauda
	for s: float in [-1.0, 1.0]:
		_tube(body, [Vector3(0.11 * s, 0.04, 0.02), Vector3(0.12 * s, 0.45, 0.04), Vector3(0.09 * s, 0.85, 0)], [0.075, 0.08, 0.11], dark)
		_ball(body, Vector3(0.12 * s, 0.05, 0.09), 0.09, INK, Vector3(0.9, 0.6, 1.6))
		_slab(body, [Vector2(0.03 * s, 0.95), Vector2(0.27 * s, 0.95), Vector2(0.36 * s, 0.22), Vector2(0.2 * s, 0.1)], 0.05,
				coat, Vector3(0, 0, -0.16))
	_lathe(body, [[0.78, 0.21, 0.17], [0.98, 0.18, 0.15], [1.3, 0.27, 0.19], [1.48, 0.3, 0.19], [1.6, 0.12, 0.11]], coat, dark, 16)
	# colete listrado, camisa e gravata
	_slab(body, [Vector2(-0.15, 1.42), Vector2(0.15, 1.42), Vector2(0.13, 0.86), Vector2(0.0, 0.76), Vector2(-0.13, 0.86)], 0.06,
			red, Vector3(0, 0, 0.17))
	for x: float in [-0.095, 0.095]:
		_crate(body, Vector3(0.024, 0.5, 0.07), Vector3(x, 1.12, 0.172), Color("d8a04a"))
	_slab(body, [Vector2(-0.09, 1.52), Vector2(0.09, 1.52), Vector2(0.0, 1.22)], 0.09, glove, Vector3(0, 0, 0.17))
	for s: float in [-1.0, 1.0]:
		_slab(body, [Vector2(0.0, 1.46), Vector2(0.12 * s, 1.52), Vector2(0.12 * s, 1.4)], 0.07, Color("d8323a"), Vector3(0, 0, 0.23))
	for y: float in [0.92, 1.06]:
		_ball(body, Vector3(0, y, 0.215), 0.024, BRASS, Vector3.ONE, 0.3)

	# a caça-níquel
	var head := _part(body, "head", Vector3(0, 1.68, 0.03))
	head.rotation_degrees.x = -26.0
	head.scale = Vector3.ONE * 1.16
	_tube(body, [Vector3(0, 1.52, 0), Vector3(0, 1.72, 0.02)], [0.08, 0.07], IRON)
	_crate(head, Vector3(0.7, 0.62, 0.42), Vector3(0, 0.36, 0), Color("7a1c26"))
	_crate(head, Vector3(0.76, 0.07, 0.48), Vector3(0, 0.67, 0), BRASS)
	_crate(head, Vector3(0.76, 0.07, 0.48), Vector3(0, 0.06, 0), BRASS)
	_crate(head, Vector3(0.6, 0.31, 0.06), Vector3(0, 0.45, 0.2), INK)
	for y: float in [0.295, 0.605]:
		_crate(head, Vector3(0.64, 0.035, 0.08), Vector3(0, y, 0.22), Color("e0b85a"), Vector3.ZERO, 0.25)
	for x: float in [-0.32, 0.32, -0.103, 0.103]:
		_crate(head, Vector3(0.03, 0.32, 0.08), Vector3(x, 0.45, 0.225), Color("e0b85a"), Vector3.ZERO, 0.25)
	for i in 3:
		var reel := _part(head, "reel_%d" % i, Vector3(-0.206 + i * 0.206, 0.45, 0.09))
		for f in 6:
			var a := TAU * f / 6.0
			var plate := _crate(reel, Vector3(0.165, 0.16, 0.02), Vector3(0, sin(a), cos(a)) * 0.14, Color("f2ead0"), Vector3(-rad_to_deg(a), 0, 0), 0.35)
			plate.name = "Face%d" % f
			var mark := _crate(reel, Vector3(0.08, 0.08, 0.02), Vector3(0, sin(a), cos(a)) * 0.153, [Color("c8202a"), Color("6a2ea8"),
					INK, Color("d89a1a"), Color("1f8a52"), INK][f], Vector3(-rad_to_deg(a), 0, 45.0 if f % 2 == 0 else 0.0), 0.5)
			mark.rotation_order = EULER_ORDER_XYZ
	# boca: a bandeja de moedas, com dentes
	_crate(head, Vector3(0.44, 0.13, 0.08), Vector3(0, 0.18, 0.205), INK)
	for i in 6:
		var x := -0.18 + i * 0.072
		_spike(head, Vector3(x, 0.245, 0.24), Vector3(x + 0.01, 0.17, 0.26), 0.026, TOOTH)
		if i < 5:
			_spike(head, Vector3(x + 0.036, 0.115, 0.24), Vector3(x + 0.036, 0.18, 0.26), 0.024, TOOTH)
	# lâmpadas
	for i in 7:
		_ball(head, Vector3(-0.3 + i * 0.1, 0.67, 0.25), 0.03, Color("ffd76a") if i % 2 == 0 else Color("ff5a3a"), Vector3.ONE, 1.6)
	# alavanca
	var lever := _part(head, "lever", Vector3(0.4, 0.3, 0.02))
	_ball(lever, Vector3.ZERO, 0.07, BRASS)
	_tube(lever, [Vector3.ZERO, Vector3(0.1, 0.42, 0)], [0.028, 0.022], IRON_LIGHT)
	_ball(lever, Vector3(0.11, 0.47, 0), 0.075, Color("e23b32"), Vector3.ONE, 0.7)
	# cartola
	var hat := _part(head, "hat", Vector3(-0.1, 0.69, -0.12))
	hat.rotation_degrees = Vector3(-8, 0, 12)
	hat.scale = Vector3.ONE * 0.86
	_lathe(hat, [[0.0, 0.32, 0.3], [0.035, 0.32, 0.3], [0.045, 0.2, 0.19], [0.36, 0.23, 0.22], [0.38, 0.2, 0.19]], Color("241a2e"), INK, 14)
	_lathe(hat, [[0.05, 0.212, 0.202], [0.13, 0.215, 0.205]], red, red, 14)
	_slab(hat, [Vector2(0.03, 0.08), Vector2(0.15, 0.08), Vector2(0.19, 0.3), Vector2(0.09, 0.32)], 0.02, glove, Vector3(0, 0, 0.23))
	glow_light(head, Vector3(0, 0.4, 0.8), Color("ff7a5a"), 1.5, 3.8)

	# quatro braços: leque, moeda, baralho e o que chama
	var fan := _part(body, "arm_fan", Vector3(-0.3, 1.42, 0.02))
	_tube(fan, [Vector3.ZERO, Vector3(-0.36, -0.12, 0.1), Vector3(-0.5, 0.18, 0.3)], [0.085, 0.07, 0.055], coat)
	_ball(fan, Vector3(-0.51, 0.23, 0.32), 0.065, glove)
	for i in 5:
		var a := deg_to_rad(-44.0 + i * 22.0)
		var dir := Vector3(sin(a), cos(a), 0)
		_crate(fan, Vector3(0.15, 0.24, 0.016), Vector3(-0.51, 0.25, 0.34 + i * 0.012) + dir * 0.2, glove if i % 2 == 0 else Color("b3a98f"), Vector3(0, 0, -rad_to_deg(a)))
		_crate(fan, Vector3(0.055, 0.055, 0.02), Vector3(-0.51, 0.25, 0.346 + i * 0.012) + dir * 0.22, red if i % 2 == 0 else INK,
				Vector3(0, 0, 45.0 - rad_to_deg(a)))
	var toss := _part(body, "arm_coin", Vector3(0.3, 1.42, 0.02))
	_tube(toss, [Vector3.ZERO, Vector3(0.34, -0.2, 0.1), Vector3(0.5, 0.04, 0.32)], [0.085, 0.07, 0.055], coat)
	_hand(toss, Vector3(0.51, 0.09, 0.35), Vector3(0.1, 0.5, 0.86).normalized(), glove, 0.11)
	var coin := _part(toss, "coin", Vector3(0.53, 0.3, 0.4))
	_tube(coin, [Vector3(0, 0, -0.015), Vector3(0, 0, 0.015)], [0.085, 0.085], Color("ffcf4a"), 8, 0.8)
	for s: float in [-1.0, 1.0]:
		var low := _part(body, "arm_low_l" if s < 0.0 else "arm_low_r", Vector3(0.24 * s, 1.18, 0.06))
		_tube(low, [Vector3.ZERO, Vector3(0.26 * s, -0.26, 0.12), Vector3(0.12 * s, -0.24, 0.48)], [0.075, 0.065, 0.05], coat)
		_hand(low, Vector3(0.12 * s, -0.23, 0.52), Vector3(-0.15 * s, -0.2, 0.95).normalized(), glove, 0.16)


# ---------------------------------------------------------------- escriba
# Grimório e conquistas. Dobrada sob uma torre de livros; a cera das velas
# escorreu e fechou os olhos dela. Escreve sem parar o que você fez.

func _scribe(r: Node3D) -> void:
	var robe := Color("37505a")
	var dark := Color("121a22")
	var wax := Color("d8c9a4")
	var skin := Color("a39a86")
	_shadow(r, Vector2(1.5, 1.25))
	var body := _part(r, "body", Vector3.ZERO)
	_lathe(body, [[0.0, 0.6, 0.52, -0.08], [0.3, 0.46, 0.42, -0.06], [0.75, 0.38, 0.35, -0.02], [1.08, 0.36, 0.3, 0.1],
			[1.24, 0.2, 0.18, 0.26]], robe, dark, 20, 9, 0.13)
	_slab(body, [Vector2(-0.12, 0.98), Vector2(0.12, 0.98), Vector2(0.17, 0.06), Vector2(0.04, 0.14), Vector2(-0.16, 0.04)], 0.03,
			Color("a08a52"), Vector3(0, 0, 0.44))
	for i in 3:
		_crate(body, Vector3(0.16, 0.025, 0.035), Vector3(0, 0.3 + i * 0.18, 0.445), Color("4a3420"))

	# torre de livros amarrada às costas
	var pile := _part(body, "pile", Vector3(0, 0.95, -0.3))
	var covers := [Color("6b2420"), Color("2f4a7a"), Color("5a4a2a"), Color("3f2a5e"), Color("2c5a48"), Color("7a4a24"), Color("6b2420"), Color("2f4a7a")]
	var y := 0.0
	for i in covers.size():
		var thick := 0.13 + 0.05 * (i % 3)
		var w := 0.78 - i * 0.035 + 0.08 * (i % 2)
		var turn := Vector3(0, [6.0, -10.0, 14.0, -4.0, 18.0, -16.0, 8.0, -22.0][i], 0)
		var at := Vector3(0.03 * sin(i * 2.3), y + thick * 0.5, 0.02 * cos(i * 1.9))
		_crate(pile, Vector3(w, thick, 0.52), at, covers[i], turn)
		_crate(pile, Vector3(w * 0.9, thick * 0.5, 0.535), at, Color("a3946e"), turn)
		y += thick
	for x: float in [-0.22, 0.22]:
		_crate(pile, Vector3(0.045, y + 0.02, 0.62), Vector3(x, y * 0.5, 0), Color("3a2418"))
	_candle(pile, Vector3(-0.17, y, 0.06), 0.2)
	_candle(pile, Vector3(0.05, y, -0.06), 0.3)
	_candle(pile, Vector3(0.2, y, 0.08), 0.13)
	for d: Vector3 in [Vector3(-0.17, 0, 0.3), Vector3(0.2, 0, 0.29), Vector3(0.08, 0, 0.3)]:
		_tube(pile, [Vector3(d.x, y + 0.01, d.z - 0.1), Vector3(d.x, y - 0.02, d.z), Vector3(d.x, y - 0.24, d.z)], [0.05, 0.04, 0.015], wax)

	# cabeça baixa, com a cera por cima dos olhos
	var head := _part(body, "head", Vector3(0, 1.27, 0.42))
	head.rotation_degrees.x = 4.0
	_ball(head, Vector3(0, 0.02, 0.03), 0.18, skin, Vector3(0.95, 1.12, 1.0))
	_lathe(head, [[-0.18, 0.3, 0.25, -0.06], [0.02, 0.265, 0.24, -0.06], [0.2, 0.2, 0.19, -0.05], [0.29, 0.06, 0.06, -0.05]],
			robe.lightened(0.07), dark, 14, 5, 0.08)
	_ball(head, Vector3(0, 0.0, 0.1), 0.15, skin, Vector3(0.95, 1.1, 1.0))
	_blob(head, func(d: Vector3) -> Array:
		var drip := 1.0 + (0.75 * absf(sin(atan2(d.x, d.z) * 4.0)) if d.y < 0.0 else 0.0)
		return [Vector3(0, 0.12, 0.09) + d * Vector3(0.18, 0.1 * drip, 0.17), 0], [wax], 7, 14)
	_crate(head, Vector3(0.1, 0.018, 0.03), Vector3(0, -0.1, 0.24), INK)
	_candle(head, Vector3(0.0, 0.2, 0.05), 0.16, 0.055)
	_candle(head, Vector3(-0.13, 0.16, 0.03), 0.09)
	_candle(head, Vector3(0.13, 0.17, 0.0), 0.11)
	glow_light(head, Vector3(0, 0.7, 0.4), Color("ffbe70"), 1.0, 4.2)

	# estante com o Grimório aberto
	var stand := _part(r, "stand", Vector3(0, 0, 1.0))
	_tube(stand, [Vector3(0, 0, 0), Vector3(0, 0.55, 0)], [0.13, 0.07], WOOD_DARK)
	_lathe(stand, [[0.0, 0.3, 0.24], [0.08, 0.24, 0.2]], WOOD, WOOD_DARK, 8)
	var book := _part(stand, "book", Vector3(0, 0.68, 0))
	book.rotation_degrees.x = 20.0
	_crate(book, Vector3(1.02, 0.06, 0.66), Vector3(0, -0.04, 0), Color("3f2a5e"))
	for s: float in [-1.0, 1.0]:
		_crate(book, Vector3(0.47, 0.06, 0.58), Vector3(0.24 * s, 0.02, 0), Color("b3a478"), Vector3(0, 0, 7.0 * s))
		for i in 4:
			_crate(book, Vector3(0.32 - 0.07 * (i % 2), 0.012, 0.028), Vector3(0.24 * s, 0.06, -0.19 + i * 0.12), Color("1fa89a"),
					Vector3(0, 0, 7.0 * s), 0.7)
		_crate(book, Vector3(0.09, 0.08, 0.09), Vector3(0.48 * s, -0.02, 0.29), BRASS)
	glow_light(book, Vector3(0, 0.5, 0.2), Color("50e0d0"), 0.4, 2.6)
	# mão que escreve e mão que segura a página
	var pen := _part(body, "arm_pen", Vector3(0.34, 1.02, 0.18))
	_tube(pen, [Vector3.ZERO, Vector3(0.18, -0.24, 0.3), Vector3(-0.02, -0.12, 0.66)], [0.11, 0.1, 0.07], robe)
	_hand(pen, Vector3(-0.03, -0.12, 0.7), Vector3(-0.35, -0.3, 0.88).normalized(), skin, 0.12)
	_tube(pen, [Vector3(-0.1, -0.24, 0.84), Vector3(0.06, 0.14, 0.72), Vector3(0.2, 0.36, 0.62)], [0.01, 0.022, 0.0], Color("f2ead0"), 5, 0.2)
	_slab(pen, [Vector2(0.03, 0.06), Vector2(0.16, 0.12), Vector2(0.25, 0.42), Vector2(0.1, 0.3)], 0.015, Color("f2ead0"), Vector3(0, 0, 0.7))
	var hold := _part(body, "arm_hold", Vector3(-0.34, 1.02, 0.18))
	_tube(hold, [Vector3.ZERO, Vector3(-0.2, -0.26, 0.3), Vector3(-0.08, -0.22, 0.62)], [0.11, 0.1, 0.07], robe)
	_hand(hold, Vector3(-0.07, -0.22, 0.66), Vector3(0.1, -0.12, 0.98).normalized(), skin, 0.16)
