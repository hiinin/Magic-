extends SceneTree
## Fotografa as fichas dos inimigos e dos poderes, no mesmo visual do jogo
## (resolução baixa, contorno, chão da caverna), com os nomes por cima.
## Precisa de janela (não use --headless):
##   godot --path . --script res://tools/concept_sheet.gd -- <pasta_de_saída>

const W := 216       # largura da foto em pixels do jogo
const ZOOM := 5
const PPU := 24.0
const PITCH := 50.0

var out_dir := "res://docs/imagens"


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	await _mobs_sheet()
	await _pickups_sheet()
	print("fichas salvas em ", out_dir)
	quit(0)


func _mobs_sheet() -> void:
	var items: Array = []   # [modelo, x, y dos pés] em pixels do jogo
	var texts: Array = []   # [texto, x, y, tamanho, cor, largura] (x, y em pixels do jogo)
	var gold := Color("e8b13a")
	var soft := Color("d6cdec")
	texts.append(["Inimigos da caverna", 108, 4, 60, gold, 216])

	var kinds := [&"morcego", &"slime", &"esqueleto", &"cogumelo", &"larva"]
	var names := ["Morcego", "Slime", "Esqueleto", "Cogumelo", "Larva"]
	var acts := ["voa em\nzigue-zague", "lento; se\ndivide", "persegue\ne bate", "solta\nesporos",
			"corre em\ngrupo"]
	var cols := [22, 65, 108, 151, 194]

	texts.append(["Comuns", 108, 22, 42, Color.WHITE, 216])
	for i in 5:
		items.append([MobModels.build(kinds[i]), cols[i], 62])
		texts.append([names[i], cols[i], 68, 34, Color.WHITE, 43])
		texts.append([acts[i], cols[i], 77, 26, soft, 43])

	texts.append(["Fortes: maiores e avermelhados", 108, 96, 40, Color("ff7a6a"), 216])
	for i in 5:
		items.append([MobModels.build(kinds[i], true), cols[i], 150])
		texts.append([names[i] + "\nforte", cols[i], 156, 30, Color("ffb0a4"), 43])

	texts.append(["Mini-chefes", 108, 182, 42, Color.WHITE, 216])
	var mage: Node3D = load("res://entities/player/mage_model.gd").new()
	items.append([mage, 34, 244])
	items.append([MobModels.build(&"slime_rei"), 104, 244])
	items.append([MobModels.build(&"capitao"), 176, 244])
	texts.append(["Seu mago\n(comparar)", 34, 255, 28, soft, 60])
	texts.append(["Slime Rei", 104, 255, 34, Color.WHITE, 70])
	texts.append(["Capitão\nOssada", 176, 255, 34, Color.WHITE, 70])

	texts.append(["Depois do timer: fantasmas", 108, 274, 40, Color("9fd8ff"), 216])
	var ghosts := [&"fantasma", &"fantasma_antigo", &"fantasma_roxo", &"fantasma_vermelho"]
	var ghost_names := ["Comum\nno zero", "Antigo\n+1:30", "Roxo\n+3:00", "Vermelho\n+5:00"]
	var ghost_cols := [27, 78, 133, 187]
	for i in 4:
		items.append([MobModels.build(ghosts[i]), ghost_cols[i], 323])
		texts.append([ghost_names[i], ghost_cols[i], 329, 32, Color.WHITE, 52])

	await _shoot("inimigos", 350, items, texts)


func _pickups_sheet() -> void:
	var items: Array = []
	var texts: Array = []
	var gold := Color("e8b13a")
	var soft := Color("d6cdec")
	texts.append(["O que o inimigo solta", 108, 4, 60, gold, 216])
	texts.append(["Poderes: pegou, ativou", 108, 22, 40, Color.WHITE, 216])

	var list := [
		[&"ima", "Ímã de Mana", "puxa todo o\nXP do mapa"],
		[&"furia", "Fúria", "+50% de dano\npor 15 s"],
		[&"pressa", "Pressa", "+50% veloz\npor 15 s"],
		[&"ampulheta", "Ampulheta", "congela os\ninimigos 8 s"],
		[&"bomba", "Bomba Arcana", "mata os comuns\nda tela"],
		[&"escudo", "Escudo", "bloqueia 1\ngolpe"],
		[&"pocao", "Poção", "cura 30%\nda vida"],
	]
	var cols := [37, 108, 179]
	for i in list.size():
		var x: int = cols[i % 3] if i < 6 else 108
		var y: int = [66, 130, 194][i / 3]
		items.append([PickupModels.build(list[i][0]), x, y])
		texts.append([list[i][1], x, y + 10, 36, Color.WHITE, 70])
		texts.append([list[i][2], x, y + 20, 27, soft, 70])

	texts.append(["Cristais de XP (todo inimigo)", 108, 232, 40, Color("9fd8ff"), 216])
	var gems := [[&"xp_pequeno", "Pequeno\n1 XP", 45], [&"xp_medio", "Médio\n5 XP", 108],
			[&"xp_grande", "Grande\n25 XP", 171]]
	for g: Array in gems:
		items.append([PickupModels.build(g[0]), g[2], 270])
		texts.append([g[1], g[2], 276, 32, Color.WHITE, 60])

	await _shoot("poderes", 300, items, texts)


## Monta a cena 3D em resolução baixa, fotografa, amplia e escreve os textos.
func _shoot(file: String, h: int, items: Array, texts: Array) -> void:
	var low := SubViewport.new()
	low.size = Vector2i(W, h)
	low.own_world_3d = true
	low.msaa_3d = Viewport.MSAA_DISABLED
	low.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(low)

	var world: Node = load("res://systems/map/world.tscn").instantiate()
	var env: Environment = (world.get_node("Environment") as WorldEnvironment).environment.duplicate()
	world.free()
	env.ambient_light_color = Color(0.34, 0.34, 0.5)
	var we := WorldEnvironment.new()
	we.environment = env
	low.add_child(we)

	var cam := PixelCamera.new()
	cam.pitch_deg = PITCH
	cam.pixels_per_unit = PPU
	low.add_child(cam)
	cam.set_view_height(h)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_color = Color(1.0, 0.9, 0.8)
	sun.light_energy = 1.35
	low.add_child(sun)

	_add_floor(low)

	var depth := PPU * sin(deg_to_rad(PITCH))
	for it: Array in items:
		var model: Node3D = it[0]
		model.position = Vector3((it[1] - W * 0.5) / PPU, 0.0, (it[2] - h * 0.5) / depth)
		low.add_child(model)

	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := low.get_texture().get_image()
	img.resize(W * ZOOM, h * ZOOM, Image.INTERPOLATE_NEAREST)
	low.queue_free()

	var page := SubViewport.new()
	page.size = img.get_size()
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(page)
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(img)
	page.add_child(tex)
	for t: Array in texts:
		var label := Label.new()
		label.text = t[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", t[3])
		label.add_theme_color_override("font_color", t[4])
		label.add_theme_color_override("font_outline_color", Color("120a1c"))
		label.add_theme_constant_override("outline_size", 10)
		label.add_theme_constant_override("line_spacing", -3)
		label.size = Vector2(t[5] * ZOOM, 0)
		label.position = Vector2((t[1] - t[5] * 0.5) * ZOOM, t[2] * ZOOM)
		page.add_child(label)

	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	page.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
	page.queue_free()


## Chão de terra da caverna (o mesmo shader do jogo, sem paredes).
func _add_floor(parent: Node) -> void:
	var black := Image.create(4, 4, false, Image.FORMAT_RGB8)
	black.fill(Color.BLACK)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cave_floor.gdshader")
	mat.set_shader_parameter("map_lin", ImageTexture.create_from_image(black))
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
