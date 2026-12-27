@tool
extends Node3D
## Círculo dos magos, onde os jogadores nascem: uma claridade azul entra pelo
## alto e cai no meio dele, com pó de magia subindo dentro da luz.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const HubProps := preload("res://systems/map/hub/hub_props.gd")

## Fachos de luz: [x de onde vem, x onde cai, meia largura em cima, embaixo, cor].
const RAYS := [
	[-3.4, -1.7, 0.45, 0.9, "4a78ff"], [-1.5, -0.6, 0.6, 1.2, "6f9dff"], [0.3, 0.2, 0.75, 1.7, "a8c8ff"],
	[2.0, 0.9, 0.5, 1.1, "6f9dff"], [3.9, 1.9, 0.4, 0.8, "4a78ff"],
]
const HIGH := 8.5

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
		kit._ray(self, Vector3(r[0], HIGH, -4.2), Vector3(r[1], 0.05, 0.3 + 0.35 * (i % 2)), r[2], r[3], Color(r[4]), i * 5.0, 0.55, 1.25)
	_pool = Sculpt.glow_light(self, Vector3(0, 1.5, 0.5), Color("5a86ff"), 3.0, 5.0)
	_sky = Sculpt.glow_light(self, Vector3(0, 4.2, -0.6), Color("9ab8ff"), 3.0, 8.0)
	Sculpt.sparkles(self, Vector3(0, 1.7, 0), Vector3(2.0, 1.7, 1.7), [Color("a8d0ff"), Color("5a8cff")], 46, 0.065, 4.5, 0.4)


## A claridade respira devagar.
func _process(delta: float) -> void:
	_t += delta
	_pool.light_energy = 3.0 + 0.5 * sin(_t * 1.3)
	_sky.light_energy = 3.0 + 0.3 * sin(_t * 0.7 + 1.0)
