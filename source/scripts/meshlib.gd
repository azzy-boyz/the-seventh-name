extends RefCounted
# Builds one skinned, vertex-coloured mesh out of simple lofts.
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var bo := PackedInt32Array()
var we := PackedFloat32Array()
var ix := PackedInt32Array()

static func ring(center: Vector3, rx: float, rz: float, b0: int, b1: int = -1, w: float = 0.0) -> Array:
	return [center, Vector3(rx, 0, 0), Vector3(0, 0, rz), b0, (b0 if b1 < 0 else b1), w]

func loft(rings: Array, col: Color, seg := 14, kind := 0.0, line := 1.0, power := 2.0, col2 = null) -> void:
	var start := v.size()
	var rc := rings.size()
	var pw := 2.0 / power
	for r in rc:
		var R: Array = rings[r]
		var cc: Color = col if col2 == null else col.lerp(col2, float(r) / (rc - 1))
		for s in seg:
			var a := TAU * s / seg
			var ca := cos(a); var sa := sin(a)
			var x: float = sign(ca) * pow(absf(ca), pw)
			var y: float = sign(sa) * pow(absf(sa), pw)
			_vert(R[0] + R[1] * x + R[2] * y, cc, kind, line, R[3], R[4], R[5])
	var c0 := v.size(); _vert(rings[0][0], col, kind, line, rings[0][3], rings[0][4], rings[0][5])
	var L: Array = rings[rc - 1]
	var c1 := v.size(); _vert(L[0], col if col2 == null else col2, kind, line, L[3], L[4], L[5])
	var tris := PackedInt32Array()
	for r in rc - 1:
		for s in seg:
			var a := start + r * seg + s
			var b := start + r * seg + (s + 1) % seg
			var d := a + seg
			var e := b + seg
			tris.append_array([a, b, e, a, e, d])
	for s in seg:
		tris.append_array([c0, start + (s + 1) % seg, start + s])
		var q := start + (rc - 1) * seg
		tris.append_array([c1, q + s, q + (s + 1) % seg])
	_finish(start, tris)

func _vert(p: Vector3, col: Color, kind: float, line: float, b0: int, b1: int, w: float) -> void:
	v.append(p); n.append(Vector3.ZERO); c.append(col); uv.append(Vector2(kind, line))
	bo.append_array([b0, b1, 0, 0]); we.append_array([1.0 - w, w, 0, 0])

func _finish(start: int, tris: PackedInt32Array) -> void:
	# signed volume decides the winding so that faces always point outwards
	var o := v[start]
	var vol := 0.0
	for i in range(0, tris.size(), 3):
		vol += (v[tris[i]] - o).dot((v[tris[i + 1]] - o).cross(v[tris[i + 2]] - o))
	for i in range(0, tris.size(), 3):
		var a := tris[i]; var b := tris[i + 1]; var d := tris[i + 2]
		if vol > 0.0:
			var t := b; b = d; d = t
		ix.append_array([a, b, d])
		var fn := (v[d] - v[a]).cross(v[b] - v[a])
		n[a] += fn; n[b] += fn; n[d] += fn
	for i in range(start, v.size()):
		n[i] = n[i].normalized() if n[i].length_squared() > 1e-16 else Vector3.UP

func ball(center: Vector3, r: Vector3, b: int, col: Color, kind := 0.0, seg := 12, line := 1.0) -> void:
	var rr := []
	for i in 9:
		var a := PI * (0.04 + 0.92 * i / 8.0)
		rr.append(ring(center + Vector3(0, -cos(a) * r.y, 0), sin(a) * r.x, sin(a) * r.z, b))
	loft(rr, col, seg, kind, line)

func box(xf: Transform3D, size: Vector3, b: int, col: Color, kind := 0.0, line := 1.0, taper := 1.0) -> void:
	var h := size * 0.5
	var start := v.size()
	var tris := PackedInt32Array()
	var P := []
	for y in [-1, 1]:
		var k: float = 1.0 if y < 0 else taper
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			P.append(xf * Vector3(q[0] * h.x * k, y * h.y, q[1] * h.z * k))
	for f in [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
		var s := v.size()
		for i in f: _vert(P[i], col, kind, line, b, b, 0.0)
		tris.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
	_finish(start, tris)

# curved tapering lock of hair / horn / flame
func spike(base: Vector3, dir: Vector3, length: float, w: float, t: float, bend: Vector3, b: int, col: Color, col2 = null, kind := 0.0, line := 1.0) -> void:
	var rr := []
	var p := base
	var d := dir.normalized()
	var steps := 6
	for i in steps + 1:
		var f := float(i) / steps
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.FORWARD).normalized()
		var up := side.cross(d).normalized()
		var k := (1.0 - pow(f, 1.6)) * (0.75 + 0.5 * sin(f * PI)) + 0.012
		rr.append([p, side * w * k, up * t * k, b, b, 0.0])
		p += d * length / steps
		d = (d + bend / steps).normalized()
	loft(rr, col, 7, kind, line, 2.0, col2)

func commit(skinned := true) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	if skinned:
		arr[Mesh.ARRAY_BONES] = bo; arr[Mesh.ARRAY_WEIGHTS] = we
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
