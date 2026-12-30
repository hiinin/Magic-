extends RefCounted
## Pedestal da telinha do mago: um disco de pedra escura e, em volta da beirada, o elemento
## dele. O do gelo tem uma onda congelada que se enrola na frente e um molho de cristais; os
## outros seis seguem o mesmo desenho com a matéria de cada um: raízes, raios, chamas.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

const Parts := preload("res://entities/player/mage_parts.gd")
const Shapes := preload("res://entities/player/mage_shapes.gd")
const R := 0.585

## stone/edge = o disco; low, mid, high = a onda e as pontas, da raiz à ponta; spark = os
## entalhes acesos.
const LOOK := {
	MageModel.VELHO: {stone = Color("1c1a34"), edge = Color("5a5478"), low = Color("5a3a22"), mid = Color("9a6a38"), high = Color("e8c27a"), spark = Color("9ee6ff")},
	MageModel.RAIO: {stone = Color("1c1440"), edge = Color("5c4a94"), low = Color("7a3ad0"), mid = Color("f0b428"), high = Color("fff69a"), spark = Color("ffe14a")},
	MageModel.FOGO: {stone = Color("241018"), edge = Color("6e4048"), low = Color("9a1c10"), mid = Color("f0601c"), high = Color("ffd76a"), spark = Color("ff8a2a")},
	MageModel.GELO: {stone = Color("131a48"), edge = Color("5a6ea8"), low = Color("5a8ae4"), mid = Color("a4d8fa"), high = Color("ffffff"), spark = Color("a8f0ff")},
	MageModel.PLASMA: {stone = Color("22102e"), edge = Color("7a4a7e"), low = Color("6a30c8"), mid = Color("e83a4a"), high = Color("ffd8a0"), spark = Color("ff6af0")},
	MageModel.VAPOR: {stone = Color("16103e"), edge = Color("5a48a0"), low = Color("3a2ed0"), mid = Color("9a48f4"), high = Color("fcd5ff"), spark = Color("d08cff")},
	MageModel.TORMENTA: {stone = Color("101c44"), edge = Color("4a6aa8"), low = Color("4a34c8"), mid = Color("4ad8e8"), high = Color("f4ffff"), spark = Color("7af0f0")},
}


static func build(m: MageModel) -> Node3D:
	var dais := Node3D.new()
	var look: Dictionary = LOOK[m.kind]
	_disc(m, dais, look)
	_wave(m, dais, look)
	# atrás da onda, uma ponta; do outro lado, um molho delas deitado para fora
	var spikes: Array = [[Vector3(0.5, 0.0, 0.02), Vector3(0.2, 0.28, -0.05), 0.065], [Vector3(0.52, 0.0, 0.12), Vector3(0.34, 0.2, 0.0), 0.07],
			[Vector3(0.5, -0.01, 0.2), Vector3(0.39, 0.06, 0.02), 0.06]]
	var back := [Vector3(-0.37, 0.0, 0.14), Vector3(-0.13, 0.27, -0.02), 0.045]
	match m.kind:
		MageModel.VELHO:
			_shard(m, dais, look, back[0], back[1], back[2])
			_meadow(m, dais, look)
		MageModel.RAIO:
			_bolt(m, dais, look, back[0], back[1], 0.03)
			for k: Array in spikes:
				_bolt(m, dais, look, k[0], (k[1] as Vector3) * 1.05, 0.042)
		MageModel.FOGO, MageModel.VAPOR:
			var fire := Elements.FOGO if m.kind == MageModel.FOGO else Elements.VAPOR
			_shard(m, dais, look, back[0], back[1], back[2])
			for k: Array in spikes:
				_shard(m, dais, look, k[0], (k[1] as Vector3) * 0.75, k[2])
			for k: Array in [[Vector3(0.52, 0.0, -0.05), 0.2, 0.34], [Vector3(0.68, 0.02, 0.08), 0.15, 0.23], [Vector3(-0.44, 0.0, -0.12), 0.17, 0.26]]:
				var flame := Parts.fire_quad(fire, k[1], k[2], 0.0)
				flame.position = k[0]
				dais.add_child(flame)
		MageModel.TORMENTA:
			_shard(m, dais, look, back[0], back[1], back[2])
			_shard(m, dais, look, spikes[1][0], spikes[1][1], spikes[1][2])
			for k: Array in [spikes[0], spikes[2]]:
				_bolt(m, dais, LOOK[MageModel.RAIO], k[0], k[1], 0.036)
		_:
			_shard(m, dais, look, back[0], back[1], back[2])
			for k: Array in spikes:
				_shard(m, dais, look, k[0], k[1], k[2])
	return dais


## Dois degraus de pedra com um vão escuro no meio, onde ficam os entalhes acesos.
static func _disc(m: MageModel, dais: Node3D, look: Dictionary) -> void:
	var dark := (look.stone as Color).darkened(0.35)
	m.part(dais, MageModel.cyl(R, R + 0.012, 0.03, 28), look.stone, Vector3(0, -0.015, 0))
	m.part(dais, Shapes.lathe([[R + 0.004, 0.004], [R + 0.016, -0.014]], 28), look.edge)
	# poça rasa do elemento, debaixo dos pés
	m.part(dais, MageModel.cyl(0.36, 0.36, 0.004, 20), look.low, Vector3(0.1, 0.002, 0.16)).scale.z = 0.62
	m.part(dais, MageModel.cyl(0.3, 0.3, 0.004, 20), (look.stone as Color).lerp(look.low, 0.25), Vector3(0.06, 0.004, 0.13)).scale.z = 0.62
	m.part(dais, MageModel.cyl(R - 0.03, R - 0.03, 0.06, 28), dark, Vector3(0, -0.055, 0))
	m.part(dais, MageModel.cyl(R + 0.012, R - 0.03, 0.022, 28), look.edge, Vector3(0, -0.092, 0))
	m.part(dais, Shapes.lathe([[R - 0.03, -0.078], [R + 0.014, -0.082]], 28), (look.edge as Color).lightened(0.4))
	m.part(dais, MageModel.cyl(R - 0.03, R - 0.12, 0.05, 28), (look.edge as Color).darkened(0.35), Vector3(0, -0.125, 0))
	for k in 14:
		var a := TAU * k / 14.0 + 0.1
		m.part(dais, MageModel.box(0.018, 0.034, 0.012), look.spark, Vector3(sin(a), 0, cos(a)) * (R - 0.026) + Vector3.DOWN * 0.055,
				Vector3(0, rad_to_deg(a), 0), 0.55)


## A onda: nasce fina na frente, corre a beirada e se enrola para cima de um lado.
static func _wave(m: MageModel, dais: Node3D, look: Dictionary) -> void:
	var low: Color = look.low
	var mid: Color = look.mid
	var high: Color = look.high
	m.part(dais, Shapes.tube([Vector3(0.52, 0.0, 0.27), Vector3(0.24, 0.0, 0.54), Vector3(-0.16, 0.01, 0.57), Vector3(-0.46, 0.045, 0.38),
			Vector3(-0.62, 0.12, 0.2), Vector3(-0.63, 0.23, 0.12), Vector3(-0.55, 0.32, 0.1)],
			[0.008, 0.012, 0.018, 0.048, 0.078, 0.054, 0.006], 7, 4, [mid, mid.lerp(low, 0.4), mid, low, mid.lerp(low, 0.25), mid.lerp(high, 0.4), high]), Color.WHITE)
	# a crista clara, por dentro da curva
	m.part(dais, Shapes.tube([Vector3(0.46, 0.012, 0.26), Vector3(0.22, 0.02, 0.5), Vector3(-0.14, 0.035, 0.54), Vector3(-0.4, 0.075, 0.37),
			Vector3(-0.55, 0.15, 0.24), Vector3(-0.57, 0.24, 0.16), Vector3(-0.54, 0.32, 0.12)],
			[0.006, 0.012, 0.016, 0.028, 0.034, 0.026, 0.004], 5, 4), high)


static func _shard(m: MageModel, dais: Node3D, look: Dictionary, at: Vector3, reach: Vector3, thick: float) -> void:
	var mi := m.part(dais, Shapes.crystal(reach.length(), thick, look.low, look.high, 5, 0.3, 0.6, Vector3.ZERO, look.mid), Color.WHITE, at)
	Parts.aim(mi, reach)


## Um raio parado: ziguezague grosso na raiz e fino na ponta.
static func _bolt(m: MageModel, dais: Node3D, look: Dictionary, at: Vector3, reach: Vector3, thick: float) -> void:
	var side := reach.cross(Vector3.BACK).normalized() * reach.length() * 0.2
	m.part(dais, Shapes.tube([Vector3.ZERO, reach * 0.36 + side, reach * 0.42 - side * 0.5, reach * 0.74 + side * 0.6, reach * 0.78 - side * 0.3, reach],
			[thick * 0.8, thick, thick * 0.9, thick * 0.8, thick * 0.65, 0.004], 5, 1, [look.low, look.mid, look.mid, look.high, look.high, Color.WHITE]), Color.WHITE, at, Vector3.ZERO, 0.25)


## O chão do Velho Errante: tufos de capim, dois cogumelos e uma pedra.
static func _meadow(m: MageModel, dais: Node3D, look: Dictionary) -> void:
	for k: Array in [[Vector3(0.5, 0.0, 0.05), 1.0], [Vector3(0.38, 0.0, -0.22), 0.8], [Vector3(-0.44, 0.0, -0.1), 0.9]]:
		for i in 5:
			var out := Vector3(-0.5 + 0.25 * i, 1.0 - 0.14 * absf(i - 2.0), 0.12 * (i % 2)) * 0.2 * float(k[1])
			Parts.aim(m.part(dais, Shapes.crystal(out.length(), 0.022, Color("2c5a34"), Color("9ac85a"), 4, 0.35, 0.7), Color.WHITE, k[0] + Vector3(0.02 * (i - 2), 0, 0)), out)
	for k: Array in [[Vector3(0.62, 0.0, 0.1), 1.0], [Vector3(0.7, -0.03, 0.02), 0.7]]:
		var s: float = k[1]
		m.part(dais, MageModel.cyl(0.022 * s, 0.03 * s, 0.11 * s, 7), Color("e8dcc0"), (k[0] as Vector3) + Vector3.UP * 0.055 * s)
		m.part(dais, Shapes.lathe([[0.006, 0.075], [0.055, 0.055], [0.078, 0.0], [0.03, -0.006]], 10), Color("4ab4d8"), (k[0] as Vector3) + Vector3.UP * 0.1 * s,
				Vector3(0, 0, -8), 0.25).scale = Vector3.ONE * s
	m.part(dais, MageModel.sph(0.08, 6), look.edge, Vector3(0.47, 0.02, 0.24)).scale = Vector3(1.2, 0.7, 0.9)
