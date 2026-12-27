extends SceneTree
## Testa os elementos com o jogo rodando (precisa de janela): cada ataque,
## habilidade, fusão, reação, a área, o visual do mago, a árvore e a volta à mana.
##   godot --path . --script res://tools/test_elements.gd -- <pasta_de_saída> [partes...]
## Partes (sem nenhuma, roda todas em fila, ~5 min): engasgo base raio fogo gelo
## plasma vapor tormenta. Uma não depende da outra: dá para rodar várias janelas
## ao mesmo tempo. "engasgo" mede o tempo dos quadros e deve rodar sozinha.
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.

const FUSED := {&"plasma": [Elements.RAIO, Elements.FOGO], &"vapor": [Elements.FOGO, Elements.GELO],
		&"tormenta": [Elements.GELO, Elements.RAIO]}
## Onde os bonecos ficam no teste: assim ele não depende do mapa.
const SPOTS := [Vector3(2.5, 0, -2.5), Vector3(4.3, 0, -1.2), Vector3(5.2, 0, -3.2), Vector3(3.6, 0, -4.6), Vector3(6, 0, 0.4), Vector3(1.2, 0, -4.4)]
const PARTS: Array[String] = ["engasgo", "base", "raio", "fogo", "gelo", "plasma", "vapor", "tormenta"]

## Área: um boneco parado entre o tamanho normal e o tamanho 1,5 de cada golpe.
## Só pode ser acertado com a área maior. A mira é (5, 0, 0) e o mago está na
## origem. [golpe, posição do boneco, segundos até acabar, outro boneco como isca]
const PROBES := {
	&"raio": [["ataque", Vector3(4.0, 0, 0.94), 0.8], ["pulo do ataque", Vector3(4.0, 0, 4.67), 0.8, Vector3(4, 0, 0)],
			["q", Vector3(5, 0, 6.55), 1.0], ["e", Vector3(5, 0, 4.05), 3.8], ["r", Vector3(0, 0, 9.05), 3.6],
			["dash", Vector3(1.6, 0, 0.87), 1.3]],
	&"fogo": [["ataque", Vector3(9, 0, 2.55), 1.4], ["q", Vector3(0, 0, 4.68), 0.8], ["e", Vector3(5, 0, 3.6), 1.5],
			["r", Vector3(5, 0, 4.68), 2.5], ["dash", Vector3(1.6, 0, 0.87), 1.3]],
	&"gelo": [["ataque", Vector3(3.84, 0, -1.187), 0.8], ["estilhaços em volta", Vector3(0, 0, 1.725), 2.6],
			["q", Vector3(3, 0, 1.24), 0.9], ["e", Vector3(5, 0, 4.05), 2.0], ["r", Vector3(0, 0, 11.55), 2.5],
			["dash", Vector3(1.6, 0, 0.99), 1.3]],
	&"plasma": [["ataque", Vector3(9, 0, 4.8), 1.2], ["q", Vector3(5, 0, 6.55), 1.0], ["e", Vector3(0, 0, 4.8), 1.0],
			["r", Vector3(4, 0, 0.94), 2.6], ["dash", Vector3(1.6, 0, 0.93), 1.3]],
	&"vapor": [["ataque", Vector3(7, 0, 0), 0.6], ["q", Vector3(0, 0, 4.93), 1.5], ["e", Vector3(3, 0, 1.8), 1.4],
			["r", Vector3(5.62, 0, 5.01), 2.4], ["dash", Vector3(1.6, 0, 1.05), 1.3]],
	&"tormenta": [["ataque", Vector3(4, 0, 1.24), 1.6], ["q", Vector3(5, 0, 3.3), 1.5], ["e", Vector3(5, 0, 4.55), 1.2],
			["r", Vector3(4, 0, 2.55), 4.0], ["dash", Vector3(1.6, 0, 0.99), 1.3]],
}

## Guarda os erros que o jogo soltar: um erro de script para a função no meio
## e, sem isto, o que faltou testar passaria em branco.
class ErrorList extends Logger:
	var list := PackedStringArray()
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool,
			type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			_lock.lock()
			list.append("%s (%s:%d, %s)" % [rationale if rationale != "" else code, file, line, function])
			_lock.unlock()


var errors := ErrorList.new()
var out_dir := "user://teste_elementos"
var lines := PackedStringArray()
var fails := 0
var main: Node
var world: Node3D
var player: Player
var caster: ElementCaster
var dummies: Array = []
var homes: Array = []
var _longest := 0.0     # quadro mais lento desde o último zero, em segundos
var _last_frame := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.add_logger(errors)
	process_frame.connect(func() -> void:
		var now := Time.get_ticks_usec()
		if _last_frame > 0:
			_longest = maxf(_longest, (now - _last_frame) / 1e6)
		_last_frame = now)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var chosen := args.slice(1)
	for part in chosen:
		if not part in PARTS:
			printerr("parte desconhecida: ", part, " (use ", ", ".join(PARTS), ")")
			quit(2)
			return
	DirAccess.make_dir_recursive_absolute(out_dir)
	InputSetup.save_path = "user://teste_atalhos_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))

	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(1.5)
	world = main.get_node("PixelView/WorldViewport/World")
	player = world.get_node("Player")
	caster = player.caster
	dummies = get_nodes_in_group(Combat.GROUP)
	for i in dummies.size():
		dummies[i].global_position = SPOTS[i]
	player.global_position = Vector3.ZERO
	homes = dummies.map(func(d: Node3D) -> Vector3: return d.global_position)

	for part in (chosen if not chosen.is_empty() else PARTS):
		lines.append("== " + part)
		match part:
			"engasgo": await _test_hitches()
			"base": await _test_base()
			"raio", "fogo", "gelo":
				await _test_pure(StringName(part))
				await _test_area(StringName(part), [StringName(part)])
			_:
				await _test_fusion(StringName(part))
				await _test_area(StringName(part), FUSED[StringName(part)])
		_check("%s: nenhum erro de script%s" % [part, "" if errors.list.is_empty() else ": " + errors.list[0]],
				errors.list.is_empty())
		errors.list.clear()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	lines.append("%s: %d falha(s)" % ["TUDO OK" if fails == 0 else "FALHOU", fails])
	var file := "resultado%s.txt" % ("" if chosen.is_empty() else "_" + "_".join(chosen))
	var f := FileAccess.open(out_dir.path_join(file), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	quit(0 if fails == 0 else 1)


# ---------------------------------------------------------------- partes

## O primeiro ataque de cada combinação não pode travar a tela.
func _test_hitches() -> void:
	for combo: Array in [[], [Elements.RAIO], [Elements.FOGO], [Elements.GELO], FUSED[&"plasma"], FUSED[&"vapor"],
			FUSED[&"tormenta"]]:
		await _reset(combo)
		await _wait(0.4)
		_longest = 0.0
		_last_frame = 0
		await _attack(0.7)
		_check("%s: primeiro ataque sem engasgo (quadro mais lento: %.0f ms)" % [" + ".join(combo) if combo else "mana",
				_longest * 1000.0], _longest < 0.1)


func _test_base() -> void:
	_check("há 6 bonecos para testar", dummies.size() == 6)
	_check("teclas: Q, E, R e Tab padrão", _key(&"skill_q") == "Q" and _key(&"skill_e") == "E"
			and _key(&"ultimate") == "R" and _key(&"elements_menu") == "Tab")
	_check("começa sem elemento, com um cajado", caster.elements.is_empty() and player.model.staff_count() == 1)

	# ---------------- 1, 2 e 3 não escolhem mais nada
	for key: Key in [KEY_1, KEY_2, KEY_3]:
		await _press_key(key)
	_check("1, 2 e 3 não ligam elemento", caster.elements.is_empty() and not InputMap.has_action(&"element_1"))
	caster.toggle(Elements.FOGO)
	_check("ligar o fogo", caster.elements == [Elements.FOGO])
	caster.toggle(Elements.FOGO)
	_check("desligar o fogo", caster.elements.is_empty())
	caster.toggle(Elements.RAIO)
	caster.toggle(Elements.GELO)
	_check("dois elementos = dois cajados", caster.elements.size() == 2 and player.model.staff_count() == 2)
	_check("terceiro elemento é recusado", not caster.toggle(Elements.FOGO) and caster.elements.size() == 2)
	caster.set_elements([])
	_check("desligar tudo volta à mana pura", caster.skill_id(&"q") == &"" and player.model.staff_count() == 1
			and is_equal_approx(player.attack_interval, 0.35))

	# trocar no meio do golpe: o cajado da mão esquerda deixa de existir
	await _reset([Elements.RAIO, Elements.FOGO])
	await _attack(0.05)
	caster.set_elements([Elements.RAIO])
	await _attack(0.05)
	caster.set_elements([])
	await _wait_frames(5)
	_check("trocar de elemento no meio do ataque", player.model.staff_count() == 1 and player.model._cast_hand == -1)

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
	caster.set_elements([Elements.FOGO])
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


## Um elemento sozinho.
func _test_pure(element: StringName) -> void:
	await _reset([element])
	var tag := String(element)
	_check("%s puro: 1 cajado, +40%% de dano, E e R próprios" % tag,
			player.model.staff_count() == 1 and is_equal_approx(Combat.damage_mult, 1.4)
			and caster.skill_id(&"e") == StringName(tag + "_e") and caster.skill_id(&"r") == StringName(tag + "_r"))
	await _wait(0.8)
	await _shot(tag + "_0_mago")

	var before := _total()
	await _attack(1.4)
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
	await _test_skills(tag, {&"fogo_q": 0.22, &"fogo_e": 0.8, &"fogo_r": 1.0, &"gelo_q": 0.4, &"gelo_e": 1.4,
			&"gelo_r": 0.8, &"raio_q": 0.26, &"raio_e": 1.0, &"raio_r": 1.6})
	await _test_dash(tag)


## Dois elementos: o ataque, Q, E e R são os da fusão.
func _test_fusion(id: StringName) -> void:
	var pair: Array = FUSED[id]
	var tag := String(id)
	await _reset(pair)
	_check("%s: fusão ativa, 2 cajados, Q e E transformadas e R de fusão" % tag,
			caster.fusion() == id and player.model.staff_count() == 2
			and caster.skill_id(&"q") == StringName("%s_%s" % [id, pair[0]])
			and caster.skill_id(&"e") == StringName("%s_%s" % [id, pair[1]])
			and caster.skill_id(&"r") == id)
	var names := {}
	for element: StringName in Elements.ORDER:
		for i in Elements.NODES[element].size():
			names[Elements.NODES[element][i].name] = true
	var own := [caster.attack_name(), caster.skill_name(caster.skill_id(&"q")), caster.skill_name(caster.skill_id(&"e")),
			caster.skill_name(caster.skill_id(&"r"))]
	_check("%s: ataque, Q, E e R com nome próprio (%s)" % [tag, ", ".join(own)],
			own.all(func(n: String) -> bool: return n != "" and not names.has(n)))
	await _wait(0.8)
	await _shot(tag + "_0_mago")

	# o jeito de cada ataque: esfera que explode, sopro em todos, disco que volta
	var shots: Array[String] = []
	var count_shot := func(b: ManaBolt) -> void:
		shots.append("nenhum" if b == null else ("elemento" if b is ElementBolt else "mana"))
	player.attacked.connect(count_shot)
	var hits: Array = dummies.map(func(d: Node3D) -> int: return d.hits)
	await _attack(0.05)
	_check("%s: os dois cajados atacam juntos" % tag, player.model._cast_hand == 0)
	await _wait(1.6)
	player.attacked.disconnect(count_shot)
	var first: int = dummies[0].hits - hits[0]
	match id:
		Elements.PLASMA:
			var others := range(1, 6).filter(func(i: int) -> bool: return dummies[i].hits > hits[i]).size()
			_check("plasma: a esfera explode e os arcos pegam os vizinhos (%d)" % others,
					shots == ["elemento"] and first >= 1 and others >= 1)
		Elements.VAPOR:
			_check("vapor: sopro sem projétil acerta quem está na frente", shots == ["nenhum"] and first >= 1)
		Elements.TORMENTA:
			_check("tormenta: o disco acerta na ida e na volta (%d) e some" % first, shots == ["nenhum"] and first >= 2
					and not world.get_children().any(func(n: Node) -> bool: return n is TempestSpells.FrostDisc))
	_clear_status()
	await _wait(1.0)

	var before := _total()
	var reactions := _reactions()
	await _attack(2.6)
	await _shot(tag + "_1_ataque")
	_check("%s: ataque novo causa dano (%d)" % [tag, _total() - before], _total() > before)
	_check("%s: reação dispara (%d)" % [tag, _reactions() - reactions], _reactions() > reactions)
	await _test_skills(tag, {&"plasma_raio": 0.4, &"plasma_fogo": 0.45, &"plasma": 0.9, &"vapor_fogo": 0.3,
			&"vapor_gelo": 0.65, &"vapor": 0.75, &"tormenta_gelo": 0.6, &"tormenta_raio": 0.4, &"tormenta": 1.0})
	_check("%s: depois o mago volta à velocidade normal" % tag, player.move_mult == 1.0)
	await _test_dash(tag)


## Q, E e R: causam dano e entram em recarga. `shot_at`: quando fotografar.
func _test_skills(tag: String, shot_at: Dictionary) -> void:
	for slot: StringName in ElementCaster.SLOTS:
		await _wait(1.0)
		_clear_status()
		var before := _total()
		var id := caster.skill_id(slot)
		player.aim_target_override = Vector3(4.0, 0.0, -2.4)
		await _tap(ElementCaster.ACTIONS[slot])
		await _wait(shot_at[id])
		await _shot("%s_2_%s" % [tag, slot])
		await _wait(maxf(0.0, 4.6 - shot_at[id]))
		_check("%s (%s): causa dano (%d)" % [caster.skill_name(id), id, _total() - before], _total() > before)
		_check("%s entra em recarga" % id, caster.cooldown_left(id) > 0.0 and not caster.try_cast(slot))


func _test_dash(tag: String) -> void:
	await _wait(1.5)
	_clear_status()
	var before := _total()
	await _dash_through()
	await _shot(tag + "_3_dash")
	await _wait(1.0)
	_check("%s: rastro do dash fere (%d)" % [tag, _total() - before], _total() > before)
	player.global_position = Vector3.ZERO


## Com `spell_area` maior o mesmo golpe alcança mais longe, na mesma medida.
func _test_area(tag: StringName, elements: Array) -> void:
	var probe: TrainingDummy = dummies[0]
	var bait: TrainingDummy = dummies[1]
	Engine.time_scale = 4.0
	for data: Array in PROBES[tag]:
		var reached: Array[int] = []
		for size: float in [1.0, 1.5]:
			for d: Node3D in dummies:
				d.global_position = Vector3(300, 0, 300)
			player.spell_area = size
			await _reset([])
			await _reset(elements)
			await _wait(1.0)
			player.aim_target_override = Vector3(5, 0, 0)
			if data.size() > 3:
				bait.global_position = data[3]
			probe.global_position = data[1]
			await physics_frame
			await physics_frame
			var before := probe.total_damage
			match data[0]:
				"ataque", "pulo do ataque": await _tap(&"attack")
				"q", "e", "r": caster.try_cast(StringName(data[0]))
				"dash":
					if caster._orbit:  # os estilhaços do gelo também pegariam o boneco
						caster._orbit.process_mode = Node.PROCESS_MODE_DISABLED
					Input.action_press(&"move_right")
					await _wait_frames(2)
					await _tap(&"dash")
					Input.action_release(&"move_right")
			await _wait(data[2])
			reached.append(probe.total_damage - before)
		_check("%s, %s: só alcança o boneco com a área em 1,5 (dano %d e %d)" % [tag, data[0], reached[0], reached[1]],
				reached[0] == 0 and reached[1] > 0)
	Engine.time_scale = 1.0
	player.spell_area = 1.0
	for i in dummies.size():
		dummies[i].global_position = homes[i]


# ---------------------------------------------------------------- peças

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
