@tool
extends RefCounted
## Fogo Verdadeiro (fogo + gelo), o Portador: todo roxo. No lugar da cabeça, uma labareda
## violeta em cima de uma brasa azul; hábito escuro debruado de lilás e gola em camadas.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const NIGHT := Color("201a62")
const INK := Color("150f3c")
const LILAC := Color("bc74ea")
const MAGENTA := Color("c456ec")
const VIOLET := Color("7a34ee")
const BLUE := Color("2a44ff")


static func build(m: MageModel, _look: Dictionary) -> void:
	var waist: Node3D = m.joints.waist
	var spine: Node3D = m.joints.spine
	Parts.boots(m, INK, 0.06, INK)
	# hábito: por dentro ele arde, do magenta no peito ao azul no chão
	m.part(waist, Shapes.surf(func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(lerpf(-60.0, 60.0, u))
		var r := lerpf(0.145, 0.29, v)
		return Vector3(sin(a) * r, 0.1 - 0.49 * v, cos(a) * r), 8, 8,
		func(_u: float, v: float) -> Color: return MAGENTA.lerp(VIOLET, minf(v * 2.0, 1.0)).lerp(BLUE, maxf(0.0, v * 2.4 - 1.4))),
		Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.45)
	# manto azul-noite, aberto na frente, de barra magenta
	m.part(waist, Shapes.lathe([[0.16, 0.12], [0.21, -0.06], [0.29, -0.24], [0.355, -0.38]], 18, 33, 327, 0.012, 9, 1.0, 0.4), NIGHT)
	m.part(waist, Shapes.lathe([[0.345, -0.35], [0.385, -0.435]], 18, 32, 328, 0.012, 9, 1.0, 0.4), MAGENTA, Vector3.ZERO, Vector3.ZERO, 0.2)
	for s: int in [1, -1]:
		var a := deg_to_rad(33.0 * s)
		var side := Vector3(sin(a), 0, cos(a))
		m.part(waist, Shapes.tube([side * 0.17 + Vector3.UP * 0.12, side * 0.22 + Vector3.DOWN * 0.06, side * 0.3 + Vector3.DOWN * 0.24,
				side * 0.38 + Vector3.DOWN * 0.42], [0.02, 0.022, 0.024, 0.026], 5, 2), LILAC, Vector3.ZERO, Vector3.ZERO, 0.06)
	m.part(spine, Shapes.lathe([[0.14, 0.26], [0.155, 0.02]], 14), INK)
	m.part(spine, MageModel.sph(0.05, 6), Color.WHITE, Vector3(0, 0.12, 0.155), Vector3.ZERO, 0.9)
	Parts.arms(m, NIGHT, NIGHT, LILAC, Color("8a5ad0"), 1.05, 0.11, 0.05)
	# gola em três camadas listradas
	for k in 3:
		var r: float = [0.335, 0.275, 0.215][k]
		var y: float = [0.12, 0.19, 0.255][k]
		m.part(spine, Shapes.surf(func(u: float, v: float) -> Vector3:
			var a := deg_to_rad(lerpf(34.0, 326.0, u))
			var out := lerpf(r - 0.1, r, v)
			return Vector3(sin(a) * out, y + 0.075 * (1.0 - v), cos(a) * out * 0.92), 16, 5,
			func(_u: float, v: float) -> Color: return (LILAC if k == 0 else Color("7c36d8")) if v > 0.78 else Color("4a1ca4"), 0.4), Color.WHITE, Vector3.ZERO, Vector3.ZERO, 0.12)
	_head(m)


static func _head(m: MageModel) -> void:
	var hat: Node3D = m.joints.hat
	Parts.face(m, Color("fff6ff"), 0.16, 1.2, 1.0, 0.16)
	hat.position = Vector3(0, 0.29, 0)
	# pontas lilases em volta da brasa azul
	for k in 7:
		var turn := TAU * (k + 0.5) / 7.0
		var out := Vector3(sin(turn), 0, cos(turn))
		m.part(hat, Shapes.tube([out * 0.13 + Vector3.DOWN * 0.03, out * 0.2, out * 0.2 + Vector3.UP * 0.1], [0.04, 0.04, 0.005], 5, 2),
				LILAC, Vector3.ZERO, Vector3.ZERO, 0.25)
	m.part(hat, MageModel.sph(0.092, 12), Color("1c34f4"), Vector3(0, 0.085, 0.05), Vector3.ZERO, 0.35)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.1, -0.02))
	m.joint(t1, "hat_t2", Vector3(0, 0.2, 0))
	Parts.flame(m, t1, Elements.VAPOR, Vector3.ZERO, 0.42, 0.7 if m.tall else 0.8, -0.02)
	Parts.particles(hat, Elements.VAPOR, ElementFx.Shape.DOT, 8, 0.055, 1.3, Vector3(0, 0.5, 0), 0.12)
	# estola de duas pontas nas costas
	for s: int in [1, -1]:
		m.part(m.joints.cape, Shapes.cloth([Vector3(0.03 * s, 0.02, -0.06), Vector3(0.05 * s, -0.12, -0.08), Vector3(0.06 * s, -0.25, -0.09)],
				[Vector3(0.12 * s, 0.02, -0.04), Vector3(0.15 * s, -0.12, -0.05), Vector3(0.17 * s, -0.25, -0.06)], 3, 4, Callable(), 0.3), VIOLET.darkened(0.3))
		m.part(m.joints.cape2, Shapes.cloth([Vector3(0.06 * s, 0.01, -0.09), Vector3(0.07 * s, -0.12, -0.1), Vector3(0.08 * s, -0.22, -0.11)],
				[Vector3(0.17 * s, 0.01, -0.06), Vector3(0.19 * s, -0.12, -0.07), Vector3(0.2 * s, -0.24, -0.08)], 3, 8,
				func(_u: float, v: float) -> Color: return LILAC if v > 0.75 else VIOLET.darkened(0.3), 0.3), Color.WHITE)
