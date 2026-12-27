extends SceneTree
## Testa o ataque básico do mago e o boneco de treino com o jogo rodando
## (precisa de janela):
##   godot --path . --script res://tools/test_attack.gd -- <pasta_de_saída>
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.
## Salva capturas e um resultado.txt com OK/FALHOU de cada checagem.

var out_dir := "user://teste_ataque"
var lines := PackedStringArray()
var fails := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	InputSetup.save_path = "user://teste_atalhos.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))

	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	var world := main.get_node("PixelView/WorldViewport/World")
	var player: Player = world.get_node("Player")
	world.get_node("Fonte").position.x = 200.0  # o meio do salão fica livre para o teste
	var dummy: TrainingDummy = world.get_node("TrainingDummy")
	await _wait(1.0)
	# chão aberto: onde ele nasce, as estátuas param o tiro
	dummy.global_position = Vector3(-1.2, 0, -2.9)
	player.global_position = dummy.global_position + Vector3(-2.5, 0, 2.5)
	await _wait(0.2)

	_check("ataque básico é o mouse esquerdo",
			InputSetup.event_text(InputSetup.get_binding(&"attack", 0)) == "Mouse esquerdo")
	_check("ataque básico alternativo é J",
			InputSetup.event_text(InputSetup.get_binding(&"attack", 1)) == "J")

	var bolts: Array[ManaBolt] = []
	var fired_in_dash := [false]
	player.attacked.connect(func(b: ManaBolt) -> void:
		bolts.append(b)
		fired_in_dash[0] = player.is_dashing())

	# ---------------- alcance: atira para a esquerda, longe do boneco
	player.aim_target_override = player.global_position + Vector3(-10, 0, 0)
	await process_frame
	var longest := 0.0
	Input.action_press(&"attack")
	await process_frame
	Input.action_release(&"attack")
	_check("clique dispara uma bolinha", bolts.size() == 1)
	var yaw_err := absf(angle_difference(player.model.rotation.y, -PI / 2.0))
	_check("mago vira para a mira", yaw_err < 0.05)
	var bolt := bolts[0]
	await _wait(0.12)
	await _save("01_disparo", Vector2i(160, 70), 6)
	var max_trav := 0.0
	while bolt.is_in_group(ManaBolt.GROUP):
		max_trav = bolt.traveled()
		var w := Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - w) / 1e6)
	max_trav = maxf(max_trav, bolt.traveled())
	lines.append("  alcance medido: %.2f blocos (quadro mais lento %.0f ms)" % [max_trav, longest * 1000.0])
	_check("alcance de ~9 blocos (média distância)", absf(max_trav - 9.0) < 0.3)
	_check("primeiro disparo sem engasgo", longest < 0.05)
	await _wait(0.3)
	_check("bolinha e efeitos somem sozinhos", get_nodes_in_group(ManaBolt.GROUP).is_empty())

	# ---------------- segurar o botão atira sem parar
	bolts.clear()
	Input.action_press(&"attack")
	await _wait(1.0)
	Input.action_release(&"attack")
	lines.append("  disparos em 1 s segurando: %d" % bolts.size())
	_check("segurar atira sem parar (~3 por segundo)", bolts.size() >= 3 and bolts.size() <= 4)
	await _wait(0.9)

	# ---------------- acerta o boneco
	player.aim_target_override = dummy.global_position
	bolts.clear()
	var hits0 := dummy.hits
	longest = 0.0
	await process_frame
	Input.action_press(&"attack")
	await process_frame
	Input.action_release(&"attack")
	await _wait(0.1)
	await _save("02_voando", Vector2i(130, 90), 6, Vector2i(30, -24))
	var t := 0.0
	while dummy.hits == hits0 and t < 1.5:
		t += root.get_process_delta_time()
		var w := Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - w) / 1e6)
	_check("acerta o boneco", dummy.hits == hits0 + 1)
	_check("boneco recebe 10 de dano", dummy.total_damage == 10)
	_check("número de dano aparece", not get_nodes_in_group(DamageNumber.GROUP).is_empty())
	await _wait(0.04)
	await _save("03_acerto", Vector2i(100, 80), 7, Vector2i(58, -40))
	await _wait(0.16)
	await _save("04_numero", Vector2i(100, 80), 7, Vector2i(58, -40))
	for i in 8:
		var w := Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - w) / 1e6)
	lines.append("  quadro mais lento no acerto: %.0f ms" % (longest * 1000.0))
	_check("acerto sem engasgo", longest < 0.05)
	await _wait(0.8)
	_check("número de dano some sozinho", get_nodes_in_group(DamageNumber.GROUP).is_empty())

	# ---------------- ataque no meio do dash (dash para a esquerda, tiro para baixo)
	player.aim_target_override = player.global_position + Vector3(0, 0, 10)
	Input.action_press(&"move_left")
	await _frames(3)
	var p0 := player.global_position
	Input.action_press(&"dash")
	await process_frame
	Input.action_release(&"dash")
	_check("dash começou", player.is_dashing())
	await process_frame
	bolts.clear()
	Input.action_press(&"attack")
	await process_frame
	Input.action_release(&"attack")
	_check("dá para atacar no meio do dash", bolts.size() == 1 and fired_in_dash[0])
	await _wait(0.02)
	await _save("05_ataque_no_dash", Vector2i(160, 80), 6)
	while player.is_dashing():
		await process_frame
	Input.action_release(&"move_left")
	var moved := p0.x - player.global_position.x
	_check("o dash não perde distância por atacar (%.2f blocos)" % moved, moved > 3.0)
	await _wait(0.6)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	lines.append("%s: %d falha(s)" % ["TUDO OK" if fails == 0 else "FALHOU", fails])
	var f := FileAccess.open(out_dir.path_join("resultado.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	quit(0 if fails == 0 else 1)


func _check(what: String, ok: bool) -> void:
	lines.append(("OK      " if ok else "FALHOU  ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout
	# o timer devolve o controle depois do _process: volta ao começo do quadro
	await process_frame


func _save(file: String, size := Vector2i(80, 60), zoom := 8, center_offset := Vector2i.ZERO) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
	var view: PixelView = current_scene.get_node("PixelView")
	var low := view.viewport.get_texture().get_image()
	var c := low.get_size() / 2 + center_offset
	var crop := low.get_region(Rect2i(c - size / 2 - Vector2i(0, 4), size))
	crop.resize(crop.get_width() * zoom, crop.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join(file + "_zoom.png"))
