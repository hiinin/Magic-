extends GPUParticles3D
## Poeirinha de caverna flutuando em volta do jogador (1 pixel cada, bem
## fraquinha). As partículas ficam no mundo; só o emissor acompanha o jogador.


func _ready() -> void:
	amount = 45
	lifetime = 7.0
	preprocess = 7.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 10, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 1.2, 11.0)
	pm.direction = Vector3(0.3, 1.0, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.16
	pm.gravity = Vector3(0.0, 0.015, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.add_point(0.3, Color(1, 1, 1, 1))
	grad.add_point(0.7, Color(1, 1, 1, 1))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.045
	var mat := StandardMaterial3D.new()
	# com luz: a poeira só aparece perto das tochas e do jogador
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.95, 0.85, 0.7)
	quad.material = mat
	draw_pass_1 = quad
