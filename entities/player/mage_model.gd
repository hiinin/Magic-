@tool
class_name MageModel
extends Node3D
## O mago em 3D, montado só com formas simples. São sete personagens, um por
## combinação de elementos: mudam o corpo, o jeito de andar e o jeito de atacar.
##  - MageOutfits monta o corpo (as juntas ficam em `joints`).
##  - MageGaits faz parado e andando; MageTracks, o que fica no chão por onde passa.
##  - Aqui ficam o que é de todos: cajados, dash, golpe, habilidade e coice.
##
## A frente do modelo é +Z e os pés ficam em y = 0. Quem anima é animate(),
## chamado pelo Player a cada quadro. Mudar as cores no Inspector reconstrói
## o modelo na hora (também no editor).

const TOON := preload("res://shaders/toon_char.gdshader")
# Carregados pelo caminho, sem class_name: assim o jogo abre mesmo que o editor
# ainda não tenha registrado os arquivos.
const MageOutfits := preload("res://entities/player/mage_outfits.gd")
const MageGaits := preload("res://entities/player/mage_gaits.gd")
const MageTracks := preload("res://entities/player/mage_tracks.gd")
const WAIST_Y := 0.46     # altura da cintura
const GRIP := 0.55        # altura em que a mão segura o cajado
const ARM := 0.31         # comprimento do braço
const LIGHT_CAP := 0.86   # a luz do cenário não estoura a roupa (só o que é aceso brilha)

## Os sete personagens.
const VELHO := &"velho"          # sem elemento
const RAIO := Elements.RAIO
const FOGO := Elements.FOGO
const GELO := Elements.GELO
const PLASMA := Elements.PLASMA
const VAPOR := Elements.VAPOR
const TORMENTA := Elements.TORMENTA

@export_group("Cores (sem elemento)")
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

## Corpo da telinha: mais alto e fino que no jogo, com a cabeça e o cajado menores. Ligue
## antes de montar (é o MageView que liga).
var light_cap := LIGHT_CAP   ## o Criomante aceita mais luz: a neve dele ofusca
var tall := false
const LEGS := 0.13         # quanto a cintura sobe
const HEAD := 0.8          # tamanho da cabeça e do cajado
const GEM := 0.12          # brilho do cristal: de perto, o do jogo ficaria um borrão

## Qual dos sete personagens está montado.
var kind := VELHO
var joints := {}
var eyes: Array[Node3D] = []
var _mats := {}
var _queued := false

# ---- estado da animação (o MageGaits lê e escreve)
var time := 0.0
var phase := 0.0           # um passo a cada PI
var walk := 0.0            # 0 = parado, 1 = velocidade máxima
var awake := 0.0           # segundos desde o último golpe (a chama do Fogo Verdadeiro cresce)
var sway := 0.0            # quanto os pés estão para o lado (o Criomante esquia; a fita de gelo segue)
## Onde está cada mão (-1 direita, 1 esquerda), no espaço da junta "root".
var hands := {-1: Vector3.ZERO, 1: Vector3.ZERO}
## Inclinação do cajado de cada mão, em graus.
var tilts := {-1: Vector3.ZERO, 1: Vector3.ZERO}

## Progresso do dash (0 a 1), ou 0 fora dele. Quem muda é o Player.
var dash := 0.0
var _dash_pose := 0.0

## Brilho de "dash pronto" agora (0 a 1). Só leitura; use flash_ready().
var ready_glow := 0.0
const READY_GLOW_TIME := 0.45
var _ready_t := -1.0
var _all_mats: Array[ShaderMaterial] = []
var _shown_glow := 0.0

## Ataque básico: já nasce no ponto máximo (sem atraso) e volta devagar.
const CAST_TIME := 0.3
## Jeito de bater de cada um. hand/tilt = onde a mão e o cajado chegam, lean =
## inclina o corpo, twist = torce o tronco, lunge = avança, kick = coice.
const STRIKES := {
	VELHO: {hand = Vector3(0.1, 0.74, 0.5), tilt = Vector3(58, 0, 0), lean = 6.0, twist = 18.0, lunge = 0.02, kick = 3.4},
	RAIO: {hand = Vector3(0.12, 0.8, 0.5), tilt = Vector3(66, 0, 0), lean = 16.0, twist = 42.0, lunge = 0.14, kick = 1.6},
	FOGO: {hand = Vector3(0.12, 0.6, 0.5), tilt = Vector3(84, 0, 0), lean = 26.0, twist = 14.0, lunge = 0.1, kick = 2.8},
	GELO: {hand = Vector3(0.04, 0.82, 0.55), tilt = Vector3(72, 0, 0), lean = 4.0, twist = 34.0, lunge = 0.16, kick = 1.4},
	PLASMA: {hand = Vector3(0.12, 0.72, 0.5), tilt = Vector3(62, 0, 0), lean = 24.0, twist = 0.0, lunge = 0.08, kick = 3.2},
	VAPOR: {hand = Vector3(0.16, 0.74, 0.46), tilt = Vector3(68, 0, 0), lean = 10.0, twist = 0.0, lunge = 0.0, kick = 0.9},
	TORMENTA: {hand = Vector3(0.42, 0.72, 0.16), tilt = Vector3(0, 0, 62), lean = 0.0, twist = 0.0, lunge = 0.0, kick = 1.2},
}
var _cast_t := -1.0
var _cast := 0.0
var _cast_hand := -1       # -1 = mão direita, 1 = esquerda, 0 = as duas
var _cast_side := 1.0      # golpes alternam o lado

## Habilidades: o corpo se arma (windup), descarrega em strike() e segura.
## SLAM = pula e crava o cajado no chão; THRUST = puxa para trás e empurra
## para a frente; CALL = encolhe e ergue os braços para o céu.
enum Gesture { NONE, SLAM, THRUST, CALL }
const RECOVER := 0.3
var _gesture := Gesture.NONE
var _skill_t := 0.0
var _windup := 0.1
var _hold := 0.2
var _struck := false
var _wind := 0.0           # quanto da pose de armar
var _hit := 0.0            # quanto da pose de descarregar

# molas: coice (para trás) e achatar/esticar
var _kick := 0.0
var _kick_v := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _flash := 0.0          # clarão do corpo ao descarregar

## Elementos do mago (0 a 2). Mude com set_elements().
var elements: Array[StringName] = []
## Deixa rastro no chão e faz barulho ao andar (o Player liga).
var footsteps := false
var trail := {}            # nós do rastro, do MageTracks
var _last_step := 0
var _staffs := {}          # mão (-1/1) -> {crystal, mat, light}
var halo: Node3D
## Materiais das chamas vivas: crescem ao conjurar e deitam com o vento.
var flames: Array[ShaderMaterial] = []
var _breeze := 0.0         # vento da corrida na tela: -1 esquerda, 1 direita
var _last_place := Vector3.ZERO
## Círculo de runas no chão.
var rune: MeshInstance3D
var _arc_timer := 0.0


func _ready() -> void:
	rebuild()


# ---------------------------------------------------------------- comandos

## Faz o mago brilhar na cor do rastro do dash (avisa que o dash voltou).
func flash_ready() -> void:
	_ready_t = 0.0


## Golpe do ataque básico. Pode ser chamado de novo antes de acabar: recomeça.
## `hand`: -1 direita, 1 esquerda, 0 as duas.
func cast(hand := -1) -> void:
	_cast_hand = hand if hand == 0 and _staffs.size() == 2 or _staffs.has(hand) else -1
	_cast_t = 0.0
	_cast = 1.0
	_cast_side = -_cast_side
	_kick_v = minf(_kick_v + float(STRIKES[kind].kick), 4.0)
	awake = 0.9
	_pose()  # a magia já sai da ponta do cajado esticado


## Começa uma habilidade: arma o corpo por `windup` segundos. Quem conjura
## chama strike() quando a magia sai; a pose segura por `hold` segundos.
func skill(gesture: Gesture, windup: float, hold: float) -> void:
	_gesture = gesture
	_windup = windup
	_hold = hold
	_skill_t = 0.0
	_struck = false
	awake = windup + hold + 1.0


## A magia saiu: descarrega o corpo de uma vez.
func strike() -> void:
	if _gesture == Gesture.NONE or _struck:
		return
	_struck = true
	_skill_t = 0.0
	_flash = 1.0
	match _gesture:
		Gesture.SLAM: _squash = -0.3
		Gesture.THRUST:
			_squash = -0.12
			_kick_v = 5.0
		Gesture.CALL: _squash = 0.26
	_squash_v = 0.0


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


# ---------------------------------------------------------------- quadro a quadro

## Avança a animação. `speed` é a velocidade atual (unidades/s).
func animate(delta: float, speed: float, max_speed: float) -> void:
	time += delta
	var goal := clampf(speed / maxf(max_speed, 0.001), 0.0, 1.0)
	walk = lerpf(walk, goal, 1.0 - exp(-12.0 * delta))
	# no dash a velocidade é bem maior: os passos não acompanham
	phase = fmod(phase + delta * minf(speed, max_speed) / float(MageGaits.STRIDE[kind]) * TAU, TAU * 2.0)
	# entra rápido na pose de dash e sai um pouco mais devagar
	var dash_goal := 1.0 if dash > 0.0 else 0.0
	var rate := 40.0 if dash_goal > _dash_pose else 9.0
	_dash_pose = lerpf(_dash_pose, dash_goal, 1.0 - exp(-rate * delta))
	awake = maxf(0.0, awake - delta)
	_flash = maxf(0.0, _flash - delta * 5.0)
	_update_cast(delta)
	_update_skill(delta)
	_update_springs(minf(delta, 0.033))
	_update_glow(delta)
	_update_breeze(delta)
	_pose()
	_update_aura(delta)
	var step := int(phase / PI)
	if step != _last_step:
		_last_step = step
		if footsteps and walk > 0.5 and dash <= 0.0:
			MageTracks.step(self, 1 if step % 2 == 0 else -1)
	if footsteps:
		MageTracks.follow(self)


func _update_cast(delta: float) -> void:
	if _cast_t < 0.0:
		_cast = 0.0
		return
	_cast_t += delta
	var t := _cast_t / CAST_TIME
	if t >= 1.0:
		_cast = 0.0
		_cast_t = -1.0
	else:
		# segura um instante no ponto máximo: é o que dá peso ao golpe
		_cast = 1.0 - smoothstep(0.2, 1.0, t)


func _update_skill(delta: float) -> void:
	if _gesture == Gesture.NONE:
		_wind = 0.0
		_hit = 0.0
		return
	_skill_t += delta
	if not _struck:
		var t := clampf(_skill_t / _windup, 0.0, 1.0)
		_wind = 1.0 - (1.0 - t) * (1.0 - t)
		_hit = 0.0
		if _skill_t > _windup + 0.15:  # a magia foi cancelada
			_struck = true
			_skill_t = _hold
		return
	_wind = maxf(0.0, _wind - delta / 0.04)
	_hit = (1.0 - _wind) * (1.0 - smoothstep(_hold, _hold + RECOVER, _skill_t))
	if _skill_t >= _hold + RECOVER:
		_gesture = Gesture.NONE


func _update_springs(delta: float) -> void:
	_kick_v += (-_kick * 340.0 - _kick_v * 17.0) * delta
	_kick += _kick_v * delta
	_squash_v += (-_squash * 520.0 - _squash_v * 18.0) * delta
	_squash += _squash_v * delta


## Brilho de "dash pronto" (acende rápido, apaga devagar) e clarão do golpe.
func _update_glow(delta: float) -> void:
	if _ready_t >= 0.0:
		_ready_t += delta
		var t := _ready_t / READY_GLOW_TIME
		if t >= 1.0:
			ready_glow = 0.0
			_ready_t = -1.0
		elif t < 0.15:
			ready_glow = t / 0.15
		else:
			ready_glow = pow(1.0 - (t - 0.15) / 0.85, 2.0)
	var shown := maxf(ready_glow, _flash * 0.65)
	if shown == _shown_glow:
		return
	_shown_glow = shown
	for m in _all_mats:
		m.set_shader_parameter("glow", shown)


## As chamas deitam para o lado de onde ele veio, como se vê na tela.
func _update_breeze(delta: float) -> void:
	var moved := global_position - _last_place
	_last_place = global_position
	var cam := get_viewport().get_camera_3d()
	var goal := 0.0
	if cam and delta > 0.0 and moved.length() < 2.0:
		goal = clampf(-moved.dot(cam.global_basis.x) / delta * 0.13, -1.0, 1.0)
	_breeze = lerpf(_breeze, goal, 1.0 - exp(-9.0 * delta))


## Halo girando e, no raio, faíscas pulando em volta do corpo.
func _update_aura(delta: float) -> void:
	if halo:
		halo.rotation.y = time * 1.8 + 6.0 * _hit
		halo.position.y = (0.82 if tall else 1.5) + sin(time * 2.4) * 0.05 + 0.18 * _hit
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


# ---------------------------------------------------------------- pose

## A pose é montada em camadas: andar, dash, golpe, habilidade e coice.
func _pose() -> void:
	if joints.is_empty():
		return
	# armando ou descarregando, o corpo larga o jeito de andar
	MageGaits.apply(self, walk * (1.0 - 0.85 * maxf(_wind, _hit)))
	if tall:
		MageGaits.show_off(self)
	_pose_dash()
	_pose_cast()
	_pose_skill()

	var root: Node3D = joints.root
	root.position.z -= _kick
	turn("spine", Vector3(-95.0 * _kick, 0, 0))
	turn("hat_t1", Vector3(150.0 * _kick, 0, 0))
	turn("hat_t2", Vector3(210.0 * _kick, 0, 0))
	turn("cape", Vector3(110.0 * absf(_kick), 0, 0))
	if kind == VELHO:
		# o tranco levanta o chapéu do velho
		(joints.hat as Node3D).position.y = MageOutfits.ELDER_HAT_Y + maxf(0.0, _kick) * 1.1
	root.scale = Vector3(1.0 - 0.6 * _squash, 1.0 + _squash, 1.0 - 0.6 * _squash)

	_place_hands()
	_light_up()


## Dash: agacha, inclina para a frente, mãos, capa e chapéu ficam para trás.
func _pose_dash() -> void:
	var d := _dash_pose
	if d < 0.001:
		return
	(joints.root as Node3D).position.y -= 0.05 * d
	(joints.boot_l as Node3D).position.z = lerpf((joints.boot_l as Node3D).position.z, -0.1, d)
	(joints.boot_r as Node3D).position.z = lerpf((joints.boot_r as Node3D).position.z, 0.2, d)
	turn("waist", Vector3(22.0 * d, 0, 0))
	turn("spine", Vector3(12.0 * d, 0, 0))
	turn("head", Vector3(-20.0 * d, 0, 0))
	turn("cape", Vector3(45.0 * d, 0, 0))
	turn("cape2", Vector3(20.0 * d, 0, 0))
	turn("hat_t1", Vector3(-14.0 * d, 0, 0))
	turn("hat_t2", Vector3(-22.0 * d, 0, 0))
	for hand: int in hands:
		_reach(hand, Vector3(0.3, 0.55, -0.06), Vector3(-34, 0, 0), d)


func _pose_cast() -> void:
	var c := _cast
	if c < 0.001:
		return
	var s: Dictionary = STRIKES[kind]
	for hand: int in hands:
		if _cast_hand == 0 or hand == _cast_hand:
			var tilt: Vector3 = s.tilt
			if kind == RAIO:  # corta de um lado para o outro
				tilt.z = 34.0 * _cast_side
			_reach(hand, s.hand, tilt, c)
		else:  # a mão livre abre para trás e equilibra
			_reach(hand, Vector3(0.36, 0.7, -0.14), Vector3.ZERO, c)
	(joints.root as Node3D).position.z += float(s.lunge) * c
	turn("waist", Vector3(float(s.lean) * 0.5 * c, 0, 0))
	turn("spine", Vector3(float(s.lean) * 0.5 * c, float(s.twist) * _cast_side * c, 0))
	turn("head", Vector3(-float(s.lean) * 0.5 * c, -float(s.twist) * _cast_side * c, 0))
	turn("cape", Vector3(24.0 * c, 0, 0))
	match kind:
		TORMENTA:  # um giro inteiro lança o disco
			var t := clampf(_cast_t / CAST_TIME, 0.0, 1.0)
			(joints.root as Node3D).rotation.y += TAU * (1.0 - pow(1.0 - t, 3.0))
		FOGO:
			(joints.root as Node3D).position.y -= 0.05 * c
		VAPOR:
			(joints.root as Node3D).position.x += 0.02 * sin(time * 60.0) * c


func _pose_skill() -> void:
	var a := _wind
	var b := _hit
	if a < 0.001 and b < 0.001:
		return
	var root: Node3D = joints.root
	var shiver := sin(time * 55.0)
	var lift := 0.0
	match _gesture:
		Gesture.SLAM:
			lift = 0.34 * a
			turn("waist", Vector3(-10.0 * a + 20.0 * b, 0, 0))
			turn("spine", Vector3(-16.0 * a + 24.0 * b, 0, 0))
			turn("head", Vector3(-12.0 * a - 14.0 * b, 0, 0))
			turn("cape", Vector3(20.0 * a + 70.0 * b, 0, 0))
			root.position.y -= 0.06 * b
			for hand: int in hands:
				_reach(hand, Vector3(0.14, 1.12, -0.04), Vector3(-30, 0, 0), a)
				_reach(hand, Vector3(0.14, 0.5, 0.42), Vector3(6, 0, 0), b)
		Gesture.THRUST:
			root.position.z += -0.12 * a + 0.16 * b
			root.position.x += 0.02 * shiver * b
			turn("waist", Vector3(-6.0 * a + 14.0 * b, 0, 0))
			turn("spine", Vector3(-10.0 * a + 12.0 * b, -34.0 * a, 0))
			turn("head", Vector3(-12.0 * b, 30.0 * a, 0))
			turn("cape", Vector3(60.0 * b, 0, 0))
			for hand: int in hands:
				_reach(hand, Vector3(0.3, 0.66, -0.2), Vector3(24, 0, 0), a)
				_reach(hand, Vector3(0.12, 0.76, 0.52), Vector3(68, 0, 0), b)
		Gesture.CALL:
			lift = (0.17 + 0.02 * sin(time * 18.0)) * b
			root.position.y -= 0.1 * a
			root.position.x += 0.015 * shiver * b
			turn("waist", Vector3(16.0 * a - 6.0 * b, 0, 0))
			turn("spine", Vector3(20.0 * a - 12.0 * b, 0, 0))
			turn("head", Vector3(6.0 * a - 18.0 * b, 0, 0))
			turn("cape", Vector3(40.0 * b + 6.0 * shiver * b, 0, 0))
			for hand: int in hands:
				_reach(hand, Vector3(0.24, 0.4, 0.24), Vector3(26, 0, 0), a)
				_reach(hand, Vector3(0.28, 1.0, 0.04), Vector3(-6, 0, 16), b)
	root.position.y += lift
	(joints.boot_l as Node3D).position.y += lift
	(joints.boot_r as Node3D).position.y += lift


## Leva uma mão e o cajado dela até `pos` e `tilt` (dados para a mão
## esquerda; a direita espelha). `amount` vai de 0 a 1.
func _reach(hand: int, pos: Vector3, tilt: Vector3, amount: float) -> void:
	hands[hand] = (hands[hand] as Vector3).lerp(Vector3(pos.x * hand, pos.y, pos.z), amount)
	tilts[hand] = (tilts[hand] as Vector3).lerp(Vector3(tilt.x, tilt.y * hand, -tilt.z * hand), amount)


## Cajados nas mãos e braços apontando para elas (esticam um pouco).
func _place_hands() -> void:
	var chain := (joints.waist as Node3D).transform * (joints.spine as Node3D).transform
	var to_spine := chain.affine_inverse()
	for hand: int in hands:
		var staff: Node3D = joints.get("staff" if hand < 0 else "staff_l")
		if staff:
			staff.position = hands[hand]
			staff.rotation_degrees = tilts[hand]
		var arm: Node3D = joints["arm_r" if hand < 0 else "arm_l"]
		var reach: Vector3 = to_spine * (hands[hand] as Vector3) - arm.position
		if reach.length() < 0.01:
			continue
		var dir := reach.normalized()
		# Quaternion(a, b) não aceita vetores opostos (braço reto para cima)
		arm.quaternion = Quaternion(Vector3.DOWN, dir) if dir.y < 0.999 else Quaternion(Vector3.RIGHT, PI)
		arm.scale = Vector3(1.0, clampf(reach.length() / ARM, 0.6, 1.5), 1.0)
		_hang(hand, arm.position + reach, chain)


## O que pende da mão (lanterna, manga comprida) fica em pé, não importa o braço, e vai
## ficando para trás quando ele anda. A manga vira para onde o braço aponta.
func _hang(hand: int, at: Vector3, chain: Transform3D) -> void:
	var out := chain.basis * (at - (joints["arm_r" if hand < 0 else "arm_l"] as Node3D).position)
	var drag := Basis(Vector3.RIGHT, 0.45 * walk + 0.7 * _dash_pose + 0.05 * sin(time * 2.0 + hand))
	for id: String in (["lantern", "sleeve_l"] if hand > 0 else ["sleeve_r"]):
		var n: Node3D = joints.get(id)
		if n:
			n.position = at
			n.basis = chain.basis.inverse() * drag
			if id != "lantern":
				# na telinha as mangas abrem para os lados, com a boca virada para quem olha
				n.basis *= Basis(Vector3.BACK, 0.22 + 0.34 * hand) * Basis(Vector3.UP, 0.5 * hand) if tall else Basis(Vector3.UP, atan2(out.x, out.z))


## Cristais acendem no dash (dica da invulnerabilidade) e ao conjurar.
func _light_up() -> void:
	for hand: int in _staffs:
		var boost := 5.0 * _cast if hand == _cast_hand or _cast_hand == 0 else 0.0
		var power := 2.5 * _dash_pose + boost + 3.0 * _wind + 5.0 * _hit
		(_staffs[hand].mat as ShaderMaterial).set_shader_parameter("emission_energy",
				(2.4 + 0.7 * sin(time * 3.0 + hand) + power) * (GEM if tall else 1.0))
		if _staffs[hand].light:
			(_staffs[hand].light as OmniLight3D).light_energy = 0.45 + 0.35 * power
	# as chamas da roupa crescem ao conjurar e deitam com o vento
	var fuel := 1.0 + 0.3 * _cast + 0.2 * _wind + 0.45 * _hit
	for f in flames:
		f.set_shader_parameter("power", fuel)
		f.set_shader_parameter("lean", _breeze)
	# olhos: piscam de vez em quando e arregalam ao conjurar
	var open := 0.15 if fmod(time, 4.3) > 4.15 else 1.0
	open = maxf(open, 1.0 + 0.6 * maxf(_cast, maxf(_wind, _hit))) if _cast + _wind + _hit > 0.05 else open
	for e in eyes:
		e.scale.y = open


## Soma uma rotação (graus) à junta, se este personagem tiver essa junta.
func turn(id: String, degrees: Vector3) -> void:
	var n: Node3D = joints.get(id)
	if n:
		n.rotation_degrees += degrees


# ---------------------------------------------------------------- construção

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
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = inv * mi.global_transform
		copy_root.add_child(copy)
	return copy_root


func rebuild() -> void:
	_queued = false
	MageTracks.leave(self)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	joints.clear()
	_mats.clear()
	eyes.clear()
	_staffs.clear()
	flames.clear()
	sway = 0.0
	rune = null
	halo = null
	light_cap = LIGHT_CAP
	match elements.size():
		0: kind = VELHO
		1: kind = elements[0]
		_: kind = Elements.fusion_of(elements[0], elements[1])
	MageOutfits.build(self, _look())
	if tall:
		_stretch()
	# o gesto no meio podia ser do cajado que saiu
	_cast_t = -1.0
	_cast = 0.0
	_cast_hand = -1
	_gesture = Gesture.NONE
	_wind = 0.0
	_hit = 0.0
	# todos os materiais das peças, para o brilho de "dash pronto"
	_all_mats.clear()
	for n in find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m and m.shader == TOON and not _all_mats.has(m):
			_all_mats.append(m)
	# brilho de "dash pronto" na cor do elemento
	var glow := Color(0.36, 0.78, 1.0) if elements.is_empty() else Elements.color(elements[0])
	for m in _all_mats:
		m.set_shader_parameter("glow_color", glow)
	_shown_glow = 0.0
	_pose()


## Alonga o corpo montado: a cintura sobe, a saia e as pernas esticam até o chão.
func _stretch() -> void:
	var waist: Node3D = joints.waist
	waist.position.y += LEGS
	var long := 1.0 + LEGS / WAIST_Y
	for n: Node3D in waist.get_children():
		if n != joints.spine:
			n.scale.y *= long
			n.position.y *= long
	for id: String in ["boot_l", "boot_r"]:
		for n: Node3D in (joints[id] as Node3D).get_children():
			if n.position.y > 0.12:
				n.scale.y *= 1.35
				n.position.y *= 1.35
	(joints.cape as Node3D).scale = Vector3(0.9, 1.1, 1.0)
	for id: String in ["wing_l", "wing_r"]:  # as asas têm de caber na imagem
		if joints.has(id):
			(joints[id] as Node3D).scale = Vector3.ONE * 0.84
	if halo:  # as pedras que giram descem para a altura das mãos e viram lascas
		halo.scale = Vector3.ONE * 1.25
		for n: Node3D in halo.get_children():
			n.scale *= Vector3(0.4, 0.75, 0.4)
	(joints.head as Node3D).scale = Vector3.ONE * HEAD
	for hand: int in _staffs:
		var body := (joints["staff" if hand < 0 else "staff_l"] as Node3D).get_child(0) as Node3D
		body.scale *= HEAD
		body.position.y -= LEGS


func _queue_rebuild() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	rebuild.call_deferred()


## Cores em uso: as do Inspector (sem elemento) ou as dos elementos. Na fusão
## a roupa é dividida: a = primeiro elemento, b = segundo, barras na cor dela.
func _look() -> Dictionary:
	if elements.is_empty():
		return {hat = hat_color, hat2 = hat_color, band = band_color, tunic = tunic_color, sleeve2 = tunic_color,
				robe = robe_color, robe2 = robe_color, trim = trim_color, eye = eye_color, gem = gem_color, gem2 = gem_color}
	var a: Dictionary = Elements.ROBES[elements[0]]
	var b: Dictionary = Elements.ROBES[elements[-1]]
	var dual := elements.size() > 1
	return {hat = a.hat, hat2 = b.hat, band = b.band, tunic = a.tunic, sleeve2 = b.tunic,
			robe = b.robe, robe2 = a.robe,
			trim = Elements.color(kind) if dual else a.trim,
			eye = Elements.color(kind, "core") if dual else a.eye,
			gem = Elements.color(elements[0]), gem2 = Elements.color(elements[-1])}


## Registra o cajado da mão `hand` (chamado pelo MageOutfits).
func add_staff(hand: int, crystal: Node3D, mat: ShaderMaterial, light: OmniLight3D) -> void:
	_staffs[hand] = {crystal = crystal, mat = mat, light = light}


func flat_mat(col: Color) -> ShaderMaterial:
	var key := col.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = TOON
		m.set_shader_parameter("albedo", col)
		m.set_shader_parameter("light_cap", light_cap)
		_mats[key] = m
	return _mats[key]


func glow_mat(col: Color, energy: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("light_cap", light_cap)
	m.set_shader_parameter("emission_color", col)
	m.set_shader_parameter("emission_energy", energy)
	return m


## Uma peça. `glow` > 0 faz a peça brilhar.
func part(parent: Node3D, mesh: Mesh, col: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = glow_mat(col, glow) if glow > 0.0 else flat_mat(col)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func joint(parent: Node3D, id: String, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = pos
	parent.add_child(n)
	joints[id] = n
	return n


static func cyl(top: float, bottom: float, h: float, seg := 14) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


static func sph(r: float, seg := 14) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(2, seg / 2)
	return m


static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 16
	m.ring_segments = 6
	return m
