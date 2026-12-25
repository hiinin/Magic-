class_name Combat
extends RefCounted
## Dano dos elementos: quem pode ser acertado, área, linha e os modificadores
## do mago (definidos pelo ElementCaster quando os elementos mudam).
##
## Alvo = nó no grupo GROUP com take_hit(dano, direção, ponto, cor, leve).

const GROUP := &"alvo"
const FROZEN_BONUS := 1.5
const SHOCK_BONUS := 1.2

static var damage_mult := 1.0
static var burn_cap := 5
static var freeze_time := 2.0
## Fusão ativa (liga as reações), ou &"".
static var fusion := &""


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func targets(node: Node) -> Array:
	return node.get_tree().get_nodes_in_group(GROUP)


## Alvos a até `radius` de `pos` (no chão), do mais perto para o mais longe.
static func in_radius(node: Node, pos: Vector3, radius: float) -> Array:
	var list := targets(node).filter(func(t: Node3D) -> bool:
		return flat_distance(t.global_position, pos) <= radius + 0.3)
	list.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return flat_distance(a.global_position, pos) < flat_distance(b.global_position, pos))
	return list


static func status(target: Node3D) -> StatusEffects:
	var st := target.get_node_or_null("Status") as StatusEffects
	if st == null:
		st = StatusEffects.new()
		st.name = "Status"
		target.add_child(st)
	return st


## Um golpe de elemento. `mark` = deixa a marca (queimar, frio, choque) e
## pode disparar a reação da fusão. Devolve o dano causado.
static func hit(target: Node3D, damage: float, element: StringName, dir: Vector3,
		mark := true, soft := false) -> int:
	var st := status(target)
	var amount := damage * damage_mult
	if st.frozen > 0.0:
		amount *= FROZEN_BONUS
	if st.shock > 0.0:
		amount *= SHOCK_BONUS
	var reacted := false
	if mark and element != &"" and fusion != &"":
		reacted = st.try_reaction(element)
	var total := maxi(1, roundi(amount))
	var col := Elements.color(element if element != &"" else &"mana", "core")
	target.take_hit(total, dir, target.global_position + Vector3.UP * 0.8, col, soft)
	if mark and element != &"" and not reacted:
		st.apply(element)
	return total


## Acerta todo mundo num círculo. Devolve quantos.
static func area(node: Node, pos: Vector3, radius: float, damage: float, element: StringName,
		mark := true, soft := false) -> int:
	var list := in_radius(node, pos, radius)
	for t: Node3D in list:
		var dir := t.global_position - pos
		dir.y = 0.0
		hit(t, damage, element, dir.normalized(), mark, soft)
	return list.size()
