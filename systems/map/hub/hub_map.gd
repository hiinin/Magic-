@tool
extends CaveMap
## Lobby em pedra escura: uma praça com a Fonte no meio, um canto para cada
## vendedor e, embaixo, o círculo dos magos. Usa a grade, a colisão e as malhas
## da caverna; muda o desenho do mapa, os shaders e o que fica dentro.

const HubProps := preload("res://systems/map/hub/hub_props.gd")
const HUB_FLOOR := preload("res://shaders/hub_floor.gdshader")
const HUB_WALL := preload("res://shaders/hub_wall.gdshader")

## Salas redondas: [centro x, centro z, raio x, raio z].
const ROOMS := [
	[0.0, -0.4, 9.4, 6.8],     # praça da Fonte
	[0.0, -8.4, 3.7, 3.4],     # penhorista
	[9.2, -5.6, 4.5, 4.2],     # boticária
	[-9.8, -5.6, 5.0, 4.7],    # forja
	[10.2, 3.6, 3.9, 3.6],     # crupiê
	[-10.2, 3.6, 3.9, 3.6],    # escriba
	[0.0, 9.6, 5.6, 5.0],      # círculo dos magos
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
