@tool
extends RefCounted
## Peças que mais de um mago usa: botas, braços, rosto, chamas, partículas, os cajados
## de cada elemento e a aura (runas no chão, partículas em volta).
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

const Shapes := preload("res://entities/player/mage_shapes.gd")
const FLAME := preload("res://shaders/fx_flame.gdshader")

const VOID := Color("140b1c")
const IRON := Color("2f2530")
const LEATHER := Color("5e3519")
const GOLD := Color("e8b13a")
const ICE := Color("dff8ff")
const ICE_LOW := Color("3f7fc4")   # os cristais de gelo: base azul, meio ciano e ponta branca
const ICE_MID := Color("7cd4f4")

## As cinco cores da chama: beirada, contorno, corpo, quente e miolo.
const FLAMES := {
	Elements.FOGO: [Color("c81e14"), Color("c81e14"), Color("fb5f1a"), Color("ffb03a"), Color("fff79c")],
	Elements.VAPOR: [Color("2734c4"), Color("4a2fe0"), Color("7e36f4"), Color("bc68fd"), Color("fdcaff")],
}


## Chama viva em `pos` (a base dela), com `tall` de altura. Faz parte da roupa: cresce ao
## conjurar e deita com o vento.
static func flame(m: MageModel, parent: Node3D, element: StringName, pos: Vector3, wide: float, tall: float, bias := 0.12) -> MeshInstance3D:
	var mi := fire_quad(element, wide, tall, bias, m.flames.size() * 1.37 + 0.4)
	mi.position = pos
	parent.add_child(mi)
	m.flames.append(mi.material_override as ShaderMaterial)
	return mi


## A chama solta, sem dono (as pegadas usam esta).
static func fire_quad(element: StringName, wide: float, tall: float, bias := 0.0, salt := randf() * 40.0) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = FLAME
	var tones: Array = FLAMES[element]
	for i in 5:
		mat.set_shader_parameter(["rim", "edge", "body", "hot", "core"][i], tones[i])
	mat.set_shader_parameter("seed", salt)
	mat.set_shader_parameter("bias", bias)
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.material_override = mat
	mi.scale = Vector3(wide, tall, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = tall
	mi.set_meta(&"no_ghost", true)
	return mi


## Cristal de gelo que nasce em `pos` e aponta para `dir`: azul embaixo, branco na ponta.
static func ice(m: MageModel, parent: Node3D, pos: Vector3, dir: Vector3, length: float, radius: float, glow := 0.0,
		low := ICE_LOW, high := Color.WHITE, sides := 5) -> MeshInstance3D:
	var mi := m.part(parent, Shapes.crystal(length, radius, low, high, sides, 0.28, 0.55, Vector3.ZERO, ICE_MID if low == ICE_LOW else Color("a4d8fa")), Color.WHITE, pos, Vector3.ZERO, glow)
	aim(mi, dir)
	return mi


## Vira uma peça que nasceu apontada para cima.
static func aim(node: Node3D, dir: Vector3) -> void:
	var d := dir.normalized()
	if d.y < -0.999:
		node.quaternion = Quaternion(Vector3.RIGHT, PI)
	elif d.y < 0.999:
		node.quaternion = Quaternion(Vector3.UP, d)


## Ponta (cabelo, chifre) que nasce em `pos` e aponta para `dir`.
static func spike(m: MageModel, parent: Node3D, pos: Vector3, dir: Vector3, length: float, radius: float, col: Color,
		glow := 0.0, sides := 6) -> MeshInstance3D:
	var mi := m.part(parent, MageModel.cyl(0.0, radius, length, sides), col, pos + dir.normalized() * length * 0.5, Vector3.ZERO, glow)
	aim(mi, dir)
	return mi


static func boots(m: MageModel, col: Color, leg := 0.0, leg_color := LEATHER, size := 1.0, buckle := Color(0, 0, 0, 0)) -> void:
	for id: String in ["boot_l", "boot_r"]:
		var boot: Node3D = m.joints[id]
		m.part(boot, MageModel.box(0.115 * size, 0.06 * size, 0.2 * size), col.darkened(0.3), Vector3(0, 0.03 * size, 0.01))
		var foot := m.part(boot, MageModel.sph(0.07 * size, 10), col, Vector3(0, 0.06 * size, 0.045 * size))
		foot.scale = Vector3(0.85, 0.75, 1.15)
		m.part(boot, MageModel.cyl(0.06 * size, 0.055 * size, 0.12 * size, 9), col, Vector3(0, 0.11 * size, -0.03 * size))
		if buckle.a > 0.0:
			m.part(boot, MageModel.box(0.035 * size, 0.035 * size, 0.02), buckle, Vector3(0, 0.1 * size, 0.065 * size), Vector3.ZERO, 0.8)
		if leg > 0.0:
			m.part(boot, MageModel.cyl(0.055 * size, 0.045 * size, leg, 8), leg_color, Vector3(0, 0.1 * size + leg * 0.5, -0.03 * size))


static func torso(m: MageModel, col: Color, top: float, bottom: float, belt := LEATHER, buckle := Color(0, 0, 0, 0)) -> void:
	var spine: Node3D = m.joints.spine
	m.part(spine, MageModel.cyl(top, bottom, 0.25), col, Vector3(0, 0.115, 0))
	m.part(spine, MageModel.cyl(bottom + 0.012, bottom + 0.012, 0.055), belt, Vector3(0, 0.0, 0))
	m.part(spine, MageModel.cyl(top * 0.62, top * 0.95, 0.06), col.darkened(0.15), Vector3(0, 0.245, 0))
	if buckle.a > 0.0:
		m.part(spine, MageModel.box(0.075, 0.075, 0.03), buckle, Vector3(0, 0.0, bottom + 0.012), Vector3.ZERO, 0.5)


## Braço reto de 0,31 apontado para baixo; o modelo gira e estica até a mão. A manga
## abre em sino e termina num punho da cor `cuff`.
static func arms(m: MageModel, right: Color, left: Color, cuff: Color, glove: Color, size := 1.0, open := 0.1, band := 0.0) -> void:
	var spine: Node3D = m.joints.spine
	for s: int in [1, -1]:
		var col := left if s > 0 else right
		var arm := m.joint(spine, "arm_l" if s > 0 else "arm_r", Vector3(0.17 * lerpf(1.0, size, 0.5) * s, 0.2, 0))
		m.part(arm, MageModel.sph(0.078 * size, 10), col)
		m.part(arm, Shapes.lathe([[0.062 * size, 0.0], [0.068 * size, -0.12], [open * size, -0.255]], 10, 0, 360, 0, 1, 1, 0.55), col)
		m.part(arm, MageModel.torus(open * size - 0.018, open * size + 0.012), cuff, Vector3(0, -0.25, 0))
		if band > 0.0:
			m.part(arm, Shapes.lathe([[open * size * 0.86, -0.245 + band], [open * size + 0.006, -0.245]], 10, 0, 360, 0, 1, 1, 0.5), cuff)
		m.part(arm, MageModel.sph(0.055 * size, 8), glove, Vector3(0, -MageModel.ARM, 0))


## Rosto escondido na sombra, só os olhos acesos.
static func face(m: MageModel, eye_color: Color, y := 0.12, size := 1.0, glow := 3.0, middle := 0.15) -> void:
	var head: Node3D = m.joints.head
	m.part(head, MageModel.sph(0.19), VOID, Vector3(0, middle, 0))
	for s: int in [1, -1]:
		m.eyes.append(m.part(head, MageModel.box(0.065 * size, 0.075 * size, 0.03), eye_color, Vector3(0.072 * s, y, 0.183), Vector3.ZERO, glow))


## Partículas subindo sem parar de um ponto do corpo (chamas, faíscas).
static func particles(parent: Node3D, element: StringName, shape: int, amount: int, size: float, rise: float,
		pos: Vector3, spread := 0.07) -> CPUParticles3D:
	var p := ElementFx.particles([Elements.color(element, "core"), Elements.color(element),
			Color(Elements.color(element, "dark"), 0.0)], amount, 0.55, size, shape, 1.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = spread
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = rise * 0.4
	p.initial_velocity_max = rise
	ElementFx.shrink(p, 1.0, 0.1)
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	return p


# ---------------------------------------------------------------- cajados

## Um cajado, na mão `hand` (-1 direita, 1 esquerda), com a cabeça do elemento. A
## origem da junta é onde a mão segura.
static func staff(m: MageModel, hand: int, element: StringName) -> void:
	var joint := m.joint(m.joints.root, "staff" if hand < 0 else "staff_l")
	var body := Node3D.new()
	var pure := element != &"" and m.elements.size() == 1
	body.scale = Vector3.ONE * (1.14 if pure else 1.0)
	body.position.y = -MageModel.GRIP
	joint.add_child(body)
	var gem: Color = m.gem_color if element == &"" else Elements.color(element)
	if m.kind == MageModel.VAPOR:
		gem = Elements.color(Elements.VAPOR)
	var crystal: MeshInstance3D
	match element:
		Elements.FOGO: crystal = _staff_fire(m, body, Elements.VAPOR if m.kind == MageModel.VAPOR else Elements.FOGO)
		Elements.GELO: crystal = _staff_fire(m, body, Elements.VAPOR) if m.kind == MageModel.VAPOR else _staff_ice(m, body)
		Elements.RAIO: crystal = _staff_storm(m, body)
		_: crystal = _staff_old(m, body)
	var ice_gem := element == Elements.GELO and m.kind != MageModel.VAPOR
	var mat := m.glow_mat((Color("f2faff") if m.tall else Color("9ff0ff")) if ice_gem else gem, 0.5 if ice_gem else 2.4)
	crystal.material_override = mat
	var light: OmniLight3D = null
	if element != &"":
		light = OmniLight3D.new()
		light.light_color = gem
		light.light_energy = 0.45
		light.omni_range = 1.8
		light.position = Vector3(0, 1.4, 0.1)
		body.add_child(light)
	m.add_staff(hand, crystal, mat, light)


## Galho torto que se enrola em volta do cristal, com um laço vermelho.
static func _staff_old(m: MageModel, body: Node3D) -> MeshInstance3D:
	var wood := m.wood_color
	m.part(body, Shapes.tube([Vector3(0, 0, 0), Vector3(0.012, 0.35, 0), Vector3(-0.008, 0.75, 0), Vector3(0, 1.17, 0)],
			[0.022, 0.026, 0.024, 0.03], 7, 2), wood)
	var hook := []
	var thick := []
	for i in 10:
		var a := -PI * 0.5 + TAU * 1.1 * i / 9.0
		var r := lerpf(0.165, 0.105, i / 9.0)
		hook.append(Vector3(cos(a) * r, 1.345 + sin(a) * r, 0.012 * i))
		thick.append(lerpf(0.036, 0.018, i / 9.0))
	m.part(body, Shapes.tube(hook, thick, 7, 2), wood.lightened(0.06))
	m.part(body, MageModel.cyl(0.07, 0.05, 0.06, 9), GOLD, Vector3(0, 1.15, 0.01), Vector3.ZERO, 0.5)
	m.part(body, MageModel.torus(0.018, 0.05), Color("c0302a"), Vector3(0, 1.09, 0))
	m.part(body, MageModel.box(0.03, 0.1, 0.014), Color("c0302a"), Vector3(0.035, 1.03, 0.03), Vector3(12, 0, 14))
	var gem := m.part(body, Shapes.crystal(0.33, 0.07, Color.WHITE, Color.WHITE, 5, 0.45, 0.1), Color.WHITE, Vector3(0, 1.19, 0.03))
	return gem


## Forquilha roxa em meia-lua que segura um globo de raio.
static func _staff_storm(m: MageModel, body: Node3D) -> MeshInstance3D:
	var dark := Color("3a2560")
	var violet := Color("6550e8")
	m.part(body, MageModel.cyl(0.026, 0.022, 1.2, 8), dark, Vector3(0, 0.6, 0))
	m.part(body, MageModel.cyl(0.04, 0.04, 0.04, 8), GOLD, Vector3(0, 0.9, 0), Vector3.ZERO, 0.5)
	m.part(body, MageModel.cyl(0.055, 0.03, 0.06, 8), GOLD, Vector3(0, 1.2, 0), Vector3.ZERO, 0.5)
	var moon := []
	var thick := []
	for i in 9:
		var a := deg_to_rad(lerpf(-215.0, 35.0, i / 8.0))
		moon.append(Vector3(cos(a) * 0.17, 1.39 + sin(a) * 0.17, 0))
		thick.append(0.012 + 0.04 * sin(PI * i / 8.0))
	m.part(body, Shapes.tube(moon, thick, 6, 2), violet)
	var orb := m.part(body, MageModel.sph(0.08, 10), Color.WHITE, Vector3(0, 1.41, 0.0))
	particles(body, Elements.RAIO, ElementFx.Shape.DOT, 10, 0.055, 0.4, Vector3(0, 1.41, 0)).spread = 180.0
	return orb


## Garras de ferro em volta de uma chama grande.
static func _staff_fire(m: MageModel, body: Node3D, element: StringName) -> MeshInstance3D:
	var iron := Color("4a2a20") if element == Elements.FOGO else Color("2a1c56")
	var trim := Color("ff9a2a") if element == Elements.FOGO else Color("c98cff")
	m.part(body, MageModel.cyl(0.028, 0.024, 1.2, 8), iron, Vector3(0, 0.6, 0))
	m.part(body, MageModel.cyl(0.042, 0.042, 0.045, 8), trim, Vector3(0, 0.9, 0), Vector3.ZERO, 0.4)
	m.part(body, MageModel.cyl(0.075, 0.03, 0.08, 8), iron, Vector3(0, 1.21, 0))
	for k in 4:
		var a := TAU * k / 4.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		m.part(body, Shapes.tube([Vector3(0, 1.22, 0) + out * 0.06, Vector3(0, 1.3, 0) + out * 0.115, Vector3(0, 1.4, 0) + out * 0.09],
				[0.02, 0.02, 0.004], 5, 2), iron.lightened(0.12))
	var ember := m.part(body, MageModel.sph(0.055, 8), Color.WHITE, Vector3(0, 1.28, 0))
	flame(m, body, element, Vector3(0, 1.19, 0), 0.33, 0.52 if m.elements.size() == 1 else 0.58)
	particles(body, element, ElementFx.Shape.DOT, 5, 0.05, 1.1, Vector3(0, 1.45, 0))
	return ember


## Haste branca com um molho de cristais: um grande no meio e lascas em volta.
static func _staff_ice(m: MageModel, body: Node3D) -> MeshInstance3D:
	var shaft := Color("b9cdec")
	m.part(body, MageModel.cyl(0.024, 0.02, 1.2, 7), shaft, Vector3(0, 0.6, 0))
	for y: float in [0.86, 1.1]:
		m.part(body, MageModel.cyl(0.04, 0.034, 0.04, 6), Color("e8fbff"), Vector3(0, y, 0))
	m.part(body, MageModel.sph(0.06, 6), Color("8fb8f4"), Vector3(0, 1.2, 0))
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var up := 0.35 if k % 2 == 0 else -0.15
		if m.tall:  # de perto as lascas sobem em volta do cristal grande
			up += 0.55
		ice(m, body, Vector3(cos(a) * 0.03, 1.2, sin(a) * 0.03), Vector3(cos(a), up, sin(a)), 0.19 if k % 2 == 0 else 0.15, 0.05 if m.tall else 0.036)
	if m.tall:
		m.part(body, MageModel.cyl(0.1, 0.035, 0.1, 7), Color("8798c8"), Vector3(0, 1.15, 0))
	var gem := m.part(body, Shapes.crystal(0.36 if m.tall else 0.3, 0.075, Color("5aa8e4"), Color.WHITE, 5, 0.35, 0.5, Vector3.ZERO, Color("a4ecfc")), Color.WHITE, Vector3(0, 1.2, 0))
	particles(body, Elements.GELO, ElementFx.Shape.DIAMOND, 6, 0.07, 0.35, Vector3(0, 1.4, 0)).direction = Vector3.DOWN
	return gem


# ---------------------------------------------------------------- aura

## Partículas em volta do corpo e as runas no chão (metade de cada cor na fusão).
static func aura(m: MageModel) -> void:
	var root: Node3D = m.joints.root
	var pure := m.elements.size() == 1
	var colors: Array = m.elements if m.kind != MageModel.VAPOR else [Elements.VAPOR]
	for element: StringName in colors:
		var p: CPUParticles3D
		match element:
			Elements.FOGO, Elements.VAPOR:
				p = ElementFx.particles([Elements.color(element, "core"), Elements.color(element),
						Color(Elements.color(element, "dark"), 0.0)], 14, 1.1, 0.06, ElementFx.Shape.DOT, 1.8)
				p.direction = Vector3.UP
				p.initial_velocity_min = 0.4
				p.initial_velocity_max = 0.9
				p.position.y = 0.25
			Elements.GELO:
				p = ElementFx.particles([Color(1, 1, 1, 0.0), Color(0.92, 0.98, 1.0),
						Color(Elements.color(element), 0.0)], 14, 1.6, 0.08, ElementFx.Shape.DIAMOND, 1.3)
				p.direction = Vector3.DOWN
				p.initial_velocity_min = 0.2
				p.initial_velocity_max = 0.5
				p.position.y = 1.5
			_:
				p = ElementFx.particles([Elements.color(element, "core"), Elements.color(element),
						Color(Elements.color(element, "dark"), 0.0)], 10, 0.5, 0.065, ElementFx.Shape.DOT, 1.9)
				p.direction = Vector3.UP
				p.initial_velocity_min = 0.3
				p.initial_velocity_max = 1.0
				p.position.y = 0.7
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.42
		p.spread = 180.0 if element == Elements.RAIO else 15.0
		ElementFx.shrink(p, 1.0, 0.3)
		root.add_child(p)
		p.emitting = true

	var rune := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (1.7 if pure else 1.4)
	var mat := ShaderMaterial.new()
	mat.shader = ElementFx.GROUND
	mat.set_shader_parameter("mode", ElementFx.Ground.RUNE)
	mat.set_shader_parameter("color", Elements.color(m.elements[0]) if m.kind != MageModel.VAPOR else Elements.color(Elements.VAPOR))
	mat.set_shader_parameter("color2", Elements.color(m.elements[-1]) if m.kind != MageModel.VAPOR else Color("4a5ae0"))
	mat.set_shader_parameter("progress", 0.6)
	rune.mesh = plane
	rune.material_override = mat
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rune.position.y = 0.025
	rune.set_meta(&"no_ghost", true)
	m.add_child(rune)
	m.rune = rune

	# no elemento puro, três cristais giram sobre a cabeça
	if pure:
		m.halo = Node3D.new()
		m.add_child(m.halo)
		for k in 3:
			var a := TAU * k / 3.0
			var gem := m.part(m.halo, MageModel.sph(0.045, 4), Elements.color(m.kind), Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), Vector3.ZERO, 2.4)
			gem.scale = Vector3(0.9, 1.7, 0.9)
