class_name SheetFx
extends MultiMeshInstance3D
## Animação desenhada (folhas de art/fx, feitas com o PixelFX) dentro do mundo.
##
## `play` toca uma folha num ponto, `attach` prende num nó que se mexe, `many`
## toca a mesma folha em vários pontos com um nó só e `blast` cobre um círculo
## de qualquer raio. O que não é laço se apaga sozinho; o laço fica até
## `stop()` ou até passar `time` segundos.
##
## O desenho nunca é ampliado (os pixels ficariam de outro tamanho): área maior
## usa a folha maior da mesma família e mais cópias.
##
## Opções (todas opcionais):
##   time       laço: duração; cristais: quanto ficam em pé
##   together   cristais com atraso: quebram todos na mesma hora
##   delay      espera antes de começar
##   version    qual versão do desenho (padrão: sorteada)
##   flip       espelha (padrão: sorteado; projéteis e jatos nunca)
##   direction  gira o desenho para esta direção do mundo
##   aims       em `many`: a direção de cada ponto (as estacas; ver slant)
##   reach      com direction: o comprimento acompanha o chão (alcance exato)
##   stand      1 = em pé no chão (padrão), 0 = solto no ar, -1 = deitado
##   bias       quanto vem para a frente, em unidades (cobre o que está perto)
##   fold       dobra na linha do chão: quem está no meio aparece na frente do desenho
##   energy     brilho das partes claras; light: força da luz em volta
##   opacity    1 = cheio; menos deixa ver através (vapor)
##   stretch    estica um pouco (só nuvens e jatos)
##   speed      velocidade da animação
##   spin       gira as cópias em volta de `center`, em radianos por segundo

const SHADER := preload("res://shaders/fx_sheet.gdshader")
const PPU := 24.0          # pixels de jogo por unidade (o mesmo que pixel_ppu)
const FLOOR := 0.766       # quanto o chão encolhe na vertical da tela
const LIFT := 34.0         # graus que a ponta de uma estaca levanta do chão

var speed := 1.0
var spin := 0.0

var _mat: ShaderMaterial
var _t := 0.0
var _end := INF
var _fade_from := INF
var _fade_time := 0.25

static var _quad: QuadMesh
static var _folded: QuadMesh


static func play(parent: Node, sheet: StringName, pos: Vector3, options := {}) -> SheetFx:
	return many(parent, sheet, PackedVector3Array([pos]), options)


## Preso a `parent`: acompanha o movimento dele.
static func attach(parent: Node3D, sheet: StringName, offset: Vector3, options := {}) -> SheetFx:
	var fx := SheetFx.new()
	fx._setup(sheet, PackedVector3Array([Vector3.ZERO]), PackedFloat32Array(), options, Vector3.ZERO)
	fx.position = offset
	parent.add_child(fx)
	return fx


## Várias cópias da mesma folha. `delays` atrasa cada uma (vazio = juntas).
static func many(parent: Node, sheet: StringName, points: PackedVector3Array, options := {},
		delays := PackedFloat32Array()) -> SheetFx:
	var center: Vector3 = options.get("center", points[0])
	var fx := SheetFx.new()
	fx._setup(sheet, points, delays, options, center)
	parent.add_child(fx)
	fx.global_position = center
	return fx


## Estacas: o que é sólido sai do chão em DIAGONAL, com a ponta para onde o golpe vai, nunca em
## pé. `aims` = a direção no chão de cada ponto (uma só vale para todos); `lift` = quantos graus
## a ponta levanta. O ponto fica no meio da estaca: é ali que ela acerta.
static func stakes(parent: Node, sheet: StringName, points: PackedVector3Array, aims: PackedVector3Array,
		options := {}, delays := PackedFloat32Array(), lift := LIFT) -> SheetFx:
	var feet := PackedVector3Array()
	var tips := PackedVector3Array()
	for i in points.size():
		var tip := slant(aims[i % aims.size()], lift)
		tips.append(tip)
		feet.append(points[i] - Vector3(tip.x, 0.0, tip.z) * size_of(sheet) * 0.45)
	return many(parent, sheet, feet, {aims = tips, reach = true, center = points[0], energy = 1.25}.merged(options, true), delays)


## A direção `dir` do chão levantada em diagonal. Quem vem para a câmera levanta menos: de
## frente para ela a estaca viraria um toco.
static func slant(dir: Vector3, lift := LIFT) -> Vector3:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var up := deg_to_rad(lerpf(lift, lift * 0.3, clampf(flat.z, 0.0, 1.0)))
	return flat * cos(up) + Vector3.UP * sin(up)


## A direção de cada ponto para longe de `center` (`turn` radianos para o lado; com `inward`,
## para dentro).
static func outward(center: Vector3, points: PackedVector3Array, turn := 0.0, inward := false) -> PackedVector3Array:
	var aims := PackedVector3Array()
	for p in points:
		var d := Vector3(p.x - center.x, 0.0, p.z - center.z).normalized().rotated(Vector3.UP, turn)
		aims.append(-d if inward else d)
	return aims


## Explosão de qualquer raio: a maior folha da família que cabe e, se sobrar
## espaço, um anel de menores até a borda.
static func blast(parent: Node, family: StringName, pos: Vector3, radius: float, options := {}) -> void:
	var o := {bias = 0.4}
	o.merge(options, true)
	var sheet := fit(family, radius * 1.15)
	play(parent, sheet, pos, o)
	var drawn := size_of(sheet)
	if radius < drawn * 1.3:
		return
	var small := fit(family, maxf(radius - drawn * 0.6, 0.0))
	var points := ring(pos, radius - size_of(small) * 0.85, size_of(small) * 1.3)
	if o.get("fold", false):  # há alguém no meio: nenhuma cai na frente dele
		points = PackedVector3Array(Array(points).filter(func(p: Vector3) -> bool: return p.z < pos.z + 0.1))
	var delays := PackedFloat32Array()
	for i in points.size():
		delays.append(randf_range(0.04, 0.14))
	many(parent, small, points, o, delays)


## Pontos num círculo, com mais ou menos `spacing` entre um e outro.
static func ring(center: Vector3, radius: float, spacing: float, phase := 0.0) -> PackedVector3Array:
	var count := maxi(3, roundi(TAU * radius / spacing))
	var points := PackedVector3Array()
	for i in count:
		var a := TAU * i / count + phase
		points.append(center + Vector3(cos(a), 0.0, sin(a)) * radius)
	return points


## Pontos espalhados por igual dentro de um círculo, sem ficar em fila.
static func scatter(center: Vector3, radius: float, count: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	var turn := randf() * TAU
	for i in count:
		var a := turn + i * 2.39996
		var r := radius * sqrt((i + 0.5) / count)
		points.append(center + Vector3(cos(a), 0.0, sin(a)) * r)
	return points


## Da família (ex.: &"fogo_chama"), a folha de tamanho mais próximo de `size`
## unidades (raio, altura ou alcance, conforme o desenho).
static func pick(family: StringName, size: float) -> StringName:
	var best := family
	var error := INF
	for id: StringName in _family(family):
		# em proporção: 20 no lugar de 40 erra mais que 60 no lugar de 80
		var e := absf(log(size_of(id) / maxf(size, 0.01)))
		if e < error:
			error = e
			best = id
	return best


## Da família, a maior folha que não passa de `size` (ou a menor que houver).
static func fit(family: StringName, size: float) -> StringName:
	var best := &""
	var least := &""
	for id: StringName in _family(family):
		if least == &"" or size_of(id) < size_of(least):
			least = id
		if size_of(id) <= size and (best == &"" or size_of(id) > size_of(best)):
			best = id
	return best if best != &"" else least


## Tamanho que a folha desenha, em unidades do mundo.
static func size_of(sheet: StringName) -> float:
	return SheetTable.SHEETS[sheet]["size"] / PPU


static func _family(family: StringName) -> Array:
	if not _families.has(family):
		_families[family] = SheetTable.SHEETS.keys().filter(
				func(id: StringName) -> bool: return SheetTable.SHEETS[id]["family"] == family)
	return _families[family]

static var _families := {}


## Some aos poucos e se apaga.
func stop(time := 0.25) -> void:
	if _fade_from < INF:
		return
	_fade_from = _t
	_fade_time = maxf(time, 0.01)


func set_fade(value: float) -> void:
	_mat.set_shader_parameter("fade", value)


## Feixe: repete o quadro de `from` até `to`, sem esticar os pixels.
func stretch_between(from: Vector3, to: Vector3) -> void:
	var span := to - from
	var on_screen := Vector2(span.x, span.z * FLOOR).length() * PPU
	var width: float = (_mat.get_shader_parameter("cell") as Vector2).x
	global_position = from
	_mat.set_shader_parameter("direction", span.normalized())
	_mat.set_shader_parameter("repeats", maxf(on_screen / width, 0.02))


func _setup(sheet: StringName, points: PackedVector3Array, delays: PackedFloat32Array, o: Dictionary,
		center: Vector3) -> void:
	var info: Dictionary = SheetTable.SHEETS[sheet]
	var cell: Vector2i = info["cell"]
	var hold: Vector2i = info["hold"]
	var fps: float = info["fps"]
	var is_loop: bool = info["loop"]
	var aims: PackedVector3Array = o.get("aims", PackedVector3Array())
	var oriented: bool = o.has("direction") or not aims.is_empty()
	var time: float = o.get("time", 0.0)
	name = String(sheet).to_pascal_case()
	speed = o.get("speed", 1.0)
	spin = o.get("spin", 0.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta(&"no_ghost", true)

	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("sheet", info["texture"])
	_mat.set_shader_parameter("cell", Vector2(cell))
	_mat.set_shader_parameter("origin", Vector2(info["origin"]))
	_mat.set_shader_parameter("grid", Vector2i(info["cols"], info["rows"]))
	_mat.set_shader_parameter("frames", info["frames"])
	_mat.set_shader_parameter("fps", fps)
	_mat.set_shader_parameter("looped", is_loop)
	_mat.set_shader_parameter("hold", Vector2(hold))
	_mat.set_shader_parameter("hold_time", 0.0 if is_loop else time)
	for key: String in ["energy", "light", "opacity", "stretch", "stand", "bias", "fold"]:
		if o.has(key):
			_mat.set_shader_parameter(key, o[key])
	_mat.set_shader_parameter("along", oriented)
	if oriented:
		_mat.set_shader_parameter("direction", o.get("direction", Vector3.RIGHT))
		_mat.set_shader_parameter("aimed", not aims.is_empty())
		_mat.set_shader_parameter("ground_length", o.get("reach", false))
	material_override = _mat
	sorting_offset = o.get("bias", 0.0)

	if _quad == null:
		_quad = QuadMesh.new()
		_folded = QuadMesh.new()
		_folded.subdivide_depth = 1
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _folded if o.get("fold", false) else _quad
	multimesh.instance_count = points.size()
	# de trás para a frente: as cópias de um nó são desenhadas na ordem da lista
	var order := range(points.size())
	order.sort_custom(func(a: int, b: int) -> bool: return points[a].z < points[b].z)
	var base_delay: float = o.get("delay", 0.0)
	var last := base_delay
	for d in delays:
		last = maxf(last, base_delay + d)
	for i in points.size():
		var k: int = order[i]
		var wait := base_delay + (delays[k] if k < delays.size() else 0.0)
		var extra := last - wait if o.get("together", false) else 0.0
		if is_loop and not o.has("delay") and delays.is_empty():
			wait = -randf() * 2.0  # chamas vizinhas não piscam juntas
		var version: int = o.get("version", randi())
		var flip: bool = o.get("flip", not oriented and randf() < 0.5)
		var turn := Basis.IDENTITY
		if k < aims.size():  # o shader lê a direção da cópia no eixo x dela
			var side := aims[k].cross(Vector3.UP).normalized()
			turn = Basis(aims[k], side.cross(aims[k]), side)
		multimesh.set_instance_transform(i, Transform3D(turn, points[k] - center))
		multimesh.set_instance_custom_data(i,
				Color(wait, version % int(info["versions"]), 1.0 if flip else 0.0, extra))
	# o shader espalha os cantos do quadro: sem folga, o nó some perto da borda
	extra_cull_margin = maxf(cell.x, cell.y) / PPU * 1.6
	if is_loop:
		if time > 0.0:
			_fade_from = maxf(0.0, base_delay + time - _fade_time)
	else:
		var length: float = info["frames"] / fps
		if hold.y > hold.x:
			length += time - (hold.y - hold.x) / fps
		_end = last + length


func _process(delta: float) -> void:
	_t += delta * speed
	if spin != 0.0:
		rotation.y += spin * delta
	_mat.set_shader_parameter("time", _t)
	if _t >= _fade_from:
		var k := (_t - _fade_from) / _fade_time
		if k >= 1.0:
			queue_free()
			return
		_mat.set_shader_parameter("fade", 1.0 - k)
	if _t >= _end:
		queue_free()
