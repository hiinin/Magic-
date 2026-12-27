extends SubViewport
## O mago numa cena própria, desenhado pequeno para ser ampliado com o mesmo pixel do jogo.
## Usado no painel das árvores e no retrato da barra. Quem usa anima o `mage`.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

var mage := MageModel.new()


## `pixels` = tamanho da imagem; `tall` = quantos blocos de altura cabem nela;
## `middle` = altura do mago que fica no centro.
func _init(pixels: Vector2i, tall: float, middle: float) -> void:
	size = pixels
	own_world_3d = true
	transparent_bg = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.04, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.32, 0.46)
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 0.9
	add_child(sun)
	mage.rotation.y = 0.35
	add_child(mage)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tall
	cam.rotation_degrees = Vector3(-18, 0, 0)
	cam.position = Vector3(0, middle, 0) + Basis.from_euler(Vector3(deg_to_rad(-18), 0, 0)).z * 8.0
	cam.current = true
	add_child(cam)
