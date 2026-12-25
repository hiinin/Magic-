class_name DarkModels
extends RefCounted
## Inimigos básicos em 3D, na direção de fantasia sombria (nada de bicho
## fofo): slime sem olhos, esqueleto endemoniado, morcego esfolado e cogumelo
## de cadáver. Só o visual. Frente em +Z, pés em y = 0.
##
##   var e := DarkModels.build(&"esqueleto")
##   var forte := DarkModels.build(&"esqueleto", true)   # maior e cor de sangue
##
## As formas são malhas próprias (ossos afinando, corpos irregulares, asas
## recortadas) em vez de esferas lisas, com faces chapadas.

const TOON := preload("res://shaders/toon_char.gdshader")
const BLOB := preload("res://shaders/blob_shadow.gdshader")

const STRONG_SCALE := 1.3
const BLACK := Color("0d0710")
const TOOTH := Color("ddd5b0")
const CRYSTAL := Color("6a2ea8")
const CRYSTAL_LIGHT := Color("b478f0")

var _strong := false
var _mats := {}


static func build(kind: StringName, strong := false) -> Node3D:
	var b := DarkModels.new()
	b._strong = strong
	var root := Node3D.new()
	root.name = String(kind).to_pascal_case()
	match kind:
		&"slime":
			b._slime(root)
		&"esqueleto":
			b._skeleton(root)
		&"morcego":
			b._bat(root)
		&"cogumelo":
			b._mushroom(root)
	if strong:
		root.scale = Vector3.ONE * STRONG_SCALE
	return root


func _c(normal: String, strong: String) -> Color:
	return Color(strong if _strong else normal)


# ---------------------------------------------------------------- slime
# Sem olhos: um lodo podre com uma bocarra e os restos de quem engoliu.

func _slime(r: Node3D) -> void:
	_shadow(r, Vector2(1.15, 0.9))
	var body := _c("475524", "7a151a")
	var dark := _c("2a3819", "4a0a12")
	var light := _c("6c7c30", "a42c22")
	var bone := _c("bcb694", "b89086")

	var mouth_dir := Vector3(0, 0.42, 1).normalized()
	var mouth_up := Vector3(0, 1, -0.42).normalized()
	# ponto da pele do lodo na direção d, sem a boca
	var skin := func(d: Vector3) -> Vector3:
		var k := 1.0 + 0.13 * _noise(d, 0.0)
		k += 0.3 * pow(maxf(0.0, d.dot(Vector3(-0.55, 0.8, 0.0).normalized())), 8.0)
		k += 0.2 * pow(maxf(0.0, d.dot(Vector3(0.7, 0.55, -0.35).normalized())), 7.0)
		if d.y >= 0.0:
			return Vector3(d.x * 0.5, d.y * 0.54 + 0.05, d.z * 0.42) * k
		# embaixo vira uma poça esparramada
		var spread := 1.15 + 0.3 * absf(_noise(d, 2.0))
		return Vector3(d.x * 0.5 * spread, 0.02, d.z * 0.42 * spread)
	var shape := func(d: Vector3) -> Array:
		var p: Vector3 = skin.call(d)
		var mx := d.x
		var my := d.dot(mouth_up)
		var a := atan2(my, mx)
		var lim := 1.0 + 0.16 * sin(a * 7.0)
		if d.dot(mouth_dir) > 0.0 and Vector2(mx / 0.74, my / 0.44).length() < lim:
			return [p * 0.7 + Vector3(0, 0.02, 0), 1]
		return [p, 0]
	_blob(r, shape, [body, BLACK.lerp(Color("5a0814"), 0.45)], 18, 26)

	# presas na beirada da boca, apontando para dentro
	var center: Vector3 = skin.call(mouth_dir)
	var teeth := [[18.0, 0.55], [48.0, 0.42], [76.0, 0.72], [104.0, 0.5], [132.0, 0.68], [162.0, 0.45],
			[205.0, 0.5], [240.0, 0.62], [272.0, 0.38], [304.0, 0.66], [338.0, 0.46]]
	for t: Array in teeth:
		var a := deg_to_rad(t[0])
		var mx := cos(a) * 0.74
		var my := sin(a) * 0.44
		var d := (mouth_dir * sqrt(maxf(0.05, 1.0 - mx * mx - my * my)) + Vector3.RIGHT * mx
				+ mouth_up * my).normalized()
		var base: Vector3 = skin.call(d)
		var tip := base.lerp(center, t[1]) + mouth_dir * 0.07
		_spike(r, base, tip, 0.048, TOOTH)

	# osso comprido saindo do lodo e duas costelas
	var b0 := Vector3(-0.22, 0.4, -0.02)
	var b1 := Vector3(-0.56, 0.78, 0.05)
	_tube(r, [b0, b1], [0.035, 0.035], bone)
	_ball(r, b1 + Vector3(-0.045, 0.0, 0), 0.05, bone)
	_ball(r, b1 + Vector3(0.0, 0.055, 0), 0.05, bone)
	for i in 2:
		var x := 0.2 + i * 0.1
		_tube(r, [Vector3(x, 0.42, 0.0), Vector3(x + 0.14, 0.62 - i * 0.05, 0.08),
				Vector3(x + 0.26, 0.46 - i * 0.08, 0.2)], [0.03, 0.026, 0.008], bone)
	# bolhas e pingos
	for p: Vector3 in [Vector3(-0.3, 0.43, 0.2), Vector3(0.12, 0.6, 0.06), Vector3(0.4, 0.3, 0.18)]:
		_ball(r, p, 0.045, light)
	for p: Vector3 in [Vector3(-0.62, 0.03, 0.22), Vector3(0.64, 0.03, 0.05), Vector3(0.42, 0.03, 0.46),
			Vector3(-0.35, 0.03, -0.45)]:
		_ball(r, p, 0.08, dark, Vector3(1.0, 0.4, 1.0))
	_crystal(r, Vector3(0.2, 0.42, -0.14), Vector3(0.42, 0.92, -0.2), 0.075)


# ---------------------------------------------------------------- esqueleto
# Morto-vivo endemoniado: curvado, chifres, sobrancelha de osso cravada,
# presas, garras e um cutelo serrilhado.

func _skeleton(r: Node3D) -> void:
	_shadow(r, Vector2(1.0, 0.75))
	var bone := _c("9e9072", "984a3c")
	var lit := _c("bcb294", "b86a58")
	var shade := _c("7a6c5a", "6e2c2a")
	var cloth := _c("4a0f1e", "24060e")
	var claw := Color("e4dcc4")

	for s: float in [-1.0, 1.0]:
		# pernas arqueadas e pés em garra
		var hip := Vector3(0.1 * s, 0.7, -0.02)
		var knee := Vector3(0.22 * s, 0.4, 0.13)
		var ankle := Vector3(0.17 * s, 0.07, -0.03)
		_tube(r, [hip, knee], [0.055, 0.04], bone)
		_tube(r, [knee, ankle], [0.038, 0.03], bone)
		_ball(r, knee, 0.058, lit)
		for dx: float in [-0.07, 0.01, 0.09]:
			_tube(r, [ankle, ankle + Vector3(dx * s, -0.04, 0.12)], [0.028, 0.02], shade)
			_spike(r, ankle + Vector3(dx * s, -0.04, 0.12), ankle + Vector3(dx * 1.3 * s, -0.065, 0.19),
					0.022, claw)
		# bacia
		_tube(r, [Vector3(0, 0.68, -0.02), Vector3(0.13 * s, 0.75, 0.0), Vector3(0.1 * s, 0.68, 0.07)],
				[0.05, 0.042, 0.03], shade)

	# tudo acima da bacia sobe junto
	var up := Node3D.new()
	up.position.y = 0.14
	r.add_child(up)
	# coluna torta, vão escuro e costelas
	for i in 7:
		var y := 0.6 + i * 0.065
		var z := -0.07 + 0.035 * sin(i * 0.5)
		_box(up, Vector3(0.075, 0.05, 0.075), Vector3(0, y, z), bone if i % 2 == 0 else shade)
	_ball(up, Vector3(0, 0.83, 0.0), 0.15, BLACK, Vector3(1.15, 1.35, 0.6))
	var widths := [0.16, 0.22, 0.25, 0.23]
	for i in 4:
		var y := 0.71 + i * 0.085
		var w: float = widths[i]
		for s: float in [-1.0, 1.0]:
			if s > 0.0 and i == 1:  # uma costela quebrada
				_tube(up, [Vector3(0, y, -0.07), Vector3(w * 0.8, y + 0.02, -0.04)], [0.03, 0.012], shade)
				continue
			_tube(up, [Vector3(0, y + 0.02, -0.07), Vector3(w * s, y + 0.02, -0.02),
					Vector3(w * 0.82 * s, y - 0.015, 0.11), Vector3(0.04 * s, y - 0.05, 0.14)],
					[0.034, 0.033, 0.03, 0.02], bone)
	_crystal(up, Vector3(-0.02, 0.69, 0.05), Vector3(-0.08, 0.98, 0.19), 0.045)
	# clavículas e ombros com espinhos
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.29 * s, 1.03, -0.02)
		_tube(up, [Vector3(0, 0.99, 0.05), sh], [0.035, 0.042], bone)
		_ball(up, sh, 0.085, bone, Vector3(1.15, 0.9, 1.0))
		_spike(up, sh + Vector3(0.02 * s, 0.03, 0), sh + Vector3(0.2 * s, 0.24, -0.04), 0.055, lit)
		_spike(up, sh + Vector3(0.05 * s, 0.0, -0.02), sh + Vector3(0.23 * s, 0.07, -0.08), 0.04, shade)
		if _strong:
			_crystal(up, sh + Vector3(-0.04 * s, 0.02, -0.05), sh + Vector3(0.1 * s, 0.38, -0.12), 0.05)

	# braço livre comprido, com garras
	var elbow := Vector3(-0.45, 0.76, 0.03)
	var hand := Vector3(-0.48, 0.45, 0.17)
	_tube(up, [Vector3(-0.3, 1.01, -0.01), elbow], [0.042, 0.032], bone)
	_tube(up, [elbow, hand], [0.034, 0.028], bone)
	_ball(up, elbow, 0.05, lit)
	for dx: float in [-0.09, -0.01, 0.07]:
		var mid := hand + Vector3(dx, -0.11, 0.06)
		_tube(up, [hand, mid], [0.024, 0.018], bone)
		_spike(up, mid, mid + Vector3(dx * 0.2, -0.11, 0.05), 0.02, claw)

	# braço da arma, erguendo o cutelo
	var e2 := Vector3(0.49, 0.86, 0.02)
	var h2 := Vector3(0.5, 0.74, 0.24)
	_tube(up, [Vector3(0.3, 1.01, -0.01), e2], [0.042, 0.032], bone)
	_tube(up, [e2, h2], [0.034, 0.028], bone)
	_ball(up, e2, 0.05, lit)
	_ball(up, h2, 0.065, lit)
	var blade := Node3D.new()
	blade.position = h2
	blade.rotation_degrees = Vector3(-14, -12, -24)
	up.add_child(blade)
	_tube(blade, [Vector3(0, -0.17, 0), Vector3(0, 0.1, 0)], [0.028, 0.028], Color("4a2418"))
	_tube(blade, [Vector3(-0.09, 0.09, 0), Vector3(0.09, 0.09, 0)], [0.028, 0.028], Color("948c96"))
	_slab(blade, [Vector2(-0.04, 0.09), Vector2(-0.06, 0.34), Vector2(-0.1, 0.38), Vector2(-0.055, 0.42),
			Vector2(-0.11, 0.5), Vector2(-0.05, 0.53), Vector2(0.06, 0.74), Vector2(0.17, 0.58),
			Vector2(0.13, 0.44), Vector2(0.17, 0.38), Vector2(0.09, 0.3), Vector2(0.06, 0.09)],
			0.045, Color("6a626e"))
	_slab(blade, [Vector2(0.0, 0.34), Vector2(0.05, 0.6), Vector2(0.09, 0.52), Vector2(0.05, 0.28)],
			0.056, Color("6a1812"))

	# trapos
	_slab(up, [Vector2(-0.14, 0.58), Vector2(0.14, 0.58), Vector2(0.17, 0.25), Vector2(0.09, 0.34),
			Vector2(0.04, 0.16), Vector2(-0.01, 0.35), Vector2(-0.08, 0.22), Vector2(-0.1, 0.36),
			Vector2(-0.17, 0.28)], 0.03, cloth, Vector3(0, 0, 0.13))
	_slab(up, [Vector2(-0.14, 0.58), Vector2(0.14, 0.58), Vector2(0.14, 0.2), Vector2(0.03, 0.32),
			Vector2(-0.07, 0.18), Vector2(-0.14, 0.33)], 0.03, cloth.darkened(0.3), Vector3(0, 0, -0.11))
	_tube(up, [Vector3(-0.14, 0.58, 0.1), Vector3(0, 0.57, 0.15), Vector3(0.14, 0.58, 0.1)],
			[0.025, 0.025, 0.025], shade)

	_skull(up, bone, lit, shade)


## Cabeça baixa entre os ombros, levantada para o rosto aparecer de cima.
func _skull(r: Node3D, bone: Color, lit: Color, shade: Color) -> void:
	var head := Node3D.new()
	head.position = Vector3(0, 1.27, 0.07)
	head.rotation_degrees.x = -34.0
	head.scale = Vector3.ONE * 1.02
	r.add_child(head)
	var ember := _c("ff2a12", "ffc43a")
	_blob(head, func(d: Vector3) -> Array:
		var k := 1.0 + 0.05 * _noise(d, 4.0)
		# afina para o queixo
		var jaw := 1.0 - maxf(0.0, -d.y) * 0.4
		return [Vector3(d.x * 0.185 * jaw, d.y * 0.165, d.z * 0.165 * jaw) * k, 0], [bone], 10, 14)
	for s: float in [-1.0, 1.0]:
		# órbitas fundas com uma brasa
		_ball(head, Vector3(0.078 * s, -0.025, 0.14), 0.062, BLACK, Vector3(1.15, 0.8, 0.7))
		_ball(head, Vector3(0.072 * s, -0.035, 0.19), 0.028, ember, Vector3.ONE, 2.6)
		# sobrancelha em V: bem baixa no meio
		_tube(head, [Vector3(0.18 * s, 0.1, 0.08), Vector3(0.09 * s, 0.06, 0.16),
				Vector3(0.012 * s, 0.0, 0.178)], [0.024, 0.032, 0.026], lit)
		# maçãs do rosto
		_tube(head, [Vector3(0.16 * s, -0.03, 0.08), Vector3(0.07 * s, -0.075, 0.15)], [0.028, 0.022], shade)
		# chifres curvados
		_tube(head, [Vector3(0.12 * s, 0.1, 0.0), Vector3(0.27 * s, 0.2, -0.01),
				Vector3(0.32 * s, 0.37, 0.03), Vector3(0.25 * s, 0.5, 0.1)], [0.06, 0.048, 0.032, 0.006],
				shade if not _strong else Color("2a0c10"))
	_spike(head, Vector3(0, -0.035, 0.162), Vector3(0, -0.085, 0.168), 0.028, BLACK)
	# boca escancarada: maxilar solto, presas em cima e embaixo
	_box(head, Vector3(0.17, 0.085, 0.07), Vector3(0, -0.15, 0.085), BLACK)
	_tube(head, [Vector3(-0.11, -0.12, 0.05), Vector3(-0.07, -0.215, 0.12), Vector3(0, -0.23, 0.135),
			Vector3(0.07, -0.215, 0.12), Vector3(0.11, -0.12, 0.05)], [0.03, 0.033, 0.035, 0.033, 0.03], bone)
	for t: Array in [[-0.072, 0.062], [-0.026, 0.038], [0.026, 0.038], [0.072, 0.062]]:
		_spike(head, Vector3(t[0], -0.105, 0.145), Vector3(t[0], -0.105 - t[1], 0.165), 0.02, TOOTH)
	for t: Array in [[-0.05, 0.05], [0.0, 0.03], [0.05, 0.05]]:
		_spike(head, Vector3(t[0], -0.21, 0.135), Vector3(t[0], -0.21 + t[1], 0.158), 0.018, TOOTH)


# ---------------------------------------------------------------- morcego
# Esfolado: asas recortadas, costelas à mostra, boca aberta.

func _bat(r: Node3D) -> void:
	_shadow(r, Vector2(0.75, 0.5))
	var base := _c("56404c", "72141c")
	var mid := _c("33222e", "4a0a14")
	var mem := _c("3c1c32", "54101a")
	var bone := _c("8c787a", "b0584c")
	var claw := Color("cfc3ae")

	_tube(r, [Vector3(0, 0.46, -0.03), Vector3(0, 0.6, -0.01), Vector3(0, 0.76, 0.02), Vector3(0, 0.84, 0.05)],
			[0.035, 0.075, 0.13, 0.08], base, 7)
	for i in 3:
		var y := 0.63 + i * 0.06
		for s: float in [-1.0, 1.0]:
			_tube(r, [Vector3(0.012 * s, y - 0.02, 0.13), Vector3(0.09 * s, y, 0.1),
					Vector3(0.12 * s, y + 0.03, 0.02)], [0.014, 0.02, 0.012], bone)
	for s: float in [-1.0, 1.0]:
		# pernas penduradas com garras
		var foot := Vector3(0.1 * s, 0.34, 0.06)
		_tube(r, [Vector3(0.05 * s, 0.5, 0.0), foot], [0.028, 0.02], bone)
		for dx: float in [-0.035, 0.035]:
			_spike(r, foot, foot + Vector3(dx, -0.09, 0.05), 0.018, claw)
		# asa
		var wing := Node3D.new()
		wing.position = Vector3(0.09 * s, 0.76, -0.03)
		wing.rotation_degrees = Vector3(-40, 14.0 * s, 8.0 * s)
		r.add_child(wing)
		var m := func(x: float, y: float) -> Vector3:
			return Vector3(x * s, y, 0.0)
		var outline: Array = []
		for p: Vector2 in [Vector2(0, 0.06), Vector2(0.17, 0.27), Vector2(0.35, 0.4), Vector2(0.53, 0.32),
				Vector2(0.76, 0.1), Vector2(0.62, 0.09), Vector2(0.7, -0.24), Vector2(0.52, -0.07),
				Vector2(0.49, -0.34), Vector2(0.36, -0.1), Vector2(0.27, -0.29), Vector2(0.17, -0.08),
				Vector2(0.0, -0.16)]:
			outline.append(Vector2(p.x * s, p.y))
		_slab(wing, outline, 0.012, mem)
		# dobras escuras entre os dedos
		for tri: Array in [[Vector2(0.35, 0.38), Vector2(0.52, -0.05), Vector2(0.42, -0.02)],
				[Vector2(0.33, 0.36), Vector2(0.3, -0.12), Vector2(0.22, -0.02)]]:
			_slab(wing, [Vector2(tri[0].x * s, tri[0].y), Vector2(tri[1].x * s, tri[1].y),
					Vector2(tri[2].x * s, tri[2].y)], 0.02, mid)
		var knuckle: Vector3 = m.call(0.35, 0.4)
		_tube(wing, [m.call(0.0, 0.03), m.call(0.17, 0.27), knuckle], [0.04, 0.032, 0.026], bone)
		for tip: Vector2 in [Vector2(0.76, 0.1), Vector2(0.7, -0.24), Vector2(0.49, -0.34), Vector2(0.27, -0.29)]:
			_tube(wing, [knuckle, m.call(tip.x, tip.y)], [0.022, 0.01], bone)
		_spike(wing, knuckle, m.call(0.37, 0.53), 0.025, claw)

	var head := Node3D.new()
	head.position = Vector3(0, 0.95, 0.12)
	head.rotation_degrees.x = -32.0
	head.scale = Vector3.ONE * 1.35
	r.add_child(head)
	_blob(head, func(d: Vector3) -> Array:
		var k := 1.0 + 0.08 * _noise(d, 6.0)
		return [Vector3(d.x * 0.135, d.y * 0.12, d.z * 0.12) * k, 0], [base], 9, 12)
	var ember := _c("ff3418", "ffb02a")
	for s: float in [-1.0, 1.0]:
		_tube(head, [Vector3(0.075 * s, 0.07, 0), Vector3(0.15 * s, 0.2, -0.02), Vector3(0.18 * s, 0.33, -0.02)],
				[0.055, 0.035, 0.002], base, 5)
		_spike(head, Vector3(0.085 * s, 0.09, 0.03), Vector3(0.15 * s, 0.24, 0.0), 0.022, _c("8a4a52", "a83028"))
		_ball(head, Vector3(0.06 * s, 0.012, 0.096), 0.036, BLACK, Vector3(1.2, 0.85, 0.7))
		_ball(head, Vector3(0.056 * s, 0.008, 0.122), 0.017, ember, Vector3.ONE, 2.4)
		_tube(head, [Vector3(0.12 * s, 0.065, 0.07), Vector3(0.012 * s, 0.014, 0.125)], [0.022, 0.018], mid)
		_spike(head, Vector3(0.04 * s, -0.045, 0.115), Vector3(0.045 * s, -0.11, 0.135), 0.018, TOOTH)
		_spike(head, Vector3(0.022 * s, -0.11, 0.09), Vector3(0.026 * s, -0.065, 0.122), 0.014, TOOTH)
	_ball(head, Vector3(0, -0.075, 0.08), 0.062, BLACK, Vector3(1.1, 0.85, 0.7))
	_ball(head, Vector3(0, -0.095, 0.115), 0.026, Color("7a1018"), Vector3(1.2, 0.5, 0.8))
	_crystal(r, Vector3(0, 0.96, -0.02), Vector3(0.03, 1.3, -0.1), 0.05)


# ---------------------------------------------------------------- cogumelo
# Fungo de cadáver: chapéu podre e esfarrapado, sem olhos, o talo aberto
# numa boca cheia de dentes e raízes que viraram garras.

func _mushroom(r: Node3D) -> void:
	_shadow(r, Vector2(1.2, 0.85))
	var cap := _c("562834", "5e1412")
	var cap_dark := _c("2e1426", "46080e")
	var flesh := _c("8a7c70", "8a5a4e")
	var flesh_dark := _c("524648", "5a3432")
	var wart := Color("b4a88c")
	var claw := Color("d8cfb4")

	var skin := func(d: Vector3) -> Vector3:
		var k := 1.0 + 0.1 * _noise(d, 8.0)
		var waist := 1.0 - 0.18 * maxf(0.0, 1.0 - absf(d.y - 0.25) * 2.2)
		return Vector3(d.x * 0.29 * waist, d.y * 0.52, d.z * 0.26 * waist) * k + Vector3(0, 0.52, 0)
	_blob(r, func(d: Vector3) -> Array:
		var p: Vector3 = skin.call(d)
		var a := atan2(d.y + 0.12, d.x)
		if d.z > 0.0 and Vector2(d.x / 0.72, (d.y + 0.12) / 0.56).length() < 1.0 + 0.14 * sin(a * 6.0):
			return [Vector3(p.x * 0.8, p.y, p.z * 0.55), 1]
		return [p, 0], [flesh, BLACK.lerp(Color("5a0814"), 0.4)], 18, 22)
	# presas em volta da boca
	var center := Vector3(0, 0.45, 0.24)
	for t: Array in [[20.0, 0.5], [55.0, 0.45], [90.0, 0.62], [125.0, 0.45], [160.0, 0.55],
			[210.0, 0.5], [250.0, 0.5], [292.0, 0.55], [335.0, 0.45]]:
		var a := deg_to_rad(t[0])
		var dx := cos(a) * 0.72
		var dy := sin(a) * 0.56 - 0.12
		var base: Vector3 = skin.call(Vector3(dx, dy, sqrt(maxf(0.05, 1.0 - dx * dx - dy * dy))).normalized())
		_spike(r, base, base.lerp(center, t[1]) + Vector3(0, 0, 0.08), 0.048, TOOTH)
	_tube(r, [Vector3(0.02, 0.27, 0.25), Vector3(0.03, 0.08, 0.31)], [0.018, 0.008], _c("9ab04a", "e8a040"))

	# raízes: pernas e braços com garras
	for s: float in [-1.0, 1.0]:
		var knee := Vector3(0.36 * s, 0.13, 0.12)
		_tube(r, [Vector3(0.12 * s, 0.2, 0.0), knee, Vector3(0.52 * s, 0.03, 0.2)], [0.095, 0.06, 0.025], flesh_dark)
		_tube(r, [knee, Vector3(0.3 * s, 0.03, 0.34)], [0.045, 0.02], flesh_dark)
		_spike(r, Vector3(0.52 * s, 0.03, 0.2), Vector3(0.63 * s, 0.02, 0.27), 0.025, claw)
		_spike(r, Vector3(0.3 * s, 0.03, 0.34), Vector3(0.31 * s, 0.02, 0.45), 0.025, claw)
		var elbow := Vector3(0.46 * s, 0.48, 0.07)
		var hand := Vector3(0.54 * s, 0.24, 0.2)
		_tube(r, [Vector3(0.22 * s, 0.66, 0.0), elbow], [0.065, 0.045], flesh_dark)
		_tube(r, [elbow, hand], [0.048, 0.03], flesh)
		for dx: float in [-0.08, 0.01, 0.09]:
			_spike(r, hand, hand + Vector3(dx, -0.14, 0.08), 0.022, claw)

	var top := Node3D.new()
	top.position = Vector3(0, 1.1, -0.17)
	top.rotation_degrees = Vector3(-32, 0, -6)
	r.add_child(top)
	_blob(top, func(d: Vector3) -> Array:
		var p := atan2(d.z, d.x)
		var rim := 1.0 + 0.09 * sin(p * 5.0 + 1.0) + 0.05 * sin(p * 11.0)
		var droop := pow(1.0 - absf(d.y), 3.0) * (0.09 + 0.07 * sin(p * 7.0))
		if d.y < -0.05:
			return [Vector3(d.x * 0.56 * rim, d.y * 0.07 - droop, d.z * 0.5 * rim), 1]
		var v := Vector3(d.x * 0.57 * rim, maxf(d.y, 0.0) * 0.36 - droop, d.z * 0.51 * rim)
		# buracos podres
		for hole: Vector3 in [Vector3(0.55, 0.6, 0.55), Vector3(-0.75, 0.45, 0.2), Vector3(0.2, 0.85, -0.45)]:
			if d.distance_to(hole.normalized()) < 0.27:
				return [v * 0.86, 1]
		return [v * (1.0 + 0.05 * _noise(d, 10.0)), 0], [cap, cap_dark.darkened(0.35)], 16, 28)
	# fiapos de carne pendurados na aba
	for i in 16:
		var a := TAU * i / 16.0
		var rim := 1.0 + 0.09 * sin(a * 5.0 + 1.0) + 0.05 * sin(a * 11.0)
		var from := Vector3(cos(a) * 0.52 * rim, -0.07, sin(a) * 0.46 * rim)
		var length := 0.07 + 0.06 * float((i * 7) % 3)
		_tube(top, [from, from + Vector3(0, -length, 0.02)], [0.028, 0.006], flesh_dark, 4)
	# verrugas tortas
	for w: Array in [[-0.3, 0.24, 0.24, 0.06], [0.08, 0.34, 0.14, 0.045], [-0.08, 0.3, -0.18, 0.055],
			[0.38, 0.19, 0.2, 0.04], [-0.44, 0.14, -0.05, 0.045], [0.14, 0.2, 0.39, 0.05]]:
		_ball(top, Vector3(w[0], w[1], w[2]), w[3], wart, Vector3(1.2, 0.55, 0.9))
	_crystal(top, Vector3(0.26, 0.2, -0.1), Vector3(0.42, 0.62, -0.18), 0.065)
	_crystal(top, Vector3(0.36, 0.16, 0.02), Vector3(0.62, 0.38, 0.04), 0.045)
	if _strong:
		_crystal(top, Vector3(-0.25, 0.22, -0.12), Vector3(-0.44, 0.6, -0.2), 0.06)
	for p: Vector3 in [Vector3(-0.7, 0.75, 0.1), Vector3(0.72, 0.55, 0.15), Vector3(-0.62, 0.25, 0.3),
			Vector3(0.55, 1.2, -0.1)]:
		_ball(r, p, 0.028, _c("9ab04a", "e8a040"), Vector3.ONE, 1.2)


# ---------------------------------------------------------------- peças

## Ruído barato e sempre igual, em -1..1, para os corpos ficarem irregulares.
static func _noise(d: Vector3, seed_: float) -> float:
	return (sin(d.x * 7.3 + d.y * 3.1 + seed_) * sin(d.z * 6.1 - d.y * 4.7 + seed_ * 1.7)
			+ 0.5 * sin(d.x * 13.0 - d.z * 11.0 + d.y * 9.0 + seed_)) / 1.5


func _mat(col: Color, emission := 0.0) -> ShaderMaterial:
	var key := "%s/%.1f" % [col.to_html(), emission]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("self_light", 0.16)
	if emission > 0.0:
		m.set_shader_parameter("emission_color", col)
		m.set_shader_parameter("emission_energy", emission)
	_mats[key] = m
	return m


func _add(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, scl := Vector3.ONE,
		emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(col, emission)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _ball(parent: Node3D, pos: Vector3, radius: float, col: Color, scl := Vector3.ONE, emission := 0.0) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 8
	m.rings = 4
	_add(parent, m, col, pos, scl, emission)


func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(parent, m, col, pos)


## Cone torto de `from` até a ponta `to` (dentes, garras, espinhos).
func _spike(parent: Node3D, from: Vector3, to: Vector3, radius: float, col: Color) -> void:
	_tube(parent, [from, to], [radius, 0.0], col, 5)


func _crystal(parent: Node3D, from: Vector3, to: Vector3, radius: float) -> void:
	var shoulder := from.lerp(to, 0.68)
	_tube(parent, [from, shoulder, to], [radius * 0.8, radius, 0.0], CRYSTAL, 5, 0.35)
	var side := Vector3(-radius * 0.55, 0, radius * 0.75)
	_tube(parent, [from + side, shoulder + side, to], [radius * 0.22, radius * 0.25, 0.0], CRYSTAL_LIGHT, 4, 0.8)


## Tubo que passa pelos pontos, com um raio em cada um (ossos, chifres, raízes).
func _tube(parent: Node3D, pts: Array, radii: Array, col: Color, sides := 6, emission := 0.0) -> void:
	var rings: Array = []
	var u := Vector3.ZERO
	for i in pts.size():
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0:
			u = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
		else:
			u = (u - dir * u.dot(dir)).normalized()
		var v := dir.cross(u)
		var ring := PackedVector3Array()
		for j in sides:
			var a := TAU * j / sides
			ring.append(pts[i] + (u * cos(a) + v * sin(a)) * float(radii[i]))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in sides:
		var k := (j + 1) % sides
		for i in pts.size() - 1:
			_tri(st, rings[i][j], rings[i + 1][j], rings[i + 1][k])
			_tri(st, rings[i][j], rings[i + 1][k], rings[i][k])
		_tri(st, pts[0], rings[0][j], rings[0][k])
		_tri(st, pts[-1], rings[-1][k], rings[-1][j])
	st.generate_normals()
	_add(parent, st.commit(), col, Vector3.ZERO, Vector3.ONE, emission)


## Corpo irregular: `shape` recebe a direção a partir do centro e devolve
## [ponto, índice da cor]. Serve para lodo, caveira, chapéu e para afundar
## a boca (pontos puxados para dentro, pintados de outra cor).
func _blob(parent: Node3D, shape: Callable, colors: Array, lat: int, lon: int) -> void:
	var tools: Array[SurfaceTool] = []
	var used: Array[bool] = []
	for i in colors.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		tools.append(st)
		used.append(false)
	var dir := func(i: int, j: int) -> Vector3:
		var t := PI - PI * i / lat  # de baixo para cima
		var p := TAU * (j % lon) / lon
		return Vector3(sin(t) * cos(p), cos(t), -sin(t) * sin(p))
	for i in lat:
		for j in lon:
			var quad := [dir.call(i, j), dir.call(i + 1, j), dir.call(i + 1, j + 1), dir.call(i, j + 1)]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var pts: Array = []
				var mid := Vector3.ZERO
				for n: int in tri:
					pts.append(shape.call(quad[n])[0])
					mid += quad[n]
				# nos polos um dos triângulos não tem área
				if (pts[1] - pts[0]).cross(pts[2] - pts[0]).length_squared() < 1e-12:
					continue
				var surface: int = shape.call(mid.normalized())[1]
				_tri(tools[surface], pts[0], pts[1], pts[2])
				used[surface] = true
	for i in colors.size():
		if used[i]:
			tools[i].generate_normals()
			_add(parent, tools[i].commit(), colors[i])


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## Placa recortada no plano XY, com as duas faces (asa, lâmina, trapos).
func _slab(parent: Node3D, pts: Array, thickness: float, col: Color, offset := Vector3.ZERO) -> void:
	var poly := PackedVector2Array(pts)
	var idx := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [1, -1]:
		st.set_normal(Vector3(0, 0, side))
		for t in range(0, idx.size(), 3):
			var tri := [poly[idx[t]], poly[idx[t + 1]], poly[idx[t + 2]]]
			# sentido horário visto de quem olha a face (convenção do Godot)
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]) * side > 0.0:
				tri.reverse()
			for p: Vector2 in tri:
				st.add_vertex(Vector3(p.x, p.y, thickness * 0.5 * side))
	_add(parent, st.commit(), col, offset)


func _shadow(parent: Node3D, size: Vector2) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = BLOB
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position.y = 0.015
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
