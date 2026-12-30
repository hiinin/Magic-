class_name LightningArc
extends MeshInstance3D
## Raio em zigue-zague entre dois pontos: miolo branco, cor do elemento, borda
## escura, brilho em volta e galhos. É redesenhado várias vezes por segundo
## para tremer. Some depois de `life`.

const GLOW := preload("res://shaders/fx_glow.gdshader")

var from := Vector3.ZERO
var to := Vector3.ZERO
var width := 0.07
var life := 0.2       # <= 0: fica até ser apagado
var jitter := 0.28    # quanto o zigue-zague se afasta da linha
var branches := true
## Força do clarão em volta: 1 = golpe; menos = fio fraco, só um rastro.
var glow := 1.0:
	set(value):
		glow = value
		_halo.set_shader_parameter("fade", value)

var _t := 0.0
var _redraw := 0.0
var _mesh := ImmediateMesh.new()
var _color := Color.WHITE
var _halo: ShaderMaterial
var _layers: Array[ShaderMaterial] = []   # borda, cor, miolo


static func spawn(parent: Node, a: Vector3, b: Vector3, element: StringName,
		w := 0.07, time := 0.2) -> LightningArc:
	var arc := LightningArc.new()
	arc.from = a
	arc.to = b
	arc.width = w
	arc.life = time
	arc._color = Elements.color(element).srgb_to_linear()
	arc._halo = ShaderMaterial.new()
	arc._halo.shader = GLOW
	arc._halo.render_priority = 2
	for i in 3:
		var kind: String = ["dark", "main", "core"][i]
		var mat := ElementFx.flat_material(Elements.color(element, kind), [1.0, 1.4, 1.9][i])
		mat.render_priority = 3 + i
		arc._layers.append(mat)
	parent.add_child(arc)
	arc._draw_arc()
	return arc


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 20.0
	set_meta(&"no_ghost", true)


func _process(delta: float) -> void:
	_t += delta
	if life > 0.0:
		if _t >= life:
			queue_free()
			return
		var fade := 1.0 - smoothstep(0.5, 1.0, _t / life)
		_halo.set_shader_parameter("fade", fade * glow)
		for mat in _layers:
			mat.set_shader_parameter("fade", fade)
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
	_mesh.clear_surfaces()
	if span.length() < 0.02:
		return
	# os desvios ficam no plano da tela: em profundidade ninguém veria
	var side := span.cross(forward).normalized()
	var main := _zigzag(from, to, side, jitter, clampi(int(span.length() / 0.3), 3, 26))
	var paths: Array[PackedVector3Array] = [main]
	var widths: Array[float] = [width]
	if branches and span.length() > 1.0:
		for i in randi_range(1, 2 + int(span.length() / 4.0)):
			var start := main[randi_range(1, main.size() - 2)]
			var turn := span.normalized().rotated(forward, randf_range(0.5, 1.1) * (1.0 if randf() < 0.5 else -1.0))
			var tip := start + turn * minf(span.length() * randf_range(0.12, 0.26), 1.1)
			paths.append(_zigzag(start, tip, turn.cross(forward).normalized(), jitter * 0.4, 4))
			widths.append(width * 0.5)

	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _halo)
	for i in paths.size():
		_ribbon(paths[i], forward, widths[i] * 2.6 + 0.16, true)
	_mesh.surface_end()
	for layer in 3:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _layers[layer])
		for i in paths.size():
			# nunca mais fino que 1 pixel do jogo, senão a linha pisca
			_ribbon(paths[i], forward, maxf(widths[i] * [1.0, 0.7, 0.36][layer], 0.022), false)
		_mesh.surface_end()


func _zigzag(a: Vector3, b: Vector3, side: Vector3, amount: float, steps: int) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	for i in range(1, steps):
		var k := (i + randf_range(-0.3, 0.3)) / steps
		points.append(a.lerp(b, k) + side * randf_range(-1.0, 1.0) * amount * sqrt(sin(k * PI)))
	points.append(b)
	return points


## Fita virada para a câmera. `soft`: brilho que some para os lados.
func _ribbon(points: PackedVector3Array, forward: Vector3, half: float, soft: bool) -> void:
	var center := Color(_color, 0.42)
	var border := Color(_color, 0.0)
	var last := points.size() - 1
	var sides := PackedVector3Array()
	for i in points.size():
		var dir := points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		sides.append(dir.cross(forward).normalized() * half)
	for i in last:
		var a := points[i]
		var b := points[i + 1]
		if soft:
			for s: float in [-1.0, 1.0]:
				for v: Array in [[a, center], [a + sides[i] * s, border], [b + sides[i + 1] * s, border],
						[a, center], [b + sides[i + 1] * s, border], [b, center]]:
					_mesh.surface_set_color(v[1])
					_mesh.surface_add_vertex(v[0])
		else:
			for v: Vector3 in [a - sides[i], a + sides[i], b + sides[i + 1],
					a - sides[i], b + sides[i + 1], b - sides[i + 1]]:
				_mesh.surface_add_vertex(v)
