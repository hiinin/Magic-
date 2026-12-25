class_name SpellZone
extends Node3D
## Área que fica no chão por um tempo e fere quem está nela a cada `tick`:
## chão em chamas, gelo, fio elétrico, nuvem de vapor. Vale um círculo ou uma
## linha de pontos (muralha, rastro do dash).

var points: Array[Vector3] = []
var radius := 1.0
var duration := 2.0
var tick := 0.5
var damage := 3.0
var element := Elements.FOGO
## Elementos que se alternam a cada pulso (fusões); vazio = só `element`.
var marks: Array[StringName] = []

var _t := 0.0
var _next := 0.0
var _count := 0


## Zona redonda já com a marca no chão. `mode` < 0: sem marca.
static func spawn(parent: Node, pos: Vector3, r: float, time: float, every: float, dmg: float,
		elem: StringName, mode := -1) -> SpellZone:
	var z := line(parent, [pos], r, time, every, dmg, elem)
	if mode >= 0:
		var a := Elements.color(elem)
		var b := Elements.color(elem, "dark")
		if mode == ElementFx.Ground.FROST:
			a = Color(0.75, 0.93, 1.0)
			b = Elements.color(elem)
		ElementFx.ground(parent, pos, r, mode, a, b, time)
	return z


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
	return z


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_next += tick
		var elem := element if marks.is_empty() else marks[_count % marks.size()]
		_count += 1
		for t: Node3D in Combat.targets(self):
			for p: Vector3 in points:
				if Combat.flat_distance(t.global_position, p) <= radius + 0.3:
					Combat.hit(t, damage, elem, Vector3.ZERO, true, true)
					break
	if _t >= duration:
		queue_free()
