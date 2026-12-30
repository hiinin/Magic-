extends SubViewport
## A telinha do mago: ele numa cena própria, em cima do pedestal do elemento dele, com um
## círculo mágico atrás. A câmera fica quase na altura do corpo, para se ver a roupa toda. É
## desenhada pequena, com o contorno escuro do jogo, e ampliada com pixels inteiros. Usada no
## painel das árvores e, só com o busto, no retrato da barra.
##
## Quem usa chama show_elements() quando os elementos mudam e animate() a cada quadro.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

const Dais := preload("res://systems/ui/mage_dais.gd")
const CIRCLE := preload("res://shaders/ui_circle.gdshader")
const OUTLINE := preload("res://shaders/outline_post.gdshader")

const PITCH := 12.0          # graus que a câmera olha para baixo
const FRONT := -0.1          # para onde o mago olha, em radianos
const SWAY := 0.2           # quanto ele vira para cada lado, bem devagar

var mage := MageModel.new()
var _bust := false
var _worn := [&"nada ainda"]   # elementos que ele está vestindo
var _dais: Node3D
var _circle := ShaderMaterial.new()
var _time := 0.0
var _front := FRONT


## `pixels` = tamanho da imagem; `bust` = só do peito para cima, para o retrato.
func _init(pixels: Vector2i, bust := false) -> void:
	size = pixels
	_bust = bust
	own_world_3d = true
	transparent_bg = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.37, 0.54)
	env.ambient_light_energy = 0.32
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 50, 0)
	sun.light_color = Color(0.94, 0.97, 1.0)
	sun.light_energy = 0.8
	add_child(sun)
	mage.tall = true
	add_child(mage)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.12 if bust else 2.0
	cam.near = 0.05
	cam.far = 16.0
	cam.rotation_degrees = Vector3(-PITCH, 0, 0)
	cam.position = Vector3(0, 1.12 if bust else 0.79, 0) + Basis.from_euler(Vector3(deg_to_rad(-PITCH), 0, 0)).z * 8.0
	cam.current = true
	add_child(cam)
	_circle.shader = CIRCLE
	_circle.set_shader_parameter("center", Vector2(pixels.x * 0.5 + 0.5, pixels.y * 0.462))
	_circle.set_shader_parameter("radius", pixels.y * 0.415)
	_cover(cam, _circle)
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("threshold", 0.05)
	outline.set_shader_parameter("outline_mix", 0.95)
	outline.render_priority = Material.RENDER_PRIORITY_MIN
	_cover(cam, outline)


## Troca o mago, o pedestal e as cores do círculo.
func show_elements(list: Array) -> void:
	if list == _worn:
		return
	_worn = list.duplicate()
	mage.set_elements(list)
	# o Criomante fica um pouco para a esquerda, para a cauda caber; no retrato, o Espectro,
	# que voa, desce para o chapéu não sair da imagem
	mage.position = Vector3(-0.075 if mage.kind == MageModel.GELO else 0.0, -0.1 if _bust and mage.kind == MageModel.TORMENTA else 0.0, 0.0)
	if mage.rune:
		mage.rune.visible = false
	if _dais:
		_dais.queue_free()
	if not _bust:
		_dais = Dais.build(mage)
		add_child(_dais)
	var id: StringName = &"mana" if list.is_empty() else mage.kind
	var dark := Elements.color(id, "dark").lerp(Color("3a4a90"), 0.35)
	var line := Elements.color(id).lerp(Elements.color(id, "core"), 0.4)
	_circle.set_shader_parameter("haze", Vector3(dark.r, dark.g, dark.b) * 0.092)
	_circle.set_shader_parameter("line", Vector3(line.r, line.g, line.b))
	_circle.set_shader_parameter("drift_way", -1.0 if id == Elements.GELO or id == Elements.TORMENTA else 1.0)


## Para onde ele olha: 0 = de frente.
func turn(radians: float) -> void:
	_front = radians


func animate(delta: float) -> void:
	_time += delta
	mage.rotation.y = _front + SWAY * sin(_time * 0.5)
	mage.animate(delta, 0.0, 1.0)
	_circle.set_shader_parameter("turn", _time * 0.05)
	_circle.set_shader_parameter("drift", _time)


## Quadrado que cobre a imagem inteira.
static func _cover(cam: Camera3D, mat: ShaderMaterial) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	mi.position = Vector3(0.0, 0.0, -1.0)
	cam.add_child(mi)
