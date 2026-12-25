class_name ElementBolt
extends ManaBolt
## Projétil de elemento: a bola de fogo (explode em área) e a lança de gelo
## (atravessa alvos). O raio não tem projétil: ver StormSpells.attack.

var element := Elements.FOGO
## Raio da explosão da bola de fogo.
var blast := 1.1
## Fogo melhorado: o chão continua queimando.
var burning_ground := false
## Quantos alvos a lança ainda atravessa.
var pierce := 2


func _build_visual() -> void:
	_orb = MeshInstance3D.new()
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orb)
	var core := Elements.color(element, "core")
	var main := Elements.color(element)
	var dark := Elements.color(element, "dark")

	if element == Elements.FOGO:
		var big := 1.35 if burning_ground else 1.0
		var mat := MagicFx.material()
		mat.set_shader_parameter("color", Color(1.0, 0.82, 0.35))
		mat.set_shader_parameter("edge_color", main)
		mat.set_shader_parameter("energy", 1.8)
		mat.set_shader_parameter("rim", 0.62)
		var sphere := SphereMesh.new()
		sphere.radius = 0.19 * big
		sphere.height = 0.38 * big
		sphere.radial_segments = 10
		sphere.rings = 6
		_orb.mesh = sphere
		_orb.material_override = mat
		_trail = ElementFx.particles([core, main, dark, Color(dark.darkened(0.7), 0.0)],
				34, 0.36, 0.3 * big, ElementFx.Shape.FLAME, 1.6)
		_trail.emission_sphere_radius = 0.09
		_trail.initial_velocity_max = 0.6
		_trail.gravity = Vector3(0, 1.6, 0)
		ElementFx.shrink(_trail, 1.0, 0.1)
	else:
		# lança: dois cones de gelo, ponta comprida para a frente
		var holder := Node3D.new()
		_orb.add_child(holder)
		holder.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
		for s: Array in [[0.56, 0.26, 1.0], [0.24, -0.14, -1.0]]:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.11
			cone.height = s[0]
			cone.radial_segments = 4
			cone.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = cone
			mi.material_override = ElementFx.flat_material(core if s[2] > 0.0 else main, 1.5)
			mi.position.y = s[1]
			mi.scale.y = s[2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)
		_trail = ElementFx.particles([core, main, Color(dark, 0.0)], 26, 0.34, 0.14,
				ElementFx.Shape.DIAMOND, 1.5)
		_trail.emission_sphere_radius = 0.1
		_trail.initial_velocity_max = 0.5
		_trail.gravity = Vector3(0, -1.0, 0)
		ElementFx.shrink(_trail, 1.0, 0.2)

	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.direction = -direction
	_trail.spread = 35.0
	add_child(_trail)
	_trail.emitting = true
	var glow := OmniLight3D.new()
	glow.light_color = main
	glow.light_energy = 1.8
	glow.omni_range = 3.0
	_orb.add_child(glow)


func _pulse() -> void:
	if element == Elements.FOGO:
		super()


func _on_hit(body: Object, point: Vector3, rid: RID) -> bool:
	var target := body as Node3D
	var is_target := target != null and target.is_in_group(Combat.GROUP)
	if element == Elements.FOGO:
		_explode(point)
		return true
	if is_target:
		Combat.hit(target, damage, element, direction)
		ElementFx.shards(get_parent(), point, Elements.color(element), 6, 2.5)
		ElementFx.light(get_parent(), point, Elements.color(element), 2.5, 3.0, 0.15)
		if pierce > 0:
			pierce -= 1
			exclude.append(rid)
			global_position = point
			return false
	else:
		ElementFx.explosion(get_parent(), point, 0.6, element, false)
	return true


func _on_expire() -> void:
	if element == Elements.FOGO:
		_explode(global_position)
	else:
		ElementFx.shards(get_parent(), global_position, Elements.color(element), 5, 2.0)


func _explode(point: Vector3) -> void:
	var floor_point := Vector3(point.x, 0.0, point.z)
	ElementFx.explosion(get_parent(), floor_point, blast, element)
	Combat.area(self, floor_point, blast, damage, element)
	if burning_ground:
		PixelCamera.shake(1.0, 0.1)
		SpellZone.spawn(get_parent(), floor_point, blast * 0.75, 2.0, 0.5, 3.0, element, ElementFx.Ground.FIRE)
