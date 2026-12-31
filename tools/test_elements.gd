extends SceneTree
## Testa os elementos com o jogo rodando: cada ataque, habilidade, fusão e reação, as 432
## estrelas do céu, a área, o visual do mago, a árvore e a volta à mana.
##   godot --path . --script res://tools/test_elements.gd -- <pasta_de_saída> [partes...]
## Partes (sem nenhuma, roda todas em fila): engasgo base ceu textos raio fogo gelo plasma vapor
## tormenta e, com o que cada terceira estrela muda no golpe, pontas_raio pontas_fogo pontas_gelo
## pontas_plasma pontas_vapor pontas_tormenta. Uma não depende da outra: dá para rodar várias ao
## mesmo tempo. "engasgo" mede o tempo dos quadros e deve rodar sozinha.
## Com janela, tira fotos. "ceu", "textos" e as "pontas" também rodam sem janela, bem mais
## rápido: godot --headless --fixed-fps 60 --path . --script (o resto igual)
## Usa um arquivo de atalhos de teste: não mexe nos atalhos do jogador.

const ElementSky := preload("res://systems/elements/element_sky.gd")
const Constellations := preload("res://systems/elements/constellations.gd")
const Path := Constellations.Path
const Level := ElementTree.Level
const FOGO := Elements.FOGO
const RAIO := Elements.RAIO
const GELO := Elements.GELO
const PLASMA := Elements.PLASMA
const VAPOR := Elements.VAPOR
const TORMENTA := Elements.TORMENTA
const ATTACK := Elements.ATTACK
const DASH := Elements.DASH
const MARK := Elements.MARK
## Onde os bonecos ficam no teste: assim ele não depende do mapa.
const SPOTS := [Vector3(2.5, 0, -2.5), Vector3(4.3, 0, -1.2), Vector3(5.2, 0, -3.2), Vector3(3.6, 0, -4.6), Vector3(6, 0, 0.4), Vector3(1.2, 0, -4.4)]
## Em frente à deusa, onde a tecla abre a árvore.
const AT_GODDESS := Vector3(10.4, 0, -11.2)
const PARTS: Array[String] = ["engasgo", "base", "ceu", "textos", "raio", "fogo", "gelo", "plasma", "vapor", "tormenta",
		"pontas_raio", "pontas_fogo", "pontas_gelo", "pontas_plasma", "pontas_vapor", "pontas_tormenta"]

## Nas medidas o mago fica na origem e mira em AIM.
const AIM := Vector3(5, 0, 0)
const NEAR := Vector3(4, 0, 0)
const AWAY := Vector3(0, 0, 1)   # para o lado da mira
## Um grupo em volta da mira.
const CROWD := [AIM, Vector3(5, 0, 0.9), Vector3(5, 0, -0.9), Vector3(4.1, 0, 0), Vector3(5.9, 0, 0)]

## Área: um boneco parado onde o golpe só chega com as duas estrelas de Área acesas (no meio
## do caminho entre um tamanho e outro). [golpe, de onde se mede, para que lado, quanto do
## tamanho da tabela, blocos a mais, folga do alvo, segundos até acabar, outro boneco de isca]
const PROBES := {
	RAIO: [[ATTACK, NEAR, AWAY, 0.0, 0.75, 0.0, 0.8], [ATTACK, NEAR, AWAY, 1.0, 0.0, 0.3, 0.8, NEAR],
			[&"q", AIM, AWAY, 0.0, 5.0, 0.3, 1.0], [&"e", AIM, AWAY, 1.0, 0.0, 0.3, 3.8],
			[&"r", Vector3.ZERO, AWAY, 1.0, 0.0, 0.3, 3.6], [DASH, Vector3(1.6, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.3],
			[MARK, NEAR, AWAY, 0.0, 0.0, 1.9, 0.3, NEAR]],
	FOGO: [[ATTACK, Vector3(9, 0, 0), AWAY, 1.0, 0.0, 0.3, 1.4], [&"q", Vector3.ZERO, AWAY, 1.0, 0.0, 0.3, 0.8],
			[&"e", AIM, AWAY, 0.5, 0.45, 0.3, 1.5], [&"r", AIM, AWAY, 1.0, 0.0, 0.3, 2.5],
			[DASH, Vector3(1.6, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.3], [MARK, NEAR, AWAY, 0.0, 0.0, 1.9, 0.3, NEAR]],
	GELO: [[ATTACK, NEAR, AWAY, 0.0, 0.0, 0.37, 0.8], [&"q", Vector3(3.2, 0, 0), AWAY, 0.0, 0.75, 0.3, 0.9],
			[&"e", AIM, AWAY, 1.0, 0.0, 0.3, 2.0], [&"r", Vector3.ZERO, AWAY, 1.0, 0.0, 0.3, 2.5],
			[DASH, Vector3(1.6, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.3], [MARK, NEAR, AWAY, 0.0, 0.0, 1.9, 0.3, NEAR]],
	PLASMA: [[ATTACK, Vector3(9, 0, 0), AWAY, 1.0, 2.4, 0.3, 1.2], [&"q", AIM, AWAY, 0.0, 5.0, 0.3, 1.0],
			[&"e", Vector3.ZERO, AWAY, 1.0, 0.0, 0.3, 1.0], [&"r", NEAR, AWAY, 0.5, 0.0, 0.0, 2.6],
			[DASH, Vector3(1.6, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.3], [MARK, NEAR, AWAY, 1.0, 0.0, 0.3, 0.8, NEAR]],
	VAPOR: [[ATTACK, Vector3.ZERO, Vector3(1, 0, 0), 1.0, 0.0, 0.3, 0.6], [&"q", Vector3.ZERO, AWAY, 1.0, 0.0, 0.3, 1.5],
			[&"e", Vector3(3.1, 0, 0), AWAY, 0.0, 1.2, 0.3, 2.4], [&"r", AIM, AWAY, 1.0, 0.0, 0.3, 2.4],
			[DASH, Vector3(1.6, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.3], [MARK, NEAR, AWAY, 0.0, 0.0, 1.9, 0.8, NEAR]],
	TORMENTA: [[ATTACK, Vector3(7, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.6], [&"q", AIM, AWAY, 1.0, 0.0, 0.3, 1.5],
			[&"e", AIM, AWAY, 1.8, 0.0, 0.3, 1.2], [&"r", AIM, AWAY, 1.0, 0.0, 0.3, 4.0],
			[DASH, Vector3(1.6, 0, 0), AWAY, 0.5, 0.0, 0.3, 1.3], [MARK, NEAR, AWAY, 1.0, 0.0, 0.3, 0.8, NEAR]],
}

## Guarda os erros que o jogo soltar: um erro de script para a função no meio
## e, sem isto, o que faltou testar passaria em branco.
class ErrorList extends Logger:
	var list := PackedStringArray()
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool,
			type: int, _traces: Array[ScriptBacktrace]) -> void:
		var what := rationale if rationale != "" else code
		# sem janela, o próprio Godot reclama do que ela faria (cursor, tela)
		if type != ERROR_TYPE_WARNING and not what.contains("Not supported by this display server"):
			_lock.lock()
			list.append("%s (%s:%d, %s)" % [what, file, line, function])
			_lock.unlock()


var errors := ErrorList.new()
var out_dir := "user://teste_elementos"
var lines := PackedStringArray()
var fails := 0
var main: Node
var world: Node3D
var player: Player
var caster: ElementCaster
var tree: ElementTree
var dummies: Array = []
var homes: Array = []
var _photos := DisplayServer.get_name() != "headless"
var _fast := 4.0 if _photos else 1.0   # sem janela o relógio já corre sozinho
var _calm: Array = []                  # o que há no mundo sem golpe nenhum
var _longest := 0.0                    # quadro mais lento desde o último zero, em segundos
var _last_frame := 0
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
	tree = main.element_tree
	dummies = get_nodes_in_group(Combat.GROUP)
	while dummies.size() < 6:  # o treino tem quatro; o teste usa seis
		var extra := TrainingDummy.new()
		world.add_child(extra)
		dummies.append(extra)
	for i in dummies.size():
		dummies[i].global_position = SPOTS[i]
	player.global_position = Vector3.ZERO
	homes = dummies.map(func(d: Node3D) -> Vector3: return d.global_position)
	_calm = world.get_children()
	if not _photos:  # sem janela não há o que ver: a barra e o salão em volta só atrasariam
		main.element_hud.visible = false
		for n in _calm:
			if n != player and not n in dummies:
				n.process_mode = Node.PROCESS_MODE_DISABLED

	for part in (chosen if not chosen.is_empty() else PARTS):
		lines.append("== " + part)
		match part:
			"engasgo": await _test_hitches()
			"base": await _test_base()
			"ceu":
				_test_sky()
				_test_numbers()
				await _test_classes()
			"textos": await _test_texts()
			_ when part.begins_with("pontas_"): await _test_ends(StringName(part.trim_prefix("pontas_")))
			_:
				await _test_class(StringName(part))
				await _test_area(StringName(part))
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


## Os elementos de uma classe: ela mesma, ou os dois da fusão.
static func _list(owner: StringName) -> Array:
	return Elements.FUSIONS.get(owner, [owner])


# ---------------------------------------------------------------- telas e teclas

## O primeiro ataque de cada combinação não pode travar a tela.
func _test_hitches() -> void:
	for combo: Array in [[], [RAIO], [FOGO], [GELO], _list(PLASMA), _list(VAPOR), _list(TORMENTA)]:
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
	var sky := caster.sky
	sky.press_class(FOGO)
	_check("escolher a classe liga o fogo", caster.elements == [FOGO] and caster.skill_id(&"r") == &"fogo_r")
	sky.press_class(FOGO)
	_check("largar desliga o fogo", caster.elements.is_empty())
	sky.press_class(RAIO)
	sky.press_class(GELO)
	_check("dois elementos = dois cajados e a fusão", caster.fusion() == TORMENTA and player.model.staff_count() == 2)
	_check("terceiro elemento é recusado", not sky.press_class(FOGO) and caster.elements.size() == 2)
	caster.set_elements([])
	_check("desligar tudo volta à mana pura", caster.skill_id(&"q") == &"" and player.model.staff_count() == 1
			and is_equal_approx(player.attack_interval, player.base_attack_interval) and player.speed == player.base_speed)

	# trocar no meio do golpe: o cajado da mão esquerda deixa de existir
	await _reset([RAIO, FOGO])
	await _attack(0.05)
	caster.set_elements([RAIO])
	await _attack(0.05)
	caster.set_elements([])
	await _wait_frames(5)
	_check("trocar de elemento no meio do ataque", player.model.staff_count() == 1 and player.model._cast_hand == -1)

	await _test_tree()
	await _test_mana()

	# ---------------- volta à mana pura
	await _reset([])
	var bolts: Array = []
	player.attacked.connect(func(b: ManaBolt) -> void: bolts.append(b))
	await _attack(0.1)
	_check("sem elemento o ataque é a mana de antes", bolts.size() == 1 and not bolts[0] is ElementBolt
			and Combat.fusion == &"" and Combat.damage_mult == 1.0)


## A tela da árvore com mouse, teclado e janela de verdade.
func _test_tree() -> void:
	await _reset([])
	var sky := caster.sky
	await _press_key(KEY_TAB)
	await _press_key(KEY_E)
	_check("longe da deusa, nem Tab nem E abrem a árvore", not tree.is_open() and not paused)
	player.global_position = AT_GODDESS
	await _wait(0.2)
	await _press_key(KEY_TAB)
	_check("na deusa, Tab também não abre", not tree.is_open() and not paused)
	await _press_key(KEY_E)
	_check("na deusa, a tecla abre a árvore e pausa", tree.is_open() and paused)
	await _settle()
	await _shot_full("arvore_0_mana")

	# ---------------- entrar, escolher e acender
	await _click(tree._spots[FOGO])
	await _settle()
	_check("clicar numa constelação entra nela, sem escolher nada", tree._level == Level.OWNER and tree._owner == FOGO
			and caster.elements.is_empty())
	await _click(tree._spots[&"classe"])
	_check("clicar no meio escolhe a classe", caster.elements == [FOGO] and sky.count() == 0)
	await _shot_full("arvore_1_fogo")
	await _click(tree._spots[&"classe"])
	_check("clicar de novo larga", caster.elements.is_empty())
	await _click(tree._spots[&"q"])
	await _settle()
	_check("clicar numa habilidade entra nela", tree._level == Level.SKILL and tree._skill == &"q")
	await _click(tree._spots[&"1/2"])
	_check("clicar na última de um caminho acende as três, e a classe vem junto", sky.count() == 3
			and sky.level(FOGO, &"q", 1) == 3 and caster.elements == [FOGO])
	await _shot_full("arvore_2_ramo_inteiro")
	await _click(tree._spots[&"1/0"])
	var one_by_one := true
	for path in 4:
		for step in 3:
			await _click(tree._spots[StringName("%d/%d" % [path, step])])
			one_by_one = one_by_one and sky.count() == path * 3 + step + 1
	_check("clique a clique, as 12 da habilidade acendem, e a classe vem junto", one_by_one and caster.elements == [FOGO])
	await _shot_full("arvore_2_nova")
	await _click(tree._spots[&"0/0"])
	_check("apagar a primeira de um caminho leva as seguintes", sky.count() == 9 and sky.level(FOGO, &"q", 0) == 0)

	# ---------------- voltar
	await _press_key(KEY_ESCAPE)
	await _settle()
	_check("Esc volta para a constelação", tree.is_open() and tree._level == Level.OWNER)
	await _press_key(KEY_ESCAPE)
	await _settle()
	_check("Esc de novo volta para o céu", tree.is_open() and tree._level == Level.SKY)
	await _press_key(KEY_ESCAPE)
	_check("e mais um fecha, sem abrir o menu", not tree.is_open() and not paused and not main.pause_menu.is_open())
	await _wait(0.2)
	await _shot_full("jogo_hud")

	# ---------------- só com o teclado
	caster.set_elements([])
	await _press_key(KEY_E)
	await _settle()
	_check("aberta pela tecla, ela já mostra por onde começar", tree._pointed == FOGO)
	await _press_key(KEY_ENTER)
	await _settle()
	await _press_key(KEY_ENTER)
	_check("Enter entra na constelação e, no meio dela, escolhe a classe", tree._level == Level.OWNER and caster.elements.size() == 1)
	await _press_key(KEY_UP)
	await _press_key(KEY_ENTER)
	await _settle()
	await _press_key(KEY_ENTER)
	_check("daí, com as setas e Enter, acende uma estrela", tree._level == Level.SKILL and sky.count() == 1)
	await _press_key(KEY_E)
	_check("E fecha de qualquer céu", not tree.is_open() and not paused)
	_check("e não solta a habilidade da E", caster.skill_id(&"e") != &"" and caster.cooldown_left(caster.skill_id(&"e")) == 0.0)

	# ---------------- janela mais quadrada: tudo continua cabendo
	caster.set_elements(_list(TORMENTA))
	tree.open()
	var win := root.size
	root.size = Vector2i(1280, 960)
	await _settle()
	var fits := true
	for level: Level in [Level.SKY, Level.OWNER, Level.SKILL]:
		if level != Level.SKY:
			tree._go(level, TORMENTA, &"e")
			await _settle()
		var view := root.get_visible_rect()
		for spot: Control in tree._spots.values():
			fits = fits and view.encloses(Rect2(spot.get_global_transform_with_canvas() * (spot.size * 0.5), Vector2.ONE))
	_check("janela 4:3: tudo o que se clica continua na tela, nos três céus", fits)
	await _shot_full("arvore_3_janela")
	root.size = win
	await _wait_frames(6)
	tree.close()

	# ---------------- a tecla E é da habilidade quando a deusa está longe
	player.global_position = Vector3.ZERO
	await _reset([FOGO])
	await _press_key(KEY_Q)
	_check("apertar Q de verdade solta a Nova", caster.cooldown_left(&"fogo_q") > 0.0)


## A mana: habilidade gasta, sem mana não sai, e 1 s sem atacar enche tudo de uma vez.
func _test_mana() -> void:
	await _reset([FOGO])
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


## Todo texto cabe onde está e nenhum encosta no outro, em todas as telas da árvore.
func _test_texts() -> void:
	tree.open()
	await _wait_frames(3)
	var sky := caster.sky
	var bad := {}
	var screens := [0]
	var look := func(where: String, id := &"") -> void:
		tree._pointed = id
		tree._refresh()
		screens[0] += 1
		_crowded(where, bad)
	for owner: StringName in Constellations.SKY:
		for lit in 4:
			sky.fill(_list(owner))
			for skill: StringName in Elements.SKILLS:
				for path in 4:
					sky.light(owner, skill, path, lit)
			_enter(Level.SKY, owner)
			for id: StringName in [&"", &"mana", owner]:
				look.call("céu", id)
			_enter(Level.OWNER, owner)
			for id: StringName in [&"", &"classe"] + Elements.SKILLS:
				look.call("dentro de " + owner, id)
			for skill: StringName in Elements.SKILLS:
				_enter(Level.SKILL, owner, skill)
				look.call("%s/%s" % [owner, skill])
				for path in 4:
					for step in 3:
						look.call("%s/%s" % [owner, skill], StringName("%d/%d" % [path, step]))
						if lit == 0 and step > 0:  # com o aviso de estrela fora de ordem
							tree._press(tree._pointed)
							_crowded("%s/%s com aviso" % [owner, skill], bad)
							tree._status.text = ""
		# olhando esta constelação com outras classes escolhidas
		for classes: Array in [[], [FOGO, RAIO], [GELO, RAIO], [GELO, FOGO]]:
			for level: Level in [Level.SKY, Level.OWNER, Level.SKILL]:
				sky.fill(classes)
				for e: StringName in classes:
					sky.light(e, &"q", 1, 3)
				_enter(level, owner)
				for id: StringName in [[&"", owner], [&"", &"classe", &"q"], [&"", &"0/0", &"1/2"]][level]:
					look.call("%s com %s" % [owner, classes], id)
					if id == &"classe" or level == Level.SKILL and id != &"":
						tree._press(id)
						_crowded("%s com %s, clicado" % [owner, classes], bad)
						sky.fill(classes)
	for why: String in bad.keys().slice(0, 12):
		lines.append("        %s: %s" % [bad[why], why])
	_check("%d telas sem texto cortado nem encostado (%d problemas)" % [screens[0], bad.size()], bad.is_empty())
	tree.close()


func _enter(level: Level, owner: StringName, skill := &"q") -> void:
	tree._level = level
	tree._owner = owner
	tree._skill = skill
	tree._pointed = &""
	tree._status.text = ""
	tree._build_level()


## O que está fora do lugar nesta tela: guarda em `bad` cada problema e onde ele apareceu.
func _crowded(where: String, bad: Dictionary) -> void:
	var list: Array = tree._layer.get_children().filter(func(n: Node) -> bool: return n is Label and n.visible)
	list.append_array([tree._head, tree._sub, tree._foot, tree._summary_title, tree._summary, tree._info_title, tree._info_sub,
			tree._info_text, tree._note, tree._status])
	for row: Array in tree._rows:
		list.append_array(row)
	list = list.filter(func(l: Label) -> bool: return l.text != "")
	var rects := list.map(_text_rect)
	for i in list.size():
		var panel: bool = rects[i].position.x > ElementTree.PANEL_X
		if not (Rect2(1466, 24, 426, 960) if panel else Rect2(10, 0, 1450, 1080)).encloses(rects[i]):
			bad["'%s' sai do lugar" % list[i].text] = where
		for k in range(i + 1, list.size()):
			var both: Rect2 = rects[i].grow(-3).intersection(rects[k].grow(-3))
			if both.size.x > 0.0 and both.size.y > 0.0:
				bad["'%s' encosta em '%s'" % [list[i].text, list[k].text]] = where


## O retângulo do texto como ele aparece, e não o do Label.
static func _text_rect(l: Label) -> Rect2:
	var font := l.get_theme_font("font")
	var size := l.get_theme_font_size("font_size")
	var wide := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		wide = minf(font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, size).x, l.size.x)
	var x := l.position.x
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER: x += (l.size.x - wide) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT: x += l.size.x - wide
	return Rect2(x, l.position.y, wide, l.get_line_count() * font.get_height(size))


# ---------------------------------------------------------------- céu

## As regras do céu, sem jogo nenhum em volta.
func _test_sky() -> void:
	var sky := ElementSky.new()
	var said: Array[String] = [""]
	sky.message.connect(func(text: String) -> void: said.append(text))
	var stars := 0
	var whole := true
	for owner: StringName in Constellations.SKY:
		for skill: StringName in Elements.SKILLS:
			var names := {}
			for path in 4:
				for step in Constellations.STEPS:
					var star := Constellations.star(owner, skill, path, step)
					names[star.name] = true
					whole = whole and star.text.ends_with(".")
					stars += 1
			whole = whole and names.size() == 12
	_check("432 estrelas, todas com texto e nenhuma com o nome de outra da mesma habilidade (%d)" % stars, whole and stars == 432)
	_check("144 delas são as terceiras, cada uma com o seu código", Constellations.ends.size() == 144)

	_check("acender uma estrela já escolhe a classe", sky.press(FOGO, &"q", 0, 0) and sky.elements() == [FOGO] and sky.count() == 1)
	_check("a terceira acende o caminho inteiro de uma vez", sky.press(FOGO, &"q", 1, 2) and sky.level(FOGO, &"q", 1) == 3
			and sky.count() == 4)
	sky.press(FOGO, &"q", 1, 0)
	sky.press(FOGO, &"q", 0, 1)
	sky.press(FOGO, &"q", 0, 2)
	_check("apagar a primeira leva as seguintes, e a classe fica", sky.count() == 3 and sky.press(FOGO, &"q", 0, 0)
			and sky.count() == 0 and sky.has(FOGO))

	# o limite, nos dois jeitos de jogar
	for skill: StringName in [&"q", &"e"]:
		for path in 4:
			for step in 3:
				if sky.count() < ElementSky.LIMIT:
					sky.press(FOGO, skill, path, step)
	_check("focado: 24 estrelas enchem duas habilidades", sky.count() == 24 and sky.count(FOGO, &"q") == 12
			and sky.count(FOGO, &"e") == 12)
	_check("a 25ª é recusada", not sky.press(FOGO, &"r", 0, 0) and said[-1].contains("24"))
	sky.press(FOGO, &"e", 2, 1)  # sobram 2
	_check("sobrando 2, a terceira de um caminho não acende e a tela diz quantas sobram",
			not sky.press(FOGO, &"r", 0, 2) and sky.count() == 22 and said[-1].begins_with("Só sobram 2 estrelas"))
	_check("e a segunda acende as duas", sky.press(FOGO, &"r", 0, 1) and sky.count() == 24)
	sky.clear()
	for skill: StringName in Elements.SKILLS:
		for path in 4:
			if sky.count() < ElementSky.LIMIT:
				sky.press(FOGO, skill, path, 0)
	_check("ou espalhado: uma em cada um dos 24 caminhos", sky.count() == 24 and sky.count(FOGO, &"q") == 4)

	# Harmonia: melhorar habilidades diferentes dá dano em tudo
	sky.clear()
	sky.press_class(FOGO)
	for path in 4:
		sky.light(FOGO, &"q", path)
	_check("uma habilidade cheia não dá Harmonia", sky.harmony() == 0)
	sky.light(FOGO, &"e", 0)
	sky.light(FOGO, ATTACK, 1, 2)
	_check("a segunda com 3 estrelas dá, e com 2 ainda não", sky.harmony() == Constellations.HARMONY)
	sky.light(FOGO, ATTACK, 0, 1)
	_check("a terceira soma mais", sky.harmony() == Constellations.HARMONY * 2)
	caster.set_elements([FOGO])
	var alone := Combat.damage_mult
	for skill: StringName in [&"q", &"e", &"r"]:
		caster.sky.light(FOGO, skill, 0)
	_check("e ela chega ao dano do mago", is_equal_approx(Combat.damage_mult, alone * (1.0 + Constellations.HARMONY * 0.02)))
	caster.set_elements([])

	# dois elementos
	sky.clear()
	sky.press(FOGO, &"q", 2, 0)
	sky.press(FOGO, MARK, 0, 0)
	sky.press_class(GELO)
	_check("com dois elementos valem a fusão e as marcas deles", sky.class_id() == VAPOR and sky.awake(VAPOR, &"q")
			and sky.awake(FOGO, MARK) and not sky.awake(FOGO, &"q"))
	_check("as outras dormem: continuam escolhidas, mas não aceitam mais", sky.count(FOGO) == 2 and not sky.press(FOGO, &"q", 2, 1))
	_check("a fusão aceita estrelas", sky.press(VAPOR, &"r", 3, 0))
	_check("terceiro elemento é recusado", not sky.press_class(RAIO) and said[-1].contains("2 elementos"))
	_check("a tela sabe quantas se apagam junto", sky.would_drop(GELO) == 1 and sky.would_drop(FOGO) == 3)
	sky.press_class(GELO)
	_check("largar o gelo apaga a fusão e acorda o fogo", sky.class_id() == FOGO and sky.count(VAPOR) == 0 and sky.awake(FOGO, &"q"))
	_check("a fusão pede os dois elementos", not sky.press(PLASMA, &"q", 0, 0) and said[-1].begins_with("Escolha antes"))
	sky.clear(FOGO, &"q")
	_check("apagar só uma habilidade deixa o resto", sky.count() == 1 and sky.has(FOGO))
	sky.clear()
	_check("apagar tudo larga as classes", sky.elements().is_empty() and sky.count() == 0)


## As 288 estrelas de número: cada uma muda, no jogo, o que o painel diz.
func _test_numbers() -> void:
	for owner: StringName in Constellations.SKY:
		var bad := []
		for skill: StringName in Elements.SKILLS:
			for path in 4:
				var seen := []
				for lit in 3:
					caster.sky.fill(_list(owner))
					caster.sky.light(owner, skill, path, lit)
					seen.append(snappedf(_number(owner, skill, path), 0.0001))
				# recarga e espera diminuem; o resto (e o que as marcas do raio e do gelo dão) aumenta
				var falls := path == Path.RATE and not (skill == MARK and owner in [RAIO, GELO])
				if not (seen[0] > seen[1] and seen[1] > seen[2] if falls else seen[0] < seen[1] and seen[1] < seen[2]):
					bad.append("%s/%s %s" % [skill, Constellations.PATHS[path][0], seen])
		_check("%s: as 48 estrelas de número mudam o golpe%s" % [owner, "" if bad.is_empty() else " " + str(bad)], bad.is_empty())
	caster.set_elements([])


## O número que um caminho muda, lido de onde o jogo lê.
func _number(owner: StringName, skill: StringName, path: int) -> float:
	if skill == MARK:
		match path:
			Path.RATE: return {FOGO: Combat.burn_tick, RAIO: caster._charge_pace, GELO: Combat.freeze_time}.get(owner, Combat.reaction_wait)
			Path.AREA: return Combat.mark_reach[owner] + Combat.mark_area
			Path.POWER: return {FOGO: Combat.burn_power, RAIO: Combat.shock_bonus, GELO: Combat.freeze_bonus}.get(owner, Combat.reaction_power)
		return Combat.mark_luck[owner]
	match path:
		Path.RATE: return {ATTACK: player.attack_interval, DASH: player.dash_cooldown}.get(skill, caster.cooldown_of(skill))
		Path.AREA: return caster.area_of(skill)
		Path.POWER: return caster.damage_of(skill)
	Combat._luck[skill] = 0.0
	return range(200).filter(func(_i: int) -> bool: return caster.lucky(skill)).size()


## Escolher a classe já dá tudo: o bônus, o ataque, as três magias, o dash e a marca.
func _test_classes() -> void:
	var foe: TrainingDummy = dummies[0]
	for owner: StringName in Constellations.SKY:
		await _alone([NEAR], _list(owner))
		var bonus: Dictionary = Constellations.SKY[owner].bonus
		var part := func(what: StringName) -> float: return bonus.get(what, 0) / 100.0
		_check("%s: o bônus da classe chega no jogo %s" % [owner, bonus], bonus.size() == 2
				and is_equal_approx(Combat.damage_mult, 1.0 + part.call(&"dano"))
				and is_equal_approx(caster.area_of(&"q"), 1.0 + part.call(&"area"))
				and is_equal_approx(player.speed, player.base_speed * (1.0 + part.call(&"velocidade")))
				and is_equal_approx(player.attack_interval, Constellations.skill_of(owner, ATTACK).rate[1] * (1.0 - part.call(&"cadencia")))
				and is_equal_approx(caster.cooldown_of(&"q"), Constellations.skill_of(owner, &"q").rate[1] * (1.0 - part.call(&"recarga"))))
		await _attack(1.6)
		await _wait(0.5)
		var st := Combat.status(foe)
		var marked := st.burn_stacks + st.chill + st.reactions > 0 or st.shock > 0.0 or st.frozen > 0.0
		var zones := _zones()
		caster.dash_finished(Vector3(1, 0, 3), Vector3(4, 0, 3))
		await _wait_frames(3)
		_check("%s: sem estrela nenhuma já tem marca, Q, E, R e rastro" % owner, marked and _zones() > zones
				and ElementCaster.SLOTS.all(func(s: StringName) -> bool: return caster.skill_id(s) != &""))
		var capped := true
		for slot: StringName in ElementCaster.SLOTS:
			caster.refresh()
			caster.try_cast(slot)
			caster.refund(slot, INF)
			caster.refund(slot, INF)
			var kept := 1.0 - ElementCaster.MOST_REFUND
			capped = capped and caster.cooldown_left(caster.skill_id(slot)) >= caster.cooldown_of(slot) * (kept - 0.01)
			capped = capped and absf(player.mana - player.max_mana + caster.mana_of(slot) * kept) < 1.0
		_check("%s: o que as estrelas devolvem nunca passa de 40%% da recarga, e a mana volta junto" % owner, capped)
	await _alone([], [])
	caster.dash_finished(Vector3(1, 0, 0), Vector3(4, 0, 0))
	await _wait_frames(3)
	_check("sem elemento o dash não deixa nada", _zones() == 0)
	await _alone([], [RAIO])
	player._start_dash(Vector2(1, 0))
	await _wait(0.3)
	player.refund_dash(INF)
	_check("o dash nunca volta antes de %.1f s" % Player.MageTalents.MIN_DASH_COOLDOWN,
			player._cooldown_left + player._since_dash >= Player.MageTalents.MIN_DASH_COOLDOWN - 0.01)

	# as estrelas de Cadência de uma magia também poupam mana
	await _alone([], [FOGO])
	caster.sky.light(FOGO, &"q", Path.RATE, 2)
	caster.try_cast(&"q")
	_check("duas estrelas de Cadência na Q: 30%% menos recarga e 60%% menos mana (%.1f s, %d de mana)"
			% [caster.cooldown_of(&"q"), 100 - roundi(player.mana)], is_equal_approx(caster.cooldown_of(&"q"), 4.2)
			and is_equal_approx(player.mana, 92.0))

	# o que um vizinho recebeu ele não passa adiante: nada fica pulando para sempre
	for id: StringName in [&"fogo/contagio", &"raio/cadeia"]:
		var owner: StringName = Constellations.ends[id].owner
		await _alone([NEAR, NEAR + Vector3(1.2, 0, 0)], [owner])
		caster.sky.light(owner, MARK, Path.AREA)
		Combat.hit(foe, 1.0, owner, Vector3.RIGHT)
		await _wait(9.0)
		var still := range(2).filter(func(i: int) -> bool:
			return Combat.status(dummies[i]).burn_stacks > 0 or Combat.status(dummies[i]).shock > 0.0)
		_check("%s: sem golpe novo, o que pula entre vizinhos acaba" % id, still.is_empty() and dummies[1].total_damage > 0)

	# o coração do Fogo Verdadeiro: queimar e congelar ao mesmo tempo
	await _alone([NEAR], [FOGO, GELO])
	var st := Combat.status(foe)
	Combat.hit(foe, 1.0, FOGO, Vector3.RIGHT)
	Combat.hit(foe, 1.0, GELO, Vector3.RIGHT)
	_check("Fogo Verdadeiro: o alvo congela e continua em chamas", st.frozen > 0.0 and st.burn_stacks > 0 and st.true_fire > 0.0)
	var both := true
	var before := foe.total_damage
	for i in 6:
		await _wait(0.2)
		both = both and st.frozen > 0.0 and st.burn_stacks > 0
	_check("durante 1,2 s ele fica preso no gelo e queimando (dano %d)" % (foe.total_damage - before), both and foe.total_damage > before)
	await _wait(0.8)
	_check("depois o gelo quebra", st.frozen <= 0.0 and st.true_fire <= 0.0)
	_home()


# ---------------------------------------------------------------- classes

## Uma classe de ponta a ponta: o ataque, a marca ou a reação, Q, E, R e o dash.
func _test_class(id: StringName) -> void:
	var tag := String(id)
	var fused := id in Elements.FUSIONS
	await _reset(_list(id))
	_check("%s: %d cajado(s) e as habilidades da classe" % [tag, 2 if fused else 1], caster.class_id() == id
			and player.model.staff_count() == _list(id).size()
			and ElementCaster.SLOTS.all(func(s: StringName) -> bool: return caster.skill_id(s) == Elements.skill_id(id, s)))
	await _wait(0.8)
	await _shot(tag + "_0_mago")

	# o jeito de cada ataque: projétil que explode, sopro em todos, disco que volta
	var shots: Array[String] = []
	var count_shot := func(b: ManaBolt) -> void:
		shots.append("nenhum" if b == null else ("elemento" if b is ElementBolt else "mana"))
	player.attacked.connect(count_shot)
	var hits: Array = dummies.map(func(d: Node3D) -> int: return d.hits)
	await _attack(0.05)
	if fused:
		_check("%s: os dois cajados atacam juntos" % tag, player.model._cast_hand == 0)
	await _wait(1.6)
	player.attacked.disconnect(count_shot)
	var first: int = dummies[0].hits - hits[0]
	var others := range(1, 6).filter(func(i: int) -> bool: return dummies[i].hits > hits[i]).size()
	match id:
		RAIO: _check("raio: a faísca pula para mais 2", shots == ["nenhum"] and first >= 1 and others == 2)
		PLASMA: _check("plasma: a esfera explode e os arcos pegam os vizinhos (%d)" % others,
				shots == ["elemento"] and first >= 1 and others >= 1)
		VAPOR: _check("Fogo Verdadeiro: jato sem projétil acerta quem está na frente", shots == ["nenhum"] and first >= 1)
		TORMENTA: _check("tormenta: o disco acerta na ida e na volta (%d) e some" % first, shots == ["nenhum"] and first >= 2
				and not world.get_children().any(func(n: Node) -> bool: return n is TempestSpells.FrostDisc))
		_: _check("%s: um projétil que acerta" % tag, shots == ["elemento"] and first >= 1)
	_clear_status()
	await _wait(1.0)

	var before := _total()
	var reactions := _reactions()
	await _attack(2.6 if fused else 1.4)
	await _shot(tag + "_1_ataque")
	_check("%s: ataque causa dano (%d)" % [tag, _total() - before], _total() > before)
	match id:
		FOGO: _check("fogo: bonecos queimando", dummies.any(func(d: Node3D) -> bool: return Combat.status(d).burn_stacks > 0))
		GELO: _check("gelo: congela", dummies.any(func(d: Node3D) -> bool: return Combat.status(d).frozen > 0.0))
		RAIO: _check("raio: vários em choque", dummies.filter(func(d: Node3D) -> bool: return Combat.status(d).shock > 0.0).size() >= 3)
		_: _check("%s: a reação dispara (%d)" % [tag, _reactions() - reactions], _reactions() > reactions)
	await _test_skills(id, {&"fogo_q": 0.22, &"fogo_e": 0.8, &"fogo_r": 1.0, &"gelo_q": 0.4, &"gelo_e": 1.4, &"gelo_r": 0.8,
			&"raio_q": 0.26, &"raio_e": 1.0, &"raio_r": 1.6, &"plasma_raio": 0.4, &"plasma_fogo": 0.45, &"plasma": 0.9,
			&"vapor_fogo": 0.3, &"vapor_gelo": 0.65, &"vapor": 1.3, &"tormenta_gelo": 0.6, &"tormenta_raio": 0.4, &"tormenta": 1.0})
	_check("%s: depois o mago volta à velocidade normal" % tag, player.move_mult == 1.0)

	await _wait(1.5)
	_clear_status()
	before = _total()
	await _dash_through()
	await _shot(tag + "_3_dash")
	await _wait(1.0)
	_check("%s: rastro do dash fere (%d)" % [tag, _total() - before], _total() > before)
	player.global_position = Vector3.ZERO


## Q, E e R: causam dano e entram em recarga. `shot_at`: quando fotografar.
func _test_skills(owner: StringName, shot_at: Dictionary) -> void:
	for slot: StringName in ElementCaster.SLOTS:
		await _wait(1.0)
		_clear_status()
		var before := _total()
		var id := caster.skill_id(slot)
		player.aim_target_override = Vector3(4.0, 0.0, -2.4)
		await _tap(ElementCaster.ACTIONS[slot])
		await _wait(shot_at[id])
		await _shot("%s_2_%s" % [owner, slot])
		await _wait(maxf(0.0, 4.6 - shot_at[id]))
		_check("%s (%s): causa dano (%d)" % [Constellations.skill_of(owner, slot).name, id, _total() - before], _total() > before)
		_check("%s entra em recarga" % id, caster.cooldown_left(id) > 0.0 and not caster.try_cast(slot))


## As estrelas de Área fazem cada golpe alcançar mais longe, na mesma medida.
func _test_area(owner: StringName) -> void:
	var probe: TrainingDummy = dummies[0]
	var bait: TrainingDummy = dummies[1]
	Engine.time_scale = _fast
	for data: Array in PROBES[owner]:
		var slot: StringName = data[0]
		var table: float = 0.0 if data[3] == 0.0 else Constellations.size(owner, slot) * data[3]
		var between := (Constellations.area_mult(owner, slot, 0) + Constellations.area_mult(owner, slot, 2)) * 0.5
		var reached: Array = []
		for lit: int in [0, 2]:
			await _alone([data[1] + data[2] * ((table + data[4]) * between + data[5])] + data.slice(7), _list(owner))
			caster.sky.light(owner, slot, Path.AREA, lit)
			match slot:
				ATTACK: caster.basic_attack(Vector3.RIGHT)
				DASH: caster.dash_finished(Vector3.ZERO, Vector3(3, 0, 0))
				MARK:
					for e: StringName in caster.elements:
						Combat.hit(bait, 1.0, e, Vector3.RIGHT)
				_: caster.try_cast(slot)
			await _wait(data[6])
			var st := Combat.status(probe)
			reached.append(probe.total_damage + st.burn_stacks + st.chill + ceili(st.shock) + ceili(st.true_fire))
		_check("%s, %s: só chega no boneco com as estrelas de Área (%d e %d)" % [owner, slot, reached[0], reached[1]],
				reached[0] == 0 and reached[1] > 0)
	Engine.time_scale = 1.0
	await _reset(_list(owner))
	player.spell_area = 1.5
	_check("%s: o tamanho geral das magias vale para as seis" % owner, Elements.SKILLS.all(func(s: StringName) -> bool:
		return is_equal_approx(caster.area_of(s), 1.5 * Constellations.area_mult(owner, s, 0))))
	player.spell_area = 1.0
	_home()


# ---------------------------------------------------------------- terceiras estrelas

## As 24 terceiras estrelas de uma classe: cada uma muda o golpe. Mede com as duas primeiras
## do caminho e depois com as três.
func _test_ends(owner: StringName) -> void:
	_tried.clear()
	var a: TrainingDummy = dummies[0]
	var b: TrainingDummy = dummies[1]
	var ice := Combat.status(a)
	# o que se compara
	var none := func(x: float, y: float) -> bool: return x == 0.0 and y > 0.0
	var more := func(x: float, y: float) -> bool: return x > 0.0 and y > x * 1.03
	var less := func(x: float, y: float) -> bool: return y < x - 0.15
	# o que se faz: cada um devolve um número
	var cast := func(slot: StringName, time: float) -> int:
		caster.try_cast(slot)
		await _wait(time)
		return _total()
	var left := func(slot: StringName, time: float) -> float:
		caster.try_cast(slot)
		await _wait(time)
		return caster.cooldown_left(caster.skill_id(slot))
	var shoot := func(times: int) -> int:
		for i in times:
			caster.basic_attack(Vector3.RIGHT)
			await _wait(0.4)
		return _total()
	var idle := func(time: float) -> int:  # só as marcas agindo
		await _wait(time)
		return _total()
	var hold := func(time: float) -> int:  # quantos ataques saem segurando o botão
		var shots := [0]
		var count := func(_b: ManaBolt) -> void: shots[0] += 1
		player.attacked.connect(count)
		await _attack(time)
		player.attacked.disconnect(count)
		return shots[0]
	var trail := func(time: float) -> int:
		caster.dash_finished(Vector3.ZERO, Vector3(3, 0, 0))
		await _wait(time)
		return _total()
	var through := func(time: float) -> int:  # um dash de verdade, contra o primeiro boneco
		player.global_position = Vector3(2.6, 0, 0)
		player._start_dash(Vector2(1, 0))
		await _wait(time)
		return _total()
	var react := func(time: float) -> int:
		for e: StringName in caster.elements:
			Combat.hit(a, 1.0, e, Vector3.RIGHT)
		await _wait(time)
		return _total()
	var again := func(time: float) -> int:  # quantas reações o mesmo alvo aceita
		for i in int(time / 0.1):
			Combat.hit(a, 1.0, caster.elements[i % 2], Vector3.RIGHT)
			await _wait(0.1)
		return Combat.status(a).reactions
	var other := func(run: Callable) -> int:  # só o que o segundo boneco levou
		await run.call()
		return b.total_damage
	var marked := func(element: StringName, times: int, run: Callable) -> Variant:  # todos já marcados
		for d: Node3D in dummies:
			for i in times:
				Combat.status(d).apply(element)
		return await run.call()
	var dash_back := func(run: Callable) -> float:  # quanto falta para o dash voltar
		player._start_dash(Vector2(-1, 0))
		await run.call()
		return player._cooldown_left
	var on_trail := func() -> float:  # velocidade em cima do próprio rastro
		caster.dash_finished(Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0))
		await _wait(0.3)
		return player.speed

	match owner:
		FOGO:
			await _end(&"fogo/pavio", [NEAR], hold.bind(4.0), more)
			await _end(&"fogo/mais", [NEAR, Vector3(4, 0, 2.5)], other.bind(shoot.bind(2)), none)
			await _end(&"fogo/cheio", [NEAR], shoot.bind(5), more, 1.9)
			await _end(&"fogo/quica", [NEAR, Vector3(6.6, 0, 0)], other.bind(shoot.bind(3)), none, 0.75)
			await _end(&"fogo/folego", [NEAR], func() -> float:
				await through.call(0.3)
				return player._cooldown_left, less, 0.15)
			await _end(&"fogo/chegada", [Vector3(5.2, 0, 0)], trail.bind(1.6), none, 0.15)
			await _end(&"fogo/pele", [NEAR], through.bind(0.8), more, 0.25)
			await _end(&"fogo/cometa", [Vector3(4.8, 0, 0)], trail.bind(1.6), none, 0.15)
			await _end(&"fogo/combustao", [NEAR], marked.bind(FOGO, 5, idle.bind(3.0)), more)
			await _end(&"fogo/contagio", [NEAR, Vector3(6, 0, 0)], func() -> int:
				Combat.hit(a, 1.0, FOGO, Vector3.RIGHT)
				await _wait(2.5)
				return b.total_damage, more, 1.6)
			await _end(&"fogo/coracao", [NEAR], marked.bind(FOGO, 8, idle.bind(2.5)), more)
			await _end(&"fogo/supernova", [NEAR, Vector3(5.6, 0, 0)], func() -> int:
				for i in Combat.burn_cap:
					ice.apply(FOGO)
				await _wait(0.4)
				return b.total_damage, none, 0.15)
			await _end(&"fogo/fornalha", [Vector3(2.4, 0, 0), Vector3(0, 0, 2.4), Vector3(-2.4, 0, 0)],
					marked.bind(FOGO, 1, left.bind(&"q", 1.0)), less, 0.3)
			await _end(&"fogo/dupla", [Vector3(0, 0, 6.5)], cast.bind(&"q", 1.4), none, 0.9)
			await _end(&"fogo/brasas", [Vector3(2.4, 0, 0)], cast.bind(&"q", 4.0), more, 1.2)
			await _end(&"fogo/onda", [Vector3(2.4, 0, 0)], func() -> float:
				await cast.call(&"q", 0.7)
				return a.global_position.length(), more, 0.3)
			await _end(&"fogo/guardada", range(-2, 3).map(func(i: int) -> Vector3: return AIM + AWAY * i * 0.9), left.bind(&"e", 1.0), less)
			await _end(&"fogo/cruz", [Vector3(7.5, 0, 0)], cast.bind(&"e", 1.5), none, 1.0)
			await _end(&"fogo/branco", [AIM], cast.bind(&"e", 4.0), more, 2.0)
			await _end(&"fogo/marcha", [Vector3(8.3, 0, 0)], cast.bind(&"e", 2.5), none, 1.8)
			await _end(&"fogo/aberto", CROWD, left.bind(&"r", 2.0), less, 1.2)
			await _end(&"fogo/lava", [Vector3(5, 0, 4.6)], cast.bind(&"r", 8.0), more, 3.0)
			await _end(&"fogo/impacto", [AIM], cast.bind(&"r", 2.0), more, 1.2)
			await _end(&"fogo/chuva", range(6).map(func(i: int) -> Vector3: return AIM + Vector3.RIGHT.rotated(Vector3.UP, PI / 6.0 + TAU * i / 6.0) * 5.0),
					cast.bind(&"r", 3.6), none, 2.3)
		RAIO:
			await _end(&"raio/pulso", [NEAR], marked.bind(RAIO, 1, hold.bind(4.0)), more)
			await _end(&"raio/mais", range(6).map(func(i: int) -> Vector3: return NEAR + AWAY * 1.5 * i), func() -> int:
				await shoot.call(1)
				return dummies.filter(func(d: TrainingDummy) -> bool: return d.total_damage > 0).size(),
					func(x: int, y: int) -> bool: return x == 5 and y == 6, 0.1)
			await _end(&"raio/ceu", [NEAR], shoot.bind(8), more, 1.3)
			await _end(&"raio/tridente", [Vector3(4.64, 0, 1.85)], shoot.bind(2), none, 0.1)
			await _end(&"raio/aterramento", [NEAR], marked.bind(RAIO, 1, func() -> float:
				await through.call(0.3)
				return player._cooldown_left), less, 0.15)
			await _end(&"raio/chegada", [Vector3(4.8, 0, 0)], trail.bind(1.4), none, 0.1)
			await _end(&"raio/vivo", [Vector3(1.5, 0, 0)], marked.bind(RAIO, 1, trail.bind(1.4)), more, 0.3)
			await _end(&"raio/forma", [NEAR], through.bind(1.2), more, 0.25)
			await _end(&"raio/furia", [NEAR], marked.bind(RAIO, 1, func() -> float:
				caster._cooldowns[&"raio_r"] = 20.0
				await hold.call(3.0)
				return caster.cooldown_left(&"raio_r")), less)
			await _end(&"raio/cadeia", [NEAR, Vector3(6, 0, 0)], func() -> int:
				Combat.hit(a, 1.0, RAIO, Vector3.RIGHT)
				await _wait(2.5)
				return b.total_damage, none, 1.1)
			await _end(&"raio/tensao", [NEAR], marked.bind(RAIO, 1, func() -> int:
				for i in 12:
					Combat.hit(a, 100.0, RAIO, Vector3.RIGHT)
				return a.total_damage), more)
			await _end(&"raio/paralisia", [NEAR], marked.bind(RAIO, 1, func() -> int:
				for i in 9:
					Combat.hit(a, 10.0, RAIO, Vector3.RIGHT)
				await _wait(0.2)
				return 1 if ice.is_held() else 0), none, 0.15)
			await _end(&"raio/bateria", CROWD, marked.bind(RAIO, 1, left.bind(&"q", 0.6)), less, 0.4)
			await _end(&"raio/campo", [Vector3(5, 0, 1)], cast.bind(&"q", 4.0), more, 1.2)
			await _end(&"raio/para", [AIM], cast.bind(&"q", 1.0), more, 0.4)
			await _end(&"raio/trovoada", [AIM], cast.bind(&"q", 2.0), more, 0.7)
			await _end(&"raio/pilha", [NEAR, Vector3(5, 0, 1)], left.bind(&"e", 3.0), less, 1.5)
			await _end(&"raio/gemeas", [Vector3(8, 0, 6)], cast.bind(&"e", 3.8), none, 1.5)
			await _end(&"raio/sobretensao", [NEAR], marked.bind(RAIO, 1, cast.bind(&"e", 3.8)), more, 1.5)
			await _end(&"raio/guardia", [Vector3(-3.5, 0, 0)], cast.bind(&"e", 5.0), none, 1.5)
			await _end(&"raio/carregado", [Vector3(3, 0, 0)], left.bind(&"r", 3.5), less, 2.0)
			await _end(&"raio/diluvio", [Vector3(3, 0, 0)], cast.bind(&"r", 3.8), more, 2.0)
			await _end(&"raio/juizo", [Vector3(0, 0, 3.4)], cast.bind(&"r", 4.5), func(x: int, y: int) -> bool: return y > x + 100, 3.45)
			await _end(&"raio/olho", [Vector3(0, 0, 16)], func() -> int:
				caster.try_cast(&"r")
				await _wait(0.5)
				player.global_position = Vector3(0, 0, 14)
				await _wait(3.5)
				return a.total_damage, none, 2.5)
		GELO:
			await _end(&"gelo/maos", [NEAR], hold.bind(6.0), more)
			await _end(&"gelo/semfim", [Vector3(12, 0, 0)], shoot.bind(3), none)
			await _end(&"gelo/lasca", [Vector3(3, 0, 0), Vector3(3, 0, 1.2)], other.bind(shoot.bind(1)), none, 0.25)
			await _end(&"gelo/mais", [Vector3(4.9, 0, 1)], shoot.bind(2), none, 0.15)
			await _end(&"gelo/sopro", [NEAR], func() -> float:
				ice.freeze(3.0)
				return await dash_back.call(_wait.bind(0.5)), less, 0.3)
			await _end(&"gelo/avalanche", [Vector3(6, 0, 0)], trail.bind(1.0), none, 0.3)
			await _end(&"gelo/freada", [Vector3(4.7, 0, 0)], trail.bind(1.0), none, 0.15)
			await _end(&"gelo/patins", [], on_trail, more, 0.25)
			await _end(&"gelo/era", [NEAR], func() -> int:
				ice.apply(GELO)
				ice.apply(GELO)
				await _wait(0.2)
				return 1 if ice.frozen > 0.0 else 0, none, 0.15)
			await _end(&"gelo/espalha", [NEAR, Vector3(6, 0, 0)], func() -> int:
				for i in 3:
					ice.apply(GELO)
				await _wait(0.2)
				return Combat.status(b).chill, none, 0.15)
			await _end(&"gelo/vidro", [NEAR], func() -> int:
				ice.freeze(2.0)
				return Combat.hit(a, 100.0, GELO, Vector3.RIGHT, false), more)
			await _end(&"gelo/caco", [NEAR, Vector3(5.5, 0, 0)], func() -> int:
				ice.freeze(0.3)
				await _wait(0.8)
				return b.total_damage, none, 0.4)
			await _end(&"gelo/raiz", [Vector3(3, 0, 0), NEAR, AIM], func() -> float:
				for i in 3:
					Combat.status(dummies[i]).freeze(3.0)
				return await left.call(&"q", 1.0), less, 0.4)
			await _end(&"gelo/leque", [Vector3(4.74, 0, 2.59)], cast.bind(&"q", 1.5), none, 0.55)
			await _end(&"gelo/quebra", [NEAR], func() -> int:
				ice.freeze(3.0)
				return await cast.call(&"q", 1.0), more, 0.4)
			await _end(&"gelo/jardim", [NEAR], cast.bind(&"q", 4.0), more, 2.0)
			await _end(&"gelo/curto", [AIM], func() -> float:
				caster.try_cast(&"e")
				await _wait(3.6)
				ice.freeze(2.0)
				await _wait(1.0)
				return caster.cooldown_left(&"gelo_e"), less, 4.0)
			await _end(&"gelo/frente", [Vector3(-2, 0, 0)], cast.bind(&"e", 2.0), none, 1.5)
			await _end(&"gelo/granizo", [Vector3(5, 0, 1)], cast.bind(&"e", 5.0), more, 2.0)
			await _end(&"gelo/olho", [Vector3(5, 0, 1)], cast.bind(&"e", 5.0), more, 4.35)
			await _end(&"gelo/degelo", CROWD, left.bind(&"r", 3.0), less, 1.0)
			await _end(&"gelo/branco", [Vector3(0, 0, 11)], cast.bind(&"r", 3.0), none, 1.0)
			await _end(&"gelo/final", [NEAR], func() -> int:
				ice.freeze(3.0)
				return await cast.call(&"r", 3.0), more, 1.0)
			await _end(&"gelo/segundo", [NEAR], cast.bind(&"r", 4.5), more, 3.2)
		PLASMA:
			await _end(&"plasma/nucleo", [NEAR], hold.bind(4.0), more)
			await _end(&"plasma/faminta", [NEAR, Vector3(4.5, 0, 0.9), Vector3(4.5, 0, -0.9), Vector3(6.1, 0, 0), Vector3(3.9, 0, 2.4),
					Vector3(3.9, 0, -2.4)], shoot.bind(1), more, 0.35)
			await _end(&"plasma/carga", [NEAR], shoot.bind(5), more, 1.9)
			await _end(&"plasma/partida", [NEAR, Vector3(4.3, 0, 1.9)], shoot.bind(2), more, 0.45)
			await _end(&"plasma/religar", [NEAR], dash_back.bind(react.bind(0.5)), less)
			await _end(&"plasma/duplo", [Vector3(1.5, 0, 1.5)], trail.bind(1.5), none, 0.4)
			await _end(&"plasma/curto", [Vector3(1.5, 0, 1.2)], func() -> int:
				caster.dash_finished(Vector3.ZERO, Vector3(3, 0, 0))
				await _wait(0.4)
				caster.dash_finished(Vector3(0, 0, 6), Vector3(3, 0, 6))
				await _wait(0.6)
				return a.total_damage, none, 0.55)
			await _end(&"plasma/nuclear", [NEAR], func() -> int:
				await through.call(0.28)
				return ice.reactions, none, 0.2)
			await _end(&"plasma/faisca", [NEAR], again.bind(4.0), more)
			await _end(&"plasma/cadeia", [NEAR, Vector3(4, 0, 5)], other.bind(react.bind(0.6)), none, 0.15)
			await _end(&"plasma/massa", CROWD, react.bind(0.4), more, 0.15)
			await _end(&"plasma/poca", [NEAR], react.bind(2.6), more, 1.0)
			await _end(&"plasma/ligada", CROWD, marked.bind(FOGO, 1, left.bind(&"q", 0.6)), less, 0.4)
			await _end(&"plasma/tres", [AIM, Vector3(5, 0, 3.6)], cast.bind(&"q", 1.5), more, 0.6)
			await _end(&"plasma/fervente", [AIM], cast.bind(&"q", 3.4), more, 2.85)
			await _end(&"plasma/queda", [AIM], func() -> int:
				await cast.call(&"q", 0.6)
				return 1 if ice.is_held() else 0, none, 0.3)
			await _end(&"plasma/ciclo", range(5).map(func(i: int) -> Vector3: return Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0) * 2.5),
					left.bind(&"e", 0.8), less, 0.4)
			await _end(&"plasma/coroa", [Vector3(0, 0, 6.3)], cast.bind(&"e", 1.6), none, 0.95)
			await _end(&"plasma/borda", [Vector3(0, 0, 3)], cast.bind(&"e", 0.8), more, 0.4)
			await _end(&"plasma/ronda", [Vector3(0, 0, 2.5)], cast.bind(&"e", 3.8), more, 2.0)
			await _end(&"plasma/usina", [NEAR], func() -> float:
				caster._cooldowns[&"plasma_raio"] = 15.0
				await cast.call(&"r", 2.2)
				return caster.cooldown_left(&"plasma_raio"), less, 1.0)
			await _end(&"plasma/solar", [Vector3(4, 0, 1.25)], cast.bind(&"r", 3.6), none, 1.2)
			await _end(&"plasma/critico", [NEAR], cast.bind(&"r", 2.6), more, 1.2)
			await _end(&"plasma/tesoura", [Vector3(5.88, 0, 1.19)], cast.bind(&"r", 2.8), none, 1.2)
		VAPOR:
			await _end(&"vapor/inquieta", [NEAR], hold.bind(5.0), more)
			await _end(&"vapor/longo", [Vector3(10, 0, 0)], shoot.bind(2), none, 0.15)
			await _end(&"vapor/funda", [NEAR], func() -> int:
				ice.ignite_true(4.0)
				return await shoot.call(8), more, 1.0)
			await _end(&"vapor/jato", [Vector3(-3, 0, 0)], shoot.bind(2), none, 0.15)
			await _end(&"vapor/cinza", [NEAR], dash_back.bind(react.bind(0.5)), less)
			await _end(&"vapor/estatua", [Vector3(5.2, 0, 0)], trail.bind(1.2), none, 0.4)
			await _end(&"vapor/pegadas", [Vector3(1.5, 0, 0)], trail.bind(7.0), more, 4.0)
			await _end(&"vapor/vento", [], on_trail, more, 0.25)
			await _end(&"vapor/descanso", [NEAR], again.bind(6.0), more)
			await _end(&"vapor/contagio", [NEAR, Vector3(5.8, 0, 0), Vector3(4, 0, 1.8), Vector3(7.6, 0, 0)], func() -> int:
				ice.ignite_true()
				await _wait(1.0)
				return dummies.slice(1).filter(func(d: Node3D) -> bool: return Combat.status(d).true_fire > 0.0).size(),
					func(x: int, y: int) -> bool: return x == 0 and y == 2, 0.9)
			await _end(&"vapor/estouro", [NEAR, Vector3(5.6, 0, 0)], func() -> int:
				ice.ignite_true()
				await _wait(2.4)
				return b.total_damage, none, 1.75)
			await _end(&"vapor/eterno", [NEAR], func() -> float:
				ice.ignite_true()
				return ice.true_fire, func(x: float, y: float) -> bool: return absf(y - x - StatusEffects.TRUE_EXTRA) < 0.1)
			await _end(&"vapor/geada", [Vector3(2.4, 0, 0), Vector3(0, 0, 2.4), Vector3(-2.4, 0, 0)], func() -> float:
				for i in 3:
					Combat.status(dummies[i]).ignite_true(3.0)
				return await left.call(&"q", 1.0), less, 0.4)
			await _end(&"vapor/gemea", [Vector3(0, 0, 7)], cast.bind(&"q", 1.6), none, 0.95)
			await _end(&"vapor/faminto", [Vector3(2.4, 0, 0)], marked.bind(FOGO, 1, cast.bind(&"q", 0.8)), more, 0.4)
			await _end(&"vapor/sopro", [Vector3(2.4, 0, 0)], func() -> float:
				await cast.call(&"q", 0.6)
				return ice.true_fire, more, 0.3)
			await _end(&"vapor/lenha", [Vector3(2, 0, 0), Vector3(3, 0, 0), NEAR, AIM], left.bind(&"e", 1.0), less, 0.6)
			await _end(&"vapor/bosque", [Vector3(6.3, 0, 3.04)], cast.bind(&"e", 2.6), none, 1.0)
			await _end(&"vapor/roxo", [NEAR], cast.bind(&"e", 2.8), more, 2.2)
			await _end(&"vapor/subito", [NEAR], cast.bind(&"e", 2.8), more, 0.3)
			await _end(&"vapor/faminta", CROWD, left.bind(&"r", 1.5), less, 1.2)
			await _end(&"vapor/tres", [Vector3(5, 0, 8.5)], cast.bind(&"r", 4.0), none, 1.8)
			await _end(&"vapor/coracao", [AIM], cast.bind(&"r", 3.6), more, 1.5)
			await _end(&"vapor/perpetua", [Vector3(5, 0, 2)], cast.bind(&"r", 8.5), more, 4.0)
		TORMENTA:
			await _end(&"tormenta/mao", [NEAR], hold.bind(6.0), more)
			await _end(&"tormenta/crescente", [Vector3(6.5, 0, 2)], shoot.bind(4), none, 0.6)
			await _end(&"tormenta/serra", [AIM], shoot.bind(4), more, 1.0)
			await _end(&"tormenta/discos", [Vector3(6.34, 0, 1.42)], shoot.bind(4), none, 0.3)
			await _end(&"tormenta/cauda", [NEAR], dash_back.bind(react.bind(0.5)), less)
			await _end(&"tormenta/teia", [Vector3(3, 0, 3)], func() -> int:
				caster.dash_finished(Vector3.ZERO, Vector3(3, 0, 0))
				await _wait(0.4)
				caster.dash_finished(Vector3(0, 0, 6), Vector3(3, 0, 6))
				await _wait(1.0)
				return a.total_damage, none, 0.8)
			await _end(&"tormenta/cristal", [Vector3(1.5, 0, 0)], trail.bind(2.8), more, 2.1)
			await _end(&"tormenta/crista", [Vector3(5.2, 0, 0)], trail.bind(1.0), none, 0.3)
			await _end(&"tormenta/corrente", [NEAR], again.bind(4.0), more)
			await _end(&"tormenta/rede", [Vector3(5, 0, -6), Vector3(5, 0, 6), AIM], other.bind(react.bind(0.6)), none, 0.15)
			await _end(&"tormenta/partido", [NEAR], react.bind(1.2), more, 0.35)
			await _end(&"tormenta/no", [NEAR, Vector3(6, 0, 0)], func() -> int:
				await react.call(0.3)
				return 1 if Combat.status(b).frozen > 0.0 else 0, none, 0.2)
			await _end(&"tormenta/fechadura", CROWD, left.bind(&"q", 0.6), less, 0.5)
			await _end(&"tormenta/duas", [Vector3(-2.5, 0, 0)], cast.bind(&"q", 2.0), none, 1.0)
			await _end(&"tormenta/condutor", CROWD, cast.bind(&"q", 3.0), more, 1.5)
			await _end(&"tormenta/armadilha", [Vector3(5, 0, 2)], func() -> float:
				await cast.call(&"q", 0.6)
				return a.global_position.distance_to(AIM), less, 0.4)
			await _end(&"tormenta/adiantado", [AIM], left.bind(&"e", 1.0), less, 0.4)
			await _end(&"tormenta/fila", [Vector3(8.3, 0, 0)], cast.bind(&"e", 1.8), more, 0.7)
			await _end(&"tormenta/cativo", [AIM], cast.bind(&"e", 1.8), more, 1.3)
			await _end(&"tormenta/chao", [AIM], cast.bind(&"e", 5.0), more, 2.0)
			await _end(&"tormenta/fechado", [Vector3(3, 0, 0), NEAR, AIM, Vector3(4, 0, 1)], left.bind(&"r", 2.5), less, 1.5)
			await _end(&"tormenta/furacao", [Vector3(5, 0, 3.6)], cast.bind(&"r", 6.0), none, 2.0)
			await _end(&"tormenta/centro", [NEAR], cast.bind(&"r", 4.2), more, 1.2)
			await _end(&"tormenta/gemeos", [Vector3(6, 0, 4.2)], cast.bind(&"r", 4.2), none, 2.0)
	var missing := Constellations.ends.keys().filter(func(id: StringName) -> bool:
		return Constellations.ends[id].owner == owner and not id in _tried)
	_check("%s: as 24 terceiras estrelas foram medidas %s" % [owner, missing], missing.is_empty() and _tried.size() == 24)
	_home()


## Roda `run` com as duas primeiras estrelas do caminho de `id` e depois com as três, e compara
## os dois números. `shot_at` = quando fotografar.
func _end(id: StringName, spots: Array, run: Callable, wants: Callable, shot_at := 0.6) -> void:
	var star: Dictionary = Constellations.ends[id]
	_tried.append(id)
	var got: Array = []
	Engine.time_scale = _fast
	for lit: int in [2, 3]:
		await _alone(spots, _list(star.owner))
		caster.sky.light(star.owner, star.skill, star.path, lit)
		caster.refresh()
		if lit == 3 and _photos:
			_shot_later("ponta_" + String(id).replace("/", "_"), shot_at)
		got.append(await run.call())
	Engine.time_scale = 1.0
	_check("%s (%s) muda o golpe (%s -> %s)" % [star.name, id, snappedf(got[0], 0.01), snappedf(got[1], 0.01)], wants.call(got[0], got[1]))


func _shot_later(file: String, time: float) -> void:
	await _wait(time)
	await _shot(file)


## Só os bonecos de `spots` por perto, só a classe de `list` e nada do golpe anterior.
func _alone(spots: Array, list: Array) -> void:
	for i in 80:
		if world.get_children().all(func(n: Node) -> bool: return n in _calm):
			break
		await _wait(0.15)
	await _reset(list)
	for i in dummies.size():
		dummies[i].global_position = spots[i] if i < spots.size() else Vector3(300 + 20 * i, 0, 300)
		dummies[i]._shift = Vector3.ZERO  # quem foi empurrado não volta para o lugar antigo
		dummies[i]._slide = Vector3.ZERO
		dummies[i].total_damage = 0
	player.aim_target_override = AIM
	for slot: StringName in Elements.SKILLS + [FOGO, GELO, &"choque", &"reacao"]:  # as chances começam iguais
		Combat._luck[slot] = 0.0
	await physics_frame
	await physics_frame
	_clear_status()


## Os bonecos voltam para os lugares do teste.
func _home() -> void:
	for i in dummies.size():
		dummies[i].global_position = homes[i]


func _zones() -> int:
	return get_nodes_in_group(SpellZone.GROUP).size()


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
		Combat.status(d).reactions = 0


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


## Espera a tela chegar ao céu novo e os textos dele aparecerem.
func _settle() -> void:
	for i in 300:
		await process_frame
		if not tree.is_moving() and tree._layer.modulate.a >= 1.0:
			break
	await _wait_frames(2)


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
	if not _photos:
		return
	await RenderingServer.frame_post_draw
	var view: PixelView = main.get_node("PixelView")
	var low := view.viewport.get_texture().get_image()
	var size := Vector2i(300, 190)
	var c := low.get_size() / 2 + Vector2i(40, -20)
	var crop := low.get_region(Rect2i(c - size / 2, size))
	crop.resize(size.x * 3, size.y * 3, Image.INTERPOLATE_NEAREST)
	crop.save_png(out_dir.path_join(file + ".png"))


func _shot_full(file: String) -> void:
	if not _photos:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
