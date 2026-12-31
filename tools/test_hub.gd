extends SceneTree
## Teste do lobby, no jogo de verdade (precisa de janela):
##   godot --path . --script res://tools/test_hub.gd
## Confere: dá para chegar em cada NPC e ele percebe o mago, o mercador abre o
## casaco, a porta do calabouço abre e fecha, nada é atravessado, não há interface de loja, o cristal está escondido, a barra
## (retrato, vida, recarga), o caminho reto da deusa ao mercador, a sala de tralhas tem o meio livre e montes sólidos nas paredes, a capela fica atrás do portão e o desempenho.

const Vendor := preload("res://entities/vendors/vendor.gd")
const HubProps := preload("res://systems/map/hub/hub_props.gd")
const STEP := 0.4

var _fails := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(40)
	var world: Node3D = main.get_node("PixelView/WorldViewport/World")
	var player: Player = world.get_node("Player")
	var start := player.global_position

	# 1. o mago nasce livre e alcança todos os cantos a pé
	var door: Node3D = world.get_node("PortaCalabouco")
	var closed := _walkable(player, start)
	_check(door.openness() == 0.0 and _closest(closed, Vector3(-18, 0, 1)) > 2.0, "porta do calabouço fechada: ninguém passa")
	player.global_position = Vector3(-12.6, 0, 1.0)
	await create_timer(1.0).timeout
	_check(door.openness() == 1.0, "a porta abre quando o mago chega perto")
	var free := _walkable(player, start)
	Input.action_press(&"move_left")
	await create_timer(2.0).timeout
	Input.action_release(&"move_left")
	_check(player.global_position.x < -19.0, "o mago atravessa a porta e o corredor (x %.1f)" % player.global_position.x)
	await create_timer(1.0).timeout
	_check(door.openness() == 0.0, "a porta fecha atrás dele")
	_check(free.size() > 400, "o mago nasce em lugar livre (%d pontos alcançados)" % free.size())
	var vendors: Array[Node3D] = []
	for n in world.get_children():
		if n is Vendor:
			vendors.append(n)
	_check(vendors.size() == 4, "quatro NPCs na cena")
	_check(get_nodes_in_group(Combat.GROUP).size() == 4, "quatro bonecos de treino")
	for d: Node3D in get_nodes_in_group(Combat.GROUP):
		_check(_closest(free, d.global_position) < 1.2, "%s: dá para chegar" % d.name)
	_check(_closest(free, Vector3(0, 0, -11.6)) < 0.8, "dá para chegar no portão")
	var fountain: Node3D = world.get_node("Fonte")
	var around := 0
	for i in 16:
		var side := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
		if _closest(free, fountain.global_position + side * 3.8) < 0.5:
			around += 1
	_check(around == 16, "dá para andar em volta da fonte inteira (%d de 16 lados)" % around)
	_check(_closest(free, fountain.global_position) > 2.8, "ninguém entra na fonte (%.2f)" % _closest(free, fountain.global_position))
	for v in vendors:
		var best := Vector3.INF
		for p: Vector3 in free.values():
			if p.distance_to(v.global_position) < best.distance_to(v.global_position):
				best = p
		var gap := best.distance_to(v.global_position)
		_check(gap <= v.reach, "%s: dá para chegar (%.1f de %.1f blocos)" % [v.kind, gap, v.reach])
		player.global_position = best
		await create_timer(0.8).timeout
		_check(v.near, "%s: percebe o mago" % v.kind)
		if v.kind == &"penhorista":
			_check(v._open > 0.99, "mercador: abre o casaco")
			player.global_position = start
			await create_timer(0.8).timeout
			_check(v._open < 0.01, "mercador: fecha quando o mago sai")
	_check(main.get_children().all(func(n: Node) -> bool: return n.name != "HubLabels"), "nenhuma placa ou interface de loja")

	# da deusa ao mercador, em linha reta, sem parede no caminho
	var from := Vector3(12.0, 0, -8.6)
	var to := Vector3(17.0, 0, -3.4)
	var stuck := 0
	for i in 21:
		if _closest(free, from.lerp(to, i / 20.0)) > 0.35:
			stuck += 1
	_check(stuck == 0, "deusa ao mercador: caminho reto livre (%d de 21 pontos presos)" % stuck)

	# 2. corpo a corpo: correr contra o portão e contra a mesa não atravessa
	for t: Array in [["portão", Vector3(0, 0, -10.6), &"move_up", 2, -12.9], ["fonte", Vector3(0, 0, 1.6), &"move_up", 2, 0.3], ["mesa da Morte", Vector3(-28, 0, 5.4), &"move_up", 2, 2.7]]:
		player.global_position = t[1]
		await _frames(5)
		Input.action_press(t[2])
		await create_timer(1.0).timeout
		Input.action_release(t[2])
		_check(player.global_position.z > float(t[4]), "%s segura o mago (z %.2f)" % [t[0], player.global_position.z])

	# o portão: E abre as folhas e não solta a habilidade; longe dele, E volta a ser magia
	var gate: Node3D = world.get_node("PortaoPartida")
	var caster: ElementCaster = player.caster
	caster.set_elements([&"gelo"])
	var skill := caster.skill_id(&"e")
	player.global_position = Vector3(0, 0, -10.6)
	await _frames(5)
	_check(gate.near and gate.openness() == 0.0, "portão: fechado, com o aviso da tecla")
	await _press(KEY_E)
	_check(not gate.near and gate.openness() > 0.0, "portão: E começa a abrir e o aviso some")
	_check(caster.cooldown_left(skill) == 0.0, "portão: E não solta a habilidade ali")
	await create_timer(1.5).timeout
	_check(gate.openness() == 1.0, "portão: abre inteiro")
	Input.action_press(&"move_up")
	await create_timer(0.8).timeout
	Input.action_release(&"move_up")
	_check(player.global_position.z > -12.9 and current_scene == main, "portão: aberto, ainda segura o mago e nada começa")
	player.global_position = Vector3(0, 0, 3.4)
	await create_timer(1.6).timeout
	_check(gate.openness() == 0.0 and not gate.near, "portão: fecha quando o mago vai embora")
	await _press(KEY_E)
	_check(caster.cooldown_left(skill) > 0.0, "longe do portão, E solta a habilidade")

	# a barra: a de recarga desce, as prontas ficam erguidas, e há ícone para tudo
	await create_timer(0.3).timeout
	_check(main.element_hud._lift[&"e"] == 0.0 and main.element_hud._lift[&"q"] == 1.0, "barra: E em recarga embaixo, Q pronta em cima")
	for combo: Array in [[], [&"fogo"], [&"raio"], [&"gelo"], [&"raio", &"fogo"], [&"fogo", &"gelo"], [&"gelo", &"raio"]]:
		caster.set_elements(combo)
		var look: StringName = &"mana" if combo.is_empty() else (combo[0] if combo.size() == 1 else caster.fusion())
		_check(UiIcons.portrait(look) != null and UiIcons.bar(look) != null and main.element_hud._face.mage.elements == caster.elements,
				"barra: retrato e molduras de %s" % look)
	_check(player.health == player.max_health and main.element_hud._life > 0.99, "barra: vida cheia no começo")
	player.health = 30
	await create_timer(1.0).timeout
	_check(absf(main.element_hud._life - 0.3) < 0.01, "barra: a vida acompanha a do mago (%.2f)" % main.element_hud._life)
	player.health = 999
	_check(player.health == player.max_health, "a vida não passa do máximo")
	var skills: Array = []
	for owner: StringName in Elements.ORDER + Elements.FUSIONS.keys():
		skills.append_array(ElementCaster.SLOTS.map(func(slot: StringName) -> StringName: return Elements.skill_id(owner, slot)))
	for id: StringName in skills + [&"mana", &"fogo", &"raio", &"gelo", &"plasma_ataque", &"vapor_ataque", &"tormenta_ataque"]:
		_check(UiIcons.has_icon(id) and UiIcons.icon(id, true) != null, "ícone de %s" % id)
	# trocar uma das duas teclas não tira a outra, porque o portão divide a E
	var old := InputSetup.save_path
	InputSetup.save_path = "user://teste_portao.cfg"
	var lost := InputSetup.set_binding(&"skill_e", 0, InputSetup.get_binding(&"skill_e", 0))
	_check(lost.is_empty() and InputSetup.event_text(InputSetup.get_binding(&"start_game", 0)) == "E", "atalhos: portão e habilidade dividem a E")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	InputSetup.save_path = old

	# 3. o Cristal do Mago está escondido: não segura, não avisa, não abre
	var crystal: Node3D = world.get_node("TreeCrystal")
	_check(_closest(free, crystal.global_position) < 0.4, "nada invisível no lugar do cristal")
	player.global_position = crystal.global_position
	await _frames(10)
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(5)
	_check(not crystal.visible and not crystal.near and not main.crystal_menu.visible and not paused, "cristal escondido e F não abre nada")

	# 4. a sala de tralhas, os bonecos e a capela
	for x: float in [18.5, 21.0, 23.5, 25.5, 27.5]:
		for z: float in ([-3.2, -2.0] if x < 20.0 else [-3.6, -2.2, -0.8]):  # a passagem é mais estreita
			_check(_closest(free, Vector3(x, 0, z)) < 0.4, "sala de tralhas: meio livre em (%.1f, %.1f)" % [x, z])
	for m: Array in HubProps.Junk.MOUNDS:
		var at: Vector3 = HubProps.JUNK_ROOM + HubProps.Junk.rim(m[0], m[1])
		_check(_closest(free, at) > 0.6, "sala de tralhas: monte sólido na parede, a %d graus" % m[0])
	# a sala é redonda: ninguém passa da curva, a não ser pela entrada
	var leaks := 0
	for p: Vector3 in free.values():
		var q := Vector2(p.x - HubProps.JUNK_ROOM.x, p.z - HubProps.JUNK_ROOM.z) / HubProps.Junk.HALF
		if q.x > -0.6 and p.x < 34.0 and absf(q.y) < 1.3 and q.length() > 1.0:
			leaks += 1
	# o treino: o corredor passa livre pela portinha e ninguém sai pela rocha
	for z: float in [7.0, 8.5, 9.8, 11.0, 12.5]:
		_check(_closest(free, Vector3(-2.5, 0, z)) < 0.4, "treino: corredor livre em z %.1f" % z)
	var ring := HubProps.Yard.outline()
	var out := 0
	for p: Vector3 in free.values():
		if p.z > 11.0 and p.x < 1.5 and not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), ring) and not HubProps.Yard.LANE.has_point(Vector2(p.x, p.z)):
			out += 1
	_check(out == 0, "treino: rocha fechada em volta (%d vazamentos)" % out)
	_check(leaks == 0, "sala de tralhas: parede curva fechada (%d vazamentos)" % leaks)
	var seller: Vector3 = (world.get_node("Penhorista") as Node3D).global_position
	_check(absf(seller.x - HubProps.JUNK_ROOM.x) < 0.5 and seller.z < HubProps.JUNK_ROOM.z, "o mercador fica na sala, de frente para o meio dela")
	for d: Node3D in get_nodes_in_group(Combat.GROUP):
		_check(Geometry2D.is_point_in_polygon(Vector2(d.global_position.x, d.global_position.z), ring), "%s: dentro do treino" % d.name)
	var front: float = HubProps.SANCTUARY.z + HubProps.APSE[0].y
	_check(front < -13.3, "ponta das janelas (z %.1f) atrás do portão (z -13.3)" % front)

	# 5. desempenho no meio do mapa
	player.global_position = Vector3(0, 0, 1.0)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _frames(60)
	var t0 := Time.get_ticks_usec()
	await _frames(300)
	var ms := (Time.get_ticks_usec() - t0) / 300000.0
	_check(ms < 8.0, "quadro médio de %.2f ms (%d desenhos)" % [ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("RESULTADO: ", "tudo certo" if _fails == 0 else "%d falha(s)" % _fails)
	quit(mini(_fails, 1))


## Espalha a cápsula do mago numa malha de pontos a partir de `from`.
func _walkable(player: Player, from: Vector3) -> Dictionary:
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.3
	query.shape = shape
	query.exclude = [player.get_rid()]
	var seen := {}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if seen.has(c):
			continue
		var p := from + Vector3(c.x, 0, c.y) * STEP
		query.transform = Transform3D(Basis(), p + Vector3.UP * 0.7)
		if not space.intersect_shape(query, 1).is_empty():
			continue
		seen[c] = p
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			queue.append(c + d)
	return seen


func _closest(free: Dictionary, at: Vector3) -> float:
	var best := INF
	for p: Vector3 in free.values():
		best = minf(best, p.distance_to(at))
	return best


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)


func _check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "FALHA  ", what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame
