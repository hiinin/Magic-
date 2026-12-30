extends SceneTree
## Mede a força das classes e das estrelas do céu dos elementos: um mago que joga sozinho
## contra alvos parados, sem tela e bem mais rápido que o relógio. Os números medidos e as
## regras que eles seguem estão em docs/balanceamento.md.
##
## godot --headless --fixed-fps 30 --path . --script res://tools/balance_elements.gd -- \
##     <saida.csv> <segundos> <classe> <cenários> <partes> <build> [build...]
##
##  - classe: fogo, ou raio+fogo para uma fusão
##  - cenários: 1 (um alvo), 6 (um grupo junto) e 20 (espalhados em volta, uns mais perto dos
##    outros), separados por vírgula. O grupo e os espalhados mudam de lugar a cada 15 s: assim
##    nenhuma estrela ganha ou perde por causa de um arranjo
##  - partes: "-" mede o mago inteiro. Cada letra (a, d, m, q, e, r) mede sem aquele golpe, para
##    saber o peso dele: "-admqer" faz as sete medidas
##  - build: "-" sem estrela nenhuma, ou caminhos ligados por ponto. Cada um é uma letra e dois
##    números: a habilidade (a = ataque, d = dash, m = marca ou reação, q, e, r; x e y = a
##    marca do 1º e do 2º elemento da fusão), o caminho (0 cadência, 1 área, 2 dano,
##    3 efeito) e quantas estrelas. "q23.a01" = a Q com o dano completo e uma de cadência no ataque
##
## Cada linha da saída: classe;build;cenário;sem;dano por segundo;% do tempo preso;usos;ms

const Constellations := preload("res://systems/elements/constellations.gd")
const LETTERS := {"a": Elements.ATTACK, "d": Elements.DASH, "m": Elements.MARK, "q": &"q", "e": &"e", "r": &"r"}
## Um jogador não usa o dash assim que ele volta: espera mais esta parte da recarga.
const DASH_LAZY := 0.7
const MOVE_EVERY := 15.0

var world: Node3D
var player: Player
var dummies: Array[Dummy] = []
var clock := 0.0
var running := false
var resting := false
var without := "-"
var center := Vector3.ZERO
var casts := {}
var held := 0.0
var dashes := 0
var dash_wait := 0.0
var radial := false
var dice := RandomNumberGenerator.new()


## Alvo sem desenho nenhum: só soma o que levou.
class Dummy extends StaticBody3D:
	var damage := 0

	func _ready() -> void:
		add_to_group(Combat.GROUP)
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.3
		shape.height = 1.4
		col.shape = shape
		col.position = Vector3(0, 0.7, 0)
		add_child(col)

	func take_hit(amount: int, _dir: Vector3, _point: Vector3, _color := Color.WHITE, _soft := false) -> void:
		damage += amount


## O que é só desenho não muda conta nenhuma e custa quase metade do tempo: estas funções
## voltam logo na primeira linha (só dentro desta medida, o jogo não muda).
const DRAWING := [
	["lightning_arc.gd", "func _draw_arc() -> void:\n", ""],
	["element_fx.gd", "static func shards(parent: Node, pos: Vector3, col: Color, amount := 12, speed := 4.5) -> void:\n", ""],
	["element_fx.gd", "static func scar(parent: Node, pos: Vector3, radius: float, element: StringName, time := 0.0) -> void:\n", ""],
	["element_fx.gd", "static func shockwave(parent: Node, pos: Vector3, radius: float, element: StringName,\n\t\ttime := 0.35, width := 0.16) -> void:\n", ""],
	["sheet_fx.gd", "\t_mat.shader = SHADER\n", "\t_mat.set_shader_parameter(\"cell\", Vector2.ONE)\n"],
]


func _initialize() -> void:
	for cut: Array in DRAWING:
		var code: GDScript = load("res://systems/fx/" + cut[0])
		if not code.source_code.contains(cut[1]):
			push_warning("%s mudou: a medida vai ficar mais lenta" % cut[0])
		code.source_code = code.source_code.replace(cut[1], cut[1] + cut[2] + "\treturn\n")
		code.reload()
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var secs := args[1].to_float()
	var list: Array = Array(args[2].split("+")).map(func(id: String) -> StringName: return StringName(id))
	InputSetup.setup()
	world = Node3D.new()
	root.add_child(world)
	current_scene = world
	# o que é só desenho sai na hora: a conta é a mesma e roda bem mais rápido
	world.child_entered_tree.connect(func(n: Node) -> void:
		if n is SheetFx or n is LightningArc or n is ArcField:
			n.queue_free())
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 20, 16), Vector3.ZERO)
	cam.make_current()
	player = load("res://entities/player/player.tscn").instantiate()
	player.trail_interval = 10.0
	world.add_child(player)
	await process_frame
	await process_frame
	var lines := PackedStringArray()
	for build: String in args.slice(5):
		for scene: String in args[3].split(","):
			for part: String in args[4].split(""):
				seed(7)
				Combat._luck.clear()
				_place(scene)
				_light(list, build)
				without = part
				if part == "m":
					Combat.burn_power = 0.0
					Combat.freeze_bonus = 0.0
					Combat.shock_bonus = 0.0
					Combat.reaction_power = 0.0
				var began := Time.get_ticks_msec()
				await _play(secs)
				var sum := 0
				for d in dummies:
					sum += d.damage
				lines.append("%s;%s;%s;%s;%.2f;%.1f;%s;%d" % [args[2], build, scene, part if part != "-" else "tudo", sum / secs,
						100.0 * held / secs / dummies.size(), " ".join(casts.keys().map(func(k: String) -> String: return k + str(casts[k]))),
						Time.get_ticks_msec() - began])
				await _clean()
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	quit()


## Liga a classe e as estrelas de uma build.
func _light(list: Array, build: String) -> void:
	var caster := player.caster
	caster.set_elements(list)
	for piece in build.split(".", false):
		if piece == "-":
			continue
		var owner := caster.class_id()
		var letter := piece[0]
		if letter in ["x", "y"]:
			owner = list[["x", "y"].find(letter)]
			letter = "m"
		caster.sky.light(owner, LETTERS[letter], int(piece[1]), int(piece[2]))
	caster.refresh()
	# cada magia começa na metade da recarga: assim o número de usos não depende de quando a
	# medida termina
	for slot: StringName in ElementCaster.SLOTS:
		caster._cooldowns[caster.skill_id(slot)] = caster.cooldown_of(slot) * 0.5
	# e nada da medida anterior sobra: a ordem das builds não muda conta nenhuma
	player.mana = player.max_mana
	player._cooldown_left = 0.0
	dashes = 0
	clock = 0.0
	# Patins de Gelo e Vento Quente só valem em cima do rastro: aí o dash termina no mago
	radial = caster.on(&"gelo/patins") or caster.on(&"vapor/vento")


func _place(scene: String) -> void:
	player.global_position = Vector3.ZERO
	dice.seed = 5
	center = Vector3(3.5 if scene == "6" else 3.0, 0, 0)
	for i in scene.to_int():
		var d := Dummy.new()
		world.add_child(d)
		dummies.append(d)
	_shuffle()


## Um lugar novo para cada alvo, sem um em cima do outro.
func _shuffle() -> void:
	var spots: Array[Vector3] = []
	if dummies.size() <= 6:
		spots.append(center)
	var turn := dice.randf() * TAU
	while spots.size() < dummies.size():
		var p := center + Vector3.RIGHT.rotated(Vector3.UP, turn + spots.size() * 2.39996) * (0.4 + 0.4 * spots.size())
		if dummies.size() > 6:
			p = Vector3.RIGHT.rotated(Vector3.UP, dice.randf() * TAU) * sqrt(dice.randf_range(1.6 * 1.6, 7.0 * 7.0))
		if spots.all(func(other: Vector3) -> bool: return other.distance_to(p) >= 0.7):
			spots.append(p)
	for i in spots.size():
		dummies[i].global_position = spots[i]


func _clean() -> void:
	Input.action_release(&"attack")
	for d in dummies:
		d.queue_free()
	dummies.clear()
	for i in 2:  # o que já estava marcado para sair ainda cria coisas
		for c in world.get_children():
			if c != player and not c is Camera3D:
				c.queue_free()
		await create_timer(0.1).timeout


func _play(secs: float) -> void:
	casts = {}
	held = 0.0
	dash_wait = 0.0
	resting = false
	running = true
	var end := clock + secs
	var move := clock + MOVE_EVERY
	while clock < end:
		await process_frame
		if clock >= move:
			move += MOVE_EVERY
			_shuffle()
	running = false


func _process(delta: float) -> bool:
	if running:
		clock += delta
		_bot(delta)
	return false


## O mago fica no lugar, mira o meio do grupo (ou troca de alvo a cada 1,5 s), usa cada magia
## assim que dá e descansa quando falta mana.
func _bot(delta: float) -> void:
	var caster := player.caster
	var aim := center
	if dummies.size() > 6:
		aim = dummies[int(clock / 1.5) * 7 % dummies.size()].global_position
	player.aim_target_override = aim
	if not player.is_dashing():
		player.global_position = Vector3.ZERO
	for d in dummies:
		if Combat.status(d).is_held():
			held += delta
	var short := false
	for slot: StringName in [&"r", &"e", &"q"]:
		if without == slot or player.is_dashing() or caster.cooldown_left(caster.skill_id(slot)) > 0.0:
			continue
		if not caster.has_mana(slot):
			short = true
		elif not resting and caster.try_cast(slot):
			_count(slot)
	# com o Feixe de Plasma saindo a mana não volta: não adianta parar de atacar
	if short and caster._slow_left <= 0.0:
		resting = true
	if player.mana >= player.max_mana:
		resting = false
	if resting or without == "a":
		Input.action_release(&"attack")
	else:
		Input.action_press(&"attack")
	if player.is_dashing():
		return
	# ninguém larga o Feixe no meio para dar dash
	if without == "d" or not player.is_dash_ready() or caster._slow_left > 0.0:
		dash_wait = 0.0
		return
	dash_wait += delta
	if dash_wait >= player.dash_cooldown * DASH_LAZY:
		dash_wait = 0.0
		_dash(aim)


## O dash de verdade, passando pelo alvo da vez, cada vez de um lado.
func _dash(aim: Vector3) -> void:
	dashes += 1
	var way := Vector3.RIGHT.rotated(Vector3.UP, dashes * 2.39996)
	var from := aim - way * 1.6
	if radial:
		way = -aim.normalized()
		from = aim - way * 0.6
	player.global_position = from + way.cross(Vector3.UP) * 0.15
	player._start_dash(Vector2(way.x, way.z))
	_count("d")


func _count(what: String) -> void:
	casts[what] = casts.get(what, 0) + 1
