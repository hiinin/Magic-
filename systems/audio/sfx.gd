@tool
extends Node
## Quem toca todos os sons do jogo. Uso, de qualquer lugar:
##
##   const Sfx := preload("res://systems/audio/sfx.gd")
##   Sfx.play(&"ui/clica")                      sem lugar: telas e o próprio mago
##   Sfx.at(&"estouro/fogo", ponto)             num ponto do mundo
##   Sfx.loop(&"zona/fogo", no, 3.0)            contínuo, preso a um nó
##   Sfx.hush(0.3)                              o ambiente some (o vácuo antes do golpe)
##
## Os arquivos ficam em audio/<id>_1.wav, _2.wav...: as versões se alternam
## sozinhas. Para trocar um som, basta trocar o arquivo; volume e tom são em
## sound_bank.gd. Som que não existe é ignorado, nunca trava o jogo.
##
## O main.gd cria um só. No editor não há nenhum, e as funções não fazem nada.
##
## Os canais são criados aqui: Efeitos (com o eco do lugar), Ambiente (que se
## abafa no vácuo, na pausa e embaixo das explosões) e Interface.

const Bank := preload("res://systems/audio/sound_bank.gd")

const ROOT := "res://audio"
const EFFECTS := &"Efeitos"
const AMBIENCE := &"Ambiente"
const INTERFACE := &"Interface"
const MASTER := &"Master"

const DEFAULTS := {MASTER: 0.8, EFFECTS: 1.0, AMBIENCE: 1.0, INTERFACE: 1.0}

## Quantas vozes cada tipo tem. Cheio, a mais velha dá o lugar.
const SPOT_VOICES := 32
const FLAT_VOICES := 20
const UI_VOICES := 8
## Altura do ouvido acima do mago: a câmera olha de cima.
const EAR := Vector3(0, 3.5, 0)

static var current: Node
## Volume de cada canal, de 0 a 1, em Configurações > Som.
static var levels := DEFAULTS.duplicate()
## Os testes trocam para não mexer no arquivo do jogador.
static var save_path := "user://som.cfg"
## Para os testes: o que tocou, em ordem, e o que foi pedido e não existe.
static var keep_history := false
static var history: Array[StringName] = []
static var missing := {}

## Quem carrega o ouvido.
var player: Node3D

var _files := {}       # id -> caminhos das versões
var _streams := {}     # caminho -> som carregado
var _queue: Array[String] = []
var _last_take := {}
var _last_time := {}
var _spot: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _ui: Array[AudioStreamPlayer] = []
var _born := {}        # voz -> número de ordem
var _playing := {}     # voz -> id
var _count := 0
var _loops := {}       # id -> contínuos vivos
var _world: Node3D
var _ear: AudioListener3D
var _hush_left := 0.0
var _muffle := 0.0     # 0 livre, 1 abafado
var _soft: AudioEffectLowPassFilter
var _echo: AudioEffectReverb
var _echo_wet := 0.06
var _echo_size := 0.6
var _quiet_until := 0


## Som contínuo: segue um nó, entra e sai suave e se apaga sozinho.
class Loop extends AudioStreamPlayer3D:
	var follow: Node3D
	var offset := Vector3.ZERO
	var left := INF
	var level := -12.0
	var fade_in := 0.15
	var fade_out := 0.35
	var _fade := 0.0
	var _ending := false

	func finish() -> void:
		_ending = true

	func is_ending() -> bool:
		return _ending

	func _process(delta: float) -> void:
		left -= delta
		if left <= fade_out or not is_instance_valid(follow) or not follow.is_inside_tree():
			_ending = true
		else:
			global_position = follow.global_position + offset
		_fade = move_toward(_fade, 0.0 if _ending else 1.0, delta / (fade_out if _ending else fade_in))
		volume_db = level + linear_to_db(maxf(_fade, 0.0001))
		max_db = volume_db
		if _ending and _fade <= 0.0:
			queue_free()


# ---------------------------------------------------------------- uso

## Som sem lugar.
static func play(id: StringName, volume := 0.0, pitch := 1.0) -> void:
	if is_instance_valid(current):
		current._start(id, null, volume, pitch)


## Som num ponto do mundo: quem está longe ou de lado ouve de longe ou de lado.
static func at(id: StringName, pos: Vector3, volume := 0.0, pitch := 1.0) -> void:
	if is_instance_valid(current):
		current._start(id, pos, volume, pitch)


## Som contínuo preso a `follow`. Com `time`, acaba sozinho; sem, acaba quando
## o nó some ou com finish(). Devolve null se não tocou.
static func loop(id: StringName, follow: Node3D, time := INF, offset := Vector3.ZERO, volume := 0.0) -> Loop:
	return current._start_loop(id, follow, time, offset, volume) if is_instance_valid(current) else null


## O ambiente some por um instante: o silêncio antes do golpe.
static func hush(time: float) -> void:
	if is_instance_valid(current):
		current._hush_left = maxf(current._hush_left, time)


## Sons de um botão: passar por cima e clicar.
static func wire(button: BaseButton, click := &"ui/clica") -> void:
	button.mouse_entered.connect(hover)
	button.focus_entered.connect(hover)
	if click != &"":
		button.pressed.connect(play.bind(click))


## Passou por cima. Calado logo depois de abrir uma tela, que já escolhe um botão.
static func hover() -> void:
	if is_instance_valid(current) and Time.get_ticks_msec() >= current._quiet_until:
		play(&"ui/passa")


## Eco do lugar onde o mago está.
static func set_room(wet: float, size: float) -> void:
	if is_instance_valid(current):
		current._echo_wet = wet
		current._echo_size = size


# ---------------------------------------------------------------- volume

static func set_level(bus: StringName, value: float) -> void:
	levels[bus] = clampf(value, 0.0, 1.0)
	if is_instance_valid(current):
		current._apply_levels()


static func save_levels() -> void:
	var file := ConfigFile.new()
	for bus: StringName in levels:
		file.set_value("volume", String(bus), levels[bus])
	file.save(save_path)


static func load_levels() -> void:
	var file := ConfigFile.new()
	if file.load(save_path) != OK:
		return
	for bus: StringName in levels:
		levels[bus] = clampf(float(file.get_value("volume", String(bus), levels[bus])), 0.0, 1.0)


## Toca um exemplo do canal na tela de volume, mesmo com o jogo pausado.
static func sample(bus: StringName) -> void:
	if not is_instance_valid(current):
		return
	if bus == EFFECTS:
		current._start(&"ataque/fogo", null, 0.0, 1.0, true)
	elif bus != AMBIENCE:  # o ambiente já está tocando
		play(&"ui/clica")


## O ouvido acompanha melhor uma curva do que uma reta.
static func _to_db(value: float) -> float:
	return linear_to_db(maxf(value * value, 0.00001))


func _apply_levels() -> void:
	for bus: StringName in [MASTER, EFFECTS, INTERFACE]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), _to_db(levels[bus]))
	for bus: StringName in levels:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), levels[bus] <= 0.0)


# ---------------------------------------------------------------- montagem

## `world` = o mundo (pausa junto com o jogo); `who` = quem carrega o ouvido.
func setup(world: Node3D, who: Node3D) -> void:
	current = self
	name = "Sfx"
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = who
	load_levels()
	_make_buses()
	_scan()
	_world = Node3D.new()
	_world.name = "Sons"
	world.add_child(_world)
	world.get_viewport().audio_listener_enable_3d = true
	_ear = AudioListener3D.new()
	_ear.name = "Ouvido"
	_world.add_child(_ear)
	_ear.make_current()
	for i in SPOT_VOICES:
		var v := AudioStreamPlayer3D.new()
		v.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		v.attenuation_filter_db = -10.0  # longe perde um pouco do agudo
		v.panning_strength = 1.3
		_world.add_child(v)
		_spot.append(v)
	for i in FLAT_VOICES:
		var v := AudioStreamPlayer.new()
		_world.add_child(v)
		_flat.append(v)
	for i in UI_VOICES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_ui.append(v)


func _exit_tree() -> void:
	if current == self:
		current = null


func _make_buses() -> void:
	for bus: StringName in [EFFECTS, AMBIENCE, INTERFACE]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, MASTER)
	for bus: StringName in levels:
		var i := AudioServer.get_bus_index(bus)
		while AudioServer.get_bus_effect_count(i) > 0:
			AudioServer.remove_bus_effect(i, 0)
	_echo = AudioEffectReverb.new()
	_echo.dry = 1.0
	_echo.wet = _echo_wet
	_echo.room_size = _echo_size
	_echo.damping = 0.6
	_echo.hipass = 0.15  # o eco do grave embola tudo
	AudioServer.add_bus_effect(AudioServer.get_bus_index(EFFECTS), _echo)
	var ambience := AudioServer.get_bus_index(AMBIENCE)
	_soft = AudioEffectLowPassFilter.new()
	_soft.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(ambience, _soft)
	# explosão alta empurra o ambiente para baixo, e ele volta devagar
	var push := AudioEffectCompressor.new()
	push.threshold = -20.0
	push.ratio = 5.0
	push.attack_us = 2000.0
	push.release_ms = 420.0
	push.sidechain = EFFECTS
	AudioServer.add_bus_effect(ambience, push)
	# muita coisa junta: segura o pico em vez de rachar
	var guard := AudioEffectHardLimiter.new()
	guard.ceiling_db = -0.6
	guard.release = 0.12
	AudioServer.add_bus_effect(AudioServer.get_bus_index(MASTER), guard)
	_apply_levels()


## Acha os arquivos de audio/ e põe todos na fila para carregar aos poucos.
func _scan() -> void:
	for folder: String in ResourceLoader.list_directory(ROOT):
		if not folder.ends_with("/"):
			continue
		for file: String in ResourceLoader.list_directory(ROOT.path_join(folder)):
			if file.get_extension() != "wav":
				continue
			var file_path := ROOT.path_join(folder).path_join(file)
			if not ResourceLoader.exists(file_path):  # ainda não importado
				continue
			var id := StringName(folder + file.get_basename().rsplit("_", true, 1)[0])
			if not _files.has(id):
				_files[id] = PackedStringArray()
			_files[id].append(file_path)
			_queue.append(file_path)


func has_sound(id: StringName) -> bool:
	return _files.has(id)


func _stream(file_path: String) -> AudioStream:
	if not _streams.has(file_path):
		_streams[file_path] = load(file_path)
	return _streams[file_path]


# ---------------------------------------------------------------- a cada quadro

func _process(delta: float) -> void:
	# carrega um pouco por quadro: o jogo abre sem esperar
	for i in mini(3, _queue.size()):
		_stream(_queue.pop_back())

	if is_instance_valid(player) and player.is_inside_tree():
		_ear.global_transform = Transform3D(Basis.IDENTITY, player.global_position + EAR)

	var paused := get_tree().paused
	if not paused:
		_hush_left = maxf(0.0, _hush_left - delta)
	var hushed := _hush_left > 0.0 and not paused
	_muffle = move_toward(_muffle, 1.0 if hushed else (0.6 if paused else 0.0), delta * (16.0 if hushed else 3.0))
	_soft.cutoff_hz = 20000.0 * pow(0.012, _muffle)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(AMBIENCE), _to_db(levels[AMBIENCE]) - 16.0 * _muffle)
	var k := 1.0 - exp(-3.0 * delta)
	_echo.wet = lerpf(_echo.wet, _echo_wet, k)
	_echo.room_size = lerpf(_echo.room_size, _echo_size, k)


# ---------------------------------------------------------------- tocar

func _start(id: StringName, pos: Variant, volume: float, pitch: float, on_screen := false) -> void:
	if not _files.has(id):
		missing[id] = true
		return
	var spec := Bank.of(id)
	var now := Time.get_ticks_msec()
	if now - int(_last_time.get(id, -100000)) < float(spec.gap) * 1000.0:
		return
	_last_time[id] = now
	if keep_history:
		history.append(id)
	if id == &"ui/abre" or id == &"ui/fecha" or id == &"ui/clica":
		_quiet_until = now + 160
	var pool: Array = _ui if on_screen or spec.bus == INTERFACE else (_flat if pos == null or spec.flat else _spot)
	var voice: Node = _voice(pool, id, spec.poly)
	voice.stream = _take(id)
	voice.bus = spec.bus
	voice.volume_db = spec.db + volume + randf_range(-0.5, 0.5) * spec.sway
	voice.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-1.0, 1.0) * spec.jitter))
	if voice is AudioStreamPlayer3D:
		voice.max_db = voice.volume_db  # de perto não passa do volume dele
		voice.unit_size = spec.near
		voice.max_distance = spec.far
		voice.global_position = pos
	voice.play()
	_count += 1
	_born[voice] = _count
	_playing[voice] = id


func _start_loop(id: StringName, follow: Node3D, time: float, offset: Vector3, volume: float) -> Loop:
	if not _files.has(id):
		missing[id] = true
		return null
	var spec := Bank.of(id)
	var alive: Array = _loops.get(id, []).filter(func(l: Variant) -> bool: return is_instance_valid(l) and not l.is_ending())
	_loops[id] = alive
	# muitos iguais só somam barulho; os que não têm fim (tochas) tocam todos
	if is_finite(time) and alive.size() >= int(spec.poly):
		return null
	if keep_history:
		history.append(id)
	var l := Loop.new()
	l.follow = follow
	l.offset = offset
	l.left = time
	l.level = spec.db + volume
	l.stream = _looped(_take(id))
	l.bus = spec.bus
	l.unit_size = spec.near
	l.max_distance = spec.far
	l.attenuation_filter_db = -10.0
	l.panning_strength = 1.3
	l.volume_db = -80.0
	_world.add_child(l)
	l.global_position = follow.global_position + offset
	l.play(randf() * maxf(0.0, l.stream.get_length() - 0.1))  # cada tocha num ponto diferente
	alive.append(l)
	return l


## Uma das versões do som, nunca a mesma duas vezes seguidas.
func _take(id: StringName) -> AudioStream:
	var list: PackedStringArray = _files[id]
	var i := 0
	if list.size() > 1:
		i = randi() % (list.size() - 1)
		if i >= int(_last_take.get(id, -1)) and _last_take.has(id):
			i += 1
	_last_take[id] = i
	return _stream(list[i])


## Som contínuo já pronto para dar a volta (também usado pelo ambiente).
func take_loop(id: StringName) -> AudioStream:
	return _looped(_take(id)) if _files.has(id) else null


func _looped(stream: AudioStream) -> AudioStream:
	var w := stream as AudioStreamWAV
	if w and w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		w.loop_begin = 0
		w.loop_end = roundi(w.get_length() * w.mix_rate)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream


func _voice(pool: Array, id: StringName, poly: int) -> Node:
	var free: Node = null
	var oldest: Node = pool[0]
	var twin: Node = null
	var twins := 0
	for v: Node in pool:
		if not v.playing and not v.stream_paused:
			free = v
			continue
		if _born.get(v, 0) < _born.get(oldest, 0) or not oldest.playing:
			oldest = v
		if _playing.get(v) == id:
			twins += 1
			if twin == null or _born[v] < _born[twin]:
				twin = v
	if twins >= poly:
		return twin
	return free if free else oldest
