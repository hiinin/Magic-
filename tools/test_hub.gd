extends SceneTree
## Teste do lobby novo, na cena de prévia (precisa de janela):
##   godot --path . --script res://tools/test_hub.gd
## Confere: dá para chegar em cada vendedor, ninguém é atravessado, as placas
## aparecem, o cristal abre, a estátua certa acende e o desempenho.

const Vendor := preload("res://entities/vendors/vendor.gd")
const STEP := 0.4

var _fails := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var main: Node = load("res://systems/map/hub/hub_preview.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(40)
	var world: Node3D = main.get_node("PixelView/WorldViewport/World")
	var player: Player = world.get_node("Player")
	var labels: Node = main.get_node("HubLabels")
	var start := player.global_position

	# 1. o mago nasce livre e alcança todos os cantos a pé
	var free := _walkable(player, start)
	_check(free.size() > 400, "o mago nasce em lugar livre (%d pontos alcançados)" % free.size())
	var vendors: Array[Node3D] = []
	for n in world.get_children():
		if n is Vendor:
			vendors.append(n)
	_check(vendors.size() == 5, "cinco vendedores na cena")
	for v in vendors:
		var best := Vector3.INF
		for p: Vector3 in free.values():
			if p.distance_to(v.global_position) < best.distance_to(v.global_position):
				best = p
		var gap := best.distance_to(v.global_position)
		_check(gap <= v.reach, "%s: dá para chegar (%.1f de %.1f blocos)" % [v.kind, gap, v.reach])
		player.global_position = best
		await _frames(25)
		_check(v.near and labels.shown() == Vendor.INFO[v.kind].name, "%s: a placa certa aparece (%s)" % [v.kind, labels.shown()])

	# 2. corpo a corpo: andar contra a Fonte e contra um vendedor não atravessa
	player.global_position = start
	await _frames(20)
	_check(labels.shown() == "Fonte", "placa da Fonte (%s)" % labels.shown())
	Input.action_press("move_up")
	await create_timer(1.2).timeout
	Input.action_release("move_up")
	var gap := Combat.flat_distance(player.global_position, Vector3(0, 0, -1))
	_check(gap > 2.9, "a Fonte segura o mago (%.2f do centro)" % gap)

	# 3. o Cristal do Mago abre no lobby novo
	player.global_position = Vector3(1.2, 0, 10.8)
	await _frames(10)
	var menu: CanvasLayer = main.crystal_menu
	_check(menu.crystal.near, "o cristal percebe o mago")
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(5)
	_check(menu.visible, "a tecla Interagir abre a escolha das árvores")
	menu.close()
	await _frames(5)
	_check(not paused, "fechar devolve o jogo")

	# 4. a estátua do mago em uso acende
	var circle: Node = world.get_node("MageCircle")
	_check(circle.lit_kind() == &"velho", "sem elemento: Velho Errante aceso")
	for t: Array in [[[&"fogo"], &"fogo"], [[&"gelo", &"raio"], &"tormenta"], [[&"raio", &"fogo"], &"plasma"], [[], &"velho"]]:
		player.model.set_elements(t[0])
		await _frames(3)
		_check(circle.lit_kind() == t[1], "estátua acesa: %s" % t[1])

	# 5. desempenho no meio do mapa
	player.global_position = Vector3(0, 0, 3.4)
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


func _check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "FALHA  ", what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame
