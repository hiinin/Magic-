extends Node
## Cena principal: prepara os controles, mostra o mundo pixelado e o menu do
## Esc. Tela cheia: atalho "Tela cheia" (F11 por padrão) ou Alt+Enter.
##
## A cena principal nunca pausa (o menu e a imagem continuam vivos); quem
## pausa é o mundo.

const BasicTree := preload("res://systems/ui/basic_tree.gd")
const CrystalMenu := preload("res://systems/ui/crystal_menu.gd")
const DamageLayer := preload("res://systems/ui/damage_layer.gd")
const DummyMeter := preload("res://systems/ui/dummy_meter.gd")
const Sfx := preload("res://systems/audio/sfx.gd")
const HubAudio := preload("res://systems/audio/hub_audio.gd")
const MageAudio := preload("res://systems/audio/mage_audio.gd")

@onready var world: Node = $PixelView/WorldViewport/World

var pause_menu: PauseMenu
var element_tree: ElementTree
var basic_tree: BasicTree
var crystal_menu: CrystalMenu
var element_hud: ElementHud


func _ready() -> void:
	InputSetup.setup()
	process_mode = Node.PROCESS_MODE_ALWAYS
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	var player: Player = world.get_node("Player")
	_setup_audio(player)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	var screen_fx := ScreenFx.new()
	screen_fx.name = "ScreenFx"
	world.add_child(screen_fx)
	element_hud = ElementHud.new()
	element_hud.name = "ElementHud"
	element_hud.player = player
	add_child(element_hud)
	var numbers := DamageLayer.new()
	numbers.name = "DamageLayer"
	add_child(numbers)
	var meter := DummyMeter.new()
	meter.name = "DummyMeter"
	meter.player = player
	add_child(meter)
	# depois do menu do Esc: assim o Esc com a árvore aberta só fecha a árvore
	element_tree = ElementTree.new()
	element_tree.name = "ElementTree"
	element_tree.player = player
	element_tree.hud = element_hud
	element_tree.goddess = world.get_node("Deusa")
	add_child(element_tree)
	basic_tree = BasicTree.new()
	basic_tree.name = "BasicTree"
	basic_tree.player = player
	basic_tree.hud = element_hud
	basic_tree.fountain = world.get_node("Fonte")
	add_child(basic_tree)
	# o cristal do lobby abre a escolha entre as duas
	crystal_menu = CrystalMenu.new()
	crystal_menu.name = "CrystalMenu"
	crystal_menu.player = player
	crystal_menu.hud = element_hud
	crystal_menu.crystal = world.get_node("TreeCrystal")
	crystal_menu.camera = world.get_node("PixelCamera")
	crystal_menu.element_tree = element_tree
	crystal_menu.basic_tree = basic_tree
	add_child(crystal_menu)
	element_hud.crystal = crystal_menu.crystal
	element_hud.gate = world.get_node("PortaoPartida")
	element_hud.goddess = element_tree.goddess
	element_hud.fountain = basic_tree.fountain


## O som vem antes das telas: elas já nascem com os botões ligados nele.
func _setup_audio(player: Player) -> void:
	var sfx := Sfx.new()
	add_child(sfx)
	sfx.setup(world, player)
	var hub := HubAudio.new()
	hub.world = world
	hub.player = player
	add_child(hub)
	var mage := MageAudio.new()
	mage.player = player
	world.add_child(mage)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	var k := event as InputEventKey
	var alt_enter := k != null and k.pressed and k.physical_keycode == KEY_ENTER and k.alt_pressed
	if event.is_action_pressed(&"toggle_fullscreen") or alt_enter:
		var win := get_window()
		win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
