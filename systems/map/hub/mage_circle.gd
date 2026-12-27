@tool
extends Node3D
## Círculo dos magos, onde os jogadores nascem: uma claridade azul entra de
## fora do mapa, pela direita e por baixo, em fachos paralelos que atravessam o
## círculo, com pó de magia subindo dentro da luz.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const HubProps := preload("res://systems/map/hub/hub_props.gd")

## Do chão até a origem da luz. Na tela isso dá 30 graus, vindo de baixo à direita.
const FROM := Vector3(14.0, 8.4, 17.8)
## Para a câmera: os fachos ficam na frente do chão e das paredes.
const TO_CAMERA := Vector3(0, 0.766, 0.643)
## Fachos de luz: [x e z onde cai, meia largura na origem, no chão, cor].
const RAYS := [
	[0.5, -3.3, 0.6, 0.85, "4a78ff"], [-1.4, -1.8, 0.8, 1.2, "a8c8ff"], [-2.4, 0.3, 0.75, 1.15, "8fb4ff"], [-4.7, 0.3, 0.45, 0.7, "4a78ff"],
	# os finos, entre os grandes e por fora deles
	[1.9, -4.5, 0.25, 0.4, "6f9dff"], [0.2, -2.3, 0.22, 0.34, "dcecff"], [-1.9, -0.7, 0.24, 0.38, "dcecff"], [-3.0, 0.9, 0.22, 0.36, "a8c8ff"],
	[-3.9, 2.1, 0.5, 0.75, "6f9dff"], [-6.3, 0.9, 0.24, 0.4, "4a78ff"], [3.0, -5.6, 0.4, 0.6, "3a62e0"],
]

var _t := 0.0
var _pool: OmniLight3D
var _sky: OmniLight3D


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	HubProps.decal(self, position, Vector3.ZERO, Vector2(2.75, 2.75), 0, {})
	var kit := HubProps.new()
	for i in RAYS.size():
		var r: Array = RAYS[i]
		var at := Vector3(r[0], 0.05, r[1]) + TO_CAMERA * 1.8
		kit._ray(self, at + FROM, at, r[2], r[3], Color(r[4]), i * 5.0, 0.3, 1.25)
	_pool = Sculpt.glow_light(self, Vector3(0, 1.5, 0.5), Color("5a86ff"), 3.0, 5.0)
	_sky = Sculpt.glow_light(self, Vector3(2.4, 4.2, 2.6), Color("9ab8ff"), 3.0, 8.5)
	Sculpt.sparkles(self, Vector3(0, 1.7, 0), Vector3(2.0, 1.7, 1.7), [Color("a8d0ff"), Color("5a8cff")], 46, 0.065, 4.5, 0.4)


## A claridade respira devagar.
func _process(delta: float) -> void:
	_t += delta
	_pool.light_energy = 3.0 + 0.5 * sin(_t * 1.3)
	_sky.light_energy = 3.0 + 0.3 * sin(_t * 0.7 + 1.0)
