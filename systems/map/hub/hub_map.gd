@tool
extends CaveMap
## Lobby em pedra escura, um salão só: forja, portão e deusa na parede do
## fundo, bonecos de treino no meio e o círculo onde os magos nascem embaixo à direita.
## À esquerda, um corredor com porta leva ao calabouço da Morte (a aposta).
## À direita, uma passagem leva à sala de tralhas, onde fica o mercador.
## Usa a grade, a colisão e as malhas da caverna; muda o desenho do mapa, os
## shaders e o que fica dentro.

const HubProps := preload("res://systems/map/hub/hub_props.gd")
const HUB_FLOOR := preload("res://shaders/hub_floor.gdshader")
const HUB_WALL := preload("res://shaders/hub_wall.gdshader")

## Salas redondas: [centro x, centro z, raio x, raio z].
const ROOMS := [
	[0.0, -2.0, 15.0, 10.0],   # salão, com os bonecos no meio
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

## Blocos que a parede curva corta: bloco -> pedaços de rocha que sobram dele.
var _cut := {}


func _generate() -> void:
	_grid.resize(map_size.x * map_size.y)
	_cut.clear()
	var ring := _round_outline()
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
			open = open or PASSAGE.has_point(at)
			if not open:
				var block := PackedVector2Array([at + Vector2(-0.5, -0.5), at + Vector2(0.5, -0.5), at + Vector2(0.5, 0.5), at + Vector2(-0.5, 0.5)])
				if not Geometry2D.intersect_polygons(block, ring).is_empty():
					var rock := Geometry2D.clip_polygons(block, ring)
					open = rock.is_empty()
					if not open:
						_cut[Vector2i(x, z)] = rock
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
		if not _cut.has(_world_to_cell(mid)):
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
	var ring := _round_outline()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in _cut:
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
	mi.material_override = mat


## No lugar das tochas da caverna, os móveis e luzes de cada canto.
func _place_torches() -> void:
	add_child(HubProps.furnish())
