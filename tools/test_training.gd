extends SceneTree
## Teste do treino, no jogo de verdade (precisa de janela):
##   godot --path . --script res://tools/test_training.gd -- [pasta das fotos]
## Confere: a conta de DPS e dano total, a luta que acaba e recomeça, os números de dano que
## se somam e nunca se sobrepõem, as plaquinhas e a portinha de saloon.

const DummyMeter := preload("res://systems/ui/dummy_meter.gd")
const Constellations := preload("res://systems/elements/constellations.gd")

var _fails := 0
var _dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else ""
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await create_timer(1.0).timeout
	var world: Node3D = main.get_node("PixelView/WorldViewport/World")
	var player: Player = world.get_node("Player")
	var one: TrainingDummy = world.get_node("TrainingDummy")
	var trio: Array = ["TrainingDummy2", "TrainingDummy3", "TrainingDummy4"].map(func(n: String) -> Node: return world.get_node(n))
	for d: Node3D in trio:
		_check(Combat.flat_distance(d.global_position, one.global_position) > 4.5, "%s: longe do que fica só" % d.name)
		_check(Combat.flat_distance(d.global_position, trio[1].global_position) < 3.0, "%s: junto dos outros dois" % d.name)

	# a portinha: abre para o lado em que se anda, balança e para
	var door: Node3D = world.get_node("PortinhaTreino")
	player.global_position = Vector3(-2.5, 0, 7.6)
	(world.get_node("PixelCamera") as PixelCamera).snap_to_target()
	await create_timer(0.4).timeout
	_check(absf(door.swing) < 0.2, "portinha: parada, só o vento mexe (%.2f)" % door.swing)
	Input.action_press(&"move_down")
	var most := 0.0
	var shot := false
	for i in 200:
		await process_frame
		most = maxf(most, door.swing)
		if most > 1.1 and not shot:
			shot = true
			await _save("portinha_abrindo")
		if player.global_position.z > 11.8:
			break
	Input.action_release(&"move_down")
	_check(most > 1.0 and player.global_position.z > 11.5, "portinha: abre para baixo e deixa passar (%.2f)" % most)
	var least := 0.0
	var t := 0.0
	while t < 1.5:
		await process_frame
		t += root.get_process_delta_time()
		least = minf(least, door.swing)
	_check(least < -0.3, "portinha: volta passando do ponto (%.2f)" % least)
	Input.action_press(&"move_up")
	least = 0.0
	for i in 200:
		await process_frame
		least = minf(least, door.swing)
		if player.global_position.z < 8.4:
			break
	Input.action_release(&"move_up")
	_check(least < -1.0, "portinha: na volta abre para cima (%.2f)" % least)

	# a conta: 10 de dano, 5 vezes por segundo, dá 50 de DPS
	player.global_position = Vector3(-14.0, 0, 17.6)
	(world.get_node("PixelCamera") as PixelCamera).snap_to_target()
	await _hits(one, 15, 10, 0.2)
	_check(one.fight_damage == 150, "dano total: %d de 150" % one.fight_damage)
	_check(absf(one.dps() - 50.0) < 5.0, "DPS de 10 a cada 0,2 s: %.1f de 50" % one.dps())
	var kept := one.dps()
	await create_timer(1.5).timeout
	_check(one.dps() == kept and one.is_fighting(), "entre um golpe e outro o DPS não cai")
	await create_timer(2.8).timeout
	_check(not one.is_fighting() and one.fight_damage == 150 and one.dps() == kept, "a luta acaba, e o resultado fica na placa")
	one.take_hit(7, Vector3.RIGHT, one.global_position, Color.WHITE)
	_check(one.fight_damage == 7 and one.total_damage == 157, "o próximo golpe começa outra conta")
	_check(is_equal_approx(one.dps(), 7.0), "um golpe só: DPS igual ao dano (%.1f)" % one.dps())
	_check(DummyMeter.dotted(1234567) == "1.234.567" and DummyMeter.dotted(999) == "999", "milhar com ponto")
	await create_timer(1.2).timeout

	# tempestade: 40 golpes por segundo no mesmo boneco. Tudo que se vê soma certo e nada se cobre
	var before := one.total_damage
	var seen := {}
	var most_numbers := 0
	var closest := 999.0
	t = 0.0
	while t < 2.5:
		one.take_hit(3, Vector3.ZERO, one.global_position, Color("ff8a3a"), true)
		if randf() < 0.3:
			one.take_hit(25, Vector3.RIGHT, one.global_position + Vector3.UP, Color("8ad0ff"))
		await create_timer(0.025).timeout
		t += maxf(0.025, root.get_process_delta_time())
		var numbers := get_nodes_in_group(DamageNumber.GROUP)
		most_numbers = maxi(most_numbers, numbers.size())
		for n: DamageNumber in numbers:
			seen[n.get_instance_id()] = n.amount
			for m: DamageNumber in numbers:
				if m != n:
					closest = minf(closest, absf(PixelView.current.world_to_screen(m.global_position).y - PixelView.current.world_to_screen(n.global_position).y) * 1080.0 / root.size.y)
	var sum := 0
	for id: int in seen:
		sum += seen[id]
	_check(sum == one.total_damage - before, "os números na tela somam o dano todo (%d de %d)" % [sum, one.total_damage - before])
	_check(most_numbers <= 4, "no máximo %d números ao mesmo tempo" % most_numbers)
	_check(closest > 46.0, "nenhum número em cima do outro (%.0f pixels entre eles)" % closest)

	# com magia de verdade, para ver
	for combo: Array in [[&"raio", &"fogo"], [&"fogo", &"gelo"]]:
		player.caster.set_elements(combo)
		player.global_position = Vector3(-10.5, 0, 17.9)
		player.aim_target_override = trio[1].global_position
		(world.get_node("PixelCamera") as PixelCamera).snap_to_target()
		await create_timer(0.5).timeout
		Input.action_press(&"attack")
		for slot: StringName in [&"q", &"e", &"r"]:
			player.mana = player.max_mana
			player.caster.try_cast(slot)
			await create_timer(0.9).timeout
			await _save("dano_%s_%s" % [combo[0], slot])
		Input.action_release(&"attack")
	_check(trio.all(func(d: TrainingDummy) -> bool: return d.fight_damage > 0 and d.dps() > 0.0), "os três do grupo contam cada um o seu")

	# a Jaula puxa os três para o meio: plaquinhas e números se abrem em vez de se cobrir
	var meter: Node = main.get_node("DummyMeter")
	await create_timer(5.0).timeout
	player.caster.set_elements([&"gelo", &"raio"])
	player.caster.sky.press(&"tormenta", &"q", 3, Constellations.STEPS - 1)
	_check(Combat.on(&"tormenta/armadilha"), "jaula: Armadilha Rápida acesa")
	player.caster.refresh()
	player.global_position = trio[1].home() + Vector3(0, 0, 2.2)
	player.aim_target_override = trio[1].home()
	(world.get_node("PixelCamera") as PixelCamera).snap_to_target()
	await create_timer(0.5).timeout
	_check(_covered(meter, trio) == 0 and trio.all(func(d: TrainingDummy) -> bool: return absf(d.tag_shift) < 1.0), "jaula: antes de puxar, cada plaquinha fica no lugar")
	_check(player.caster.try_cast(&"q"), "jaula: saiu")
	await create_timer(0.9).timeout
	var near := 0.0
	for d: TrainingDummy in trio:
		near = maxf(near, Combat.flat_distance(d.global_position, trio[1].global_position))
	_check(near < 1.2, "jaula: puxou os três para o meio (%.1f blocos)" % near)
	_check(meter.boxes.size() >= 3 and _covered(meter, trio) == 0, "jaula: nenhuma plaquinha em cima da outra")
	var columns := {}  # onde os números de cada boneco estão, na tela
	for n: DamageNumber in get_nodes_in_group(DamageNumber.GROUP):
		var dummy := n.target() as TrainingDummy
		if dummy in trio:
			columns[dummy] = PixelView.current.world_to_screen(n.global_position).x + dummy.tag_shift
	var closest_x := 9999.0
	for a: TrainingDummy in columns:
		for b: TrainingDummy in columns:
			if a != b:
				closest_x = minf(closest_x, absf(columns[a] - columns[b]) * 1080.0 / root.size.y)
	_check(columns.size() == 3 and closest_x > 150.0, "jaula: os números de cada um ficam separados (%.0f pixels)" % closest_x)
	await _save("jaula_numeros")
	await create_timer(6.0).timeout
	_check(trio.all(func(d: TrainingDummy) -> bool: return absf(d.tag_shift) < 1.0), "jaula: os bonecos voltam e as plaquinhas também")
	print("RESULTADO: ", "tudo certo" if _fails == 0 else "%d falha(s)" % _fails)
	quit(mini(_fails, 1))


func _hits(d: TrainingDummy, count: int, damage: int, every: float) -> void:
	var clock := 0.0
	var done := 0
	while done < count:
		if clock >= done * every:
			d.take_hit(damage, Vector3.RIGHT, d.global_position, Color.WHITE)
			done += 1
		await process_frame
		clock += root.get_process_delta_time()


## Quantos pares de plaquinhas se cobrem.
func _covered(meter: Node, dummies: Array) -> int:
	var pairs := 0
	for i in dummies.size():
		for j in range(i + 1, dummies.size()):
			if meter.boxes.has(dummies[i]) and meter.boxes.has(dummies[j]) and meter.boxes[dummies[i]].intersects(meter.boxes[dummies[j]]):
				pairs += 1
	return pairs


func _save(file: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(file + ".png"))


func _check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "FALHA  ", what)
	if not ok:
		_fails += 1
