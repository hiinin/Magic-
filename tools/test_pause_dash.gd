extends SceneTree
## Testa o dash e o menu do Esc com o jogo rodando (precisa de janela):
##   godot --path . --script res://tools/test_pause_dash.gd -- <pasta_de_saída>
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.
## Salva capturas e um resultado.txt com OK/FALHOU de cada checagem.

var out_dir := "user://teste_pause_dash"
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
	var player: Player = main.get_node("PixelView/WorldViewport/World/Player")
	player.global_position = Vector3(-4, 0, 1.5)  # chão aberto, longe das estátuas
	var menu: PauseMenu
	await _wait(1.6)
	menu = main.pause_menu  # só existe depois do _ready da cena

	# ---------------- dash parado (vai para onde o mago olha: frente = +Z)
	_check("Shift é o dash padrão", InputSetup.event_text(InputSetup.get_binding(&"dash", 0)) == "Shift")
	# o timer devolve o controle depois do _process: espera o começo de um quadro
	await process_frame
	var p0 := player.global_position
	# conta o tempo do jogo (soma dos deltas), não o do relógio: um quadro
	# lento não pode bagunçar a medida
	var elapsed := 0.0
	var longest := 0.0
	Input.action_press(&"dash")
	elapsed += root.get_process_delta_time()
	await process_frame
	Input.action_release(&"dash")
	_check("dash começa ao apertar", player.is_dashing())
	_check("invulnerável no começo do dash", player.is_invulnerable())
	var dash_end := 0.0
	while player.is_invulnerable():
		if dash_end == 0.0 and not player.is_dashing():
			dash_end = elapsed
		elapsed += root.get_process_delta_time()
		var w := Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - w) / 1e6)
	var inv_end := elapsed
	lines.append("  quadro mais lento durante o dash: %.0f ms" % (longest * 1000.0))
	_check("dash sem engasgo (nenhum quadro > 50 ms)", longest < 0.05)
	var moved := (player.global_position - p0)
	lines.append("  dash terminou em %.3f s, invulnerável até %.3f s, andou %.2f blocos (z %.2f)" % [
			dash_end, inv_end, Vector2(moved.x, moved.z).length(), moved.z])
	_check("dash dura ~0,18 s", absf(dash_end - 0.18) < 0.05)
	_check("invulnerável por ~0,35 s", absf(inv_end - 0.35) < 0.05)
	_check("dash anda ~3,2 blocos para a frente", moved.z > 2.9 and moved.z < 3.7)
	Input.action_press(&"dash")
	elapsed += root.get_process_delta_time()
	await process_frame
	Input.action_release(&"dash")
	_check("recarga impede outro dash logo em seguida", not player.is_dashing())

	# ---------------- recarga: 1,5 s e o mago brilha
	var recharged := [false]
	player.dash_recharged.connect(func() -> void: recharged[0] = true, CONNECT_ONE_SHOT)
	_check("dash não está pronto durante a recarga", not player.is_dash_ready())
	longest = 0.0
	while not recharged[0]:
		elapsed += root.get_process_delta_time()
		var w := Time.get_ticks_usec()
		await process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - w) / 1e6)
	lines.append("  recarregou em %.3f s" % elapsed)
	_check("recarga de ~1,5 s", absf(elapsed - 1.5) < 0.05)
	_check("dash pronto depois da recarga", player.is_dash_ready())
	await _wait(0.06)
	_check("mago brilha ao recarregar (brilho %.2f)" % player.model.ready_glow, player.model.ready_glow > 0.5)
	await _save("01c_dash_pronto", Vector2i(80, 60), 8)
	await _wait(0.14)
	await _save("01d_dash_pronto_faiscas", Vector2i(80, 60), 8)
	await _wait(0.36)
	_check("brilho apaga sozinho", player.model.ready_glow == 0.0)
	_check("recarga sem engasgo (nenhum quadro > 50 ms)", longest < 0.05)

	# ---------------- dash andando para a direita
	Input.action_press(&"move_right")
	await _frames(20)
	var p1 := player.global_position
	Input.action_press(&"dash")
	await process_frame
	Input.action_release(&"dash")
	await _wait(0.12)
	var ghosts := get_nodes_in_group(Player.TRAIL_GROUP)
	_check("dash deixa rastro (%d silhuetas)" % ghosts.size(), ghosts.size() >= 2)
	await _save("01b_rastro_direita", Vector2i(160, 64), 6)
	await _wait(0.28)
	ghosts = get_nodes_in_group(Player.TRAIL_GROUP)
	_check("rastro some sozinho", ghosts.is_empty())
	Input.action_release(&"move_right")
	var d1 := player.global_position - p1
	_check("dash andando vai na direção do movimento (x %.2f)" % d1.x, d1.x > 3.0 and absf(d1.z) < 0.3)
	await _wait(1.6)

	# ---------------- menu do Esc
	_key(KEY_ESCAPE)
	await _frames(4)
	_check("Esc abre o menu", menu.is_open())
	_check("Esc pausa o jogo", paused)
	await _save("02_menu")
	var p2 := player.global_position
	Input.action_press(&"move_left")
	await _frames(20)
	Input.action_release(&"move_left")
	_check("jogador não anda com o jogo pausado", player.global_position.is_equal_approx(p2))

	menu._show_settings()
	await _frames(4)
	await _save("03_configuracoes")

	# troca o dash para W: W sai de "Andar para cima"
	menu._start_capture(&"dash", 0)
	await _frames(2)
	await _save("04_esperando_tecla")
	_key(KEY_W)
	await _frames(4)
	await _save("05_conflito")
	_check("dash agora é W", InputSetup.event_text(InputSetup.get_binding(&"dash", 0)) == "W")
	_check("W saiu de Andar para cima", InputSetup.get_binding(&"move_up", 0) == null)
	_check("seta para cima continua andando para cima",
			InputSetup.event_text(InputSetup.get_binding(&"move_up", 1)) == "Seta para cima")
	var cfg := FileAccess.get_file_as_string(InputSetup.save_path)
	_check("troca salva no arquivo", cfg.contains("\"key:87\""))

	# Esc na espera cancela sem mudar nada
	menu._start_capture(&"dash", 1)
	await _frames(2)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check("Esc na espera cancela (menu continua aberto)", menu.is_open() and InputSetup.get_binding(&"dash", 1) == null)

	# Esc volta para o menu principal e Esc de novo fecha
	_key(KEY_ESCAPE)
	await _frames(2)
	_check("Esc nas configurações volta ao menu", menu.is_open() and not menu._settings_panel.visible)
	_key(KEY_ESCAPE)
	await _frames(4)
	_check("Esc de novo fecha e despausa", not menu.is_open() and not paused)

	# o W agora dá dash no jogo
	await _wait(1.6)
	_key_event(KEY_W, true)
	await _frames(2)
	_check("W dá dash depois da troca", player.is_dashing() or player.is_invulnerable())
	_key_event(KEY_W, false)
	await _frames(30)

	InputSetup.reset_defaults()
	_check("restaurar padrão volta o Shift", InputSetup.event_text(InputSetup.get_binding(&"dash", 0)) == "Shift"
			and InputSetup.event_text(InputSetup.get_binding(&"move_up", 0)) == "W")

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


## Aperta e solta a tecla.
func _key(code: Key) -> void:
	_key_event(code, true)
	_key_event(code, false)


func _key_event(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await process_frame




func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _save(file: String, size := Vector2i(80, 60), zoom := 8) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
	# zoom no mago, direto da imagem pequena do jogo
	var view: PixelView = current_scene.get_node("PixelView")
	var low := view.viewport.get_texture().get_image()
	var c := low.get_size() / 2
	var crop := low.get_region(Rect2i(c - size / 2 - Vector2i(0, 4), size))
	crop.resize(crop.get_width() * zoom, crop.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join(file + "_zoom.png"))
