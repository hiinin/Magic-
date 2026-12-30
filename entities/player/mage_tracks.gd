@tool
extends RefCounted
## O que cada mago deixa no chão por onde passa, e o som de cada passo. É só enfeite: não
## fere ninguém.
##
##  - Velho Errante: marcas de bota na poeira (a do pé ruim, torta e arrastada) e o furo
##    da bengala.
##  - Tempestuoso: raiozinhos soltos no ar e um fio elétrico de uma pisada à outra.
##  - Piromante: pegadas em chamas, que esfriam até virar queimado.
##  - Criomante: não pisa. Desliza numa fita de gelo que derrete atrás dele.
##  - Plasma: um pé queima, o outro solta raios.
##  - Fogo Verdadeiro: pegadas de fogo roxo.
##  - Tormenta: voa. Fica só a lufada, com neve e faíscas.
##
## step() roda a cada passo e follow() a cada quadro, os dois chamados pelo MageModel.

const Sfx := preload("res://systems/audio/sfx.gd")
const Bank := preload("res://systems/audio/sound_bank.gd")
const Parts := preload("res://entities/player/mage_parts.gd")
const IceTrail := preload("res://entities/player/ice_trail.gd")
const PRINT := preload("res://shaders/fx_footprint.gdshader")

const DUST := [Color("a07a5a"), Color("7a5a44"), Color("5a4234", 0.0)]
const MUD := [Color("8a6440"), Color("0c0705"), Color.WHITE]
## Cores da pegada em brasa: fundo queimado, beirada e brasa nova.
const EMBERS := {
	Elements.FOGO: [Color("120604"), Color("f0521a"), Color("ffd866")],
	Elements.VAPOR: [Color("0c0620"), Color("7a3cf4"), Color("f2c4ff")],
}
const DUST_TIME := 5.0
const BURN_TIME := 4.0


# ---------------------------------------------------------------- a cada passo

## O que um passo levanta e marca. `side`: 1 = esquerdo, -1 = direito.
static func step(m: MageModel, side: int) -> void:
	if m.kind == MageModel.GELO:
		return
	var world := m.get_parent().get_parent()
	if m.kind == MageModel.VELHO:  # a bengala de um lado, o pé arrastado do outro
		Sfx.play(&"passos/velho_arrasto" if side > 0 else &"passos/velho_bengala")
	else:
		Sfx.play(StringName("passos/" + m.kind))
	# nestes dois o passo é contado com o pé debaixo do corpo: quem pisa é o outro
	var foot := -side if m.kind == MageModel.RAIO or m.kind == MageModel.PLASMA else side
	var boot: Node3D = m.joints["boot_l" if foot > 0 else "boot_r"]
	var place := Transform3D(boot.global_basis.orthonormalized(), ElementFx.on_floor(boot.global_position))
	var pos := place.origin + Vector3.UP * 0.05
	match m.kind:
		MageModel.FOGO:
			_burn(world, place, Elements.FOGO)
			_kick_up(world, pos, DUST, 7, 0.13, 1.7, ElementFx.Shape.DOT, 0.7)
			_kick_up(world, pos, [Color("ffe9a0"), Color("ff6a22"), Color("a5140c", 0.0)], 7, 0.08, 2.4, ElementFx.Shape.DOT, 1.8)
		MageModel.RAIO:
			_zap(m, world, pos)
			_kick_up(world, pos, [Color("fffbd0"), Color("ffd83a"), Color("8a5cf0", 0.0)], 6, 0.06, 2.2, ElementFx.Shape.DOT, 1.8)
		MageModel.PLASMA:
			if foot > 0:
				_burn(world, place, Elements.FOGO, 0.8)
			else:
				_zap(m, world, pos)
			# os cristais raspam no chão
			_kick_up(world, ElementFx.on_floor(m.staff_tip(side)) + Vector3.UP * 0.05,
					[Color("fff0e0"), Color("ff7a3c"), Color("a81e8c", 0.0)], 6, 0.07, 1.8, ElementFx.Shape.DOT, 1.8)
		MageModel.VAPOR:
			_burn(world, place, Elements.VAPOR)
			_kick_up(world, pos, [Color("fbe0ff"), Color("a85aff"), Color("3a2ad8", 0.0)], 7, 0.08, 1.9, ElementFx.Shape.DOT, 1.7)
		MageModel.TORMENTA:
			_kick_up(world, pos, [Color("eafffb"), Color("6fd6ff"), Color("3a4ae0", 0.0)], 8, 0.08, 1.6, ElementFx.Shape.DIAMOND, 1.2)
			_kick_up(world, pos, [Color("fffbd0"), Color("ffd83a"), Color("8a5cf0", 0.0)], 4, 0.06, 1.8, ElementFx.Shape.DOT, 1.7)
		_:
			var dusty := _mark(world, place, MUD, DUST_TIME)
			dusty.set_shader_parameter("strength", 0.85)
			if foot > 0:  # o pé ruim vem se arrastando
				dusty.set_shader_parameter("drag", 0.2)
			else:
				var cane := ElementFx.on_floor(m.global_position + m.global_basis * Vector3(-0.26, 0, 0.42))
				_mark(world, Transform3D(Basis.IDENTITY, cane), MUD, DUST_TIME).set_shader_parameter("dot_only", 1.0)
				pos = cane + Vector3.UP * 0.05
			_kick_up(world, pos, DUST, 5, 0.1, 0.9, ElementFx.Shape.DOT, 0.7)


# ---------------------------------------------------------------- a cada quadro

## Rastros que não são de passo: a fita de gelo e os raiozinhos no ar.
static func follow(m: MageModel) -> void:
	if m.trail.get("kind") != m.kind:
		leave(m)
		m.trail = {kind = m.kind}
		match m.kind:
			MageModel.GELO: _start_ice(m)
			MageModel.RAIO: _start_bolts(m, 17)
			MageModel.PLASMA, MageModel.TORMENTA: _start_bolts(m, 8)
	var moving := m.walk > 0.25 or m.dash > 0.0
	for p: CPUParticles3D in m.trail.get("air", []):
		p.emitting = moving
	if m.kind == MageModel.GELO:
		_slide_sound(m)


## Troca de personagem: o que ficou no chão termina de sumir sozinho.
static func leave(m: MageModel) -> void:
	var ribbon: Node = m.trail.get("ice")
	if is_instance_valid(ribbon):
		ribbon.finish()
	for p: Variant in m.trail.get("air", []):
		if is_instance_valid(p):
			p.queue_free()
	if is_instance_valid(m.trail.get("sound")):
		m.trail.sound.finish()
	m.trail = {}


static func _start_ice(m: MageModel) -> void:
	var ribbon := IceTrail.new()
	ribbon.who = m
	m.get_parent().get_parent().add_child(ribbon)
	# neve que a lâmina levanta
	var snow := ElementFx.particles([Color.WHITE, Color("bfeaff"), Color("6fd0ff", 0.0)], 22, 0.5, 0.08, ElementFx.Shape.DIAMOND, 1.2)
	snow.position = Vector3(0, 0.06, -0.12)
	snow.direction = Vector3(0, 0.7, -1)
	snow.spread = 42.0
	snow.initial_velocity_min = 0.6
	snow.initial_velocity_max = 1.7
	snow.gravity = Vector3(0, -4.5, 0)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(0.24, 0.01, 0.05)
	ElementFx.shrink(snow, 1.0, 0.3)
	m.add_child(snow)
	m.trail.ice = ribbon
	m.trail.air = [snow]


## Raiozinhos que ficam no ar por onde ele correu.
static func _start_bolts(m: MageModel, amount: int) -> void:
	var p := ElementFx.particles([Color.WHITE, Color("ffe85a"), Color("ffd22e"), Color("9a5cff", 0.0)], amount, 1.05, 0.2, ElementFx.Shape.BOLT, 1.5)
	(p.mesh as QuadMesh).size = Vector2(5, 7) / 24.0
	p.position = Vector3(0, 0.5, -0.1)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.34, 0.44, 0.3)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45
	m.add_child(p)
	m.trail.air = [p]


## A lâmina no gelo canta enquanto ele desliza, mais alto quanto mais rápido.
static func _slide_sound(m: MageModel) -> void:
	var sound: Variant = m.trail.get("sound")
	if m.walk > 0.12:
		if not is_instance_valid(sound) or sound.is_ending():
			sound = Sfx.loop(&"passos/gelo", m)
			m.trail.sound = sound
		if sound:
			sound.level = float(Bank.of(&"passos/gelo").db) + linear_to_db(clampf(m.walk, 0.15, 1.0))
	elif is_instance_valid(sound):
		sound.finish()


# ---------------------------------------------------------------- marcas

## Uma pegada em `place` (frente do pé = +Z). Devolve o material.
static func _mark(world: Node, place: Transform3D, tones: Array, time: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PRINT
	mat.render_priority = -20  # por baixo do que está em pé
	for i in 3:
		mat.set_shader_parameter(["inside", "rim", "hot"][i], tones[i])
	mat.set_shader_parameter("seed", randf() * 40.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.32, 0.72)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_transform = place.translated(Vector3.UP * (0.026 + randf() * 0.006))
	var tw := mi.create_tween()
	tw.tween_interval(time * 0.6)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, time * 0.4)
	tw.tween_callback(mi.queue_free)
	return mat


## Pegada em chamas: a labareda sobe, encolhe e o que resta é o queimado com brasas.
static func _burn(world: Node, place: Transform3D, element: StringName, size := 1.0) -> void:
	var mat := _mark(world, place, EMBERS[element], BURN_TIME)
	mat.set_shader_parameter("strength", 0.72)
	mat.set_shader_parameter("heat", 1.0)
	var fire := Parts.fire_quad(element, 0.34 * size, 0.5 * size, 0.02)
	var blaze := fire.material_override as ShaderMaterial
	blaze.set_shader_parameter("power", 0.3)
	world.add_child(fire)
	fire.global_position = place.origin + place.basis.z * 0.03 + Vector3.UP * 0.02
	var tw := fire.create_tween()
	tw.tween_method(func(v: float) -> void: blaze.set_shader_parameter("power", v), 0.3, 1.0, 0.12)
	tw.tween_method(func(v: float) -> void: blaze.set_shader_parameter("power", v), 1.0, 0.25, 1.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(fire.queue_free)
	fire.create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("heat", v), 1.0, 0.45, 1.7)
	# a brasa continua depois da chama
	var ember := world.create_tween()
	ember.tween_interval(1.7)
	ember.tween_method(func(v: float) -> void: mat.set_shader_parameter("heat", v), 0.45, 0.0, 1.4)


## Um fio de raio corre pelo chão entre a pisada de agora e a anterior.
static func _zap(m: MageModel, world: Node, pos: Vector3) -> void:
	var last: Vector3 = m.trail.get("last", pos)
	m.trail.last = pos
	if last.distance_to(pos) > 0.2 and last.distance_to(pos) < 3.0:
		var arc := LightningArc.spawn(world, last, pos, Elements.RAIO, 0.026, 0.32)
		arc.jitter = 0.16
	var a := randf() * TAU
	LightningArc.spawn(world, pos, pos + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.3, 0.5), Elements.RAIO, 0.022, 0.24).jitter = 0.12


static func _kick_up(world: Node, pos: Vector3, colors: Array, amount: int, size: float, speed: float, shape: int, energy: float) -> void:
	var p := ElementFx.particles(colors, amount, 0.35, size, shape, energy)
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -5.0, 0)
	ElementFx.shrink(p, 1.0, 0.2)
	ElementFx.puff(world, pos, p)
