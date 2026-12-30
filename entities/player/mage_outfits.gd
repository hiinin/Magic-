@tool
extends RefCounted
## Monta o corpo de cada um dos sete magos. O jogo desenha 1 bloco em 24
## pixels, então o que conta é a silhueta: cabeça, ombros, costas e barra.
## Cada corpo tem o seu arquivo em outfits/; o que se repete (botas, braços,
## rosto, cajados, chamas, runas) está em mage_parts.gd, e as formas (pano,
## cristal, asa, tubo) em mage_shapes.gd.
##
##  - Velho Errante (sem elemento): chapelão, barba, mochila e lanterna.
##  - Tempestuoso: cabelo de raio espetado, casaco dourado e capa rasgada.
##  - Piromante: elmo de chifres com a cabeça em chamas, ombreiras e rabo.
##  - Criomante: coroa de gelo, vestido até o chão e cauda que desliza.
##  - Plasma, o Possuído: capuz torto de duas cores, um olho só, reator no
##    peito e anéis de ouro em volta do corpo.
##  - Fogo Verdadeiro, o Portador: labareda roxa no lugar da cabeça, hábito
##    escuro debruado de lilás.
##  - Tormenta, o Espectro: chapéu azul, asas de dragão e um ciclone no lugar
##    das pernas.
##
## Juntas que todos têm: root, waist, spine, head, hat, hat_t1, hat_t2, cape,
## cape2, arm_l/r, boot_l/r, staff (e staff_l com dois elementos).

const Parts := preload("res://entities/player/mage_parts.gd")
const Velho := preload("res://entities/player/outfits/velho.gd")
const Raio := preload("res://entities/player/outfits/raio.gd")
const Fogo := preload("res://entities/player/outfits/fogo.gd")
const Gelo := preload("res://entities/player/outfits/gelo.gd")
const Plasma := preload("res://entities/player/outfits/plasma.gd")
const Vapor := preload("res://entities/player/outfits/vapor.gd")
const Tormenta := preload("res://entities/player/outfits/tormenta.gd")
const ELDER_HAT_Y := Velho.HAT_Y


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
		MageModel.RAIO: Raio.build(m, look)
		MageModel.FOGO: Fogo.build(m, look)
		MageModel.GELO: Gelo.build(m, look)
		MageModel.PLASMA: Plasma.build(m, look)
		MageModel.VAPOR: Vapor.build(m, look)
		MageModel.TORMENTA: Tormenta.build(m, look)
		_: Velho.build(m, look)

	Parts.staff(m, -1, m.elements[0] if m.elements else &"")
	if m.elements.size() > 1:
		Parts.staff(m, 1, m.elements[1])
	if m.elements:
		Parts.aura(m)
