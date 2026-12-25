extends SceneTree
## Monta a ficha dos inimigos básicos em pixel art (art/enemies), com o
## desenho antigo ao lado para comparar. Precisa de janela:
##   godot --path . --script res://tools/sprite_sheet.gd [-- captura.png]
## Com uma captura de tools/capture.gd (01_parado.png), monta também os
## inimigos ao lado do mago, na escala do jogo (montagem, ainda não spawnam).

const PAGE := Vector2i(1080, 1960)
const OUT_FILE := "res://docs/imagens/basicos_pixel.png"
const MOCK_FILE := "res://docs/imagens/basicos_no_jogo.png"
## Recortes da ficha antiga (modelos 3D) para o "antes".
const OLD := {
	"morcego": Rect2i(40, 220, 140, 110),
	"slime": Rect2i(265, 250, 120, 95),
	"esqueleto": Rect2i(490, 210, 120, 115),
	"cogumelo": Rect2i(685, 210, 140, 115),
}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var page := SubViewport.new()
	page.size = PAGE
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(page)

	_rect(page, Rect2(Vector2.ZERO, PAGE), Color("24172a"))
	_text(page, "Inimigos básicos: pixel art", 540, 16, 60, Color("e8b13a"), 1080)
	_text(page, "antes (3D)", 150, 96, 30, Color("9a8cb0"), 280)
	_text(page, "agora", 500, 96, 30, Color.WHITE, 300)
	_text(page, "forte", 860, 96, 30, Color("ff8a7a"), 320)

	var old_sheet := Image.load_from_file("res://docs/imagens/inimigos.png")
	var names := ["morcego", "slime", "esqueleto", "cogumelo"]
	var y := 140
	for n: String in names:
		_rect(page, Rect2(20, y, 1040, 372), Color("5e4033"))
		_rect(page, Rect2(20, y, 260, 372), Color("4a3330"))
		if old_sheet:
			var old := old_sheet.get_region(OLD[n])
			_image(page, old, Vector2(150, y + 180), 1.6)
		var normal := Image.load_from_file("res://art/enemies/%s.png" % n)
		var strong := Image.load_from_file("res://art/enemies/%s_forte.png" % n)
		# mesma escala para os dois: o forte aparece maior de verdade
		var zoom := 6.0 if n == "morcego" else 7.0
		_image(page, normal, Vector2(500, y + 180), zoom)
		_image(page, strong, Vector2(860, y + 180), zoom)
		_text(page, n.capitalize(), 500, y + 326, 36, Color.WHITE, 300)
		y += 386

	_text(page, "No tamanho do jogo (tela 1080p)", 540, y + 4, 34, Color("d6cdec"), 1080)
	_rect(page, Rect2(20, y + 52, 1040, 220), Color("5e4033"))
	var x := 130
	for n: String in names:
		var img := Image.load_from_file("res://art/enemies/%s.png" % n)
		_image(page, img, Vector2(x, y + 162), 4.0)
		x += 260 if n != "slime" else 270

	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	page.get_texture().get_image().save_png(OUT_FILE)
	print("ficha salva em ", OUT_FILE)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		await _mock(Image.load_from_file(args[0]))
	quit(0)


## Cola os sprites sobre a tela do jogo (1080p: 1 pixel de arte = 4 de tela).
func _mock(shot: Image) -> void:
	var area := Rect2i(440, 320, 1040, 440)
	var page := SubViewport.new()
	page.size = area.size
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(page)
	var bg := shot.get_region(area)
	_image(page, bg, Vector2(area.size) / 2.0, 1.0)
	# posição dos pés de cada um (o mago está em 520, 272)
	var spots := {"esqueleto": Vector2(364, 280), "cogumelo": Vector2(200, 372),
			"slime": Vector2(684, 340), "morcego": Vector2(704, 168),
			"esqueleto_forte": Vector2(900, 300), "slime_forte": Vector2(392, 420)}
	for n: String in spots:
		var img := Image.load_from_file("res://art/enemies/%s.png" % n)
		var used := img.get_used_rect()
		img = img.get_region(used)
		var feet: Vector2 = spots[n]
		var half := used.size.x * 1.6
		var shadow := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 16:
			var a := TAU * i / 16.0
			pts.append(feet + Vector2(cos(a) * half, sin(a) * 10.0))
		shadow.polygon = pts
		shadow.color = Color(0, 0, 0, 0.4)
		page.add_child(shadow)
		var lift := 32.0 if n == "morcego" else 0.0
		_image(page, img, feet - Vector2(0, used.size.y * 2.0 + lift), 4.0)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	page.get_texture().get_image().save_png(MOCK_FILE)
	print("montagem salva em ", MOCK_FILE)


func _rect(parent: Node, r: Rect2, color: Color) -> void:
	var box := ColorRect.new()
	box.position = r.position
	box.size = r.size
	box.color = color
	parent.add_child(box)


func _image(parent: Node, img: Image, center: Vector2, zoom: float) -> void:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * zoom
	s.position = center.round()
	parent.add_child(s)


func _text(parent: Node, text: String, x: int, y: int, size: int, color: Color, width: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("120a1c"))
	label.add_theme_constant_override("outline_size", 10)
	label.size = Vector2(width, 0)
	label.position = Vector2(x - width / 2, y)
	parent.add_child(label)
