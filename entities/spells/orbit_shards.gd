class_name OrbitShards
extends Node3D
## Passiva do gelo puro: três estilhaços giram em volta do mago e ferem (e
## esfriam) quem encostar. Fica como filho do Player e cresce com a área.

const RADIUS := 1.15
const HIT_EVERY := 0.8

var _t := 0.0
var _shards: Array[Node3D] = []
var _next := {}


func _ready() -> void:
	for i in 3:
		var holder := Node3D.new()
		add_child(holder)
		for s: int in [1, -1]:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.1
			cone.height = 0.24
			cone.radial_segments = 4
			cone.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = cone
			mi.material_override = ElementFx.flat_material(
					Color(0.9, 0.99, 1.0) if s > 0 else Color(0.45, 0.76, 1.0), 1.4)
			mi.position.y = 0.12 * s
			mi.scale.y = s
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)
		var trail := ElementFx.particles([Color(0.8, 0.95, 1.0), Color(0.2, 0.45, 0.9, 0.0)],
				10, 0.3, 0.09, ElementFx.Shape.DIAMOND, 1.4)
		ElementFx.shrink(trail, 1.0, 0.1)
		holder.add_child(trail)
		trail.emitting = true
		_shards.append(holder)


func _process(delta: float) -> void:
	_t += delta
	var area := Combat.area_mult
	for i in _shards.size():
		var a := _t * 2.6 + TAU * i / _shards.size()
		var shard := _shards[i]
		shard.position = Vector3(cos(a) * RADIUS * area, 0.75 + sin(_t * 4.0 + i * 2.0) * 0.1, sin(a) * RADIUS * area)
		shard.scale = Vector3.ONE * area
		shard.rotation.y = _t * 5.0
		for t: Node3D in Combat.targets(self):
			if Combat.flat_distance(t.global_position, shard.global_position) <= 0.12 * area + 0.3 \
					and _t >= _next.get(t, 0.0):
				_next[t] = _t + HIT_EVERY
				Combat.hit(t, 6.0, Elements.GELO, t.global_position - global_position)
				StormSpells.spark(get_parent().get_parent(), shard.global_position, Elements.GELO)
