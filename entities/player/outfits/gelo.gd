@tool
extends RefCounted
## Criomante (gelo): alto e fino. Coroa de pontas de gelo, cabelo branco, véu no lugar da
## barba, mangas largas e um vestido que arrasta uma cauda. Não anda: desliza.
##
## Tem dois feitios. No jogo, visto de cima e pequeno, tudo é grosso, liso e aceso. Na
## telinha (`tall`), visto de perto, entram a fenda, o bordado, os losangos e as trombetas.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const DEEP := Color("27418e")
const NAVY := Color("131f58")
const SKY := Color("70caf0")
const SNOW := Color("f4fbff")
const LILAC := Color("b9c0ea")
const BLUE := Color("223f70")   # o pano, no jogo
const FROST := 0.8              # quanto a neve e o gelo dele brilham no jogo


static func build(m: MageModel, _look: Dictionary) -> void:
	if m.tall:
		_gown(m)
		_sleeves(m)
		_head(m)
		_hair(m)
	else:
		m.light_cap = 1.8
		_dress(m)
		_cuffs(m)
		_mask(m)
		_locks(m)


# ---------------------------------------------------------------- no jogo

## Vestido em sino, claro, com panos azuis por cima: sobram a faixa da frente, os lados e a barra.
static func _dress(m: MageModel) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	Parts.boots(m, Color("24469c"), 0.16, NAVY, 0.95, Color("ffd84a"))
	m.part(spine, Shapes.lathe([[0.08, 0.27], [0.15, 0.21], [0.165, 0.13], [0.13, 0.0]], 14), BLUE)
	m.part(waist, Shapes.lathe([[0.11, 0.1], [0.15, 0.02], [0.228, -0.14], [0.3, -0.29], [0.335, -0.42]], 24, 0, 360, 0, 1, 1, 0.3), SKY, Vector3.ZERO, Vector3.ZERO, 0.3)
	m.part(waist, Shapes.lathe([[0.333, -0.41], [0.345, -0.445]], 24, 0, 360, 0, 1, 1, 0.3), SNOW, Vector3.ZERO, Vector3.ZERO, FROST)
	for arc: Vector2 in [Vector2(14, 66), Vector2(-66, -12)]:
		m.part(waist, Shapes.lathe([[0.12, 0.12], [0.162, 0.03], [0.24, -0.14], [0.305, -0.275]], 8, arc.x, arc.y, 0, 1, 1, 0.3), BLUE)
	m.part(waist, Shapes.lathe([[0.12, 0.12], [0.162, 0.03], [0.24, -0.14], [0.312, -0.29], [0.342, -0.39]], 16, 98, 262, 0, 1, 1, 0.3), BLUE)
	# a cauda nasce da barra e se arrasta atrás, larga, de beirada branca
	var train := m.joint(waist, "train")
	var near := func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(lerpf(256.0, 104.0, u))
		var ring := Vector3(sin(a), 0, cos(a))
		return Shapes.along([ring * 0.325 + Vector3.UP * -0.35, ring * 0.355 + Vector3(0, -0.415, -0.05),
				Vector3(lerpf(-0.33, 0.33, u), -0.425, -0.5)], v)
	var far := func(u: float, v: float) -> Vector3:
		var jag := 0.12 * absf(fposmod(u * 2.5, 1.0) - 0.5) * 2.0
		return Vector3(lerpf(-0.33, 0.33, u) * (1.0 + 0.08 * v), 0.012 * sin(v * 6.0), -(0.32 + jag) * v)
	var paint := func(u: float, _v: float) -> Color:
		return SNOW if absf(u - 0.5) > 0.42 else SKY
	m.part(train, Shapes.surf(near, 12, 6, paint, 0.15), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.4)
	var tail := m.joint(train, "train2", Vector3(0, -0.425, -0.5))
	m.part(tail, Shapes.surf(far, 15, 4, paint, 0.15), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.4)


## O braço todo é a manga, que abre em sino até a mão. A boca dela é clara.
static func _cuffs(m: MageModel) -> void:
	var spine: Node3D = m.joints.spine
	for s: int in [1, -1]:
		var arm := m.joint(spine, "arm_l" if s > 0 else "arm_r", Vector3(0.15 * s, 0.18, 0))
		m.part(arm, MageModel.sph(0.08, 10), BLUE)
		m.part(arm, Shapes.lathe([[0.075, 0.0], [0.085, -0.12], [0.135, -0.25]], 12, 0, 360, 0, 1, 1, 0.3), BLUE)
		m.part(arm, Shapes.lathe([[0.132, -0.24], [0.146, -0.28], [0.02, -0.29]], 12), SKY, Vector3.ZERO, Vector3.ZERO, 0.45)
		m.part(arm, MageModel.sph(0.05, 8), Color("7f9cf2"), Vector3(0, -MageModel.ARM, 0))
	m.joint(spine, "lantern")


## Viseira azul, dois olhos, um aro e poucas lascas grossas de gelo.
static func _mask(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	var hat: Node3D = m.joints.hat
	head.position.y = 0.21
	m.part(head, Shapes.lathe([[0.02, 0.28], [0.165, 0.24], [0.176, 0.12], [0.13, -0.05]], 14), NAVY)
	m.part(head, Shapes.lathe([[0.176, 0.25], [0.19, 0.14], [0.178, 0.03], [0.14, -0.05]], 12, -50, 50), Color("4f80dc"), Vector3.ZERO, Vector3.ZERO, 0.08)
	for s: int in [1, -1]:
		m.eyes.append(m.part(head, MageModel.box(0.082, 0.1, 0.03), Color("f0fdff"), Vector3(0.078 * s, 0.085, 0.183), Vector3.ZERO, 1.3))
	m.part(head, MageModel.box(0.035, 0.04, 0.02), SNOW, Vector3(0, 0.17, 0.186), Vector3.ZERO, 0.6)
	# o véu curto e o broche
	var beard := m.joint(head, "beard", Vector3(0, -0.03, 0.1))
	m.part(beard, Shapes.cloth([Vector3(-0.09, 0.0, 0.05), Vector3(-0.075, -0.09, 0.06), Vector3(-0.045, -0.22, 0.07)],
			[Vector3(0.09, 0.0, 0.05), Vector3(0.075, -0.09, 0.06), Vector3(0.045, -0.22, 0.07)], 4, 10,
			func(_u: float, v: float) -> Color: return Color("62a4f6") if v < 0.25 else (Color("d8fdff") if v < 0.5 else Color("a4c6fa")),
			0.4, Vector3(0, 0, 0.05)), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.3)
	# a coroa: uma ponta grande na frente e as outras abrindo em volta. O branco é a luz; o brilho é ciano
	hat.position = Vector3(0, 0.237, 0)
	m.part(hat, Shapes.lathe([[0.184, 0.07], [0.2, 0.0]], 14, 0, 360, 0, 1, 1, 0.2), Color("bdeefa"), Vector3.ZERO, Vector3.ZERO, 0.4)
	m.part(hat, Shapes.lathe([[0.01, 0.06], [0.185, 0.04]], 12), Color("39465f"))
	m.joint(m.joint(hat, "hat_t1"), "hat_t2")
	for k: Array in [[0.0, 0.58, 0.1, 0.0], [52.0, 0.34, 0.08, 0.34], [-52.0, 0.34, 0.08, 0.34], [24.0, 0.18, 0.046, 0.1],
			[100.0, 0.28, 0.065, 0.45], [-100.0, 0.28, 0.065, 0.45], [145.0, 0.28, 0.07, 0.2], [-145.0, 0.28, 0.07, 0.2]]:
		var a := deg_to_rad(k[0])
		var out := Vector3(sin(a), 0, cos(a))
		var big: bool = k[1] > 0.4
		var shard := m.part(hat, Shapes.crystal(k[1], k[2], Color("4fb4d0") if big else Color("356fa6"), Color("d6fdff"), 4, 0.45, 0.6, Vector3.ZERO,
				Color("56cbe2") if big else Color("5292c3")), Color.WHITE, out * 0.155 + Vector3.UP * 0.03, Vector3.ZERO, 0.5 if big else 0.25)
		(shard.material_override as ShaderMaterial).set_shader_parameter("emission_color", Color("48f0f4"))
		Parts.aim(shard, out * float(k[3]) + Vector3.UP)
		shard.rotate_object_local(Vector3.UP, deg_to_rad(37.0))  # uma face na luz e outra na sombra


## Cabelo branco e liso: duas mechas até o ombro e a cabeleira nas costas, que se mexe.
static func _locks(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	m.part(head, Shapes.lathe([[0.186, 0.25], [0.202, 0.14], [0.195, -0.02]], 14, 64, 296, 0, 1, 1, 0.3), SNOW, Vector3.ZERO, Vector3.ZERO, FROST)
	for s: int in [1, -1]:
		m.part(head, Shapes.cloth([Vector3(0.13 * s, 0.25, 0.14), Vector3(0.14 * s, 0.1, 0.165), Vector3(0.15 * s, -0.08, 0.13)],
				[Vector3(0.2 * s, 0.25, 0.02), Vector3(0.235 * s, 0.1, 0.04), Vector3(0.21 * s, -0.06, 0.07)], 4, 6,
				Callable(), 0.2, Vector3(0.02 * s, 0, 0.02)), SNOW, Vector3.ZERO, Vector3.ZERO, FROST * 0.6)
	var cape: Node3D = m.joints.cape
	cape.position = Vector3(0, 0.44, -0.2)
	m.part(cape, Shapes.cloth([Vector3(-0.16, 0.0, 0.02), Vector3(-0.16, -0.12, 0.0), Vector3(-0.16, -0.27, 0.0)],
			[Vector3(0.16, 0.0, 0.02), Vector3(0.16, -0.12, 0.0), Vector3(0.16, -0.27, 0.0)], 8, 4,
			Callable(), 0.2, Vector3(0, 0, -0.04)), SNOW, Vector3.ZERO, Vector3.ZERO, FROST)
	m.part(m.joints.cape2, Shapes.surf(func(u: float, v: float) -> Vector3:
		var tip := 0.2 + 0.2 * absf(cos(PI * 1.5 * u))
		return Vector3(lerpf(-0.16, 0.16, u), 0.05 - (tip + 0.06) * v, -0.012 - 0.03 * sin(PI * u)), 12, 3, Callable(), 0.2), SNOW, Vector3.ZERO, Vector3.ZERO, FROST)


# ---------------------------------------------------------------- na telinha

## Vestido justo com uma fenda, a bota para fora e a cauda de losangos caindo da cintura
## para a frente, até a beirada do pedestal.
static func _gown(m: MageModel) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	(m.joints.head as Node3D).position.y = 0.39
	# corpo estreito, cinto e ombros
	m.part(spine, Shapes.lathe([[0.07, 0.46], [0.15, 0.39], [0.165, 0.33], [0.13, 0.22]], 14), DEEP)
	m.part(spine, Shapes.lathe([[0.135, 0.275], [0.14, 0.235]], 14), SNOW)
	for s: int in [1, -1]:
		m.part(spine, MageModel.sph(0.085, 10), DEEP, Vector3(0.155 * s, 0.34, 0))
		Parts.ice(m, spine, Vector3(0.17 * s, 0.4, -0.01), Vector3(0.75 * s, 1.0, -0.1), 0.15, 0.04)
	Parts.boots(m, Color("2c50a8"), 0.17, Color("24469c"), 0.95, Color("ffd84a"))
	m.part(waist, Shapes.lathe([[0.12, 0.25], [0.125, 0.08], [0.16, -0.12], [0.2, -0.31], [0.215, -0.44]], 18, 38, 288, 0.01, 7, 1.0, 0.75), DEEP)
	# a beirada clara da fenda
	m.part(waist, Shapes.cloth([Vector3(-0.05, 0.05, 0.135), Vector3(-0.055, -0.14, 0.175), Vector3(-0.05, -0.31, 0.215), Vector3(-0.03, -0.44, 0.24)],
			[Vector3(0.01, 0.05, 0.14), Vector3(0.02, -0.14, 0.18), Vector3(0.035, -0.31, 0.225), Vector3(0.06, -0.44, 0.25)], 3, 8,
			func(u: float, v: float) -> Color: return Color("c8f6ff") if v > 0.86 else (SNOW if u < 0.4 else LILAC), 0.4), Color.WHITE)
	var paint := func(u: float, v: float) -> Color:
		if v > 0.93:
			return Color("c8f6ff")
		if u < 0.12:
			return SNOW
		if u > 0.72:
			return NAVY if u > 0.88 else (Color("9cc4fa") if u < 0.78 else LILAC)
		for c: float in [0.08, 0.27, 0.49, 0.74]:
			if absf(u - 0.42) * 3.6 + absf(v - c) * (13.0 - 7.0 * c) < 0.75:
				return SNOW
		return Color("4672c8").lerp(Color("5e9cf4"), v)
	var train := m.joint(waist, "train")
	m.part(train, Shapes.cloth([Vector3(-0.02, 0.118, 0.14), Vector3(0.02, -0.005, 0.2), Vector3(0.06, -0.143, 0.28), Vector3(0.15, -0.28, 0.36), Vector3(0.29, -0.43, 0.43)],
			[Vector3(0.13, 0.107, 0.05), Vector3(0.22, -0.026, 0.07), Vector3(0.36, -0.173, 0.1), Vector3(0.52, -0.318, 0.14), Vector3(0.68, -0.435, 0.18)],
			16, 24, paint, 0.4, Vector3(0.02, 0.0, 0.05)), Color.WHITE)
	m.joint(train, "train2")


## Braço fino e a manga em trombeta, que fica pendurada na mão. O forro é sombra em cima
## e clareia até a ponta. Um cristal solto flutua sobre a mão livre.
static func _sleeves(m: MageModel) -> void:
	var spine: Node3D = m.joints.spine
	for s: int in [1, -1]:
		var arm := m.joint(spine, "arm_l" if s > 0 else "arm_r", Vector3(0.155 * s, 0.33, 0))
		m.part(arm, Shapes.lathe([[0.07, 0.0], [0.062, -0.12], [0.075, -0.26]], 10, 0, 360, 0, 1, 1, 0.4), DEEP)
		m.part(arm, MageModel.sph(0.05, 8), LILAC, Vector3(0, -MageModel.ARM, 0))
		var hang := m.joint(spine, "sleeve_l" if s > 0 else "sleeve_r")
		var rim := func(u: float) -> Vector3:
			var a := TAU * u
			var down := (1.0 - cos(a)) * 0.5
			return Vector3(sin(a) * 0.115 * (1.0 - 0.72 * down * down), 0.075 - 0.56 * pow(down, 1.15), 0.02 - 0.1 * down)
		m.part(hang, Shapes.surf(func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var far := Vector3(sin(a) * 0.06, 0.03 + cos(a) * 0.06, -0.17)
			return (rim.call(u) as Vector3).lerp(far, v), 14, 4, Callable(), 0.4, Color("8d9ad0")), DEEP)
		m.part(hang, Shapes.surf(func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var far := Vector3(sin(a) * 0.05, 0.03 + cos(a) * 0.05, -0.15)
			return (rim.call(u) as Vector3).lerp(far, v) + Vector3(0, 0, 0.01), 18, 8,
			func(u: float, v: float) -> Color:
				var deep := (1.0 - cos(TAU * u)) * 0.5 * (1.0 - 0.75 * v)
				return NAVY.lerp(Color("5a6a9c"), smoothstep(0.2, 0.45, deep)).lerp(LILAC, smoothstep(0.5, 0.75, deep))), Color.WHITE)
		var edge := []
		var thick := []
		for i in 17:
			edge.append(rim.call(i / 16.0))
			thick.append(lerpf(0.013, 0.04, pow(sin(PI * i / 16.0), 3.0)))  # engrossa na ponta que pende
		m.part(hang, Shapes.tube(edge, thick, 5, 1), SNOW)
	var palm := m.joint(spine, "lantern")
	m.part(palm, Shapes.crystal(0.15, 0.036, Color("a9e2ff"), Color.WHITE, 4, 0.5, 0.05), Color.WHITE, Vector3(0, 0.12, 0.02), Vector3.ZERO, 0.5)


static func _head(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	var hat: Node3D = m.joints.hat
	m.part(head, MageModel.sph(0.175), NAVY, Vector3(0, 0.15, 0))
	for s: int in [1, -1]:  # os olhos são duas frestas
		m.eyes.append(m.part(head, MageModel.box(0.07, 0.026, 0.03), Color("f0fdff"), Vector3(0.07 * s, 0.125, 0.175), Vector3.ZERO, 0.8))
	m.part(head, Shapes.lathe([[0.14, 0.29], [0.18, 0.24], [0.186, 0.21]], 12, -72, 72, 0, 1, 1, 0.3), Color("4a62a4"))
	m.part(head, Shapes.lathe([[0.186, 0.21], [0.188, 0.165]], 12, -72, 72, 0, 1, 1, 0.3), Color("26397c"))
	# véu bordado em V, do nariz ao peito
	var veil := func(u: float, v: float) -> Color:
		if v < 0.1 or v > 0.93:
			return SNOW
		return Color("9caedc") if fposmod(v * 3.2 - absf(u - 0.5) * 2.4, 1.0) < 0.55 else Color("33468c")
	var beard := m.joint(head, "beard", Vector3(0, 0.1, 0.1))
	m.part(beard, Shapes.cloth([Vector3(-0.12, 0.0, 0.05), Vector3(-0.115, -0.18, 0.05), Vector3(-0.08, -0.42, 0.05)],
			[Vector3(0.12, 0.0, 0.05), Vector3(0.115, -0.18, 0.05), Vector3(0.08, -0.42, 0.05)], 8, 12, veil, 0.4, Vector3(0, 0, 0.06)), Color.WHITE)
	# coroa: um aro e pontas de alturas diferentes, as duas maiores atrás
	hat.position = Vector3(0, 0.27, -0.02)
	var low := Color("5a8ae4")
	m.part(hat, Shapes.lathe([[0.172, 0.085], [0.192, 0.0]], 14, 0, 360, 0, 1, 1, 0.4), SNOW)
	m.part(hat, Shapes.lathe([[0.01, 0.1], [0.1, 0.085], [0.17, 0.03]], 12), Color("6f9ce8"))
	for k: Array in [[8.0, 0.1], [-26.0, 0.2], [38.0, 0.24], [-58.0, 0.13], [72.0, 0.15], [-96.0, 0.2], [108.0, 0.13], [150.0, 0.22], [-132.0, 0.14], [180.0, 0.16]]:
		var a := deg_to_rad(k[0])
		var out := Vector3(sin(a), 0, cos(a))
		Parts.ice(m, hat, out * 0.165 + Vector3.UP * 0.03, out * 0.22 + Vector3.UP, k[1], 0.047 + 0.065 * float(k[1]), 0.0, low)
	var t1 := m.joint(hat, "hat_t1", Vector3(0.05, 0.03, -0.09))
	Parts.ice(m, t1, Vector3.ZERO, Vector3(0.05, 1, -0.05), 0.4, 0.081, 0.0, low)
	Parts.ice(m, t1, Vector3(-0.12, 0.0, 0.03), Vector3(-0.1, 1, 0), 0.3, 0.068, 0.0, low)
	m.joint(t1, "hat_t2")


## Cabelo branco até o joelho: duas mechas na frente e a cabeleira nas costas, que se mexe.
static func _hair(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	var strands := func(u: float, v: float) -> Color:
		return Color("c3d2f0") if fposmod(u * 4.0 + 0.6 * v, 1.0) < 0.26 else SNOW
	m.part(head, Shapes.lathe([[0.03, 0.35], [0.15, 0.31], [0.2, 0.2], [0.205, 0.05]], 14, 68, 292, 0, 1, 1, 0.3), SNOW)
	for s: int in [1, -1]:
		m.part(head, Shapes.cloth([Vector3(0.085 * s, 0.27, 0.165), Vector3(0.125 * s, 0.08, 0.17), Vector3(0.12 * s, -0.12, 0.165), Vector3(0.15 * s, -0.33, 0.12)],
				[Vector3(0.2 * s, 0.24, 0.02), Vector3(0.235 * s, 0.06, 0.05), Vector3(0.225 * s, -0.12, 0.08), Vector3(0.16 * s, -0.31, 0.12)], 5, 8,
				strands, 0.25, Vector3(0.02 * s, 0, 0.03)), Color.WHITE)
	var cape: Node3D = m.joints.cape
	cape.position = Vector3(0, 0.44, -0.15)
	m.part(cape, Shapes.cloth([Vector3(-0.19, 0.16, 0.08), Vector3(-0.2, -0.02, 0.06), Vector3(-0.19, -0.25, 0.04)],
			[Vector3(0.19, 0.16, 0.08), Vector3(0.2, -0.02, 0.06), Vector3(0.19, -0.25, 0.04)], 10, 6, strands, 0.25, Vector3(0, 0, -0.1)), Color.WHITE)
	# a barra do cabelo acaba em três pontas
	m.part(m.joints.cape2, Shapes.surf(func(u: float, v: float) -> Vector3:
		var tip := 0.34 + 0.09 * absf(fposmod(u * 3.0, 1.0) - 0.5) * -2.0 + 0.09
		return Vector3(lerpf(-0.19, 0.19, u) * (1.0 - 0.12 * v), 0.02 - tip * v, 0.04 - 0.06 * sin(PI * u)), 12, 6, strands, 0.25), Color.WHITE)
