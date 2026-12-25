class_name ScreenFx
extends CanvasLayer
## Efeitos na tela inteira: clarão e escurecimento (supremas).

static var current: ScreenFx

var _flash: ColorRect
var _dim: ColorRect


func _ready() -> void:
	current = self
	layer = 2
	_dim = _rect(Color(0.03, 0.01, 0.09))
	_flash = _rect(Color.WHITE)


static func flash(col: Color, alpha := 0.6, time := 0.35) -> void:
	if current == null:
		return
	current._flash.color = Color(col, alpha)
	current._flash.create_tween().tween_property(current._flash, "color:a", 0.0, time)


static func darken(alpha: float, hold: float, fade := 0.4) -> void:
	if current == null:
		return
	var tw := current._dim.create_tween()
	tw.tween_property(current._dim, "color:a", alpha, fade)
	tw.tween_interval(hold)
	tw.tween_property(current._dim, "color:a", 0.0, fade)


func _rect(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(col, 0.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	return r
