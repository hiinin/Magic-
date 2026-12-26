extends "res://entities/vendors/sculpt.gd"
## Os NPCs do lobby, em 3D. Mesmo clima dos inimigos: ninguém tem
## um rosto humano à mostra. A silhueta e a cabeça dizem o que cada um vende.
##
##   var v := VendorModels.make(&"crupie")
##
## Frente em +Z, pés em y = 0. As juntas que se mexem ficam em
## get_meta("joints") e quem anima é o vendor.gd.

## Os quatro que estão no mapa. A escriba (Grimório) existe, mas está fora dele.
const KINDS: Array[StringName] = [&"ferreiro", &"deusa", &"penhorista", &"crupie"]

var _j := {}


static func make(kind: StringName) -> Node3D:
	var b := new()
	var root := Node3D.new()
	root.name = String(kind).to_pascal_case()
	match kind:
		&"penhorista": b._pawnbroker(root)
		&"deusa": b._goddess(root)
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
# Loja. Mercador encapuzado com chifres, casco e uma mochila que tem boca. Perto
# do mago, abre o casaco: a mercadoria fica pendurada no forro.

func _pawnbroker(r: Node3D) -> void:
	var coat := Color("3a3344")
	var dark := Color("15111b")
	var lining := Color("5e1f3c")
	var scarf := Color("6a3fa0")
	var claw := Color("7a3a34")
	_shadow(r, Vector2(1.7, 1.2))
	var body := _part(r, "body", Vector3.ZERO)
	# pernas de bode
	for s: float in [-1.0, 1.0]:
		_tube(body, [Vector3(0.17 * s, 0.8, 0.0), Vector3(0.2 * s, 0.48, 0.16), Vector3(0.19 * s, 0.2, -0.02), Vector3(0.19 * s, 0.1, 0.08)],
				[0.13, 0.11, 0.06, 0.07], Color("4a2f2a"))
		for k: float in [-1.0, 1.0]:
			_spike(body, Vector3(0.19 * s + 0.035 * k, 0.12, 0.06), Vector3(0.19 * s + 0.05 * k, 0.0, 0.24), 0.07, INK)
	# corpo por baixo do casaco: couro, costelas de metal e cinto de bolsas
	_lathe(body, [[0.42, 0.33, 0.27], [0.85, 0.26, 0.23, 0.02], [1.35, 0.31, 0.25, 0.06], [1.66, 0.27, 0.22, 0.12],
			[1.8, 0.13, 0.12, 0.2]], Color("4a3a34"), dark, 18, 7, 0.1)
	for i in 4:
		var y := 1.02 + i * 0.13
		_tube(body, [Vector3(-0.27, y + 0.05, 0.12), Vector3(0, y, 0.33), Vector3(0.27, y + 0.05, 0.12)], [0.02, 0.03, 0.02], BRASS_DARK, 5)
	_tube(body, [Vector3(-0.3, 0.88, 0.06), Vector3(0, 0.83, 0.32), Vector3(0.3, 0.88, 0.06)], [0.045, 0.045, 0.045], WOOD_DARK)
	_crate(body, Vector3(0.13, 0.12, 0.06), Vector3(0, 0.83, 0.33), BRASS, Vector3.ZERO, 0.2)
	for x: float in [-0.19, 0.19]:
		_crate(body, Vector3(0.14, 0.17, 0.1), Vector3(x, 0.74, 0.27), Color("6e4a2c"))
	# costas do casaco, rasgadas na barra
	_lathe(body, [[0.12, 0.6, 0.34, -0.2], [0.6, 0.47, 0.29, -0.17], [1.2, 0.41, 0.26, -0.1], [1.6, 0.42, 0.27, -0.02], [1.8, 0.24, 0.2, 0.06]],
			coat, dark, 20, 8, 0.14)
	for i in 7:
		var a := lerpf(PI * 1.05, PI * 1.95, i / 6.0)
		_spike(body, Vector3(cos(a) * 0.52, 0.2, sin(a) * 0.3 - 0.2), Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.36 - 0.2), 0.12, dark)

	# mochila viva: couro costurado, olhos fechados à força e a boca cheia de dentes
	var pack := _part(body, "pack", Vector3(0, 1.45, -0.5))
	_blob(pack, func(d: Vector3) -> Array:
		var k := 1.0 + 0.09 * _noise(d, 4.0)
		return [d * Vector3(0.72, 0.78, 0.42) * k, 1 if _noise(d * 1.6, 9.0) > 0.4 else 0], [Color("6b4a34"), Color("3b271f")], 9, 16)
	_tube(pack, [Vector3(-0.72, 0.78, 0), Vector3(0.72, 0.84, 0)], [0.19, 0.19], Color("7a6a52"), 8)
	for x: float in [-0.42, 0.4]:
		_tube(pack, [Vector3(x - 0.04, 0.8, 0), Vector3(x + 0.04, 0.81, 0)], [0.21, 0.21], WOOD_DARK, 8)
	for s: float in [-1.0, 1.0]:
		_tube(pack, [Vector3(0.5 * s, 0.6, 0.2), Vector3(0.36 * s, 0.4, 0.5), Vector3(0.3 * s, 0.0, 0.62)], [0.05, 0.05, 0.05], BRASS_DARK, 5)
	_ball(pack, Vector3(0.56, 0.32, 0.24), 0.1, Color("ffcf3a"), Vector3(1, 1, 0.7), 1.3)
	_crate(pack, Vector3(0.035, 0.17, 0.05), Vector3(0.57, 0.32, 0.31), INK)
	for i in 4:
		_spike(pack, Vector3(0.44 + i * 0.075, 0.12, 0.31 - i * 0.03), Vector3(0.45 + i * 0.075, -0.04, 0.35 - i * 0.03), 0.04, TOOTH)
	# tralha amarrada: crânio com chifre, gaiola de alma, lanterna
	_ball(pack, Vector3(-0.3, 1.08, 0.04), 0.14, BONE, Vector3(1, 0.95, 1.1))
	for x: float in [-0.36, -0.25]:
		_ball(pack, Vector3(x, 1.1, 0.17), 0.035, INK)
	for s: float in [-1.0, 1.0]:
		_tube(pack, [Vector3(-0.3 + 0.1 * s, 1.17, 0), Vector3(-0.3 + 0.24 * s, 1.26, 0), Vector3(-0.3 + 0.24 * s, 1.42, 0.04)], [0.04, 0.03, 0.0], BONE.darkened(0.3), 5)
	for i in 6:
		var a := TAU * i / 6.0
		_tube(pack, [Vector3(0.36 + cos(a) * 0.15, 1.0, sin(a) * 0.15), Vector3(0.36 + cos(a) * 0.14, 1.22, sin(a) * 0.14), Vector3(0.36, 1.38, 0)],
				[0.014, 0.014, 0.014], BRASS, 4)
	_ball(pack, Vector3(0.36, 1.13, 0), 0.08, Color("a78bff"), Vector3(1, 1.2, 1), 1.7)
	_tube(pack, [Vector3(-0.6, 0.7, 0.1), Vector3(-0.86, 1.0, 0.18), Vector3(-1.02, 0.92, 0.3)], [0.035, 0.03, 0.018], IRON)
	var lamp := _part(pack, "lamp", Vector3(-1.02, 0.9, 0.3))
	_chain(lamp, Vector3.ZERO, Vector3(0, -0.16, 0), IRON)
	_crate(lamp, Vector3(0.2, 0.04, 0.2), Vector3(0, -0.19, 0), IRON)
	_crate(lamp, Vector3(0.13, 0.2, 0.13), Vector3(0, -0.31, 0), Color("b06aff"), Vector3.ZERO, 1.6)
	_crate(lamp, Vector3(0.2, 0.04, 0.2), Vector3(0, -0.43, 0), IRON)
	glow_light(lamp, Vector3(0.1, -0.2, 0.5), Color("b884ff"), 2.0, 5.0)

	# cabeça: capuz furado por dois chifres, brasas no lugar dos olhos, lenço
	var head := _part(body, "head", Vector3(0, 1.84, 0.24))
	head.rotation_degrees.x = -14.0
	_ball(head, Vector3(0, 0.1, 0.03), 0.19, INK, Vector3(1, 1.15, 0.95))
	_lathe(head, [[-0.14, 0.3, 0.2, -0.1], [0.08, 0.265, 0.2, -0.08], [0.28, 0.21, 0.18, -0.05], [0.42, 0.09, 0.1, -0.05], [0.48, 0.0, 0.0, -0.08]],
			coat.lightened(0.05), dark, 14, 5, 0.06)
	_tube(head, [Vector3(-0.23, -0.1, 0.08), Vector3(-0.21, 0.17, 0.15), Vector3(0, 0.34, 0.17), Vector3(0.21, 0.17, 0.15), Vector3(0.23, -0.1, 0.08)],
			[0.05, 0.05, 0.055, 0.05, 0.05], coat.lightened(0.12), 6)
	for s: float in [-1.0, 1.0]:
		_crate(head, Vector3(0.085, 0.042, 0.05), Vector3(0.085 * s, 0.15, 0.21), Color("ff4a2a"), Vector3(0, 0, 18.0 * s), 2.6)
		_tube(head, [Vector3(0.17 * s, 0.28, 0.02), Vector3(0.36 * s, 0.4, 0.02), Vector3(0.46 * s, 0.6, 0.08), Vector3(0.36 * s, 0.8, 0.16)],
				[0.075, 0.065, 0.045, 0.0], BONE.darkened(0.15), 7)
	_blob(head, func(d: Vector3) -> Array:
		return [Vector3(0, -0.04, 0.09) + d * Vector3(0.2, 0.13 + 0.07 * maxf(-d.y, 0.0), 0.17), 1 if sin(d.y * 14.0 + d.x * 3.0) > 0.5 else 0],
		[scarf, scarf.darkened(0.45)], 9, 12)
	_slab(head, [Vector2(-0.13, -0.1), Vector2(0.13, -0.1), Vector2(0.09, -0.36), Vector2(0.02, -0.25), Vector2(-0.07, -0.42)], 0.05,
			scarf.darkened(0.2), Vector3(0, 0, 0.21))

	# as duas abas do casaco; a mão vai junto, segurando a beirada
	for s: float in [-1.0, 1.0]:
		var flap := _part(body, "flap_l" if s < 0.0 else "flap_r", Vector3(0.3 * s, 1.62, 0.14))
		var cut := [Vector2(-0.04, 0.05), Vector2(0.16, 0.1), Vector2(0.74, -0.06), Vector2(0.98, -1.12), Vector2(0.86, -1.4), Vector2(0.74, -1.18),
				Vector2(0.58, -1.5), Vector2(0.42, -1.24), Vector2(0.24, -1.46), Vector2(0.02, -1.2)]
		var outer: Array = []
		var inner: Array = []
		for p: Vector2 in cut:
			outer.append(Vector2(p.x * s, p.y))
			inner.append(Vector2((0.05 + p.x * 0.88) * s, -0.03 + p.y * 0.9))
		_slab(flap, outer, 0.05, coat, Vector3(0, 0, -0.03))
		_slab(flap, inner, 0.03, lining, Vector3(0, 0, 0.012))
		for y: float in [-0.2, -0.62, -0.98]:  # tiras que prendem a mercadoria
			_crate(flap, Vector3(0.7 - y * 0.08, 0.035, 0.03), Vector3(0.46 * s, y, 0.04), BRASS, Vector3.ZERO, 0.15)
		if s < 0.0:
			# frascos, chaves e um olho num vidro
			for t: Array in [[0.2, "59e08a"], [0.36, "ff5a4a"], [0.52, "5ab8ff"], [0.68, "ffcf4a"]]:
				_ball(flap, Vector3(float(t[0]) * s, -0.34, 0.07), 0.066, Color(t[1]), Vector3(1, 1.2, 0.8), 1.0)
				_crate(flap, Vector3(0.04, 0.07, 0.04), Vector3(float(t[0]) * s, -0.24, 0.07), BONE)
			for x: float in [0.26, 0.44]:
				_tube(flap, [Vector3(x * s, -0.64, 0.07), Vector3(x * s, -0.86, 0.07)], [0.02, 0.02], Color("e0b85a"), 4, 0.3)
				_crate(flap, Vector3(0.08, 0.05, 0.03), Vector3((x + 0.03) * s, -0.85, 0.07), Color("e0b85a"), Vector3.ZERO, 0.3)
			_ball(flap, Vector3(0.68 * s, -0.78, 0.08), 0.1, Color("efe6d0"), Vector3(1, 1, 0.7), 0.3)
			_ball(flap, Vector3(0.68 * s, -0.78, 0.15), 0.045, Color("c8202a"), Vector3.ONE, 0.8)
			_ball(flap, Vector3(0.5 * s, -1.1, 0.07), 0.08, Color("a78bff"), Vector3(1, 1.3, 0.8), 1.6)
		else:
			# facas, runas e uma mão mumificada
			for i in 3:
				var x := (0.22 + i * 0.2) * s
				_slab(flap, [Vector2(x - 0.035, -0.28), Vector2(x + 0.035, -0.28), Vector2(x + 0.025, -0.48), Vector2(x, -0.56)], 0.03, Color("c4c8dc"), Vector3(0, 0, 0.07))
				_crate(flap, Vector3(0.11, 0.03, 0.05), Vector3(x, -0.27, 0.07), BRASS)
				_crate(flap, Vector3(0.04, 0.1, 0.04), Vector3(x, -0.2, 0.07), claw)
			for t: Array in [[0.24, "ff7a2a"], [0.44, "6fd0ff"], [0.64, "ffd23f"]]:
				_crate(flap, Vector3(0.13, 0.17, 0.04), Vector3(float(t[0]) * s, -0.77, 0.07), IRON, Vector3(0, 0, 6))
				_crate(flap, Vector3(0.05, 0.1, 0.03), Vector3(float(t[0]) * s, -0.77, 0.095), Color(t[1]), Vector3(0, 0, 30), 1.6)
			_hand(flap, Vector3(0.62 * s, -1.04, 0.08), Vector3(0, -0.96, 0.2).normalized(), BONE, 0.17)
		# braço por trás da aba e as garras na beirada
		_tube(flap, [Vector3(-0.04 * s, 0.0, -0.06), Vector3(0.46 * s, -0.16, -0.22), Vector3(0.84 * s, -0.4, -0.06)], [0.16, 0.13, 0.09], coat.lightened(0.05), 7)
		var grip := Vector3(0.87 * s, -0.4, 0.0)
		_ball(flap, grip, 0.085, claw)
		for i in 4:
			var y := 0.075 - i * 0.055
			_tube(flap, [grip + Vector3(0.02 * s, y, 0.02), grip + Vector3(-0.02 * s, y * 1.2, 0.1), grip + Vector3(-0.17 * s, y * 1.5, 0.07)],
					[0.03, 0.028, 0.004], claw, 5)


# ---------------------------------------------------------------- deusa
# Árvore elemental. Alta, de porcelana e ouro, sem rosto: só uma máscara lisa
# com uma rachadura de luz. Os galhos da árvore nascem da cabeça dela, um lado
# de gelo, outro de fogo, o raio no alto. Um sol gira atrás.

func _goddess(r: Node3D) -> void:
	var gown := Color("9c8c70")
	var fold := Color("4a3a30")
	var gold := Color("b8862e")
	var skin := Color("a89c94")
	var bark := Color("8a6a42")
	_shadow(r, Vector2(1.7, 1.3))
	# raízes: ela não pisa no chão, brota dele
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a) * 0.8)
		var side := Vector3(-out.z, 0, out.x) * (0.18 if i % 2 == 0 else -0.18)
		_tube(r, [out * 0.3 + Vector3(0, 0.3, 0), out * 0.62 + Vector3(0, 0.1, 0), out * 0.9 + side + Vector3(0, 0.05, 0), out * 1.2 + side * 2.0],
				[0.11, 0.09, 0.055, 0.01], bark if i % 2 == 0 else bark.darkened(0.3), 6)
	var body := _part(r, "body", Vector3.ZERO)
	_lathe(body, [[0.1, 0.52, 0.45], [0.5, 0.38, 0.34], [1.0, 0.25, 0.22], [1.3, 0.2, 0.17], [1.62, 0.27, 0.19], [1.8, 0.25, 0.17], [1.9, 0.09, 0.08]],
			gown, fold, 22, 9, 0.13)
	# manto aberto com barra de ouro
	for s: float in [-1.0, 1.0]:
		_slab(body, [Vector2(0.17 * s, 1.84), Vector2(0.31 * s, 1.78), Vector2(0.74 * s, 0.12), Vector2(0.6 * s, 0.0), Vector2(0.5 * s, 0.14), Vector2(0.38 * s, 0.03)],
				0.05, Color("b3a588"), Vector3(0, 0, 0.1))
		_slab(body, [Vector2(0.17 * s, 1.84), Vector2(0.21 * s, 1.84), Vector2(0.46 * s, 0.1), Vector2(0.38 * s, 0.03)], 0.075, gold, Vector3(0, 0, 0.11))
	_lathe(body, [[0.05, 0.7, 0.42, -0.2], [0.8, 0.48, 0.3, -0.16], [1.6, 0.33, 0.2, -0.08], [1.86, 0.18, 0.13, -0.03]], Color("6e5a3c"), fold, 18, 7, 0.12)
	# faixa com as três gemas
	_slab(body, [Vector2(-0.09, 1.28), Vector2(0.09, 1.28), Vector2(0.14, 0.36), Vector2(0.0, 0.2), Vector2(-0.14, 0.36)], 0.04, gold, Vector3(0, 0, 0.36))
	for t: Array in [[1.08, "ffd23f"], [0.84, "ff6a2b"], [0.6, "6fd0ff"]]:
		_gem(_joint(body, Vector3(0, t[0], 0.41)), 0.075, 0.1, 0.1, [Color(t[1]), Color(t[1]).lightened(0.4)], 0.8)
	_tube(body, [Vector3(-0.21, 1.32, 0.02), Vector3(0, 1.28, 0.2), Vector3(0.21, 1.32, 0.02)], [0.04, 0.045, 0.04], gold, 6, 0.2)
	# colar em raios
	for i in 9:
		var a := lerpf(-1.3, 1.3, i / 8.0)
		_spike(body, Vector3(sin(a) * 0.14, 1.84, cos(a) * 0.12), Vector3(sin(a) * 0.36, 1.66 - 0.05 * cos(a), cos(a) * 0.27), 0.045, gold)
	# rachaduras de ouro na porcelana
	_tube(body, [Vector3(0.1, 1.74, 0.17), Vector3(0.04, 1.6, 0.2), Vector3(0.1, 1.48, 0.19)], [0.008, 0.016, 0.006], Color("ffc94a"), 4, 1.6)

	# o sol atrás da cabeça
	var halo := _part(body, "halo", Vector3(0, 2.2, -0.24))
	var ring := []
	var thick := []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(Vector3(cos(a) * 0.52, sin(a) * 0.52, 0))
		thick.append(0.032)
	_tube(halo, ring, thick, Color("e8a93a"), 5, 0.55)
	for i in 16:
		var a := TAU * i / 16.0
		var out := Vector3(cos(a), sin(a), 0)
		var tip := 0.94 if i % 2 == 0 else 0.76
		_tube(halo, [out * 0.56, out * tip], [0.045, 0.0], Color("ffc94a") if i % 2 == 0 else Color("e07a24"), 4, 0.5)

	# cabeça: máscara lisa, véu e a árvore
	var head := _part(body, "head", Vector3(0, 2.08, 0.03))
	_tube(body, [Vector3(0, 1.84, 0), Vector3(0, 2.02, 0.02)], [0.075, 0.065], skin)
	_lathe(head, [[-0.3, 0.27, 0.15, -0.12], [0.0, 0.22, 0.17, -0.08], [0.24, 0.19, 0.17, -0.05], [0.36, 0.07, 0.08, -0.05]], Color("b8aa8c"), fold, 14, 6, 0.1)
	_ball(head, Vector3(0, 0.1, 0.05), 0.155, Color("c99a44"), Vector3(0.88, 1.25, 0.9))
	_tube(head, [Vector3(0.03, 0.27, 0.16), Vector3(-0.02, 0.16, 0.195), Vector3(0.035, 0.07, 0.19), Vector3(0.0, -0.05, 0.16)], [0.006, 0.017, 0.014, 0.004],
			Color("fff0b0"), 4, 2.4)
	_tube(head, [Vector3(-0.17, 0.22, 0.03), Vector3(0, 0.27, 0.17), Vector3(0.17, 0.22, 0.03)], [0.03, 0.035, 0.03], gold, 6, 0.3)
	var branches := [
		[[Vector3(-0.1, 0.3, 0), Vector3(-0.3, 0.52, 0), Vector3(-0.5, 0.86, 0.04), Vector3(-0.46, 1.16, 0.04)], 0.06],
		[[Vector3(-0.36, 0.6, 0), Vector3(-0.64, 0.68, 0.04), Vector3(-0.84, 0.9, 0.05)], 0.04],
		[[Vector3(-0.49, 0.86, 0.03), Vector3(-0.68, 1.02, 0.0), Vector3(-0.72, 1.24, 0.0)], 0.03],
		[[Vector3(0.1, 0.3, 0), Vector3(0.3, 0.52, 0), Vector3(0.5, 0.86, 0.04), Vector3(0.46, 1.16, 0.04)], 0.06],
		[[Vector3(0.36, 0.6, 0), Vector3(0.64, 0.68, 0.04), Vector3(0.84, 0.9, 0.05)], 0.04],
		[[Vector3(0.49, 0.86, 0.03), Vector3(0.68, 1.02, 0.0), Vector3(0.72, 1.24, 0.0)], 0.03],
		[[Vector3(0, 0.34, -0.02), Vector3(0.04, 0.7, 0), Vector3(-0.04, 1.02, 0.02), Vector3(0.02, 1.3, 0.02)], 0.055],
		[[Vector3(0.0, 0.84, 0), Vector3(0.18, 1.02, 0.02), Vector3(0.2, 1.24, 0.02)], 0.03],
		[[Vector3(0.0, 0.74, 0), Vector3(-0.19, 0.94, 0.02), Vector3(-0.21, 1.14, 0.02)], 0.03],
	]
	for b: Array in branches:
		var radii := []
		for k in (b[0] as Array).size():
			radii.append(lerpf(b[1], 0.012, float(k) / ((b[0] as Array).size() - 1)))
		_tube(head, b[0], radii, bark.lightened(0.1), 6)
	for i in branches.size():  # frutos: gelo, fogo e raio
		var tone: Array = [["6fd0ff", "d0f2ff"], ["ff6a2b", "ffc06a"], ["ffd23f", "fff2b0"]][i / 3]
		var tip: Vector3 = (branches[i][0] as Array)[-1]
		_gem(_joint(head, tip + Vector3(0, 0.03, 0.02)), 0.075 if i % 3 else 0.1, 0.17, 0.1, [Color(tone[0]), Color(tone[1])], 0.75)

	# braços abertos, com um elemento em cada palma
	for s: float in [-1.0, 1.0]:
		var arm := _part(body, "arm_l" if s < 0.0 else "arm_r", Vector3(0.25 * s, 1.72, 0.02))
		_tube(arm, [Vector3.ZERO, Vector3(0.28 * s, -0.32, 0.1), Vector3(0.62 * s, -0.22, 0.34)], [0.085, 0.07, 0.045], skin, 7)
		_slab(arm, [Vector2(0.0, 0.04), Vector2(0.3 * s, -0.24), Vector2(0.52 * s, -0.2), Vector2(0.5 * s, -0.86), Vector2(0.38 * s, -0.66), Vector2(0.24 * s, -0.8),
				Vector2(0.08 * s, -0.4)], 0.05, Color("b3a588"), Vector3(0, 0, 0.06))
		_tube(arm, [Vector3(0.5 * s, -0.26, 0.25), Vector3(0.56 * s, -0.24, 0.29)], [0.075, 0.075], gold, 7, 0.2)
		_hand(arm, Vector3(0.66 * s, -0.2, 0.37), Vector3(0.45 * s, 0.35, 0.8).normalized(), skin, 0.17)
		var orb := _part(arm, "orb_l" if s < 0.0 else "orb_r", Vector3(0.73 * s, 0.08, 0.46))
		if s < 0.0:
			_gem(orb, 0.11, 0.22, 0.16, [Color("6fd0ff"), Color("e0f8ff")], 1.7, 6)
		else:
			_flame(orb, Vector3(0, 0.05, 0), Vector2(0.34, 0.52))
	glow_light(body, Vector3(0, 1.6, 1.9), Color("ffdf9a"), 0.7, 4.0)


# ---------------------------------------------------------------- ferreiro
# Upar as coisas. Um titã acorrentado dentro da própria forja: carne cinza
# queimada, o peito aberto com o fogo atrás das costelas, uma máscara de ferro
# rebitada no rosto e um braço que ele mesmo teve de refazer em metal.

func _smith(r: Node3D) -> void:
	var skin := Color("78727e")
	var burnt := Color("37303c")
	var hot := Color("ff7a1f")
	var rust := Color("7a3f24")
	var body := _part(r, "body", Vector3.ZERO)
	# tronco: cintura larga, costas de touro
	_blob(body, func(d: Vector3) -> Array:
		var k := 1.0 + 0.07 * _noise(d, 3.0)
		var up := clampf(d.y * 0.5 + 0.5, 0.0, 1.0)
		var wide := lerpf(0.72, 1.12, smoothstep(0.25, 0.8, up))
		var p := Vector3(d.x * wide * k, 0.75 + d.y * 0.98, d.z * lerpf(0.6, 0.78, up) * k - 0.12 * up)
		return [p, 1 if _noise(d * 1.5, 7.0) > 0.3 or d.y < -0.35 else 0], [skin, burnt], 12, 20)
	# corcova e pescoço de músculo
	_blob(body, func(d: Vector3) -> Array:
		return [Vector3(0.12, 1.5, -0.4) + d * Vector3(0.74, 0.4, 0.4) * (1.0 + 0.08 * _noise(d, 5.0)), 1 if _noise(d * 1.7, 3.0) > 0.45 else 0],
		[skin.darkened(0.12), burnt], 8, 14)
	for s: float in [-1.0, 1.0]:  # peitoral
		_ball(body, Vector3(0.56 * s, 1.36, 0.44), 0.32, skin.lightened(0.05), Vector3(1.15, 0.72, 0.62))
		for i in 2:
			_ball(body, Vector3(0.56 * s, 0.94 - i * 0.24, 0.5 - i * 0.02), 0.14, skin, Vector3(1.0, 0.75, 0.6))
	# o buraco no peito: fornalha atrás das costelas
	_ball(body, Vector3(0, 0.96, 0.5), 0.42, INK, Vector3(0.86, 1.0, 0.62))
	_ball(body, Vector3(0, 0.95, 0.6), 0.32, Color("ff9a2e"), Vector3(0.82, 1.0, 0.6), 1.7)
	for i in 3:
		var y := 1.18 - i * 0.23
		for s: float in [-1.0, 1.0]:
			_tube(body, [Vector3(0.36 * s, y + 0.06, 0.6), Vector3(0.2 * s, y, 0.78), Vector3(0.03 * s, y - 0.05, 0.8)], [0.07, 0.06, 0.03], BONE.darkened(0.1), 5)
	# veias em brasa saindo da ferida
	for v: Array in [[Vector3(-0.3, 1.2, 0.68), Vector3(-0.56, 1.4, 0.66), Vector3(-0.8, 1.46, 0.5)], [Vector3(0.3, 1.24, 0.68), Vector3(0.58, 1.5, 0.62), Vector3(0.82, 1.5, 0.42)],
			[Vector3(-0.26, 0.86, 0.68), Vector3(-0.46, 0.62, 0.62), Vector3(-0.42, 0.3, 0.56)], [Vector3(0.26, 0.84, 0.68), Vector3(0.5, 0.66, 0.6), Vector3(0.6, 0.36, 0.5)]]:
		_tube(body, v, [0.034, 0.03, 0.006], hot, 5, 1.8)
	# cinturão de couro com bigornas penduradas
	_tube(body, [Vector3(-0.68, 0.34, 0.24), Vector3(-0.3, 0.26, 0.6), Vector3(0.3, 0.26, 0.6), Vector3(0.68, 0.34, 0.24)], [0.11, 0.12, 0.12, 0.11], Color("4a2c1e"), 7)
	_crate(body, Vector3(0.3, 0.26, 0.12), Vector3(0, 0.27, 0.72), BRASS_DARK)
	_tube(body, [Vector3(-0.86, 1.62, 0.1), Vector3(-0.4, 1.1, 0.68), Vector3(-0.32, 0.36, 0.66)], [0.075, 0.07, 0.07], Color("4a2c1e"), 6)
	# espinhos de ferro cravados na corcova
	for t: Array in [[-0.42, 1.78, -0.3, -0.55, 2.35], [0.02, 1.9, -0.42, 0.0, 2.55], [0.46, 1.84, -0.34, 0.62, 2.42]]:
		_tube(body, [Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], float(t[2]) - 0.2)], [0.1, 0.0], IRON, 5)
		_tube(body, [Vector3(lerpf(t[0], t[3], 0.05), float(t[1]) + 0.02, t[2]), Vector3(lerpf(t[0], t[3], 0.2), lerpf(t[1], t[4], 0.2), t[2])], [0.12, 0.1], hot, 5, 1.3)

	# cabeça: elmo de ferro rebitado, a fresta em T acesa e a barba de correntes
	var head := _part(body, "head", Vector3(0, 1.92, 0.5))
	head.rotation_degrees.x = -30.0  # o rosto aponta para a câmera
	head.scale = Vector3.ONE * 1.12
	_tube(body, [Vector3(0, 1.5, 0.1), Vector3(0, 1.85, 0.46)], [0.36, 0.26], skin.darkened(0.15), 9)
	_lathe(head, [[-0.24, 0.2, 0.2, 0.05], [-0.1, 0.29, 0.29, 0.02], [0.16, 0.32, 0.32], [0.36, 0.27, 0.28, -0.02], [0.46, 0.14, 0.15, -0.03]],
			Color("8d8a9c"), IRON_LIGHT, 10, 5, 0.02)
	_crate(head, Vector3(0.46, 0.13, 0.12), Vector3(0, 0.15, 0.27), INK)
	_crate(head, Vector3(0.13, 0.34, 0.12), Vector3(0, -0.02, 0.29), INK)
	for s: float in [-1.0, 1.0]:
		_crate(head, Vector3(0.14, 0.065, 0.1), Vector3(0.13 * s, 0.15, 0.31), Color("ffb03a"), Vector3(0, 0, 14.0 * s), 2.4)
		for y: float in [0.3, -0.02, -0.14]:
			_ball(head, Vector3(0.22 * s, y, 0.23), 0.034, BRASS)
	_crate(head, Vector3(0.58, 0.07, 0.12), Vector3(0, 0.27, 0.27), IRON)
	for i in 5:
		var x := (i - 2) * 0.1
		_chain(head, Vector3(x, -0.2, 0.26), Vector3(x * 1.4, -0.46 + 0.05 * absf(i - 2.0), 0.36), IRON_LIGHT)
	# coroa: aro de ferro martelado no crânio
	for i in 7:
		var a := lerpf(-1.9, 1.9, i / 6.0)
		_spike(head, Vector3(sin(a) * 0.24, 0.38, cos(a) * 0.22 - 0.02), Vector3(sin(a) * 0.34, 0.6 + 0.12 * (i % 2), cos(a) * 0.27 - 0.04), 0.06, Color("8a4a28"))

	# braço de carne, com o martelo (junta no ombro)
	var right := _part(body, "arm_r", Vector3(1.02, 1.36, 0.06))
	_ball(right, Vector3(0.05, 0.06, 0), 0.4, skin, Vector3(1.0, 0.95, 1.0))
	_tube(right, [Vector3(0.05, 0.0, 0.02), Vector3(0.2, -0.28, 0.18), Vector3(0.18, -0.5, 0.34)], [0.27, 0.29, 0.2], skin, 9)
	_tube(right, [Vector3(0.18, -0.5, 0.32), Vector3(0.08, -0.5, 0.6), Vector3(-0.06, -0.48, 0.9)], [0.2, 0.25, 0.15], burnt.lightened(0.08), 9)
	_tube(right, [Vector3(0.0, -0.49, 0.72), Vector3(-0.05, -0.48, 0.86)], [0.23, 0.22], IRON, 8)
	_tube(right, [Vector3(0.28, -0.1, 0.24), Vector3(0.36, -0.34, 0.34), Vector3(0.28, -0.42, 0.6)], [0.01, 0.03, 0.008], hot, 5, 1.7)
	_ball(right, Vector3(-0.08, -0.46, 0.98), 0.2, burnt.lightened(0.1))
	var hammer := _part(right, "hammer", Vector3(-0.08, -0.44, 1.0))
	_tube(hammer, [Vector3(0.0, -0.3, 0), Vector3(-0.08, 0.86, 0.05)], [0.06, 0.055], WOOD)
	_crate(hammer, Vector3(0.82, 0.42, 0.42), Vector3(-0.09, 0.94, 0.06), IRON_LIGHT)
	for s: float in [-1.0, 1.0]:
		_crate(hammer, Vector3(0.1, 0.5, 0.5), Vector3(-0.09 + 0.38 * s, 0.94, 0.06), IRON)
	_crate(hammer, Vector3(0.12, 0.44, 0.44), Vector3(-0.09, 0.94, 0.06), hot, Vector3.ZERO, 1.2)

	# braço de ferro: pistões, engrenagem no ombro e tenaz no lugar da mão
	var left := _part(body, "arm_l", Vector3(-1.02, 1.36, 0.06))
	_ball(left, Vector3(-0.06, 0.04, 0), 0.36, IRON, Vector3(1.0, 1.0, 0.9))
	_tube(left, [Vector3(-0.06, 0.04, 0.24), Vector3(-0.06, 0.04, 0.4)], [0.3, 0.3], BRASS_DARK, 10)
	for i in 8:
		var a := TAU * i / 8.0
		_crate(left, Vector3(0.12, 0.12, 0.13), Vector3(-0.06 + cos(a) * 0.32, 0.04 + sin(a) * 0.32, 0.32), BRASS_DARK, Vector3(0, 0, rad_to_deg(a)))
	_ball(left, Vector3(-0.06, 0.04, 0.42), 0.11, hot, Vector3(1, 1, 0.5), 1.6)
	for o: Vector3 in [Vector3(-0.1, 0, 0.05), Vector3(0.1, 0.02, -0.05)]:
		_tube(left, [Vector3(-0.08, -0.2, 0.06) + o, Vector3(-0.16, -0.6, 0.46) + o], [0.085, 0.085], IRON_LIGHT, 7)
	_ball(left, Vector3(-0.16, -0.62, 0.48), 0.19, IRON)
	_tube(left, [Vector3(-0.16, -0.62, 0.48), Vector3(0.24, -0.66, 0.98)], [0.17, 0.2], rust, 8)
	_tube(left, [Vector3(0.16, -0.65, 0.88), Vector3(0.22, -0.66, 0.96)], [0.24, 0.24], IRON, 8)
	_tube(left, [Vector3(0.24, -0.66, 0.98), Vector3(0.6, -0.72, 1.24), Vector3(1.0, -0.58, 1.34)], [0.07, 0.06, 0.03], IRON_LIGHT)
	_tube(left, [Vector3(0.24, -0.6, 0.98), Vector3(0.58, -0.46, 1.22), Vector3(1.0, -0.52, 1.36)], [0.07, 0.06, 0.03], IRON_LIGHT)
	# grilhões: dos ombros até a parede
	for s: float in [-1.0, 1.0]:
		var from := Vector3(1.0 * s, 1.0, -0.2)
		for i in 11:
			var a := from.lerp(Vector3(2.0 * s, 1.75, -1.75), i / 10.0) + Vector3(0, -0.3 * sin(PI * i / 10.0), 0)
			_crate(body, Vector3(0.18, 0.1, 0.1) if i % 2 == 0 else Vector3(0.09, 0.17, 0.17), a, IRON_LIGHT if i % 2 == 0 else IRON,
					Vector3(0, 40.0 * s, 20.0 * s))
	glow_light(body, Vector3(0, 1.5, 1.9), Color("ffc890"), 2.0, 5.0)


# ---------------------------------------------------------------- crupiê
# Aposta. O diabo da casa: quatro braços com garras, asas rasgadas, rabo e uma
# caça-níquel em chamas entre dois chifres no lugar da cabeça.

func _dealer(r: Node3D) -> void:
	var coat := Color("4a1a28")
	var dark := Color("170a12")
	var red := Color("b02432")
	var claw := Color("a8382e")
	var gold := Color("e0b85a")
	_shadow(r, Vector2(1.5, 1.05))
	var body := _part(r, "body", Vector3.ZERO)
	# asas abertas atrás
	for s: float in [-1.0, 1.0]:
		var wing := _part(body, "wing_l" if s < 0.0 else "wing_r", Vector3(0.14 * s, 1.36, -0.2))
		_slab(wing, [Vector2(0, 0.06), Vector2(0.5 * s, 0.62), Vector2(1.3 * s, 0.78), Vector2(1.12 * s, 0.32), Vector2(1.2 * s, -0.12), Vector2(0.86 * s, 0.0),
				Vector2(0.78 * s, -0.42), Vector2(0.5 * s, -0.16), Vector2(0.32 * s, -0.5), Vector2(0.12 * s, -0.24)], 0.035, Color("5e1622"))
		for tip: Vector2 in [Vector2(1.3, 0.78), Vector2(1.2, -0.12), Vector2(0.78, -0.42), Vector2(0.32, -0.5)]:
			_tube(wing, [Vector3(0.48 * s, 0.6, 0.02), Vector3(tip.x * s, tip.y, 0.03)], [0.035, 0.008], dark.lightened(0.12), 5)
		_tube(wing, [Vector3(0, 0, 0.02), Vector3(0.5 * s, 0.62, 0.03)], [0.06, 0.045], dark.lightened(0.12), 6)
		_spike(wing, Vector3(0.5 * s, 0.6, 0.03), Vector3(0.54 * s, 0.84, 0.06), 0.04, BONE)
	# pernas de bode, casaca e rabo com ponta de espada
	for s: float in [-1.0, 1.0]:
		_tube(body, [Vector3(0.11 * s, 0.9, 0), Vector3(0.15 * s, 0.56, 0.12), Vector3(0.13 * s, 0.24, -0.06), Vector3(0.13 * s, 0.1, 0.04)], [0.12, 0.1, 0.06, 0.06], dark.lightened(0.06))
		_spike(body, Vector3(0.13 * s, 0.13, 0.0), Vector3(0.14 * s, 0.0, 0.2), 0.085, INK)
		_slab(body, [Vector2(0.03 * s, 0.98), Vector2(0.28 * s, 0.98), Vector2(0.42 * s, 0.3), Vector2(0.3 * s, 0.4), Vector2(0.2 * s, 0.16)], 0.05, coat, Vector3(0, 0, -0.16))
	_tube(body, [Vector3(0, 0.85, -0.2), Vector3(0.3, 0.45, -0.4), Vector3(0.7, 0.4, -0.3), Vector3(0.86, 0.75, -0.24)], [0.06, 0.05, 0.035, 0.025], claw, 6)
	_slab(body, [Vector2(0.86, 0.72), Vector2(1.0, 0.86), Vector2(0.88, 1.08), Vector2(0.74, 0.88)], 0.05, claw, Vector3(0, 0, -0.23))
	_lathe(body, [[0.78, 0.21, 0.17], [0.98, 0.17, 0.14], [1.3, 0.28, 0.19], [1.48, 0.33, 0.2], [1.6, 0.13, 0.12]], coat, dark, 16)
	for s: float in [-1.0, 1.0]:  # ombreiras em ponta
		_spike(body, Vector3(0.26 * s, 1.44, 0), Vector3(0.56 * s, 1.62, 0.0), 0.13, coat.lightened(0.08))
	# colete, gravata e corrente
	_slab(body, [Vector2(-0.15, 1.42), Vector2(0.15, 1.42), Vector2(0.13, 0.86), Vector2(0.0, 0.74), Vector2(-0.13, 0.86)], 0.06, INK, Vector3(0, 0, 0.17))
	for x: float in [-0.095, 0.0, 0.095]:
		_crate(body, Vector3(0.022, 0.5, 0.07), Vector3(x, 1.1, 0.172), gold, Vector3.ZERO, 0.2)
	for s: float in [-1.0, 1.0]:
		_slab(body, [Vector2(0.0, 1.46), Vector2(0.14 * s, 1.54), Vector2(0.14 * s, 1.38)], 0.07, red, Vector3(0, 0, 0.23))

	# a caça-níquel
	var head := _part(body, "head", Vector3(0, 1.66, 0.03))
	head.rotation_degrees.x = -26.0
	head.scale = Vector3.ONE * 1.2
	_tube(body, [Vector3(0, 1.52, 0), Vector3(0, 1.72, 0.02)], [0.08, 0.07], IRON)
	_crate(head, Vector3(0.72, 0.62, 0.42), Vector3(0, 0.36, 0), Color("4a121c"))
	_crate(head, Vector3(0.78, 0.07, 0.48), Vector3(0, 0.67, 0), BRASS_DARK)
	_crate(head, Vector3(0.6, 0.31, 0.06), Vector3(0, 0.45, 0.2), INK)
	for y: float in [0.295, 0.605]:
		_crate(head, Vector3(0.64, 0.035, 0.08), Vector3(0, y, 0.22), gold, Vector3.ZERO, 0.25)
	for x: float in [-0.32, 0.32, -0.103, 0.103]:
		_crate(head, Vector3(0.03, 0.32, 0.08), Vector3(x, 0.45, 0.225), gold, Vector3.ZERO, 0.25)
	for i in 3:
		var reel := _part(head, "reel_%d" % i, Vector3(-0.206 + i * 0.206, 0.45, 0.09))
		for f in 6:
			var a := TAU * f / 6.0
			var plate := _crate(reel, Vector3(0.165, 0.16, 0.02), Vector3(0, sin(a), cos(a)) * 0.14, Color("f2ead0"), Vector3(-rad_to_deg(a), 0, 0), 0.35)
			plate.name = "Face%d" % f
			var mark := _crate(reel, Vector3(0.08, 0.08, 0.02), Vector3(0, sin(a), cos(a)) * 0.153, [Color("c8202a"), Color("6a2ea8"),
					INK, Color("d89a1a"), Color("1f8a52"), INK][f], Vector3(-rad_to_deg(a), 0, 45.0 if f % 2 == 0 else 0.0), 0.5)
			mark.rotation_order = EULER_ORDER_XYZ
	# a boca abre abaixo da máquina, com o fogo lá dentro
	_crate(head, Vector3(0.6, 0.2, 0.1), Vector3(0, 0.17, 0.2), INK)
	_crate(head, Vector3(0.46, 0.09, 0.1), Vector3(0, 0.15, 0.215), Color("ff5a1f"), Vector3.ZERO, 1.9)
	_crate(head, Vector3(0.66, 0.09, 0.46), Vector3(0, 0.02, 0.03), Color("4a121c"))
	for i in 7:
		var x := -0.24 + i * 0.08
		_spike(head, Vector3(x, 0.275, 0.25), Vector3(x, 0.15 if i % 2 == 0 else 0.19, 0.28), 0.032, TOOTH)
		if i < 6:
			_spike(head, Vector3(x + 0.04, 0.05, 0.25), Vector3(x + 0.04, 0.15, 0.28), 0.028, TOOTH)
	# chifres de carneiro e a coroa de fogo
	for s: float in [-1.0, 1.0]:
		_tube(head, [Vector3(0.3 * s, 0.64, -0.02), Vector3(0.56 * s, 0.82, -0.04), Vector3(0.78 * s, 0.76, 0.02), Vector3(0.8 * s, 0.52, 0.14), Vector3(0.64 * s, 0.4, 0.24)],
				[0.13, 0.125, 0.1, 0.065, 0.0], BONE.darkened(0.28), 8)
		for k in 3:
			var at: Vector3 = [Vector3(0.44 * s, 0.74, -0.03), Vector3(0.6 * s, 0.82, -0.03), Vector3(0.74 * s, 0.78, 0.0)][k]
			_ball(head, at, 0.137 - k * 0.012, BONE.darkened(0.55), Vector3(0.3, 1, 1))
	for i in 5:
		var x := -0.24 + i * 0.12
		_flame(head, Vector3(x, 0.86 + 0.08 * (1.0 - absf(i - 2.0) * 0.5), 0.0), Vector2(0.26, 0.44 + 0.08 * (i % 2)))
	# alavanca: um osso com um olho na ponta
	var lever := _part(head, "lever", Vector3(0.42, 0.24, 0.1))
	_ball(lever, Vector3.ZERO, 0.07, gold)
	_tube(lever, [Vector3.ZERO, Vector3(0.12, 0.2, 0.06), Vector3(0.2, 0.34, 0.12)], [0.028, 0.024, 0.024], BONE)
	_ball(lever, Vector3(0.21, 0.4, 0.13), 0.085, Color("efe6d0"), Vector3.ONE, 0.4)
	_ball(lever, Vector3(0.22, 0.41, 0.2), 0.042, red, Vector3.ONE, 1.2)
	glow_light(head, Vector3(0, 0.5, 0.9), Color("ff6a3a"), 1.8, 4.0)

	# quatro braços: leque, moeda, baralho e o que chama
	var fan := _part(body, "arm_fan", Vector3(-0.3, 1.42, 0.02))
	_tube(fan, [Vector3.ZERO, Vector3(-0.4, -0.14, 0.12), Vector3(-0.6, 0.14, 0.34)], [0.09, 0.075, 0.055], coat.lightened(0.06))
	_ball(fan, Vector3(-0.61, 0.19, 0.36), 0.07, claw)
	for i in 5:
		var a := deg_to_rad(-44.0 + i * 22.0)
		var dir := Vector3(sin(a), cos(a), 0)
		_crate(fan, Vector3(0.16, 0.26, 0.016), Vector3(-0.61, 0.21, 0.38 + i * 0.012) + dir * 0.21, INK if i % 2 == 0 else red, Vector3(0, 0, -rad_to_deg(a)))
		_crate(fan, Vector3(0.06, 0.06, 0.02), Vector3(-0.61, 0.21, 0.386 + i * 0.012) + dir * 0.23, gold, Vector3(0, 0, 45.0 - rad_to_deg(a)), 0.6)
	var toss := _part(body, "arm_coin", Vector3(0.3, 1.42, 0.02))
	_tube(toss, [Vector3.ZERO, Vector3(0.38, -0.2, 0.12), Vector3(0.58, 0.02, 0.36)], [0.09, 0.075, 0.055], coat.lightened(0.06))
	_hand(toss, Vector3(0.59, 0.07, 0.39), Vector3(0.1, 0.5, 0.86).normalized(), claw, 0.15)
	var coin := _part(toss, "coin", Vector3(0.61, 0.3, 0.45))
	_tube(coin, [Vector3(0, 0, -0.015), Vector3(0, 0, 0.015)], [0.09, 0.09], Color("ffcf4a"), 8, 0.9)
	for s: float in [-1.0, 1.0]:
		var low := _part(body, "arm_low_l" if s < 0.0 else "arm_low_r", Vector3(0.24 * s, 1.18, 0.06))
		_tube(low, [Vector3.ZERO, Vector3(0.32 * s, -0.24, 0.12), Vector3(0.2 * s, -0.22, 0.5)], [0.08, 0.07, 0.05], coat.lightened(0.06))
		_hand(low, Vector3(0.2 * s, -0.21, 0.54), Vector3(-0.15 * s, -0.2, 0.95).normalized(), claw, 0.22)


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
