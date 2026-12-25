extends SceneTree
## Grava o esqueleto andando até o mago, arrastando a lâmina, direto do jogo.
## Precisa de janela. Guarda os quadros crus para o tools/make_gif.js:
##   godot --path . --script res://tools/drag_gif.gd -- <quadros.raw> [pasta_png]
##   node tools/make_gif.js <quadros.raw> docs/imagens/esqueleto_arrastando.gif

const FRAMES := 44
const CYCLE := 18                      # quadros por passo completo
const CUT := Vector2i(168, 112)        # recorte, em pixels do jogo
const START := Vector3(-4.3, 0, -0.9)  # em relação ao mago
const END := Vector3(-1.7, 0, 0.9)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(60)
	var view: PixelView = main.get_node("PixelView")
	var world: Node3D = view.viewport.get_node("World")
	world.get_node("TrainingDummy").visible = false
	var player: Node3D = world.get_node("Player")
	var origin := player.global_position * Vector3(1, 0, 1)

	var skeleton := DarkModels.build(&"esqueleto")
	world.add_child(skeleton)
	var walk := END - START
	skeleton.rotation.y = atan2(walk.x, walk.z)

	var center := Vector2i(view.camera.unproject_position(origin + Vector3(-2.1, 0.7, -0.7)))
	var raw := PackedByteArray()
	var last_tip: Variant = null
	for i in FRAMES:
		skeleton.global_position = origin + START.lerp(END, float(i) / (FRAMES - 1))
		DarkModels.pose(skeleton, fmod(float(i) / CYCLE, 1.0))
		var tip := skeleton.to_global(skeleton.get_meta("tip"))
		if last_tip != null:
			var mark := DarkModels.furrow(last_tip, tip)
			if mark:
				world.add_child(mark)
		last_tip = tip
		await _frames(3)
		await RenderingServer.frame_post_draw
		var shot := view.viewport.get_texture().get_image().get_region(Rect2i(center - CUT / 2, CUT))
		shot.convert(Image.FORMAT_RGB8)
		raw.append_array(shot.get_data())
		if args.size() > 1 and i % 11 == 0:
			var big := shot.duplicate() as Image
			big.resize(CUT.x * 5, CUT.y * 5, Image.INTERPOLATE_NEAREST)
			big.save_png(args[1].path_join("drag_%02d.png" % i))
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_32(CUT.x)
	file.store_32(CUT.y)
	file.store_32(FRAMES)
	file.store_buffer(raw)
	file.close()
	print("salvo ", args[0])
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
