extends SceneTree
## Teste dos sons, no jogo de verdade (precisa de janela). Para não tocar nada:
##   godot --path . --audio-driver Dummy --script res://tools/test_audio.gd -- <pasta> [partes]
## Partes: lugares magos poderes telas (sem nenhuma, roda todas).
## Confere que cada lugar, passo, dash, tiro, poder e tela pede o som certo, que
## nenhum pedido fica sem arquivo e que todo arquivo é usado; grava a saída do
## jogo em <pasta>/*.wav e mede o volume e os picos.

const Sfx := preload("res://systems/audio/sfx.gd")
const Constellations := preload("res://systems/elements/constellations.gd")
const PARTS := ["lugares", "magos", "poderes", "telas"]
const LOOKS := {
	&"velho": [], &"raio": [&"raio"], &"fogo": [&"fogo"], &"gelo": [&"gelo"],
	&"plasma": [&"raio", &"fogo"], &"vapor": [&"fogo", &"gelo"], &"tormenta": [&"gelo", &"raio"],
}
## Além do próprio nome (magia/<id>), o que cada poder faz soar.
const ALSO := {
	&"fogo_r": [&"magia/fogo_r_queda"], &"gelo_r": [&"magia/gelo_r_quebra"], &"raio_e": [&"magia/raio_e_fim"],
	&"raio_r": [&"magia/raio_queda"], &"plasma": [&"magia/plasma_fim"], &"vapor": [&"magia/pira", &"magia/pira_quebra"],
	&"tormenta": [&"magia/tormenta_giro", &"magia/tormenta_fim"],
}

var out_dir := "user://teste_som"
var main: Node
var world: Node3D
var player: Player
var used := {}
var _fails := 0
var _recorder: AudioEffectRecord


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var parts: Array = args.slice(1) if args.size() > 1 else PARTS
	DirAccess.make_dir_recursive_absolute(out_dir)
	Sfx.save_path = "user://teste_som_%s.cfg" % "_".join(parts)
	InputSetup.save_path = "user://teste_som_atalhos.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sfx.save_path))
	Sfx.keep_history = true
	await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	world = main.get_node("PixelView/WorldViewport/World")
	player = world.get_node("Player")
	world.get_node("Fonte").position.x = 200.0  # o meio do salão fica livre para o teste
	_recorder = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, _recorder)
	await _wait(1.5)
	_check(Sfx.current != null and Sfx.current._files.size() > 150, "achou os sons (%d)" % Sfx.current._files.size())
	_check(world.get_viewport().get_audio_listener_3d() != null, "o ouvido está no mago")
	# os bonecos ficam no treino: aqui eles vêm para o salão, onde o teste atira
	var foes := get_nodes_in_group(Combat.GROUP)
	while foes.size() < 6:
		foes.append(TrainingDummy.new())
		world.add_child(foes[-1])
	for i in 6:
		foes[i].global_position = [Vector3(-7.2, 0, 3.3), Vector3(-5.4, 0, 2.3), Vector3(-3.4, 0, 3.1), Vector3(-6.3, 0, 4.9), Vector3(-4.7, 0, 4.2), Vector3(-4.9, 0, 5.9)][i]
	for part: String in parts:
		await call("_test_" + part)
	_take_history()
	_check(Sfx.missing.is_empty(), "nenhum som pedido ficou sem arquivo %s" % [Sfx.missing.keys()])
	print("USADOS ", ",".join(used.keys()))
	print("RESULTADO: %s" % ("tudo certo" if _fails == 0 else "%d falha(s)" % _fails))
	quit(1 if _fails else 0)


# ---------------------------------------------------------------- lugares

func _test_lugares() -> void:
	var spots := {
		&"nascente": Vector3(8.6, 0, 4.9), &"salao": Vector3(0, 0, -1), &"forja": Vector3(-9.0, 0, -7.6),
		&"portao": Vector3(0, 0, -10.6), &"capela": Vector3(10.4, 0, -11.5), &"tralhas": Vector3(25.5, 0, -2.6),
		&"corredor": Vector3(-18.8, 0, 1), &"calabouco": Vector3(-28, 0, 2.4),
		&"treino": Vector3(-10.5, 0, 17),
	}
	var hub: Node = main.get_node("HubAudio")
	for id: StringName in spots:
		player.global_position = spots[id]
		await _wait(1.6)
		_check(hub.place == id, "%s: o jogo sabe que o mago está lá (%s)" % [id, hub.place])
		_recorder.set_recording_active(true)
		await _wait(4.0)
		var got := _stop("lugar_" + id)
		var bed: AudioStreamPlayer = hub._beds[id]
		used[StringName("ambiente/" + id)] = bed.playing
		_check(bed.playing and hub._loud[id] > 0.6, "%s: o fundo dele toca (%.2f)" % [id, hub._loud[id]])
		_check(got.loud > -48.0 and got.loud < -16.0, "%s: volume de fundo (%.0f dB, pico %.2f)" % [id, got.loud, got.peak])
	# entre dois lugares, um entra enquanto o outro sai
	player.global_position = Vector3(8.6, 0, 1.0)
	await _wait(1.6)
	_check(hub._loud[&"salao"] > 0.1 and hub._loud[&"nascente"] > 0.05, "na divisa tocam os dois (%.2f e %.2f)" % [hub._loud[&"salao"], hub._loud[&"nascente"]])
	# porta do calabouço, portão e NPCs
	_take_history()
	player.global_position = Vector3(-12.6, 0, 1)
	await _wait(1.0)
	player.global_position = Vector3(0, 0, -1)
	await _wait(0.4)
	_expect([&"mundo/porta_abre", &"mundo/porta_fecha"], "porta do calabouço")
	player.global_position = Vector3(-2.5, 0, 9.4)
	await _wait(0.4)
	_expect([&"mundo/saloon"], "portinha do treino")
	var gate: Node = world.get_node("PortaoPartida")
	player.global_position = Vector3(0, 0, -10.6)
	await _wait(0.3)
	gate.open()
	await _wait(2.0)
	_check(is_instance_valid(gate._hum) and gate._hum.playing, "portão aberto: o outro lado zumbe")
	player.global_position = Vector3(0, 0, 3)
	await _wait(2.0)
	_check(not is_instance_valid(gate._hum), "portão fechado: silêncio de novo")
	_expect([&"mundo/portao_abre", &"mundo/portal", &"mundo/portao_fecha"], "portão da partida")
	for pair: Array in [["Ferreiro", Vector3(0, 0, 4.5), &"npc/ferreiro"], ["Deusa", Vector3(0, 0, 3.4), &"npc/deusa"],
			["Penhorista", Vector3(0, 0, 3.0), &"npc/casaco_abre"], ["Morte", Vector3(0, 0, 2.6), &"npc/morte"]]:
		player.global_position = (world.get_node(pair[0]) as Node3D).global_position + pair[1]
		await _wait(5.2 if pair[0] == "Morte" else 2.1)
		_expect([pair[2]], "%s: cumprimenta" % pair[0])
	_check(used.has(&"npc/martelo") and used.has(&"npc/dados") and used.has(&"npc/casaco_fecha"), "martelo, dados e casaco fechando")
	# os detalhes soltos demoram: aqui só se confere que cada um tem arquivo
	for id: StringName in hub.PLACES:
		for d: Array in hub.PLACES[id].details:
			_check(Sfx.current.has_sound(d[0]), "%s: detalhe %s existe" % [id, d[0]])
			used[d[0]] = true


# ---------------------------------------------------------------- magos

func _test_magos() -> void:
	var foot := {&"velho": [&"passos/velho_bengala", &"passos/velho_arrasto"]}
	for kind: StringName in LOOKS:
		player.global_position = Vector3(-1, 0, -3.5)
		_take_history()
		player.caster.set_elements(LOOKS[kind])
		await _wait(1.2)
		if kind != &"velho":
			_expect([StringName("transforma/" + kind)], "%s: transformação" % kind)
		var mage: Node = world.get_node("MageAudio")
		_check(mage._voices.size() == 1 and mage._voices[0].get_meta("id") == StringName("parado/" + kind) and mage._voices[0].playing,
				"%s: som de ficar parado" % kind)
		used[StringName("parado/" + kind)] = true
		var rest: float = mage._voices[0].volume_db
		_recorder.set_recording_active(true)
		await _hold(&"move_right", 1.3)
		_check(mage._voices[0].volume_db < rest - 3.0, "%s: andando, o som de parado abaixa" % kind)
		await _hold(&"move_left", 1.0)
		_expect(foot.get(kind, [StringName("passos/" + kind)]), "%s: passos" % kind)
		var steps := _stop("passos_" + kind)
		_check(steps.peak > 0.02, "%s: dá para ouvir os passos (pico %.2f)" % [kind, steps.peak])
		_recorder.set_recording_active(true)
		await _hold(&"dash", 0.05)
		await _wait(0.8)
		_expect([StringName("dash/" + kind)], "%s: dash" % kind)
		var dash := _stop("dash_" + kind)
		_check(dash.peak > steps.peak, "%s: o dash é mais forte que o passo (%.2f)" % [kind, dash.peak])
		await _wait(0.9)
		_check(used.has(&"dash/pronto") or _heard(&"dash/pronto"), "%s: o dash avisa que voltou" % kind)
		# tiro nos bonecos
		player.global_position = Vector3(-1.5, 0, 3.2)
		player.aim_target_override = Vector3(-6, 0, 3.2)
		await _wait(0.2)
		_take_history()
		_recorder.set_recording_active(true)
		await _hold(&"attack", 1.6)
		await _wait(0.7)
		var what: StringName = &"mana" if kind == &"velho" else kind
		var list: Array = [StringName("ataque/" + what), &"boneco/golpe"]
		match kind:
			&"fogo": list += [&"estouro/fogo", &"efeito/pega_fogo"]
			&"plasma": list += [&"estouro/plasma", &"acerto/plasma"]
			&"tormenta": list += [&"ataque/tormenta_voo", &"ataque/tormenta_volta", &"acerto/tormenta"]
			_: list.append(StringName("acerto/" + what))
		if kind == &"gelo":
			list.append(&"efeito/congela")
		elif kind == &"raio":
			list.append(&"efeito/choque")
		_expect(list, "%s: tiro" % kind)
		var shots := _stop("tiro_" + kind)
		_check(shots.peak < 0.97, "%s: tiro sem rachar (pico %.2f, %.0f dB)" % [kind, shots.peak, shots.loud])
		player.aim_target_override = null
		_clear_dummies()
	player.caster.set_elements([])
	# errar o tiro também tem som
	player.global_position = Vector3(0, 0, -1)
	player.aim_target_override = Vector3(0, 0, 8)
	player.attack_range = 3.0
	await _wait(0.3)
	await _hold(&"attack", 0.1)
	await _wait(0.9)
	_expect([&"acerto/mana_fim"], "tiro que não acerta")
	player.talents.press(player.MageTalents.QUINTO)
	player._shots = 4
	await _hold(&"attack", 0.1)
	_expect([&"ataque/forte"], "Quinto Tiro")
	player.talents.clear()
	player.aim_target_override = null


# ---------------------------------------------------------------- poderes

func _test_poderes() -> void:
	var caster := player.caster
	for kind: StringName in LOOKS:
		if kind == &"velho":
			continue
		player.global_position = Vector3(-1.8, 0, 3.4)
		player.aim_target_override = Vector3(-5.2, 0, 3.6)
		caster.set_elements(LOOKS[kind])
		await _wait(0.8)
		for slot: StringName in ElementCaster.SLOTS:
			var id := caster.skill_id(slot)
			_clear_dummies()
			caster.refresh()
			await _wait(0.3)
			_take_history()
			_recorder.set_recording_active(true)
			caster.try_cast(slot)
			_check(not caster.try_cast(slot) and _heard(&"ui/negado"), "%s: na recarga, avisa que não dá" % id)
			await _wait(5.0 if slot == &"r" or id == &"raio_e" else 2.4)
			var got := _stop("poder_" + id)
			var list: Array = [StringName("magia/" + id), &"corpo/succao_suprema" if slot == &"r" else &"corpo/succao"]
			list.append([&"corpo/crava", &"corpo/empurra", &"corpo/ergue"][
					[MageModel.Gesture.SLAM, MageModel.Gesture.THRUST, MageModel.Gesture.CALL].find(caster.GESTURES[id][0])])
			_expect(list + ALSO.get(id, []), "%s" % id)
			_check(got.peak > 0.12 and got.peak < 0.97, "%s: pico %.2f, golpe %.0f dB" % [id, got.peak, got.hit])
		caster.dash_finished(Vector3(-4, 0, 2), Vector3(-1, 0, 2))
		await _wait(0.3)
	# as terceiras estrelas que têm som próprio
	var foe: Node3D = get_nodes_in_group(Combat.GROUP)[0]
	_only([&"fogo"], [&"fogo/lava", &"fogo/supernova"])
	for i in 10:
		Combat.status(foe).apply(Elements.FOGO)
	caster.try_cast(&"r")
	await _wait(1.8)
	_only([&"raio"], [&"raio/juizo"])
	caster.try_cast(&"r")
	await _wait(4.0)
	_only([&"gelo"], [&"gelo/olho", &"gelo/segundo", &"gelo/freada"])
	caster.dash_finished(Vector3(-4, 0, 2), Vector3(-1, 0, 2))
	caster.try_cast(&"e")
	caster.try_cast(&"r")
	await _wait(5.2)
	_expect([&"efeito/supernova", &"magia/fogo_lava", &"magia/raio_juizo", &"magia/gelo_olho", &"magia/gelo_segundo", &"efeito/freada"],
			"terceiras estrelas")
	_only([&"fogo", &"gelo"], [&"vapor/estouro"])
	Combat.status(foe).ignite_true()
	await _wait(2.4)
	_only([&"gelo", &"raio"], [&"tormenta/serra", &"tormenta/partido"])
	Combat.hit(foe, 1.0, Elements.GELO, Vector3.RIGHT)
	Combat.hit(foe, 1.0, Elements.RAIO, Vector3.RIGHT)
	caster.basic_attack(Vector3.LEFT)
	await _wait(1.6)
	_expect([&"efeito/gelo_explosivo", &"efeito/ceu_partido", &"ataque/tormenta_serra"], "terceiras estrelas das fusões")
	_expect([&"zona/fogo", &"zona/gelo", &"zona/raio", &"zona/plasma", &"zona/vapor", &"zona/tormenta"], "chão de cada elemento")
	_expect([&"efeito/descongela", &"efeito/fogo_verdadeiro", &"efeito/sobrecarga", &"efeito/superconducao", &"boneco/leve"], "marcas e reações")
	player.aim_target_override = null


# ---------------------------------------------------------------- telas

func _test_telas() -> void:
	player.caster.set_elements([])  # a parte dos poderes deixa um aceso
	player.global_position = Vector3(0, 0, -1)
	_take_history()
	var hub: Node = main.get_node("HubAudio")
	main.pause_menu.open()
	await _wait(0.5)
	_expect([&"ui/abre"], "menu do Esc abre")
	_check(not _heard(&"ui/passa"), "abrir a tela não faz barulho de passar por cima")
	_check(hub._beds[&"salao"].playing and Sfx.current._soft.cutoff_hz < 5000.0, "pausado, o ambiente continua, abafado")
	main.pause_menu._show_settings()
	main.pause_menu._tabs.current_tab = 1
	await _wait(0.4)
	_expect([&"ui/clica"], "trocar de aba")
	await _shot("aba_som.png")
	(main.pause_menu._sliders[&"Efeitos"] as HSlider).value = 40.0
	await _wait(0.2)
	var bus := AudioServer.get_bus_index(&"Efeitos")
	_check(AudioServer.get_bus_volume_db(bus) < -10.0, "o controle abaixa os efeitos (%.0f dB)" % AudioServer.get_bus_volume_db(bus))
	_expect([&"ataque/fogo"], "o controle toca um exemplo")
	Sfx.levels[&"Efeitos"] = 1.0
	Sfx.load_levels()
	_check(is_equal_approx(Sfx.levels[&"Efeitos"], 0.4), "o volume fica salvo")
	(main.pause_menu._sliders[&"Ambiente"] as HSlider).value = 0.0
	await _wait(0.2)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambiente")), "no zero, o canal se cala")
	main.pause_menu._reset_all()
	_check(is_equal_approx(Sfx.levels[&"Efeitos"], 1.0) and is_equal_approx(Sfx.levels[&"Ambiente"], 1.0), "Restaurar padrão vale para o som")
	main.pause_menu._tabs.current_tab = 0
	main.pause_menu._start_capture(&"dash", 1)
	await _wait(0.1)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	key.pressed = true
	main.pause_menu._assign(key)
	_expect([&"ui/tecla"], "tecla trocada")
	InputSetup.reset_defaults()
	main.pause_menu.close()
	await _wait(1.2)
	_expect([&"ui/fecha"], "menu do Esc fecha")
	_check(Sfx.current._soft.cutoff_hz > 15000.0, "de volta ao jogo, o ambiente abre")

	var tree: ElementTree = main.element_tree
	tree.open()
	await _wait(0.3)
	tree._press(&"raio")
	await _travel()
	tree._press(&"q")
	await _travel()
	for id: StringName in [&"0/0", &"0/1", &"1/2"]:
		tree._press(id)
		await _wait(0.1)
	_expect([&"ui/clica", &"ui/estrela", &"ui/no_raio", &"ui/negado"], "céu dos elementos: entrar, acender, estrela fora de ordem")
	tree._press(&"0/0")
	await _wait(0.1)
	_expect([&"ui/desliga"], "apagar uma estrela")
	tree.go_back()
	await _travel()
	tree.go_back()
	await _travel()
	for list: Array in [[&"fogo"], [&"raio", &"fogo"], [&"fogo", &"gelo"], [&"raio", &"gelo"], [&"gelo"]]:
		tree._clear()
		for id: StringName in list:
			tree._press(id)
			await _travel()
			tree._press(&"classe")
			await _wait(0.1)
			tree.go_back()
			await _travel()
	_expect([&"ui/no_fogo", &"ui/no_plasma", &"ui/no_vapor", &"ui/no_tormenta", &"ui/no_mana", &"ui/no_gelo"], "cada classe com o seu acorde")
	_check(not _heard(&"transforma/gelo"), "a transformação espera a árvore fechar")
	main.element_tree.close()
	await _wait(0.4)
	_expect([&"transforma/gelo"], "transformação ao voltar para o jogo")
	main.basic_tree.open()
	await _wait(0.2)
	var node: StringName = player.talents.NODES.keys()[0]
	while player.talents.level(node) == 0:
		main.basic_tree._press(node)
	await _wait(0.1)
	main.basic_tree._clear()
	_expect([&"ui/liga", &"ui/desliga"], "árvore básica")
	main.basic_tree.close()
	await _wait(0.4)
	main.crystal_menu.open()
	_expect([&"mundo/cristal_abre"], "cristal")
	main.crystal_menu.close()
	await _wait(0.3)

	# a barra avisa quem recarregou
	var caster := player.caster
	caster.set_elements([&"gelo"])
	await _wait(0.4)
	player.aim_target_override = Vector3(0, 0, 4)
	_take_history()
	caster.try_cast(&"q")
	caster.try_cast(&"r")
	await _wait(0.6)
	caster.refresh()
	await _wait(0.4)
	_expect([&"ui/pronta", &"ui/suprema_pronta"], "habilidade recarregada")
	caster.set_elements([])
	player.aim_target_override = null
	await _hover_test()


func _hover_test() -> void:
	main.pause_menu.open()
	await _wait(0.4)
	main.pause_menu._main_panel.get_child(0).get_child(0).get_child(2).grab_focus()
	await _wait(0.1)
	_expect([&"ui/passa"], "passar para outro botão")
	main.pause_menu.close()


# ---------------------------------------------------------------- ajuda

## Guarda o que tocou até aqui e começa de novo.
func _take_history() -> void:
	for id in Sfx.history:
		used[id] = true
	Sfx.history.clear()


func _heard(id: StringName) -> bool:
	return id in Sfx.history


func _expect(list: Array, what: String) -> void:
	var quiet := list.filter(func(id: StringName) -> bool: return not _heard(id) and not (id in used and what.begins_with("chão") or id in used and what.begins_with("marcas")))
	_check(quiet.is_empty(), "%s%s" % [what, "" if quiet.is_empty() else ": NÃO tocou %s" % [quiet]])


## Para a gravação, salva e mede: pico, volume médio e o trecho mais forte.
func _stop(file: String) -> Dictionary:
	_recorder.set_recording_active(false)
	var rec := _recorder.get_recording()
	if rec == null or rec.data.is_empty():
		return {peak = 0.0, loud = -99.0, hit = -99.0}
	rec.save_to_wav(out_dir.path_join(file + ".wav"))
	var data := rec.data
	var peak := 0
	var sum := 0.0
	var best := 0.0
	var part := 0.0
	var count := data.size() / 2
	for i in count:
		var v := data.decode_s16(i * 2)
		peak = maxi(peak, absi(v))
		var p := (v / 32768.0) ** 2
		sum += p
		part += p
		if i % 9600 == 9599:
			best = maxf(best, part / 9600.0)
			part = 0.0
	return {peak = peak / 32768.0, loud = 10.0 * log(maxf(sum / count, 1e-10)) / log(10.0), hit = 10.0 * log(maxf(best, 1e-10)) / log(10.0)}


## Só estas classes e estas terceiras estrelas, com as duas de antes delas.
func _only(classes: Array, ends: Array) -> void:
	var caster := player.caster
	caster.set_elements(classes)
	for id: StringName in ends:
		var star: Dictionary = Constellations.ends[id]
		caster.sky.light(star.owner, star.skill, star.path)
	caster.refresh()
	_clear_dummies()


## Espera a tela da árvore chegar ao céu novo.
func _travel() -> void:
	await _wait(0.1)
	while main.element_tree.is_moving():
		await process_frame


func _clear_dummies() -> void:
	for d: Node3D in get_nodes_in_group(Combat.GROUP):
		Combat.status(d).clear()


func _hold(action: StringName, time: float) -> void:
	await process_frame  # o timer volta depois do _process: o toque se perderia
	Input.action_press(action)
	await _wait(time)
	Input.action_release(action)


func _shot(file: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(file))


func _wait(time: float) -> void:
	await create_timer(time).timeout


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["OK    " if ok else "FALHOU", what])
	if not ok:
		_fails += 1
