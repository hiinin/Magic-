class_name StatusEffects
extends Node3D
## Marcas num alvo (queimando, com frio, congelado, em choque), os efeitos
## visíveis de cada uma e as reações das fusões.

const Sfx := preload("res://systems/audio/sfx.gd")

const BURN_TIME := 3.0
const BURN_TICK := 0.5
const CHILL_TIME := 3.0
const CHILL_TO_FREEZE := 3
const SHOCK_TIME := 3.0
const REACTION_COOLDOWN := 1.2

var burn_stacks := 0
var chill := 0
var frozen := 0.0
var shock := 0.0
var reactions := 0        # quantas reações já aconteceram (para os testes)

var _burn_left := 0.0
var _burn_tick := 0.0
var _chill_left := 0.0
var _reaction_cd := 0.0
var _arc_timer := 0.0
var _flames: Array[SheetFx] = []
var _flame_size := 0      # 0 apagado; cresce com os acúmulos
var _ice: Node3D
var _tinted := false


func apply(element: StringName) -> void:
	match element:
		Elements.FOGO:
			if burn_stacks == 0:
				Sfx.at(&"efeito/pega_fogo", _center())
			burn_stacks = mini(Combat.burn_cap, burn_stacks + 1)
			if _burn_left <= 0.0:
				_burn_tick = BURN_TICK
			_burn_left = BURN_TIME
		Elements.GELO:
			if frozen <= 0.0:
				chill += 1
				_chill_left = CHILL_TIME
				if chill >= CHILL_TO_FREEZE:
					freeze(Combat.freeze_time)
		Elements.RAIO:
			if shock <= 0.0:
				Sfx.at(&"efeito/choque", _center())
			shock = SHOCK_TIME


func freeze(time: float) -> void:
	chill = 0
	frozen = maxf(frozen, time)
	if _ice == null:
		_build_ice()
		Sfx.at(&"efeito/congela", _center())
		StormSpells.spark(_world(), _center(), Elements.GELO)


func thaw(burst := true) -> void:
	frozen = 0.0
	if _ice:
		_ice.queue_free()
		_ice = null
		if burst:
			SheetFx.play(_world(), &"gelo_explosao_p", _target().global_position, {bias = 0.5})
			Sfx.at(&"efeito/descongela", _center())


func clear() -> void:
	burn_stacks = 0
	chill = 0
	shock = 0.0
	_reaction_cd = 0.0
	thaw(false)


## Se o golpe de `element` combina com uma marca que o alvo já tem, estoura
## a reação da fusão ativa.
func try_reaction(element: StringName) -> bool:
	if _reaction_cd > 0.0:
		return false
	var cold := chill > 0 or frozen > 0.0
	match Combat.fusion:
		Elements.VAPOR:
			if (element == Elements.FOGO and cold) or (element == Elements.GELO and burn_stacks > 0):
				_thermal_shock()
				return true
		Elements.PLASMA:
			if (element == Elements.RAIO and burn_stacks > 0) or (element == Elements.FOGO and shock > 0.0):
				_overload()
				return true
		Elements.TORMENTA:
			if (element == Elements.RAIO and cold) or (element == Elements.GELO and shock > 0.0):
				_superconduct()
				return true
	return false


## Vapor: consome fogo e frio numa nuvem que escalda em volta.
func _thermal_shock() -> void:
	_start_reaction()
	burn_stacks = 0
	chill = 0
	thaw(false)
	var pos := _target().global_position
	var radius := 1.6 * Combat.area_mult
	ElementFx.explosion(_world(), pos, radius, Elements.VAPOR)
	Sfx.at(&"efeito/choque_termico", pos)
	_reaction_damage(pos, radius, 35.0, Elements.VAPOR)


## Plasma: consome fogo e choque numa explosão.
func _overload() -> void:
	_start_reaction()
	burn_stacks = 0
	shock = 0.0
	var pos := _target().global_position
	var radius := 2.0 * Combat.area_mult
	ElementFx.explosion(_world(), pos, radius, Elements.PLASMA, false)
	Sfx.at(&"efeito/sobrecarga", pos)
	PixelCamera.shake(2.0, 0.18)
	_reaction_damage(pos, radius, 35.0, Elements.PLASMA)


## Tormenta: arcos saltam do alvo frio para os vizinhos.
func _superconduct() -> void:
	_start_reaction()
	shock = 0.0
	var me := _target()
	SheetFx.play(_world(), &"tormenta_explosao_p", me.global_position, {bias = 0.5})
	Sfx.at(&"efeito/superconducao", me.global_position)
	ElementFx.light(_world(), _center(), Elements.color(Elements.TORMENTA), 4.0, 5.0, 0.3)
	_hit_reaction(me, 20.0, Elements.TORMENTA)
	StormSpells.scatter_arcs(_world(), me.global_position, 4.0 * Combat.area_mult, 4, [me], Elements.TORMENTA,
			func(t: Node3D) -> void:
				_hit_reaction(t, 20.0, Elements.TORMENTA)
				Combat.status(t).apply(Elements.GELO))


func _start_reaction() -> void:
	_reaction_cd = REACTION_COOLDOWN
	reactions += 1


func _reaction_damage(pos: Vector3, radius: float, damage: float, id: StringName) -> void:
	for t: Node3D in Combat.in_radius(_target(), pos, radius):
		_hit_reaction(t, damage, id)


## Quem leva uma reação também espera para disparar a sua: num grupo grande,
## um golpe não vira uma explosão por inimigo.
func _hit_reaction(t: Node3D, damage: float, id: StringName) -> void:
	Combat.status(t)._reaction_cd = REACTION_COOLDOWN
	t.take_hit(roundi(damage * Combat.damage_mult), (t.global_position - _target().global_position).normalized(),
			t.global_position + Vector3.UP * 0.8, Elements.color(id), true)


func _process(delta: float) -> void:
	_reaction_cd = maxf(0.0, _reaction_cd - delta)
	shock = maxf(0.0, shock - delta)

	if burn_stacks > 0:
		_burn_left -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick += BURN_TICK
			_target().take_hit(maxi(1, roundi(burn_stacks * Combat.damage_mult)), Vector3.ZERO,
					_center(), Elements.color(Elements.FOGO), true)
		if _burn_left <= 0.0:
			burn_stacks = 0

	if chill > 0:
		_chill_left -= delta
		if _chill_left <= 0.0:
			chill = 0

	if frozen > 0.0:
		frozen -= delta
		if frozen <= 0.0:
			thaw()

	_update_looks(delta)


func _update_looks(delta: float) -> void:
	var target := _target()
	var size := 0 if burn_stacks == 0 else (1 if burn_stacks <= 2 else (2 if burn_stacks <= 5 else 3))
	if size != _flame_size:
		_flame_size = size
		_light_up(size)

	var cold := frozen > 0.0 or chill > 0
	if target.has_method("set_tint"):
		if cold:
			target.set_tint(Elements.color(Elements.GELO), 0.75 if frozen > 0.0 else 0.18 * chill)
			_tinted = true
		elif _tinted:
			target.set_tint(Color.WHITE, 0.0)
			_tinted = false
	if target.has_method("set_frozen"):
		target.set_frozen(frozen > 0.0)

	if shock > 0.0:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = 0.13
			var a := _center() + Vector3(randf_range(-0.35, 0.35), randf_range(-0.5, 0.4), randf_range(-0.2, 0.35))
			var b := a + Vector3(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35), 0.0)
			LightningArc.spawn(_world(), a, b, Elements.RAIO, 0.03, 0.09).jitter = 0.12


## Chamas no corpo do alvo: quanto mais acúmulos, maiores.
func _light_up(size: int) -> void:
	for f in _flames:
		f.stop(0.2)
	_flames.clear()
	if size == 0:
		return
	var big: StringName = [&"fogo_chama_p", &"fogo_chama_m", &"fogo_chama_g"][size - 1]
	_flames.append(SheetFx.attach(self, big, Vector3(-0.08, 0.35, 0.0), {bias = 0.5}))
	_flames.append(SheetFx.attach(self, &"fogo_chama_p", Vector3(0.2, 0.75, 0.0), {bias = 0.5}))


## Bloco de gelo em volta do alvo: miolo furadinho (deixa ver) e pontas.
func _build_ice() -> void:
	_ice = Node3D.new()
	add_child(_ice)
	var body := ElementFx.flat_material(Color(0.62, 0.86, 1.0), 0.95)
	body.set_shader_parameter("fade", 0.34)
	var edge := ElementFx.flat_material(Color(0.82, 0.96, 1.0), 1.25)
	var box := BoxMesh.new()
	box.size = Vector3(0.72, 1.15, 0.5)
	_piece(box, body, Vector3(0, 0.62, 0), Vector3(0, 20, 0))
	for s: Array in [[Vector3(-0.34, 0.2, 0.2), 0.55, 18.0], [Vector3(0.36, 0.26, 0.14), 0.68, -22.0],
			[Vector3(-0.3, 1.1, -0.05), 0.4, 34.0], [Vector3(0.26, 1.2, 0.0), 0.3, -30.0],
			[Vector3(0.05, 0.1, 0.34), 0.3, 6.0]]:
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.11
		spike.height = s[1]
		spike.radial_segments = 4
		spike.rings = 1
		_piece(spike, edge, s[0], Vector3(0, 0, s[2]))


func _piece(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice.add_child(mi)


func _target() -> Node3D:
	return get_parent() as Node3D


func _world() -> Node:
	return get_parent().get_parent()


func _center() -> Vector3:
	return _target().global_position + Vector3.UP * 0.75
