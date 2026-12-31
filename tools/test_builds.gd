extends SceneTree
## Mede cada habilidade no treino do jogo de verdade, nos 3 bonecos juntos e no boneco sozinho
## (precisa de janela):
##   godot --fixed-fps 30 --disable-vsync --path . --script res://tools/test_builds.gd -- \
##       <saida.csv> <pasta das fotos ou -> <classe> [classe...] [passivas]
## Com `passivas`, mede só a habilidade cheia com o 6º ramo, com a árvore de passivas (a da
## fonte) toda ligada; a linha sai como "q+marca+passivas".
## Classes: raio fogo gelo plasma vapor tormenta. Cada uma é independente: dá para rodar várias
## ao mesmo tempo.
##
## Cada habilidade é medida sozinha, sem estrela, cheia (12) e cheia junto com a marca ou reação
## cheia (24):
##  - ataque e marca: ataca sem parar; depois de ATTACK_WARM segundos conta ATTACK_TIME
##  - Q, E e R: usa CASTS vezes, assim que volta. Conta todo o dano dessas vezes e divide pelo
##    tempo que elas levaram para voltar
##  - dash: o mesmo com DASHES dashes passando pelo boneco
## A marca não é um golpe: sozinha, é medida com o ataque sem estrela.
## As estrelas de chance começam sempre no mesmo ponto: sorteado, o resultado mudava até 40%
## de uma vez para a outra.
##
## Cada linha da saída: classe;habilidade;estrelas;alvo;dano;segundos;usos;dano por segundo

const Constellations := preload("res://systems/elements/constellations.gd")
const SKILLS: Array[String] = ["ataque", "q", "e", "r", "dash", "marca"]
const ATTACK_WARM := 3.0
const ATTACK_TIME := 40.0
const CASTS := {"q": 10, "e": 8, "r": 6}
const DASHES := 20
## Os contadores das chances (Combat.lucky).
const LUCK: Array[StringName] = [&"ataque", &"dash", &"q", &"e", &"r", &"fogo", &"gelo", &"raio", &"choque", &"reacao"]
## A que distância do boneco (o do meio, no grupo) o mago fica.
const STAND := 2.2

var main: Node
var world: Node3D
var player: Player
var caster: ElementCaster
var one: TrainingDummy
var trio: Array = []
var homes := {}
var calm: Array = []
var lines := PackedStringArray()
var clock := 0.0
var shots := "-"
var passives := false
var shot_name := ""
var shot_at := 0.0
var problems := PackedStringArray()


class ErrorList extends Logger:
	var list := PackedStringArray()
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool,
			type: int, _traces: Array[ScriptBacktrace]) -> void:
		var what := rationale if rationale != "" else code
		if type != ERROR_TYPE_WARNING:
			_lock.lock()
			list.append("%s (%s:%d, %s)" % [what, file, line, function])
			_lock.unlock()


var errors := ErrorList.new()


func _initialize() -> void:
	OS.add_logger(errors)
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	shots = args[1]
	await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(1.0)
	world = main.get_node("PixelView/WorldViewport/World")
	player = world.get_node("Player")
	caster = player.caster
	one = world.get_node("TrainingDummy")
	trio = ["TrainingDummy2", "TrainingDummy3", "TrainingDummy4"].map(func(n: String) -> Node: return world.get_node(n))
	for d: TrainingDummy in trio + [one]:
		homes[d] = d.global_position
	calm = world.get_children()
	var tests: Array = []  # [habilidades com estrela ("q+marca"), quantas estrelas]
	for skill in SKILLS:
		if skill != "marca":
			tests.append_array([[skill, 0], [skill, 12], [skill + "+marca", 24]])
	tests.append(["marca", 12])
	passives = args.has("passivas")
	if passives:
		tests = tests.filter(func(t: Array) -> bool: return t[1] == 24)
	for owner: String in args.slice(2):
		if owner == "passivas":
			continue
		for test: Array in tests:
			for target: String in ["um", "tres"]:
				await _measure(StringName(owner), test[0], test[1], target)
		print(owner, " pronto")
		_save_csv(args[0])
	for e in errors.list:
		problems.append("erro de script: " + e)
	_save_csv(args[0])
	print("RESULTADO: ", "sem erros" if problems.is_empty() else "\n".join(problems.slice(0, 20)))
	quit(0 if problems.is_empty() else 1)


func _save_csv(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


## Um teste: mundo limpo, estrelas acesas na árvore e a habilidade usada sozinha.
func _measure(owner: StringName, skill: String, stars: int, target: String) -> void:
	await _clean()
	var targets: Array = [one] if target == "um" else trio
	for d: TrainingDummy in homes:
		if not d in targets:
			d.global_position = homes[d] + Vector3(300, 0, 0)  # fora do alcance de tudo
	var aim: Vector3 = homes[one] if target == "um" else homes[trio[1]]

	caster.set_elements(Elements.FUSIONS.get(owner, [owner]))
	var parts := skill.split("+")  # a primeira é a habilidade usada
	if stars > 0:
		# o mesmo que clicar na última estrela de cada um dos 4 caminhos
		for part in parts:
			for path in 4:
				caster.sky.press(owner, StringName(part), path, Constellations.STEPS - 1)
		if caster.sky.count() != stars:
			problems.append("%s %s: %d estrelas acesas em vez de %d" % [owner, skill, caster.sky.count(), stars])
	if passives:
		_all_passives()
	seed(7)
	for what in LUCK:
		Combat._luck[what] = 0.5
	caster.refresh()
	player._cooldown_left = 0.0
	player._dashes = 1
	player._attack_cd = 0.0
	player._shots = 0  # o Quinto Tiro conta do zero
	player.global_position = aim + Vector3(0, 0, STAND)
	player.aim_target_override = aim
	(world.get_node("PixelCamera") as PixelCamera).snap_to_target()
	await _wait(0.2)
	shot_name = "%s_%s" % [owner, skill] if stars > 0 and target == "tres" else ""

	var out: Array
	match parts[0]:
		"ataque", "marca": out = await _attack(targets)
		"dash": out = await _dash(targets, aim)
		_: out = await _cast(targets, StringName(parts[0]), CASTS[parts[0]])
	var dps: float = out[0] / out[1]
	lines.append("%s;%s;%d;%s;%d;%.2f;%d;%.1f" % [owner, skill + ("+passivas" if passives else ""), stars, target, out[0], out[1], out[2], dps])
	if out[0] <= 0:
		problems.append("%s %s %d★ %s: nenhum dano" % [owner, skill, stars, target])


## Todo nó que já existe, no nível máximo (os "em breve" ficam de fora).
func _all_passives() -> void:
	var talents := player.talents
	var ready := 0
	for id: StringName in talents.NODES:
		if talents.is_ready(id):
			ready += 1
			for i in talents.NODES[id].max:
				talents.press(id)
	if talents.count() != ready:
		problems.append("passivas: %d de %d ligadas" % [talents.count(), ready])


func _clean() -> void:
	Input.action_release(&"attack")
	player.talents.clear()
	await _wait(1.0)  # o que ainda ia sair de novo sai aqui
	caster.set_elements([])
	for i in 2:
		for c in world.get_children():
			if not c in calm:
				c.queue_free()
		await _wait(0.3)
	for d: TrainingDummy in homes:
		Combat.status(d).clear()
		d._slide = Vector3.ZERO
		d._shift = Vector3.ZERO
		d.global_position = homes[d]


func _damage(targets: Array) -> int:
	var sum := 0
	for d: TrainingDummy in targets:
		sum += d.total_damage
	return sum


func _attack(targets: Array) -> Array:
	Input.action_press(&"attack")
	shot_at = clock + ATTACK_WARM + 1.0
	await _wait(ATTACK_WARM)
	var before := _damage(targets)
	var began := clock
	await _wait(ATTACK_TIME)
	var out := [_damage(targets) - before, clock - began, 1]
	Input.action_release(&"attack")
	return out


func _cast(targets: Array, slot: StringName, times: int) -> Array:
	var before := _damage(targets)
	var id := caster.skill_id(slot)
	var began := 0.0
	for i in times:
		while caster.cooldown_left(id) > 0.0 or not caster.has_mana(slot):
			await _frame()
		seed(1000 + i)  # o que cai ao acaso cai igual em toda medida
		if not caster.try_cast(slot):
			problems.append("%s não saiu" % id)
		if i == 0:
			began = clock
			shot_at = clock + 0.55
	while caster.cooldown_left(id) > 0.0:
		await _frame()
	var cycle := clock - began
	await _settle(targets)
	return [_damage(targets) - before, cycle, times]


func _dash(targets: Array, aim: Vector3) -> Array:
	var before := _damage(targets)
	var began := 0.0
	for i in DASHES:
		while not player.is_dash_ready():
			await _frame()
		if i == 0:
			began = clock
			shot_at = clock + 0.3
		var way := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * 2.39996)
		player.global_position = aim - way * 1.6 + way.cross(Vector3.UP) * 0.15
		seed(2000 + i)
		player._start_dash(Vector2(way.x, way.z))
		while player.is_dashing():
			await _frame()
	# com Dash Duplo, a conta só fecha quando os dois voltam
	while player._dashes < player.talents.max_dashes():
		await _frame()
	var cycle := clock - began
	await _settle(targets)
	return [_damage(targets) - before, cycle, DASHES]


## Espera o que ficou no chão (lava, queimadura, esfera) acabar de ferir.
func _settle(targets: Array) -> void:
	var last := _damage(targets)
	var quiet := 0.0
	var waited := 0.0
	while quiet < 2.0 and waited < 14.0:
		var before := clock
		await _frame()
		quiet += clock - before
		waited += clock - before
		if _damage(targets) != last:
			last = _damage(targets)
			quiet = 0.0


func _wait(seconds: float) -> void:
	var end := clock + seconds
	while clock < end:
		await _frame()


func _frame() -> void:
	await process_frame
	clock += root.get_process_delta_time()
	if shot_name != "" and shot_at > 0.0 and clock >= shot_at:
		shot_at = 0.0
		if shots != "-":
			var file := shots.path_join(shot_name + ".png")
			shot_name = ""
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(file)
