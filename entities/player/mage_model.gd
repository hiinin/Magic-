@tool
class_name MageModel
extends Node3D
## Mago chibi montado só com formas simples (cilindros, esferas, caixas).
##
## Mistura das referências:
##  - Mago do Tibia: chapéu marrom de ponta torta, túnica amarela, manto azul.
##  - Magicka: rosto escondido na sombra com olhos brilhando, manto até os pés
##    e cajado com cristal.
##
## Com elementos (set_elements), as cores, o cajado e os enfeites mudam:
## um elemento = cajado grande, coroa de cristais e runas no chão; dois =
## um cajado em cada mão e roupa dividida entre as duas cores.
##
## A frente do modelo é +Z e os pés ficam em y = 0. Quem anima é animate(),
## chamado pelo Player a cada quadro. Mudar as cores no Inspector reconstrói
## o modelo na hora (também no editor).

const TOON := preload("res://shaders/toon_char.gdshader")

const WAIST_Y := 0.46     # altura da cintura
const STRIDE := 1.1       # distância andada num ciclo completo (2 passos)

enum Face { SOMBRA, ROSTO }

## SOMBRA = rosto escuro com olhos brilhando (Magicka).
## ROSTO = rosto à mostra (Tibia).
@export var face := Face.SOMBRA:
	set(v):
		face = v
		_queue_rebuild()

@export_group("Cores")
@export var hat_color := Color("8a5230"):
	set(v):
		hat_color = v
		_queue_rebuild()
@export var band_color := Color("3f7fe0"):
	set(v):
		band_color = v
		_queue_rebuild()
@export var tunic_color := Color("f4c23a"):
	set(v):
		tunic_color = v
		_queue_rebuild()
@export var robe_color := Color("3352b8"):
	set(v):
		robe_color = v
		_queue_rebuild()
@export var trim_color := Color("e8b13a"):
	set(v):
		trim_color = v
		_queue_rebuild()
@export var belt_color := Color("5e3519"):
	set(v):
		belt_color = v
		_queue_rebuild()
@export var boot_color := Color("4d2f1b"):
	set(v):
		boot_color = v
		_queue_rebuild()
@export var glove_color := Color("7a4a2a"):
	set(v):
		glove_color = v
		_queue_rebuild()
@export var wood_color := Color("8f5d33"):
	set(v):
		wood_color = v
		_queue_rebuild()
@export var gem_color := Color("6fd8ff"):
	set(v):
		gem_color = v
		_queue_rebuild()
@export var eye_color := Color("c8fbff"):
	set(v):
		eye_color = v
		_queue_rebuild()
@export var void_color := Color("140b1c"):
	set(v):
		void_color = v
		_queue_rebuild()
@export var skin_color := Color("f1c19a"):
	set(v):
		skin_color = v
		_queue_rebuild()
@export var hair_color := Color("6b3b22"):
	set(v):
		hair_color = v
		_queue_rebuild()

var joints := {}
var _mats := {}
var _eyes: Array[Node3D] = []
var _queued := false

# estado da animação
var _time := 0.0
var _phase := 0.0
var _walk := 0.0   # 0 = parado, 1 = andando na velocidade máxima
var _dash_pose := 0.0

## Progresso do dash (0 a 1), ou 0 fora dele. Quem muda é o Player.
var dash := 0.0

## Brilho de "dash pronto" agora (0 a 1). Só leitura; use flash_ready().
var ready_glow := 0.0
const READY_GLOW_TIME := 0.45
var _ready_t := -1.0
var _all_mats: Array[ShaderMaterial] = []

## Conjurar (ataque básico): empurra o cajado para a frente e acende o cristal.
const CAST_TIME := 0.28
var _cast_t := -1.0
var _cast := 0.0
var _cast_hand := -1                 # -1 = mão direita, 1 = esquerda, 0 = as duas

## Elementos do mago (0 a 2). Mude com set_elements().
var elements: Array[StringName] = []
var _staffs := {}                    # mão (-1/1) -> {crystal, mat}
var _halo: Node3D
var _channel_t := 0.0
var _channel_total := 0.0
var _channel := 0.0
var _arc_timer := 0.0


func _ready() -> void:
	rebuild()


## Faz o mago brilhar na cor do rastro do dash (avisa que o dash voltou).
func flash_ready() -> void:
	_ready_t = 0.0


## Toca a animação de conjurar (cajado para a frente). Pode ser chamada de
## novo antes de acabar: recomeça. `hand`: -1 direita, 1 esquerda, 0 as duas.
func cast(hand := -1) -> void:
	_cast_t = 0.0
	_cast_hand = hand if hand == 0 and _staffs.size() == 2 or _staffs.has(hand) else -1


## Pose de habilidade: cajados erguidos e o mago sai um pouco do chão.
func channel(time: float) -> void:
	_channel_t = time
	_channel_total = time


## Troca os elementos, com um "estalo" de transformação.
func set_elements(list: Array) -> void:
	elements.assign(list)
	rebuild()
	scale = Vector3(0.7, 1.35, 0.7)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.15, 0.9, 1.15), 0.12)
	tw.tween_property(self, "scale", Vector3.ONE, 0.14)


## Ponta do cajado (o cristal), no mundo: de onde sai a magia.
func staff_tip(hand := -1) -> Vector3:
	var staff: Dictionary = _staffs.get(hand, _staffs.get(-1, {}))
	return (staff.crystal as Node3D).global_position if not staff.is_empty() else global_position + Vector3.UP


func staff_count() -> int:
	return _staffs.size()


## Avança a animação. `speed` é a velocidade atual (unidades/s).
func animate(delta: float, speed: float, max_speed: float) -> void:
	_time += delta
	var goal := clampf(speed / maxf(max_speed, 0.001), 0.0, 1.0)
	_walk = lerpf(_walk, goal, 1.0 - exp(-12.0 * delta))
	# no dash a velocidade é bem maior: os passos não acompanham
	_phase = fmod(_phase + delta * minf(speed, max_speed) / STRIDE * TAU, TAU)
	# entra rápido na pose de dash e sai um pouco mais devagar
	var dash_goal := 1.0 if dash > 0.0 else 0.0
	var rate := 40.0 if dash_goal > _dash_pose else 9.0
	_dash_pose = lerpf(_dash_pose, dash_goal, 1.0 - exp(-rate * delta))
	_update_ready_glow(delta)
	_update_cast(delta)
	_update_channel(delta)
	_pose()
	_update_aura(delta)


func _update_channel(delta: float) -> void:
	if _channel_t <= 0.0:
		_channel = 0.0
		return
	_channel_t = maxf(0.0, _channel_t - delta)
	var done := _channel_total - _channel_t
	_channel = minf(1.0, done / 0.1) * minf(1.0, _channel_t / 0.15)


## Halo girando e, no raio, faíscas pulando em volta do corpo.
func _update_aura(delta: float) -> void:
	if _halo:
		_halo.rotation.y = _time * 1.8
		_halo.position.y = 1.5 + sin(_time * 2.4) * 0.05 + 0.18 * _channel
	if not Elements.RAIO in elements or Engine.is_editor_hint() or not is_visible_in_tree():
		return
	_arc_timer -= delta
	if _arc_timer <= 0.0:
		_arc_timer = randf_range(0.12, 0.3) * elements.size()
		var a := randf() * TAU
		var p := global_position + Vector3(cos(a) * 0.36, randf_range(0.2, 1.0), sin(a) * 0.36)
		var q := p + Vector3(randf_range(-0.3, 0.3), randf_range(-0.35, 0.35), randf_range(-0.2, 0.2))
		var arc := LightningArc.spawn(self, p, q, Elements.RAIO, 0.028, 0.1)
		arc.jitter = 0.14


## Conjurar: estica o cajado bem rápido e volta devagar.
func _update_cast(delta: float) -> void:
	if _cast_t < 0.0:
		_cast = 0.0
		return
	_cast_t += delta
	var t := _cast_t / CAST_TIME
	if t >= 1.0:
		_cast = 0.0
		_cast_t = -1.0
	elif t < 0.18:
		_cast = t / 0.18
	else:
		_cast = 1.0 - smoothstep(0.0, 1.0, (t - 0.18) / 0.82)


## Brilho de "dash pronto": acende rápido e apaga devagar.
func _update_ready_glow(delta: float) -> void:
	if _ready_t < 0.0:
		return
	_ready_t += delta
	var t := _ready_t / READY_GLOW_TIME
	if t >= 1.0:
		ready_glow = 0.0
		_ready_t = -1.0
	elif t < 0.15:
		ready_glow = t / 0.15
	else:
		ready_glow = pow(1.0 - (t - 0.15) / 0.85, 2.0)
	for m in _all_mats:
		m.set_shader_parameter("glow", ready_glow)


## Cópia parada da pose atual, toda com o material `mat` (rastro do dash).
## A cópia fica com a mesma origem do modelo: quem chama põe no mundo com
## global_transform = este modelo e cuida de apagar.
func make_silhouette(mat: Material) -> Node3D:
	var copy_root := Node3D.new()
	copy_root.name = "Silhueta"
	var inv := global_transform.affine_inverse()
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.has_meta("no_ghost"):
			continue
		var part := MeshInstance3D.new()
		part.mesh = mi.mesh
		part.material_override = mat
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.transform = inv * mi.global_transform
		copy_root.add_child(part)
	return copy_root


func rebuild() -> void:
	_queued = false
	for c in get_children():
		remove_child(c)
		c.queue_free()
	joints.clear()
	_mats.clear()
	_eyes.clear()
	_staffs.clear()
	_halo = null
	_build()
	# o gesto no meio podia ser do cajado que saiu
	_cast_t = -1.0
	_cast = 0.0
	_cast_hand = -1
	# todos os materiais das peças, para o brilho de "dash pronto"
	_all_mats.clear()
	for n in find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m and not _all_mats.has(m):
			_all_mats.append(m)
	# brilho de "dash pronto" na cor do elemento
	var glow := Color(0.36, 0.78, 1.0) if elements.is_empty() else Elements.color(elements[0])
	for m in _all_mats:
		m.set_shader_parameter("glow_color", glow)
	_pose()


func _queue_rebuild() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	rebuild.call_deferred()


# ---------------------------------------------------------------- construção

func _build() -> void:
	var look := _look()
	var root := _joint(self, "root")

	# Botas: presas ao chão (não balançam com o corpo), aparecem por baixo do
	# manto quando o mago anda.
	for s: int in [1, -1]:
		var side := "l" if s > 0 else "r"
		var boot := _joint(self, "boot_" + side, Vector3(0.085 * s, 0.0, 0.14))
		_part(boot, _box(Vector3(0.11, 0.08, 0.17)), boot_color, Vector3(0, 0.04, 0))

	var waist := _joint(root, "waist", Vector3(0, WAIST_Y, 0))

	# Manto azul longo (Magicka) com barra dourada
	var robe := _joint(waist, "robe")
	_part(robe, _cyl(0.165, 0.245, 0.43), look.robe, Vector3(0, -0.215, 0))
	_part(robe, _cyl(0.247, 0.25, 0.035), look.trim, Vector3(0, -0.41, 0))

	# Tronco: túnica amarela, cinto, fivela de cristal e gola
	var spine := _joint(waist, "spine")
	_part(spine, _cyl(0.14, 0.168, 0.25), look.tunic, Vector3(0, 0.115, 0))
	_part(spine, _cyl(0.172, 0.172, 0.045), belt_color, Vector3(0, 0.005, 0))
	var buckle := _part(spine, _box(Vector3(0.075, 0.06, 0.03)), look.gem, Vector3(0, 0.005, 0.17))
	buckle.material_override = _glow_mat(look.gem, 0.9)
	_part(spine, _cyl(0.095, 0.13, 0.045), (look.tunic as Color).darkened(0.15), Vector3(0, 0.24, 0))

	# Cabeça
	var head := _joint(spine, "head", Vector3(0, 0.26, 0))
	if face == Face.SOMBRA:
		_part(head, _sph(0.19), void_color, Vector3(0, 0.15, 0))
		for s: int in [1, -1]:
			var eye := _part(head, _box(Vector3(0.065, 0.075, 0.03)), look.eye, Vector3(0.072 * s, 0.12, 0.183))
			eye.material_override = _glow_mat(look.eye, 3.0)
			_eyes.append(eye)
	else:
		_part(head, _sph(0.19), skin_color, Vector3(0, 0.15, 0))
		_part(head, _sph(0.195), hair_color, Vector3(0, 0.18, -0.05))
		for s: int in [1, -1]:
			var eye := _part(head, _box(Vector3(0.05, 0.075, 0.03)), Color("221326"), Vector3(0.068 * s, 0.13, 0.183))
			_eyes.append(eye)

	# Chapéu de ponta torta (Tibia), inclinado para trás para mostrar os olhos
	var hat := _joint(head, "hat", Vector3(0, 0.29, -0.01))
	_part(hat, _cyl(0.29, 0.29, 0.035), (look.hat as Color).darkened(0.25))
	_part(hat, _cyl(0.19, 0.195, 0.055), look.band, Vector3(0, 0.04, 0))
	_part(hat, _cyl(0.125, 0.19, 0.18), look.hat, Vector3(0, 0.13, 0))
	var t1 := _joint(hat, "hat_t1", Vector3(0, 0.22, 0))
	_part(t1, _cyl(0.07, 0.125, 0.15), look.hat, Vector3(0, 0.075, 0))
	var t2 := _joint(t1, "hat_t2", Vector3(0, 0.15, 0))
	_part(t2, _cyl(0.014, 0.07, 0.15), look.hat_tip, Vector3(0, 0.075, 0))
	var tip := _part(t2, _sph(0.026, 6), (look.hat as Color).darkened(0.2), Vector3(0, 0.15, 0))
	if not elements.is_empty():
		tip.material_override = _glow_mat(look.gem_left, 2.6)
		tip.scale = Vector3.ONE * 1.6

	# Braços: manga amarela larga e luva marrom. A frente é +Z, então o braço
	# direito do mago fica em -X.
	for s: int in [1, -1]:
		var side := "l" if s > 0 else "r"
		var arm := _joint(spine, "arm_" + side, Vector3(0.17 * s, 0.2, 0))
		var sleeve: Color = look.sleeve_left if s > 0 else look.tunic
		_part(arm, _sph(0.07, 10), sleeve)
		_part(arm, _cap(0.058, 0.2), sleeve, Vector3(0, -0.08, 0))
		var elbow := _joint(arm, "elbow_" + side, Vector3(0, -0.15, 0))
		_part(elbow, _cyl(0.055, 0.085, 0.15), sleeve, Vector3(0, -0.065, 0))
		_part(elbow, _sph(0.05, 10), glove_color, Vector3(0, -0.16, 0))

	# cajado na mão direita (-X); com dois elementos, outro na esquerda
	if elements.is_empty():
		_build_staff(root, -1, &"")
	else:
		_build_staff(root, -1, elements[0])
		if elements.size() > 1:
			_build_staff(root, 1, elements[1])
		_build_extras(root, spine, look)


## Cores em uso: as do Inspector (mana pura) ou as dos elementos. Na fusão a
## roupa é dividida: túnica e chapéu do primeiro, manto e manga esquerda do
## segundo, barras na cor da fusão.
func _look() -> Dictionary:
	if elements.is_empty():
		return {hat = hat_color, hat_tip = hat_color, band = band_color, tunic = tunic_color,
				sleeve_left = tunic_color, robe = robe_color, trim = trim_color, eye = eye_color,
				gem = gem_color, gem_left = gem_color}
	var a: Dictionary = Elements.ROBES[elements[0]]
	var b: Dictionary = Elements.ROBES[elements[-1]]
	var dual := elements.size() > 1
	var fusion := Elements.fusion_of(elements[0], elements[-1])
	return {hat = a.hat, hat_tip = b.hat if dual else a.hat, band = b.band, tunic = a.tunic,
			sleeve_left = b.tunic, robe = b.robe,
			trim = Elements.color(fusion) if dual else a.trim,
			eye = Elements.color(fusion, "core") if dual else a.eye,
			gem = Elements.color(elements[0]), gem_left = Elements.color(elements[-1])}


## Um cajado, na mão `hand` (-1 direita, 1 esquerda), com a cabeça do
## elemento. Sem elemento é o cajado simples de cristal.
func _build_staff(root: Node3D, hand: int, element: StringName) -> void:
	var staff := _joint(root, "staff" if hand < 0 else "staff_l", Vector3(0.19 * hand, 0.0, 0.25))
	var tall := 1.14 if element != &"" and elements.size() == 1 else 1.0
	var body := Node3D.new()
	body.scale = Vector3.ONE * tall
	staff.add_child(body)
	var wood: Color = wood_color if element == &"" else Elements.ROBES[element].wood
	var gem: Color = gem_color if element == &"" else Elements.color(element)
	_part(body, _cyl(0.022, 0.024, 1.18), wood, Vector3(0, 0.61, 0))
	_part(body, _cyl(0.045, 0.03, 0.06), wood.darkened(0.3), Vector3(0, 1.22, 0))
	var crystal: MeshInstance3D
	var mat := _glow_mat(gem, 2.4)

	match element:
		Elements.FOGO:
			# garras de ferro em volta de uma chama presa
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				var out := Vector3(cos(a), 0.0, sin(a))
				_part(body, _box(Vector3(0.03, 0.13, 0.03)), Color("2a1612"),
						Vector3(0, 1.28, 0) + out * 0.075, Vector3(sin(a) * 28.0, 0, -cos(a) * 28.0))
				_part(body, _box(Vector3(0.022, 0.09, 0.022)), Color("ff9a2a"),
						Vector3(0, 1.38, 0) + out * 0.08, Vector3(-sin(a) * 25.0, 0, cos(a) * 25.0))
			crystal = _part(body, _sph(0.085, 5), gem, Vector3(0, 1.33, 0))
			crystal.scale = Vector3(0.95, 1.35, 0.95)
			_staff_particles(body, Elements.FOGO, ElementFx.Shape.FLAME, 16, 0.17, Vector3(0, 0.55, 0), 1.37)
			_part(body, _cyl(0.035, 0.035, 0.04), Color("ff9a2a"), Vector3(0, 0.9, 0))
		Elements.GELO:
			# cristal comprido com duas lascas
			crystal = _part(body, _sph(0.085, 4), gem, Vector3(0, 1.37, 0))
			crystal.scale = Vector3(0.85, 2.1, 0.85)
			for k: int in [1, -1]:
				var shard := _part(body, _cyl(0.0, 0.035, 0.17, 4), Color("dff8ff"),
						Vector3(0.085 * k, 1.31, 0), Vector3(0, 0, -34.0 * k))
				shard.material_override = _glow_mat(Color("bdefff"), 1.3)
			_part(body, _cyl(0.042, 0.042, 0.035), Color("e8fbff"), Vector3(0, 1.15, 0))
			_part(body, _cyl(0.036, 0.036, 0.03), Color("e8fbff"), Vector3(0, 0.88, 0))
			_staff_particles(body, Elements.GELO, ElementFx.Shape.DIAMOND, 8, 0.08, Vector3(0, -0.35, 0), 1.38)
		Elements.RAIO:
			# forquilha com um globo flutuando no meio
			for k: int in [1, -1]:
				_part(body, _box(Vector3(0.12, 0.028, 0.03)), Color("2c2344"),
						Vector3(0.055 * k, 1.25, 0), Vector3(0, 0, 22.0 * k))
				_part(body, _box(Vector3(0.028, 0.2, 0.03)), Color("2c2344"), Vector3(0.11 * k, 1.36, 0))
				var prong := _part(body, _cyl(0.0, 0.024, 0.09, 4), gem, Vector3(0.11 * k, 1.5, 0))
				prong.material_override = _glow_mat(gem, 1.8)
			crystal = _part(body, _sph(0.062, 8), gem, Vector3(0, 1.38, 0))
			_staff_particles(body, Elements.RAIO, ElementFx.Shape.DOT, 10, 0.055, Vector3(0, 0.0, 0), 1.38)
			_part(body, _cyl(0.034, 0.034, 0.035), Color("ffe14a"), Vector3(0, 0.92, 0))
		_:
			for k in 3:
				var a := TAU * k / 3.0
				_part(body, _box(Vector3(0.02, 0.08, 0.02)), wood.darkened(0.3),
						Vector3(cos(a) * 0.04, 1.28, sin(a) * 0.04))
			crystal = _part(body, _sph(0.06, 4), gem, Vector3(0, 1.31, 0))
			crystal.scale = Vector3(0.85, 1.35, 0.85)

	crystal.material_override = mat
	_staffs[hand] = {crystal = crystal, mat = mat}
	if element != &"":
		var light := OmniLight3D.new()
		light.light_color = gem
		light.light_energy = 0.45
		light.omni_range = 1.8
		light.position = Vector3(0, 1.4, 0.1)
		body.add_child(light)


func _staff_particles(parent: Node3D, element: StringName, shape: int, amount: int, size: float,
		drift: Vector3, height: float) -> void:
	var p := ElementFx.particles([Elements.color(element, "core"), Elements.color(element),
			Color(Elements.color(element, "dark"), 0.0)], amount, 0.55, size, shape, 1.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.07
	p.spread = 180.0 if drift == Vector3.ZERO else 25.0
	p.direction = drift.normalized() if drift != Vector3.ZERO else Vector3.UP
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = maxf(0.4, drift.length())
	ElementFx.shrink(p, 1.0, 0.1)
	p.position = Vector3(0, height, 0)
	parent.add_child(p)
	p.emitting = true


## Enfeites dos elementos: ombros, partículas em volta, runas no chão e, no
## elemento puro, a coroa de cristais.
func _build_extras(root: Node3D, spine: Node3D, look: Dictionary) -> void:
	var pure := elements.size() == 1
	for s: int in [-1, 1]:
		# na fusão cada ombro é de um elemento (direito = primeiro)
		var element: StringName = elements[0] if s < 0 else elements[-1]
		var shoulder := Vector3(0.215 * s, 0.235, 0.0)
		var color: Color = Elements.color(element)
		match element:
			Elements.FOGO:
				_part(spine, _sph(0.075, 8), Color("3a1512"), shoulder)
				var p := ElementFx.particles([Elements.color(element, "core"), color,
						Color(Elements.color(element, "dark"), 0.0)], 12, 0.5, 0.15, ElementFx.Shape.FLAME, 1.6)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
				p.emission_sphere_radius = 0.06
				p.direction = Vector3.UP
				p.spread = 10.0
				p.initial_velocity_min = 0.3
				p.initial_velocity_max = 0.7
				ElementFx.shrink(p, 1.0, 0.1)
				p.position = shoulder + Vector3(0, 0.07, 0)
				spine.add_child(p)
				p.emitting = true
			Elements.GELO:
				_part(spine, _sph(0.07, 8), Color("cfeaff"), shoulder)
				for k: Array in [[0.0, 0.17, 30.0], [0.05, 0.11, 62.0], [-0.04, 0.1, 6.0]]:
					var spike := _part(spine, _cyl(0.0, 0.035, k[1], 4), Color("dff8ff"),
							shoulder + Vector3(k[0] * s, 0.07, 0), Vector3(0, 0, -k[2] * s))
					spike.material_override = _glow_mat(Color("bdefff"), 1.1)
			Elements.RAIO:
				_part(spine, _sph(0.065, 8), Color("2c2344"), shoulder)
				var ring := _part(spine, _cyl(0.1, 0.1, 0.018, 10), color, shoulder + Vector3(0, 0.02, 0),
						Vector3(0, 0, -24.0 * s))
				ring.material_override = _glow_mat(color, 1.8)

	# partículas em volta do corpo
	for element: StringName in elements:
		var p: CPUParticles3D
		match element:
			Elements.FOGO:
				p = ElementFx.particles([Color(1, 0.9, 0.5), Elements.color(element),
						Color(Elements.color(element, "dark"), 0.0)], 14, 1.1, 0.07, ElementFx.Shape.DOT, 1.8)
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
				p.spread = 180.0
				p.initial_velocity_min = 0.3
				p.initial_velocity_max = 1.0
				p.position.y = 0.7
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.42
		if element != Elements.RAIO:
			p.spread = 15.0
		ElementFx.shrink(p, 1.0, 0.3)
		root.add_child(p)
		p.emitting = true

	# runas no chão (metade de cada cor na fusão)
	var rune := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (1.7 if pure else 1.4)
	var mat := ShaderMaterial.new()
	mat.shader = ElementFx.GROUND
	mat.set_shader_parameter("mode", ElementFx.Ground.RUNE)
	mat.set_shader_parameter("color", Elements.color(elements[0]))
	mat.set_shader_parameter("color2", Elements.color(elements[-1]))
	mat.set_shader_parameter("progress", 0.6)
	rune.mesh = plane
	rune.material_override = mat
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rune.position.y = 0.025
	rune.set_meta("no_ghost", true)
	add_child(rune)

	if pure:
		_halo = Node3D.new()
		add_child(_halo)
		var core: Color = Elements.color(elements[0])
		for k in 3:
			var a := TAU * k / 3.0
			var gem := _part(_halo, _sph(0.045, 4), core, Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42))
			gem.material_override = _glow_mat(core, 2.4)
			gem.scale = Vector3(0.9, 1.7, 0.9)


func _mat(col: Color) -> ShaderMaterial:
	var key := col.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	_mats[key] = m
	return m


func _glow_mat(col: Color, energy: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("emission_color", col)
	m.set_shader_parameter("emission_energy", energy)
	return m


func _part(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(col)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _joint(parent: Node3D, id: String, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = pos
	parent.add_child(n)
	joints[id] = n
	return n


static func _cyl(top: float, bottom: float, h: float, seg := 14) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


static func _sph(r: float, seg := 14) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(2, seg / 2)
	return m


static func _cap(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 3
	return m


static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


# ---------------------------------------------------------------- animação

## Pose procedural: mistura "parado" (respiração, chapéu balançando) com
## "andando" (passos, balanço do manto e dos braços) conforme a velocidade.
func _pose() -> void:
	if joints.is_empty():
		return
	var w := _walk
	var idle := 1.0 - w
	var s := sin(_phase)
	var c := cos(_phase)
	var br := sin(_time * 2.2)  # respiração

	var root: Node3D = joints["root"]
	root.position.y = absf(s) * 0.04 * w + br * 0.006 * idle

	var boot_l: Node3D = joints["boot_l"]
	var boot_r: Node3D = joints["boot_r"]
	boot_l.position = Vector3(0.085, maxf(0.0, c) * 0.04 * w, 0.14 + s * 0.11 * w)
	boot_r.position = Vector3(-0.085, maxf(0.0, -c) * 0.04 * w, 0.14 - s * 0.11 * w)

	(joints["robe"] as Node3D).rotation_degrees = Vector3(6.0 * w, 0.0, 4.0 * s * w)
	(joints["spine"] as Node3D).rotation_degrees = Vector3(6.0 * w + br * 1.5 * idle, 7.0 * s * w, 0.0)
	(joints["head"] as Node3D).rotation_degrees = Vector3(-4.0 * w + br * idle, -5.0 * s * w, 0.0)

	(joints["arm_l"] as Node3D).rotation_degrees = Vector3(-32.0 * s * w, 0.0, 10.0 + 3.0 * br * idle)
	(joints["elbow_l"] as Node3D).rotation_degrees = Vector3(-18.0 - 14.0 * maxf(0.0, -s) * w, 0.0, 0.0)
	(joints["arm_r"] as Node3D).rotation_degrees = Vector3(-40.0 + 6.0 * s * w, 0.0, -8.0)
	(joints["elbow_r"] as Node3D).rotation_degrees = Vector3(-50.0, 0.0, 0.0)

	var staff: Node3D = joints["staff"]
	staff.position = Vector3(-0.19, 0.0, 0.25 + 0.03 * s * w)
	staff.rotation_degrees = Vector3(4.0 * s * w - 3.0 * w, 0.0, 2.0 * br * idle)
	var staff_l: Node3D = joints.get("staff_l")
	if staff_l:
		# segundo cajado: a mão esquerda espelha a direita
		(joints["arm_l"] as Node3D).rotation_degrees = Vector3(-40.0 - 6.0 * s * w, 0.0, 8.0)
		(joints["elbow_l"] as Node3D).rotation_degrees = Vector3(-50.0, 0.0, 0.0)
		staff_l.position = Vector3(0.19, 0.0, 0.25 - 0.03 * s * w)
		staff_l.rotation_degrees = Vector3(-4.0 * s * w - 3.0 * w, 0.0, -2.0 * br * idle)

	(joints["hat"] as Node3D).rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	(joints["hat_t1"] as Node3D).rotation_degrees = Vector3(
			-24.0 - 6.0 * cos(2.0 * _phase) * w + 4.0 * sin(_time * 1.6) * idle, 0.0, 12.0)
	(joints["hat_t2"] as Node3D).rotation_degrees = Vector3(
			-34.0 - 9.0 * cos(2.0 * _phase - 0.7) * w + 6.0 * sin(_time * 1.6 - 0.8) * idle, 0.0, 18.0)

	# dash: agacha, inclina para a frente, braço e manto ficam para trás e o
	# chapéu pende com o vento
	var d := _dash_pose
	if d > 0.001:
		root.position.y -= 0.05 * d
		boot_l.position.z = lerpf(boot_l.position.z, 0.02, d)
		boot_r.position.z = lerpf(boot_r.position.z, 0.24, d)
		(joints["robe"] as Node3D).rotation_degrees.x += 20.0 * d
		(joints["spine"] as Node3D).rotation_degrees.x += 22.0 * d
		(joints["head"] as Node3D).rotation_degrees.x -= 8.0 * d
		(joints["arm_l"] as Node3D).rotation_degrees.x += 60.0 * d
		(joints["arm_r"] as Node3D).rotation_degrees.x += 18.0 * d
		staff.rotation_degrees.x -= 16.0 * d
		if staff_l:
			staff_l.rotation_degrees.x -= 16.0 * d
		(joints["hat"] as Node3D).rotation_degrees.x -= 12.0 * d
		(joints["hat_t1"] as Node3D).rotation_degrees.x -= 14.0 * d
		(joints["hat_t2"] as Node3D).rotation_degrees.x -= 22.0 * d

	# conjurar: o braço da vez estica e o cajado vai para a frente, com a
	# ponta inclinada para o alvo
	var cst := _cast
	if cst > 0.001:
		for hand: int in ([-1, 1] if _cast_hand == 0 else [_cast_hand]):
			var side := "r" if hand < 0 else "l"
			var used: Node3D = staff if hand < 0 else staff_l
			used.position += Vector3(0.0, 0.07, 0.16) * cst
			used.rotation_degrees.x += 34.0 * cst
			(joints["arm_" + side] as Node3D).rotation_degrees.x -= 50.0 * cst
			(joints["elbow_" + side] as Node3D).rotation_degrees.x += 32.0 * cst
		(joints["spine"] as Node3D).rotation_degrees.y += 9.0 * cst * _cast_hand
		(joints["hat"] as Node3D).rotation_degrees.x -= 5.0 * cst

	# habilidade: braços e cajados para o alto, o mago flutua um pouco
	var ch := _channel
	if ch > 0.001:
		root.position.y += (0.16 + 0.02 * sin(_time * 18.0)) * ch
		boot_l.position.y += 0.12 * ch
		boot_r.position.y += 0.12 * ch
		(joints["spine"] as Node3D).rotation_degrees.x -= 8.0 * ch
		(joints["head"] as Node3D).rotation_degrees.x -= 12.0 * ch
		for side: String in ["r", "l"]:
			var arm: Node3D = joints["arm_" + side]
			var out := -1.0 if side == "r" else 1.0
			arm.rotation_degrees = arm.rotation_degrees.lerp(Vector3(-150.0, 0.0, 28.0 * out), ch)
			(joints["elbow_" + side] as Node3D).rotation_degrees.x *= 1.0 - 0.8 * ch
		for st: Node3D in [staff, staff_l]:
			if st:
				st.position += Vector3(0.1 * signf(st.position.x), 0.38, -0.08) * ch
				st.rotation_degrees.z -= 14.0 * signf(st.position.x) * ch

	for hand: int in _staffs:
		# o cristal brilha mais no dash (dica visual da invulnerabilidade) e
		# acende forte ao conjurar
		var boost := 5.0 * cst if hand == _cast_hand or _cast_hand == 0 else 0.0
		(_staffs[hand].mat as ShaderMaterial).set_shader_parameter("emission_energy",
				2.4 + 0.7 * sin(_time * 3.0 + hand) + 2.5 * d + boost + 4.0 * ch)
	# piscada de vez em quando
	var blink := fmod(_time, 4.3) > 4.15
	for e in _eyes:
		e.scale.y = 0.15 if blink else 1.0
