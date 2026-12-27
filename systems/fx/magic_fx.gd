class_name MagicFx
extends RefCounted
## Efeitos do disparo: o clarão na ponta do cajado (de qualquer elemento) e o
## fim do projétil de mana pura. Cada efeito se apaga sozinho.

const Sfx := preload("res://systems/audio/sfx.gd")


## Clarão na ponta do cajado ao disparar.
static func muzzle(parent: Node, pos: Vector3, element := &"mana") -> void:
	SheetFx.play(parent, StringName(String(element) + "_clarao"), pos, {stand = 0.0, bias = 0.4})
	ElementFx.light(parent, pos, Elements.color(element), 2.0, 3.0, 0.15)


## Projétil acertou algo.
static func impact(parent: Node, pos: Vector3) -> void:
	SheetFx.play(parent, &"mana_estalo", pos, {stand = 0.0, bias = 0.5})
	Sfx.at(&"acerto/mana", pos)
	ElementFx.light(parent, pos, Elements.color(&"mana"), 2.5, 3.0, 0.15)


## Projétil chegou no fim do alcance sem acertar nada.
static func fizzle(parent: Node, pos: Vector3) -> void:
	SheetFx.play(parent, &"mana_clarao", pos, {stand = 0.0})
	Sfx.at(&"acerto/mana_fim", pos)
