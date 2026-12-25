extends SceneTree
## Grava uma demonstração dos elementos direto do jogo, com o nome de cada
## golpe na imagem. Precisa de janela e de quadros fixos:
##   godot --path . --fixed-fps 30 --script res://tools/elements_gif.gd -- <quadros.raw> <raio|fogo|gelo|fusoes>
##   node tools/make_gif.js <quadros.raw> docs/imagens/elemento_X.gif 2 10

const CUT := Vector2i(270, 170)        # recorte, em pixels do jogo
const EVERY := 3                       # 1 quadro gravado a cada 3 (10 por segundo)
const TARGET := Vector3(4.0, 0.0, -2.4)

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
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_outline_color", Color("120a1a"))
	caption.add_theme_constant_override("outline_size", 4)
	ScreenFx.current.add_child(caption)

	if args[1] == "fusoes":
		for id: StringName in Elements.FUSIONS:
			await _fusion(id)
	else:
		await _pure(StringName(args[1]))

	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_32(CUT.x)
	file.store_32(CUT.y)
	file.store_32(count)
	file.store_buffer(raw)
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(InputSetup.save_path))
	print("salvo ", args[0], " quadros ", count)
	quit(0)


func _pure(element: StringName) -> void:
	_say(Elements.TITLES[element] + " (puro)", element)
	caster.set_elements([element])
	await _record(1.0)
	var nodes: Array = Elements.NODES[element]
	player.aim_target_override = Vector3(2.5, 0.0, -2.5)
	_say("Ataque: " + nodes[6].name, element)
	Input.action_press(&"attack")
	await _record(1.6)
	Input.action_release(&"attack")
	await _record(0.4)
	for step: Array in [[&"q", "Q", 2, 1.5], [&"e", "E", 5, 2.6], [&"r", "R", 7, 3.8]]:
		_clear()
		player.aim_target_override = TARGET
		_say("%s: %s" % [step[1], nodes[step[2]].name], element)
		caster.try_cast(step[0])
		await _record(step[3])
	_clear()
	_say("Dash: " + nodes[3].name, element)
	player.global_position = Vector3(0.0, 0.0, -2.4)
	await _frames(8)
	Input.action_press(&"move_right")
	await _frames(2)
	Input.action_press(&"dash")
	await _record(0.25)
	Input.action_release(&"dash")
	Input.action_release(&"move_right")
	await _record(1.2)


func _fusion(id: StringName) -> void:
	var data: Dictionary = Elements.FUSIONS[id]
	_clear()
	caster.set_elements([])
	_say("%s: %s + %s" % [Elements.TITLES[id], Elements.NAMES[data.elements[0]],
			Elements.NAMES[data.elements[1]]], id)
	caster.set_elements(data.elements)
	await _record(1.0)
	_say("Dois cajados + " + data.reaction.name, id)
	player.aim_target_override = Vector3(2.5, 0.0, -2.5)
	Input.action_press(&"attack")
	await _record(2.2)
	Input.action_release(&"attack")
	await _record(0.4)
	_clear()
	player.aim_target_override = TARGET
	_say("R: " + data.skill.name, id)
	caster.try_cast(&"r")
	await _record(3.8)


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
