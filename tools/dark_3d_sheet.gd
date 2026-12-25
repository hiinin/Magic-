extends SceneTree
## Fotografa os inimigos 3D (DarkModels) dentro do jogo, ao lado do mago, e
## monta a comparação com os sprites 2D. Precisa de janela:
##   godot --path . --script res://tools/dark_3d_sheet.gd
## Gera docs/imagens/basicos_3d_no_jogo.png e basicos_3d.png.

const GAME_FILE := "res://docs/imagens/basicos_3d_no_jogo.png"
const SHEET_FILE := "res://docs/imagens/basicos_3d.png"
const NAMES: Array[StringName] = [&"esqueleto", &"slime", &"morcego", &"cogumelo"]
## Recorte de cada foto de perto, em pixels do jogo.
const CUT := Vector2i(68, 66)

var _view: PixelView
var _world: Node3D
var _player: Node3D


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(60)
	_view = main.get_node("PixelView")
	_world = _view.viewport.get_node("World")
	_player = _world.get_node("Player")
	_world.get_node("TrainingDummy").visible = false
	await _game_shot()
	var closeups := await _closeups()
	await _sheet(closeups)
	quit(0)


## A tela do jogo de verdade: os modelos em volta do mago.
func _game_shot() -> void:
	# [tipo, forte, x, z, giro]
	var spots := [
		[&"esqueleto", false, -2.3, -0.1, 22.0],
		[&"esqueleto", true, 5.0, 0.3, -28.0],
		[&"slime", false, 2.1, 1.0, -18.0],
		[&"slime", true, -1.7, 2.6, 14.0],
		[&"cogumelo", false, -4.6, 1.3, 26.0],
		[&"morcego", false, 2.5, -1.9, -14.0],
	]
	var added: Array[Node3D] = []
	for s: Array in spots:
		var m := DarkModels.build(s[0], s[1])
		_world.add_child(m)
		m.global_position = _player.global_position * Vector3(1, 0, 1) + Vector3(s[2], 0, s[3])
		m.rotation_degrees.y = s[4]
		added.append(m)
	await _frames(12)
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var size := Vector2i(1152, 560)
	var at := (shot.get_size() - size) / 2 + Vector2i(0, 8)
	shot.get_region(Rect2i(at, size)).save_png(GAME_FILE)
	print("salvo ", GAME_FILE, " ", shot.get_size())
	for m in added:
		m.free()


## Cada modelo sozinho, de frente e virado, direto da imagem em baixa resolução.
func _closeups() -> Dictionary:
	var out := {}
	# esconde só o mago: a luz do jogador continua acesa para a foto
	var mage: MageModel
	for n: Node in _player.find_children("*", "Node3D", true, false):
		if n is MageModel:
			mage = n
	mage.visible = false
	var cam := _view.camera
	var spot := _player.global_position * Vector3(1, 0, 1)
	for n in NAMES:
		out[n] = []
		for pose: Array in [[false, 0.0], [false, 48.0], [true, 0.0]]:
			var m := DarkModels.build(n, pose[0])
			_world.add_child(m)
			m.global_position = spot
			m.rotation_degrees.y = pose[1]
			await _frames(6)
			await RenderingServer.frame_post_draw
			var low := _view.viewport.get_texture().get_image()
			var c := Vector2i(cam.unproject_position(spot + Vector3(0, 0.75, 0)))
			var cut := CUT if not pose[0] else Vector2i(86, 78)
			out[n].append(low.get_region(Rect2i(c - cut / 2, cut)))
			m.free()
	mage.visible = true
	return out


## Sprite 2D ao lado do modelo 3D, no mesmo tamanho de pixel.
func _sheet(closeups: Dictionary) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(1600, 1720)
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(page)
	var bg := ColorRect.new()
	bg.size = page.size
	bg.color = Color("140d18")
	page.add_child(bg)
	_text(page, "Inimigos em 3D", 800, 14, 56, Color("c8423a"))
	var cols := [220, 600, 990, 1380]
	var titles := ["2D (antes)", "3D de frente", "3D virado", "3D forte"]
	for i in 4:
		_text(page, titles[i], cols[i], 92, 30, Color.WHITE)
	var y := 140
	for n in NAMES:
		var row := ColorRect.new()
		row.position = Vector2(20, y)
		row.size = Vector2(1560, 376)
		row.color = Color("2c201e")
		page.add_child(row)
		var sprite := Image.load_from_file(ProjectSettings.globalize_path("res://art/enemies/%s.png" % n))
		_image(page, sprite, Vector2(cols[0], y + 170), 5.0)
		var shots: Array = closeups[n]
		_image(page, shots[0], Vector2(cols[1], y + 180), 5.0)
		_image(page, shots[1], Vector2(cols[2], y + 180), 5.0)
		_image(page, shots[2], Vector2(cols[3], y + 180), 4.4)
		_text(page, String(n).capitalize(), 220, y + 324, 36, Color.WHITE)
		y += 390
	await _frames(6)
	await RenderingServer.frame_post_draw
	page.get_texture().get_image().save_png(SHEET_FILE)
	print("salvo ", SHEET_FILE)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _image(parent: Node, img: Image, center: Vector2, zoom: float) -> void:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * zoom
	s.position = center.round()
	parent.add_child(s)


func _text(parent: Node, text: String, x: int, y: int, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("120a1c"))
	label.add_theme_constant_override("outline_size", 10)
	label.size = Vector2(1000, 0)
	label.position = Vector2(x - 500, y)
	parent.add_child(label)
