@tool
extends RefCounted
## Tormenta (gelo + raio), o Espectro: chapéu azul pontudo, chifres de gelo, asas de
## dragão com ossos acesos e um ciclone no lugar das pernas. Voa.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const BLUE := Color("2f62dc")
const NAVY := Color("101c4e")
const VIOLET := Color("5632dc")
const LILAC := Color("8458f0")
const CYAN := Color("4fe6f4")
const SNOW := Color("f4fdff")
## Pontas dos quatro dedos da asa esquerda, contadas do punho, da frente para trás.
const WRIST := Vector3(0.44, 0.12, 0.06)
const FINGERS: Array[Vector3] = [Vector3(0.6, 0.28, 0.5), Vector3(0.82, -0.02, -0.02), Vector3(0.61, -0.3, -0.52), Vector3(0.03, -0.51, -0.74)]


static func build(m: MageModel, _look: Dictionary) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	# o corpo afina e acaba dentro do ciclone
	m.part(waist, Shapes.lathe([[0.2, 0.08], [0.225, -0.02], [0.17, -0.17], [0.03, -0.34]], 12), BLUE)
	m.part(waist, Shapes.lathe([[0.215, 0.03], [0.232, -0.02]], 12), CYAN, Vector3.ZERO, Vector3.ZERO, 0.3)
	var cyclone := m.joint(m, "cyclone")
	for k in 3:
		var r: float = [0.13, 0.25, 0.36][k]
		var pivot := Node3D.new()
		pivot.position.y = [0.07, 0.22, 0.4][k]
		cyclone.add_child(pivot)
		var circle := []
		var thick := []
		var shades := []
		for i in 25:
			var a := TAU * i / 24.0
			circle.append(Vector3(cos(a) * r, 0, sin(a) * r))
			thick.append(0.024 + 0.016 * absf(sin(a * 0.5)))
			shades.append(CYAN if i < 12 else SNOW)
		var ring := m.part(pivot, Shapes.tube(circle, thick, 5, 1, shades), Color.WHITE, Vector3(0.02, 0, 0), Vector3(7, 0, 4), 0.35)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.part(spine, Shapes.lathe([[0.14, 0.26], [0.17, 0.02]], 12), BLUE)
	m.part(spine, MageModel.sph(0.045, 6), Color.WHITE, Vector3(0, 0.11, 0.165), Vector3.ZERO, 0.9)
	Parts.arms(m, BLUE, BLUE, CYAN, SNOW, 1.0, 0.1)
	# gola violeta larga: cai na frente e sobe nos ombros
	m.part(spine, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var r := lerpf(0.17, 0.35, v)
		return Vector3(sin(a) * r, 0.28 - 0.13 * v + 0.1 * v * absf(sin(a)), cos(a) * r * 0.85), 18, 5,
		func(_u: float, v: float) -> Color: return LILAC if v < 0.45 else VIOLET, 0.4), Color.WHITE)
	_head(m)
	for s: int in [1, -1]:
		_wing(m, s)


static func _head(m: MageModel) -> void:
	var hat: Node3D = m.joints.hat
	Parts.face(m, Color("f6ffff"), 0.115, 1.15, 1.0)
	m.part(m.joints.head, MageModel.sph(0.195), NAVY, Vector3(0, 0.155, -0.012))
	hat.position = Vector3(0, 0.36, -0.02)
	m.part(hat, Shapes.lathe([[0.155, 0.13], [0.2, 0.03], [0.215, -0.05]], 14, 0, 360, 0, 1, 1, 0.5), BLUE)
	m.part(hat, Shapes.lathe([[0.212, 0.0], [0.215, -0.32]], 12, 62, 298, 0, 1, 1, 0.4), BLUE)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.12, 0))
	m.part(t1, MageModel.sph(0.152, 12), BLUE)
	m.part(t1, MageModel.cyl(0.092, 0.15, 0.15, 12), BLUE, Vector3(0, 0.075, 0))
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.15, 0))
	m.part(t2, MageModel.sph(0.093, 10), BLUE)
	m.part(t2, MageModel.cyl(0.01, 0.092, 0.21, 10), BLUE, Vector3(0, 0.1, 0))
	# chifres de gelo: saem dos lados e viram para cima
	for s: int in [1, -1]:
		m.part(hat, Shapes.tube([Vector3(0.14 * s, -0.09, 0), Vector3(0.28 * s, -0.08, 0.01), Vector3(0.39 * s, 0.0, 0.01), Vector3(0.42 * s, 0.24, -0.02)],
				[0.085, 0.09, 0.066, 0.006], 7, 3, [Color("a8cdf4"), SNOW, SNOW, Color("8ff0ff")]), Color.WHITE)


## Asa de dragão: braço grosso, quatro dedos acesos e membrana violeta entre eles.
static func _wing(m: MageModel, s: int) -> void:
	var tag := "l" if s > 0 else "r"
	var side := Vector3(s, 1, 1)
	var arm := m.joint(m.joints.spine, "wing_" + tag, Vector3(0.13 * s, 0.32, -0.12))
	m.part(arm, Shapes.tube([Vector3.ZERO, Vector3(0.22, 0.1, 0.0) * side, WRIST * side], [0.05, 0.05, 0.042], 6, 3), CYAN, Vector3.ZERO, Vector3.ZERO, 0.25)
	var hand := m.joint(arm, "wing2_" + tag, WRIST * side)
	m.part(hand, MageModel.sph(0.06, 8), CYAN, Vector3.ZERO, Vector3.ZERO, 0.25)
	var tips := []
	for f in FINGERS:
		var tip := f * side
		tips.append(tip)
		m.part(hand, Shapes.tube([Vector3.ZERO, tip * 0.5 + Vector3.UP * 0.06, tip, tip + tip.normalized() * 0.11 + Vector3.DOWN * 0.03], [0.03, 0.026, 0.036, 0.006], 5, 3,
				[CYAN, CYAN, SNOW, SNOW]), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.3)
	m.part(hand, Shapes.membrane(Vector3.ZERO, tips, 0.3, VIOLET, LILAC, 5), Color.WHITE)
	# o pano que fecha a asa no corpo
	var body := (Vector3(-0.02, -0.34, -0.1) - WRIST) * side
	m.part(hand, Shapes.membrane(Vector3.ZERO, [tips[3], body], 0.18, VIOLET, VIOLET, 5), Color.WHITE)
	m.part(hand, Shapes.membrane(Vector3.ZERO, [body, -WRIST * side], 0.0, VIOLET, VIOLET, 2), Color.WHITE)
