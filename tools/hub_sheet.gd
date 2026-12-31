extends SceneTree
## Fotografa o lobby novo e os vendedores. Precisa de janela:
##   godot --path . --script res://tools/hub_sheet.gd -- [pasta] [mapa|vendedores|visao|gif]
## Sem pasta, grava em docs/imagens (hub_*.png e vendedores.png). A parte gif
## só roda se pedida e guarda os quadros crus em <pasta>/vendedores.raw:
##   node tools/make_gif.js vendedores.raw docs/imagens/vendedores.gif 2 11

const VendorModels := preload("res://entities/vendors/vendor_models.gd")
const Vendor := preload("res://entities/vendors/vendor.gd")
## Onde o mago fica em cada foto: [arquivo, x, z, elementos].
const STOPS := [
	["hub_spawn", 8.6, 4.9, []], ["hub_portao", 0.6, -9.6, []], ["hub_deusa", 7.9, -16.6, []],
	["hub_forja", -5.6, -11.2, []], ["hub_mercador", 26.8, -6.2, []], ["hub_tralhas", 25.5, -1.6, []], ["hub_passagem", 16.5, -1.6, []], ["hub_calabouco", -25.6, 3.3, []], ["hub_corredor", -13.0, 1.4, []],
	["hub_treino", -10.6, 17.2, []], ["hub_treino_canto", -17.0, 17.4, []], ["hub_portinha", -2.2, 11.0, []], ["hub_fonte", 1.2, 1.2, []],
]

var _dir := "res://docs/imagens"


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	var what := args[1] if args.size() > 1 else ""
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(40)
	var view: PixelView = main.get_node("PixelView")
	var world: Node3D = view.viewport.get_node("World")
	if what in ["", "mapa"]:
		await _stops(main, world)
	if what in ["", "visao"]:
		await _overview(view, world)
	if what in ["", "vendedores", "gif"]:
		await _portraits(view, world, what == "gif")
	quit(0)


func _stops(main: Node, world: Node3D) -> void:
	var player: Player = world.get_node("Player")
	main.element_hud.visible = false
	for s: Array in STOPS:
		player.global_position = Vector3(s[1], 0, s[2])
		player.model.set_elements(s[3])
		(world.get_node("PixelCamera") as PixelCamera).snap_to_target()
		await _frames(70)
		await _save(root.get_texture().get_image(), s[0])
	player.model.set_elements([])


## O mapa inteiro numa imagem, com a câmera afastada.
func _overview(view: PixelView, world: Node3D) -> void:
	var cam := view.camera
	cam.process_mode = Node.PROCESS_MODE_DISABLED
	view.viewport.size = Vector2i(1640, 960)
	cam.set_view_height(960)
	cam.target = null
	cam._focus = Vector3(-2.3, 0, -1.4)
	cam._place()
	await _frames(20)
	await _save(view.viewport.get_texture().get_image(), "hub_mapa", 2)
	view._fit()
	cam.target = world.get_node("Player")
	cam.process_mode = Node.PROCESS_MODE_INHERIT


## Cada vendedor sozinho, de frente e virado, num fundo liso.
func _portraits(view: PixelView, world: Node3D, moving := false) -> void:
	var stage := Node3D.new()
	stage.position = Vector3(0, 0, 60)
	world.add_child(stage)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2b2833")
	plane.material = mat
	ground.mesh = plane
	stage.add_child(ground)
	for t: Array in [[-2.5, 4.0, 3.5, "ffe0c0", 5.0], [3.5, 3.0, 2.0, "8a90ff", 3.5]]:
		VendorModels.glow_light(stage, Vector3(t[0], t[1], t[2]), Color(t[3]), t[4], 11.0)
	var cam := view.camera
	cam.process_mode = Node.PROCESS_MODE_DISABLED
	cam.target = null
	cam._focus = stage.global_position + Vector3(0, 1.0, 0)
	cam._place()
	var cut := Vector2i(150, 128)
	if moving:
		await _movie(view, stage, cut)
		stage.free()
		return
	var zoom := 3
	var page := Image.create(cut.x * VendorModels.KINDS.size() * zoom, cut.y * 2 * zoom, false, Image.FORMAT_RGBA8)
	var mage := MageModel.new()
	stage.add_child(mage)
	mage.position = Vector3(2.2, 0, 1.0)
	for i in VendorModels.KINDS.size():
		var v: Node3D = Vendor.new()
		v.kind = VendorModels.KINDS[i]
		stage.add_child(v)
		v.player = mage
		v.reach = 9.0
		mage.visible = v.kind != &"ferreiro"
		for turn in 2:
			v.rotation_degrees.y = 0.0 if turn == 0 else 48.0
			await _frames(25)
			await RenderingServer.frame_post_draw
			var low := view.viewport.get_texture().get_image()
			var c := low.get_size() / 2
			var shot := low.get_region(Rect2i(c - cut / 2 - Vector2i(0, 22), cut))
			shot.resize(cut.x * zoom, cut.y * zoom, Image.INTERPOLATE_NEAREST)
			shot.convert(Image.FORMAT_RGBA8)
			page.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(i * cut.x * zoom, turn * cut.y * zoom))
		v.free()
	await _save(page, "vendedores")
	stage.free()


## Os quatro lado a lado, vivos: 5 s, o tempo de uma jogada da Morte.
func _movie(view: PixelView, stage: Node3D, cut: Vector2i) -> void:
	var count := 45
	var strip: Array[Image] = []
	for f in count:
		strip.append(Image.create(cut.x * VendorModels.KINDS.size(), cut.y, false, Image.FORMAT_RGB8))
	for i in VendorModels.KINDS.size():
		var v: Node3D = Vendor.new()
		v.kind = VendorModels.KINDS[i]
		stage.add_child(v)
		v.set_process(false)
		for f in count:
			v._t = 5.0 + 5.0 * f / count
			v._open = smoothstep(0.3, 0.42, float(f) / count) * (1.0 - smoothstep(0.86, 0.98, float(f) / count))
			v._animate(5.0 / count)
			await process_frame
			await RenderingServer.frame_post_draw
			var low := view.viewport.get_texture().get_image()
			var shot := low.get_region(Rect2i(low.get_size() / 2 - cut / 2 - Vector2i(0, 22), cut))
			shot.convert(Image.FORMAT_RGB8)
			strip[f].blit_rect(shot, Rect2i(Vector2i.ZERO, cut), Vector2i(i * cut.x, 0))
		v.free()
	var file := FileAccess.open(_dir.path_join("vendedores.raw"), FileAccess.WRITE)
	for n: int in [cut.x * VendorModels.KINDS.size(), cut.y, count]:
		file.store_32(n)
	for img in strip:
		file.store_buffer(img.get_data())
	print("salvo vendedores.raw")


func _save(img: Image, file: String, zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	if zoom > 1:
		img.resize(img.get_width() * zoom, img.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	img.save_png(_dir.path_join(file + ".png"))
	print("salvo ", file)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
