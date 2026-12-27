@tool
extends StaticBody3D
## A fonte no meio do salão: duas mãos de osso saem da taça e seguram um
## cristal que derrama água. A água transborda em seis quedas na bacia. Perto
## dela, a tecla "Árvore de passivas" abre a árvore básica (BasicTree).
##
## Em volta do cristal giram quatro pedras, uma da cor de cada ramo da árvore.

const Sculpt := preload("res://entities/vendors/sculpt.gd")
const HubProps := preload("res://systems/map/hub/hub_props.gd")
const Talents := preload("res://systems/talents/mage_talents.gd")

## Até onde o mago consegue abrir, a partir do meio da fonte.
const REACH := 4.4
## Raio que segura o mago: a borda do degrau.
const BODY := 2.95

const BASIN_R := 2.5
const BASIN_H := 0.46
const WATER_Y := 0.33
const SIDES := 16
## Taça de cima: raio da boca, altura da borda e da água.
const BOWL_R := 1.36
const BOWL_Y := 1.5
const FALLS := 6
## Onde as quedas batem na bacia.
const LAND_R := 1.85

const CRYSTAL_Y := 2.95
const WATER := [Color("05202e"), Color("0b5f7e"), Color("35d6f5")]
const FALL := [Color("0d7898"), Color("2fc4e6"), Color("c4faff")]
const ICE := [Color("1aa6cf"), Color("7ff0ff"), Color("0f6f9e"), Color("3fd2f0")]

@export var player: Node3D

## O mago está perto: a tecla vale e o cristal acende.
var near := false

var _t := 0.0
var _warm := 0.0
var _crystal: Node3D
var _gems: Array[Node3D] = []
var _light: OmniLight3D
var _low: OmniLight3D


func _ready() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_gems.clear()
	var kit := HubProps.new()
	_basin(kit)
	_bowl(kit)
	for side: float in [-1.0, 1.0]:
		_hand(kit, side)
	_waters(kit)
	_floating(kit)
	Sculpt.merge(self)
	var shape := CylinderShape3D.new()
	shape.radius = BODY
	shape.height = 3.0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 1.5
	add_child(col)
	_light = Sculpt.glow_light(self, Vector3(0, 3.0, 1.5), Color("6fe6ff"), 2.4, 6.5)
	_low = Sculpt.glow_light(self, Vector3(0, 1.1, 2.9), Color("37c8f0"), 1.6, 4.6)
	_animate()


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(player):
		var to := player.global_position - global_position
		near = Vector2(to.x, to.z).length() <= REACH
	_warm = move_toward(_warm, 1.0 if near else 0.0, delta * 2.5)
	_animate()


func _animate() -> void:
	_crystal.position.y = CRYSTAL_Y + 0.06 * sin(_t * 1.4) + 0.12 * _warm
	_crystal.rotation.y = _t * 0.7
	for i in _gems.size():
		var a := _t * 0.9 + TAU * i / _gems.size()
		var far := 1.55 + 0.18 * _warm
		_gems[i].position = Vector3(cos(a) * far, CRYSTAL_Y + 0.25 + 0.16 * sin(_t * 1.7 + i * 2.1), sin(a) * far)
		_gems[i].rotation.y = -_t * 2.0
	_light.light_energy = 2.4 + 0.25 * sin(_t * 1.4) + 1.3 * _warm
	_low.light_energy = 1.6 + 0.2 * sin(_t * 2.3 + 1.0) + 0.5 * _warm


# ---------------------------------------------------------------- montagem

static func _around(angle: float, radius: float, y: float) -> Vector3:
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)


## Degraus, mureta com runas acesas e quatro pilares com cristal.
func _basin(kit: HubProps) -> void:
	kit._tube(self, [Vector3.ZERO, Vector3(0, 0.09, 0)], [BODY + 0.05, BODY], HubProps.STONE_DARK, 24)
	kit._tube(self, [Vector3(0, 0.09, 0), Vector3(0, 0.17, 0)], [BODY - 0.14, BODY - 0.18], HubProps.STONE, 24)
	for i in SIDES:
		var a := _around(TAU * (i - 0.5) / SIDES, BASIN_R, 0.0)
		var b := _around(TAU * (i + 0.5) / SIDES, BASIN_R, 0.0)
		var mid := (a + b) * 0.5
		var out := mid.normalized()
		var turn := Vector3(0, -rad_to_deg(atan2(b.z - a.z, b.x - a.x)), 0)
		var wide := a.distance_to(b)
		kit._crate(self, Vector3(wide + 0.05, BASIN_H, 0.24), mid + Vector3(0, BASIN_H * 0.5, 0), HubProps.STONE if i % 2 else HubProps.STONE.darkened(0.14), turn)
		kit._crate(self, Vector3(wide + 0.12, 0.1, 0.36), mid + Vector3(0, BASIN_H + 0.03, 0), HubProps.STONE_LIGHT, turn)
		kit._crate(self, Vector3(0.04, BASIN_H - 0.02, 0.28), a + Vector3(0, BASIN_H * 0.5, 0), Sculpt.INK, turn)
		if i % 2 == 0:  # runa: um traço e um ponto
			kit._crate(self, Vector3(0.07, 0.2, 0.05), mid + out * 0.13 + Vector3(0, 0.29, 0), WATER[2], turn, 1.3)
			kit._crate(self, Vector3(0.24, 0.05, 0.05), mid + out * 0.13 + Vector3(0, 0.29, 0), WATER[2], turn, 1.3)
	for i in 4:
		var at := _around(TAU * (i + 0.5) / 4.0, BASIN_R + 0.02, 0.0)
		kit._tube(self, [at, at + Vector3(0, 0.12, 0)], [0.36, 0.32], HubProps.STONE_DARK, 8)
		kit._tube(self, [at + Vector3(0, 0.12, 0), at + Vector3(0, 0.78, 0)], [0.25, 0.2], HubProps.STONE, 8)
		kit._tube(self, [at + Vector3(0, 0.78, 0), at + Vector3(0, 0.9, 0)], [0.3, 0.32], HubProps.STONE_LIGHT, 8)
		var gem := kit._joint(self, at + Vector3(0, 1.16, 0))
		gem.rotation.y = 0.4 + i
		kit._gem(gem, 0.13, 0.3, 0.2, ICE, 0.9)


## Coluna canelada que se abre na taça, com um bico para cada queda.
func _bowl(kit: HubProps) -> void:
	kit._lathe(self, [[0.1, 0.78, 0.78], [0.42, 0.7, 0.7], [0.5, 0.46, 0.46], [0.95, 0.36, 0.36], [1.05, 0.5, 0.5]],
			HubProps.STONE, HubProps.STONE_DARK, 24, 8, 0.1)
	kit._lathe(self, [[1.02, 0.46, 0.46], [1.2, 0.95, 0.95], [1.38, 1.27, 1.27], [BOWL_Y, BOWL_R, BOWL_R]],
			HubProps.STONE.darkened(0.12), HubProps.STONE_DARK, 24, 12, 0.03)
	kit._lathe(self, [[BOWL_Y - 0.03, BOWL_R + 0.06, BOWL_R + 0.06], [BOWL_Y + 0.09, BOWL_R + 0.04, BOWL_R + 0.04]], HubProps.STONE_LIGHT, HubProps.STONE_LIGHT, 24)
	for i in FALLS:
		var a := _fall_angle(i)
		kit._crate(self, Vector3(0.48, 0.12, 0.3), _around(a, BOWL_R + 0.05, BOWL_Y + 0.02), HubProps.STONE_DARK, Vector3(0, 90.0 - rad_to_deg(a), 0))


static func _fall_angle(i: int) -> float:
	return TAU * (i + 0.5) / FALLS + PI / 3.0


## Mão de osso em concha: punho, palma, quatro dedos abertos em volta do cristal
## e o polegar na frente. As juntas são escuras, para cada osso aparecer.
func _hand(kit: HubProps, s: float) -> void:
	var bone := Sculpt.BONE
	var dark := Sculpt.BONE.darkened(0.35)
	for z: float in [-0.09, 0.11]:  # os dois ossos do braço
		kit._tube(self, [Vector3(0.4 * s, BOWL_Y, z), Vector3(0.5 * s, 1.85, z), Vector3(0.6 * s, 2.1, z)], [0.11, 0.075, 0.1], bone if z > 0.0 else dark, 6)
	kit._tube(self, [Vector3(0.44 * s, 1.64, 0), Vector3(0.47 * s, 1.76, 0)], [0.25, 0.25], Sculpt.BRASS, 8)
	kit._tube(self, [Vector3(0.56 * s, 2.06, 0), Vector3(0.68 * s, 2.24, 0), Vector3(0.8 * s, 2.36, 0)], [0.17, 0.27, 0.2], dark, 7)
	for i in 5:
		var thumb := i == 4
		var turn := deg_to_rad([-62.0, -24.0, 10.0, 42.0, 74.0][i])
		var long: float = [0.86, 1.0, 1.04, 0.9, 0.62][i]
		var out := Vector3(cos(turn) * s, 0, sin(turn))
		var root := Vector3(0.66 * s, 2.28, 0) + out * 0.14
		var knuckle := out * 0.92 + Vector3(0, 2.42, 0)
		var bend := out * 1.2 + Vector3(0, 2.42 + 0.42 * long, 0)
		var last := out * 1.06 + Vector3(0, 2.42 + 0.8 * long, 0)
		var tip := out * 0.72 + Vector3(0, 2.42 + 1.12 * long, 0)
		if thumb:
			last = out * 1.0 + Vector3(0, 2.42 + 0.7 * long, 0)
			tip = out * 0.74 + Vector3(0, 2.42 + 0.86 * long, 0)
		kit._tube(self, [root, knuckle], [0.07, 0.085], dark, 5)
		kit._tube(self, [knuckle, knuckle.lerp(bend, 0.5), bend], [0.105, 0.065, 0.095], bone, 6)
		kit._tube(self, [bend, bend.lerp(last, 0.5), last], [0.09, 0.055, 0.08], bone, 6)
		kit._spike(self, last, tip, 0.075, Sculpt.BONE.lightened(0.25))
		for p: Vector3 in [knuckle, bend, last]:
			kit._ball(self, p, 0.1, Color("4a3f3a"))


## A água parada (bacia e taça), as quedas, o fio que sai do cristal e os respingos.
func _waters(kit: HubProps) -> void:
	for t: Array in [[BASIN_R - 0.1, WATER_Y, LAND_R], [BOWL_R - 0.06, BOWL_Y + 0.1, 0.0]]:
		var outline := PackedVector2Array()
		for i in 32:
			outline.append(Vector2.from_angle(TAU * i / 32.0) * float(t[0]))
		kit._pool(self, outline, t[1], 3, t[0], WATER, 1.35)
		var mat: ShaderMaterial = (get_child(-1) as MeshInstance3D).material_override
		mat.set_shader_parameter("splash_radius", t[2])
		mat.set_shader_parameter("splashes", FALLS)
		mat.set_shader_parameter("splash_turn", _fall_angle(0))
	for i in FALLS:
		kit._liquid(self, _fall_mesh(_fall_angle(i)), 2, 1.0, FALL, 1.05)
	var thread := CylinderMesh.new()
	thread.top_radius = 0.05
	thread.bottom_radius = 0.13
	thread.height = 0.95
	thread.radial_segments = 6
	kit._liquid(self, thread, 2, 1.0, FALL, 1.15).position.y = BOWL_Y + 0.1 + 0.475
	# respingos onde a água bate
	var drops := Sculpt.sparkles(self, Vector3(0, WATER_Y + 0.05, 0), Vector3.ONE, [FALL[2], FALL[1]], 70, 0.07, 0.55, 1.7)
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var spots := PackedVector3Array()
	for i in FALLS:
		for k in 5:
			spots.append(_around(_fall_angle(i) + (k - 2) * 0.055, LAND_R + 0.05 * (k % 2), 0.0))
	drops.emission_points = spots
	drops.gravity = Vector3(0, -6, 0)
	Sculpt.sparkles(self, Vector3(0, 2.2, 0), Vector3(1.7, 1.2, 1.5), [FALL[2], Color("5fbcff")], 26, 0.06, 3.6, 0.35)


## Uma queda: fita que sai do bico, faz a curva e alarga até a bacia.
func _fall_mesh(angle: float) -> ArrayMesh:
	var out := _around(angle, 1.0, 0.0)
	var side := out.cross(Vector3.UP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var last: Array = []
	for i in 9:
		var k := i / 8.0
		var at := out * lerpf(BOWL_R - 0.1, LAND_R, k) + Vector3.UP * lerpf(BOWL_Y + 0.12, WATER_Y, k * k)
		var half := lerpf(0.15, 0.24, k)
		var row := [at - side * half, at + out * 0.05, at + side * half]
		if i > 0:
			for j in 2:
				for v: Vector3 in [last[j], row[j], row[j + 1], last[j], row[j + 1], last[j + 1]]:
					st.add_vertex(v)
		last = row
	return st.commit()


func _floating(kit: HubProps) -> void:
	_crystal = kit._joint(self, Vector3(0, CRYSTAL_Y, 0))
	kit._gem(_crystal, 0.46, 0.92, 0.72, ICE, 0.75, 6)
	for t: Array in [[0.5, 0.36, 0.2], [2.6, 0.4, -0.12], [4.6, 0.34, 0.05]]:  # lascas coladas nele
		var chip := kit._joint(_crystal, _around(t[0], t[1], t[2]))
		chip.rotation = Vector3(sin(t[0]) * 0.5, 0, -cos(t[0]) * 0.5)
		kit._gem(chip, 0.15, 0.42, 0.22, ICE, 0.95)
	var colors := [Talents.BODY.color]
	for branch: Dictionary in Talents.BRANCHES:
		colors.append(branch.color)
	for color: Color in colors:
		var gem := kit._joint(self, Vector3.ZERO)
		kit._gem(gem, 0.15, 0.25, 0.25, [color.darkened(0.15), color.darkened(0.4)], 0.6)
		_gems.append(gem)
