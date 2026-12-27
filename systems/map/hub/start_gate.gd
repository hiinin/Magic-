@tool
extends Node3D
## As folhas do portão que inicia a partida. Perto dele, a tecla "Iniciar o jogo"
## abre as duas folhas e mostra a passagem. Por enquanto é só isso: nada começa.
## Fecha sozinho quando o mago vai embora. O arco e os pilares são do hub_props.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const VendorModels := preload("res://entities/vendors/vendor_models.gd")
const PORTAL := preload("res://shaders/hub_portal.gdshader")
const Sfx := preload("res://systems/audio/sfx.gd")

const WIDE := 1.75
## Altura em que o arco começa.
const SPRING := 2.1
## Até onde dá para abrir, e onde ele fecha, contados da frente dos degraus.
const REACH := 3.4
const LET_GO := 6.5
const FRONT := Vector3(0, 0, 2.0)

@export var player: Node3D

## O mago está perto e o portão está fechado: a tecla vale.
var near := false

var _want := false
var _open := 0.0
var _leaves: Array[Node3D] = []
var _slit: Node3D
var _light: OmniLight3D
var _portal: ShaderMaterial
var _dust: CPUParticles3D
var _hum: AudioStreamPlayer3D  # o que se ouve do outro lado


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_leaves.clear()
	var kit: Sculpt = VendorModels.new()
	var arch := _arch(-WIDE, WIDE)
	kit._slab(self, Array(arch), 0.06, Sculpt.INK, Vector3(0, 0, -0.62))
	_passage(arch)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(WIDE * s, 0, -0.1)
		add_child(leaf)
		_leaf(kit, leaf, s)
		_leaves.append(leaf)
	# a fresta: o que está do outro lado
	_slit = Node3D.new()
	add_child(_slit)
	var tall := SPRING + WIDE * 1.1
	kit._crate(_slit, Vector3(0.1, tall, 0.06), Vector3(0, tall * 0.5, 0.06), Color("6a3cf0"), Vector3.ZERO, 1.4)
	kit._crate(_slit, Vector3(0.045, tall - 0.17, 0.07), Vector3(0, tall * 0.5 - 0.08, 0.07), Color("b89cff"), Vector3.ZERO, 1.3)
	Sculpt.merge(self)
	_light = Sculpt.glow_light(self, Vector3(0, 1.5, 1.6), Color("a47cff"), 2.4, 5.5)
	_dust = Sculpt.sparkles(self, Vector3(0, 1.4, 0.3), Vector3(1.2, 1.2, 0.1), [Color("b48cff"), Color("e8d8ff")], 40, 0.075, 1.8, 1.4)
	_dust.direction = Vector3(0, 0.1, 1)
	_dust.preprocess = 0.0
	_dust.emitting = false
	_pose()


## 0 fechado, 1 aberto.
func openness() -> float:
	return _open


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(player):
		return
	var to := player.global_position - global_position - FRONT
	var away := Vector2(to.x, to.z).length()
	if away > LET_GO and _want:
		_want = false
		Sfx.at(&"mundo/portao_fecha", global_position + Vector3.UP)
		if is_instance_valid(_hum):
			_hum.finish()
	near = away < REACH and not _want
	(player as Player).caster.busy_action = &"start_game" if near else &""
	if near and Input.is_action_just_pressed(&"start_game"):
		open()
	var before := _open
	_open = move_toward(_open, 1.0 if _want else 0.0, delta * 0.75)
	if _open != before:
		_pose()
		if _want and _open == 1.0:
			PixelCamera.shake(2.0, 0.2)


func open() -> void:
	_want = true
	near = false
	PixelCamera.shake(1.5, 0.35)
	Sfx.at(&"mundo/portao_abre", global_position + Vector3.UP)
	_hum = Sfx.loop(&"mundo/portal", self, INF, Vector3.UP * 1.5)
	if _hum:
		_hum.fade_in = 1.6
		_hum.fade_out = 1.2


## Pesado: custa a sair do lugar, corre e treme no fim.
func _pose() -> void:
	var k := _open * _open * (3.0 - 2.0 * _open)
	k = k * k * 0.35 + k * 0.65
	var turn := deg_to_rad(80.0) * k
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		# gira para dentro, achatado na profundidade: assim a folha não fura o arco
		_leaves[i].basis = Basis(Vector3(cos(turn), 0, 0.22 * s * sin(turn)), Vector3.UP, Vector3(0, 0, 1))
	_slit.visible = _open < 0.02
	_light.light_energy = 2.4 + 2.6 * k
	_light.omni_range = 5.5 + 2.0 * k
	_dust.emitting = _open > 0.25
	_portal.set_shader_parameter("power", k)


## Contorno do vão entre dois x, com o arco em cima.
func _arch(from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(from, 0)])
	for i in 13:
		var x := lerpf(from, to, i / 12.0)
		out.append(Vector2(x, SPRING + sqrt(maxf(0.0, 1.0 - pow(x / WIDE, 2.0))) * WIDE * 1.15))
	out.append(Vector2(to, 0))
	return out


## O outro lado: uma luz girando, um palmo atrás das folhas.
func _passage(arch: PackedVector2Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(arch):
		st.set_uv(Vector2(arch[i].x / WIDE, (arch[i].y - 1.9) / WIDE))
		st.add_vertex(Vector3(arch[i].x, arch[i].y, -0.55))
	_portal = ShaderMaterial.new()
	_portal.shader = PORTAL
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _portal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Uma folha, com a dobradiça em x = 0. `s` diz de que lado ela fica.
func _leaf(kit: Sculpt, leaf: Node3D, s: float) -> void:
	var half := _arch(-WIDE, 0.0) if s < 0.0 else _arch(0.0, WIDE)
	var shape := []
	for p in half:
		shape.append(p - Vector2(WIDE * s, 0))
	kit._slab(leaf, shape, 0.2, Color("2a2030"))
	for i in 4:  # tábuas
		var x := (0.39 + i * 0.39) * s
		var top := SPRING + sqrt(maxf(0.0, 1.0 - pow(x / WIDE, 2.0))) * WIDE * 1.15
		kit._crate(leaf, Vector3(0.05, top - 0.1, 0.06), Vector3(x - WIDE * s, top * 0.5, 0.13), Sculpt.INK)
	for y: float in [0.55, 1.6, 2.65]:  # ferragens
		var out := WIDE * s
		kit._crate(leaf, Vector3(1.42, 0.16, 0.08), Vector3(0.88 * s - out, y, 0.15), Sculpt.IRON_LIGHT)
		kit._spike(leaf, Vector3(0.3 * s - out, y, 0.19), Vector3(0.08 * s - out, y, 0.19), 0.09, Sculpt.IRON_LIGHT)
		for k in 4:
			kit._ball(leaf, Vector3((0.42 + k * 0.33) * s - out, y, 0.2), 0.05, Sculpt.BRASS)
	var ring: Array = []
	for p: Vector3 in [Vector3(0.34, 1.36, 0.22), Vector3(0.22, 1.2, 0.26), Vector3(0.34, 1.04, 0.24), Vector3(0.46, 1.2, 0.26), Vector3(0.34, 1.36, 0.22)]:
		ring.append(Vector3((p.x - WIDE) * s, p.y, p.z))
	kit._tube(leaf, ring, [0.035, 0.035, 0.035, 0.035, 0.035], Sculpt.BRASS, 5)
