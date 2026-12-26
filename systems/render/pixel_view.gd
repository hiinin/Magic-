class_name PixelView
extends Control
## Mostra o mundo 3D renderizado numa resolução baixa e ampliado sem
## suavizar: cada pixel do jogo vira um bloco de N x N pixels da tela, com N
## inteiro (pixels sempre quadrados e do mesmo tamanho).
##
## A câmera anda de pixel em pixel do jogo; o resto de pixel que sobra é
## compensado aqui, deslocando a imagem. Resultado: pixels estáveis e
## rolagem suave.

## Altura aproximada da imagem do jogo, em pixels do jogo.
@export var target_height := 270
@export var viewport: SubViewport
@export var camera: PixelCamera

var pixel_scale := 1

## A PixelView em uso (para quem precisa saber onde o mouse aponta no mundo).
static var current: PixelView


func _ready() -> void:
	current = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = false
	viewport.scaling_3d_scale = 1.0
	viewport.positional_shadow_atlas_size = 4096
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var win := get_viewport().get_visible_rect().size
	pixel_scale = maxi(1, roundi(win.y / float(target_height)))
	# 1 pixel de folga em cada lado (para o deslocamento) e tamanho par (o
	# centro da câmera cai na divisa entre pixels)
	var w := ceili(win.x / pixel_scale) + 2
	var h := ceili(win.y / pixel_scale) + 2
	w += w % 2
	h += h % 2
	viewport.size = Vector2i(w, h)
	if camera:
		camera.set_view_height(h)


func _exit_tree() -> void:
	if current == self:
		current = null


## Ponto do mundo, na altura `height`, que está embaixo do cursor do mouse
## (desfaz a ampliação e o deslocamento de subpixel). null se não der.
func mouse_to_world(height: float) -> Variant:
	if camera == null or not camera.is_inside_tree():
		return null
	var vp := (get_local_mouse_position() - _draw_offset()) / float(pixel_scale)
	var from := camera.project_ray_origin(vp)
	var dir := camera.project_ray_normal(vp)
	return Plane(Vector3.UP, height).intersects_ray(from, dir)


## Onde um ponto do mundo aparece na janela (o contrário de mouse_to_world).
func world_to_screen(point: Vector3) -> Vector2:
	return get_global_transform() * (camera.unproject_position(point) * pixel_scale + _draw_offset())


func _draw_offset() -> Vector2:
	var sub := camera.subpixel if camera else Vector2.ZERO
	return ((Vector2(-sub.x, sub.y) - Vector2.ONE) * pixel_scale).round()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(viewport.get_texture(), Rect2(_draw_offset(), Vector2(viewport.size) * pixel_scale), false)
