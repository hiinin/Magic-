extends SceneTree
## Testa os elementos com o jogo rodando (precisa de janela): cada ataque,
## habilidade, fusão, reação, o visual do mago, a árvore e a volta à mana.
##   godot --path . --script res://tools/test_elements.gd -- <pasta_de_saída>
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.

var out_dir := "user://teste_elementos"
var lines := PackedStringArray()
var fails := 0
var main: Node
var world: Node3D
var player: Player
var caster: ElementCaster
var dummies: Array = []
var _longest := 0.0     # quadro mais lento desde o último zero, em segundos
var _last_frame := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	process_frame.connect(func() -> void:
		var now := Time.get_ticks_usec()
		if _last_frame > 0:
			_longest = maxf(_longest, (now - _last_frame) / 1e6)
		_last_frame = now)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	InputSetup.save_path = "user://teste_atalhos.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))

	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(1.5)
	world = main.get_node("PixelView/WorldViewport/World")
	player = world.get_node("Player")
	caster = player.caster
	dummies = get_nodes_in_group(Combat.GROUP)
	_check("há 6 bonecos para testar", dummies.size() == 6)

	_check("teclas: Q, E, R, Tab e 1-3 padrão", _key(&"skill_q") == "Q" and _key(&"skill_e") == "E"
			and _key(&"ultimate") == "R" and _key(&"elements_menu") == "Tab" and _key(&"element_3") == "3")
	_check("começa sem elemento, com um cajado", caster.elements.is_empty() and player.model.staff_count() == 1)

	# ---------------- selecionar e desselecionar pelas teclas
	await _tap(&"element_2")
	_check("tecla 2 liga o fogo", caster.elements == [Elements.FOGO])
	await _tap(&"element_2")
	_check("tecla 2 desliga o fogo", caster.elements.is_empty())
	await _tap(&"element_1")
	await _tap(&"element_3")
	_check("dois elementos = dois cajados", caster.elements.size() == 2 and player.model.staff_count() == 2)
	_check("terceiro elemento é recusado", not caster.toggle(Elements.FOGO) and caster.elements.size() == 2)
	caster.set_elements([])
	_check("desligar tudo volta à mana pura", caster.skill_id(&"q") == &"" and player.model.staff_count() == 1
			and is_equal_approx(player.attack_interval, 0.35))

	# ---------------- cada elemento puro
	for element: StringName in Elements.ORDER:
		await _reset([element])
		var tag := String(element)
		_check("%s puro: 1 cajado, +40%% de dano, E e R próprios" % tag,
				player.model.staff_count() == 1 and is_equal_approx(Combat.damage_mult, 1.4)
				and caster.skill_id(&"e") == StringName(tag + "_e") and caster.skill_id(&"r") == StringName(tag + "_r"))
		await _wait(0.8)
		await _shot(tag + "_0_mago")

		var before := _total()
		_longest = 0.0
		_last_frame = 0
		await _attack(1.4)
		lines.append("  quadro mais lento no 1º ataque: %.0f ms" % (_longest * 1000.0))
		_check("%s: primeiro ataque sem engasgo" % tag, _longest < 0.1)
		await _shot(tag + "_1_ataque")
		_check("%s: ataque causa dano (%d)" % [tag, _total() - before], _total() > before)
		match element:
			Elements.FOGO:
				_check("fogo: bonecos queimando", dummies.any(func(d: Node3D) -> bool: return Combat.status(d).burn_stacks > 0))
			Elements.GELO:
				_check("gelo: congela", dummies.any(func(d: Node3D) -> bool: return Combat.status(d).frozen > 0.0))
				_check("gelo puro: estilhaços em volta", player.get_children().any(func(n: Node) -> bool: return n is OrbitShards))
			Elements.RAIO:
				_check("raio: choque e pulo entre alvos", dummies.filter(func(d: Node3D) -> bool: return Combat.status(d).shock > 0.0).size() >= 3)
				_check("raio puro: dash em 1 s e mais rápido", player.dash_cooldown == 1.0 and player.speed > player.base_speed)

		for slot: StringName in [&"q", &"e", &"r"]:
			await _wait(1.2)
			_clear_status()
			before = _total()
			var id := caster.skill_id(slot)
			var action: StringName = ElementCaster.ACTIONS[slot]
			player.aim_target_override = Vector3(4.0, 0.0, -2.4)
			_longest = 0.0
			_last_frame = 0
			await _tap(action)
			var shot_at: float = {&"fogo_q": 0.22, &"fogo_e": 0.8, &"fogo_r": 1.0, &"gelo_q": 0.4,
					&"gelo_e": 1.4, &"gelo_r": 0.8, &"raio_q": 0.26, &"raio_e": 1.0, &"raio_r": 1.6}[id]
			await _wait(shot_at)
			await _shot("%s_2_%s" % [tag, slot])
			await _wait(maxf(0.0, 4.6 - shot_at))
			lines.append("  quadro mais lento em %s: %.0f ms (conta a captura de tela)" % [id, _longest * 1000.0])
			_check("%s (%s): causa dano (%d)" % [caster.skill_name(id), id, _total() - before], _total() > before)
			_check("%s entra em recarga" % id, caster.cooldown_left(id) > 0.0 and not caster.try_cast(slot))

		await _wait(1.5)
		_clear_status()
		before = _total()
		await _dash_through()
		await _shot(tag + "_3_dash")
		await _wait(1.0)
		_check("%s: rastro do dash fere (%d)" % [tag, _total() - before], _total() > before)
		player.global_position = Vector3.ZERO

	# ---------------- cada fusão
	var pairs := {Elements.PLASMA: [Elements.RAIO, Elements.FOGO], Elements.VAPOR: [Elements.FOGO, Elements.GELO],
			Elements.TORMENTA: [Elements.GELO, Elements.RAIO]}
	for id: StringName in pairs:
		await _reset(pairs[id])
		var tag := String(id)
		_check("%s: fusão ativa, 2 cajados, Q de cada um e R de fusão" % tag,
				caster.fusion() == id and player.model.staff_count() == 2
				and caster.skill_id(&"q") == StringName(String(pairs[id][0]) + "_q")
				and caster.skill_id(&"e") == StringName(String(pairs[id][1]) + "_q")
				and caster.skill_id(&"r") == id)
		await _wait(0.8)
		await _shot(tag + "_0_mago")
		var before := _total()
		var reactions := _reactions()
		await _attack(2.6)
		await _shot(tag + "_1_ataque")
		_check("%s: ataque alternado causa dano (%d)" % [tag, _total() - before], _total() > before)
		_check("%s: reação dispara (%d)" % [tag, _reactions() - reactions], _reactions() > reactions)
		await _wait(1.5)
		_clear_status()
		before = _total()
		player.aim_target_override = Vector3(4.0, 0.0, -2.4)
		await _tap(&"ultimate")
		var at: float = {Elements.PLASMA: 0.9, Elements.VAPOR: 0.75, Elements.TORMENTA: 1.0}[id]
		await _wait(at)
		await _shot(tag + "_2_fusao")
		await _wait(4.5 - at)
		_check("%s: habilidade de fusão causa dano (%d)" % [tag, _total() - before], _total() > before)
		_check("%s: depois o mago volta à velocidade normal" % tag, player.move_mult == 1.0)

	# ---------------- árvore de elementos
	await _reset([])
	var tree: ElementTree = main.element_tree
	await _tap(&"elements_menu")
	_check("Tab abre a árvore e pausa", tree.is_open() and paused)
	await _wait_frames(20)
	await _shot_full("arvore_0_mana")
	tree._toggle(Elements.FOGO)
	await _wait_frames(30)
	await _shot_full("arvore_1_fogo")
	tree._pick_fusion(Elements.TORMENTA)
	await _wait_frames(30)
	_check("estrela liga os dois elementos da fusão", caster.fusion() == Elements.TORMENTA)
	await _shot_full("arvore_2_tormenta")
	await _tap(InputSetup.PAUSE)
	_check("Esc fecha a árvore sem abrir o menu", not tree.is_open() and not paused and not main.pause_menu.is_open())
	await _wait(0.2)
	await _shot_full("jogo_hud")

	# ---------------- teclado e mouse de verdade
	await _reset([])
	await _press_key(KEY_2)
	_check("apertar a tecla 2 de verdade liga o fogo", caster.elements == [Elements.FOGO])
	await _press_key(KEY_Q)
	_check("apertar Q de verdade solta a Nova", caster.cooldown_left(&"fogo_q") > 0.0)
	await _press_key(KEY_TAB)
	_check("apertar Tab de verdade abre a árvore", tree.is_open())
	var gelo: Control = null
	for n in tree._nodes:
		if n.get_meta("element", &"") == Elements.GELO:
			gelo = n
			break
	await _click(gelo)
	_check("clique do mouse num nó liga o gelo", Elements.GELO in caster.elements)
	await _click(gelo)
	_check("clicar de novo desliga", not Elements.GELO in caster.elements)
	await _press_key(KEY_TAB)
	_check("Tab de novo fecha", not tree.is_open() and not paused)

	# ---------------- volta à mana pura
	await _reset([])
	var bolts: Array = []
	player.attacked.connect(func(b: ManaBolt) -> void: bolts.append(b))
	await _attack(0.1)
	_check("sem elemento o ataque é a mana de antes", bolts.size() == 1 and not bolts[0] is ElementBolt
			and Combat.fusion == &"" and Combat.damage_mult == 1.0)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	lines.append("%s: %d falha(s)" % ["TUDO OK" if fails == 0 else "FALHOU", fails])
	var f := FileAccess.open(out_dir.path_join("resultado.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	quit(0 if fails == 0 else 1)


func _reset(elements: Array) -> void:
	await _wait(1.0)
	caster.set_elements(elements)
	_clear_status()
	caster.reset_cooldowns()
	player.global_position = Vector3.ZERO
	await _wait(0.4)


func _clear_status() -> void:
	for d: Node3D in dummies:
		Combat.status(d).clear()


func _attack(time: float) -> void:
	player.aim_target_override = dummies[0].global_position
	Input.action_press(&"attack")
	await _wait(time)
	Input.action_release(&"attack")


func _dash_through() -> void:
	player.global_position = Vector3(0.8, 0.0, -2.5)
	await _wait_frames(3)
	Input.action_press(&"move_right")
	await _wait_frames(2)
	Input.action_press(&"dash")
	await process_frame
	Input.action_release(&"dash")
	await _wait(0.22)
	Input.action_release(&"move_right")


## Aperta uma ação. A árvore e o menu ouvem eventos; o jogo lê o estado.
func _tap(action: StringName) -> void:
	await process_frame
	var by_event := action == &"elements_menu" or action == InputSetup.PAUSE
	for down: bool in [true, false]:
		if by_event:
			var event := InputEventAction.new()
			event.action = action
			event.pressed = down
			Input.parse_input_event(event)
		elif down:
			Input.action_press(action)
		else:
			Input.action_release(action)
		await process_frame
		await process_frame


func _press_key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)
		await process_frame
		await process_frame


func _total() -> int:
	var n := 0
	for d in dummies:
		n += d.total_damage
	return n


func _reactions() -> int:
	var n := 0
	for d: Node3D in dummies:
		n += Combat.status(d).reactions
	return n


func _key(action: StringName) -> String:
	return InputSetup.event_text(InputSetup.get_binding(action, 0))


func _check(what: String, ok: bool) -> void:
	lines.append(("OK      " if ok else "FALHOU  ") + what)
	if not ok:
		fails += 1


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout
	await process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var view: PixelView = main.get_node("PixelView")
	var low := view.viewport.get_texture().get_image()
	var size := Vector2i(300, 190)
	var c := low.get_size() / 2 + Vector2i(40, -20)
	var crop := low.get_region(Rect2i(c - size / 2, size))
	crop.resize(size.x * 3, size.y * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join(file + ".png"))


func _shot_full(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
