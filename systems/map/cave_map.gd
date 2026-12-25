@tool
class_name CaveMap
extends Node3D
## Caverna vazia no estilo Core Keeper, gerada por código: chão de terra,
## paredes em blocos (topo escuro + frente com textura), tochas e colisão.
##
## Cada bloco mede 1 x 1 unidade. O centro do mapa (0, 0, 0) é sempre chão:
## o jogador nasce ali. As bordas são rocha maciça, que some no escuro.
## Mudar os valores no Inspector gera a caverna de novo (também no editor).

const FLOOR_SHADER := preload("res://shaders/cave_floor.gdshader")
const WALL_SHADER := preload("res://shaders/cave_wall.gdshader")
const TorchScript := preload("res://systems/map/torch.gd")

## Tamanho total da grade, em blocos.
@export var map_size := Vector2i(64, 52):
	set(v):
		map_size = v
		_queue_build()
## Tamanho da área aberta (uma elipse de borda irregular).
@export var cave_size := Vector2(32.0, 24.0):
	set(v):
		cave_size = v
		_queue_build()
@export var map_seed := 7:
	set(v):
		map_seed = v
		_queue_build()
@export var wall_height := 1.0:
	set(v):
		wall_height = v
		_queue_build()
@export_range(0, 16) var torch_count := 8:
	set(v):
		torch_count = v
		_queue_build()
## Montinhos de rocha soltos dentro da caverna.
@export_range(0, 8) var rock_count := 3:
	set(v):
		rock_count = v
		_queue_build()

const MAX_DEPTH := 6.0  # profundidade na rocha guardada na textura do mapa

var _grid := PackedByteArray()  # 1 = parede, 0 = chão
var _queued := false


func _ready() -> void:
	build()


func build() -> void:
	_queued = false
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_generate()
	var tex := _make_map_texture()
	_build_floor(tex)
	_build_walls(tex)
	_build_collision()
	_place_torches()


func is_wall(x: int, z: int) -> bool:
	if x < 0 or z < 0 or x >= map_size.x or z >= map_size.y:
		return true
	return _grid[z * map_size.x + x] == 1


## Centro do bloco (x, z) no mundo.
func cell_center(x: int, z: int) -> Vector3:
	return Vector3(x - map_size.x * 0.5 + 0.5, 0.0, z - map_size.y * 0.5 + 0.5)


func _queue_build() -> void:
	if _queued or not is_inside_tree():
		return
	_queued = true
	build.call_deferred()


func _set_cell(x: int, z: int, v: int) -> void:
	if x >= 0 and z >= 0 and x < map_size.x and z < map_size.y:
		_grid[z * map_size.x + x] = v


# ---------------------------------------------------------------- geração

func _generate() -> void:
	var w := map_size.x
	var h := map_size.y
	_grid.resize(w * h)
	var noise := FastNoiseLite.new()
	noise.seed = map_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	var half := cave_size * 0.5

	# elipse com borda irregular
	for z in h:
		for x in w:
			var p := cell_center(x, z)
			var e := Vector2(p.x / half.x, p.z / half.y).length()
			var n := noise.get_noise_2d(x, z) * 0.32
			_grid[z * w + x] = 0 if e + n < 1.0 else 1
	for i in 2:
		_smooth()

	# montinhos de rocha soltos, longe do centro
	for i in rock_count:
		var ang := TAU * (i + rng.randf_range(0.2, 0.8)) / float(rock_count) + 0.6
		var r := rng.randf_range(0.5, 0.66)
		var c := Vector2(cos(ang) * half.x * r, sin(ang) * half.y * r)
		_rock_blob(c, rng)

	_carve_circle(Vector2.ZERO, 4.5)
	_keep_connected()
	for x in w:
		_set_cell(x, 0, 1)
		_set_cell(x, h - 1, 1)
	for z in h:
		_set_cell(0, z, 1)
		_set_cell(w - 1, z, 1)


## Autômato celular: tira pontas soltas e buracos de 1 bloco.
func _smooth() -> void:
	var w := map_size.x
	var h := map_size.y
	var out := _grid.duplicate()
	for z in range(1, h - 1):
		for x in range(1, w - 1):
			var n := 0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if (dx != 0 or dz != 0) and _grid[(z + dz) * w + x + dx] == 1:
						n += 1
			if n >= 5:
				out[z * w + x] = 1
			elif n <= 2:
				out[z * w + x] = 0
	_grid = out


func _world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x + map_size.x * 0.5), floori(p.y + map_size.y * 0.5))


func _rock_blob(center: Vector2, rng: RandomNumberGenerator) -> void:
	var c := _world_to_cell(center)
	_set_cell(c.x, c.y, 1)
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1)]
	var cur := c
	for i in rng.randi_range(2, 4):
		cur += dirs[rng.randi() % dirs.size()]
		_set_cell(cur.x, cur.y, 1)


func _carve_circle(center: Vector2, radius: float) -> void:
	for z in map_size.y:
		for x in map_size.x:
			var p := cell_center(x, z)
			if Vector2(p.x, p.z).distance_to(center) <= radius:
				_grid[z * map_size.x + x] = 0


## Chão que não se liga ao centro vira rocha (sem bolsões presos).
func _keep_connected() -> void:
	var w := map_size.x
	var h := map_size.y
	var seen := PackedByteArray()
	seen.resize(w * h)
	var start := _world_to_cell(Vector2.ZERO)
	var queue: Array[Vector2i] = [start]
	seen[start.y * w + start.x] = 1
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := cur + o
			if is_wall(n.x, n.y) or seen[n.y * w + n.x] == 1:
				continue
			seen[n.y * w + n.x] = 1
			queue.append(n)
	for i in w * h:
		if seen[i] == 0:
			_grid[i] = 1


# ---------------------------------------------------------------- malhas

## Textura com 1 pixel por bloco, lida pelos shaders do chão e da parede:
## R = parede (1) ou chão (0); B = profundidade na rocha (distância até o chão).
func _make_map_texture() -> ImageTexture:
	var w := map_size.x
	var h := map_size.y
	var depth := PackedInt32Array()
	depth.resize(w * h)
	depth.fill(-1)
	var queue: Array[Vector2i] = []
	for z in h:
		for x in w:
			if not is_wall(x, z):
				depth[z * w + x] = 0
				queue.append(Vector2i(x, z))
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		var d := depth[cur.y * w + cur.x]
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
				Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n := cur + o
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or depth[n.y * w + n.x] != -1:
				continue
			depth[n.y * w + n.x] = d + 1
			queue.append(n)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for z in h:
		for x in w:
			var dd := depth[z * w + x]
			var dv := MAX_DEPTH if dd < 0 else minf(float(dd), MAX_DEPTH)
			img.set_pixel(x, z, Color(1.0 if is_wall(x, z) else 0.0, 0.0, dv / MAX_DEPTH, 1.0))
	return ImageTexture.create_from_image(img)


func _map_rect() -> Vector4:
	return Vector4(-map_size.x * 0.5, -map_size.y * 0.5, map_size.x, map_size.y)


func _build_floor(tex: Texture2D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(map_size)
	var mat := ShaderMaterial.new()
	mat.shader = FLOOR_SHADER
	mat.set_shader_parameter("map_lin", tex)
	mat.set_shader_parameter("map_rect", _map_rect())
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Uma malha só para todas as paredes, com apenas as faces que encostam no
## chão (as faces escondidas entre dois blocos não existem).
func _build_walls(tex: Texture2D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := map_size.x
	var h := map_size.y
	var y1 := wall_height
	for z in h:
		for x in w:
			if not is_wall(x, z):
				continue
			var x0 := x - w * 0.5
			var x1 := x0 + 1.0
			var z0 := z - h * 0.5
			var z1 := z0 + 1.0
			_quad(st, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP)
			if not is_wall(x, z + 1):
				_quad(st, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3.BACK)
			if not is_wall(x, z - 1):
				_quad(st, Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3.FORWARD)
			if not is_wall(x + 1, z):
				_quad(st, Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3.RIGHT)
			if not is_wall(x - 1, z):
				_quad(st, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3.LEFT)
	var mat := ShaderMaterial.new()
	mat.shader = WALL_SHADER
	mat.set_shader_parameter("map_near", tex)
	mat.set_shader_parameter("map_lin", tex)
	mat.set_shader_parameter("map_rect", _map_rect())
	mat.set_shader_parameter("wall_height", wall_height)
	var mi := MeshInstance3D.new()
	mi.name = "Walls"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


## Quadrado a-b-c-d (sentido horário visto de fora).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(v)


## Caixas de colisão só para a rocha que encosta no chão, juntando blocos
## vizinhos da mesma linha numa caixa só.
func _build_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	add_child(body)
	var w := map_size.x
	var h := map_size.y
	for z in h:
		var x := 0
		while x < w:
			if not _is_edge_wall(x, z):
				x += 1
				continue
			var start := x
			while x < w and _is_edge_wall(x, z):
				x += 1
			var run := x - start
			var shape := BoxShape3D.new()
			shape.size = Vector3(run, 3.0, 1.0)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.position = Vector3(start - w * 0.5 + run * 0.5, 1.0, z - h * 0.5 + 0.5)
			body.add_child(cs)


func _is_edge_wall(x: int, z: int) -> bool:
	if not is_wall(x, z):
		return false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if not is_wall(x + dx, z + dz):
				return true
	return false


# ---------------------------------------------------------------- tochas

## Tochas espalhadas pela borda da caverna, em ângulos iguais.
func _place_torches() -> void:
	for i in torch_count:
		var ang := TAU * i / float(torch_count) + 0.35
		var dir := Vector2(cos(ang), sin(ang))
		var pos := Vector2.ZERO
		var last_floor := Vector2.ZERO
		for step in 400:
			pos += dir * 0.25
			var c := _world_to_cell(pos)
			if is_wall(c.x, c.y):
				break
			last_floor = pos
		# recua um pouco da parede e encaixa no centro do bloco
		var spot := last_floor - dir * 0.6
		var cell := _world_to_cell(spot)
		if is_wall(cell.x, cell.y):
			continue
		var torch: Node3D = TorchScript.new()
		torch.name = "Torch%d" % i
		torch.position = cell_center(cell.x, cell.y)
		add_child(torch)
