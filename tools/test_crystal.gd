extends SceneTree
## Testa o cristal do meio do mapa, a escolha das árvores e cada nó da árvore
## básica, com o jogo rodando (precisa de janela). A parte "fonte" testa a fonte que abre a árvore:
##   godot --path . --script res://tools/test_crystal.gd -- <pasta_de_saída> [partes...]
## Partes (sem nenhuma, roda todas): menu fonte regras dash tiro alcance. Uma não
## depende da outra: dá para rodar várias janelas ao mesmo tempo.
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.

const Talents := preload("res://systems/talents/mage_talents.gd")
const PARTS: Array[String] = ["menu", "fonte", "regras", "dash", "tiro", "alcance"]
const COMBOS := [[], [Elements.RAIO], [Elements.FOGO], [Elements.GELO], [Elements.RAIO, Elements.FOGO],
		[Elements.FOGO, Elements.GELO], [Elements.GELO, Elements.RAIO]]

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
var out_dir := "user://teste_cristal"
var lines := PackedStringArray()
var fails := 0
var main: Node
var player: Player
var talents: Talents
var dummies: Array = []


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.add_logger(errors)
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
	var world: Node = main.get_node("PixelView/WorldViewport/World")
	player = world.get_node("Player")
	talents = player.talents
	dummies = get_nodes_in_group(Combat.GROUP)
	while dummies.size() < 6:  # o treino tem quatro; o teste usa seis
		var extra := TrainingDummy.new()
		world.add_child(extra)
		dummies.append(extra)
	# chão aberto, para o teste não depender do mapa
	if chosen != PackedStringArray(["fonte"]):
		world.get_node("Fonte").position.x = 200.0  # o meio do salão fica livre para o teste
	var spots := [Vector3(-1.2, 0, -2.9), Vector3(0.8, 0, -1.6), Vector3(1.9, 0, -3.6), Vector3(0.1, 0, -4.8), Vector3(2.7, 0, -0.6), Vector3(-2.6, 0, -4.5)]
	for i in dummies.size():
		dummies[i].global_position = spots[i]

	for part in (chosen if not chosen.is_empty() else PARTS):
		lines.append("== " + part)
		match part:
			"menu": await _test_menu(world)
			"fonte": await _test_fountain(world)
			"regras": await _test_rules()
			"dash": await _test_dash()
			"tiro": await _test_attack()
			"alcance": await _test_reach()
	_check("nenhum erro de script%s" % ("" if errors.list.is_empty() else ": " + "; ".join(errors.list)), errors.list.is_empty())

	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	lines.append("%s: %d falha(s)" % ["TUDO OK" if fails == 0 else "FALHOU", fails])
	var f := FileAccess.open(out_dir.path_join("resultado%s.txt" % ("" if chosen.is_empty() else "_" + "_".join(chosen))), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	quit(0 if fails == 0 else 1)


func _test_menu(world: Node) -> void:
	var crystal: Node3D = world.get_node("TreeCrystal")
	var menu: CanvasLayer = main.crystal_menu
	_check("interagir é F e aparece nos atalhos", InputSetup.event_text(InputSetup.get_binding(&"interact", 0)) == "F")
	await _shot("01_inicio")
	await _press_key(KEY_F)
	_check("longe do cristal, F não abre nada", not menu.is_open() and not paused)
	_check("escondido no lobby, o cristal não avisa", not crystal.visible and not crystal.near)
	crystal.visible = true  # o resto do teste é com ele ligado
	# anda até ele e tromba: não atravessa
	player.global_position = crystal.global_position + Vector3(0, 0, 2.6)
	await _wait(0.2)
	Input.action_press(&"move_up")
	await _wait(1.2)
	Input.action_release(&"move_up")
	var gap := Combat.flat_distance(player.global_position, crystal.global_position)
	_check("o cristal é sólido (parou a %.2f)" % gap, gap > 0.7 and gap < 1.0)
	_check("perto, o cristal avisa", crystal.near)
	await _shot("02_perto")
	await _press_key(KEY_F)
	_check("F abre a escolha e pausa", menu.is_open() and paused and not main.element_hud.visible)
	await _wait(0.9)
	_check("o cristal se abre com o jogo pausado", crystal.openness() == 1.0)
	await _shot("03_escolha")

	await _click(menu._cards[1])
	_check("clicar em Básica abre a árvore básica", main.basic_tree.is_open() and not menu.is_open() and paused)
	await _wait(0.2)
	await _shot("04_basica")
	await _press_key(KEY_ESCAPE)
	_check("Esc volta para a escolha", menu.is_open() and not main.basic_tree.is_open() and paused)
	await _click(menu._cards[0])
	_check("clicar em Elementos abre a de elementos", main.element_tree.is_open() and not menu.is_open())
	await _wait(0.2)
	await _shot("05_elementos")
	await _press_key(KEY_F)
	_check("F fecha tudo e volta ao jogo", not main.element_tree.is_open() and not menu.is_open() and not paused
			and main.element_hud.visible and not main.pause_menu.is_open())
	await _wait(0.8)
	_check("o cristal se fecha e a câmera volta ao mago", crystal.openness() == 0.0
			and main.crystal_menu.camera.target == player)

	await _press_key(KEY_F)
	await _press_key(KEY_ESCAPE)
	_check("Esc na escolha volta ao jogo sem abrir o menu", not menu.is_open() and not paused
			and not main.pause_menu.is_open())
	var by_crystal := player.global_position
	player.global_position = (world.get_node("Deusa") as Node3D).global_position + Vector3(0, 0, 3.6)
	await _wait(0.2)
	await _press_key(KEY_E)
	_check("na deusa, E abre a árvore de elementos", main.element_tree.is_open() and paused)
	await _press_key(KEY_ESCAPE)
	_check("aberta na deusa, o Esc volta direto ao jogo", not main.element_tree.is_open() and not menu.is_open() and not paused)
	player.global_position = by_crystal
	await _wait(0.2)

	# clica nos nós de verdade
	await _press_key(KEY_F)
	await _click(menu._cards[1])
	for n in main.basic_tree._nodes:
		if n.has_meta("talent"):
			await _click(n)
	var on := Talents.NODES.keys().filter(talents.has)
	_check("clicar liga só os nós prontos (%d)" % on.size(), on.size() == 10 and on.all(Talents.is_ready))
	for i in 2:
		talents.press(Talents.MAOS)
	await _shot("06_basica_ligada")
	await _press_key(KEY_F)
	_check("F fecha a árvore e volta ao jogo", not paused and not main.basic_tree.is_open() and not menu.is_open())
	main.pause_menu.open()
	main.pause_menu._show_settings()
	await _wait_frames(4)
	await _shot("07_atalhos")
	await _press_key(KEY_ESCAPE)
	await _press_key(KEY_ESCAPE)
	_check("menu do Esc continua funcionando", not paused)
	talents.clear()


func _test_fountain(world: Node) -> void:
	var fountain: Node3D = world.get_node("Fonte")
	fountain.position.x = 0.0
	for d: Node3D in dummies:
		d.global_position.x += 100.0
	var tree: CanvasLayer = main.basic_tree
	player.caster.set_elements([Elements.GELO])
	var skill := player.caster.skill_id(&"e")
	player.global_position = fountain.global_position + Vector3(0, 0, 6.0)
	await _wait(0.2)
	_check("longe da fonte ela não avisa", not fountain.near)
	Input.action_press(&"move_up")
	await _wait(1.2)
	Input.action_release(&"move_up")
	var gap := Combat.flat_distance(player.global_position, fountain.global_position)
	_check("a fonte é sólida (parou a %.2f)" % gap, gap > 2.9 and gap < 3.5)
	_check("perto, a fonte avisa", fountain.near)
	await _shot("08_fonte")
	await _press_key(KEY_E)
	_check("na fonte, E abre a árvore de passivas e pausa", tree.is_open() and paused and not main.element_tree.is_open())
	_check("e não solta a habilidade", player.caster.cooldown_left(skill) == 0.0)
	for n in tree._nodes:
		if n.has_meta("talent") and n.get_meta("talent") in [Talents.VIDA, Talents.MANA]:
			for i in 5:
				await _click(n)
	_check("vida e mana até o nível 5: 150 e 150, já cheias", player.max_health == 150 and player.health == 150
			and is_equal_approx(player.max_mana, 150.0) and is_equal_approx(player.mana, 150.0))
	await _shot("09_passivas")
	await _press_key(KEY_E)
	_check("E de novo fecha e volta ao jogo", not tree.is_open() and not paused and main.element_hud.visible)
	await _press_key(KEY_E)
	await _press_key(KEY_ESCAPE)
	_check("aberta na fonte, o Esc volta direto ao jogo", not tree.is_open() and not main.crystal_menu.is_open()
			and not paused and not main.pause_menu.is_open())
	_check("fechar não solta a habilidade", player.caster.cooldown_left(skill) == 0.0)
	player.health = 40
	talents.press(Talents.VIDA)
	_check("tirar a vida extra não mata nem passa do máximo", player.max_health == 100 and player.health == 40)
	talents.press(Talents.VIDA)
	_check("a vida nova vem cheia, a perdida não volta", player.max_health == 110 and player.health == 50)
	talents.clear()
	_check("limpar volta a 100 de vida e de mana", player.max_health == 100 and is_equal_approx(player.max_mana, 100.0)
			and player.mana <= player.max_mana)
	player.global_position = fountain.global_position + Vector3(0, 0, 6.0)
	await _wait(0.2)
	await _press_key(KEY_E)
	_check("longe da fonte, E volta a ser habilidade", not tree.is_open() and player.caster.cooldown_left(skill) > 0.0)
	player.caster.set_elements([])
	world.get_node("Fonte").position.x = 200.0  # o meio do salão fica livre para o teste


func _test_rules() -> void:
	for i in 5:
		talents.press(Talents.PASSOS)
	_check("nó pequeno vai até 5 (+15% de velocidade)", talents.level(Talents.PASSOS) == 5
			and is_equal_approx(player.speed, player.base_speed * 1.15))
	player.caster.set_elements([Elements.RAIO])
	_check("soma com o bônus do raio", is_equal_approx(player.speed, player.base_speed * 1.1 * 1.15))
	for i in 5:
		talents.press(Talents.FOLEGO)
	player.caster.sky.light(Elements.RAIO, Elements.DASH, 0)  # com a Cadência do dash passaria do limite
	_check("recarga do dash respeita o limite de 0,8 s", is_equal_approx(player.dash_cooldown, 0.8))
	player.caster.set_elements([])
	talents.press(Talents.PASSOS)
	_check("o clique depois do máximo volta a zero", talents.level(Talents.PASSOS) == 0
			and is_equal_approx(player.speed, player.base_speed))
	_check("nó em breve não liga", not talents.press(&"chance") and not talents.has(&"chance"))
	talents.clear()
	_check("limpar volta tudo ao normal", is_equal_approx(player.dash_cooldown, 1.5)
			and is_equal_approx(player.attack_interval, 0.35) and is_equal_approx(player.attack_range, 9.0))


func _test_dash() -> void:
	talents.press(Talents.DASH_DUPLO)
	player.global_position = Vector3(-6, 0, 3)
	await _wait(0.3)
	var used := 0
	for i in 3:
		if player.is_dash_ready():
			used += 1
		await _tap(&"dash")
		await _wait(0.25)
	_check("Dash Duplo: 2 seguidos e o terceiro espera (%d)" % used, used == 2)
	var backs := [0]
	player.dash_recharged.connect(func() -> void: backs[0] += 1)
	await _wait(3.0)
	_check("os dois recarregam, um de cada vez (%d)" % backs[0], backs[0] == 2 and player._dashes == 2)
	talents.clear()
	await _wait_frames(3)
	_check("sem o nó, volta a 1 dash", player._dashes == 1)

	# sem Passo Fantasma o boneco segura; com ele, o mago passa e fere
	for ghost: bool in [false, true]:
		if ghost:
			talents.press(Talents.FANTASMA)
		for combo: Array in ([[]] if not ghost else COMBOS):
			player.caster.set_elements(combo)
			var dummy: Node3D = dummies[0]
			player.global_position = dummy.global_position + Vector3(0, 0, 1.4)
			await _wait(1.7)
			var before: int = dummy.hits
			Input.action_press(&"move_up")
			await _wait_frames(2)
			await _tap(&"dash")
			Input.action_release(&"move_up")
			await _wait(0.35)
			var passed: bool = player.global_position.z < dummy.global_position.z - 0.5
			if ghost:
				_check("Passo Fantasma %s: atravessa e fere" % _name(combo), passed and dummy.hits > before)
			else:
				_check("sem Passo Fantasma o boneco segura o dash", not passed and dummy.hits == before)
	await _wait(0.3)
	for t: Node3D in player._passing:
		lines.append("  ainda atravessando %s a %.2f" % [t.name, Combat.flat_distance(t.global_position, player.global_position)])
	# para dentro do boneco e dá outro dash dali: ninguém pode ficar esquecido
	player.global_position = dummies[0].global_position + Vector3(0, 0, 3.2)
	for i in 2:
		await _wait(1.7)
		Input.action_press(&"move_up")
		await _tap(&"dash")
		Input.action_release(&"move_up")
		await _wait(0.35)
		lines.append("  dash %d terminou a %.2f do boneco" % [i + 1,
				Combat.flat_distance(player.global_position, dummies[0].global_position)])
	var left := player.get_collision_exceptions()
	_check("depois do dash volta a trombar (%s)" % [left], left.is_empty() and player._passing.is_empty())
	talents.clear()
	player.caster.set_elements([])


## Conta os tiros e deixa só um boneco por perto.
func _alone(count: Array) -> Node3D:
	player.attacked.connect(func(_b: ManaBolt) -> void: count[0] += 1)
	for i in range(1, dummies.size()):
		dummies[i].global_position = Vector3(300, 0, 300 + i * 9)
	return dummies[0]


func _test_attack() -> void:
	var count := [0]
	var dummy := _alone(count)
	dummy.global_position = Vector3(2.5, 0, 2.0)
	player.global_position = Vector3(-0.5, 0, 2.0)
	for combo: Array in COMBOS:
		var tag := _name(combo)
		talents.clear()
		player.caster.set_elements(combo)
		await _wait(1.8)  # o chão em chamas do golpe anterior precisa apagar
		var one: Array = await _hit_once(dummy, count)
		talents.press(Talents.TIRO_DUPLO)
		var two: Array = await _hit_once(dummy, count)
		talents.clear()
		talents.press(Talents.QUINTO)
		player._shots = 4
		var strong: Array = await _hit_once(dummy, count)
		_check("Tiro Duplo %s: 2 tiros (dano %d para %d)" % [tag, one[1], two[1]], one[0] == 1 and two[0] == 2
				and (two[1] > one[1] or combo == COMBOS[5]))
		_check("Quinto Tiro %s: bate mais forte (dano %d para %d)" % [tag, one[1], strong[1]], strong[1] > one[1] * (1.5 if combo.size() < 2 else 1.3))
	# no Fogo Verdadeiro o segundo jato sai para trás
	talents.clear()
	talents.press(Talents.TIRO_DUPLO)
	player.caster.set_elements(COMBOS[5])
	dummy.global_position = Vector3(-3.0, 0, 2.0)
	var back: Array = await _hit_once(dummy, count, Vector3(5, 0, 2))
	_check("Tiro Duplo no Fogo Verdadeiro acerta quem está atrás (dano %d)" % back[1], back[1] > 0)


func _test_reach() -> void:
	var count := [0]
	var dummy := _alone(count)
	# um boneco logo depois do limite normal
	for data: Array in [[COMBOS[0], 9.7], [COMBOS[1], 10.0], [COMBOS[3], 9.7], [COMBOS[5], 6.6], [COMBOS[6], 9.8]]:
		var reached: Array[int] = []
		for far: bool in [false, true]:
			talents.clear()
			if far:
				for i in 5:
					talents.press(Talents.OLHO)
			player.caster.set_elements(data[0])
			player.global_position = Vector3(-5, 0, 2)
			dummy.global_position = Vector3(-5.0 + data[1], 0, 2)
			reached.append((await _hit_once(dummy, count))[1])
		_check("Olho Longo %s: só alcança com o nó (dano %d e %d)" % [_name(data[0]), reached[0], reached[1]],
				reached[0] == 0 and reached[1] > 0)

	# cadência: quantos ataques em 3 s
	player.caster.set_elements([])
	var rates: Array[int] = []
	for fast: bool in [false, true]:
		talents.clear()
		if fast:
			for i in 5:
				talents.press(Talents.MAOS)
		await _wait(0.6)
		count[0] = 0
		Input.action_press(&"attack")
		await _wait(3.0)
		Input.action_release(&"attack")
		rates.append(count[0])
	_check("Mãos Rápidas: mais ataques em 3 s (%d para %d)" % rates, rates[1] > rates[0])
	talents.press(Talents.TIRO_DUPLO)
	await _wait(0.3)
	Input.action_press(&"attack")
	await _wait(0.2)
	Input.action_release(&"attack")
	await _shot("08_tiro_duplo")


## Um clique. Devolve [tiros, dano no boneco].
func _hit_once(dummy: Node3D, count: Array, aim: Variant = null) -> Array:
	Combat.status(dummy).clear()
	await _wait(0.6)
	Combat.status(dummy).clear()
	player.aim_target_override = aim if aim != null else dummy.global_position
	count[0] = 0
	player.caster._shot = 0  # as fusões alternam as marcas: começa sempre igual
	var before: int = dummy.total_damage
	await _tap(&"attack")
	await _wait(1.5)
	return [count[0], dummy.total_damage - before]


func _name(combo: Array) -> String:
	return "+".join(combo) if combo else "mana"


# ---------------------------------------------------------------- peças

func _tap(action: StringName) -> void:
	await process_frame
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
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
	root.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
