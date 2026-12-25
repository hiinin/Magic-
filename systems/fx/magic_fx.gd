class_name MagicFx
extends RefCounted
## Efeitos do ataque básico do mago (magia pura, sem elemento): azul-claro
## com azul-escuro, no estilo pixel do jogo. Cada efeito se apaga sozinho.

const SHADER := preload("res://shaders/magic_fx.gdshader")
const LIGHT := Color(0.62, 0.9, 1.0)
const DARK := Color(0.13, 0.22, 0.66)


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", LIGHT)
	m.set_shader_parameter("edge_color", DARK)
	return m


## Clarão no cristal do cajado ao disparar.
static func muzzle(parent: Node, pos: Vector3) -> void:
	burst(parent, pos, 0.55, 0.14, 4)


## Projétil acertou algo.
static func impact(parent: Node, pos: Vector3) -> void:
	burst(parent, pos, 1.15, 0.26, 9)


## Projétil chegou no fim do alcance sem acertar nada.
static func fizzle(parent: Node, pos: Vector3) -> void:
	burst(parent, pos, 0.45, 0.16, 3)


## Anel que abre virado para a câmera + faíscas que se espalham.
static func burst(parent: Node, pos: Vector3, size: float, time: float, sparks: int,
		color := LIGHT, edge := DARK) -> void:
	var root := Node3D.new()
	root.name = "MagicBurst"
	parent.add_child(root)
	root.global_position = pos

	var mat := material()
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("edge_color", edge)
	mat.set_shader_parameter("billboard", true)
	mat.set_shader_parameter("energy", 1.6)
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var ring := MeshInstance3D.new()
	ring.mesh = quad
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var animate := func(t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 3.0)  # abre rápido e desacelera
		mat.set_shader_parameter("ring_outer", lerpf(0.25, 1.0, e))
		mat.set_shader_parameter("ring_width", lerpf(0.25, 0.1, e))
		mat.set_shader_parameter("fade", 1.0 - t * t)
	animate.call(0.0)
	var tw := root.create_tween()
	tw.tween_method(animate, 0.0, 1.0, time)

	if sparks > 0:
		var p := spark_particles(sparks, 0.32)
		root.add_child(p)
		p.restart()
		tw.parallel().tween_interval(p.lifetime)
	tw.tween_callback(root.queue_free)


## Faíscas quadradinhas, do azul-claro ao escuro, que somem encolhendo.
static func spark_particles(amount: int, lifetime: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.local_coords = false
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.8
	p.damping_min = 4.0
	p.damping_max = 6.0
	p.gravity = Vector3(0.0, -1.5, 0.0)
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, LIGHT)
	grad.set_color(1, DARK)
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.mesh = _square(0.09)
	return p


static func _square(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	return quad
