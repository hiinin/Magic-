@tool
extends RefCounted
## Monta o corpo de cada um dos sete magos. O jogo desenha 1 bloco em 24
## pixels, então o que conta é a silhueta: cabeça, ombros, costas e barra.
##
##  - Velho Errante (sem elemento): chapelão, barba, corcunda e mochila.
##  - Tempestuoso: sem chapéu, cabelo espetado, manto curto e cachecol.
##  - Piromante: largo, elmo de chifres com a cabeça em chamas.
##  - Criomante: alto e fino, coroa de gelo e vestido até o chão.
##  - Plasma, o Possuído: capuz caído, um olho só, reator no peito, trapos.
##  - Fogo Verdadeiro, o Portador: uma chama azul numa coroa de gelo no lugar da
##    cabeça, hábito que congelou na barra, um ombro de gelo e outro em brasa.
##  - Tormenta, o Espectro: chifres de gelo, capa larga e um ciclone no lugar
##    das pernas.
##
## Juntas que todos têm: root, waist, spine, head, hat, hat_t1, hat_t2, cape,
## cape2, arm_l/r, boot_l/r, staff (e staff_l com dois elementos).

const ELDER_HAT_Y := 0.27  # altura do chapéu do velho (o coice levanta)
const VOID := Color("140b1c")
const IRON := Color("2f2530")
const LEATHER := Color("5e3519")
const BOOT := Color("4d2f1b")
const ICE := Color("dff8ff")


static func build(m: MageModel, look: Dictionary) -> void:
	var root := m.joint(m, "root")
	var waist := m.joint(root, "waist", Vector3(0, MageModel.WAIST_Y, 0))
	var spine := m.joint(waist, "spine")
	var head := m.joint(spine, "head", Vector3(0, 0.26, 0))
	var hat := m.joint(head, "hat")
	# capa, cabelo comprido ou cachecol: duas peças que voam atrás
	var cape := m.joint(spine, "cape", Vector3(0, 0.2, -0.13))
	m.joint(cape, "cape2", Vector3(0, -0.24, 0))
	for s: int in [1, -1]:
		m.joint(m, "boot_l" if s > 0 else "boot_r")

	match m.kind:
		MageModel.RAIO: _storm(m, look, waist, spine, head, hat)
		MageModel.FOGO: _fire(m, look, waist, spine, head, hat)
		MageModel.GELO: _ice(m, look, waist, spine, head, hat)
		MageModel.PLASMA: _possessed(m, look, waist, spine, head, hat)
		MageModel.VAPOR: _bearer(m, look, waist, spine, head, hat)
		MageModel.TORMENTA: _wraith(m, look, waist, spine, head, hat)
		_: _elder(m, look, waist, spine, head, hat)

	if m.elements.is_empty():
		_staff(m, root, -1, &"")
	else:
		_staff(m, root, -1, m.elements[0])
		if m.elements.size() > 1:
			_staff(m, root, 1, m.elements[1])
		_aura(m, root)


# ---------------------------------------------------------------- os sete

static func _elder(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	_boots(m, BOOT)
	m.part(waist, MageModel.cyl(0.165, 0.255, 0.43), look.robe, Vector3(0, -0.215, 0))
	m.part(waist, MageModel.cyl(0.257, 0.26, 0.04), look.trim, Vector3(0, -0.41, 0))
	# remendo no manto
	m.part(waist, MageModel.box(0.1, 0.11, 0.03), (look.robe as Color).lightened(0.3), Vector3(0.11, -0.25, 0.2), Vector3(-10, 25, 8))
	_torso(m, spine, look.tunic, 0.15, 0.17)
	_arms(m, spine, look.tunic, look.sleeve2, Color("7a4a2a"))
	# mochila com o cobertor enrolado e uma lanterninha
	m.part(spine, MageModel.box(0.26, 0.24, 0.14), Color("6b4226"), Vector3(0, 0.08, -0.22))
	m.part(spine, MageModel.cyl(0.065, 0.065, 0.4, 10), Color("a8402e"), Vector3(0, 0.23, -0.22), Vector3(0, 0, 90))
	for s: int in [1, -1]:
		m.part(spine, MageModel.cyl(0.07, 0.07, 0.04, 10), Color("e0c48a"), Vector3(0.11 * s, 0.23, -0.22), Vector3(0, 0, 90))
	m.part(spine, MageModel.box(0.06, 0.08, 0.06), Color("ffd27a"), Vector3(0.2, 0.02, -0.2), Vector3.ZERO, 1.6)

	_face(m, head, look.eye)
	# barba que balança
	var beard := m.joint(head, "beard", Vector3(0, 0.07, 0.15))
	var hair := Color("ece6d6")
	var long := m.part(beard, MageModel.cyl(0.13, 0.02, 0.36, 8), hair, Vector3(0, -0.15, 0.01))
	long.scale = Vector3(1, 1, 0.6)
	m.part(beard, MageModel.box(0.24, 0.055, 0.07), hair.lightened(0.3), Vector3(0, 0.0, 0.03))
	for s: int in [1, -1]:
		m.part(head, MageModel.box(0.09, 0.03, 0.04), hair, Vector3(0.075 * s, 0.185, 0.18), Vector3(0, 0, -16 * s))

	# chapelão de aba torta e ponta caída
	hat.position = Vector3(0, ELDER_HAT_Y, -0.02)
	var brim := m.part(hat, MageModel.cyl(0.37, 0.35, 0.035, 12), (look.hat as Color).darkened(0.25))
	brim.rotation_degrees = Vector3(0, 0, 5)
	m.part(hat, MageModel.cyl(0.2, 0.21, 0.065), look.band, Vector3(0, 0.045, 0))
	m.part(hat, MageModel.cyl(0.13, 0.2, 0.2), look.hat, Vector3(0, 0.15, 0))
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.24, 0))
	m.part(t1, MageModel.sph(0.128, 10), look.hat)
	m.part(t1, MageModel.cyl(0.08, 0.125, 0.18), look.hat, Vector3(0, 0.09, 0))
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.18, 0))
	m.part(t2, MageModel.sph(0.08, 10), look.hat)
	m.part(t2, MageModel.cyl(0.015, 0.08, 0.2), look.hat, Vector3(0, 0.1, 0))


static func _storm(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	# pernas de fora: é ele quem corre
	_boots(m, look.band, 0.32, (look.robe as Color).darkened(0.25))
	m.part(waist, MageModel.cyl(0.15, 0.225, 0.22, 10), look.robe, Vector3(0, -0.1, 0))
	m.part(waist, MageModel.cyl(0.228, 0.23, 0.035, 10), look.trim, Vector3(0, -0.2, 0))
	_torso(m, spine, look.tunic, 0.125, 0.15)
	_arms(m, spine, look.robe, look.robe, look.band, 0.85)
	for s: int in [1, -1]:
		var ring := m.part(spine, MageModel.torus(0.055, 0.085), look.gem, Vector3(0.2 * s, 0.2, 0), Vector3(0, 0, 60 * s), 1.6)
		ring.scale.y = 1.4
	_face(m, head, look.eye)
	m.part(head, MageModel.torus(0.165, 0.215), look.robe, Vector3(0, 0.19, 0), Vector3(-8, 0, 0))
	# cabelo em pé, puxado para trás
	hat.position = Vector3(0, 0.2, -0.02)
	var hair: Color = look.gem
	m.part(hat, MageModel.sph(0.19, 10), hair.darkened(0.12), Vector3(0, 0.03, -0.03))
	for k: Array in [[-0.13, 0.05, 0.05, -0.9, 0.7, 0.35, 0.22], [0.13, 0.05, 0.05, 0.9, 0.7, 0.35, 0.22],
			[-0.12, 0.08, -0.1, -0.9, 0.75, -0.7, 0.28], [0.12, 0.08, -0.1, 0.9, 0.75, -0.7, 0.28],
			[0.0, 0.0, -0.18, 0.0, 0.1, -1.0, 0.26], [0.05, 0.13, 0.08, 0.25, 1.0, 0.4, 0.24]]:
		_spike(m, hat, Vector3(k[0], k[1], k[2]), Vector3(k[3], k[4], k[5]), k[6], 0.075, hair, 0.35)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.12, -0.03))
	m.part(t1, MageModel.cyl(0.07, 0.12, 0.17, 6), hair, Vector3(0, 0.085, 0), Vector3.ZERO, 0.35)
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.16, 0))
	m.part(t2, MageModel.cyl(0.0, 0.075, 0.24, 6), Color("fffbd0"), Vector3(0, 0.12, 0), Vector3.ZERO, 0.9)
	# cachecol de duas pontas
	m.part(spine, MageModel.torus(0.08, 0.16), look.robe, Vector3(0, 0.24, 0))
	var cape: Node3D = m.joints.cape
	var cape2: Node3D = m.joints.cape2
	for s: int in [1, -1]:
		m.part(cape, MageModel.box(0.09, 0.27, 0.035), look.robe, Vector3(0.06 * s, -0.12, 0), Vector3(0, 0, 7 * s))
		m.part(cape2, MageModel.box(0.09, 0.24, 0.035), look.band, Vector3(0.09 * s, -0.11, 0), Vector3(0, 0, 10 * s))


static func _fire(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	_boots(m, IRON, 0.1, IRON, 1.45)
	m.part(waist, MageModel.cyl(0.2, 0.3, 0.38, 10), look.robe, Vector3(0, -0.18, 0))
	m.part(waist, MageModel.cyl(0.302, 0.305, 0.045, 10), look.gem, Vector3(0, -0.35, 0), Vector3.ZERO, 0.7)
	# avental de ferro
	m.part(waist, MageModel.box(0.17, 0.3, 0.04), IRON, Vector3(0, -0.17, 0.24), Vector3(-15, 0, 0))
	_torso(m, spine, look.tunic, 0.205, 0.2)
	# brasa rachando no peito
	m.part(spine, MageModel.box(0.05, 0.16, 0.03), Color("ffb84a"), Vector3(0, 0.13, 0.2), Vector3(0, 0, 24), 1.8)
	m.part(spine, MageModel.box(0.12, 0.04, 0.03), Color("ffb84a"), Vector3(0.03, 0.15, 0.2), Vector3(0, 0, -20), 1.8)
	_arms(m, spine, look.tunic, look.sleeve2, IRON, 1.35)
	for s: int in [1, -1]:
		m.part(spine, MageModel.sph(0.125, 8), IRON, Vector3(0.25 * s, 0.24, 0))
		_spike(m, spine, Vector3(0.3 * s, 0.3, 0), Vector3(0.8 * s, 1.0, 0), 0.15, 0.05, Color("8a7a70"))
		_particles(m, spine, Elements.FOGO, ElementFx.Shape.FLAME, 5, 0.1, 0.5, Vector3(0.24 * s, 0.34, -0.03))
	_face(m, head, look.eye)
	# elmo de ferro com chifres; por cima, a cabeça pegando fogo
	hat.position = Vector3(0, 0.15, 0)
	var helm := m.part(hat, MageModel.sph(0.21, 10), IRON, Vector3(0, 0.05, -0.035))
	helm.scale = Vector3(1, 0.9, 1)
	m.part(hat, MageModel.box(0.05, 0.16, 0.05), IRON, Vector3(0, -0.02, 0.19))
	for s: int in [1, -1]:
		_spike(m, hat, Vector3(0.17 * s, 0.08, 0), Vector3(1.0 * s, 0.35, 0.1), 0.17, 0.075, Color("d8c8a8"))
		_spike(m, hat, Vector3(0.29 * s, 0.11, 0.01), Vector3(0.35 * s, 1.0, 0.25), 0.24, 0.058, Color("f2e6c8"))
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.17, -0.04))
	m.part(t1, MageModel.cyl(0.075, 0.125, 0.16, 6), look.gem, Vector3(0, 0.08, 0), Vector3.ZERO, 0.9)
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.15, 0))
	m.part(t2, MageModel.cyl(0.0, 0.08, 0.22, 6), Color("ffb84a"), Vector3(0, 0.11, 0), Vector3.ZERO, 2.0)
	_particles(m, hat, Elements.FOGO, ElementFx.Shape.FLAME, 9, 0.15, 1.0, Vector3(0, 0.24, -0.05))
	# capa curta e chamuscada
	_cape(m, look.robe, (look.robe as Color).darkened(0.35), 0.2, 0.26, 0.2)


static func _ice(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	# vestido até o chão: os pés nunca aparecem
	m.part(waist, MageModel.cyl(0.125, 0.2, 0.24), look.robe, Vector3(0, -0.11, 0))
	m.part(waist, MageModel.cyl(0.2, 0.31, 0.2), look.robe, Vector3(0, -0.32, 0))
	m.part(waist, MageModel.cyl(0.312, 0.32, 0.045), look.trim, Vector3(0, -0.42, 0), Vector3.ZERO, 0.3)
	m.part(waist, MageModel.box(0.1, 0.4, 0.03), look.tunic, Vector3(0, -0.2, 0.2), Vector3(-15, 0, 0))
	_torso(m, spine, look.tunic, 0.12, 0.13)
	_arms(m, spine, look.tunic, look.sleeve2, ICE, 0.9)
	# gola alta de gelo atrás da cabeça
	for k in 5:
		var a := lerpf(-1.15, 1.15, k / 4.0)
		_spike(m, spine, Vector3(sin(a) * 0.15, 0.2, -cos(a) * 0.12), Vector3(sin(a) * 0.9, 1.0, -cos(a) * 0.9), 0.24, 0.055, Color("a8e4ff"), 0.4)
	_face(m, head, look.eye)
	# cabelo branco escorrido e coroa
	hat.position = Vector3(0, 0.22, -0.02)
	m.part(hat, MageModel.sph(0.195, 10), Color("9cc4ea"), Vector3(0, -0.02, -0.045))
	m.part(hat, MageModel.torus(0.15, 0.205), look.band, Vector3(0, 0.05, 0), Vector3(-6, 0, 0))
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		_spike(m, hat, Vector3(sin(a) * 0.17, 0.05, cos(a) * 0.17), Vector3(sin(a) * 0.35, 1.0, cos(a) * 0.35),
				0.2 if k % 2 == 0 else 0.28, 0.045, Color("c8f2ff"), 0.25)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.08, -0.03))
	_spike(m, t1, Vector3.ZERO, Vector3.UP, 0.42, 0.075, Color("8fdcff"), 0.35)
	m.joint(t1, "hat_t2")
	_cape(m, Color("9cc4ea"), (look.robe as Color).lightened(0.15), 0.13, 0.2, 0.26)


static func _possessed(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	_boots(m, VOID, 0.24, VOID, 0.85)
	# saia de trapos
	m.part(waist, MageModel.cyl(0.15, 0.19, 0.2, 10), look.robe, Vector3(0, -0.1, 0))
	var rags := [look.robe, look.robe2, look.tunic]
	for k in 9:
		var a := TAU * k / 9.0
		var drop: float = [0.34, 0.22, 0.29][k % 3]
		m.part(waist, MageModel.box(0.12, drop, 0.03), rags[k % 3],
				Vector3(sin(a) * 0.2, -0.1 - drop * 0.4, cos(a) * 0.2), Vector3(-11, rad_to_deg(a), 0))
	_torso(m, spine, look.robe2, 0.15, 0.15)
	_arms(m, spine, look.robe2, look.robe, VOID, 0.8)
	# reator no peito, com um anel solto girando
	m.part(spine, MageModel.sph(0.085, 8), look.trim, Vector3(0, 0.12, 0.13), Vector3.ZERO, 2.6)
	var ring := m.joint(spine, "ring", Vector3(0, 0.1, 0))
	m.part(ring, MageModel.torus(0.27, 0.305), look.gem, Vector3.ZERO, Vector3(18, 0, 0), 1.8)
	# placas trincadas soltas dos ombros
	for s: int in [1, -1]:
		m.part(spine, MageModel.box(0.13, 0.05, 0.17), IRON, Vector3(0.23 * s, 0.27 + 0.03 * s, 0), Vector3(0, 0, -28 * s))
		m.part(spine, MageModel.box(0.09, 0.02, 0.12), look.gem if s < 0 else look.gem2, Vector3(0.22 * s, 0.23 + 0.03 * s, 0), Vector3(0, 0, -28 * s), 2.0)
	# um olho só, enorme
	m.part(head, MageModel.sph(0.19), VOID, Vector3(0, 0.15, 0))
	var eye := m.part(head, MageModel.sph(0.095, 10), look.eye, Vector3(0, 0.13, 0.125), Vector3.ZERO, 2.4)
	m.eyes.append(eye)
	m.part(eye, MageModel.box(0.035, 0.09, 0.03), VOID, Vector3(0, 0, 0.09))
	# capuz com um rasgo aceso e a ponta caída
	hat.position = Vector3(0, 0.17, -0.03)
	m.part(hat, MageModel.sph(0.225, 10), look.hat, Vector3(0, 0.02, -0.05))
	m.part(hat, MageModel.torus(0.17, 0.225), look.hat2, Vector3(0, -0.01, 0.06), Vector3(78, 0, 0))
	m.part(hat, MageModel.box(0.03, 0.03, 0.3), look.trim, Vector3(0.09, 0.2, -0.05), Vector3(6, 24, 0), 2.2)
	m.part(hat, MageModel.box(0.16, 0.03, 0.03), look.trim, Vector3(0.1, 0.205, -0.02), Vector3(0, 30, -14), 2.2)
	var t1 := m.joint(hat, "hat_t1", Vector3(-0.03, 0.13, -0.15))
	m.part(t1, MageModel.cyl(0.08, 0.14, 0.18, 8), look.hat, Vector3(0, 0.08, 0))
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.16, 0))
	m.part(t2, MageModel.cyl(0.0, 0.08, 0.22, 8), look.hat2, Vector3(0, 0.1, 0))


static func _bearer(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	var gold := Color("e0a53a")
	# cores próprias: ele não usa o manto dividido das outras fusões
	var night := Color("1b2750")
	var sash := Color("2c3f7c")
	var ember := Color("ff8a2a")
	_boots(m, night.darkened(0.4))
	# hábito comprido, aberto na frente: por dentro ele está em brasa
	m.part(waist, MageModel.cyl(0.15, 0.27, 0.44, 10), night, Vector3(0, -0.21, 0))
	m.part(waist, MageModel.box(0.075, 0.38, 0.03), ember, Vector3(0, -0.22, 0.225), Vector3(-15, 0, 0), 1.5)
	for s: int in [1, -1]:
		m.part(waist, MageModel.box(0.03, 0.4, 0.04), gold, Vector3(0.055 * s, -0.215, 0.228), Vector3(-15, 0, 3 * s))
	# a barra congelou em pontas
	for k in 11:
		var turn := TAU * k / 11.0 + 0.28
		var out := Vector3(sin(turn), 0, cos(turn))
		_spike(m, waist, out * 0.255 + Vector3.DOWN * 0.3, out * 0.35 + Vector3.DOWN, 0.15 + 0.05 * (k % 2), 0.055, ICE, 0.5)
	_torso(m, spine, sash, 0.145, 0.155)
	m.part(spine, MageModel.sph(0.055, 4), ember, Vector3(0, 0.13, 0.15), Vector3.ZERO, 2.4)
	_arms(m, spine, night, night, Color("1c1626"), 1.12)
	# um ombro de gelo, outro de brasa: do lado do cajado de cada um
	for k: Array in [[0.0, 1.0, 0.24], [0.75, 0.75, 0.2], [-0.35, 0.95, 0.15]]:
		_spike(m, spine, Vector3(0.19, 0.2, 0.0), Vector3(0.75, k[1], k[0]), k[2], 0.065, ICE, 0.6)
	m.part(spine, MageModel.sph(0.1, 8), Color("3a1c1c"), Vector3(-0.2, 0.21, 0))
	m.part(spine, MageModel.torus(0.055, 0.1), ember, Vector3(-0.21, 0.24, 0), Vector3(0, 0, 40), 1.8)
	_particles(m, spine, Elements.FOGO, ElementFx.Shape.FLAME, 7, 0.1, 0.45, Vector3(-0.23, 0.29, 0))
	# gola alta: o rosto é só sombra e dois olhos
	m.part(spine, MageModel.cyl(0.2, 0.12, 0.13, 8), sash, Vector3(0, 0.27, -0.03))
	_face(m, head, look.eye)
	# coroa de gelo que segura a chama no lugar da cabeça
	hat.position = Vector3(0, 0.2, 0)
	m.part(hat, MageModel.torus(0.15, 0.215), ICE, Vector3.ZERO, Vector3.ZERO, 0.6)
	for k in 7:
		var turn := TAU * k / 7.0
		var out := Vector3(sin(turn), 0, cos(turn))
		_spike(m, hat, out * 0.18, out * 0.42 + Vector3.UP, 0.15 if k % 2 else 0.23, 0.05, ICE, 0.7)
	var shell := Color("2450e0")
	m.part(hat, MageModel.sph(0.155, 10), shell, Vector3(0, 0.09, -0.02), Vector3.ZERO, 0.8)
	m.part(hat, MageModel.sph(0.12, 8), Color("ff7a22"), Vector3(0, 0.08, 0.07), Vector3.ZERO, 1.2)
	m.part(hat, MageModel.sph(0.07, 8), Color("ffd070"), Vector3(0, 0.07, 0.14), Vector3.ZERO, 1.6)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.17, -0.02))
	m.part(t1, MageModel.cyl(0.085, 0.15, 0.19, 7), shell, Vector3(0, 0.07, 0), Vector3.ZERO, 0.8)
	m.part(t1, MageModel.cyl(0.0, 0.075, 0.2, 6), Color("ff7a22"), Vector3(0, 0.05, 0.085), Vector3(-8, 0, 0), 1.2)
	for s: int in [1, -1]:
		_spike(m, t1, Vector3(0.09 * s, 0.0, -0.02), Vector3(0.35 * s, 1.0, -0.15), 0.2, 0.05, Color("3f7cff"), 0.8)
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.16, 0))
	m.part(t2, MageModel.cyl(0.0, 0.088, 0.27, 6), Color("3f7cff"), Vector3(0, 0.12, 0), Vector3.ZERO, 0.8)
	var tip := _particles(m, t2, Elements.VAPOR, ElementFx.Shape.FLAME, 12, 0.13, 0.7, Vector3(0, 0.14, 0))
	tip.color_ramp = null
	tip.color = Color("5f9dff")
	# estola de duas pontas, uma de cada elemento
	for s: int in [1, -1]:
		m.part(m.joints.cape, MageModel.box(0.12, 0.27, 0.035), sash, Vector3(0.09 * s, -0.12, 0), Vector3(0, 0, 5 * s))
		m.part(m.joints.cape2, MageModel.box(0.12, 0.26, 0.03), sash, Vector3(0.105 * s, -0.11, 0), Vector3(0, 0, 7 * s))
		m.part(m.joints.cape2, MageModel.box(0.125, 0.05, 0.035), ICE if s > 0 else ember, Vector3(0.12 * s, -0.24, 0), Vector3(0, 0, 7 * s), 1.0)


static func _wraith(m: MageModel, look: Dictionary, waist: Node3D, spine: Node3D, head: Node3D, hat: Node3D) -> void:
	# o corpo afina e acaba dentro do ciclone
	m.part(waist, MageModel.cyl(0.17, 0.05, 0.34, 10), look.robe, Vector3(0, -0.14, 0))
	m.part(waist, MageModel.cyl(0.185, 0.17, 0.05, 10), look.trim, Vector3(0, 0.02, 0), Vector3.ZERO, 0.5)
	var cyclone := m.joint(m, "cyclone")
	for k in 4:
		var r: float = [0.09, 0.15, 0.22, 0.3][k]
		var pivot := Node3D.new()
		pivot.position.y = 0.05 + 0.09 * k
		cyclone.add_child(pivot)
		var ring := m.part(pivot, MageModel.torus(r - 0.03, r + 0.012), look.trim if k % 2 == 0 else ICE,
				Vector3(0.03, 0, 0), Vector3(9, 0, 5), 0.8)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torso(m, spine, look.robe2, 0.16, 0.17)
	m.part(spine, MageModel.sph(0.06, 4), look.trim, Vector3(0, 0.13, 0.16), Vector3.ZERO, 2.2)
	_arms(m, spine, look.robe2, look.robe, ICE, 1.1)
	_face(m, head, look.eye)
	hat.position = Vector3(0, 0.17, -0.03)
	m.part(hat, MageModel.sph(0.225, 10), look.hat, Vector3(0, 0.02, -0.045))
	m.part(hat, MageModel.torus(0.17, 0.225), look.hat2, Vector3(0, -0.01, 0.06), Vector3(78, 0, 0))
	# chifres de gelo em meia-lua
	for s: int in [1, -1]:
		_spike(m, hat, Vector3(0.14 * s, 0.12, 0), Vector3(1.0 * s, 0.7, 0), 0.24, 0.07, ICE, 0.5)
		_spike(m, hat, Vector3(0.29 * s, 0.22, 0), Vector3(0.1 * s, 1.0, -0.1), 0.3, 0.055, Color("8fe8ff"), 1.0)
		_spike(m, hat, Vector3(0.24 * s, 0.2, 0), Vector3(0.5 * s, 0.7, 0.8), 0.14, 0.04, look.gem2, 1.0)
	var t1 := m.joint(hat, "hat_t1", Vector3(0, 0.13, -0.14))
	m.part(t1, MageModel.cyl(0.06, 0.13, 0.18, 8), look.hat, Vector3(0, 0.08, 0))
	var t2 := m.joint(t1, "hat_t2", Vector3(0, 0.16, 0))
	m.part(t2, MageModel.cyl(0.0, 0.06, 0.18, 8), look.hat2, Vector3(0, 0.08, 0))
	# capa larga, como asas rasgadas
	var cape: Node3D = m.joints.cape
	var cape2: Node3D = m.joints.cape2
	m.part(cape, MageModel.box(0.46, 0.27, 0.035), look.robe, Vector3(0, -0.12, 0))
	for k in 5:
		m.part(cape2, MageModel.box(0.105, 0.2 + 0.1 * (k % 2), 0.03), look.robe if k % 2 == 0 else look.hat,
				Vector3(-0.22 + 0.11 * k, -0.1 - 0.05 * (k % 2), 0), Vector3(0, 0, 5.0 * (k - 2)))


# ---------------------------------------------------------------- peças comuns

static func _boots(m: MageModel, col: Color, leg := 0.0, leg_color := BOOT, size := 1.0) -> void:
	for id: String in ["boot_l", "boot_r"]:
		var boot: Node3D = m.joints[id]
		m.part(boot, MageModel.box(0.11 * size, 0.08 * size, 0.17 * size), col, Vector3(0, 0.04 * size, 0))
		if leg > 0.0:
			m.part(boot, MageModel.cyl(0.05 * size, 0.045 * size, leg, 8), leg_color, Vector3(0, 0.05 + leg * 0.5, -0.03))


static func _torso(m: MageModel, spine: Node3D, col: Color, top: float, bottom: float) -> void:
	m.part(spine, MageModel.cyl(top, bottom, 0.25), col, Vector3(0, 0.115, 0))
	m.part(spine, MageModel.cyl(bottom + 0.006, bottom + 0.006, 0.05), LEATHER, Vector3(0, 0.005, 0))
	m.part(spine, MageModel.cyl(top * 0.68, top * 0.93, 0.045), col.darkened(0.15), Vector3(0, 0.24, 0))


## Braço reto de 0,31 apontado para baixo; o modelo gira e estica até a mão.
static func _arms(m: MageModel, spine: Node3D, right: Color, left: Color, glove: Color, size := 1.0) -> void:
	for s: int in [1, -1]:
		var col := left if s > 0 else right
		var arm := m.joint(spine, "arm_l" if s > 0 else "arm_r", Vector3(0.17 * lerpf(1.0, size, 0.5) * s, 0.2, 0))
		m.part(arm, MageModel.sph(0.07 * size, 10), col)
		m.part(arm, MageModel.cyl(0.058 * size, 0.09 * size, 0.27, 10), col, Vector3(0, -0.135, 0))
		m.part(arm, MageModel.sph(0.055 * size, 8), glove, Vector3(0, -MageModel.ARM, 0))


## Rosto escondido na sombra, só os olhos acesos.
static func _face(m: MageModel, head: Node3D, eye_color: Color) -> void:
	m.part(head, MageModel.sph(0.19), VOID, Vector3(0, 0.15, 0))
	for s: int in [1, -1]:
		m.eyes.append(m.part(head, MageModel.box(0.065, 0.075, 0.03), eye_color, Vector3(0.072 * s, 0.12, 0.183), Vector3.ZERO, 3.0))


static func _cape(m: MageModel, col: Color, col2: Color, top: float, bottom: float, drop: float) -> void:
	var a := m.part(m.joints.cape, MageModel.cyl(top, bottom, 0.26, 10), col, Vector3(0, -0.12, 0))
	a.scale.z = 0.3
	var b := m.part(m.joints.cape2, MageModel.cyl(bottom, bottom * 1.1, drop, 10), col2, Vector3(0, -drop * 0.5, 0))
	b.scale.z = 0.25


## Ponta (cabelo, chifre, gelo) que nasce em `pos` e aponta para `dir`.
static func _spike(m: MageModel, parent: Node3D, pos: Vector3, dir: Vector3, length: float, radius: float,
		col: Color, glow := 0.0) -> void:
	var d := dir.normalized()
	var mi := m.part(parent, MageModel.cyl(0.0, radius, length, 6), col, pos + d * length * 0.5, Vector3.ZERO, glow)
	if d != Vector3.UP:
		mi.quaternion = Quaternion(Vector3.UP, d)


## Partículas subindo sem parar de um ponto do corpo (chamas, faíscas).
static func _particles(_m: MageModel, parent: Node3D, element: StringName, shape: int, amount: int, size: float,
		rise: float, pos: Vector3) -> CPUParticles3D:
	var p := ElementFx.particles([Elements.color(element, "core"), Elements.color(element),
			Color(Elements.color(element, "dark"), 0.0)], amount, 0.55, size, shape, 1.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.07
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = rise * 0.4
	p.initial_velocity_max = rise
	ElementFx.shrink(p, 1.0, 0.1)
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	return p


## Um cajado, na mão `hand` (-1 direita, 1 esquerda), com a cabeça do
## elemento. A origem da junta é onde a mão segura.
static func _staff(m: MageModel, root: Node3D, hand: int, element: StringName) -> void:
	var staff := m.joint(root, "staff" if hand < 0 else "staff_l")
	var body := Node3D.new()
	body.scale = Vector3.ONE * (1.14 if element != &"" and m.elements.size() == 1 else 1.0)
	body.position.y = -MageModel.GRIP
	staff.add_child(body)
	var wood: Color = m.wood_color if element == &"" else Elements.ROBES[element].wood
	var gem: Color = m.gem_color if element == &"" else Elements.color(element)
	m.part(body, MageModel.cyl(0.025, 0.027, 1.18), wood, Vector3(0, 0.61, 0))
	m.part(body, MageModel.cyl(0.045, 0.03, 0.06), wood.darkened(0.3), Vector3(0, 1.22, 0))
	var crystal: MeshInstance3D

	match element:
		Elements.FOGO:
			# garras de ferro em volta de uma chama presa
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				var out := Vector3(cos(a), 0.0, sin(a))
				m.part(body, MageModel.box(0.03, 0.13, 0.03), Color("2a1612"),
						Vector3(0, 1.28, 0) + out * 0.075, Vector3(sin(a) * 28.0, 0, -cos(a) * 28.0))
				m.part(body, MageModel.box(0.022, 0.09, 0.022), Color("ff9a2a"),
						Vector3(0, 1.38, 0) + out * 0.08, Vector3(-sin(a) * 25.0, 0, cos(a) * 25.0))
			crystal = m.part(body, MageModel.sph(0.085, 5), gem, Vector3(0, 1.33, 0))
			crystal.scale = Vector3(0.95, 1.35, 0.95)
			_particles(m, body, element, ElementFx.Shape.FLAME, 16, 0.17, 0.55, Vector3(0, 1.37, 0))
			m.part(body, MageModel.cyl(0.035, 0.035, 0.04), Color("ff9a2a"), Vector3(0, 0.9, 0))
		Elements.GELO:
			# cristal comprido com duas lascas
			crystal = m.part(body, MageModel.sph(0.085, 4), gem, Vector3(0, 1.37, 0))
			crystal.scale = Vector3(0.85, 2.1, 0.85)
			for k: int in [1, -1]:
				m.part(body, MageModel.cyl(0.0, 0.035, 0.17, 4), Color("bdefff"),
						Vector3(0.085 * k, 1.31, 0), Vector3(0, 0, -34.0 * k), 1.3)
			m.part(body, MageModel.cyl(0.042, 0.042, 0.035), Color("e8fbff"), Vector3(0, 1.15, 0))
			m.part(body, MageModel.cyl(0.036, 0.036, 0.03), Color("e8fbff"), Vector3(0, 0.88, 0))
			_particles(m, body, element, ElementFx.Shape.DIAMOND, 8, 0.08, 0.35, Vector3(0, 1.38, 0)).direction = Vector3.DOWN
		Elements.RAIO:
			# forquilha com um globo flutuando no meio
			for k: int in [1, -1]:
				m.part(body, MageModel.box(0.12, 0.028, 0.03), Color("2c2344"), Vector3(0.055 * k, 1.25, 0), Vector3(0, 0, 22.0 * k))
				m.part(body, MageModel.box(0.028, 0.2, 0.03), Color("2c2344"), Vector3(0.11 * k, 1.36, 0))
				m.part(body, MageModel.cyl(0.0, 0.024, 0.09, 4), gem, Vector3(0.11 * k, 1.5, 0), Vector3.ZERO, 1.8)
			crystal = m.part(body, MageModel.sph(0.062, 8), gem, Vector3(0, 1.38, 0))
			_particles(m, body, element, ElementFx.Shape.DOT, 10, 0.055, 0.4, Vector3(0, 1.38, 0)).spread = 180.0
			m.part(body, MageModel.cyl(0.034, 0.034, 0.035), Color("ffe14a"), Vector3(0, 0.92, 0))
		_:
			# galho torto que abraça o cristal
			m.part(body, MageModel.torus(0.07, 0.11), wood, Vector3(0, 1.32, 0), Vector3(90, 0, 0))
			_spike(m, body, Vector3(0.09, 1.37, 0), Vector3(0.6, 1, 0), 0.12, 0.03, wood.darkened(0.2))
			crystal = m.part(body, MageModel.sph(0.065, 4), gem, Vector3(0, 1.32, 0))
			crystal.scale = Vector3(0.85, 1.35, 0.85)

	var mat := m.glow_mat(gem, 2.4)
	crystal.material_override = mat
	var light: OmniLight3D = null
	if element != &"":
		light = OmniLight3D.new()
		light.light_color = gem
		light.light_energy = 0.45
		light.omni_range = 1.8
		light.position = Vector3(0, 1.4, 0.1)
		body.add_child(light)
	m.add_staff(hand, crystal, mat, light)


## Partículas em volta do corpo, runas no chão e, no elemento puro, a coroa
## de cristais girando.
static func _aura(m: MageModel, root: Node3D) -> void:
	var pure := m.elements.size() == 1
	for element: StringName in m.elements:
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
				p.initial_velocity_min = 0.3
				p.initial_velocity_max = 1.0
				p.position.y = 0.7
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.42
		p.spread = 180.0 if element == Elements.RAIO else 15.0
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
	mat.set_shader_parameter("color", Elements.color(m.elements[0]))
	mat.set_shader_parameter("color2", Elements.color(m.elements[-1]))
	mat.set_shader_parameter("progress", 0.6)
	rune.mesh = plane
	rune.material_override = mat
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rune.position.y = 0.025
	rune.set_meta("no_ghost", true)
	m.add_child(rune)

	if pure:
		m.halo = Node3D.new()
		m.add_child(m.halo)
		var core: Color = Elements.color(m.elements[0])
		for k in 3:
			var a := TAU * k / 3.0
			var gem := m.part(m.halo, MageModel.sph(0.045, 4), core, Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), Vector3.ZERO, 2.4)
			gem.scale = Vector3(0.9, 1.7, 0.9)
