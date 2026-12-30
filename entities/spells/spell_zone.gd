class_name SpellZone
extends Node3D
## Área que fica no chão por um tempo e fere quem está nela a cada `tick`:
## chão em chamas, gelo, fio elétrico, chama fria. Vale um círculo ou uma
## linha de pontos (muralha, rastro do dash).

const Sfx := preload("res://systems/audio/sfx.gd")
const GROUP := &"zona"

var points: Array[Vector3] = []
var radius := 1.0
var duration := 2.0
var tick := 0.5
var damage := 3.0
var element := Elements.FOGO
## Elementos que se alternam a cada pulso (fusões); vazio = só `element`.
var marks: Array[StringName] = []
## Quanto o dano muda em cada alvo: weigh(alvo, pulsos que ele já levou) -> 1 = normal.
var weigh := Callable()
## Se houver, a zona anda com ele (Coroa Solar).
var follow: Node3D
## Chamado com cada alvo na primeira vez que a zona o pega.
var on_catch := Callable()

var _t := 0.0
var _next := 0.0
var _count := 0
var _streak := {}      # alvo -> pulsos que já levou


## Zona redonda. Quem chama desenha o que se vê, com o mesmo raio.
static func spawn(parent: Node, pos: Vector3, r: float, time: float, every: float, dmg: float,
		elem: StringName) -> SpellZone:
	return line(parent, [pos], r, time, every, dmg, elem)


static func line(parent: Node, pts: Array, r: float, time: float, every: float, dmg: float,
		elem: StringName) -> SpellZone:
	var z := SpellZone.new()
	z.points.assign(pts)
	z.radius = r
	z.duration = time
	z.tick = every
	z.damage = dmg
	z.element = elem
	parent.add_child(z)
	z.add_to_group(GROUP)
	Sfx.loop(StringName("zona/" + elem), z, time, z.points[z.points.size() / 2] - z.global_position)
	return z


## Há uma zona deste elemento embaixo de `pos`?
static func under(node: Node, pos: Vector3, elem: StringName) -> bool:
	return node.get_tree().get_nodes_in_group(GROUP).any(func(z: SpellZone) -> bool:
		return z.element == elem and z.covers(pos))


func covers(pos: Vector3) -> bool:
	return points.any(func(p: Vector3) -> bool: return Combat.flat_distance(pos, p) <= radius + 0.3)


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if is_instance_valid(follow):
		points = [ElementFx.on_floor(follow.global_position)]
	if _next <= 0.0:
		_next += tick
		var elem := element if marks.is_empty() else marks[_count % marks.size()]
		_count += 1
		for t: Node3D in Combat.targets(self):
			if covers(t.global_position):
				var before: int = _streak.get(t, 0)
				_streak[t] = before + 1
				if before == 0 and on_catch.is_valid():
					on_catch.call(t)
				Combat.hit(t, damage * (weigh.call(t, before) if weigh.is_valid() else 1.0), elem, Vector3.ZERO, true, true)
	if _t >= duration:
		queue_free()
