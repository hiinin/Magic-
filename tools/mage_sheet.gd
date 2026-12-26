extends SceneTree
## Fotografa os sete magos lado a lado, dentro do jogo. Precisa de janela e de
## quadros fixos:
##   godot --path . --fixed-fps 30 --script res://tools/mage_sheet.gd -- <pasta>
## Salva magos.png (frente e costas) e os quadros crus dos GIFs:
##   node tools/make_gif.js <pasta>/andares.raw docs/imagens/magos_andares.gif 3 7
##   node tools/make_gif.js <pasta>/golpes.raw docs/imagens/magos_golpes.gif 3 7

const LISTS := [[], [Elements.RAIO], [Elements.FOGO], [Elements.GELO], [Elements.RAIO, Elements.FOGO],
		[Elements.FOGO, Elements.GELO], [Elements.GELO, Elements.RAIO]]
const GAP := 1.75
const CUT := Vector2i(310, 72)
const SPEED := 4.2

var out_dir := ""
var view: PixelView
var world: Node3D
var mages: Array[MageModel] = []
var speed := 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	out_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(30)
	view = main.get_node("PixelView")
	world = view.viewport.get_node("World")
	for d: Node3D in get_nodes_in_group(Combat.GROUP):
		d.visible = false
	main.get_node("ElementHud").visible = false
	var player: Player = world.get_node("Player")
	player.model.visible = false
	for i in LISTS.size():
		var spot := Node3D.new()
		world.add_child(spot)
		spot.global_position = player.global_position + Vector3((i - 3) * GAP, 0, 0.4)
		var m := MageModel.new()
		spot.add_child(m)
		m.set_elements(LISTS[i])
		mages.append(m)
		if i % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.89, 0.76)
			lamp.light_energy = 1.6
			lamp.omni_range = 6.0
			lamp.position = Vector3(0, 2.2, 1.2)
			spot.add_child(lamp)
	process_frame.connect(func() -> void:
		for m in mages:
			m.animate(1.0 / 30.0, speed, SPEED))

	_face(25.0)
	await _frames(40)
	var front := await _photo()
	_face(205.0)
	await _frames(20)
	var back := await _photo()
	var sheet := Image.create(CUT.x, CUT.y * 2, false, front.get_format())
	sheet.blit_rect(front, Rect2i(Vector2i.ZERO, CUT), Vector2i.ZERO)
	sheet.blit_rect(back, Rect2i(Vector2i.ZERO, CUT), Vector2i(0, CUT.y))
	sheet.resize(CUT.x * 4, CUT.y * 8, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_dir.path_join("magos.png"))

	# andando para o lado e de frente
	speed = SPEED
	_face(65.0)
	await _frames(20)
	var walk: Array[Image] = []
	for i in 40:
		if i == 26:
			_face(0.0)
		await _frames(2)
		walk.append(await _photo())
	_store(walk, "andares")

	# parado: dois ataques e os três gestos de habilidade
	speed = 0.0
	_face(35.0)
	await _frames(20)
	var hits: Array[Image] = []
	for k in 2:
		for m in mages:
			m.cast(0)
		await _film(hits, 14)
	for gesture: MageModel.Gesture in [MageModel.Gesture.SLAM, MageModel.Gesture.THRUST, MageModel.Gesture.CALL]:
		for m in mages:
			m.skill(gesture, 0.13, 0.3)
		await _film(hits, 4)
		for m in mages:
			m.strike()
		await _film(hits, 24)
	_store(hits, "golpes")
	print("salvo em ", out_dir)
	quit(0)


func _face(degrees: float) -> void:
	for m in mages:
		m.rotation_degrees.y = degrees


func _film(list: Array[Image], frames: int) -> void:
	for i in frames / 2:
		await _frames(2)
		list.append(await _photo())


func _photo() -> Image:
	await RenderingServer.frame_post_draw
	var low := view.viewport.get_texture().get_image()
	var c := low.get_size() / 2 + Vector2i(0, -4)
	return low.get_region(Rect2i(c - CUT / 2, CUT))


func _store(list: Array[Image], file_name: String) -> void:
	var file := FileAccess.open(out_dir.path_join(file_name + ".raw"), FileAccess.WRITE)
	file.store_32(CUT.x)
	file.store_32(CUT.y)
	file.store_32(list.size())
	# tira com 1 a cada 4 quadros, para conferir de relance
	var strip := Image.create(CUT.x, CUT.y * ceili(list.size() / 4.0), false, Image.FORMAT_RGB8)
	for i in list.size():
		list[i].convert(Image.FORMAT_RGB8)
		file.store_buffer(list[i].get_data())
		if i % 4 == 0:
			strip.blit_rect(list[i], Rect2i(Vector2i.ZERO, CUT), Vector2i(0, CUT.y * (i / 4)))
	file.close()
	strip.resize(strip.get_width() * 3, strip.get_height() * 3, Image.INTERPOLATE_NEAREST)
	strip.save_png(out_dir.path_join(file_name + "_tira.png"))


func _frames(n: int) -> void:
	for i in n:
		await process_frame
