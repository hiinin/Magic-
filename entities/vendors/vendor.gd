@tool
extends StaticBody3D
## Vendedor do lobby: monta o modelo, dá vida a ele parado e percebe quando o
## mago chega perto (`near`). Por enquanto é só o personagem: a loja de cada um
## ainda não existe.

const VendorModels := preload("res://entities/vendors/vendor_models.gd")

## Nome, o que vai oferecer e a fala de quem chega perto.
const INFO := {
	&"penhorista": {name = "O Penhorista", job = "Loja", line = "Tudo tem preço. Até você."},
	&"boticaria": {name = "A Boticária", job = "Poções", line = "Beba. Eu já bebi."},
	&"ferreiro": {name = "O Ferreiro Afundado", job = "Melhorias", line = "Põe na bigorna. Eu não saio daqui mesmo."},
	&"crupie": {name = "O Crupiê", job = "Aposta", line = "A casa sempre sorri."},
	&"escriba": {name = "A Escriba", job = "Grimório e conquistas", line = "Sua morte anterior já está escrita."},
}
## Raio do corpo, para o mago não atravessar.
const BODY := {&"penhorista": 0.7, &"boticaria": 0.5, &"ferreiro": 1.3, &"crupie": 0.45, &"escriba": 0.7}

@export var kind: StringName = &"penhorista":
	set(v):
		kind = v
		if is_inside_tree():
			_build()
## Até onde ele nota o mago, em blocos.
@export var reach := 3.4
@export var player: Node3D

## O mago está perto.
var near := false

var _j := {}
var _rest := {}        # rotação e posição de descanso de cada junta
var _t := 0.0
var _look := 0.0       # quanto a cabeça virou para o mago, em graus
var _spin := 0.0       # tempo da rodada da caça-níquel
var _hits := 0
var _sparks: CPUParticles3D


func _ready() -> void:
	_t = absf(position.x) + absf(position.z) * 0.7
	_build()


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var model := VendorModels.make(kind)
	add_child(model)
	_j = model.get_meta("joints")
	_rest.clear()
	for id: String in _j:
		_rest[id] = [(_j[id] as Node3D).rotation_degrees, (_j[id] as Node3D).position]
	var shape := CylinderShape3D.new()
	shape.radius = BODY[kind]
	shape.height = 2.0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 1.0
	add_child(col)
	if kind == &"escriba":  # a estante do Grimório
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 2.0, 0.6)
		var stand := CollisionShape3D.new()
		stand.shape = box
		stand.position = Vector3(0, 1.0, 1.0)
		add_child(stand)
	if kind == &"ferreiro":
		_sparks = VendorModels.sparkles(self, Vector3(0.8, 1.0, 1.95), Vector3(0.12, 0.02, 0.1), [Color("ffd23a"), Color("ff7a1f")],
				16, 0.09, 0.45, 3.4)
		_sparks.one_shot = true
		_sparks.explosiveness = 1.0
		_sparks.preprocess = 0.0
		_sparks.spread = 70.0
		_sparks.gravity = Vector3(0, -7, 0)
		_sparks.emitting = false
	_animate(0.0)


func _process(delta: float) -> void:
	_t += delta
	var want := 0.0
	near = false
	if is_instance_valid(player):
		var to := to_local(player.global_position)
		near = Vector2(to.x, to.z).length() <= reach
		if near and to.z > -0.3:
			want = clampf(rad_to_deg(atan2(to.x, to.z)), -42.0, 42.0)
	_look = lerpf(_look, want, 1.0 - exp(-5.0 * delta))
	_animate(delta)


## Gira a junta a partir da posição de descanso (graus).
func _turn(id: String, degrees: Vector3) -> void:
	(_j[id] as Node3D).rotation_degrees = _rest[id][0] + degrees


func _shift(id: String, offset: Vector3) -> void:
	(_j[id] as Node3D).position = _rest[id][1] + offset


func _animate(delta: float) -> void:
	var breath := sin(_t * 1.7)
	match kind:
		&"penhorista":
			_turn("body", Vector3(1.2 * breath, 0, 1.6 * sin(_t * 0.8)))
			_turn("head", Vector3(2.0 * breath, _look, 0))
			_turn("coins", Vector3(3.0 * sin(_t * 2.3), 0, 5.0 * sin(_t * 1.9)))
			_turn("lamp", Vector3(6.0 * sin(_t * 1.4), 0, 9.0 * sin(_t * 1.1)))
			_turn("scale", Vector3(0, 0, 7.0 * sin(_t * 1.3)))
			_turn("arm_r", Vector3(3.0 * sin(_t * 1.2) - (9.0 if near else 0.0), 0, 0))
		&"boticaria":
			_turn("body", Vector3(0.8 * breath, 0, 1.2 * sin(_t * 0.9)))
			_turn("head", Vector3(0, _look, 3.0 * sin(_t * 0.7)))
			_shift("soul", Vector3(0.015 * sin(_t * 3.1), 0.02 * sin(_t * 2.3), 0))
			_shift("flask", Vector3(0, 0.025 * breath, 0))
		&"ferreiro":
			# ergue devagar, desce de uma vez
			var beat := fmod(_t, 1.9) / 1.9
			var lift := smoothstep(0.0, 0.62, beat) if beat < 0.72 else 1.0 - smoothstep(0.72, 0.79, beat)
			_turn("arm_r", Vector3(-52.0 * lift, 0, 0))
			_turn("hammer", Vector3(lerpf(80.0, 18.0, lift), 0, lerpf(14.0, 0.0, lift)))
			_turn("body", Vector3(3.0 - 5.0 * lift, 0, 0))
			_shift("body", Vector3(0, 0.03 * breath, 0))
			_turn("head", Vector3(6.0 - 8.0 * lift, _look * 0.6, 0))
			var hits := int((_t + 1.9 * 0.21) / 1.9)
			if hits != _hits:
				_hits = hits
				if _sparks and delta > 0.0:
					_sparks.restart()
		&"crupie":
			_turn("body", Vector3(0, 3.0 * sin(_t * 0.9), 2.0 * sin(_t * 1.8)))
			_turn("head", Vector3(0, _look, 4.0 * sin(_t * 1.8 + 0.6)))
			_turn("arm_fan", Vector3(0, 0, 5.0 * sin(_t * 1.5)))
			_turn("arm_low_l", Vector3(5.0 * sin(_t * 2.6), 0, 0))
			_turn("arm_low_r", Vector3(5.0 * sin(_t * 2.6 + 1.5), 0, 0))
			# moeda para o alto
			var toss := fmod(_t, 1.4) / 1.4
			_shift("coin", Vector3(0, 0.62 * 4.0 * toss * (1.0 - toss) * (1.0 if toss < 1.0 else 0.0), 0))
			_turn("coin", Vector3(720.0 * toss, 0, 0))
			# a cada 5 s puxa a alavanca e os rolos giram, parando um a um
			_spin = fmod(_t, 5.0)
			_turn("lever", Vector3(75.0 * smoothstep(0.0, 0.15, _spin) * (1.0 - smoothstep(0.3, 0.7, _spin)), 0, 0))
			var round_ := int(_t / 5.0)
			for i in 3:
				var stop := 1.5 + i * 0.6
				var before := _face(round_ - 1, i)
				var after := _face(round_, i) + 360.0 * (4.0 + i * 2.0)
				var k := clampf((_spin - 0.2) / (stop - 0.2), 0.0, 1.0)
				_turn("reel_%d" % i, Vector3(lerpf(before, after, 1.0 - pow(1.0 - k, 2.0)), 0, 0))
		&"escriba":
			_turn("body", Vector3(1.0 * breath, 0, 0))
			_turn("pile", Vector3(0, 0, 2.2 * sin(_t * 1.1)))
			_turn("head", Vector3(2.0 * sin(_t * 0.8), _look * 0.7, 0))
			_turn("arm_pen", Vector3(1.6 * sin(_t * 13.0), -9.0 * absf(sin(_t * 0.9)), 0))
			_turn("arm_hold", Vector3(1.5 * breath, 0, 0))


## Face (em graus) em que o rolo `i` para na rodada `n`.
static func _face(n: int, i: int) -> float:
	return 60.0 * float(posmod(n * 7 + i * 5 + n * i * 3, 6))
