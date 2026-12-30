class_name Combat
extends RefCounted
## Dano dos elementos: quem pode ser acertado, área, linha e os modificadores
## do mago (definidos pelo ElementCaster quando os elementos mudam).
##
## Alvo = nó no grupo GROUP com take_hit(dano, direção, ponto, cor, leve).

const GROUP := &"alvo"
const FROZEN_BONUS := 1.5
const ICE_AGE_BONUS := 2.0  # congelado, com a Era Glacial acesa
const SHOCK_BONUS := 1.2

static var damage_mult := 1.0
static var burn_cap := 5
static var freeze_time := 2.0
## Fusão ativa (liga as reações), ou &"".
static var fusion := &""
## Tamanho da área de tudo o que o mago faz: 1 = normal, 1.5 = 50% maior.
## Vale para o dano E para o desenho. Muda por Player.spell_area; cada golpe
## recebe o valor já com o bônus dele (ElementCaster.area_of).
static var area_mult := 1.0
## As estrelas da árvore que estão valendo (id -> true). Ver on().
static var stars := {}
## Elementos que o mago usa sem ter acendido a estrela da marca: ferem, mas não
## queimam, esfriam nem dão choque.
static var unmarked: Array[StringName] = []
## Golpes em alvos em choque desde a última vez que o mago olhou (Fúria Elétrica).
static var shocked_hits := 0


## A estrela está acesa e valendo? Ex.: Combat.on(&"fogo/cruz").
static func on(star: StringName) -> bool:
	return stars.has(star)


## De que cor é este elemento na mão do mago de agora: com o Fogo Verdadeiro, o fogo e o gelo
## que ele deixa nos alvos e no dash são roxos.
static func look(element: StringName) -> StringName:
	var true_fire := on(&"vapor/ataque") and (element == Elements.FOGO or element == Elements.GELO)
	return Elements.VAPOR if true_fire else element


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
		amount *= ICE_AGE_BONUS if on(&"gelo/era") else FROZEN_BONUS
	if st.shock > 0.0:
		amount *= SHOCK_BONUS
		shocked_hits += 1
	mark = mark and not element in unmarked
	var reacted := false
	if mark and element != &"" and fusion != &"":
		reacted = st.try_reaction(element)
	var total := maxi(1, roundi(amount))
	var col := Elements.color(look(element) if element != &"" else &"mana", "core")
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


## Onda que sai de `pos` e chega na borda em `time` segundos: chama
## `on_hit(alvo)` uma vez para cada um, na hora em que passa por ele.
static func wave(node: Node, pos: Vector3, radius: float, time: float, on_hit: Callable) -> void:
	for t: Node3D in in_radius(node, pos, radius):
		var id := t.get_instance_id()
		var wait := time * minf(1.0, flat_distance(t.global_position, pos) / radius)
		ElementFx.after(node, wait, func() -> void:
			# o alvo pode ter morrido enquanto a onda vinha
			var alive := instance_from_id(id) as Node3D
			if alive:
				on_hit.call(alive))


## Direção no chão de `pos` até o alvo (para onde o golpe empurra).
static func away(pos: Vector3, target: Node3D) -> Vector3:
	var d := target.global_position - pos
	return Vector3(d.x, 0.0, d.z).normalized()


## Direção no chão de um ponto ao outro.
static func flat_dir(from: Vector3, to: Vector3) -> Vector3:
	return Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()


## Até onde dá para ir de `from` na direção `dir` antes de bater numa parede
## (quem conjura e os alvos no caminho não contam).
static func reach_to_wall(node: Node3D, from: Vector3, dir: Vector3, reach: float, caster: CollisionObject3D) -> float:
	var space := node.get_world_3d().direct_space_state
	var skip: Array[RID] = [caster.get_rid()]
	for i in 32:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1, skip))
		if hit.is_empty():
			return reach
		if not (hit.collider as Node).is_in_group(GROUP):
			return from.distance_to(hit.position)
		skip.append(hit.rid)
	return reach
