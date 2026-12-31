@tool
extends CaveMap
## Lobby em pedra escura, um salão só: forja, portão e deusa na parede do
## fundo, a fonte no meio e o círculo onde os magos nascem embaixo à direita.
## À esquerda, um corredor com porta leva ao calabouço da Morte (a aposta).
## À direita, uma passagem leva à sala de tralhas, onde fica o mercador.
## Embaixo, um corredor com portinha de saloon leva ao treino, com os bonecos.
## Usa a grade, a colisão e as malhas da caverna; muda o desenho do mapa, os
## shaders e o que fica dentro.

const HubProps := preload("res://systems/map/hub/hub_props.gd")
const HubYard := preload("res://systems/map/hub/hub_yard.gd")
const HUB_FLOOR := preload("res://shaders/hub_floor.gdshader")
const HUB_WALL := preload("res://shaders/hub_wall.gdshader")

## Salas redondas: [centro x, centro z, raio x, raio z].
const ROOMS := [
	[0.0, -2.0, 15.0, 10.0],   # salão, com a fonte no meio
	[-10.4, -9.4, 5.9, 5.0],   # forja
	[0.0, -11.4, 4.8, 3.6],    # portão
	[14.6, -1.8, 4.5, 4.0],    # entrada da passagem do mercador
	[13.5, -5.0, 3.4, 2.6],    # canto entre a capela da deusa e essa passagem
	[-28.0, 1.0, 6.8, 6.2],    # calabouço
	[8.6, 4.9, 6.2, 5.4],      # onde os magos nascem
]
## Corredor até o calabouço: x, z, largura, profundidade.
const CORRIDOR := Rect2(-23.0, -1.0, 10.0, 4.0)
## Passagem até a sala de tralhas. A sala é redonda, com parede curva.
const PASSAGE := Rect2(15.0, -5.0, 8.0, 5.0)
const ROUND_SIDES := 72
## A parede do fundo do calabouço é reta.
const CELLS_Z := -3.0
## Pontos por bloco no desenho do contorno do treino.
const YARD_DETAIL := 3

## Blocos que a parede curva ou o contorno do treino cortam: bloco -> pedaços de rocha que sobram.
var _cut := {}
## Quais deles são do treino.
var _yard_cut := {}
var _yard_tex: ImageTexture


func _generate() -> void:
	_grid.resize(map_size.x * map_size.y)
	_cut.clear()
	_yard_cut.clear()
	var rings := [_round_outline(), HubYard.outline()]
	var boxes := rings.map(_around)
	var inside := PackedVector2Array()
	for p: Vector2 in HubProps.APSE:
		inside.append(p + Vector2(HubProps.SANCTUARY.x, HubProps.SANCTUARY.z))
	var around: PackedVector2Array = Geometry2D.offset_polygon(inside, 1.6)[0]
	for z in map_size.y:
		for x in map_size.x:
			var p := cell_center(x, z)
			var at := Vector2(p.x, p.z)
			var open := CORRIDOR.has_point(at)
			for r: Array in ROOMS:
				open = open or Vector2((p.x - r[0]) / r[2], (p.z - r[1]) / r[3]).length() < 1.0
			open = open or PASSAGE.has_point(at) or HubYard.LANE.has_point(at)
			for i in rings.size():
				if open:
					break
				if not (boxes[i] as Rect2).has_point(at):
					continue
				var ring: PackedVector2Array = rings[i]
				var block := PackedVector2Array([at + Vector2(-0.5, -0.5), at + Vector2(0.5, -0.5), at + Vector2(0.5, 0.5), at + Vector2(-0.5, 0.5)])
				if not Geometry2D.intersect_polygons(block, ring).is_empty():
					var rock := Geometry2D.clip_polygons(block, ring)
					open = rock.is_empty()
					if not open:
						_cut[Vector2i(x, z)] = rock
						if i == 1:
							_yard_cut[Vector2i(x, z)] = true
					break
			if p.x < -20.0 and p.z < CELLS_Z:
				open = false
			# a capela da deusa: aberta por dentro, rocha encostada nos vitrais
			if Geometry2D.is_point_in_polygon(at, inside):
				open = true
			elif p.z < HubProps.SANCTUARY.z + 0.2 and Geometry2D.is_point_in_polygon(at, around):
				open = false
			_grid[z * map_size.x + x] = 0 if open else 1
	_keep_connected()


func _build_floor(tex: Texture2D) -> void:
	super(tex)
	_swap(get_node("Floor"), HUB_FLOOR)


func _build_walls(tex: Texture2D) -> void:
	_fill_cut(0)
	super(tex)
	_fill_cut(1)
	_swap(get_node("Walls"), HUB_WALL)
	var curve := MeshInstance3D.new()
	curve.name = "RoundWall"
	curve.mesh = _round_mesh()
	curve.material_override = (get_node("Walls") as MeshInstance3D).material_override
	add_child(curve)


func _build_collision() -> void:
	_fill_cut(0)
	super()
	_fill_cut(1)
	var body := get_node("Collision")
	var ring := _round_outline()
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var mid := (a + b) * 0.5
		if not _cut.has(_world_to_cell(mid)) or a.distance_to(b) < 0.01:
			continue
		var out := (b - a).orthogonal().normalized()
		if out.dot(mid - ring[0].lerp(ring[ring.size() / 2], 0.5)) < 0.0:
			out = -out
		var shape := BoxShape3D.new()
		shape.size = Vector3(a.distance_to(b) + 0.05, 3.0, 0.8)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(mid.x + out.x * 0.4, 1.0, mid.y + out.y * 0.4)
		cs.rotation.y = -(b - a).angle()
		body.add_child(cs)
	# no treino, cada pedaço de rocha é sólido do jeito que se vê
	for c: Vector2i in _yard_cut:
		for rock: PackedVector2Array in _cut[c]:
			for part: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(rock):
				var points := PackedVector3Array()
				for p in part:
					points.append(Vector3(p.x, -0.5, p.y))
					points.append(Vector3(p.x, 2.5, p.y))
				var shape := ConvexPolygonShape3D.new()
				shape.points = points
				var cs := CollisionShape3D.new()
				cs.shape = shape
				body.add_child(cs)


## Contorno da sala redonda no mapa.
func _round_outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in ROUND_SIDES:
		var p := HubProps.Junk.rim(360.0 * i / ROUND_SIDES, 0.0) + HubProps.JUNK_ROOM
		out.append(Vector2(p.x, p.z))
	return out


## Tira (0) ou devolve (1) os blocos cortados: a parede curva entra no lugar deles.
func _fill_cut(value: int) -> void:
	for c: Vector2i in _cut:
		_set_cell(c.x, c.y, value)


## O que sobrou de cada bloco cortado: o topo e as faces que dão para o chão.
func _round_mesh() -> ArrayMesh:
	var rings := [_round_outline(), HubYard.outline()]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in _cut:
		var ring: PackedVector2Array = rings[1 if _yard_cut.has(c) else 0]
		for rock: PackedVector2Array in _cut[c]:
			st.set_normal(Vector3.UP)
			for i in Geometry2D.triangulate_polygon(rock):
				st.add_vertex(Vector3(rock[i].x, wall_height, rock[i].y))
			for i in rock.size():
				var a := rock[i]
				var b := rock[(i + 1) % rock.size()]
				var out := (b - a).orthogonal().normalized()
				if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.01, rock):
					out = -out
				var beyond := (a + b) * 0.5 + out * 0.02
				var cell := _world_to_cell(beyond)
				if is_wall(cell.x, cell.y) and not Geometry2D.is_point_in_polygon(beyond, ring):
					continue
				_quad(st, Vector3(a.x, wall_height, a.y), Vector3(b.x, wall_height, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3(out.x, 0, out.y))
	return st.commit()


## Troca só o desenho: a malha e a textura do mapa são as mesmas.
func _swap(mi: MeshInstance3D, shader: Shader) -> void:
	var old := mi.material_override as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for id: String in ["map_lin", "map_near", "map_rect", "wall_height"]:
		var value: Variant = old.get_shader_parameter(id)
		if value != null:
			mat.set_shader_parameter(id, value)
	mat.set_shader_parameter("round_room", Vector4(HubProps.JUNK_ROOM.x, HubProps.JUNK_ROOM.z, HubProps.Junk.HALF.x, HubProps.Junk.HALF.y))
	mat.set_shader_parameter("yard_map", _yard_map())
	var box := _around(HubYard.outline())
	mat.set_shader_parameter("yard_rect", Vector4(box.position.x, box.position.y, box.size.x, box.size.y))
	mat.set_shader_parameter("yard_lane", Vector4(HubYard.LANE.position.x, HubYard.LANE.position.y, HubYard.LANE.size.x, HubYard.LANE.size.y))
	mi.material_override = mat


## Retângulo em volta de um contorno, com um bloco de folga.
static func _around(ring: PackedVector2Array) -> Rect2:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	return box.grow(1.0)


## O treino visto de cima, para os shaders: a quantos blocos da rocha está cada
## ponto do chão dele; fora, um número negativo.
func _yard_map() -> ImageTexture:
	if _yard_tex:
		return _yard_tex
	var ring := HubYard.outline()
	var box := _around(ring)
	var size := Vector2i((box.size * YARD_DETAIL).ceil())
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RF)
	for y in size.y:
		for x in size.x:
			var p := box.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(size) * box.size
			var near := 9.0
			for i in ring.size():
				near = minf(near, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % ring.size()])))
			near = sqrt(near)
			img.set_pixel(x, y, Color(near if Geometry2D.is_point_in_polygon(p, ring) else -near, 0, 0))
	_yard_tex = ImageTexture.create_from_image(img)
	return _yard_tex


## No lugar das tochas da caverna, os móveis e luzes de cada canto.
func _place_torches() -> void:
	add_child(HubProps.furnish())
