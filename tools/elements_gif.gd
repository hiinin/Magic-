extends SceneTree
## Grava uma demonstração dos elementos direto do jogo, com o nome de cada
## golpe na imagem. Precisa de janela e de quadros fixos:
##   godot --path . --fixed-fps 30 --script res://tools/elements_gif.gd -- <quadros.raw> <raio|fogo|gelo|plasma|vapor|tormenta>
##   node tools/make_gif.js <quadros.raw> docs/imagens/elemento_X.gif 2 10

const Constellations := preload("res://systems/elements/constellations.gd")
const CUT := Vector2i(270, 170)        # recorte, em pixels do jogo
const EVERY := 3                       # 1 quadro gravado a cada 3 (10 por segundo)
const TARGET := Vector3(4.0, 0.0, -2.4)
## Mago na origem e bonecos em volta da mira, onde quer que o mapa os ponha.
const SPOTS := [Vector3(2.5, 0, -2.5), Vector3(4.3, 0, -1.2), Vector3(5.2, 0, -3.2), Vector3(3.6, 0, -4.6), Vector3(6, 0, 0.4), Vector3(1.2, 0, -4.4)]

var main: Node
var view: PixelView
var player: Player
var caster: ElementCaster
var caption: Label
var raw := PackedByteArray()
var count := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	InputSetup.save_path = "user://teste_atalhos.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(45)
	view = main.get_node("PixelView")
	player = view.viewport.get_node("World/Player")
	caster = player.caster
	player.global_position = Vector3.ZERO
	var dummies := get_nodes_in_group(Combat.GROUP)
	while dummies.size() < 6:  # o treino tem quatro; a foto usa seis
		var extra := TrainingDummy.new()
		view.viewport.get_node("World").add_child(extra)
		dummies.append(extra)
	for i in dummies.size():
		dummies[i].global_position = SPOTS[i]
	main.get_node("ElementHud").visible = false
	await _frames(60)  # a câmera chega até ele
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_outline_color", Color("120a1a"))
	caption.add_theme_constant_override("outline_size", 4)
	ScreenFx.current.add_child(caption)

	await _show(StringName(args[1]))

	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_32(CUT.x)
	file.store_32(CUT.y)
	file.store_32(count)
	file.store_buffer(raw)
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	print("salvo ", args[0], " quadros ", count)
	quit(0)


## `id`: um elemento ou uma fusão.
func _show(id: StringName) -> void:
	var list: Array = Elements.FUSIONS.get(id, [id])
	_say("%s (%s)" % [Elements.TITLES[id], " + ".join(list.map(func(e: StringName) -> String: return Elements.NAMES[e]))], id)
	caster.set_elements(list)
	await _record(1.0)
	player.aim_target_override = Vector3(2.5, 0.0, -2.5)
	_say("Ataque: " + caster.attack_name(), id)
	Input.action_press(&"attack")
	await _record(2.0)
	Input.action_release(&"attack")
	await _record(0.5)
	for step: Array in [[&"q", 1.8], [&"e", 2.2], [&"r", 3.6]]:
		_clear()
		player.aim_target_override = TARGET
		_say("%s: %s" % [String(step[0]).to_upper(), Constellations.skill_of(id, step[0]).name], id)
		caster.try_cast(step[0])
		await _record(step[1])
	_clear()
	_say("Dash: " + caster.dash_name(), id)
	player.global_position = Vector3(0.0, 0.0, -2.4)
	await _frames(8)
	Input.action_press(&"move_right")
	await _frames(2)
	Input.action_press(&"dash")
	await _record(0.25)
	Input.action_release(&"dash")
	Input.action_release(&"move_right")
	await _record(1.2)


func _clear() -> void:
	for d: Node3D in get_nodes_in_group(Combat.GROUP):
		Combat.status(d).clear()


func _say(text: String, id: StringName) -> void:
	caption.text = text
	caption.add_theme_color_override("font_color", Elements.color(id, "core"))


func _record(seconds: float) -> void:
	for i in int(seconds * 30.0):
		await process_frame
		if Engine.get_process_frames() % EVERY != 0:
			continue
		var low_size := view.viewport.size
		var corner := low_size / 2 + Vector2i(48, -18) - CUT / 2
		caption.position = Vector2(corner) + Vector2(5, 2)
		await RenderingServer.frame_post_draw
		var shot := view.viewport.get_texture().get_image().get_region(Rect2i(corner, CUT))
		shot.convert(Image.FORMAT_RGB8)
		raw.append_array(shot.get_data())
		count += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame
