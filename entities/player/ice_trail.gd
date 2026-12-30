@tool
extends MeshInstance3D
## A fita de gelo por onde o criomante esquia: nasce embaixo dos pés dele, costura junto e
## derrete atrás. Fica solta no mundo; quando ele troca de elemento, termina de derreter
## e se apaga. Debaixo dele, parado, o gelo não derrete.

const SHADER := preload("res://shaders/fx_ice_trail.gdshader")
const HALF := 0.36       # meia largura
const LIFE := 2.4        # quanto o gelo dura atrás dele
const STEP := 0.09       # distância entre um ponto e outro
const HEAD := 0.3        # quanto ele se adianta aos pés

var who: Node3D
var _points := PackedVector3Array()
var _ages := PackedFloat32Array()
var _way := Vector3.BACK
var _ended := false
var _mesh := ImmediateMesh.new()
var _walked := 0.0       # distância até o primeiro ponto da fita


static func material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = -20  # por baixo do que está em pé
	mat.set_shader_parameter("half_width", HALF)
	return mat


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	material_override = material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 10.0
	set_meta(&"no_ghost", true)


## Ele foi embora: o que sobrou derrete.
func finish() -> void:
	_ended = true


func _process(delta: float) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree():
		_ended = true
	if not _ended:
		_grow(_feet())
	var feet := _feet() if not _ended else Vector3.INF
	for i in _ages.size():
		if _points[i].distance_squared_to(feet) > 0.2:
			_ages[i] += delta / LIFE
	while not _ages.is_empty() and _ages[0] >= 1.0:
		if _ages.size() > 1:
			_walked += _points[0].distance_to(_points[1])
		_points.remove_at(0)
		_ages.remove_at(0)
	if _ended and _points.size() < 2:
		queue_free()
		return
	_draw_ribbon()


## Os pés dele: na curva, ficam um pouco para o lado.
func _feet() -> Vector3:
	return who.to_global(Vector3(who.get("sway"), 0, 0)) * Vector3(1, 0, 1)


func _grow(feet: Vector3) -> void:
	if _points.is_empty():
		_way = who.global_basis.z.normalized()
		# nasce como uma placa redonda embaixo dos pés
		for k in 4:
			_points.append(feet + _way * lerpf(-HEAD, 0.0, k / 3.0))
			_ages.append(0.0)
		return
	var gone := feet - _points[-1]
	if gone.length() < STEP:
		return
	_way = gone.normalized()
	# no dash o passo de um quadro é grande: completa o meio
	var pieces := clampi(int(gone.length() / 0.3), 1, 12)
	var from := _points[-1]
	for k in pieces:
		_points.append(from.lerp(feet, float(k + 1) / pieces))
		_ages.append(0.0)


func _draw_ribbon() -> void:
	_mesh.clear_surfaces()
	var n := _points.size()
	if n < 2:
		return
	var path := _points.duplicate()
	var ages := _ages.duplicate()
	if not _ended:  # o gelo corre um pouco na frente dele
		for k in 3:
			path.append(_points[-1] + _way * HEAD * (k + 1) / 3.0)
			ages.append(0.0)
	var last := path.size() - 1
	var run := PackedFloat32Array([_walked])
	for i in last:
		run.append(run[i] + path[i].distance_to(path[i + 1]))
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in last + 1:
		var way := path[mini(i + 1, last)] - path[maxi(i - 1, 0)]
		if way.length_squared() < 0.000001:
			way = _way
		# pontas redondas
		var tip := clampf(minf(run[i] - run[0], run[last] - run[i]) / HALF, 0.0, 1.0)
		var wide := way.cross(Vector3.UP).normalized() * HALF * sqrt(1.0 - (1.0 - tip) * (1.0 - tip))
		for s: float in [-1.0, 1.0]:
			_mesh.surface_set_uv(Vector2(s, run[i]))
			_mesh.surface_set_uv2(Vector2(ages[i], 0.0))
			_mesh.surface_add_vertex(path[i] + wide * s + Vector3.UP * 0.034)
	_mesh.surface_end()
