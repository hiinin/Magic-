@tool
extends RefCounted
## Plasma (raio + fogo), o Possuído: capuz alto e torto, metade roxo e metade vermelho,
## um olho só, um reator rosa no peito e dois anéis de ouro girando em volta do corpo.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const PURPLE := Color("5c30ca")
const PLUM := Color("321a6c")
const RED := Color("cc2a34")
const WINE := Color("66121c")
const GOLD := Color("f6c234")
const PINK := Color("ff6af0")


## Metade direita dele roxa, metade esquerda vermelha (`u` dá a volta desde a frente).
static func halves(u: float, purple: Color, red: Color) -> Color:
	return red if u < 0.56 or u > 0.98 else purple


static func build(m: MageModel, _look: Dictionary) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	Parts.boots(m, Parts.VOID, 0.12, Parts.VOID, 0.85)
	# manto em duas metades, com listras de ouro
	m.part(waist, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var r := lerpf(0.155, 0.3, pow(v, 1.15)) + 0.012 * v * cos(a * 7.0)
		return Vector3(sin(a) * r, 0.04 - 0.43 * v, cos(a) * r), 36, 14,
		func(u: float, v: float) -> Color:
			if v > 0.9:
				return GOLD
			return halves(u, PURPLE if v < 0.56 else PLUM.lightened(0.08), RED if v < 0.56 else WINE.lightened(0.12))), Color.WHITE)
	m.part(spine, Shapes.lathe([[0.14, 0.34], [0.165, 0.02]], 14), PLUM)
	Parts.arms(m, PURPLE, RED, GOLD, Color("e8a048"), 1.0, 0.11)
	# pelerine por cima dos ombros, debruada de ouro
	m.part(spine, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(lerpf(38.0, 322.0, u))
		var r := lerpf(0.12, 0.33, pow(v, 0.8))
		return Vector3(sin(a) * r, 0.38 - 0.22 * v, cos(a) * r * 0.95), 18, 8,
		func(u: float, v: float) -> Color:
			if v > 0.84 or u < 0.06 or u > 0.94:
				return GOLD
			return PURPLE if u > 0.58 and u < 0.78 else RED, 0.45), Color.WHITE)
	# reator: miolo branco dentro de um halo rosa
	m.part(spine, MageModel.sph(0.062, 10), Color.WHITE, Vector3(0, 0.19, 0.175), Vector3.ZERO, 1.0)
	m.part(spine, Shapes.lathe([[0.065, 0.02], [0.115, 0.0], [0.065, -0.02]], 12), PINK, Vector3(0, 0.19, 0.16), Vector3(90, 0, 0), 0.5)
	# dois anéis soltos; o de cima leva lascas de plasma
	var ring := m.joint(spine, "ring", Vector3(0, 0.06, 0))
	m.part(ring, MageModel.torus(0.325, 0.362), GOLD, Vector3.ZERO, Vector3(10, 0, 0), 0.45)
	for k in 3:
		var a := TAU * k / 3.0
		Parts.aim(m.part(ring, Shapes.crystal(0.13, 0.045, PINK, Color("ffd8ff"), 4, 0.5, 0.05), Color.WHITE,
				Vector3(cos(a) * 0.345, -0.03, sin(a) * 0.345), Vector3.ZERO, 0.5), Vector3(cos(a) * 0.4, 1, sin(a) * 0.4))
	var ring2 := m.joint(waist, "ring2", Vector3(0, -0.2, 0))
	m.part(ring2, MageModel.torus(0.3, 0.335), GOLD, Vector3.ZERO, Vector3(-8, 0, 6), 0.45)
	_hood(m)


static func _hood(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	var hat: Node3D = m.joints.hat
	head.position.y = 0.38
	m.part(head, MageModel.sph(0.195), Parts.VOID, Vector3(0, 0.18, 0))
	# um olho só, enorme, com a pupila virada para baixo
	var eye := m.part(head, MageModel.sph(0.112, 12), Color("fffdf6"), Vector3(0, 0.18, 0.125), Vector3.ZERO, 0.9)
	m.eyes.append(eye)
	m.part(eye, MageModel.sph(0.045, 8), Parts.VOID, Vector3(-0.012, -0.03, 0.082))
	hat.position = Vector3(0, 0.2, -0.02)
	# casca do capuz: fechada em cima, aberta no rosto, debruada de ouro
	var shell := func(u: float, v: float) -> Vector3:
		var o := 0.14 * smoothstep(0.12, 0.42, v)
		var a := TAU * lerpf(o, 1.0 - o, u)
		var r := lerpf(0.165, 0.238, minf(v * 1.7, 1.0))
		return Vector3(sin(a) * r, 0.2 - 0.42 * v, cos(a) * r)
	m.part(hat, Shapes.surf(shell, 40, 13, func(u: float, v: float) -> Color:
		if v > 0.14 and (u < 0.06 or u > 0.94):
			return GOLD
		return halves(u, PURPLE, RED), 0.55), Color.WHITE)
	m.part(hat, _ball(0.165), Color.WHITE, Vector3(0, 0.17, 0))
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.16, -0.03))
	m.part(t1, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var r := lerpf(0.128, 0.178, v)
		return Vector3(sin(a) * r, 0.24 * (1.0 - v) - 0.03, cos(a) * r), 32, 4,
		func(u: float, _v: float) -> Color: return halves(u, PURPLE, RED)), Color.WHITE)
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.2, 0))
	m.part(t2, _ball(0.126), Color.WHITE)
	m.part(t2, Shapes.tube([Vector3.ZERO, Vector3(-0.01, 0.1, 0), Vector3(-0.045, 0.21, 0)], [0.126, 0.098, 0.05], 9, 3,
			[PURPLE, PURPLE, RED]), Color.WHITE)
	m.part(t2, MageModel.sph(0.056, 8), RED, Vector3(-0.055, 0.225, 0))


## Bola com uma metade de cada cor: tampa a dobra entre os gomos do capuz.
static func _ball(r: float) -> Mesh:
	return Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var b := PI * v
		return Vector3(sin(a) * sin(b), cos(b), cos(a) * sin(b)) * r, 28, 8,
		func(u: float, _v: float) -> Color: return halves(u, PURPLE, RED))
