class_name ArcField
extends Node3D
## Raios que ficam estalando num lugar por um tempo: dentro de um círculo ou
## ligando uma sequência de pontos (a jaula). Só visual: o dano é do SpellZone.

var element := Elements.RAIO
var radius := 1.0
## Com pontos: liga cada um ao próximo, e o último ao primeiro.
var points := PackedVector3Array()
var duration := 2.0
var every := 0.12
var width := 0.05
var height := 0.3

var _t := 0.0
var _next := 0.0


static func circle(parent: Node, pos: Vector3, r: float, elem: StringName, time: float, interval := 0.12) -> ArcField:
	var field := ArcField.new()
	field.element = elem
	field.radius = r
	field.duration = time
	field.every = interval
	parent.add_child(field)
	field.global_position = pos
	return field


## Fios que não se apagam até o fim, ligando os pontos em volta.
static func fence(parent: Node, pts: PackedVector3Array, elem: StringName, time: float, up := 0.8) -> void:
	for i in pts.size():
		var a := pts[i] + Vector3.UP * up
		var b := pts[(i + 1) % pts.size()] + Vector3.UP * up
		LightningArc.spawn(parent, a, b, elem, 0.075, time).jitter = 0.3


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_next = every * randf_range(0.6, 1.4)
		var a := _spot()
		var b := _spot()
		if a.distance_to(b) > radius * 0.4:
			LightningArc.spawn(get_parent(), a, b, element, width, 0.12).jitter = 0.2
	if _t >= duration:
		queue_free()


func _spot() -> Vector3:
	var a := randf() * TAU
	return global_position + Vector3(cos(a), 0.0, sin(a)) * radius * sqrt(randf()) + Vector3.UP * randf() * height
