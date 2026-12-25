class_name DarkModels
extends RefCounted
## Inimigos básicos em 3D, no clima de terror de Silent Hill (ferrugem, sangue
## seco, ataduras, couro costurado, nada de rosto humano), com desenhos nossos:
## massa de carne, carrasco esqueleto, morcego cego e cogumelo amarrado. Só o
## visual. Frente em +Z, pés em y = 0.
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
	var size := STRONG_SCALE if strong else 1.0
	if kind == &"esqueleto":
		size *= SKELETON_SCALE
	root.scale = Vector3.ONE * size
	return root


func _c(normal: String, strong: String) -> Color:
	return Color(strong if _strong else normal)


# ---------------------------------------------------------------- slime
# Sem olhos: uma massa de carne doente, costurada, com pregos enferrujados, uma
# bocarra e o braço de quem ela ainda não terminou de engolir.

func _slime(r: Node3D) -> void:
	_shadow(r, Vector2(1.15, 0.9))
	var body := _c("6e4a44", "6a161a")
	var dark := _c("442a2e", "400a10")
	var light := _c("926c5a", "962c24")
	var bone := _c("a89c84", "a47c72")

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

	# braço enfaixado saindo do topo, a mão ainda aberta
	var elbow := Vector3(-0.5, 0.72, 0.04)
	var wrist := Vector3(-0.48, 1.0, 0.14)
	_tube(r, [Vector3(-0.22, 0.4, -0.02), elbow, wrist], [0.085, 0.052, 0.035], bone)
	_tube(r, [Vector3(-0.33, 0.52, 0.0), Vector3(-0.46, 0.66, 0.03)], [0.085, 0.07], Color("9a917c"))
	for finger: Vector3 in [Vector3(-0.1, 0.06, 0.02), Vector3(-0.05, 0.14, 0.05), Vector3(0.02, 0.15, 0.07),
			Vector3(0.08, 0.1, 0.06)]:
		_tube(r, [wrist, wrist + finger, wrist + finger * 1.3 + Vector3(0, -0.03, 0.05)],
				[0.026, 0.018, 0.006], bone)
	# costuras tortas sobre a carne
	for seam: Array in [[Vector3(0.1, 1.0, 0.1), Vector3(0.75, 0.55, 0.3)],
			[Vector3(-0.9, 0.35, 0.15), Vector3(-0.35, 0.9, 0.2)]]:
		var last: Vector3 = skin.call((seam[0] as Vector3).normalized()) * 1.03
		for i in range(1, 6):
			var p: Vector3 = skin.call((seam[0] as Vector3).lerp(seam[1], i / 5.0).normalized()) * 1.03
			_tube(r, [last, p], [0.022, 0.022], BLACK, 4)
			var cross := (p - last).cross(p).normalized() * 0.05
			_tube(r, [p - cross, p + cross], [0.014, 0.014], Color("b8ac90"), 4)
			last = p
	# pregos de obra cravados
	for nail: Vector3 in [Vector3(0.55, 0.75, 0.2), Vector3(0.25, 0.9, -0.5), Vector3(-0.3, 0.6, -0.7)]:
		var at: Vector3 = skin.call(nail.normalized())
		var out := at + nail.normalized() * 0.22
		_tube(r, [at * 0.9, out], [0.026, 0.022], Color("6e3a22"))
		_ball(r, out, 0.045, Color("8a5030"), Vector3(1.0, 0.6, 1.0))
	# bolhas e pingos
	for p: Vector3 in [Vector3(-0.3, 0.43, 0.2), Vector3(0.12, 0.6, 0.06), Vector3(0.4, 0.3, 0.18)]:
		_ball(r, p, 0.045, light)
	for p: Vector3 in [Vector3(-0.62, 0.03, 0.22), Vector3(0.64, 0.03, 0.05), Vector3(0.42, 0.03, 0.46),
			Vector3(-0.35, 0.03, -0.45)]:
		_ball(r, p, 0.08, dark, Vector3(1.0, 0.4, 1.0))
	_crystal(r, Vector3(0.2, 0.42, -0.14), Vector3(0.4, 0.86, -0.2), 0.065)


# ---------------------------------------------------------------- esqueleto
# Carrasco morto-vivo: uma chapa de ferro pregada por cima dos olhos, chifre
# quebrado, correntes, avental de couro costurado e uma lâmina pesada demais
# para erguer, arrastada pelo chão. Montado com juntas: pose() faz andar.

const HIP_Y := 0.74
const BLADE_LENGTH := 1.6
const BLADE_WIDTH := 1.45  # alarga a lâmina toda
const SKELETON_SCALE := 1.2

func _skeleton(r: Node3D) -> void:
	_shadow(r, Vector2(1.05, 0.8))
	var bone := _c("8a7e66", "7c3c32")
	var lit := _c("a89c80", "985246")
	var shade := _c("6a5c4c", "54201e")
	var leather := _c("4a2c20", "34100e")
	var rust := _c("6e3a22", "7a1c14")
	var iron := Color("575058")
	var wrap := _c("9a917c", "8a6a5c")
	var blood := Color("561210")
	var joints := {}

	# pernas: a esquerda pisa, a direita vem arrastada
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var hip := _joint(r, Vector3(0.12 * s, HIP_Y, -0.02))
		var knee := _joint(hip, Vector3(0.06 * s, -0.34, 0.09))
		_tube(hip, [Vector3.ZERO, knee.position], [0.06, 0.042], bone)
		_ball(knee, Vector3.ZERO, 0.06, lit)
		var ankle := Vector3(0.0, -0.34, -0.1)
		_tube(knee, [Vector3.ZERO, ankle], [0.042, 0.032], bone)
		for dx: float in [-0.07, 0.01, 0.08]:
			var toe := ankle + Vector3(dx, -0.035, 0.14)
			_tube(knee, [ankle, toe], [0.03, 0.022], shade)
			_spike(knee, toe, toe + Vector3(dx * 0.3, -0.025, 0.07), 0.022, Color("cfc3a8"))
		if s > 0.0:  # atadura suja na canela
			_tube(knee, [ankle * 0.25, ankle * 0.7], [0.056, 0.05], wrap)
		joints["hip_" + side] = hip
		joints["knee_" + side] = knee

	# bacia e avental de couro, comprido e rasgado
	var pelvis := _joint(r, Vector3(0, HIP_Y, 0))
	joints["pelvis"] = pelvis
	for s: float in [-1.0, 1.0]:
		_tube(pelvis, [Vector3(0, -0.02, -0.04), Vector3(0.14 * s, 0.06, 0.0), Vector3(0.1 * s, -0.01, 0.07)],
				[0.052, 0.044, 0.03], shade)
	var apron := _joint(pelvis, Vector3(0, 0.02, 0.13))
	apron.rotation_degrees.x = -8.0
	_slab(apron, [Vector2(-0.19, 0.04), Vector2(0.19, 0.04), Vector2(0.23, -0.46), Vector2(0.14, -0.38),
			Vector2(0.08, -0.56), Vector2(0.01, -0.42), Vector2(-0.09, -0.58), Vector2(-0.14, -0.4),
			Vector2(-0.23, -0.48)], 0.045, leather)
	for p: Array in [[-0.08, -0.14, 0.11, 0.1], [0.07, -0.3, 0.09, 0.13], [0.02, -0.07, 0.07, 0.05]]:
		_box(apron, Vector3(p[2], p[3], 0.052), Vector3(p[0], p[1], 0), blood)
	for i in 6:  # costura torta
		_box(apron, Vector3(0.05, 0.018, 0.06), Vector3(0.08 + 0.012 * (i % 2), -0.02 - i * 0.065, 0), wrap)
	_tube(pelvis, [Vector3(-0.2, 0.06, 0.1), Vector3(0, 0.05, 0.17), Vector3(0.2, 0.06, 0.1)],
			[0.032, 0.032, 0.032], rust)

	# tronco curvado para a frente
	var torso := _joint(r, Vector3(0, HIP_Y + 0.02, -0.02))
	torso.rotation_degrees.x = 10.0
	joints["torso"] = torso
	for i in 7:
		var y := 0.02 + i * 0.068
		_box(torso, Vector3(0.08, 0.052, 0.08), Vector3(0, y, -0.08), bone if i % 2 == 0 else shade)
		_spike(torso, Vector3(0, y, -0.11), Vector3(0, y + 0.04, -0.2), 0.028, rust)
	_ball(torso, Vector3(0, 0.3, -0.01), 0.16, BLACK, Vector3(1.15, 1.35, 0.62))
	var widths := [0.17, 0.23, 0.27, 0.25]
	for i in 4:
		var y := 0.15 + i * 0.088
		var w: float = widths[i]
		for s: float in [-1.0, 1.0]:
			if s > 0.0 and i == 1:  # uma costela quebrada
				_tube(torso, [Vector3(0, y, -0.08), Vector3(w * 0.8, y + 0.02, -0.04)], [0.032, 0.012], shade)
				continue
			_tube(torso, [Vector3(0, y + 0.02, -0.08), Vector3(w * s, y + 0.02, -0.02),
					Vector3(w * 0.82 * s, y - 0.015, 0.12), Vector3(0.04 * s, y - 0.05, 0.15)],
					[0.035, 0.034, 0.031, 0.02], bone)
	_crystal(torso, Vector3(-0.02, 0.14, 0.05), Vector3(-0.08, 0.42, 0.2), 0.045)
	_chain(torso, Vector3(-0.28, 0.47, 0.05), Vector3(0.04, 0.24, 0.23), iron)
	_chain(torso, Vector3(0.04, 0.24, 0.23), Vector3(0.22, 0.04, 0.12), iron)
	if _strong:
		_chain(torso, Vector3(0.28, 0.47, 0.05), Vector3(-0.22, 0.08, 0.14), iron)

	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.31 * s, 0.47, -0.02)
		_tube(torso, [Vector3(0, 0.43, 0.05), sh], [0.038, 0.046], bone)
		_ball(torso, sh, 0.09, bone, Vector3(1.15, 0.9, 1.0))
		# ferro cravado nos ombros
		_spike(torso, sh + Vector3(0.01 * s, 0.03, 0), sh + Vector3(0.1 * s, 0.25, -0.06), 0.035, rust)
		_spike(torso, sh + Vector3(0.05 * s, 0.01, -0.02), sh + Vector3(0.2 * s, 0.1, -0.1), 0.03, rust)
		if _strong:
			_crystal(torso, sh + Vector3(-0.08 * s, 0.02, -0.08), sh + Vector3(0.04 * s, 0.4, -0.2), 0.05)

	# braço esquerdo solto, enfaixado, com garras quase no chão
	var arm := _joint(torso, Vector3(-0.32, 0.45, -0.01))
	joints["arm_l"] = arm
	var elbow := Vector3(-0.1, -0.33, 0.04)
	var hand := Vector3(-0.11, -0.66, 0.1)
	_tube(arm, [Vector3.ZERO, elbow], [0.044, 0.034], bone)
	_tube(arm, [elbow, hand], [0.036, 0.03], bone)
	_tube(arm, [elbow.lerp(hand, 0.1), elbow.lerp(hand, 0.62)], [0.052, 0.048], wrap)
	_tube(arm, [elbow.lerp(hand, 0.62), elbow.lerp(hand, 0.62) + Vector3(-0.07, -0.16, 0.02)], [0.02, 0.008], wrap)
	for dx: float in [-0.08, -0.01, 0.06]:
		var mid := hand + Vector3(dx, -0.11, 0.05)
		_tube(arm, [hand, mid], [0.026, 0.02], bone)
		_spike(arm, mid, mid + Vector3(dx * 0.2, -0.12, 0.05), 0.022, Color("cfc3a8"))

	# braço direito esticado para trás, segurando o cabo
	var grip := _joint(torso, Vector3(0.32, 0.45, -0.01))
	var e2 := Vector3(0.14, -0.27, -0.02)
	var h2 := Vector3(0.18, -0.52, -0.08)
	_tube(grip, [Vector3.ZERO, e2], [0.05, 0.038], bone)
	_tube(grip, [e2, h2], [0.042, 0.034], bone)
	_ball(grip, e2, 0.055, lit)
	_ball(grip, h2, 0.075, lit)
	_chain(grip, e2, h2 + Vector3(0.02, -0.02, 0), iron)
	joints["arm_r"] = grip
	joints["hand"] = _joint(grip, h2)

	joints["head"] = _head_iron(torso, bone, lit, shade, rust, wrap)
	joints["blade"] = _great_blade(r, rust, blood)
	var sparks := _joint(r, Vector3.ZERO)
	for i in 6:
		_box(sparks, Vector3.ONE * 0.035, Vector3.ZERO, Color("ffb43a"))
		sparks.get_child(i).material_override = _mat(Color("ffb43a") if i % 2 == 0 else Color("ff6a1a"), 2.6)
	joints["sparks"] = sparks
	r.set_meta("joints", joints)
	pose(r, 0.0)


## Cabeça caída para a frente: caveira com uma chapa enferrujada pregada por
## cima dos olhos (só uma brasa na fresta), um chifre inteiro e outro quebrado.
func _head_iron(torso: Node3D, bone: Color, lit: Color, shade: Color, rust: Color, wrap: Color) -> Node3D:
	var neck := _joint(torso, Vector3(0, 0.63, 0.02))
	var head := _joint(neck, Vector3(0, 0.09, 0.04))
	head.scale = Vector3.ONE * 0.92
	head.rotation_degrees.x = -36.0  # o tronco inclina 10, o rosto volta para cima
	_tube(neck, [Vector3(0, -0.12, -0.14), Vector3(0, 0.06, 0.04)], [0.06, 0.05], shade)
	_blob(head, func(d: Vector3) -> Array:
		var k := 1.0 + 0.05 * _noise(d, 4.0)
		var jaw := 1.0 - maxf(0.0, -d.y) * 0.4
		return [Vector3(d.x * 0.17 * jaw, d.y * 0.175, d.z * 0.165 * jaw) * k, 0], [bone], 10, 14)
	# chapa torta sobre os olhos, com fresta
	var plate := _joint(head, Vector3(0, 0.035, 0.155))
	plate.rotation_degrees.z = -8.0
	_slab(plate, [Vector2(-0.19, 0.1), Vector2(0.18, 0.12), Vector2(0.2, -0.04), Vector2(0.09, -0.05),
			Vector2(0.04, -0.09), Vector2(-0.02, -0.045), Vector2(-0.18, -0.07)], 0.05, rust.darkened(0.45))
	_box(plate, Vector3(0.21, 0.042, 0.062), Vector3(0.02, 0.0, 0), BLACK)
	_box(plate, Vector3(0.05, 0.036, 0.074), Vector3(0.075, 0.0, 0), BLACK)
	_ball(plate, Vector3(0.075, 0.0, 0.035), 0.027, _c("ff2a12", "ffc43a"), Vector3.ONE, 2.8)
	for p: Vector2 in [Vector2(-0.15, 0.065), Vector2(0.14, 0.08), Vector2(-0.14, -0.04), Vector2(0.16, -0.015)]:
		_spike(plate, Vector3(p.x, p.y, 0.02), Vector3(p.x * 1.15, p.y * 1.15, 0.11), 0.022, Color("948c96"))
	# boca escancarada
	_box(head, Vector3(0.17, 0.09, 0.07), Vector3(0, -0.145, 0.085), BLACK)
	_tube(head, [Vector3(-0.11, -0.11, 0.05), Vector3(-0.07, -0.225, 0.12), Vector3(0, -0.245, 0.135),
			Vector3(0.07, -0.225, 0.12), Vector3(0.11, -0.11, 0.05)], [0.03, 0.033, 0.035, 0.033, 0.03], bone)
	for t: Array in [[-0.072, 0.066], [-0.026, 0.04], [0.026, 0.05], [0.072, 0.066]]:
		_spike(head, Vector3(t[0], -0.1, 0.145), Vector3(t[0], -0.1 - t[1], 0.168), 0.022, TOOTH)
	for t: Array in [[-0.05, 0.055], [0.0, 0.032], [0.05, 0.055]]:
		_spike(head, Vector3(t[0], -0.225, 0.135), Vector3(t[0], -0.225 + t[1], 0.16), 0.019, TOOTH)
	_tube(head, [Vector3(-0.17, 0.11, 0.06), Vector3(0, 0.155, 0.1), Vector3(0.17, 0.1, 0.05)],
			[0.028, 0.032, 0.028], wrap)
	var horn := shade if not _strong else Color("2a0c10")
	_tube(head, [Vector3(-0.12, 0.11, -0.02), Vector3(-0.27, 0.22, -0.03), Vector3(-0.31, 0.38, 0.02),
			Vector3(-0.23, 0.5, 0.09)], [0.062, 0.05, 0.033, 0.006], horn)
	if _strong:
		_tube(head, [Vector3(0.12, 0.11, -0.02), Vector3(0.27, 0.22, -0.03), Vector3(0.31, 0.38, 0.02),
				Vector3(0.23, 0.5, 0.09)], [0.062, 0.05, 0.033, 0.006], horn)
	else:  # quebrado
		_tube(head, [Vector3(0.12, 0.11, -0.02), Vector3(0.24, 0.2, -0.03), Vector3(0.27, 0.25, -0.01)],
				[0.062, 0.05, 0.04], horn)
	return head


## A lâmina: ferro enferrujado, larga, com a ponta quebrada em gancho. Desenhada
## do cabo (y = 0) até a ponta (y = BLADE_LENGTH); pose() a deita até o chão.
func _great_blade(r: Node3D, rust: Color, blood: Color) -> Node3D:
	var blade := _joint(r, Vector3.ZERO)
	var steel := _c("b0a8a2", "b48a84")
	var metal := _c("564e54", "4e343a")
	_tube(blade, [Vector3(0, -0.16, 0), Vector3(0, 0.22, 0)], [0.036, 0.036], Color("3a2018"))
	_tube(blade, [Vector3(-0.15, 0.22, 0), Vector3(0.13, 0.2, 0)], [0.04, 0.032], Color("4a4248"))
	_slab(blade, [Vector2(-0.08, 0.22), Vector2(-0.11, 0.62), Vector2(-0.17, 0.68), Vector2(-0.12, 0.76),
			Vector2(-0.16, 1.1), Vector2(-0.11, 1.15), Vector2(-0.19, 1.4), Vector2(-0.06, 1.6),
			Vector2(0.02, 1.42), Vector2(0.22, 1.54), Vector2(0.25, 1.3), Vector2(0.14, 0.7),
			Vector2(0.08, 0.22)], 0.05, metal)
	for patch: Array in [[Vector2(-0.11, 0.28), Vector2(0.02, 0.3), Vector2(-0.03, 0.52), Vector2(-0.1, 0.46)],
			[Vector2(-0.14, 0.86), Vector2(-0.02, 0.92), Vector2(0.03, 1.16), Vector2(-0.1, 1.08)],
			[Vector2(0.08, 1.2), Vector2(0.17, 1.28), Vector2(0.13, 1.46), Vector2(0.05, 1.36)]]:
		_slab(blade, patch, 0.064, rust)
	# fio gasto e sangue seco
	_slab(blade, [Vector2(0.075, 0.24), Vector2(0.135, 0.7), Vector2(0.245, 1.3), Vector2(0.215, 1.5),
			Vector2(0.17, 1.28), Vector2(0.08, 0.68), Vector2(0.035, 0.24)], 0.062, steel)
	for quad: Array in [[Vector2(-0.14, 1.34), Vector2(-0.06, 1.57), Vector2(0.01, 1.3), Vector2(-0.08, 1.12)],
			[Vector2(0.0, 0.8), Vector2(0.09, 0.98), Vector2(0.04, 0.55), Vector2(-0.05, 0.62)]]:
		_slab(blade, quad, 0.066, blood)
	for y: float in [0.34, 0.5]:
		_ball(blade, Vector3(-0.03, y, 0.03), 0.028, Color("948c96"))
	if _strong:
		blade.set_meta("size", 1.12)
	return blade


## Passo arrastado do esqueleto; `phase` de 0 a 1 é um ciclo inteiro.
static func pose(model: Node3D, phase: float) -> void:
	if not model.has_meta("joints"):
		return
	var j: Dictionary = model.get_meta("joints")
	var a := TAU * phase
	var step := sin(a)
	# a perna boa levanta; a outra quase não sai do chão
	(j["hip_l"] as Node3D).rotation_degrees.x = -30.0 * step
	(j["knee_l"] as Node3D).rotation_degrees.x = 34.0 * maxf(0.0, cos(a))
	(j["hip_r"] as Node3D).rotation_degrees.x = 13.0 * step + 8.0
	(j["knee_r"] as Node3D).rotation_degrees.x = 10.0 * maxf(0.0, -cos(a))
	var bob := -0.05 * absf(step)
	(j["pelvis"] as Node3D).position.y = HIP_Y + bob
	var torso: Node3D = j["torso"]
	torso.position.y = HIP_Y + 0.02 + bob
	torso.rotation_degrees = Vector3(10.0 + 5.0 * absf(step), -9.0 * step, 6.0 * step)
	(j["arm_l"] as Node3D).rotation_degrees = Vector3(-24.0 + 9.0 * step, 0, -4.0)
	(j["arm_r"] as Node3D).rotation_degrees = Vector3(-6.0 * step, 0, 0)
	# a cabeça dá um tranco seco de vez em quando
	var twitch := 0.0
	if phase > 0.55 and phase < 0.8:
		twitch = 20.0 if fmod(phase * 24.0, 2.0) < 1.0 else 9.0
	(j["head"] as Node3D).rotation_degrees = Vector3(-36.0 + 4.0 * step, 0, -10.0 - twitch)

	# a lâmina vai da mão até o chão, para trás
	var blade: Node3D = j["blade"]
	var size: float = blade.get_meta("size", 1.0)
	var length := BLADE_LENGTH * size
	var hand: Node3D = j["hand"]
	var at: Vector3 = torso.transform * (j["arm_r"] as Node3D).transform * hand.position
	var rise := at.y - 0.04
	var reach := sqrt(maxf(0.01, length * length - rise * rise))
	var back := Vector3(0.55 + 0.04 * sin(a * 3.0), 0, -0.83).normalized()
	var tip := Vector3(at.x, 0.04, at.z) + back * reach
	var along := (tip - at).normalized()
	var face := Vector3(0.12, 0.77, 0.63)  # a chapa olha para a câmera
	face = (face - along * face.dot(along)).normalized()
	var basis := Basis(along.cross(face), along, face)
	blade.transform = Transform3D(basis.scaled_local(Vector3(size * BLADE_WIDTH, size, size)), at)
	model.set_meta("tip", tip)
	# faíscas onde a ponta raspa
	var sparks: Node3D = j["sparks"]
	var frame := int(phase * 12.0 + 0.5)
	for i in sparks.get_child_count():
		var k := float((frame * 7 + i * 13) % 11) / 11.0
		var spread := Vector3(back.z, 0, -back.x) * (float((frame * 5 + i * 3) % 7) / 7.0 - 0.5) * 0.3
		(sparks.get_child(i) as Node3D).position = tip + back * k * 0.28 + spread + Vector3(0, 0.03 + k * 0.14, 0)


## Risco que a ponta deixa no chão entre dois pontos (no mundo), ou null se
## eles forem quase iguais. Quem chama adiciona na cena e apaga depois.
static func furrow(from: Vector3, to: Vector3) -> MeshInstance3D:
	var d := to - from
	d.y = 0.0
	if d.length() < 0.01:
		return null
	var m := BoxMesh.new()
	m.size = Vector3(0.07, 0.012, d.length() + 0.04)
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("albedo", Color("120a0a"))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.transform = Transform3D(Basis.looking_at(d.normalized()), Vector3((from.x + to.x) * 0.5, 0.012,
			(from.z + to.z) * 0.5))
	return mi


# ---------------------------------------------------------------- morcego
# Cego e esfolado: a cabeça enrolada em atadura (sem rosto, só a boca), asas
# remendadas e uma corrente presa na perna.

func _bat(r: Node3D) -> void:
	_shadow(r, Vector2(0.75, 0.5))
	var base := _c("66504a", "6a1a1a")
	var mid := _c("3c2a2a", "440c10")
	var mem := _c("46242a", "4e0e12")
	var bone := _c("8a7a70", "a0544a")
	var wrap := _c("a39a84", "94766a")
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
		# remendo costurado
		_slab(wing, [Vector2(0.4 * s, 0.2), Vector2(0.55 * s, 0.16), Vector2(0.53 * s, 0.03),
				Vector2(0.41 * s, 0.05)], 0.024, wrap.darkened(0.35))
		for i in 3:
			_box(wing, Vector3(0.05, 0.016, 0.034), Vector3(0.4 * s, 0.17 - i * 0.05, 0), BLACK)

	var head := Node3D.new()
	head.position = Vector3(0, 0.95, 0.12)
	head.rotation_degrees.x = -32.0
	head.scale = Vector3.ONE * 1.35
	r.add_child(head)
	_blob(head, func(d: Vector3) -> Array:
		var k := 1.0 + 0.08 * _noise(d, 6.0)
		return [Vector3(d.x * 0.135, d.y * 0.12, d.z * 0.12) * k, 0], [base], 9, 12)
	for s: float in [-1.0, 1.0]:
		_tube(head, [Vector3(0.075 * s, 0.07, 0), Vector3(0.15 * s, 0.2, -0.02), Vector3(0.18 * s, 0.33, -0.02)],
				[0.055, 0.035, 0.002], base, 5)
		_spike(head, Vector3(0.04 * s, -0.045, 0.115), Vector3(0.045 * s, -0.12, 0.135), 0.02, TOOTH)
		_spike(head, Vector3(0.022 * s, -0.115, 0.09), Vector3(0.026 * s, -0.062, 0.122), 0.015, TOOTH)
	# atadura enrolada onde deviam estar os olhos, com sangue vazando
	for band: Array in [[0.045, 0.02], [0.005, -0.015]]:
		_tube(head, [Vector3(-0.135, band[0], 0.0), Vector3(-0.09, band[0] + band[1], 0.1),
				Vector3(0, band[0], 0.135), Vector3(0.09, band[0] - band[1], 0.1),
				Vector3(0.135, band[0], 0.0)], [0.028, 0.03, 0.032, 0.03, 0.028], wrap)
	_ball(head, Vector3(0.055, 0.018, 0.152), 0.022, Color("561210"))
	_tube(head, [Vector3(-0.12, 0.03, 0.03), Vector3(-0.2, -0.08, 0.0), Vector3(-0.19, -0.2, 0.02)],
			[0.022, 0.016, 0.006], wrap, 4)
	_ball(head, Vector3(0, -0.075, 0.08), 0.066, BLACK, Vector3(1.15, 0.9, 0.7))
	_ball(head, Vector3(0, -0.095, 0.115), 0.026, Color("7a1018"), Vector3(1.2, 0.5, 0.8))
	# corrente arrebentada na perna
	_chain(r, Vector3(-0.1, 0.34, 0.06), Vector3(-0.26, 0.12, 0.1), Color("575058"))
	_crystal(r, Vector3(0, 0.96, -0.02), Vector3(0.03, 1.3, -0.1), 0.05)


# ---------------------------------------------------------------- cogumelo
# Um corpo que o fungo tomou, ainda preso numa camisa de força: sem braços, sem
# rosto, correias de couro, a boca aberta no peito e o chapéu podre por cima.

func _mushroom(r: Node3D) -> void:
	_shadow(r, Vector2(1.2, 0.85))
	var cap := _c("4c2a26", "561210")
	var cap_dark := _c("2a1416", "400808")
	var flesh := _c("8a8070", "7e5448")
	var flesh_dark := _c("514640", "522c28")
	var strap := _c("261410", "180606")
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

	# correias da camisa de força, com fivelas
	for band: Array in [[0.8, 0.76], [0.2, 0.17]]:
		var last: Vector3
		for i in 17:
			var a := TAU * i / 16.0
			var y := lerpf(band[0], band[1], 0.5 - 0.5 * cos(a))
			var p := Vector3(sin(a) * 0.29, y, cos(a) * 0.27)
			if i > 0:
				_tube(r, [last, p], [0.04, 0.04], strap, 4)
			last = p
		_box(r, Vector3(0.09, 0.075, 0.04), Vector3(0.12, band[1] + 0.005, 0.27), Color("8a7a58"))
		_box(r, Vector3(0.04, 0.032, 0.05), Vector3(0.12, band[1] + 0.005, 0.27), BLACK)
	# os braços ficaram presos por dentro: só o volume cruzado aparece
	for s: float in [-1.0, 1.0]:
		_tube(r, [Vector3(0.25 * s, 0.72, 0.02), Vector3(0.32 * s, 0.45, 0.1), Vector3(0.2 * s, 0.28, 0.2)],
				[0.075, 0.072, 0.045], flesh if s < 0.0 else flesh_dark)
		_tube(r, [Vector3(0.33 * s, 0.5, 0.1), Vector3(0.4 * s, 0.3, 0.14), Vector3(0.37 * s, 0.1, 0.16)],
				[0.03, 0.026, 0.01], strap, 4)
	_box(r, Vector3(0.1, 0.13, 0.03), Vector3(-0.19, 0.62, 0.22), Color("561210"))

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

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Corrente: elos virados um sim, um não.
func _chain(parent: Node3D, from: Vector3, to: Vector3, col: Color) -> void:
	var count := maxi(2, int(from.distance_to(to) / 0.055))
	for i in count + 1:
		var size := Vector3(0.05, 0.03, 0.03) if i % 2 == 0 else Vector3(0.028, 0.052, 0.028)
		_box(parent, size, from.lerp(to, float(i) / count), col.lightened(0.25) if i % 2 == 0 else col)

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
