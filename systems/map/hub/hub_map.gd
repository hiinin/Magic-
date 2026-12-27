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
	[-28.0, 1.0, 6.8, 6.2],    # calabouço
	[8.6, 4.9, 6.2, 5.4],      # onde os magos nascem
]
## Corredor até o calabouço: x, z, largura, profundidade.
const CORRIDOR := Rect2(-23.0, -1.0, 10.0, 4.0)
## Passagem até a sala de tralhas, e a sala: x 21 a 30, z -9 a 2.
const JUNK := [Rect2(15.0, -5.8, 13.0, 7.0), Rect2(21.0, -8.8, 9.0, 10.6)]
## A parede do fundo do calabouço é reta.
const CELLS_Z := -3.0


func _generate() -> void:
	_grid.resize(map_size.x * map_size.y)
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
			for r: Rect2 in JUNK:
				open = open or r.has_point(at)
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
	super(tex)
	_swap(get_node("Walls"), HUB_WALL)


## Troca só o desenho: a malha e a textura do mapa são as mesmas.
func _swap(mi: MeshInstance3D, shader: Shader) -> void:
	var old := mi.material_override as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for id: String in ["map_lin", "map_near", "map_rect", "wall_height"]:
		var value: Variant = old.get_shader_parameter(id)
		if value != null:
			mat.set_shader_parameter(id, value)
	mi.material_override = mat


## No lugar das tochas da caverna, os móveis e luzes de cada canto.
func _place_torches() -> void:
	add_child(HubProps.furnish())
