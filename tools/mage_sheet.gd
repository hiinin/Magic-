extends SceneTree
## Fotografa os sete magos dentro do jogo, num chão liso do salão. Precisa de janela e de
## quadros fixos:
##   godot --path . --fixed-fps 30 --script res://tools/mage_sheet.gd -- <pasta>
## Salva magos.png (frente e costas), telinha.png (os sete na telinha das árvores) e os
## quadros crus dos GIFs:
##   node tools/make_gif.js <pasta>/andares.raw docs/imagens/magos_andares.gif 3 7
##   node tools/make_gif.js <pasta>/golpes.raw docs/imagens/magos_golpes.gif 3 7

const MageView := preload("res://systems/ui/mage_view.gd")
const LISTS := [[], [Elements.RAIO], [Elements.FOGO], [Elements.GELO], [Elements.RAIO, Elements.FOGO],
		[Elements.FOGO, Elements.GELO], [Elements.GELO, Elements.RAIO]]
const PLACE := Vector3(0.5, 0, -0.5)   # meio do salão, com a fonte fora do caminho
const GAP := 1.75
const CUT := Vector2i(310, 72)
const SPEED := 4.2
## Os magos andando: os quatro primeiros numa coluna e as fusões na outra, meia fila abaixo.
const WALK_CUT := Vector2i(330, 176)
const LANE := 2.0                      # distância entre uma fila e outra
const PACE := 4.375                    # 7 pixels inteiros a cada quadro gravado: sem tremer
const ROAD := [-9.5, -4.5, 4.3]        # onde a câmera começa, onde passa a gravar e onde para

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
	await process_frame
	await _windows()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(30)
	view = main.get_node("PixelView")
	world = view.viewport.get_node("World")
	for d: Node3D in get_nodes_in_group(Combat.GROUP):
		d.visible = false
	world.get_node("Fonte").position.x = 200.0
	main.get_node("ElementHud").visible = false
	(world.get_node("Player") as Player).model.visible = false
	view.camera.process_mode = Node.PROCESS_MODE_DISABLED
	view.camera.target = null
	for i in LISTS.size():
		var spot := Node3D.new()
		world.add_child(spot)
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

	_line_up()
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

	# parado: dois ataques e os três gestos de habilidade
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

	_store(await _walk(), "andares")
	print("salvo em ", out_dir)
	quit(0)


func _face(degrees: float) -> void:
	for m in mages:
		m.rotation_degrees.y = degrees


func _line_up() -> void:
	for i in mages.size():
		(mages[i].get_parent() as Node3D).global_position = PLACE + Vector3((i - 3) * GAP, 0, 0.4)
	_look(PLACE)


## Todos andam de verdade, para a direita, e a câmera vai junto: assim cada um deixa o rastro
## dele no chão.
func _walk() -> Array[Image]:
	var film: Array[Image] = []
	var x: float = ROAD[0]
	speed = PACE
	_face(90.0)
	_march(x)
	for m in mages:
		m.footsteps = true
	while x < ROAD[2]:
		for half in 2:
			await process_frame
			x += PACE / 30.0
			_march(x)
		if x > ROAD[1]:
			film.append(await _photo(WALK_CUT))
	return film


func _march(x: float) -> void:
	var middle := Vector3(x, 0, PLACE.z)
	for i in mages.size():
		var fusion := i > 3
		var row := i - 5.0 if fusion else i - 1.5
		(mages[i].get_parent() as Node3D).global_position = middle + Vector3((4.4 if fusion else -1.4) + row * 0.7, 0, row * LANE + 0.7)
	_look(middle)


func _look(at: Vector3) -> void:
	view.camera._focus = at + Vector3.UP * view.camera.focus_height
	view.camera._place()


## Os sete na telinha das árvores: os quatro primeiros em cima, as fusões embaixo.
func _windows() -> void:
	var cell := Vector2i(144, 106)
	var views := []
	for list: Array in LISTS:
		var v := MageView.new(cell)
		root.add_child(v)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		v.show_elements(list)
		views.append(v)
	for i in 50:
		for v: SubViewport in views:
			v.animate(1.0 / 30.0)
		await process_frame
	await RenderingServer.frame_post_draw
	var step := cell + Vector2i(3, 3)
	var page := Image.create(step.x * 4 - 3, step.y * 2 - 3, false, Image.FORMAT_RGB8)
	for i in views.size():
		var img: Image = views[i].get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var low := int(i > 3)
		page.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i((i % 4) * step.x + low * step.x / 2, low * step.y))
		views[i].queue_free()
	page.resize(page.get_width() * 2, page.get_height() * 2, Image.INTERPOLATE_NEAREST)
	page.save_png(out_dir.path_join("telinha.png"))


func _film(list: Array[Image], frames: int) -> void:
	for i in frames / 2:
		await _frames(2)
		list.append(await _photo())


func _photo(cut := CUT) -> Image:
	await RenderingServer.frame_post_draw
	var low := view.viewport.get_texture().get_image()
	var c := low.get_size() / 2 + Vector2i(0, -4)
	return low.get_region(Rect2i(c - cut / 2, cut))


func _store(list: Array[Image], file_name: String) -> void:
	var cut := list[0].get_size()
	var file := FileAccess.open(out_dir.path_join(file_name + ".raw"), FileAccess.WRITE)
	file.store_32(cut.x)
	file.store_32(cut.y)
	file.store_32(list.size())
	# tira com 1 a cada 4 quadros, para conferir de relance
	var strip := Image.create(cut.x, cut.y * ceili(list.size() / 4.0), false, Image.FORMAT_RGB8)
	for i in list.size():
		list[i].convert(Image.FORMAT_RGB8)
		file.store_buffer(list[i].get_data())
		if i % 4 == 0:
			strip.blit_rect(list[i], Rect2i(Vector2i.ZERO, cut), Vector2i(0, cut.y * (i / 4)))
	file.close()
	strip.resize(strip.get_width() * 3, strip.get_height() * 3, Image.INTERPOLATE_NEAREST)
	strip.save_png(out_dir.path_join(file_name + "_tira.png"))


func _frames(n: int) -> void:
	for i in n:
		await process_frame
