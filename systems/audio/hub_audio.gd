extends Node
## O som de cada lugar do lobby: o fundo da sala em que o mago está (um some
## enquanto o outro entra), o eco dela, os barulhinhos soltos e o que soa num
## lugar certo (tochas, lava, fonte, chamas).
##
## Os fundos continuam na pausa, abafados.

const Sfx := preload("res://systems/audio/sfx.gd")
const Bank := preload("res://systems/audio/sound_bank.gd")

const HALL := &"salao"
## Quantos blocos o som de uma sala leva para entrar por inteiro.
const EDGE := 2.6

## Cada lugar: caixa ou elipse (x, z), o eco dele e os detalhes soltos:
## [som, espera mínima, espera máxima].
const PLACES := {
	&"nascente": {center = Vector2(8.6, 4.9), size = Vector2(6.6, 5.8), wet = 0.07, room = 0.6,
			details = [[&"detalhe/sino_azul", 3.0, 8.0], [&"detalhe/runa", 7.0, 15.0]]},
	&"forja": {center = Vector2(-10.4, -9.4), size = Vector2(6.6, 5.7), wet = 0.05, room = 0.45,
			details = [[&"detalhe/bolha", 1.2, 4.0], [&"detalhe/escape", 6.0, 14.0], [&"detalhe/corrente", 9.0, 20.0]]},
	&"portao": {center = Vector2(0, -11.6), size = Vector2(5.2, 4.2), wet = 0.09, room = 0.75,
			details = [[&"detalhe/sussurro", 7.0, 16.0], [&"detalhe/pedrinha", 8.0, 18.0]]},
	&"capela": {center = Vector2(10.4, -13.6), size = Vector2(6.8, 6.4), wet = 0.13, room = 0.9,
			details = [[&"detalhe/sino_ouro", 3.5, 9.0], [&"detalhe/folhas", 5.0, 12.0]]},
	&"tralhas": {center = Vector2(25.5, -3.5), size = Vector2(7.2, 7.4), wet = 0.03, room = 0.3,
			details = [[&"detalhe/madeira", 4.0, 10.0], [&"detalhe/tralha", 6.0, 15.0], [&"detalhe/moedas", 10.0, 24.0]]},
	&"corredor": {center = Vector2(-18.5, 1.0), size = Vector2(5.4, 3.0), box = true, wet = 0.11, room = 0.7,
			details = [[&"detalhe/gota", 2.0, 6.0], [&"detalhe/vento", 7.0, 15.0]]},
	&"calabouco": {center = Vector2(-28.4, 1.0), size = Vector2(7.2, 6.8), wet = 0.14, room = 0.85,
			details = [[&"detalhe/corrente", 5.0, 13.0], [&"detalhe/ossos", 7.0, 16.0], [&"detalhe/lamento", 12.0, 26.0],
				[&"detalhe/sussurro", 8.0, 18.0], [&"detalhe/gota", 4.0, 10.0]]},
	&"treino": {center = Vector2(-10.5, 16.9), size = Vector2(11.4, 5.7), box = true, wet = 0.03, room = 0.35,
			details = [[&"detalhe/placa", 4.0, 11.0], [&"detalhe/tabua", 5.0, 13.0], [&"detalhe/vento", 6.0, 14.0]]},
}
const HALL_WET := 0.08
const HALL_ROOM := 0.7
const HALL_DETAILS := [[&"detalhe/gota", 5.0, 13.0], [&"detalhe/pedrinha", 9.0, 22.0], [&"detalhe/vento", 12.0, 26.0]]

## O que soa num lugar certo: [som, pontos].
const SPOTS := [
	[&"mundo/braseiro", [Vector3(-4.6, 1, -7.6), Vector3(4.6, 1, -7.6), Vector3(-10.6, 1, 4), Vector3(-5.6, 1, 5.9),
			Vector3(2, 1, 6.6), Vector3(11, 1, -2.8), Vector3(-12.4, 1, -13.75)]],
	[&"mundo/lava", [Vector3(-8.1, 1, -13.1)]],
	[&"mundo/fonte", [Vector3(0, 1, -2.6)]],
	[&"mundo/chama_fria", [Vector3(-3.3, 1.5, -12.8), Vector3(3.3, 1.5, -12.8), Vector3(-20.6, 1.5, -0.7),
			Vector3(-17.1, 1.5, -0.7), Vector3(-15, 1.6, -1.2), Vector3(-15, 1.6, 3.2)]],
]

var player: Node3D
var world: Node3D
## Lugar em que o mago está (para os testes).
var place := HALL

var _beds := {}      # lugar -> player
var _loud := {}      # lugar -> 0 a 1
var _waits := {}     # som solto -> segundos até o próximo


func _ready() -> void:
	name = "HubAudio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: StringName in [HALL] + PLACES.keys():
		var bed := AudioStreamPlayer.new()
		bed.name = String(id)
		bed.bus = Sfx.AMBIENCE
		bed.volume_db = -80.0
		bed.stream = Sfx.current.take_loop(StringName("ambiente/" + id))
		add_child(bed)
		_beds[id] = bed
		_loud[id] = 0.0
	for group: Array in SPOTS:
		for at: Vector3 in group[1]:
			var mark := Node3D.new()
			world.add_child(mark)
			mark.position = at
			Sfx.loop(group[0], mark)


## Quanto o mago está dentro de um lugar: 0 fora, 1 bem dentro.
func depth(id: StringName, at: Vector3) -> float:
	var p: Dictionary = PLACES[id]
	var d := (Vector2(at.x, at.z) - (p.center as Vector2)).abs()
	var size: Vector2 = p.size
	if p.get("box", false):
		return clampf(minf(size.x - d.x, size.y - d.y) / EDGE, 0.0, 1.0)
	var r := (d / size).length()
	return clampf((1.0 - r) * minf(size.x, size.y) / EDGE, 0.0, 1.0)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var at := player.global_position
	var left := 1.0
	var want := {}
	place = HALL
	var best := 0.5
	for id: StringName in PLACES:
		want[id] = depth(id, at)
		if want[id] >= best:
			best = want[id]
			place = id
		left = minf(left, 1.0 - want[id])
	want[HALL] = left

	var total := 0.0
	for id: StringName in want:
		total += want[id]
	for id: StringName in want:
		var bed: AudioStreamPlayer = _beds[id]
		if bed.stream == null:
			continue
		_loud[id] = move_toward(_loud[id], want[id] / total, delta * 0.8)
		var on: bool = _loud[id] > 0.001
		if on:
			# raiz: no meio da troca os dois juntos têm o mesmo volume
			bed.volume_db = float(Bank.of(StringName("ambiente/" + id)).db) + linear_to_db(sqrt(_loud[id]))
		if on and not bed.playing:
			bed.play(randf() * bed.stream.get_length())
		elif not on and bed.playing:
			bed.stop()

	if get_tree().paused:
		return
	var details: Array = HALL_DETAILS
	if place == HALL:
		Sfx.set_room(HALL_WET, HALL_ROOM)
	else:
		Sfx.set_room(PLACES[place].wet, PLACES[place].room)
		details = PLACES[place].details
	for d: Array in details:
		if not _waits.has(d[0]):
			_waits[d[0]] = randf_range(d[1] * 0.4, d[2])
		_waits[d[0]] -= delta
		if _waits[d[0]] <= 0.0:
			_waits[d[0]] = randf_range(d[1], d[2])
			Sfx.at(d[0], _somewhere(at))


## Um canto qualquer em volta do mago, sem sair do lugar em que ele está.
func _somewhere(at: Vector3) -> Vector3:
	var out := at + Vector3(randf_range(-7.0, 7.0), 1.5, randf_range(-5.0, 3.0))
	if place != HALL:
		var c: Vector2 = PLACES[place].center
		var s: Vector2 = PLACES[place].size
		out.x = clampf(out.x, c.x - s.x, c.x + s.x)
		out.z = clampf(out.z, c.y - s.y, c.y + s.y)
	return out
