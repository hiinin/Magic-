@tool
extends RefCounted
## Tempestuoso (raio): cabelo de pétalas em pé com um topete branco, jaqueta roxa curta
## com um raio no peito, calça bufante e duas abas de casaca voando atrás.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const VIOLET := Color("5029b4")
const NIGHT := Color("2f186c")
const YELLOW := Color("ffd21e")
const GOLD := Color("f6c024")
const PALE := Color("fff69a")


static func build(m: MageModel, _look: Dictionary) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	Parts.boots(m, Color("f0b428"), 0.0, YELLOW, 0.8)
	for id: String in ["boot_l", "boot_r"]:
		# cada perna leva a sua metade da calça
		var leg := m.part(m.joints[id], MageModel.sph(0.125, 10), GOLD, Vector3(0, 0.185, -0.01))
		leg.scale = Vector3(1.0, 1.25, 1.0)
	m.part(waist, MageModel.sph(0.17, 10), GOLD, Vector3(0, -0.06, 0)).scale.y = 0.8
	# jaqueta curta, aberta, de barra dourada
	Parts.torso(m, VIOLET, 0.145, 0.16, Color("e8b13a"), PALE)
	m.part(waist, Shapes.lathe([[0.165, 0.03], [0.225, -0.13]], 14, 42, 318, 0.0, 1, 1.0, 0.4), VIOLET)
	m.part(waist, Shapes.lathe([[0.22, -0.115], [0.24, -0.165]], 14, 40, 320, 0.0, 1, 1.0, 0.4), GOLD)
	for s: int in [1, -1]:
		m.part(spine, MageModel.box(0.03, 0.2, 0.02), GOLD, Vector3(0.085 * s, 0.13, 0.137), Vector3(-5, 0, 10 * s))
	# o raio no peito
	m.part(spine, MageModel.box(0.04, 0.1, 0.03), Color.WHITE, Vector3(0.022, 0.165, 0.155), Vector3(0, 0, -28), 0.6)
	m.part(spine, MageModel.box(0.09, 0.035, 0.03), Color.WHITE, Vector3(0.0, 0.12, 0.16), Vector3(0, 0, 12), 0.6)
	m.part(spine, MageModel.box(0.04, 0.1, 0.03), Color.WHITE, Vector3(-0.022, 0.07, 0.162), Vector3(0, 0, -28), 0.6)
	Parts.arms(m, VIOLET, VIOLET, GOLD, Color("f0883a"), 0.95, 0.105)
	# gola alta, até o queixo
	m.part(spine, Shapes.lathe([[0.21, 0.33], [0.19, 0.26], [0.15, 0.21]], 14, 0, 360, 0, 1, 1, 0.45), VIOLET)

	Parts.face(m, Color("fffdf0"), 0.17, 1.35, 1.1, 0.2)
	_hair(m)
	_tails(m)


## Pétalas de cabelo em volta da cabeça, franja e o topete branco (que se mexe).
static func _hair(m: MageModel) -> void:
	var hat: Node3D = m.joints.hat
	hat.position = Vector3(0, 0.2, -0.02)
	m.part(hat, MageModel.sph(0.2, 10), YELLOW.darkened(0.12), Vector3(0, 0.1, -0.04))
	# franja em pontas sobre os olhos
	m.part(hat, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(lerpf(-105.0, 105.0, u))
		var drop := 0.05 + 0.05 * absf(fposmod(u * 5.0, 2.0) - 1.0)
		var r := lerpf(0.17, 0.222, v)
		return Vector3(sin(a) * r, lerpf(0.26, 0.24 - drop, v), cos(a) * r), 20, 3, Callable(), 0.4), YELLOW, Vector3.ZERO, Vector3.ZERO, 0.1)
	for k: Array in [[Vector3(0.5, 0.27, 0.22), 0.085], [Vector3(0.52, 0.2, -0.17), 0.09], [Vector3(0.3, 0.42, -0.3), 0.088],
			[Vector3(0.3, -0.06, -0.33), 0.085]]:
		for s: int in [1, -1]:
			_petal(m, hat, Vector3((k[0] as Vector3).x * s, (k[0] as Vector3).y, (k[0] as Vector3).z), k[1])
	_petal(m, hat, Vector3(0.0, 0.0, -0.4), 0.09)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.18, -0.05))
	m.part(t1, Shapes.tube([Vector3(0, -0.06, 0), Vector3(0, 0.08, 0), Vector3(0, 0.2, 0)], [0.09, 0.11, 0.085], 7, 2), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.45)
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.18, 0))
	m.part(t2, Shapes.tube([Vector3(0, -0.02, 0), Vector3(0, 0.12, 0), Vector3(0, 0.29, 0)], [0.09, 0.066, 0.006], 7, 2), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.45)


static func _petal(m: MageModel, hat: Node3D, tip: Vector3, wide: float) -> void:
	var root := tip * 0.22
	var middle := tip * 0.6 - Vector3.UP * 0.03
	m.part(hat, Shapes.tube([root, middle, tip], [wide * 0.8, wide, 0.008], 5, 2, [Color("e39a10"), YELLOW, PALE], true),
			Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.12)


## As duas abas da casaca, com forro claro e um botão dourado.
static func _tails(m: MageModel) -> void:
	var cape: Node3D = m.joints.cape
	var cape2: Node3D = m.joints.cape2
	m.part(cape, Shapes.cloth([Vector3(-0.15, 0.03, 0.02), Vector3(-0.19, -0.12, 0.02), Vector3(-0.21, -0.25, 0.02)],
			[Vector3(0.15, 0.03, 0.02), Vector3(0.19, -0.12, 0.02), Vector3(0.21, -0.25, 0.02)], 6, 4, Callable(), 0.3, Vector3(0, 0, -0.05)), NIGHT)
	for s: int in [1, -1]:
		m.part(cape2, Shapes.cloth([Vector3(0.01 * s, 0.02, -0.03), Vector3(0.06 * s, -0.14, -0.03), Vector3(0.17 * s, -0.36, 0.0)],
				[Vector3(0.215 * s, 0.02, 0.02), Vector3(0.25 * s, -0.14, 0.02), Vector3(0.2 * s, -0.38, 0.0)], 4, 6, Callable(), 0.3, Vector3(0, 0, -0.02)), NIGHT)
		m.part(cape2, MageModel.box(0.05, 0.12, 0.02), VIOLET.lightened(0.1), Vector3(0.06 * s, 0.0, -0.05), Vector3(0, 0, 8 * s))
		m.part(cape, MageModel.box(0.04, 0.04, 0.02), PALE, Vector3(0.07 * s, -0.12, -0.045), Vector3.ZERO, 0.6)
