@tool
extends RefCounted
## O jeito de andar (e de ficar parado) de cada mago. Só o visual muda: todos
## andam na mesma velocidade de antes.
##
##  - Velho Errante: MANCA, apoiado no cajado como bengala.
##  - Tempestuoso: CORRE inclinado, braços e cajado para trás.
##  - Piromante: PISA FORTE, balançando os ombros, brasas a cada passo.
##  - Criomante: ESQUIA, costurando de leve de um lado para o outro, sem dar passo nenhum.
##  - Plasma: anda POSSUÍDO, aos trancos, arrastando os cajados no chão.
##  - Fogo Verdadeiro: anda em PROCISSÃO, solene, com os cajados como velas.
##  - Tormenta: VOA em cima de um ciclone.
##
## apply() escreve a pose inteira a cada quadro; `w` é quanto está andando. O que cada
## um deixa no chão (pegadas, gelo, faíscas) está em mage_tracks.gd.

## Distância andada num ciclo completo (2 passos).
const STRIDE := {
	MageModel.VELHO: 1.35, MageModel.RAIO: 1.7, MageModel.FOGO: 1.6, MageModel.GELO: 4.6,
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
		MageModel.GELO: _glide(m, w)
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
	_boot(m, -1, -0.17 * c * w, 0.09 * maxf(0.0, s) * w)
	_boot(m, 1, 0.11 * c * w, 0.0)
	(m.joints.boot_l as Node3D).rotation_degrees.y = 38.0
	m.turn("waist", Vector3(8.0 + 6.0 * w, 0, 0))
	m.turn("spine", Vector3(12.0 + 9.0 * bad * w + 1.5 * breath * idle, 6.0 * c * w, 0))
	m.turn("head", Vector3(-15.0 - 7.0 * bad * w + 1.5 * breath * idle, -6.0 * c * w, 7.0 * bad * w))
	(m.joints.beard as Node3D).rotation_degrees = Vector3(-14.0 - 16.0 * bad * w + 3.0 * breath * idle, 0, 8.0 * c * w)
	# bengala: finca à frente quando o peso cai na perna ruim, levanta e avança
	_hand(m, -1, Vector3(0.24, 0.55 + 0.13 * maxf(0.0, -s) * w + 0.02 * bad * w, 0.3 + 0.14 * c * w),
			Vector3(-4.0 - 13.0 * c * w, 0, 0))
	# a outra mão ergue a lanterna
	_hand(m, 1, Vector3(0.36, 0.9 + 0.015 * breath * idle - 0.05 * bad * w, 0.12 - 0.05 * c * w), Vector3.ZERO)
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
	m.turn("hat_t1", Vector3(-20.0 - 30.0 * w + 4.0 * flap * w, 0, 0))
	m.turn("hat_t2", Vector3(-8.0 - 18.0 * w + 8.0 * flap * w + 4.0 * hop, 0, 0))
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
	# o rabo balança devagar, uma junta atrás da outra, e chicoteia ao andar
	for k in 3:
		var bone: Node3D = m.joints["tail%d" % k]
		bone.rotation_degrees = Vector3([4.0, 0.0, 4.0][k] * sin(m.time * 2.1 - k) + 6.0 * w * absf(s),
				(20.0 + 3.0 * k) * sin(m.time * 1.7 - 0.8 * k) * idle + (26.0 * sin(m.phase - 0.9 * k)) * w, 0)


static func _glide(m: MageModel, w: float) -> void:
	var idle := 1.0 - w
	var slow := sin(m.time * 1.3)
	# duas curvas por ciclo: `side` = de que lado da linha ele está (1 = esquerda), `turn` =
	# para que lado está indo, `load` = o peso na lâmina, maior no meio da curva
	var side := sin(m.phase)
	var turn := cos(m.phase)
	var load := side * side
	var root: Node3D = m.joints.root
	m.sway = 0.13 * side * w
	# os pés vão para fora e o corpo deita para dentro da curva; o joelho dobra com o peso e
	# estica na troca de lado
	root.position = Vector3(m.sway, (0.02 if m.tall else 0.08) + 0.018 * slow * idle + (0.05 - 0.11 * load) * w, 0)
	m.turn("root", Vector3(0, 15.0 * turn * w, 12.0 * side * w))
	m.turn("waist", Vector3((8.0 + 13.0 * load) * w, 0, 0))
	# parado, ele se inclina para trás, de peito aberto; esquiando, para a frente, com os
	# ombros sempre virados para onde vai
	var back := 3.0 if m.tall else 17.0
	m.turn("spine", Vector3(-back * idle + 5.0 * w, 4.0 * slow * idle - 13.0 * turn * w, -5.0 * side * w))
	m.turn("head", Vector3(-4.0 - (8.0 + 10.0 * load) * w, -3.0 * turn * w, -6.0 * side * w))
	# esquis juntos, virados para a curva; o de dentro vai um pouco à frente
	for s: int in [1, -1]:
		_boot(m, s, (-0.05 - 0.13 * side * s) * w, 0.0, 0.06)
		var boot: Node3D = m.joints["boot_l" if s > 0 else "boot_r"]
		boot.position.x += m.sway
		boot.rotation_degrees.y = 15.0 * turn * w
	# o cajado é o bastão: finca à frente ao entrar na curva e fica para trás; a outra mão
	# abre e equilibra
	var low := 0.0 if m.tall else -0.12   # no jogo as mangas caem em diagonal
	var pole := sin(m.phase - 0.5)
	_hand(m, -1, Vector3(0.26 if m.tall else 0.21, 0.62 + low, 0.2).lerp(Vector3(0.36, 0.7 - 0.1 * maxf(0.0, pole), 0.12 + 0.17 * pole), w),
			Vector3((16.0 - 24.0 * pole) * w, 0, 3.0 + 9.0 * w))
	_hand(m, 1, Vector3(0.27, 0.66 + low + 0.015 * slow, 0.22).lerp(Vector3(0.45, 0.8 + 0.08 * side, 0.04 - 0.13 * pole), w), Vector3.ZERO)
	m.turn("cape", Vector3(1.0 + back * idle + 33.0 * w + 3.0 * slow, 0, -7.0 * side * w))
	m.turn("cape2", Vector3(2.0 + 12.0 * w - 4.0 * sin(m.time * 1.3 - 0.9), 0, -9.0 * sin(m.phase - 0.8) * w))
	# a cauda do vestido fica no caminho por onde ele passou, atrasada na curva
	(m.joints.train as Node3D).rotation_degrees = Vector3(-12.0 * w, 5.0 * slow * idle - 20.0 * cos(m.phase - 0.7) * w, 0)
	(m.joints.train2 as Node3D).rotation_degrees = Vector3(0, 6.0 * sin(m.time * 1.3 - 0.9) * idle - 16.0 * cos(m.phase - 1.5) * w, 0)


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
	m.turn("head", Vector3(8.0, 16.0 * spasm - 8.0, 14.0 - 24.0 * spasm + 5.0 * _noise(tick, 5.0)))
	for s2: int in [1, -1]:
		_hand(m, s2, Vector3(0.26, 0.46, 0.2).lerp(Vector3(0.32, 0.36, -0.14), w),
				Vector3(14.0 * idle - 112.0 * w, 0, (6.0 + 14.0 * w) + 4.0 * _noise(tick, 6.0 + s2)))
	# o capuz comprido cai para trás e estala junto com a cabeça
	m.turn("hat_t1", Vector3(-50.0 - 10.0 * w + 5.0 * _noise(tick, 8.0), 0, 6.0 + 5.0 * _noise(tick, 7.0)))
	m.turn("hat_t2", Vector3(-22.0 - 14.0 * w + 14.0 * s * w, 0, 14.0 + 10.0 * _noise(tick, 9.0)))
	(m.joints.ring as Node3D).rotation = Vector3(0.35 * sin(m.time * 2.0), m.time * 5.0, 0.25)
	(m.joints.ring2 as Node3D).rotation = Vector3(0.25 * sin(m.time * 1.6 + 1.0), -m.time * 3.6, -0.2)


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
	(m.joints.hat_t1 as Node3D).scale = Vector3(1.0 + 0.15 * fury, 1.0 + 0.06 * flick + 0.35 * fury, 1.0 + 0.15 * fury)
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
	m.turn("hat_t1", Vector3(-26.0 - 20.0 * w + 3.0 * flap * w, 0, 0))
	m.turn("hat_t2", Vector3(-14.0 - 14.0 * w - 7.0 * flap * w, 0, 0))
	# asas: planam devagar parado e batem ao voar; a ponta atrasa um pouco
	var beat := sin(m.time * lerpf(2.3, 7.5, w))
	var late := sin(m.time * lerpf(2.3, 7.5, w) - 0.9)
	for s3: int in [1, -1]:
		var tag := "l" if s3 > 0 else "r"
		(m.joints["wing_" + tag] as Node3D).rotation_degrees = Vector3(6.0 * w, 12.0 * w * s3, (4.0 + lerpf(7.0, 24.0, w) * beat) * s3)
		(m.joints["wing2_" + tag] as Node3D).rotation_degrees = Vector3(0, 16.0 * w * s3, (lerpf(6.0, 22.0, w) * late) * s3)
	m.turn("cape", Vector3(18.0 + 34.0 * w + 6.0 * flap * w + 5.0 * hover * idle, 0, 0))
	m.turn("cape2", Vector3(8.0 + 6.0 * w - 16.0 * sin(m.time * 11.0 - 1.1) * w - 7.0 * sin(m.time * 2.3 - 1.0) * idle, 0, 0))
	# o ciclone gira torto e fica um pouco para trás ao voar
	var cyclone: Node3D = m.joints.cyclone
	for k in cyclone.get_child_count():
		var ring := cyclone.get_child(k) as Node3D
		ring.rotation.y = -m.time * (15.0 - 2.0 * k)
		ring.position.x = 0.03 * sin(m.time * 7.0 + k)
		ring.position.z = -0.045 * (3 - k) * w


## Pose da telinha, por cima da de parado: mãos na altura do corpo comprido e, no
## Criomante, braços abertos e a cauda do vestido trazida para a frente.
static func show_off(m: MageModel) -> void:
	for side: int in [1, -1]:
		# um pouco para fora, para o cajado não tapar o rosto
		m.hands[side] += Vector3(0.06 * side, MageModel.LEGS * 0.7, -0.04)
		m.tilts[side] += Vector3(0, 0, -5.0 * side)
	if m.kind != MageModel.GELO:
		return
	var slow := sin(m.time * 1.3)
	_hand(m, -1, Vector3(0.25, 0.87 + 0.012 * slow, 0.16), Vector3(0, 0, 11.0))
	_hand(m, 1, Vector3(0.37, 0.94 - 0.012 * slow, 0.16), Vector3.ZERO)
	(m.joints.train as Node3D).rotation_degrees = Vector3(0, 2.5 * slow, 0)
	# um pé para fora da fenda
	(m.joints.boot_r as Node3D).position = Vector3(-0.12, 0, 0.05)
	(m.joints.boot_r as Node3D).rotation_degrees.y = -58.0
	(m.joints.boot_l as Node3D).position = Vector3(0.04, 0, -0.04)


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
