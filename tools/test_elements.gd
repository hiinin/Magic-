extends SceneTree
## Testa os elementos com o jogo rodando (precisa de janela): cada ataque,
## habilidade, fusão, reação, a área, o visual do mago, a árvore e a volta à mana.
##   godot --path . --script res://tools/test_elements.gd -- <pasta_de_saída> [partes...]
## Partes (sem nenhuma, roda todas em fila, ~9 min): engasgo base estrelas raio
## fogo gelo plasma vapor tormenta e, com o que cada estrela da Ascensão muda, pontas_fogo
## pontas_raio pontas_gelo pontas_fusao. Uma não depende da outra: dá para rodar várias
## janelas ao mesmo tempo. "engasgo" mede o tempo dos quadros e deve rodar sozinha.
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.

const ElementSky := preload("res://systems/elements/element_sky.gd")
const FUSED := {&"plasma": [Elements.RAIO, Elements.FOGO], &"vapor": [Elements.FOGO, Elements.GELO],
		&"tormenta": [Elements.GELO, Elements.RAIO]}
## Onde os bonecos ficam no teste: assim ele não depende do mapa.
const SPOTS := [Vector3(2.5, 0, -2.5), Vector3(4.3, 0, -1.2), Vector3(5.2, 0, -3.2), Vector3(3.6, 0, -4.6), Vector3(6, 0, 0.4), Vector3(1.2, 0, -4.4)]
## Em frente à deusa, onde a tecla abre a árvore.
const AT_GODDESS := Vector3(10.4, 0, -11.2)
const PARTS: Array[String] = ["engasgo", "base", "estrelas", "raio", "fogo", "gelo", "plasma", "vapor", "tormenta",
		"pontas_fogo", "pontas_raio", "pontas_gelo", "pontas_fusao"]

## Área: um boneco parado entre o tamanho normal e o tamanho 1,5 de cada golpe.
## Só pode ser acertado com a área maior. A mira é (5, 0, 0) e o mago está na
## origem. [golpe, posição do boneco, segundos até acabar, outro boneco como isca]
const PROBES := {
	&"raio": [["ataque", Vector3(4.0, 0, 0.94), 0.8], ["pulo do ataque", Vector3(4.0, 0, 4.67), 0.8, Vector3(4, 0, 0)],
			["q", Vector3(5, 0, 6.55), 1.0], ["e", Vector3(5, 0, 4.05), 3.8], ["r", Vector3(0, 0, 9.05), 3.6],
			["dash", Vector3(1.6, 0, 0.87), 1.3], ["melhoria do dash", Vector3(5, 0, 0), 0.8]],
	&"fogo": [["ataque", Vector3(9, 0, 2.55), 1.4], ["q", Vector3(0, 0, 4.68), 0.8], ["e", Vector3(5, 0, 3.6), 1.5],
			["r", Vector3(5, 0, 4.68), 2.5], ["dash", Vector3(1.6, 0, 0.87), 1.3], ["melhoria do dash", Vector3(-2.3, 0, 0), 0.8]],
	&"gelo": [["ataque", Vector3(3.84, 0, -1.187), 0.8], ["estilhaços em volta", Vector3(0, 0, 1.725), 2.6],
			["q", Vector3(3, 0, 1.24), 0.9], ["e", Vector3(5, 0, 4.05), 2.0], ["r", Vector3(0, 0, 11.55), 2.5],
			["dash", Vector3(1.6, 0, 0.99), 1.3], ["melhoria do dash", Vector3(-2.5, 0, 0), 1.4]],
	&"plasma": [["ataque", Vector3(9, 0, 4.8), 1.2], ["q", Vector3(5, 0, 6.55), 1.0], ["e", Vector3(0, 0, 4.8), 1.0],
			["r", Vector3(4, 0, 0.94), 2.6], ["dash", Vector3(1.6, 0, 0.93), 1.3]],
	&"vapor": [["ataque", Vector3(7, 0, 0), 0.6], ["q", Vector3(0, 0, 4.93), 1.5], ["e", Vector3(3, 0, 1.8), 2.4],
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
var _owners: Array = []  # de quem são as estrelas medidas em _test_ascension
var _tried: Array = []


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
	world.get_node("Fonte").position.x = 200.0  # o meio do salão fica livre para o teste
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
			"estrelas":
				_test_links()
				await _test_marks()
			"pontas_fogo", "pontas_raio", "pontas_gelo": await _test_ascension([StringName(part.trim_prefix("pontas_"))])
			"pontas_fusao": await _test_ascension(FUSED.keys())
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
	_check("teclas: Q, E, R e E na deusa", _key(&"skill_q") == "Q" and _key(&"skill_e") == "E"
			and _key(&"ultimate") == "R" and _key(&"goddess") == "E")
	_check("começa sem elemento, com um cajado", caster.elements.is_empty() and player.model.staff_count() == 1)

	# ---------------- 1, 2 e 3 não escolhem mais nada
	for key: Key in [KEY_1, KEY_2, KEY_3]:
		await _press_key(key)
	_check("1, 2 e 3 não ligam elemento", caster.elements.is_empty() and not InputMap.has_action(&"element_1"))
	caster.sky.press(&"fogo/ataque")
	_check("acender a primeira estrela liga o fogo", caster.elements == [Elements.FOGO])
	caster.sky.press(&"fogo/ataque")
	_check("apagar desliga o fogo", caster.elements.is_empty())
	caster.sky.press(&"raio/ataque")
	caster.sky.press(&"gelo/ataque")
	_check("dois elementos = dois cajados", caster.elements.size() == 2 and player.model.staff_count() == 2)
	_check("terceiro elemento é recusado", not caster.sky.press(&"fogo/ataque") and caster.elements.size() == 2)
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
	await _press_key(KEY_TAB)
	await _press_key(KEY_E)
	_check("longe da deusa, nem Tab nem E abrem a árvore", not tree.is_open() and not paused)
	player.global_position = AT_GODDESS
	await _wait(0.2)
	await _press_key(KEY_TAB)
	_check("na deusa, Tab também não abre", not tree.is_open() and not paused)
	await _tap(&"goddess")
	_check("na deusa, a tecla abre a árvore e pausa", tree.is_open() and paused)
	await _wait_frames(20)
	await _shot_full("arvore_0_mana")
	for id: StringName in [&"fogo/ataque", &"fogo/marca", &"fogo/q"]:
		tree._press(id)
	await _wait_frames(30)
	await _shot_full("arvore_1_fogo")
	caster.sky.fill(FUSED[&"tormenta"])
	await _wait_frames(30)
	_check("com as estrelas da Tormenta, a fusão liga", caster.fusion() == Elements.TORMENTA)
	await _shot_full("arvore_2_tormenta")
	var win := root.size  # janela mais quadrada: o céu inteiro continua cabendo
	root.size = Vector2i(1280, 960)
	await _wait_frames(6)
	var view := root.get_visible_rect()
	_check("janela 4:3: toda estrela continua na tela", tree._buttons.values().all(func(b: Control) -> bool:
		return view.encloses(Rect2(b.get_global_transform_with_canvas() * Vector2.ZERO, Vector2.ONE))))
	await _shot_full("arvore_3_janela")
	root.size = win
	await _wait_frames(6)
	await _tap(InputSetup.PAUSE)
	_check("Esc fecha a árvore sem abrir o menu", not tree.is_open() and not paused and not main.pause_menu.is_open())
	await _wait(0.2)
	await _shot_full("jogo_hud")

	# ---------------- teclado e mouse de verdade
	await _reset([])
	caster.set_elements([Elements.FOGO])
	await _press_key(KEY_Q)
	_check("apertar Q de verdade solta a Nova", caster.cooldown_left(&"fogo_q") > 0.0)
	player.global_position = AT_GODDESS
	await _wait(0.2)
	await _press_key(KEY_E)
	_check("apertar E de verdade na deusa abre a árvore", tree.is_open())
	var gelo: Control = tree._buttons[&"gelo/ataque"]
	await _click(gelo)
	_check("clique do mouse numa estrela liga o gelo", Elements.GELO in caster.elements)
	await _click(gelo)
	_check("clicar de novo desliga", not Elements.GELO in caster.elements)
	caster.set_elements([])
	await _click(tree._buttons[&"raio/q"])
	_check("clicar numa estrela solta do centro não acende", caster.sky.count() == 0)
	var one_by_one := true
	for star: Dictionary in Elements.NODES[Elements.RAIO]:
		var had: int = caster.sky.count()
		var id := ElementSky.id_of(Elements.RAIO, star.id)
		var swaps := caster.sky.has(ElementSky.rival_of(id))
		await _click(tree._buttons[id])
		one_by_one = one_by_one and caster.sky.has(id) and caster.sky.count() == had + (0 if swaps else 1)
	_check("clique a clique, as 17 do raio acendem; nas duplas, uma troca a outra", one_by_one and caster.sky.count() == 13)
	await _press_key(KEY_E)
	_check("E de novo fecha", not tree.is_open() and not paused)
	_check("e não solta a habilidade da E", caster.skill_id(&"e") != &"" and caster.cooldown_left(caster.skill_id(&"e")) == 0.0)

	await _test_mana()

	# ---------------- volta à mana pura
	await _reset([])
	var bolts: Array = []
	player.attacked.connect(func(b: ManaBolt) -> void: bolts.append(b))
	await _attack(0.1)
	_check("sem elemento o ataque é a mana de antes", bolts.size() == 1 and not bolts[0] is ElementBolt
			and Combat.fusion == &"" and Combat.damage_mult == 1.0)


## A mana: habilidade gasta, sem mana não sai, e 1 s sem atacar enche tudo de uma vez.
func _test_mana() -> void:
	await _reset([Elements.FOGO])
	player.aim_target_override = Vector3(5, 0, 0)
	var spent: Array = [player.mana]
	for slot: StringName in ElementCaster.SLOTS:
		caster.try_cast(slot)
		spent.append(player.mana)
	_check("Q, E e R seguidas gastam 20, 30 e 50 de mana %s" % [spent], spent == [100.0, 80.0, 50.0, 0.0])
	caster.refresh()
	player.mana = 10.0
	var short := [0]
	var full := [0]
	var on_short := func() -> void: short[0] += 1
	var on_full := func() -> void: full[0] += 1
	caster.out_of_mana.connect(on_short)
	player.mana_filled.connect(on_full)
	_check("sem mana a habilidade não sai, não gasta e não entra em recarga", not caster.try_cast(&"q")
			and player.mana == 10.0 and caster.cooldown_left(&"fogo_q") == 0.0 and short[0] == 1)
	player.break_rest()
	await _wait(0.6)
	await _tap(&"attack")
	await _wait(0.7)
	_check("atacar no meio do descanso adia a volta", player.mana == 10.0 and full[0] == 0)
	for i in 60:
		if full[0] == 0:
			await _wait(0.03)
	_check("1 s sem atacar e a mana volta inteira", player.mana == player.max_mana and full[0] == 1)
	await _wait_frames(2)
	var hud: ElementHud = main.element_hud
	_check("e a barra pisca", hud._blink > 0.0)
	await _wait(0.8)
	_check("uma vez só", hud._blink == 0.0 and full[0] == 1)
	caster.out_of_mana.disconnect(on_short)
	player.mana_filled.disconnect(on_full)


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
			_check("Fogo Verdadeiro: jato sem projétil acerta quem está na frente", shots == ["nenhum"] and first >= 1)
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
			&"vapor_gelo": 0.65, &"vapor": 1.3, &"tormenta_gelo": 0.6, &"tormenta_raio": 0.4, &"tormenta": 1.0})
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
					for e: StringName in elements:  # aqui se mede só o rastro
						caster.sky.press(ElementSky.id_of(e, &"dash"))
					Input.action_press(&"move_right")
					await _wait_frames(2)
					await _tap(&"dash")
					Input.action_release(&"move_right")
				"melhoria do dash":
					if caster._orbit:
						caster._orbit.process_mode = Node.PROCESS_MODE_DISABLED
					caster.dash_finished(Vector3.ZERO, Vector3(3, 0, 0))
			await _wait(data[2])
			reached.append(probe.total_damage - before)
		_check("%s, %s: só alcança o boneco com a área em 1,5 (dano %d e %d)" % [tag, data[0], reached[0], reached[1]],
				reached[0] == 0 and reached[1] > 0)
	Engine.time_scale = 1.0
	player.spell_area = 1.0
	for i in dummies.size():
		dummies[i].global_position = homes[i]


# ---------------------------------------------------------------- estrelas

## As regras do céu, sem jogo nenhum em volta.
func _test_links() -> void:
	var sky := ElementSky.new()
	var said: Array[String] = []
	sky.message.connect(func(text: String) -> void: said.append(text))
	var all: Array = ElementSky.stars.keys()
	_check("o céu tem 81 estrelas: 17 por elemento e 10 por fusão", all.size() == 81
			and Elements.ORDER.all(func(e: StringName) -> bool: return Elements.NODES[e].size() == 17))
	_check("a primeira de cada constelação é o ataque com o dash", (Elements.ORDER + FUSED.keys()).all(
			func(o: StringName) -> bool: return ElementSky.stars[ElementSky.id_of(o, &"ataque")].key == "Ataque e dash"))
	var doubles := all.filter(func(id: StringName) -> bool: return ElementSky.rival_of(id) != &"")
	_check("36 delas formam 18 duplas, presas à mesma estrela", doubles.size() == 36 and doubles.all(func(id: StringName) -> bool:
		var other := ElementSky.rival_of(id)
		return ElementSky.rival_of(other) == id and ElementSky.stars[other].from == ElementSky.stars[id].from))
	_check("do zero, só as 3 primeiras estão ao alcance", all.filter(sky.can_light) == [&"fogo/ataque", &"raio/ataque", &"gelo/ataque"])
	_check("estrela solta é recusada e diz qual falta", not sky.press(&"fogo/q") and said == ["Acenda antes: Queimadura."])

	# cada elemento e cada fusão, estrela por estrela: uma acesa por clique, e só com a vizinha acesa
	for start: Array in [[&"fogo"], [&"raio"], [&"gelo"]] + FUSED.values():
		sky.clear()
		var single := true
		var held := true
		var more := true
		while more:
			more = false
			for id: StringName in all:
				var owner: StringName = ElementSky.stars[id].owner
				var mine: bool = owner in start or owner in FUSED and FUSED[owner] == start
				if not mine or not sky.can_light(id) or sky.has(ElementSky.rival_of(id)) \
						or start.size() == 2 and ElementSky.is_pure_star(id):
					continue
				var from: Array = ElementSky.stars[id].from
				held = held and (from.all(sky.has) if ElementSky.stars[id].all else from.any(sky.has))
				var had := sky.count()
				single = single and sky.press(id) and sky.count() == had + 1
				more = true
		var want := 13 if start.size() == 1 else 16
		_check("%s: dá para acender as %d, uma por clique, sempre presa a uma acesa" % [" + ".join(start), want],
				single and held and sky.count() == want)

	# estrela dupla: acender uma troca a outra e não derruba o que vem depois
	sky.fill([&"fogo"])
	for id: StringName in [&"fogo/cruz", &"fogo/supernova"]:
		sky.press(id)
	var before := sky.count()
	_check("acender a outra da dupla troca as duas", sky.press(&"fogo/marcha") and sky.has(&"fogo/marcha")
			and not sky.has(&"fogo/cruz") and sky.count() == before)
	_check("e o ápice preso a elas continua aceso", sky.has(&"fogo/supernova"))
	sky.press(&"fogo/marcha")
	_check("apagar a que restou solta o ápice", not sky.has(&"fogo/supernova") and sky.count() == before - 2)

	# apagar leva só o que ficou solto
	sky.clear()
	for id: StringName in [&"fogo/ataque", &"fogo/marca", &"fogo/q", &"fogo/dash", &"fogo/pureza", &"fogo/e"]:
		sky.press(id)
	sky.press(&"fogo/q")
	_check("apagar uma ponta não derruba o que tem outro caminho", sky.count() == 5 and sky.has(&"fogo/e"))
	_check("a tela sabe o que vai apagar junto", sky.would_drop(&"fogo/dash").size() == 3 and sky.count() == 5)
	sky.press(&"fogo/dash")
	_check("sem nenhum caminho, o resto se apaga", sky.count() == 2 and not sky.has(&"fogo/pureza"))

	# dois elementos: as puras adormecem e voltam
	sky.fill([&"fogo"])
	sky.press(&"gelo/ataque")
	_check("com dois elementos as puras adormecem, sem se perder", sky.has(&"fogo/r") and not sky.awake(&"fogo/r") and sky.awake(&"fogo/q"))
	_check("e nenhuma pura nova acende", not sky.press(&"fogo/cruz"))
	_check("fusão pede as duas marcas", not sky.press(&"vapor/ataque"))
	sky.press(&"gelo/marca")
	_check("com as duas marcas a primeira da fusão acende", sky.press(&"vapor/ataque"))
	sky.press(&"gelo/ataque")
	_check("tirar o gelo apaga a fusão e acorda as puras", sky.elements() == [&"fogo"] and not sky.has(&"vapor/ataque") and sky.awake(&"fogo/r"))


## O que ainda não foi aceso não funciona.
func _test_marks() -> void:
	var foe: TrainingDummy = dummies[0]
	for e: StringName in Elements.ORDER:
		var marked: Array[bool] = []
		var hurt := true
		for with_mark: bool in [false, true]:
			await _alone([Vector3(4, 0, 0)], [ElementSky.id_of(e, &"ataque")] + ([ElementSky.id_of(e, &"marca")] if with_mark else []))
			var before := foe.total_damage
			await _tap(&"attack")
			await _wait(0.6)
			var st := Combat.status(foe)
			marked.append(st.burn_stacks + st.chill > 0 or st.shock > 0.0)
			hurt = hurt and foe.total_damage > before
		_check("%s: o ataque sempre fere, a marca só vem com a estrela dela" % e, hurt and marked == [false, true])
		_check("%s: sem as estrelas, sem Q, E nem R" % e, caster.skill_id(&"q") == &"" and caster.skill_id(&"e") == &""
				and caster.skill_id(&"r") == &"" and not caster.try_cast(&"q"))
		var zones := _zones()
		caster.dash_finished(Vector3(1, 0, 0), Vector3(4, 0, 0))
		await _wait_frames(3)
		_check("%s: a primeira estrela já muda o dash junto com o ataque" % e, _zones() > zones)
	await _alone([], [])
	caster.dash_finished(Vector3(1, 0, 0), Vector3(4, 0, 0))
	await _wait_frames(3)
	_check("sem elemento o dash não deixa nada", _zones() == 0)
	await _alone([], [&"fogo/ataque", &"fogo/marca", &"gelo/ataque", &"gelo/marca", &"vapor/ataque"])
	_check("a primeira da fusão troca o ataque e o dash juntos", caster.attack_id() == Elements.VAPOR
			and caster.dash_name() == Elements.DASHES[Elements.VAPOR])

	# duas bases sem fusão: revezam o ataque e cada uma guarda a sua Q
	await _alone([Vector3(4, 0, 0)], [&"fogo/ataque", &"fogo/marca", &"gelo/ataque", &"gelo/marca", &"fogo/q", &"gelo/q"])
	var turns: Array = []
	for i in 4:
		turns.append(caster.attack_id())
		await _tap(&"attack")
		await _wait(0.6)
	_check("dois elementos sem a fusão: os ataques se revezam %s" % [turns], turns.count(Elements.FOGO) == 2 and turns[0] != turns[1])
	_check("cada um com a sua Q", caster.skill_id(&"q") == &"fogo_q" and caster.skill_id(&"e") == &"gelo_q")
	_check("sem a estrela da reação não há reação", Combat.status(foe).reactions == 0 or Combat.fusion == &"")

	# o coração do pedido: queimar e congelar ao mesmo tempo
	await _alone([Vector3(4, 0, 0)], [&"fogo/ataque", &"fogo/marca", &"gelo/ataque", &"gelo/marca", &"vapor/ataque", &"vapor/reacao"])
	var st := Combat.status(foe)
	Combat.hit(foe, 1.0, Elements.FOGO, Vector3.RIGHT)
	Combat.hit(foe, 1.0, Elements.GELO, Vector3.RIGHT)
	_check("Fogo Verdadeiro: o alvo congela e continua em chamas", st.frozen > 0.0 and st.burn_stacks > 0 and st.true_fire > 0.0)
	var both := true
	var before := foe.total_damage
	for i in 6:
		await _wait(0.2)
		both = both and st.frozen > 0.0 and st.burn_stacks > 0
	_check("durante 1,2 s ele fica preso no gelo e queimando (dano %d)" % (foe.total_damage - before), both and foe.total_damage - before >= 15)
	await _wait(0.8)
	_check("depois o gelo quebra", st.frozen <= 0.0 and st.true_fire <= 0.0)


## Cada estrela da ponta (e a do dash) muda o golpe: mede com tudo aceso menos ela, e
## com ela. Só as de `owners`.
func _test_ascension(owners: Array) -> void:
	_owners = owners
	var a: TrainingDummy = dummies[0]
	var b: TrainingDummy = dummies[1]
	var spell := func(slot: StringName, time: float) -> int:
		var before := _total()
		caster.try_cast(slot)
		await _wait(time)
		return _total() - before
	var shoot := func(times: int) -> int:
		var before := _total()
		for i in times:
			caster.basic_attack(Vector3.RIGHT)
			await _wait(0.4)
		return _total() - before
	var none := func(x: float, y: float) -> bool: return x == 0.0 and y > 0.0
	var more := func(x: float, y: float) -> bool: return x > 0.0 and y > x
	var dash := func() -> int:
		caster.dash_finished(Vector3(7, 0, 0), Vector3(10, 0, 0))
		await _wait(1.6)
		return a.total_damage
	var react := func(time: float) -> int:
		Combat.hit(a, 1.0, caster.elements[0], Vector3.RIGHT)
		Combat.hit(a, 1.0, caster.elements[1], Vector3.RIGHT)
		await _wait(time)
		return _total()
	var ring := range(6).map(func(i: int) -> Vector3: return Vector3(5, 0, 0) + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0) * 4.68)

	await _star(&"fogo/cruz", [Vector3(6.8, 0, 0)], spell.bind(&"e", 1.5), none)
	await _star(&"fogo/dash", [Vector3(5.7, 0, 0)], dash, none)
	await _star(&"fogo/dupla", [Vector3(0, 0, 4.7)], spell.bind(&"q", 1.4), none)
	await _star(&"fogo/brasas", [Vector3(2.4, 0, 0)], spell.bind(&"q", 4.0), more)
	await _star(&"fogo/marcha", [Vector3(8, 0, 0)], spell.bind(&"e", 2.5), none)
	await _star(&"fogo/quica", [Vector3(4, 0, 0), Vector3(8, 0, 0)], func() -> int:
		await shoot.call(3)
		return b.total_damage, none)
	await _star(&"fogo/lava", [Vector3(5, 0, 2)], spell.bind(&"r", 8.0), more)
	await _star(&"fogo/contagio", [Vector3(4, 0, 0), Vector3(6, 0, 0)], func() -> int:
		Combat.status(a).apply(Elements.FOGO)
		await _wait(2.2)
		return b.total_damage, none, [&"fogo/mais"])
	await _star(&"fogo/chuva", ring, spell.bind(&"r", 3.6), none)
	await _star(&"fogo/supernova", [Vector3(4, 0, 0), Vector3(5.6, 0, 0)], func() -> int:
		for i in Combat.burn_cap:
			Combat.status(a).apply(Elements.FOGO)
		await _wait(0.4)
		return b.total_damage, none)
	await _star(&"raio/dash", [Vector3(11.3, 0, 0)], dash, none)
	await _star(&"raio/trovoada", [Vector3(5, 0, 0)], spell.bind(&"q", 2.0), more)
	await _star(&"raio/campo", [Vector3(5, 0, 0)], spell.bind(&"q", 4.0), more)
	await _star(&"raio/guardia", [Vector3(-3.5, 0, 0)], spell.bind(&"e", 5.0), none)
	await _star(&"raio/tridente", [Vector3(4.64, 0, 1.85)], shoot.bind(2), none)
	await _star(&"raio/juizo", [Vector3(0, 0, 3.4)], spell.bind(&"r", 4.5), func(x: int, y: int) -> bool: return y > x + 100)
	await _star(&"raio/gemeas", [Vector3(9.1, 0, 6.5)], spell.bind(&"e", 3.8), none)
	await _star(&"raio/ceu", [Vector3(4, 0, 0)], shoot.bind(8), more)
	await _star(&"raio/olho", [Vector3(0, 0, 16)], func() -> int:
		caster.try_cast(&"r")
		await _wait(0.5)
		player.global_position = Vector3(0, 0, 16)
		await _wait(3.5)
		return a.total_damage, none)
	await _star(&"raio/furia", [Vector3(4, 0, 0)], func() -> float:
		caster.try_cast(&"r")
		await _wait(4.0)
		return 100.0 - caster.cooldown_left(&"raio_r"), more)
	await _star(&"gelo/dash", [Vector3(5.7, 0, 0)], dash, none)
	await _star(&"gelo/leque", [Vector3(3.5, 0, 1.92)], spell.bind(&"q", 1.5), none)
	await _star(&"gelo/jardim", [Vector3(4, 0, 0)], spell.bind(&"q", 4.0), more)
	await _star(&"gelo/granizo", [Vector3(5, 0, 1)], spell.bind(&"e", 5.0), more)
	await _star(&"gelo/semfim", [Vector3(12, 0, 0)], shoot.bind(3), none)
	await _star(&"gelo/segundo", [Vector3(4, 0, 0)], spell.bind(&"r", 4.5), more)
	await _star(&"gelo/olho", [Vector3(5, 0, 1)], spell.bind(&"e", 5.0), more)
	await _star(&"gelo/lasca", [Vector3(3, 0, 0), Vector3(3, 0, 1.25)], func() -> int:
		if caster._orbit:
			caster._orbit.process_mode = Node.PROCESS_MODE_DISABLED
		await shoot.call(1)
		return b.total_damage, none)
	await _star(&"gelo/coroa", [], func() -> int: return caster._orbit.count, func(x: int, y: int) -> bool: return x == 3 and y == 6)
	await _star(&"gelo/era", [Vector3(8, 0, 0)], func() -> int:
		Combat.status(a).apply(Elements.GELO)
		Combat.status(a).apply(Elements.GELO)
		return 1 if Combat.status(a).frozen > 0.0 else 0, none)
	await _star(&"gelo/era", [Vector3(8, 0, 0)], func() -> int:
		Combat.status(a).freeze(2.0)
		return Combat.hit(a, 100.0, Elements.GELO, Vector3.RIGHT, false), func(x: int, y: int) -> bool: return x == 210 and y == 280)
	await _star(&"plasma/solar", [Vector3(4, 0, 0.94)], spell.bind(&"r", 3.6), none)
	await _star(&"plasma/tesoura", [Vector3(4.78, 0, 1.48)], spell.bind(&"r", 3.0), none)
	await _star(&"plasma/poca", [Vector3(4, 0, 0)], react.bind(2.6), more)
	await _star(&"plasma/reator", [Vector3(0, 0, 2.5)], spell.bind(&"r", 3.0), none)
	await _star(&"plasma/cadeia", [Vector3(4, 0, 0), Vector3(4, 0, 4.2)], func() -> int:
		Combat.hit(a, 1.0, Elements.FOGO, Vector3.RIGHT)
		Combat.hit(a, 1.0, Elements.RAIO, Vector3.RIGHT)
		await _wait(0.6)
		return b.total_damage, none)
	await _star(&"vapor/eterno", [Vector3(4, 0, 0)], func() -> float:
		Combat.status(a).ignite_true()
		return Combat.status(a).true_fire, func(x: float, y: float) -> bool: return absf(y - x - 1.5) < 0.1)
	await _star(&"vapor/contagio", [Vector3(4, 0, 0), Vector3(5.8, 0, 0), Vector3(4, 0, 1.8), Vector3(7.6, 0, 0)], func() -> int:
		Combat.status(a).ignite_true()
		await _wait(1.0)
		return dummies.slice(1).filter(func(d: Node3D) -> bool: return Combat.status(d).true_fire > 0.0).size(),
			func(x: int, y: int) -> bool: return x == 0 and y == 2)
	await _star(&"vapor/tres", [Vector3(5, 0, 5.2)], spell.bind(&"r", 4.0), none)
	await _star(&"vapor/perpetua", [Vector3(5, 0, 0)], spell.bind(&"r", 8.0), more)
	await _star(&"vapor/estouro", [Vector3(4, 0, 0), Vector3(5.6, 0, 0)], func() -> int:
		Combat.status(a).ignite_true()
		await _wait(4.0)
		return b.total_damage, none)
	await _star(&"tormenta/serra", [Vector3(7.5, 0, 0.9)], shoot.bind(4), more)
	await _star(&"tormenta/furacao", [Vector3(5, 0, 2.6)], spell.bind(&"r", 6.0), none)
	await _star(&"tormenta/partido", [Vector3(4, 0, 0)], react.bind(1.2), more)
	await _star(&"tormenta/gemeos", [Vector3(6, 0, 4.2)], spell.bind(&"r", 4.0), none)
	await _star(&"tormenta/discos", [Vector3(6, 0, 2.2)], shoot.bind(4), none)
	var missing := ElementSky.stars.keys().filter(func(id: StringName) -> bool:
		var star: Dictionary = ElementSky.stars[id]
		return star.owner in _owners and not id in _tried and (String(id).ends_with("/dash")
				or star.section in [ElementSky.Section.ASCENSION, ElementSky.Section.FUSION_END]))
	_check("toda estrela da ponta foi medida %s" % [missing], missing.is_empty())
	Engine.time_scale = 1.0
	for i in dummies.size():
		dummies[i].global_position = homes[i]


## Roda `run` sem e com a estrela `id` e compara os dois números.
func _star(id: StringName, spots: Array, run: Callable, wants: Callable, extra: Array = []) -> void:
	var star: Dictionary = ElementSky.stars[id]
	if not star.owner in _owners:
		return
	_tried.append(id)
	var list: Array = [star.owner] if star.owner in Elements.ORDER else FUSED[star.owner]
	var got: Array = []
	Engine.time_scale = 4.0
	for lit: bool in [false, true]:
		await _alone(spots, [], list)
		if not lit and caster.sky.has(id):  # as da base já vêm acesas
			caster.sky.press(id)
		for other: StringName in ([star.from[0]] + extra + ([id] if lit else [])):
			# chega até ela pelas vizinhas, como o jogador faria
			if not caster.sky.has(other):
				if not caster.sky.can_light(other):
					caster.sky.press(ElementSky.stars[other].from[0])
				caster.sky.press(other)
		if caster.sky.has(id) != lit:
			_check("%s: não acendeu" % id, false)
			return
		await _wait(0.3)
		for d in dummies:
			d.total_damage = 0
		got.append(await run.call())
	Engine.time_scale = 1.0
	_check("%s muda o golpe (%s -> %s)" % [star.name, got[0], got[1]], wants.call(got[0], got[1]))


## Só os bonecos de `spots` por perto e só essas estrelas acesas (ou `list` cheia).
func _alone(spots: Array, stars: Array, list: Array = []) -> void:
	while _zones() > 0:  # o chão aceso pelo golpe anterior estragaria a medida
		await _wait(0.2)
	await _reset(list)
	for id: StringName in stars:
		if not caster.sky.press(id):
			_check("acender %s" % id, false)
	for i in dummies.size():
		dummies[i].global_position = spots[i] if i < spots.size() else Vector3(300 + 20 * i, 0, 300)
	player.aim_target_override = Vector3(5, 0, 0)
	await physics_frame
	await physics_frame
	_clear_status()


func _zones() -> int:
	return world.get_children().filter(func(n: Node) -> bool: return n is SpellZone).size()


# ---------------------------------------------------------------- peças

func _reset(elements: Array) -> void:
	await _wait(1.0)
	caster.set_elements(elements)
	_clear_status()
	caster.refresh()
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
	var by_event := action == &"goddess" or action == InputSetup.PAUSE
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
