class_name BossModels
extends RefCounted
## Modelos (só o visual) dos mini-chefes e dos chefões, no clima dos monstros
## de fantasia dos RPGs pixelados antigos. Frente em +Z, pés em y = 0.
##
## O tamanho é medido em "magos": build(&"ciclope", altura_do_mago) devolve o
## ciclope com FACTORS[&"ciclope"] vezes a altura do mago.
##
## Mini-chefes (3x ou mais): slime_rei, capitao, ciclope, minotauro, aranha.
## Chefões (5 a 6x): dragao, demonio.

const TOON := preload("res://shaders/toon_char.gdshader")
const BLOB := preload("res://shaders/blob_shadow.gdshader")

const FACTORS := {
	&"slime_rei": 3.0, &"capitao": 3.0, &"ciclope": 3.3, &"minotauro": 3.3, &"aranha": 3.0,
	&"dragao": 6.0, &"demonio": 5.6,
}


static func build(kind: StringName, mage_height: float) -> Node3D:
	var b := BossModels.new()
	var root: Node3D
	match kind:
		&"slime_rei", &"capitao":
			root = MobModels.build(kind)
		_:
			root = Node3D.new()
			root.name = String(kind).to_pascal_case()
			match kind:
				&"ciclope":
					b._cyclops(root)
				&"minotauro":
					b._minotaur(root)
				&"aranha":
					b._spider(root)
				&"dragao":
					b._dragon(root)
				&"demonio":
					b._demon(root)
	root.scale = Vector3.ONE
	var box := measure(root)
	root.scale = Vector3.ONE * (mage_height * float(FACTORS[kind]) / box.size.y)
	return root


## Caixa que envolve as peças do modelo (sem a sombra do chão), já com a
## escala do próprio nó.
static func measure(node: Node3D) -> AABB:
	var boxes: Array[AABB] = []
	_collect(node, Transform3D(node.basis, Vector3.ZERO), boxes)
	var total := boxes[0]
	for bb in boxes:
		total = total.merge(bb)
	return total


static func _collect(node: Node, xf: Transform3D, boxes: Array[AABB]) -> void:
	var mi := node as MeshInstance3D
	if mi and mi.mesh and not mi.mesh is PlaneMesh:
		boxes.append(xf * mi.mesh.get_aabb())
	for c in node.get_children():
		var n := c as Node3D
		_collect(c, xf * n.transform if n else xf, boxes)


# ---------------------------------------------------------------- mini-chefes

func _cyclops(r: Node3D) -> void:
	_shadow(r, Vector2(1.5, 1.0))
	var skin := Color("c9925e")
	var dark := Color("9c6a44")
	var cloth := Color("6e4a2c")
	for s: int in [1, -1]:
		_limb(r, Vector3(0.22 * s, 0.62, 0), Vector3(0.27 * s, 0.1, 0.02), 0.17, 0.13, skin)
		_sphere(r, 0.15, dark, Vector3(0.28 * s, 0.07, 0.09), Vector3(1.1, 0.55, 1.4))
	_part(r, _cyl(0.34, 0.42, 0.3), cloth, Vector3(0, 0.68, 0))
	_part(r, _cyl(0.355, 0.355, 0.08), Color("3f2a1a"), Vector3(0, 0.82, 0))
	_sphere(r, 0.11, Color("d9c9a0"), Vector3(0, 0.81, 0.34), Vector3(1, 1, 0.5))
	_sphere(r, 0.4, skin, Vector3(0, 1.02, 0.02), Vector3(1.05, 0.95, 0.9))
	_sphere(r, 0.48, skin, Vector3(0, 1.32, -0.03), Vector3(1.25, 0.85, 0.85))
	# braços: esquerdo caído, direito levantando a clava
	_limb(r, Vector3(-0.52, 1.46, 0), Vector3(-0.74, 1.02, 0.08), 0.17, 0.12, skin)
	_limb(r, Vector3(-0.74, 1.02, 0.08), Vector3(-0.76, 0.66, 0.22), 0.13, 0.11, skin)
	_sphere(r, 0.14, dark, Vector3(-0.76, 0.6, 0.24))
	_limb(r, Vector3(0.52, 1.46, 0), Vector3(0.82, 1.18, 0.12), 0.17, 0.12, skin)
	_limb(r, Vector3(0.82, 1.18, 0.12), Vector3(0.86, 1.44, 0.34), 0.13, 0.11, skin)
	_sphere(r, 0.14, dark, Vector3(0.86, 1.46, 0.35))
	var wood := Color("7a4a28")
	_limb(r, Vector3(0.84, 1.28, 0.35), Vector3(1.05, 2.12, 0.28), 0.07, 0.19, wood)
	_sphere(r, 0.2, wood, Vector3(1.05, 2.12, 0.28))
	for p: Vector3 in [Vector3(0.9, 2.0, 0.42), Vector3(1.22, 2.08, 0.36), Vector3(1.02, 2.28, 0.34)]:
		_sphere(r, 0.055, Color("cfd4de"), p)
	# cabeça com um olho só
	var head := _pivot(r, Vector3(0, 1.82, 0.1), -28.0)
	_sphere(head, 0.3, skin, Vector3.ZERO, Vector3(1, 0.95, 0.95))
	_sphere(head, 0.15, Color("f6f2e6"), Vector3(0, 0.04, 0.24), Vector3(1.15, 0.95, 0.6), 0.25)
	_sphere(head, 0.072, Color("c0301c"), Vector3(0, 0.035, 0.325), Vector3(1, 1, 0.5), 0.6)
	_sphere(head, 0.034, Color("150a0a"), Vector3(0, 0.035, 0.36), Vector3(1, 1, 0.5))
	_part(head, _box(Vector3(0.4, 0.075, 0.12)), dark, Vector3(0, 0.19, 0.22))
	_part(head, _box(Vector3(0.24, 0.07, 0.06)), Color("3a1a14"), Vector3(0, -0.16, 0.25))
	for s: int in [1, -1]:
		_part(head, _cone(0.035, 0.11), Color("efe6cc"), Vector3(0.09 * s, -0.12, 0.285))
		_sphere(head, 0.09, skin, Vector3(0.3 * s, 0.02, 0), Vector3(0.6, 1.2, 0.6))
	_part(head, _cone(0.07, 0.2), Color("efe6cc"), Vector3(0, 0.36, 0.04), Vector3(10, 0, 0))


func _minotaur(r: Node3D) -> void:
	_shadow(r, Vector2(1.5, 1.0))
	var fur := Color("7d4a2e")
	var chest := Color("a56a44")
	var hoof := Color("2c1c18")
	for s: int in [1, -1]:
		_limb(r, Vector3(0.2 * s, 0.72, 0), Vector3(0.3 * s, 0.38, 0.12), 0.18, 0.12, fur)
		_limb(r, Vector3(0.3 * s, 0.38, 0.12), Vector3(0.3 * s, 0.1, -0.02), 0.11, 0.1, fur)
		_part(r, _cyl(0.11, 0.15, 0.14), hoof, Vector3(0.3 * s, 0.07, 0.02))
	_part(r, _cyl(0.29, 0.33, 0.24), Color("8c2a22"), Vector3(0, 0.76, 0))
	_part(r, _box(Vector3(0.22, 0.42, 0.05)), Color("a8362a"), Vector3(0, 0.6, 0.3), Vector3(-8, 0, 0))
	_part(r, _cyl(0.31, 0.31, 0.08), Color("e0ac38"), Vector3(0, 0.89, 0))
	_limb(r, Vector3(0, 0.85, 0), Vector3(0, 1.3, 0), 0.27, 0.42, fur)
	_sphere(r, 0.45, fur, Vector3(0, 1.38, -0.02), Vector3(1.25, 0.8, 0.85))
	for s: int in [1, -1]:
		_sphere(r, 0.23, chest, Vector3(0.18 * s, 1.34, 0.25), Vector3(1, 0.85, 0.6))
		_sphere(r, 0.2, fur, Vector3(0.57 * s, 1.52, 0))
		_limb(r, Vector3(0.57 * s, 1.5, 0), Vector3(0.78 * s, 1.1, 0.06), 0.16, 0.11, fur)
		_limb(r, Vector3(0.78 * s, 1.1, 0.06), Vector3(0.7 * s, 0.82, 0.32), 0.13, 0.1, chest)
		_sphere(r, 0.13, chest, Vector3(0.69 * s, 0.79, 0.34))
	# machado de duas lâminas na mão direita
	_limb(r, Vector3(0.69, 0.3, 0.36), Vector3(0.8, 2.05, 0.34), 0.045, 0.045, Color("6b4326"))
	var blade := PackedVector2Array([Vector2(0.03, 0.09), Vector2(0.34, 0.28), Vector2(0.42, 0.0),
			Vector2(0.34, -0.28), Vector2(0.03, -0.09)])
	for s: int in [1, -1]:
		_part(r, _membrane(blade, s), Color("b9c2d2"), Vector3(0.79, 1.86, 0.36), Vector3(-20, 0, 0))
	_sphere(r, 0.075, Color("e0ac38"), Vector3(0.79, 1.86, 0.38))
	# cabeça de touro
	var head := _pivot(r, Vector3(0, 1.82, 0.16), -26.0)
	_sphere(head, 0.27, fur, Vector3.ZERO, Vector3(1.05, 1.0, 0.95))
	_sphere(head, 0.19, chest, Vector3(0, -0.11, 0.22), Vector3(1.15, 0.85, 1.0))
	for s: int in [1, -1]:
		_sphere(head, 0.035, hoof, Vector3(0.085 * s, -0.09, 0.4))
		_part(head, _box(Vector3(0.11, 0.06, 0.04)), Color("ff4a2a"), Vector3(0.12 * s, 0.07, 0.245),
				Vector3(0, 0, 16.0 * s), Vector3.ONE, 1.6)
		_part(head, _box(Vector3(0.16, 0.055, 0.07)), hoof, Vector3(0.13 * s, 0.13, 0.235),
				Vector3(0, 0, 24.0 * s))
		_limb(head, Vector3(0.2 * s, 0.14, 0), Vector3(0.52 * s, 0.22, 0.02), 0.085, 0.065,
				Color("efe3c2"))
		_limb(head, Vector3(0.52 * s, 0.22, 0.02), Vector3(0.6 * s, 0.55, 0.1), 0.065, 0.0,
				Color("efe3c2"))
		_part(head, _cone(0.075, 0.2), fur, Vector3(0.3 * s, -0.02, -0.04), Vector3(0, 0, -100.0 * s))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.055
	ring.outer_radius = 0.085
	_part(head, ring, Color("f0bc3c"), Vector3(0, -0.2, 0.39), Vector3(70, 0, 0), Vector3.ONE, 0.3)


func _spider(r: Node3D) -> void:
	_shadow(r, Vector2(2.4, 1.6))
	var body := Color("46304a")
	var leg := Color("2e2034")
	var mark := Color("d8362c")
	_sphere(r, 0.52, body, Vector3(0, 0.74, -0.42), Vector3(1.0, 0.9, 1.15))
	for p: Array in [[Vector3(0, 1.2, -0.42), 0.14], [Vector3(0, 1.14, -0.67), 0.11],
			[Vector3(0, 1.16, -0.17), 0.09]]:
		_sphere(r, p[1], mark, p[0], Vector3(1, 0.45, 1), 0.3)
	for s: int in [1, -1]:
		_sphere(r, 0.09, mark, Vector3(0.3 * s, 1.08, -0.45), Vector3(1, 0.5, 1.4), 0.3)
	_sphere(r, 0.33, body, Vector3(0, 0.6, 0.2), Vector3(1, 0.8, 1))
	_sphere(r, 0.2, body, Vector3(0, 0.66, 0.47))
	for e: Array in [[0.07, 0.74, 0.062], [0.165, 0.71, 0.04], [0.05, 0.85, 0.032], [0.13, 0.82, 0.032]]:
		for s: int in [1, -1]:
			_sphere(r, e[2], Color("ff3b30"), Vector3(e[0] * s, e[1], 0.62), Vector3.ONE, 1.6)
	for s: int in [1, -1]:
		_limb(r, Vector3(0.1 * s, 0.56, 0.58), Vector3(0.13 * s, 0.38, 0.74), 0.07, 0.05, leg)
		_limb(r, Vector3(0.13 * s, 0.38, 0.74), Vector3(0.05 * s, 0.17, 0.76), 0.045, 0.0,
				Color("e9ddc4"))
		# quatro pernas de cada lado, com o joelho bem alto
		for i in 4:
			var t := i / 3.0
			var hip := Vector3(0.22 * s, 0.62, 0.34 - 0.42 * t)
			var knee := Vector3((0.82 + 0.1 * sin(t * PI)) * s, 1.3 - 0.06 * i, 0.9 - 1.75 * t)
			var foot := Vector3((1.28 + 0.14 * sin(t * PI)) * s, 0.03, 1.22 - 2.4 * t)
			_limb(r, hip, knee, 0.085, 0.065, leg)
			_sphere(r, 0.085, mark.darkened(0.3), knee)
			_limb(r, knee, foot, 0.065, 0.012, leg)


# ---------------------------------------------------------------- chefões

func _dragon(r: Node3D) -> void:
	_shadow(r, Vector2(2.8, 1.9))
	var red := Color("b23428")
	var dark := Color("7a1f22")
	var belly := Color("e9b552")
	var bone := Color("efe3c2")
	# asas abertas (atrás do corpo)
	var wing := PackedVector2Array([Vector2(0, 0), Vector2(0.45, 0.75), Vector2(1.0, 1.05),
			Vector2(1.75, 0.95), Vector2(1.45, 0.6), Vector2(1.55, 0.2), Vector2(1.12, 0.28),
			Vector2(1.05, -0.15), Vector2(0.68, 0.06), Vector2(0.45, -0.3), Vector2(0.12, -0.2)])
	for s: int in [1, -1]:
		var w := _pivot(r, Vector3(0.28 * s, 1.35, -0.4), -30.0)
		_part(w, _membrane(wing, s), dark, Vector3.ZERO)
		_limb(w, Vector3.ZERO, Vector3(0.45 * s, 0.75, 0.02), 0.11, 0.08, red)
		_limb(w, Vector3(0.45 * s, 0.75, 0.02), Vector3(1.0 * s, 1.05, 0.02), 0.08, 0.06, red)
		_limb(w, Vector3(1.0 * s, 1.05, 0.02), Vector3(1.75 * s, 0.95, 0.02), 0.06, 0.015, red)
		for tip: Vector2 in [Vector2(1.55, 0.2), Vector2(1.05, -0.15), Vector2(0.45, -0.3)]:
			_limb(w, Vector3(0.95 * s, 1.0, 0.02), Vector3(tip.x * s, tip.y, 0.02), 0.035, 0.012, red)
		_limb(w, Vector3(1.0 * s, 1.05, 0), Vector3(1.04 * s, 1.3, 0.04), 0.045, 0.0, bone)
	# cauda enrolando para o lado
	var tail := [Vector3(0, 0.6, -0.55), Vector3(0.55, 0.36, -0.95), Vector3(1.2, 0.22, -0.72),
			Vector3(1.55, 0.17, -0.12), Vector3(1.45, 0.17, 0.42)]
	for i in tail.size() - 1:
		_limb(r, tail[i], tail[i + 1], 0.3 - i * 0.065, 0.235 - i * 0.065, red)
		_sphere(r, 0.235 - i * 0.06, red, tail[i + 1])
		_part(r, _cone(0.07, 0.2), bone, tail[i + 1] + Vector3(0, 0.25 - i * 0.05, 0))
	_part(r, _cone(0.13, 0.36), bone, Vector3(1.42, 0.17, 0.62), Vector3(90, -8, 0))
	# corpo, pernas e barriga
	_sphere(r, 0.62, red, Vector3(0, 0.82, -0.32), Vector3(1.05, 0.95, 1.15))
	_sphere(r, 0.5, red, Vector3(0, 1.0, 0.14))
	for i in 4:
		_sphere(r, 0.3 - i * 0.025, belly, Vector3(0, 1.08 - i * 0.17, 0.47 + i * 0.015 - 0.012 * i * i),
				Vector3(1.15, 0.55, 0.62))
	for s: int in [1, -1]:
		_sphere(r, 0.3, red, Vector3(0.52 * s, 0.62, -0.45), Vector3(0.9, 1.1, 1.1))
		_limb(r, Vector3(0.58 * s, 0.55, -0.35), Vector3(0.72 * s, 0.1, -0.2), 0.18, 0.13, red)
		_limb(r, Vector3(0.38 * s, 0.95, 0.25), Vector3(0.55 * s, 0.52, 0.55), 0.18, 0.12, red)
		_limb(r, Vector3(0.55 * s, 0.52, 0.55), Vector3(0.55 * s, 0.1, 0.6), 0.13, 0.12, red)
		for foot: Vector3 in [Vector3(0.55 * s, 0.09, 0.66), Vector3(0.74 * s, 0.09, -0.12)]:
			_sphere(r, 0.17, dark, foot, Vector3(1.05, 0.6, 1.2))
			for k in 3:
				_part(r, _cone(0.038, 0.17), bone, foot + Vector3((k - 1) * 0.1, -0.02, 0.22),
						Vector3(90, 0, 0))
	for p: Vector3 in [Vector3(0, 1.36, -0.55), Vector3(0, 1.26, -0.82), Vector3(0, 1.45, -0.22)]:
		_part(r, _cone(0.1, 0.3), bone, p, Vector3(-18, 0, 0))
	# pescoço subindo até a cabeça
	var neck := [Vector3(0, 1.18, 0.24), Vector3(0, 1.56, 0.34), Vector3(0, 1.88, 0.5)]
	for i in neck.size() - 1:
		_limb(r, neck[i], neck[i + 1], 0.3 - i * 0.06, 0.24 - i * 0.04, red)
		_sphere(r, 0.24 - i * 0.04, red, neck[i + 1])
		_sphere(r, 0.14, belly, neck[i] + Vector3(0, 0.18, 0.22 - i * 0.04), Vector3(1.1, 1.3, 0.5))
	var head := _pivot(r, Vector3(0, 2.02, 0.62), -14.0)
	_sphere(head, 0.3, red, Vector3.ZERO, Vector3(1.1, 0.9, 1.0))
	_part(head, _box(Vector3(0.34, 0.17, 0.4)), red, Vector3(0, 0.0, 0.36))
	_sphere(head, 0.17, red, Vector3(0, 0.0, 0.54), Vector3(1.05, 0.55, 0.8))
	_part(head, _box(Vector3(0.28, 0.1, 0.34)), Color("2a0c10"), Vector3(0, -0.13, 0.33))
	_part(head, _box(Vector3(0.3, 0.07, 0.4)), dark, Vector3(0, -0.29, 0.3), Vector3(12, 0, 0))
	_sphere(head, 0.09, Color("ff8a2a"), Vector3(0, -0.17, 0.4), Vector3(1.4, 0.6, 1.2), 1.6)
	for s: int in [1, -1]:
		for z: float in [0.34, 0.5]:
			_part(head, _cone(0.035, 0.13), bone, Vector3(0.13 * s, -0.13, z), Vector3(180, 0, 0))
		_part(head, _cone(0.035, 0.11), bone, Vector3(0.12 * s, -0.22, 0.47))
		_sphere(head, 0.035, Color("2a0c10"), Vector3(0.09 * s, 0.09, 0.6))
		_sphere(head, 0.075, Color("ffe04a"), Vector3(0.19 * s, 0.1, 0.25), Vector3(1, 0.85, 0.7), 1.8)
		_part(head, _box(Vector3(0.02, 0.1, 0.02)), Color("2a0c10"), Vector3(0.19 * s, 0.1, 0.305))
		_part(head, _box(Vector3(0.2, 0.06, 0.12)), dark, Vector3(0.19 * s, 0.19, 0.24),
				Vector3(0, 0, 22.0 * s))
		_limb(head, Vector3(0.2 * s, 0.18, -0.06), Vector3(0.42 * s, 0.44, -0.3), 0.095, 0.06, bone)
		_limb(head, Vector3(0.42 * s, 0.44, -0.3), Vector3(0.48 * s, 0.7, -0.34), 0.06, 0.0, bone)
		_limb(head, Vector3(0.28 * s, -0.04, -0.02), Vector3(0.55 * s, 0.02, -0.16), 0.06, 0.0, bone)


func _demon(r: Node3D) -> void:
	_shadow(r, Vector2(2.0, 1.3))
	var skin := Color("8e2233")
	var dark := Color("2b1630")
	var horn := Color("d9cbb0")
	var fire := Color("ffb52e")
	var wing := PackedVector2Array([Vector2(0, 0), Vector2(0.3, 0.72), Vector2(0.85, 1.12),
			Vector2(1.22, 0.55), Vector2(1.3, -0.35), Vector2(0.98, -0.02), Vector2(0.86, -0.55),
			Vector2(0.58, -0.14), Vector2(0.36, -0.52), Vector2(0.12, -0.18)])
	for s: int in [1, -1]:
		var w := _pivot(r, Vector3(0.3 * s, 1.6, -0.28), -24.0)
		_part(w, _membrane(wing, s), Color("4a2466"), Vector3.ZERO)
		_limb(w, Vector3.ZERO, Vector3(0.3 * s, 0.72, 0.02), 0.09, 0.07, dark)
		_limb(w, Vector3(0.3 * s, 0.72, 0.02), Vector3(0.85 * s, 1.12, 0.02), 0.07, 0.045, dark)
		_limb(w, Vector3(0.85 * s, 1.12, 0.02), Vector3(1.3 * s, -0.35, 0.02), 0.045, 0.012, dark)
		_limb(w, Vector3(0.85 * s, 1.12, 0), Vector3(0.9 * s, 1.34, 0.04), 0.04, 0.0, horn)
	# pernas com cascos
	for s: int in [1, -1]:
		_limb(r, Vector3(0.2 * s, 0.9, 0), Vector3(0.34 * s, 0.52, 0.18), 0.19, 0.12, skin)
		_limb(r, Vector3(0.34 * s, 0.52, 0.18), Vector3(0.34 * s, 0.14, -0.04), 0.11, 0.09, dark)
		_part(r, _cyl(0.1, 0.16, 0.17), Color("140b12"), Vector3(0.34 * s, 0.085, 0.01))
	_limb(r, Vector3(0, 0.85, -0.2), Vector3(0.55, 0.3, -0.55), 0.09, 0.05, skin)
	_limb(r, Vector3(0.55, 0.3, -0.55), Vector3(1.0, 0.55, -0.2), 0.05, 0.03, skin)
	_part(r, _cone(0.1, 0.24), dark, Vector3(1.05, 0.66, -0.17), Vector3(0, 0, -30))
	_part(r, _cyl(0.27, 0.33, 0.22), dark, Vector3(0, 0.92, 0))
	_sphere(r, 0.11, horn, Vector3(0, 0.95, 0.31), Vector3(1, 1.1, 0.5))
	_part(r, _box(Vector3(0.2, 0.4, 0.05)), dark, Vector3(0, 0.72, 0.32), Vector3(-10, 0, 0))
	_limb(r, Vector3(0, 1.0, 0), Vector3(0, 1.52, 0), 0.26, 0.44, skin)
	_sphere(r, 0.46, skin, Vector3(0, 1.6, -0.02), Vector3(1.25, 0.82, 0.82))
	# núcleo de fogo no peito
	_sphere(r, 0.13, fire, Vector3(0, 1.45, 0.38), Vector3(1, 1.15, 0.55), 1.8)
	for a: float in [35.0, 145.0, 215.0, 325.0]:
		var v := Vector3(cos(deg_to_rad(a)), sin(deg_to_rad(a)), 0)
		_limb(r, Vector3(0, 1.45, 0.4) + v * 0.1, Vector3(0, 1.45, 0.35) + v * 0.34, 0.028, 0.008,
				Color("ff6a1a"), 1.4)
	for s: int in [1, -1]:
		_sphere(r, 0.23, dark, Vector3(0.6 * s, 1.76, 0))
		_part(r, _cone(0.08, 0.28), horn, Vector3(0.66 * s, 1.99, 0), Vector3(0, 0, -20.0 * s))
		_limb(r, Vector3(0.6 * s, 1.7, 0), Vector3(0.86 * s, 1.25, 0.1), 0.17, 0.11, skin)
		_limb(r, Vector3(0.86 * s, 1.25, 0.1), Vector3(0.88 * s, 0.86, 0.34), 0.13, 0.1, dark)
		_sphere(r, 0.13, skin, Vector3(0.88 * s, 0.82, 0.36))
		for k in 3:
			_part(r, _cone(0.035, 0.2), horn, Vector3(0.88 * s + (k - 1) * 0.085, 0.66, 0.4),
					Vector3(168, 0, 0))
	# chama na mão direita
	_sphere(r, 0.15, Color("ff6a1a"), Vector3(0.94, 1.02, 0.5), Vector3.ONE, 1.4)
	_part(r, _cone(0.11, 0.3), fire, Vector3(0.94, 1.22, 0.5), Vector3.ZERO, Vector3.ONE, 1.6)
	var head := _pivot(r, Vector3(0, 2.08, 0.14), -24.0)
	_sphere(head, 0.27, skin, Vector3.ZERO, Vector3(1.0, 1.05, 0.95))
	_part(head, _box(Vector3(0.3, 0.14, 0.14)), skin, Vector3(0, -0.19, 0.17))
	_part(head, _box(Vector3(0.22, 0.055, 0.04)), fire, Vector3(0, -0.14, 0.25), Vector3.ZERO,
			Vector3.ONE, 1.4)
	for s: int in [1, -1]:
		_part(head, _box(Vector3(0.11, 0.055, 0.05)), Color("ffe04a"), Vector3(0.11 * s, 0.04, 0.25),
				Vector3(0, 0, 18.0 * s), Vector3.ONE, 2.0)
		_part(head, _box(Vector3(0.17, 0.06, 0.09)), dark, Vector3(0.12 * s, 0.11, 0.23),
				Vector3(0, 0, 24.0 * s))
		_part(head, _cone(0.03, 0.1), horn, Vector3(0.08 * s, -0.17, 0.26))
		_limb(head, Vector3(0.18 * s, 0.14, 0), Vector3(0.5 * s, 0.3, -0.02), 0.11, 0.085, horn)
		_limb(head, Vector3(0.5 * s, 0.3, -0.02), Vector3(0.62 * s, 0.62, 0.02), 0.085, 0.055, horn)
		_limb(head, Vector3(0.62 * s, 0.62, 0.02), Vector3(0.48 * s, 0.86, 0.08), 0.055, 0.0, horn)


# ---------------------------------------------------------------- peças

func _part(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO,
		scl := Vector3.ONE, emission := 0.0) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("self_light", 0.16)
	if emission > 0.0:
		m.set_shader_parameter("emission_color", col)
		m.set_shader_parameter("emission_energy", emission)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, radius: float, col: Color, pos: Vector3, scl := Vector3.ONE,
		emission := 0.0) -> void:
	_part(parent, _sph(radius), col, pos, Vector3.ZERO, scl, emission)


## Cilindro de `from` (raio `r_from`) até `to` (raio `r_to`): braços, pernas,
## chifres, ossos.
func _limb(parent: Node3D, from: Vector3, to: Vector3, r_from: float, r_to: float, col: Color,
		emission := 0.0) -> void:
	var y := (to - from).normalized()
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var mi := _part(parent, _cyl(r_to, r_from, from.distance_to(to)), col, Vector3.ZERO,
			Vector3.ZERO, Vector3.ONE, emission)
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (from + to) * 0.5)


## Nó inclinado (graus em X): cabeças e asas viradas para a câmera de cima.
func _pivot(parent: Node3D, pos: Vector3, tilt: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.x = tilt
	parent.add_child(n)
	return n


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


## Placa fina de duas faces com o contorno dado (asas e lâminas). `s` = -1
## espelha para o outro lado.
static func _membrane(outline: PackedVector2Array, s: int) -> ArrayMesh:
	var idx := Geometry2D.triangulate_polygon(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [1, -1]:
		st.set_normal(Vector3(0, 0, side))
		for t in range(0, idx.size(), 3):
			var tri := [outline[idx[t]], outline[idx[t + 1]], outline[idx[t + 2]]]
			var clockwise: bool = (tri[1] - tri[0]).cross(tri[2] - tri[0]) * s * side < 0.0
			if not clockwise:
				tri.reverse()
			for p: Vector2 in tri:
				st.add_vertex(Vector3(p.x * s, p.y, 0.0))
	return st.commit()


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 14
	m.rings = 1
	return m


static func _cone(radius: float, h: float) -> CylinderMesh:
	return _cyl(0.0, radius, h)


static func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 20
	m.rings = 10
	return m


static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m
