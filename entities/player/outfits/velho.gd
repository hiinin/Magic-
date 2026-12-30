@tool
extends RefCounted
## Velho Errante (sem elemento): chapelão de ponta caída, barba até o cinto, manto azul
## aberto de barra dourada, mochila com o cobertor enrolado e uma lanterna na mão livre.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const HAT_Y := 0.27      # altura do chapéu (o coice levanta)
const BRIM := 0.43


static func build(m: MageModel, look: Dictionary) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	var brown := Color("5c3a1e")
	Parts.boots(m, Color("5a3318"), 0.0, brown, 0.95)

	# calça e túnica de couro; por cima, o manto azul aberto na frente
	m.part(waist, MageModel.cyl(0.15, 0.19, 0.32, 10), brown, Vector3(0, -0.15, 0))
	m.part(waist, MageModel.box(0.16, 0.22, 0.03), Color("a8742c"), Vector3(0, -0.12, 0.175), Vector3(-9, 0, 0))
	Parts.torso(m, brown, 0.15, 0.16, Parts.LEATHER, look.trim)
	m.part(waist, Shapes.lathe([[0.17, 0.02], [0.2, -0.1], [0.265, -0.25], [0.32, -0.34]], 18, 44, 316, 0.0, 9, 1.0, 0.45), look.robe)
	m.part(waist, Shapes.lathe([[0.325, -0.315], [0.37, -0.425]], 18, 42, 318, 0.0, 9, 1.0, 0.4), look.trim)
	for s: int in [1, -1]:
		var a := deg_to_rad(44.0 * s)
		var side := Vector3(sin(a), 0, cos(a))
		m.part(waist, Shapes.tube([side * 0.18 + Vector3.UP * 0.02, side * 0.21 + Vector3.DOWN * 0.1, side * 0.275 + Vector3.DOWN * 0.25,
				side * 0.36 + Vector3.DOWN * 0.41], [0.02, 0.022, 0.024, 0.026], 5, 2), look.trim)
	# gola e ombros do manto
	m.part(spine, Shapes.lathe([[0.09, 0.29], [0.175, 0.24], [0.2, 0.15]], 14, 34, 326, 0.0, 1, 1.0, 0.4), look.robe)
	Parts.arms(m, look.robe, look.robe, look.trim, Color("d09a68"), 1.05, 0.105)

	# mochila de couro com o cobertor vermelho enrolado em cima
	var pack := m.part(spine, MageModel.sph(0.2, 12), Color("8a4e28"), Vector3(0, 0.05, -0.21))
	pack.scale = Vector3(0.88, 0.95, 0.75)
	m.part(spine, MageModel.box(0.24, 0.1, 0.03), Color("7a4524"), Vector3(0, 0.12, -0.345), Vector3(-14, 0, 0))
	m.part(spine, MageModel.box(0.045, 0.05, 0.03), Color("c08a34"), Vector3(0, 0.07, -0.362))
	m.part(spine, MageModel.cyl(0.07, 0.07, 0.42, 10), Color("a8402e"), Vector3(0, 0.25, -0.22), Vector3(0, 0, 90))
	for s: int in [1, -1]:
		m.part(spine, MageModel.cyl(0.074, 0.074, 0.03, 10), Color("e0c48a"), Vector3(0.12 * s, 0.25, -0.22), Vector3(0, 0, 90))

	# vistos de frente, na telinha, os olhos ficariam atrás do bigode
	if m.tall:
		Parts.face(m, Color("5cd6ff"), 0.205, 0.8, 0.45)
	else:
		Parts.face(m, look.eye)
	_beard(m)
	_hat(m, look)
	_lantern(m)


## Barba comprida em três mechas, bigode e sobrancelhas.
static func _beard(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	var white := Color("efe8da")
	var beard := m.joint(head, "beard", Vector3(0, 0.08, 0.13))
	var long := m.part(beard, Shapes.tube([Vector3(0, 0.05, 0.0), Vector3(0, -0.08, 0.06), Vector3(0, -0.27, 0.12), Vector3(0, -0.37, 0.15), Vector3(0, -0.44, 0.16), Vector3(0.01, -0.54, 0.16)],
			[0.16, 0.165, 0.1, 0.04, 0.06, 0.01], 9, 2), white)
	long.scale = Vector3(1.0, 1.0, 0.65)
	# amarrada quase na ponta
	m.part(beard, MageModel.cyl(0.052, 0.052, 0.035, 8), Color("7a4a2a"), Vector3(0, -0.37, 0.1))
	for s: int in [1, -1]:
		m.part(beard, Shapes.tube([Vector3(0.09 * s, 0.03, 0.05), Vector3(0.12 * s, -0.1, 0.06), Vector3(0.07 * s, -0.27, 0.08)],
				[0.05, 0.045, 0.006], 6, 2), white.darkened(0.12))
		m.part(beard, Shapes.tube([Vector3(0.0, 0.03, 0.12), Vector3(0.07 * s, 0.02, 0.12), Vector3(0.15 * s, -0.04, 0.08)],
				[0.03, 0.034, 0.006], 6, 2), Color("fffdf4"))
		m.part(head, MageModel.box(0.095, 0.032, 0.04), white, Vector3(0.078 * s, 0.268 if m.tall else 0.185, 0.18), Vector3(0, 0, -16 * s))


## Aba larga com os lados enrolados para cima, fita azul com fivela e ponta caída.
static func _hat(m: MageModel, look: Dictionary) -> void:
	var hat: Node3D = m.joints.hat
	var col: Color = look.hat
	var rim := Color("bd7a38")
	hat.position = Vector3(0, HAT_Y, -0.02)
	# a beirada é uma faixa mais clara da própria aba: saltada, ganharia contorno
	m.part(hat, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var r := lerpf(0.16, BRIM, v)
		var out := clampf((r - 0.24) / (BRIM - 0.24), 0.0, 1.0)
		return Vector3(sin(a) * r, out * out * (0.015 + 0.11 * pow(absf(sin(a)), 2.0)), cos(a) * r), 24, 7,
		func(_u: float, v: float) -> Color: return rim if v > 0.7 else col, 0.5), Color.WHITE)
	m.part(hat, MageModel.cyl(0.215, 0.232, 0.075), look.band, Vector3(0, 0.05, 0))
	m.part(hat, MageModel.box(0.085, 0.075, 0.03), Color("ffe9a0"), Vector3(0, 0.05, 0.222), Vector3(-6, 0, 0), 0.5)
	m.part(hat, Shapes.lathe([[0.158, 0.25], [0.188, 0.16], [0.216, 0.07]], 14), col)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.24, 0))
	m.part(t1, MageModel.sph(0.16, 12), col)
	m.part(t1, MageModel.cyl(0.105, 0.156, 0.2, 12), col, Vector3(0, 0.1, 0))
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.2, 0))
	m.part(t2, MageModel.sph(0.107, 10), col)
	m.part(t2, Shapes.tube([Vector3.ZERO, Vector3(0, 0.1, 0.0), Vector3(-0.01, 0.2, 0.012), Vector3(-0.02, 0.26, 0.03)],
			[0.105, 0.074, 0.048, 0.034], 9, 2), col)
	m.part(t2, MageModel.sph(0.04, 8), Color("ffe690"), Vector3(-0.022, 0.275, 0.034), Vector3.ZERO, 0.5)


## A lanterna que ele carrega na mão esquerda: pendurada, sempre em pé.
static func _lantern(m: MageModel) -> void:
	var hold := m.joint(m.joints.spine, "lantern")
	var frame := Color("ffedaa")
	m.part(hold, MageModel.torus(0.025, 0.04), Color("c9a04a"), Vector3(0, -0.03, 0), Vector3(90, 0, 0))
	m.part(hold, MageModel.cyl(0.03, 0.1, 0.045, 6), frame, Vector3(0, -0.075, 0), Vector3.ZERO, 0.45)
	m.part(hold, MageModel.cyl(0.095, 0.095, 0.028, 6), frame, Vector3(0, -0.26, 0), Vector3.ZERO, 0.45)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		m.part(hold, MageModel.box(0.016, 0.16, 0.016), frame, Vector3(cos(a) * 0.084, -0.17, sin(a) * 0.084), Vector3.ZERO, 0.45)
	m.part(hold, MageModel.cyl(0.066, 0.066, 0.13, 8), Color("9ff4f4"), Vector3(0, -0.17, 0), Vector3.ZERO, 1.1)
