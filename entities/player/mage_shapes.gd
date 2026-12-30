@tool
extends RefCounted
## Formas dos magos, feitas por código: panos, chifres, cristais, asas. As que têm mais
## de um tom levam a cor nos vértices (peça branca + cor do vértice).
##
## Ângulos em volta do corpo: 0 = frente (+Z), 90 = esquerda do mago (+X).
##
## Sem class_name de propósito: quem usa faz preload deste arquivo.


## Superfície de uma função. `f(u, v)` devolve o ponto: `u` dá a volta (0 a 1) e `v`
## desce (0 a 1). `tint(u, v)` devolve a cor. `inside` > 0 desenha também o avesso,
## escurecido nessa proporção, ou na cor `lining` (o forro), se vier uma.
static func surf(f: Callable, nu: int, nv: int, tint := Callable(), inside := 0.0, lining := Color(0, 0, 0, 0)) -> ArrayMesh:
	var points: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for j in nv + 1:
		var row := PackedVector3Array()
		var shades := PackedColorArray()
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			row.append(f.call(u, v))
			shades.append((tint.call(u, v) as Color).srgb_to_linear() if tint.is_valid() else Color.WHITE)
		points.append(row)
		colors.append(shades)
	var cover := lining.srgb_to_linear()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in (2 if inside > 0.0 else 1):
		st.set_smooth_group(side)
		var dark := 1.0 if side == 0 or lining.a > 0.0 else 1.0 - inside
		for j in nv:
			for i in nu:
				var quad := [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]
				if side == 1:
					quad.reverse()
				for q: Array in quad:
					var c := colors[q[0]][q[1]]
					if side == 1 and lining.a > 0.0:
						c = cover
					st.set_color(Color(c.r * dark, c.g * dark, c.b * dark))
					st.add_vertex(points[q[0]][q[1]])
	st.generate_normals()
	return st.commit()


## Peça girada em volta do eixo. `profile` = [raio, altura] de cima para baixo. `from` e
## `to` abrem um arco (manto aberto); `ripple` e `folds` = dobras do pano, mais fortes
## embaixo; `flat_z` achata de frente para trás.
static func lathe(profile: Array, seg := 14, from := 0.0, to := 360.0, ripple := 0.0, folds := 7, flat_z := 1.0,
		inside := 0.0) -> ArrayMesh:
	var n := profile.size() - 1
	return surf(func(u: float, v: float) -> Vector3:
		var k := mini(int(v * n), n - 1)
		var a: Array = profile[k]
		var b: Array = profile[k + 1]
		var t := v * n - k
		var angle := deg_to_rad(lerpf(from, to, u))
		var r: float = lerpf(a[0], b[0], t) + ripple * v * cos(angle * folds)
		return Vector3(sin(angle) * r, lerpf(a[1], b[1], t), cos(angle) * r * flat_z), seg, n, Callable(), inside)


## Pano entre duas beiradas: `left` e `right` são os pontos de cada lado, de cima para
## baixo. `belly` estufa o meio (na direção dada). `tint(u, v)` pinta.
static func cloth(left: Array, right: Array, nu := 4, nv := 8, tint := Callable(), inside := 0.4, belly := Vector3.ZERO) -> ArrayMesh:
	return surf(func(u: float, v: float) -> Vector3:
		return along(left, v).lerp(along(right, v), u) + belly * sin(PI * u) * sin(PI * minf(v + 0.15, 1.0)), nu, nv, tint, inside)


## Ponto em `t` (0 a 1) da curva que passa por todos os `points`.
static func along(points: Array, t: float) -> Vector3:
	var n := points.size()
	var k := clampi(int(t * (n - 1)), 0, n - 2)
	return (points[k] as Vector3).cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, n - 1)], t * (n - 1) - k)


## Tubo que segue uma curva: chifre, rabo, gancho, ponta de chapéu, osso de asa.
## `points` são os pontos por onde passa e `radii` o raio em cada um; `colors` (opcional)
## dá um tom por ponto.
static func tube(points: Array, radii: Array, sides := 7, sub := 3, colors: Array = [], flat := false) -> ArrayMesh:
	var path := PackedVector3Array()
	var sizes := PackedFloat32Array()
	var shades := PackedColorArray()
	var n := points.size()
	for i in n - 1:
		for s in sub:
			var t := float(s) / sub
			path.append((points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, n - 1)], t))
			sizes.append(lerpf(radii[i], radii[i + 1], t))
			shades.append((colors[i] as Color).lerp(colors[i + 1], t) if colors.size() == n else Color.WHITE)
	path.append(points[-1])
	sizes.append(radii[-1])
	shades.append(colors[-1] if colors.size() == n else Color.WHITE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1 if flat else 0)
	var rings: Array[PackedVector3Array] = []
	var last := path.size() - 1
	# o anel de cada ponto nasce do anterior, para o tubo não torcer
	var side := Vector3.ZERO
	for i in path.size():
		var ahead := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = ahead.cross(Vector3.RIGHT if absf(ahead.x) < 0.8 else Vector3.UP)
		side = (side - ahead * side.dot(ahead)).normalized()
		var up := ahead.cross(side)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * sizes[i])
		rings.append(ring)
	for i in last:
		for k in sides:
			var k2 := (k + 1) % sides
			var middle := (path[i] + path[i + 1]) * 0.5
			_facing(st, rings[i][k], rings[i][k2], rings[i + 1][k2], middle, shades[i], shades[i], shades[i + 1])
			_facing(st, rings[i][k], rings[i + 1][k2], rings[i + 1][k], middle, shades[i], shades[i + 1], shades[i + 1])
	# as duas pontas fechadas
	for e: Array in [[0, 1], [last, last - 1]]:
		if sizes[e[0]] > 0.002:
			for k in sides:
				_facing(st, path[e[0]], rings[e[0]][k], rings[e[0]][(k + 1) % sides], path[e[1]], shades[e[0]], shades[e[0]], shades[e[0]])
	st.generate_normals()
	return st.commit()


## Cristal facetado que nasce na origem e aponta para cima: `low` na base, `high` na
## ponta. `belly` = altura (0 a 1) da parte mais larga; `lean` entorta a ponta; `mid` = a cor da barriga.
static func crystal(length: float, radius: float, low: Color, high: Color, sides := 5, belly := 0.28, base := 0.55,
		lean := Vector3.ZERO, mid := Color(0, 0, 0, 0)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bottom := PackedVector3Array()
	var middle := PackedVector3Array()
	for k in sides:
		var a := TAU * (k + 0.25) / sides
		var out := Vector3(cos(a), 0.0, sin(a)) * radius
		bottom.append(out * base)
		middle.append(out + Vector3.UP * length * belly + lean * belly * belly)
	var top := Vector3.UP * length + lean
	var core := Vector3.UP * length * belly
	var half := mid if mid.a > 0.0 else low.lerp(high, 0.55)
	for k in sides:
		var k2 := (k + 1) % sides
		_facing(st, bottom[k], bottom[k2], middle[k2], core, low, low, half)
		_facing(st, bottom[k], middle[k2], middle[k], core, low, half, half)
		_facing(st, middle[k], middle[k2], top, core * 0.9, half, half, high)
		_facing(st, Vector3.ZERO, bottom[k], bottom[k2], core, low, low, low)
	st.generate_normals()
	return st.commit()


## Membrana de asa: um leque de panos entre os ossos que saem de `root`. A beirada entre
## duas pontas entra para dentro (`scallop`). Vale para os dois lados.
static func membrane(root: Vector3, tips: Array, scallop: float, near: Color, far: Color, steps := 4) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c0 := near.srgb_to_linear()
	var c1 := far.srgb_to_linear()
	for i in tips.size() - 1:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[i + 1]
		var edge := PackedVector3Array()
		for s in steps + 1:
			var t := float(s) / steps
			var p := a.lerp(b, t)
			edge.append(p.lerp(root, scallop * sin(PI * t)))
		for s in steps:
			for side in 2:
				st.set_smooth_group(i * 2 + side)
				var tri := [[root, c0], [edge[s], c1], [edge[s + 1], c1]]
				if side == 1:
					tri.reverse()
				for v: Array in tri:
					st.set_color(v[1])
					st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()


## Triângulo com a frente virada para fora de `center`.
static func _facing(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	if (a - c).cross(a - b).dot((a + b + c) / 3.0 - center) < 0.0:
		var p := b
		b = c
		c = p
		var q := cb
		cb = cc
		cc = q
	for v: Array in [[a, ca], [b, cb], [c, cc]]:
		st.set_color((v[1] as Color).srgb_to_linear())
		st.add_vertex(v[0])
