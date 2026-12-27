@tool
extends RefCounted
## O jeito de andar (e de ficar parado) de cada mago. Só o visual muda: todos
## andam na mesma velocidade de antes.
##
##  - Velho Errante: MANCA, apoiado no cajado como bengala.
##  - Tempestuoso: CORRE inclinado, braços e cajado para trás.
##  - Piromante: PISA FORTE, balançando os ombros, brasas a cada passo.
##  - Criomante: PATINA, deslizando de um lado para o outro sem mover os pés.
##  - Plasma: anda POSSUÍDO, aos trancos, arrastando os cajados no chão.
##  - Fogo Verdadeiro: anda em PROCISSÃO, solene, com os cajados como velas.
##  - Tormenta: VOA em cima de um ciclone.
##
## apply() escreve a pose inteira a cada quadro; `w` é quanto está andando.

const Sfx := preload("res://systems/audio/sfx.gd")

## Distância andada num ciclo completo (2 passos).
const STRIDE := {
	MageModel.VELHO: 1.35, MageModel.RAIO: 1.7, MageModel.FOGO: 1.6, MageModel.GELO: 3.4,
	MageModel.PLASMA: 1.5, MageModel.VAPOR: 1.7, MageModel.TORMENTA: 4.0,
}


static func apply(m: MageModel, w: float) -> void:
	var j := m.joints
	for id: String in ["root", "waist", "spine", "head", "hat", "hat_t1", "hat_t2", "cape", "cape2"]:
		(j[id] as Node3D).rotation = Vector3.ZERO
	(j.root as Node3D).position = Vector3.ZERO
	for s: int in [1, -1]:
		_boot(m, s, 0.0, 0.0)
		_hand(m, s, Vector3(0.24, 0.55, 0.25), Vector3.ZERO)
	match m.kind:
		MageModel.RAIO: _run(m, w)
		MageModel.FOGO: _stomp(m, w)
		MageModel.GELO: _skate(m, w)
		MageModel.PLASMA: _possessed(m, w)
		MageModel.VAPOR: _procession(m, w)
		MageModel.TORMENTA: _fly(m, w)
		_: _limp(m, w)


# ---------------------------------------------------------------- os sete

static func _limp(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var s := sin(m.phase)
	var c := cos(m.phase)
	var bad := smoothstep(-0.2, 0.9, s)     # peso na perna ruim (esquerda)
	var breath := sin(m.time * 1.8)
	var root: Node3D = m.joints.root
	root.position = Vector3(0.05 * bad * w, -0.09 * bad * w + 0.04 * maxf(0.0, -s) * w + 0.006 * breath * idle, 0)
	m.turn("root", Vector3(0, 0, -13.0 * bad * w))
	# a perna boa dá o passo; a ruim vem arrastada, torta
	_boot(m, -1, 0.17 * c * w, 0.09 * maxf(0.0, s) * w)
	_boot(m, 1, -0.11 * c * w, 0.0)
	(m.joints.boot_l as Node3D).rotation_degrees.y = 38.0
	m.turn("waist", Vector3(8.0 + 6.0 * w, 0, 0))
	m.turn("spine", Vector3(12.0 + 9.0 * bad * w + 1.5 * breath * idle, 6.0 * c * w, 0))
	m.turn("head", Vector3(-15.0 - 7.0 * bad * w + 1.5 * breath * idle, -6.0 * c * w, 7.0 * bad * w))
	(m.joints.beard as Node3D).rotation_degrees = Vector3(-14.0 - 16.0 * bad * w + 3.0 * breath * idle, 0, 8.0 * c * w)
	# bengala: finca à frente quando o peso cai na perna ruim, levanta e avança
	_hand(m, -1, Vector3(0.24, 0.55 + 0.13 * maxf(0.0, -s) * w + 0.02 * bad * w, 0.3 - 0.14 * c * w),
			Vector3(-4.0 + 13.0 * c * w, 0, 0))
	_hand(m, 1, Vector3(0.27, 0.42, 0.06 - 0.1 * c * w), Vector3.ZERO)
	m.turn("hat", Vector3(-15.0, 0, 5.0 * bad * w))
	m.turn("hat_t1", Vector3(-26.0 + 12.0 * bad * w + 4.0 * breath * idle, 0, 14.0))
	m.turn("hat_t2", Vector3(-38.0 + 20.0 * bad * w + 6.0 * sin(m.time * 1.8 - 0.8) * idle, 0, 20.0))


static func _run(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var s := sin(m.phase)
	var c := cos(m.phase)
	var root: Node3D = m.joints.root
	# parado não sossega: fica quicando na ponta dos pés
	var hop := absf(sin(m.time * 7.0)) * idle
	root.position.y = 0.09 * absf(s) * w + 0.035 * hop
	_boot(m, 1, 0.3 * s * w - 0.06 * w, 0.17 * maxf(0.0, c) * w + 0.02 * hop)
	_boot(m, -1, -0.3 * s * w - 0.06 * w, 0.17 * maxf(0.0, -c) * w + 0.02 * hop)
	m.turn("waist", Vector3(20.0 * w, 9.0 * s * w, 0))
	m.turn("spine", Vector3(20.0 * w + 4.0 * idle, -20.0 * s * w, 0))
	m.turn("head", Vector3(-30.0 * w, 11.0 * s * w, 0))
	_hand(m, -1, Vector3(0.24, 0.55, 0.22).lerp(Vector3(0.36, 0.58 + 0.03 * s, -0.22), w), Vector3(6.0 * idle - 74.0 * w, 0, 12.0 * w))
	_hand(m, 1, Vector3(0.26, 0.5, 0.16).lerp(Vector3(0.36, 0.56 - 0.03 * s, -0.24), w), Vector3.ZERO)
	var flap := sin(m.time * 19.0)
	m.turn("hat_t1", Vector3(-26.0 - 26.0 * w + 4.0 * flap * w, 0, 0))
	m.turn("hat_t2", Vector3(-14.0 - 14.0 * w + 8.0 * flap * w + 4.0 * hop, 0, 0))
	m.turn("cape", Vector3(16.0 + 52.0 * w, 6.0 * flap * w, 0))
	m.turn("cape2", Vector3(8.0 + 14.0 * w - 20.0 * sin(m.time * 19.0 - 1.2) * w + 5.0 * sin(m.time * 3.0) * idle, 0, 0))


static func _stomp(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var s := sin(m.phase)
	var c := cos(m.phase)
	var breath := sin(m.time * 2.6)
	var root: Node3D = m.joints.root
	# sobe devagar e desaba: o pé bate no chão e o corpo afunda
	root.position.y = 0.12 * pow(absf(s), 0.55) * w - 0.05 * w + 0.012 * breath * idle
	root.position.x = 0.05 * s * w
	m.turn("root", Vector3(0, 0, -11.0 * s * w))
	_boot(m, 1, 0.17 * c * w, 0.17 * maxf(0.0, -s) * w, 0.13)
	_boot(m, -1, -0.17 * c * w, 0.17 * maxf(0.0, s) * w, 0.13)
	m.turn("spine", Vector3(5.0 * w - 3.0 * breath * idle, 21.0 * c * w, 0))
	m.turn("head", Vector3(5.0 * w + 2.0 * breath * idle, -19.0 * c * w, 7.0 * s * w))
	_hand(m, -1, Vector3(0.34, 0.58 + 0.06 * absf(s) * w, 0.2 + 0.15 * c * w), Vector3(10.0 * c * w, 0, 8.0))
	_hand(m, 1, Vector3(0.38, 0.44, 0.08 - 0.22 * c * w), Vector3.ZERO)
	# a chama da cabeça lambe para trás e tremula
	m.turn("hat_t1", Vector3(-8.0 - 26.0 * w + 9.0 * sin(m.time * 13.0), 0, 9.0 * sin(m.time * 9.0)))
	m.turn("hat_t2", Vector3(-6.0 - 24.0 * w + 16.0 * sin(m.time * 13.0 - 1.0), 0, 15.0 * sin(m.time * 9.0 - 1.0)))
	m.turn("cape", Vector3(12.0 + 20.0 * w + 9.0 * absf(s) * w, 0, 0))
	m.turn("cape2", Vector3(6.0 + 12.0 * w, 0, 0))


static func _skate(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var s := sin(m.phase)
	var c := cos(m.phase)
	var slow := sin(m.time * 1.3)
	var root: Node3D = m.joints.root
	root.position = Vector3(0.14 * s * w, 0.02 + 0.018 * slow * idle, 0)
	m.turn("root", Vector3(0, 20.0 * c * w, -13.0 * s * w))
	m.turn("waist", Vector3(9.0 * w, 0, 0))
	m.turn("spine", Vector3(-4.0 * idle + 5.0 * w, 5.0 * slow * idle, 7.0 * s * w))
	m.turn("head", Vector3(-6.0 - 5.0 * w, -15.0 * c * w, 7.0 * s * w))
	# braços abertos equilibrando
	_hand(m, -1, Vector3(0.25, 0.57, 0.22).lerp(Vector3(0.38, 0.62 + 0.07 * s, 0.1), w), Vector3(-8.0 * w, 0, 14.0 * w))
	_hand(m, 1, Vector3(0.2, 0.5, 0.2).lerp(Vector3(0.44, 0.64 - 0.07 * s, -0.04), w), Vector3.ZERO)
	m.turn("cape", Vector3(8.0 + 32.0 * w + 3.0 * slow, 0, 12.0 * c * w))
	m.turn("cape2", Vector3(4.0 + 14.0 * w - 4.0 * sin(m.time * 1.3 - 0.9), 0, 12.0 * c * w))


static func _possessed(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	# o corpo só muda de pose de vez em quando, como boneco em quadro a quadro
	var tick := floorf(m.time * 11.0)
	var p := floorf(m.phase / (PI / 4.0)) * (PI / 4.0) + 0.3
	var s := sin(p)
	var c := cos(p)
	var spasm := 1.0 if _noise(tick, 1.0) > 0.45 else 0.0
	var root: Node3D = m.joints.root
	root.position = Vector3(0.05 * _noise(tick, 2.0) * (0.35 + 0.65 * w), 0.06 * absf(s) * w - 0.03, 0)
	m.turn("root", Vector3(0, 9.0 * _noise(tick, 3.0) * w, 12.0 * s * w))
	_boot(m, 1, 0.24 * s * w, 0.13 * maxf(0.0, c) * w)
	_boot(m, -1, -0.13 * s * w - 0.05, 0.0)
	(m.joints.boot_r as Node3D).rotation_degrees.y = -48.0
	# peito puxado para a frente, como se o reator arrastasse o resto
	m.turn("waist", Vector3(-14.0 * w, 0, 0))
	m.turn("spine", Vector3(-12.0 + 30.0 * w * maxf(0.0, s) + 7.0 * _noise(tick, 4.0), 14.0 * c * w, 0))
	# a cabeça pende para o lado e estala
	m.turn("head", Vector3(10.0, 0, 26.0 - 48.0 * spasm + 5.0 * _noise(tick, 5.0)))
	for s2: int in [1, -1]:
		_hand(m, s2, Vector3(0.26, 0.46, 0.2).lerp(Vector3(0.32, 0.36, -0.14), w),
				Vector3(14.0 * idle - 112.0 * w, 0, (6.0 + 14.0 * w) + 4.0 * _noise(tick, 6.0 + s2)))
	m.turn("hat_t1", Vector3(-68.0 + 8.0 * _noise(tick, 8.0), 0, 0))
	m.turn("hat_t2", Vector3(-46.0 + 14.0 * s * w, 0, 10.0 * _noise(tick, 9.0)))
	(m.joints.ring as Node3D).rotation = Vector3(0.35 * sin(m.time * 2.0), m.time * 5.0, 0.25)


static func _procession(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var s := sin(m.phase)
	var c := cos(m.phase)
	var breath := sin(m.time * 1.5)
	var root: Node3D = m.joints.root
	# passo comprido e solene: sobe devagar, para um instante e assenta
	root.position = Vector3(0.03 * s * w, 0.035 * absf(s) * w + 0.012 * breath * idle, 0)
	m.turn("root", Vector3(0, 0, -3.5 * s * w))
	_boot(m, 1, 0.15 * c * w, 0.05 * maxf(0.0, -s) * w)
	_boot(m, -1, -0.15 * c * w, 0.05 * maxf(0.0, s) * w)
	m.turn("waist", Vector3(5.0 * w, 5.0 * c * w, 0))
	m.turn("spine", Vector3(-3.0 * w + 1.5 * breath * idle, -7.0 * c * w, 2.0 * s * w))
	m.turn("head", Vector3(4.0 * w + 2.0 * breath * idle, 2.0 * c * w, 0))
	# os cajados vão em pé como velas, e batem no chão um de cada vez
	for side: int in [1, -1]:
		var tap := maxf(0.0, s * side) * w
		_hand(m, side, Vector3(0.27, 0.57 + 0.07 * tap + 0.01 * breath * idle, 0.24 + 0.05 * tap), Vector3(3.0 * tap, 0, 3.0))
	# a chama da cabeça treme, deita com o vento da caminhada e cresce ao atacar
	var fury := smoothstep(0.0, 0.5, m.awake)
	var flick := sin(m.time * 13.0) * 0.6 + sin(m.time * 21.0 + 1.3) * 0.4
	m.turn("hat_t1", Vector3(-24.0 * w - 5.0 + 4.0 * flick, 0, 7.0 * sin(m.time * 5.0)))
	m.turn("hat_t2", Vector3(-30.0 * w - 6.0 + 7.0 * flick, 0, 15.0 * sin(m.time * 7.0 + 0.8)))
	var high := 1.0 + 0.09 * flick + 0.3 * fury
	(m.joints.hat_t1 as Node3D).scale = Vector3(1.0 + 0.12 * fury, high, 1.0 + 0.12 * fury)
	(m.joints.hat_t2 as Node3D).scale = Vector3(1.0, high, 1.0)
	m.turn("cape", Vector3(10.0 * w + 2.0 * breath, 0, 0))
	m.turn("cape2", Vector3(12.0 * w, 0, 4.0 * s * w))


static func _fly(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var s := sin(m.phase)
	var hover := sin(m.time * 2.3)
	var flap := sin(m.time * 11.0)
	var root: Node3D = m.joints.root
	root.position = Vector3(0.07 * s * w, 0.27 + 0.05 * hover + 0.05 * w, 0)
	m.turn("root", Vector3(0, 0, -9.0 * s * w))
	m.turn("waist", Vector3(26.0 * w, 0, 0))
	m.turn("spine", Vector3(14.0 * w + 2.0 * hover, 0, 0))
	m.turn("head", Vector3(-32.0 * w, 0, 5.0 * s * w))
	# braços abertos como asas
	for s2: int in [1, -1]:
		_hand(m, s2, Vector3(0.36, 0.6 + 0.03 * sin(m.time * 2.3 + s2), 0.14).lerp(Vector3(0.44, 0.66, -0.06), w),
				Vector3(-42.0 * w, 0, 14.0 + 12.0 * w))
	m.turn("hat_t1", Vector3(-62.0 + 5.0 * flap * w, 0, 0))
	m.turn("hat_t2", Vector3(-20.0 - 9.0 * flap * w, 0, 0))
	m.turn("cape", Vector3(18.0 + 34.0 * w + 6.0 * flap * w + 5.0 * hover * idle, 0, 0))
	m.turn("cape2", Vector3(8.0 + 6.0 * w - 16.0 * sin(m.time * 11.0 - 1.1) * w - 7.0 * sin(m.time * 2.3 - 1.0) * idle, 0, 0))
	# o ciclone gira torto e fica um pouco para trás ao voar
	var cyclone: Node3D = m.joints.cyclone
	for k in cyclone.get_child_count():
		var ring := cyclone.get_child(k) as Node3D
		ring.rotation.y = -m.time * (15.0 - 2.0 * k)
		ring.position.x = 0.03 * sin(m.time * 7.0 + k)
		ring.position.z = -0.045 * (3 - k) * w


# ---------------------------------------------------------------- passos

## O que cada passo levanta do chão. `side`: 1 = esquerdo, -1 = direito.
static func footstep(m: MageModel, side: int) -> void:
	var world := m.get_parent().get_parent()
	var pos := m.global_position + m.global_basis * Vector3(0.1 * side, 0.05, 0.0)
	var dust := [Color("a07a5a"), Color("7a5a44"), Color("5a4234", 0.0)]
	if m.kind == MageModel.VELHO:  # a bengala de um lado, o pé arrastado do outro
		Sfx.play(&"passos/velho_arrasto" if side > 0 else &"passos/velho_bengala")
	else:
		Sfx.play(StringName("passos/" + m.kind))
	match m.kind:
		MageModel.FOGO:
			_kick_up(world, pos, dust, 7, 0.13, 1.7, ElementFx.Shape.DOT, 0.7)
			_kick_up(world, pos, [Color("ffe9a0"), Color("ff6a22"), Color("a5140c", 0.0)], 7, 0.08, 2.4, ElementFx.Shape.DOT, 1.8)
		MageModel.RAIO:
			_kick_up(world, pos, [Color("fffbd0"), Color("ffd83a"), Color("8a5cf0", 0.0)], 5, 0.06, 2.2, ElementFx.Shape.DOT, 1.8)
		MageModel.GELO:
			_kick_up(world, pos + m.global_basis * Vector3(0.15 * side, 0, -0.1), [Color.WHITE, Color("9fe0ff"), Color("6fd0ff", 0.0)],
					8, 0.09, 1.5, ElementFx.Shape.DIAMOND, 1.2)
		MageModel.PLASMA:
			# os cristais raspam no chão
			_kick_up(world, ElementFx.on_floor(m.staff_tip(side)) + Vector3.UP * 0.05,
					[Color("fff0e0"), Color("ff7a3c"), Color("a81e8c", 0.0)], 6, 0.07, 1.8, ElementFx.Shape.DOT, 1.8)
		MageModel.VAPOR:
			# um pé deixa geada, o outro deixa brasa
			if side > 0:
				_kick_up(world, pos, [Color.WHITE, Color("9fe0ff"), Color("5f9dff", 0.0)], 7, 0.09, 1.4, ElementFx.Shape.DIAMOND, 1.3)
			else:
				_kick_up(world, pos, [Color("ffe9a0"), Color("ff8a2a"), Color("2f6bff", 0.0)], 7, 0.08, 1.8, ElementFx.Shape.DOT, 1.8)
		MageModel.TORMENTA:
			_kick_up(world, pos, [Color("eafffb"), Color("4ae0c8"), Color("145a86", 0.0)], 8, 0.08, 1.6, ElementFx.Shape.DIAMOND, 1.2)
		_:
			# a batida da bengala e o pé arrastado
			_kick_up(world, pos if side > 0 else ElementFx.on_floor(m.global_position + m.global_basis * Vector3(-0.24, 0, 0.3)),
					dust, 4, 0.1, 0.9, ElementFx.Shape.DOT, 0.7)


static func _kick_up(world: Node, pos: Vector3, colors: Array, amount: int, size: float, speed: float, shape: int, energy: float) -> void:
	var p := ElementFx.particles(colors, amount, 0.35, size, shape, energy)
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -5.0, 0)
	ElementFx.shrink(p, 1.0, 0.2)
	ElementFx.puff(world, pos, p)


# ---------------------------------------------------------------- peças

static func _boot(m: MageModel, side: int, z: float, y: float, x := 0.085) -> void:
	var boot: Node3D = m.joints["boot_l" if side > 0 else "boot_r"]
	# 0,14 à frente quando o manto cobre os pés; pernas de fora ficam no meio
	var base := 0.03 if m.kind == MageModel.RAIO or m.kind == MageModel.PLASMA else 0.14
	boot.position = Vector3(x * side, y, base + z)


## Mão e cajado de um lado (valores da esquerda; a direita espelha).
static func _hand(m: MageModel, side: int, pos: Vector3, tilt: Vector3) -> void:
	m.hands[side] = Vector3(pos.x * side, pos.y, pos.z)
	m.tilts[side] = Vector3(tilt.x, tilt.y * side, -tilt.z * side)


## Número "aleatório" fixo de -1 a 1 para cada instante.
static func _noise(tick: float, salt: float) -> float:
	return fposmod(sin(tick * 12.9898 + salt * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
