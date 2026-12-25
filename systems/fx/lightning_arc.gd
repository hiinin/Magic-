class_name LightningArc
extends MeshInstance3D
## Raio em zigue-zague entre dois pontos: miolo claro e borda colorida,
## redesenhado várias vezes por segundo para tremer. Some depois de `life`.

var from := Vector3.ZERO
var to := Vector3.ZERO
var width := 0.07
var life := 0.2       # <= 0: fica até ser apagado
var jitter := 0.28    # quanto o zigue-zague se afasta da linha

var _t := 0.0
var _redraw := 0.0
var _mesh := ImmediateMesh.new()
var _outer: ShaderMaterial
var _inner: ShaderMaterial


static func spawn(parent: Node, a: Vector3, b: Vector3, element: StringName,
		w := 0.07, time := 0.2) -> LightningArc:
	var arc := LightningArc.new()
	arc.from = a
	arc.to = b
	arc.width = w
	arc.life = time
	arc._outer = ElementFx.flat_material(Elements.color(element, "dark"), 1.4)
	arc._inner = ElementFx.flat_material(Elements.color(element, "core"), 1.9)
	arc._inner.render_priority = 4
	parent.add_child(arc)
	arc._draw_arc()
	return arc


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 20.0


func _process(delta: float) -> void:
	_t += delta
	if life > 0.0:
		if _t >= life:
			queue_free()
			return
		var fade := 1.0 - smoothstep(0.5, 1.0, _t / life)
		_outer.set_shader_parameter("fade", fade)
		_inner.set_shader_parameter("fade", fade)
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = 0.045
		_draw_arc()


func _draw_arc() -> void:
	if not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var forward := -cam.global_basis.z if cam else Vector3(0, -0.77, -0.64)
	var span := to - from
	var steps := clampi(int(span.length() / 0.32), 3, 24)
	var points: Array[Vector3] = [from]
	for i in range(1, steps):
		var k := float(i) / steps
		var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		points.append(from + span * k + off * jitter * sin(k * PI))
	points.append(to)
	_mesh.clear_surfaces()
	for layer in 2:
		var half := width if layer == 0 else width * 0.42
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _outer if layer == 0 else _inner)
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var side := (b - a).cross(forward).normalized() * half
			# a camada de dentro fica um tiquinho na frente
			var lift := -forward * 0.01 * layer
			for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
				_mesh.surface_add_vertex(v + lift)
		_mesh.surface_end()
