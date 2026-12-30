extends RefCounted

static func airfoil(m: float, p: float, t: float, count: int) -> PackedVector2Array:
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in count:
		var beta := PI * float(i) / float(count - 1)
		var x := (1.0 - cos(beta)) * 0.5
		var yt := 5.0 * t * (0.2969 * sqrt(x) - 0.1260 * x - 0.3516 * x * x + 0.2843 * x * x * x - 0.1036 * x * x * x * x)
		var yc := 0.0
		var dyc := 0.0
		if m > 0.0 and p > 0.0:
			if x < p:
				yc = m / (p * p) * (2.0 * p * x - x * x)
				dyc = 2.0 * m / (p * p) * (p - x)
			else:
				yc = m / ((1.0 - p) * (1.0 - p)) * ((1.0 - 2.0 * p) + 2.0 * p * x - x * x)
				dyc = 2.0 * m / ((1.0 - p) * (1.0 - p)) * (p - x)
		var theta := atan(dyc)
		upper.append(Vector2(x - sin(theta) * yt, yc + cos(theta) * yt))
		lower.append(Vector2(x + sin(theta) * yt, yc - cos(theta) * yt))
	var loop := PackedVector2Array()
	for i in upper.size():
		loop.append(upper[i])
	for i in range(lower.size() - 2, 0, -1):
		loop.append(lower[i])
	return loop


static func ellipse_profile(count: int, exponent: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in count:
		var a := TAU * float(i) / float(count)
		var c := cos(a)
		var s := sin(a)
		pts.append(Vector2(signf(c) * pow(absf(c), exponent), signf(s) * pow(absf(s), exponent)))
	return pts


static func loft(sections: Array, cap_ends: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = sections.size()
	var m: int = (sections[0]["profile"] as PackedVector2Array).size()
	var points: Array = []
	var refs: Array = []
	for i in n:
		var sec: Dictionary = sections[i]
		var profile: PackedVector2Array = sec["profile"]
		var centroid := Vector2.ZERO
		for pt in profile:
			centroid += pt
		centroid /= float(m)
		var center: Vector3 = sec["center"]
		var ax: Vector3 = sec["ax"]
		var ay: Vector3 = sec["ay"]
		refs.append(center + ax * centroid.x + ay * centroid.y)
		var row: Array = []
		for j in m:
			row.append(center + ax * profile[j].x + ay * profile[j].y)
		points.append(row)
	for i in n:
		for j in m:
			var p: Vector3 = points[i][j]
			var tangent_p := ((points[i][(j + 1) % m] as Vector3) - (points[i][(j - 1 + m) % m] as Vector3)).normalized()
			var tangent_l := ((points[mini(i + 1, n - 1)][j] as Vector3) - (points[maxi(i - 1, 0)][j] as Vector3)).normalized()
			var normal := tangent_l.cross(tangent_p).normalized()
			var outward := (p - (refs[i] as Vector3)).normalized()
			if normal.dot(outward) < 0.0:
				normal = -normal
			_vertex(st, p, normal, Vector2(float(j) / float(m), float(i) / float(n - 1)))
	for i in n - 1:
		for j in m:
			var j2 := (j + 1) % m
			var a := i * m + j
			var b := i * m + j2
			var c := (i + 1) * m + j2
			var d := (i + 1) * m + j
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(a)
			st.add_index(c)
			st.add_index(d)
	if cap_ends and n > 1:
		var first_dir: Vector3 = ((sections[1]["center"] as Vector3) - (sections[0]["center"] as Vector3)).normalized()
		_cap(st, points[0], refs[0], -first_dir, n * m)
		var last_dir: Vector3 = ((sections[n - 1]["center"] as Vector3) - (sections[n - 2]["center"] as Vector3)).normalized()
		_cap(st, points[n - 1], refs[n - 1], last_dir, n * m + m + 1)
	return st.commit()


static func _cap(st: SurfaceTool, row: Array, ref: Vector3, normal: Vector3, base: int) -> void:
	_vertex(st, ref, normal, Vector2(0.5, 0.5))
	for j in row.size():
		_vertex(st, row[j], normal, Vector2(0.5, 0.5))
	for j in row.size():
		st.add_index(base)
		st.add_index(base + 1 + j)
		st.add_index(base + 1 + (j + 1) % row.size())


static func _vertex(st: SurfaceTool, p: Vector3, normal: Vector3, uv: Vector2) -> void:
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(p)
