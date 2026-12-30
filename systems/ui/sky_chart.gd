extends RefCounted
## Onde fica cada coisa no céu dos elementos, em 1920x1080. São três céus, um dentro do outro:
## o de fora, com as seis constelações; dentro de uma constelação, com as habilidades em volta
## da classe; e dentro de uma habilidade, com os quatro caminhos de estrelas. Aqui só há
## lugares: quem monta a tela é element_tree.gd e quem desenha, star_sky.gd.
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.

## O meio de cada céu e, em volta dele, meio eixo de cada anel.
const MIDDLE: Array[Vector2] = [Vector2(735, 575), Vector2(735, 520), Vector2(735, 800)]
const RINGS := [[Vector2(322, 207), Vector2(570, 366), Vector2(812, 520)],
		[Vector2(190, 128), Vector2(430, 300), Vector2(690, 470)],
		[Vector2(220, 220), Vector2(400, 400), Vector2(570, 570)]]

## Cada constelação:
##  - at, grow, half   no céu de fora: o meio, a escala e meia área de clique
##  - name_at          o meio do nome dela, lá fora
##  - skills           dentro dela, onde fica cada habilidade em volta da classe, na ordem de
##                     Elements.SKILLS (ataque, dash, marca, Q, E, R)
##  - paths            dentro da habilidade, para que lado (graus) fica a 1ª, a 2ª e a 3ª
##                     estrela de cada caminho. Cada passo fica num anel
##  - figure           o desenho apagado atrás dela, em [ao longo, de lado]. Vazio = sai de
##                     conta (_strokes_of). `smooth` arredonda as quinas
##  - small, big       onde ele fica lá fora e dentro dela: [ponto, ângulo, escala]
const CHARTS := {
	Elements.FOGO: {at = Vector2(735, 285), grow = Vector2(0.4, 0.63), half = Vector2(195, 215), name_at = Vector2(905, 88),
		skills = [Vector2(-110, 290), Vector2(-425, 110), Vector2(425, 130), Vector2(-300, -165), Vector2(310, -150), Vector2(30, -310)],
		paths = [[-166, -153, -149], [-113, -119, -105], [-57, -75, -69], [-8, -21, -36]],
		small = [Vector2(735, 575), -90.0, Vector2(0.765, 1.0)], big = [Vector2(735, 985), -90.0, Vector2(1.24, 1.9)], smooth = true,
		figure = [[60, 0], [140, -95], [262, -150], [390, -172], [590, -196], [500, -106], [560, -58], [712, 0], [560, 60],
				[500, 108], [586, 198], [390, 172], [262, 150], [140, 95], [60, 0]]},
	Elements.RAIO: {at = Vector2(400, 790), grow = Vector2(0.42, 0.48), half = Vector2(205, 170), name_at = Vector2(130, 1000),
		skills = [Vector2(-90, 290), Vector2(-420, 110), Vector2(330, 165), Vector2(-370, -205), Vector2(420, -120), Vector2(90, -310)],
		paths = [[-172, -150, -150], [-122, -102, -114], [-58, -78, -66], [-8, -30, -30]],
		small = [Vector2(735, 575), 148.0, Vector2.ONE], big = [Vector2(1010, 95), 122.0, Vector2(1.28, 1.6)], smooth = false,
		figure = [[62, 0], [214, -112], [262, -30], [424, -176], [470, -44], [712, 34], [480, 120], [440, 44], [300, 164],
				[232, 74], [62, 0]]},
	Elements.GELO: {at = Vector2(1060, 780), grow = Vector2(0.42, 0.6), half = Vector2(200, 185), name_at = Vector2(1345, 1010),
		skills = [Vector2(0, 290), Vector2(-400, 150), Vector2(400, 150), Vector2(-400, -150), Vector2(400, -150), Vector2(0, -300)],
		paths = [[-150, -150, -150], [-110, -110, -110], [-70, -70, -70], [-30, -30, -30]],
		small = [Vector2(1060, 1152), -90.0, Vector2.ONE], big = [Vector2(735, 1030), -90.0, Vector2(1.37, 2.1)], smooth = false,
		figure = []},
	Elements.PLASMA: {at = Vector2(349, 346), grow = Vector2(0.36, 0.42), half = Vector2(185, 155), name_at = Vector2(130, 152),
		skills = [Vector2(-60, 290), Vector2(-440, 90), Vector2(440, 90), Vector2(-360, -190), Vector2(360, -190), Vector2(0, -310)],
		paths = [[-170, -160, -150], [-118, -112, -106], [-62, -68, -74], [-10, -20, -30]],
		small = [Vector2(478, 418), -151.0, Vector2(1.42, 1.42)], big = [Vector2(735, 801), -90.0, Vector2(2.7, 4.3)], smooth = false,
		figure = []},
	Elements.VAPOR: {at = Vector2(1150, 338), grow = Vector2(0.36, 0.42), half = Vector2(185, 155), name_at = Vector2(1320, 118),
		skills = [Vector2(90, 290), Vector2(-380, 160), Vector2(430, 90), Vector2(-390, -130), Vector2(330, -200), Vector2(-60, -310)],
		paths = [[-164, -152, -144], [-106, -116, -100], [-82, -66, -78], [-16, -28, -36]],
		small = [Vector2(992, 418), -29.0, Vector2(1.42, 1.42)], big = [Vector2(735, 850), -90.0, Vector2(2.75, 3.0)], smooth = true,
		figure = [[-34, 0], [10, -64], [82, -104], [178, -112], [150, -66], [258, 2], [156, 62], [190, 112], [84, 102],
				[12, 62], [-34, 0]]},
	Elements.TORMENTA: {at = Vector2(735, 875), grow = Vector2(0.26, 0.42), half = Vector2(135, 145), name_at = Vector2(600, 1046),
		skills = [Vector2(-100, 290), Vector2(-450, 60), Vector2(370, 150), Vector2(-330, -210), Vector2(430, -180), Vector2(40, -300)],
		paths = [[-176, -164, -148], [-128, -118, -104], [-84, -74, -60], [-46, -40, -30]],
		small = [Vector2(735, 752), 90.0, Vector2(1.3, 1.9)], big = [Vector2(735, 810), -90.0, Vector2(2.9, 3.4)], smooth = false,
		figure = []},
}
## A ordem das habilidades em roda, para ligar cada uma à vizinha no céu de fora.
const AROUND: Array[StringName] = [&"r", &"e", Elements.MARK, Elements.ATTACK, Elements.DASH, &"q"]
## Estrelas em que o nome vai em cima, para a linha não passar por ele: [de quem, caminho, passo].
const NAME_ABOVE := [[Elements.TORMENTA, 3, 1]]

static var _figures := {}


static func at(owner: StringName) -> Vector2:
	return CHARTS[owner].at


## A habilidade no céu de fora e dentro da constelação.
static func skill_outside(owner: StringName, skill: StringName) -> Vector2:
	var chart: Dictionary = CHARTS[owner]
	return chart.at + chart.skills[Elements.SKILLS.find(skill)] * chart.grow


static func skill_inside(owner: StringName, skill: StringName) -> Vector2:
	return MIDDLE[1] + CHARTS[owner].skills[Elements.SKILLS.find(skill)]


static func star(owner: StringName, path: int, step: int) -> Vector2:
	return MIDDLE[2] + Vector2.from_angle(deg_to_rad(CHARTS[owner].paths[path][step])) * RINGS[2][step].x


## O meio da nuvem que tinge o céu em volta de cada constelação.
static func cloud(owner: StringName) -> Vector2:
	if owner in Elements.ORDER:
		return MIDDLE[0] + Vector2.from_angle(deg_to_rad({Elements.FOGO: -90.0, Elements.RAIO: 148.0}.get(owner, 32.0))) * Vector2(405, 324)
	var sum := Vector2.ZERO
	var strokes := figure(owner, false)
	for line: PackedVector2Array in strokes:
		sum += line[line.size() / 2]
	return sum / strokes.size()


## Os traços do desenho atrás de uma constelação: como ela é lá fora ou, em pé e grande,
## dentro dela. Os dois têm os mesmos pontos: dá para ir de um ao outro.
static func figure(owner: StringName, inside: bool) -> Array[PackedVector2Array]:
	var id := [owner, inside]
	if not _figures.has(id):
		var chart: Dictionary = CHARTS[owner]
		var spot: Array = chart.big if inside else chart.small
		var axis := Vector2.from_angle(deg_to_rad(spot[1]))
		var side := -axis.orthogonal()
		var out: Array[PackedVector2Array] = []
		for line: Array in _strokes_of(owner) if chart.figure.is_empty() else [chart.figure]:
			var points := PackedVector2Array(line.map(func(p: Array) -> Vector2:
				return spot[0] + axis * p[0] * spot[2].x + side * p[1] * spot[2].y))
			out.append(_smooth(points) if chart.smooth else points)
		_figures[id] = out
	return _figures[id]


## Desenhos que saem de conta: o floco, o sol e o redemoinho.
static func _strokes_of(owner: StringName) -> Array:
	var out: Array = []
	match owner:
		Elements.GELO:
			for i in 6:
				var tip := func(k: float, turn := 0.0) -> Array:
					var p := Vector2(372, 0) + Vector2.from_angle(TAU * i / 6.0 + turn) * 270.0 * k
					return [p.x, p.y]
				out.append([tip.call(0.1), tip.call(1.0)])
				for k: float in [0.34, 0.56, 0.76]:
					out.append([tip.call(k + 0.17, 0.32), tip.call(k), tip.call(k + 0.17, -0.32)])
		Elements.PLASMA:
			var ring: Array = []
			for i in 37:
				var a := TAU * i / 36.0
				ring.append([104 + cos(a) * 112.0, sin(a) * 100.0])
				if i % 3 == 0:
					var far := Vector2(158, 141) if i % 6 == 0 else Vector2(140, 125)
					out.append([[104 + cos(a) * 124.0, sin(a) * 111.0], [104 + cos(a) * far.x, sin(a) * far.y]])
			out.append(ring)
		Elements.TORMENTA:
			for arm in 3:
				var line: Array = []
				for i in 26:
					var a := TAU * (arm / 3.0 + i / 26.0 * 0.8)
					var r := 14.0 + i * 4.2
					line.append([100 + cos(a) * r, sin(a) * r * 0.8])
				out.append(line)
	return out


static func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 2, points.size() - 1)]
		for k in 8:
			out.append(points[i].cubic_interpolate(points[i + 1], before, after, k / 8.0))
	out.append(points[-1])
	return out
