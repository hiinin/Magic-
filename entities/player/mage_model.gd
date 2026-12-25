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
var _crystal_mat: ShaderMaterial
var _crystal: Node3D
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


func _ready() -> void:
	rebuild()


## Faz o mago brilhar na cor do rastro do dash (avisa que o dash voltou).
func flash_ready() -> void:
	_ready_t = 0.0


## Toca a animação de conjurar (cajado para a frente). Pode ser chamada de
## novo antes de acabar: recomeça.
func cast() -> void:
	_cast_t = 0.0


## Ponta do cajado (o cristal), no mundo: de onde sai a magia.
func staff_tip() -> Vector3:
	return _crystal.global_position if _crystal else global_position + Vector3.UP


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
	_pose()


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
		if not mi.is_visible_in_tree():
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
	_build()
	# todos os materiais das peças, para o brilho de "dash pronto"
	_all_mats.clear()
	for n in find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m and not _all_mats.has(m):
			_all_mats.append(m)
	_pose()


func _queue_rebuild() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	rebuild.call_deferred()


# ---------------------------------------------------------------- construção

func _build() -> void:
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
	_part(robe, _cyl(0.165, 0.245, 0.43), robe_color, Vector3(0, -0.215, 0))
	_part(robe, _cyl(0.247, 0.25, 0.035), trim_color, Vector3(0, -0.41, 0))

	# Tronco: túnica amarela, cinto, fivela de cristal e gola
	var spine := _joint(waist, "spine")
	_part(spine, _cyl(0.14, 0.168, 0.25), tunic_color, Vector3(0, 0.115, 0))
	_part(spine, _cyl(0.172, 0.172, 0.045), belt_color, Vector3(0, 0.005, 0))
	var buckle := _part(spine, _box(Vector3(0.075, 0.06, 0.03)), gem_color, Vector3(0, 0.005, 0.17))
	buckle.material_override = _glow_mat(gem_color, 0.9)
	_part(spine, _cyl(0.095, 0.13, 0.045), tunic_color.darkened(0.15), Vector3(0, 0.24, 0))

	# Cabeça
	var head := _joint(spine, "head", Vector3(0, 0.26, 0))
	if face == Face.SOMBRA:
		_part(head, _sph(0.19), void_color, Vector3(0, 0.15, 0))
		for s: int in [1, -1]:
			var eye := _part(head, _box(Vector3(0.065, 0.075, 0.03)), eye_color, Vector3(0.072 * s, 0.12, 0.183))
			eye.material_override = _glow_mat(eye_color, 3.0)
			_eyes.append(eye)
	else:
		_part(head, _sph(0.19), skin_color, Vector3(0, 0.15, 0))
		_part(head, _sph(0.195), hair_color, Vector3(0, 0.18, -0.05))
		for s: int in [1, -1]:
			var eye := _part(head, _box(Vector3(0.05, 0.075, 0.03)), Color("221326"), Vector3(0.068 * s, 0.13, 0.183))
			_eyes.append(eye)

	# Chapéu de ponta torta (Tibia), inclinado para trás para mostrar os olhos
	var hat := _joint(head, "hat", Vector3(0, 0.29, -0.01))
	_part(hat, _cyl(0.29, 0.29, 0.035), hat_color.darkened(0.25))
	_part(hat, _cyl(0.19, 0.195, 0.055), band_color, Vector3(0, 0.04, 0))
	_part(hat, _cyl(0.125, 0.19, 0.18), hat_color, Vector3(0, 0.13, 0))
	var t1 := _joint(hat, "hat_t1", Vector3(0, 0.22, 0))
	_part(t1, _cyl(0.07, 0.125, 0.15), hat_color, Vector3(0, 0.075, 0))
	var t2 := _joint(t1, "hat_t2", Vector3(0, 0.15, 0))
	_part(t2, _cyl(0.014, 0.07, 0.15), hat_color, Vector3(0, 0.075, 0))
	_part(t2, _sph(0.026, 6), hat_color.darkened(0.2), Vector3(0, 0.15, 0))

	# Braços: manga amarela larga e luva marrom. A frente é +Z, então o braço
	# direito do mago fica em -X.
	for s: int in [1, -1]:
		var side := "l" if s > 0 else "r"
		var arm := _joint(spine, "arm_" + side, Vector3(0.17 * s, 0.2, 0))
		_part(arm, _sph(0.07, 10), tunic_color)
		_part(arm, _cap(0.058, 0.2), tunic_color, Vector3(0, -0.08, 0))
		var elbow := _joint(arm, "elbow_" + side, Vector3(0, -0.15, 0))
		_part(elbow, _cyl(0.055, 0.085, 0.15), tunic_color, Vector3(0, -0.065, 0))
		_part(elbow, _sph(0.05, 10), glove_color, Vector3(0, -0.16, 0))

	# Cajado com cristal (segurado pela mão direita, na frente do corpo)
	var staff := _joint(root, "staff", Vector3(-0.19, 0.0, 0.25))
	_part(staff, _cyl(0.022, 0.024, 1.18), wood_color, Vector3(0, 0.61, 0))
	_part(staff, _cyl(0.045, 0.03, 0.06), wood_color.darkened(0.3), Vector3(0, 1.22, 0))
	for k in 3:
		var a := TAU * k / 3.0
		_part(staff, _box(Vector3(0.02, 0.08, 0.02)), wood_color.darkened(0.3),
				Vector3(cos(a) * 0.04, 1.28, sin(a) * 0.04))
	var crystal := _part(staff, _sph(0.06, 4), gem_color, Vector3(0, 1.31, 0))
	_crystal = crystal
	crystal.scale = Vector3(0.85, 1.35, 0.85)
	_crystal_mat = _glow_mat(gem_color, 2.4)
	crystal.material_override = _crystal_mat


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
		(joints["hat"] as Node3D).rotation_degrees.x -= 12.0 * d
		(joints["hat_t1"] as Node3D).rotation_degrees.x -= 14.0 * d
		(joints["hat_t2"] as Node3D).rotation_degrees.x -= 22.0 * d

	# conjurar: braço direito estica e o cajado vai para a frente, com a ponta
	# inclinada para o alvo
	var cst := _cast
	if cst > 0.001:
		staff.position += Vector3(0.0, 0.07, 0.16) * cst
		staff.rotation_degrees.x += 34.0 * cst
		(joints["arm_r"] as Node3D).rotation_degrees.x -= 50.0 * cst
		(joints["elbow_r"] as Node3D).rotation_degrees.x += 32.0 * cst
		(joints["spine"] as Node3D).rotation_degrees.y -= 9.0 * cst
		(joints["hat"] as Node3D).rotation_degrees.x -= 5.0 * cst

	if _crystal_mat:
		# o cristal brilha mais no dash (dica visual da invulnerabilidade) e
		# acende forte ao conjurar
		_crystal_mat.set_shader_parameter("emission_energy",
				2.4 + 0.7 * sin(_time * 3.0) + 2.5 * d + 5.0 * cst)
	# piscada de vez em quando
	var blink := fmod(_time, 4.3) > 4.15
	for e in _eyes:
		e.scale.y = 0.15 if blink else 1.0
