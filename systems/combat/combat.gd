class_name Combat
extends RefCounted
## Dano dos elementos: quem pode ser acertado, área, linha e os números do mago de agora
## (o ElementCaster preenche tudo quando as estrelas mudam).
##
## Alvo = nó no grupo GROUP com take_hit(dano, direção, ponto, cor, leve). Quem também tem
## push(vetor) é empurrado de verdade pelos golpes que empurram.

const GROUP := &"alvo"

## O mago que joga: é ele quem recebe a recarga e o ritmo que os golpes devolvem.
static var mage: ElementCaster
## Dano de tudo o que ele faz: 1.1 = 10% mais (o bônus da classe e a Harmonia).
static var damage_mult := 1.0
## Fusão ativa (liga as reações), ou &"".
static var fusion := &""
## Tamanho da área de tudo o que o mago faz: 1 = normal, 1.5 = 50% maior.
## Vale para o dano E para o desenho. Muda por Player.spell_area; cada golpe
## recebe o valor já com o bônus dele (ElementCaster.area_of).
static var area_mult := 1.0
## As terceiras estrelas que estão valendo (id -> true). Ver on().
static var stars := {}

# As marcas e a reação, já com as estrelas.
static var burn_cap := 5
static var burn_tick := 0.5       # segundos entre os pulsos da queimadura
static var burn_power := 1.0      # dano de cada acúmulo por pulso
static var freeze_time := 2.0
static var freeze_bonus := 0.5    # dano a mais em quem está congelado
static var chill_to_freeze := 3   # marcas de frio até congelar
static var shock_bonus := 0.2     # dano a mais em quem está em choque
static var reaction_wait := 1.2   # segundos até o mesmo alvo reagir de novo
static var reaction_pace := 1.0   # essa espera em partes da normal: 0.7 = 30% menor
static var reaction_power := 1.0  # dano da reação, já com as estrelas de dano
static var mark_area := 1.0       # tamanho do que as marcas e a reação fazem
static var mark_reach := {}       # elemento ou fusão -> blocos em volta do alvo
static var mark_luck := {}        # elemento ou fusão -> chance de marcar em dobro
## Golpes em alvos em choque desde a última vez que o mago olhou (Fúria Elétrica).
static var shocked_hits := 0

static var _luck := {}


## A estrela está acesa e valendo? Ex.: Combat.on(&"fogo/cruz").
static func on(star: StringName) -> bool:
	return stars.has(star)


## Chance sem azar: 20% sai certinho 1 vez a cada 5. Só o começo é sorteado.
static func lucky(what: StringName, chance: float) -> bool:
	if chance <= 0.0:
		return false
	var sum: float = _luck.get(what, randf()) + chance
	_luck[what] = fmod(sum, 1.0)
	return sum >= 1.0


## De que cor é este elemento na mão do mago de agora: com o Fogo Verdadeiro, o fogo e o gelo
## que ele deixa nos alvos e no dash são roxos.
static func look(element: StringName) -> StringName:
	var true_fire := fusion == Elements.VAPOR and (element == Elements.FOGO or element == Elements.GELO)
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


## Alvos a até `width` da linha entre dois pontos do chão.
static func in_line(node: Node, from: Vector3, to: Vector3, width: float) -> Array:
	var span := to - from
	return targets(node).filter(func(t: Node3D) -> bool:
		var k := clampf((t.global_position - from).dot(span) / maxf(span.length_squared(), 0.001), 0.0, 1.0)
		return flat_distance(t.global_position, from + span * k) <= width + 0.3)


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
	var amount := damage * damage_mult * st.weakness()
	mark = mark and element != &""
	var reacted := mark and fusion != &"" and st.try_reaction(element)
	var total := st.whole(amount)
	var col := Elements.color(look(element) if element != &"" else &"mana", "core")
	target.take_hit(total, dir, target.global_position + Vector3.UP * 0.8, col, soft)
	if mark and not reacted:
		st.mark(element)
	return total


## Acerta todo mundo num círculo. Devolve quem levou.
static func area(node: Node, pos: Vector3, radius: float, damage: float, element: StringName,
		mark := true, soft := false) -> Array:
	var list := in_radius(node, pos, radius)
	for t: Node3D in list:
		hit(t, damage, element, away(pos, t), mark, soft)
	return list


## Onda que sai de `pos` e chega na borda em `time` segundos: chama
## `on_hit(alvo)` uma vez para cada um, na hora em que passa por ele.
static func wave(node: Node, pos: Vector3, radius: float, time: float, on_hit: Callable) -> void:
	for t: Node3D in in_radius(node, pos, radius):
		later(node, time * minf(1.0, flat_distance(t.global_position, pos) / radius), t, on_hit)


## Chama `action(alvo)` daqui a `time` segundos, se ele ainda existir.
static func later(node: Node, time: float, target: Node3D, action: Callable) -> void:
	var id := target.get_instance_id()
	ElementFx.after(node, time, func() -> void:
		var alive := instance_from_id(id) as Node3D
		if alive:
			action.call(alive))


## Empurra (ou puxa) alguém pelo chão, em blocos.
static func push(target: Node3D, by: Vector3) -> void:
	if target.has_method("push"):
		target.push(Vector3(by.x, 0.0, by.z))


## Direção no chão de `pos` até o alvo (para onde o golpe empurra).
static func away(pos: Vector3, target: Node3D) -> Vector3:
	return flat_dir(pos, target.global_position)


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
