@tool
extends CaveMap
## Lobby em pedra escura, um salão só: forja, portão e deusa na parede do
## fundo, bonecos de treino no meio, cassino embaixo à esquerda e o círculo onde
## os magos nascem embaixo à direita. Usa a grade, a colisão e as malhas da
## caverna; muda o desenho do mapa, os shaders e o que fica dentro.

const HubProps := preload("res://systems/map/hub/hub_props.gd")
const HUB_FLOOR := preload("res://shaders/hub_floor.gdshader")
const HUB_WALL := preload("res://shaders/hub_wall.gdshader")

## Salas redondas: [centro x, centro z, raio x, raio z].
const ROOMS := [
	[0.0, -2.0, 15.0, 10.0],   # salão, com os bonecos no meio
	[-10.4, -9.4, 5.9, 5.0],   # forja
	[0.0, -11.4, 4.8, 3.6],    # portão
	[10.4, -9.0, 6.0, 5.2],    # deusa
	[14.6, -1.8, 4.5, 4.0],    # mercador
	[-9.4, 4.4, 6.0, 4.8],     # cassino
	[8.6, 4.9, 6.2, 5.4],      # onde os magos nascem
]


func _generate() -> void:
	_grid.resize(map_size.x * map_size.y)
	for z in map_size.y:
		for x in map_size.x:
			var p := cell_center(x, z)
			var open := false
			for r: Array in ROOMS:
				open = open or Vector2((p.x - r[0]) / r[2], (p.z - r[1]) / r[3]).length() < 1.0
			_grid[z * map_size.x + x] = 0 if open else 1
	_smooth()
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
