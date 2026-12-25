extends SceneTree
## Tira capturas do jogo rodando, para conferir o visual (precisa de janela;
## não use --headless):
##   godot --path . --script res://tools/capture.gd -- <pasta_de_saída>
## Salva a tela parada, andando para cada lado, e um zoom no mago.

var out_dir := "user://capturas"


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(90)
	await _save("01_parado")
	var moves := [["02_baixo", ["move_down"]], ["03_direita", ["move_right"]],
			["04_cima", ["move_up"]], ["05_esquerda", ["move_left"]],
			["06_diagonal", ["move_down", "move_left"]]]
	for m: Array in moves:
		for a: String in m[1]:
			Input.action_press(a)
		await _frames(24)
		await _save(m[0])
		await _frames(16)
		for a: String in m[1]:
			Input.action_release(a)
	# vai até a parede de cima: é ela que mostra a frente dos blocos
	Input.action_press("move_up")
	await _frames(260)
	Input.action_release("move_up")
	await _frames(40)
	await _save("07_parede_cima")
	# e até a de baixo (aparece o topo dos blocos)
	Input.action_press("move_down")
	await _frames(420)
	Input.action_release("move_down")
	await _frames(40)
	await _save("08_parede_baixo")
	print("capturas em ", ProjectSettings.globalize_path(out_dir))
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out_dir.path_join(file + ".png"))
	var view: PixelView = current_scene.get_node("PixelView")
	var low := view.viewport.get_texture().get_image()
	var c := low.get_size() / 2
	var crop := low.get_region(Rect2i(c - Vector2i(36, 32), Vector2i(72, 56)))
	crop.resize(crop.get_width() * 8, crop.get_height() * 8, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join(file + "_zoom.png"))
	print("salvo ", file, " ", img.get_size(), " jogo ", low.get_size())
