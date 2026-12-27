extends Node
## O som do mago parado: cada um dos sete tem o seu (a chama do Fogo Verdadeiro, a
## fogueira do Piromante...). Parado ele aparece; andando, fica por baixo dos
## passos. Trocou de elemento, um som entra enquanto o outro sai.

const Sfx := preload("res://systems/audio/sfx.gd")
const Bank := preload("res://systems/audio/sound_bank.gd")

## Quanto abaixa andando, em dB.
const WALKING := 9.0
const FADE := 0.7

var player: Player

var _voices: Array[AudioStreamPlayer] = []
var _kind := &""
var _rest := 0.0  # 0 andando, 1 parado


func _ready() -> void:
	name = "MageAudio"


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if player.model.kind != _kind:
		_kind = player.model.kind
		_enter()
	var still := player.velocity.length() < 0.4 and not player.is_dashing()
	_rest = move_toward(_rest, 1.0 if still else 0.0, delta * (0.9 if still else 3.0))
	for v: AudioStreamPlayer in _voices.duplicate():
		var id: StringName = v.get_meta("id")
		var on := v == _voices[-1] and id == StringName("parado/" + _kind)
		var fade: float = move_toward(v.get_meta("fade"), 1.0 if on else 0.0, delta / FADE)
		v.set_meta("fade", fade)
		v.volume_db = float(Bank.of(id).db) - WALKING * (1.0 - _rest) + linear_to_db(maxf(fade, 0.0001))
		if not on and fade <= 0.0:
			_voices.erase(v)
			v.queue_free()


func _enter() -> void:
	var id := StringName("parado/" + _kind)
	var stream: AudioStream = Sfx.current.take_loop(id)
	if stream == null:
		return
	var v := AudioStreamPlayer.new()
	v.stream = stream
	v.bus = Bank.of(id).bus
	v.volume_db = -80.0
	v.set_meta("id", id)
	v.set_meta("fade", 0.0)
	add_child(v)
	v.play()
	_voices.append(v)
