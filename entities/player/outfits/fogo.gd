@tool
extends RefCounted
## Piromante (fogo): largo e pesado. Elmo de ferro com chifres de marfim, a cabeça e o
## cajado em chamas, barba de ouro, avental de ferro e um rabo que termina em fogo.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const STEEL := Color("3e353d")
const PAD := Color("66546c")
const RED := Color("c02b0d")
const BLOOD := Color("7c0c08")
const COAL := Color("1a1218")
const GOLD := Color("f0b030")
const IVORY := Color("f6ead2")


static func build(m: MageModel, _look: Dictionary) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	Parts.boots(m, Parts.IRON, 0.08, Parts.IRON, 1.25)
	# saia vermelha, barra negra com dentes de ouro
	m.part(waist, Shapes.lathe([[0.2, 0.03], [0.245, -0.12], [0.29, -0.29]], 16, 0, 360, 0.012, 8), RED)
	m.part(waist, Shapes.lathe([[0.285, -0.28], [0.31, -0.37]], 16, 0, 360, 0.0), COAL)
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		m.part(waist, MageModel.box(0.048, 0.048, 0.03), GOLD, Vector3(sin(a) * 0.312, -0.375, cos(a) * 0.312), Vector3(-10, rad_to_deg(a), 45), 0.2)
	# avental de ferro com moldura de ouro
	m.part(waist, MageModel.box(0.21, 0.35, 0.03), GOLD, Vector3(0, -0.18, 0.275), Vector3(-15, 0, 0), 0.2)
	m.part(waist, MageModel.box(0.125, 0.275, 0.03), STEEL, Vector3(0, -0.175, 0.287), Vector3(-15, 0, 0))
	# peito de ferro
	Parts.torso(m, STEEL, 0.205, 0.205, COAL, GOLD)
	Parts.arms(m, RED, RED, GOLD, STEEL, 1.3, 0.125, 0.085)
	for s: int in [1, -1]:
		var pad := m.part(spine, MageModel.sph(0.15, 10), PAD, Vector3(0.245 * s, 0.26, 0.0))
		pad.scale = Vector3(1.0, 0.85, 1.05)
	_head(m)
	_cloak(m)
	_tail(m)


static func _head(m: MageModel) -> void:
	var head: Node3D = m.joints.head
	var hat: Node3D = m.joints.hat
	Parts.face(m, Color("ffdf7a"), 0.15, 0.95, 0.9, 0.17)
	# barba de ouro em mechas: larga em cima, clara no meio
	m.part(head, Shapes.lathe([[0.14, 0.09], [0.175, 0.0], [0.165, -0.12], [0.06, -0.24]], 12, -75, 75, 0.014, 7, 1.12), GOLD, Vector3(0, 0, 0.035), Vector3(-12, 0, 0), 0.15)
	for k: Array in [[0.0, 0.055, -0.2], [0.075, 0.042, -0.15], [-0.075, 0.042, -0.15]]:
		m.part(head, Shapes.tube([Vector3(k[0] * 0.8, 0.05, 0.19), Vector3(k[0], -0.05, 0.245), Vector3(k[0] * 0.8, k[2], 0.225)],
				[k[1] * 0.8, k[1], 0.01], 6, 2), Color("ffe08a"), Vector3.ZERO, Vector3.ZERO, 0.3)
	# elmo: calota, aro de ouro e viseira aberta
	hat.position = Vector3(0, 0.23, 0)
	m.part(hat, Shapes.lathe([[0.02, 0.24], [0.13, 0.205], [0.205, 0.12], [0.225, 0.02]], 14), STEEL)
	m.part(hat, Shapes.lathe([[0.226, 0.045], [0.24, 0.0]], 14), GOLD, Vector3.ZERO, Vector3.ZERO, 0.2)
	m.part(hat, Shapes.lathe([[0.222, 0.01], [0.21, -0.13]], 12, 62, 298, 0.0, 1, 1.0, 0.4), STEEL.darkened(0.2))
	# chifres grossos: saem para os lados e viram para cima
	for s: int in [1, -1]:
		m.part(hat, Shapes.tube([Vector3(0.17 * s, 0.05, 0), Vector3(0.3 * s, 0.05, 0.02), Vector3(0.42 * s, 0.15, 0.03), Vector3(0.45 * s, 0.31, 0.0)],
				[0.085, 0.085, 0.066, 0.008], 7, 3, [Color("b0785a"), IVORY, Color.WHITE, Color.WHITE]), Color.WHITE)
	# a cabeça pega fogo; as duas juntas inclinam a labareda
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.17, -0.02))
	m.joint(t1, "hat_t2", Vector3(0, 0.15, 0))
	Parts.flame(m, t1, Elements.FOGO, Vector3.ZERO, 0.36, 0.5)
	Parts.particles(hat, Elements.FOGO, ElementFx.Shape.DOT, 5, 0.05, 1.2, Vector3(0, 0.45, -0.05), 0.1)


## Capa vermelho-escura com fuligem na gola e barra de ouro.
static func _cloak(m: MageModel) -> void:
	var paint := func(u: float, v: float) -> Color:
		return STEEL if v < 0.3 + 0.22 * sin(PI * u) * absf(sin(u * 11.0)) and absf(u - 0.5) < 0.32 else BLOOD
	m.part(m.joints.cape, Shapes.cloth([Vector3(-0.17, 0.13, 0.08), Vector3(-0.26, -0.06, 0.06), Vector3(-0.28, -0.25, 0.07)],
			[Vector3(0.17, 0.13, 0.08), Vector3(0.26, -0.06, 0.06), Vector3(0.28, -0.25, 0.07)], 10, 7, paint, 0.35, Vector3(0, 0, -0.17)), Color.WHITE)
	var hem := func(_u: float, v: float) -> Color: return GOLD if v > 0.8 else BLOOD
	m.part(m.joints.cape2, Shapes.cloth([Vector3(-0.28, 0.02, 0.07), Vector3(-0.3, -0.1, 0.07), Vector3(-0.32, -0.22, 0.08)],
			[Vector3(0.28, 0.02, 0.07), Vector3(0.3, -0.1, 0.07), Vector3(0.32, -0.22, 0.08)], 10, 9, hem, 0.35, Vector3(0, 0, -0.2)), Color.WHITE)


## Rabo de brasa em três juntas: desce de baixo da capa, arrasta e ergue a ponta em fogo.
static func _tail(m: MageModel) -> void:
	var red := Color("c42a12")
	var t0 := m.joint(m.joints.waist, "tail0", Vector3(0, -0.12, -0.16))
	m.part(t0, Shapes.tube([Vector3.ZERO, Vector3(0, -0.12, -0.12), Vector3(0, -0.21, -0.25)], [0.08, 0.078, 0.07], 7, 3), red.darkened(0.2))
	var t1 := m.joint(t0, "tail1", Vector3(0, -0.21, -0.25))
	m.part(t1, Shapes.tube([Vector3(0, 0.02, 0.02), Vector3(0, -0.03, -0.1), Vector3(0, -0.02, -0.2)], [0.07, 0.066, 0.056], 7, 3), red)
	var t2 := m.joint(t1, "tail2", Vector3(0, -0.02, -0.2))
	m.part(t2, Shapes.tube([Vector3(0, 0, 0.02), Vector3(0, 0.03, -0.1), Vector3(0, 0.13, -0.16)], [0.056, 0.048, 0.034], 7, 3,
			[red, Color("e8481a"), Color("ff8a2a")]), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.25)
	Parts.flame(m, t2, Elements.FOGO, Vector3(0, 0.06, -0.16), 0.32, 0.46)
	Parts.particles(t2, Elements.FOGO, ElementFx.Shape.DOT, 4, 0.05, 0.9, Vector3(0, 0.3, -0.16))
