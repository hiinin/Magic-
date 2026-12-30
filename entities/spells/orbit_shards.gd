class_name OrbitShards
extends Node3D
## Passiva do gelo puro: estilhaços giram em volta do mago e ferem (e esfriam)
## quem encostar. São três; com a Coroa de Estilhaços, seis em dois anéis que
## giram ao contrário. Cada um vai deitado para a frente, com a ponta no sentido da
## volta, como uma lâmina. Fica como filho do Player e cresce com a área.

const RADIUS := 1.15
const OUTER := 1.75      # raio do segundo anel
const HIT_EVERY := 0.8
const LEAN := 0.95       # quanto a ponta deita para a frente, em radianos

## Quantos estilhaços. Mude antes de pôr na cena.
var count := 3

var _t := 0.0
var _shards: Array[Node3D] = []
var _next := {}


func _ready() -> void:
	for i in count:
		var holder := Node3D.new()
		add_child(holder)
		_crystal(holder)
		var trail := ElementFx.particles([Color(1.0, 1.0, 1.0), Color(0.62, 0.9, 1.0), Color(0.2, 0.5, 0.95, 0.0)],
				12, 0.42, 0.07, ElementFx.Shape.DIAMOND, 1.4)
		ElementFx.shrink(trail, 1.0, 0.1)
		holder.add_child(trail)
		trail.emitting = true
		_shards.append(holder)


## Um cristal de quatro lados: três faces de tons diferentes, como nas folhas.
func _crystal(holder: Node3D) -> void:
	const TOP := Vector3(0.0, 0.3, 0.0)
	const LOW := Vector3(0.0, -0.2, 0.0)
	var side := [Vector3(0.12, 0.02, 0.0), Vector3(0.0, 0.02, 0.12), Vector3(-0.12, 0.02, 0.0), Vector3(0.0, 0.02, -0.12)]
	var tones := [Color("ffffff"), Color("b4eeff"), Color("4fb0e8"), Color("7fd6fa")]
	for i in 4:
		var a: Vector3 = side[i]
		var b: Vector3 = side[(i + 1) % 4]
		var mesh := ArrayMesh.new()
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = PackedVector3Array([TOP, a, b, LOW, b, a])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		var face := MeshInstance3D.new()
		face.mesh = mesh
		face.material_override = ElementFx.flat_material(tones[i], 1.35)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(face)


func _process(delta: float) -> void:
	_t += delta
	var area := Combat.area_mult
	for i in _shards.size():
		var inner := i % 2 == 0 or count <= 3
		var per_ring := count if count <= 3 else count / 2
		var slot := i if count <= 3 else i / 2
		var a := _t * (2.6 if inner else -2.0) + TAU * slot / per_ring
		var reach := (RADIUS if inner else OUTER) * area
		var shard := _shards[i]
		shard.position = Vector3(cos(a) * reach, 0.75 + sin(_t * 4.0 + i * 2.0) * 0.1, sin(a) * reach)
		# a ponta (o topo do cristal) segue a volta; ele gira em torno de si mesmo
		var way := Vector3(-sin(a), 0.0, cos(a)) * (1.0 if inner else -1.0)
		var tip := Vector3.UP.slerp(way, LEAN / (PI * 0.5))
		shard.basis = (Basis(Quaternion(Vector3.UP, tip)) * Basis(Vector3.UP, _t * 5.0)).scaled(Vector3.ONE * area)
		for t: Node3D in Combat.targets(self):
			if Combat.flat_distance(t.global_position, shard.global_position) <= 0.12 * area + 0.3 \
					and _t >= _next.get(t, 0.0):
				_next[t] = _t + HIT_EVERY
				Combat.hit(t, 6.0, Elements.GELO, t.global_position - global_position)
				StormSpells.spark(get_parent().get_parent(), shard.global_position, Elements.GELO)
