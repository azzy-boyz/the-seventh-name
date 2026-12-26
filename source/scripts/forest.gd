extends Node3D
# The forest that closes in around every fight: cedars, broadleaf trees, maples, ferns, grass, rocks and mushrooms.
# Everything repeats a few meshes through MultiMeshes, cut into slices along the road so that only nearby slices are drawn.
const M = preload("res://scripts/meshlib.gd")
const CLEAR := [60.0, 105.0, 150.0]
const SLICE := 26.0
var w; var rng := RandomNumberGenerator.new()
var leafm: ShaderMaterial; var grassm: ShaderMaterial; var barkm: ShaderMaterial; var farm: ShaderMaterial
var bins := {}; var small := []; var far_ := []; var big := []

func setup(world) -> void:
	var t0 := Time.get_ticks_msec(); w = world; rng.seed = 21
	leafm = ShaderMaterial.new(); leafm.shader = load("res://shaders/leaf.gdshader"); leafm.set_shader_parameter("tex", load("res://art/leaves.png"))
	grassm = ShaderMaterial.new(); grassm.shader = load("res://shaders/grass.gdshader"); grassm.set_shader_parameter("noise", w.noise)
	barkm = w.mat
	farm = w.mat.duplicate(); farm.next_pass = null
	var cedar := [_cedar(3), _cedar(8)]; var broad := [_broad(5), _broad(12), _broad(31)]; var maple := [_maple(2), _maple(9)]
	var fern := _fern(); var bush := _bush(); var far := _far_tree(); var tuft := _tuft(); var shroom := _shroom()
	# trees that frame the fights
	var spots := [Vector2(29, 6), Vector2(-29, 0)]
	for d in [[1.6, 0], [2, 3], [-1.6, 0], [-2, 3]]: spots.append(Vector2(29 * signf(d[0]) + d[0], (6 if d[0] > 0 else 0) + d[1]))
	for a in [.42, .72, 1.02, 1.95, 2.7, -.42, -.72, -1.02, -1.95, -2.7]: # old trees leaning over the courtyard
		var q := Vector3(sin(a), 0, cos(a)) * 26.8
		if _room(q.x, q.z) < -.5: continue
		spots.append(Vector2(q.x, q.z)); var j := spots.size() % 3; _put("broad%d" % j, broad[j][0], broad[j][1], q, rng.randf_range(1.45, 1.8), Color(1, 1.05, .95))
	for i in 2600:
		var z := rng.randf_range(-62, 262); var x: float = w.path_x(z) + rng.randf_range(-46, 46)
		var room := _room(x, z)
		if room < 1.0: continue
		var gap := 3.4 if room < 12 else 4.4; var ok := true
		for s in spots: if absf(s.x - x) < gap and absf(s.y - z) < gap * (1.0 if s.y != 0.0 and s.y != 6.0 else 1.5): ok = false; break
		if not ok: continue
		spots.append(Vector2(x, z)); var p := Vector3(x, 0, z); var cold := smoothstep(150.0, 185.0, z); var teal := smoothstep(50.0, 140.0, z)
		var hue := Color(rng.randf_range(.85, 1.1), rng.randf_range(.9, 1.12), rng.randf_range(.8, 1.05)).lerp(Color(.62, .95, 1.35), teal * .7).lerp(Color(2.1, 1.75, 2.6), cold * rng.randf_range(.55, 1.0))
		var q := rng.randf()
		if room > 24.0: _put("far", far, null, p, rng.randf_range(.9, 1.4), Color.WHITE.lerp(Color(.8, 1.0, 1.3), teal), true)
		elif q < .14 + .22 * (1.0 - smoothstep(20.0, 60.0, z)) and room < 9.0 and cold < .3: _put("maple%d" % (i % 2), maple[i % 2][0], maple[i % 2][1], p, rng.randf_range(.95, 1.35), Color(rng.randf_range(.85, 1.1), rng.randf_range(.75, 1.5), 1))
		elif q < .58 and cold < .5: _put("broad%d" % (i % 3), broad[i % 3][0], broad[i % 3][1], p, rng.randf_range(.9, 1.35), hue)
		else: _put("cedar%d" % (i % 2), cedar[i % 2][0], cedar[i % 2][1], p, rng.randf_range(.8, 1.3), hue)
	# two sacred giants beside the shrine
	for k in [-1, 1]: _put("cedar%d" % (0 if k < 0 else 1), cedar[0 if k < 0 else 1][0], cedar[0 if k < 0 else 1][1], Vector3(29.0 * k, 0, 3.0 + k * 3), 2.1, Color(.95, 1.0, .9)); _rope(Vector3(29.0 * k, 0, 3.0 + k * 3))
	# undergrowth
	for i in 1500:
		var z := rng.randf_range(-34, 236); var x: float = w.path_x(z) + rng.randf_range(-24, 24); var room := _room(x, z)
		if room < -2.6 or room > 15: continue
		if room < .2 and rng.randf() < .55: continue
		var cold := smoothstep(150.0, 185.0, z); var teal := smoothstep(50.0, 140.0, z); var c := Color(rng.randf_range(.8, 1.15), rng.randf_range(.9, 1.15), 1).lerp(Color(.6, .95, 1.4), teal * .7).lerp(Color(1.9, 1.7, 2.4), cold * .8)
		if rng.randf() < .6: _put("fern", null, fern, Vector3(x, 0, z), rng.randf_range(.7, 1.35), c, false, true)
		else: _put("bush", null, bush, Vector3(x, 0, z), rng.randf_range(.6, 1.25), c, false, true)
	for i in 13000:
		var z := rng.randf_range(-26, 192); var x: float = w.path_x(z) + rng.randf_range(-17, 17) * (1.0 if z > 24 else 1.5); var room := _room(x, z)
		if room < -4.4 or room > 7 or (z < 22 and Vector2(x, z).length() < rng.randf_range(8.0, 15.0)): continue
		if absf(x - w.path_x(z)) < 2.9 and z > 20: continue
		var bad := false
		for c in CLEAR: if Vector2(x - w.path_x(c), z - c).length() < rng.randf_range(6.5, 9.5): bad = true
		if bad: continue
		_put("tuft", null, tuft, Vector3(x, 0, z), rng.randf_range(.7, 1.5), Color(rng.randf_range(.8, 1.2), 1, 1).lerp(Color(.6, .95, 1.6), smoothstep(50.0, 150.0, z) * .8), false, true, grassm)
	for i in 130:
		var z := rng.randf_range(-22, 186); var x: float = w.path_x(z) + rng.randf_range(-16, 16) * (1.0 if z > 24 else 1.6); var room := _room(x, z)
		if room < -.6 or room > 8: continue
		_put("shroom", shroom, null, Vector3(x, 0, z), rng.randf_range(.7, 1.6), Color.WHITE, false, true)
	_rocks(); _shafts(); _flush()
	if OS.get_environment("SHOT") != "": print("FOREST ms ", Time.get_ticks_msec() - t0)

# metres of space between a point and the nearest place where people fight or walk; below 0 is inside it
func _room(x: float, z: float) -> float:
	var r := Vector2(x, z).length() - 25.2
	r = minf(r, Vector2(x, z - 205).length() - 26.0)
	if z > 14 and z < 192:
		r = minf(r, absf(x - w.path_x(z)) - 7.6)
		for c in CLEAR: r = minf(r, Vector2(x - w.path_x(c), z - c).length() - 13.0)
	for h in [[0, -31, 15, 10], [-27, -20, 10, 9], [27, -20, 10, 9], [0, 249, 16, 11], [-33, 229, 10, 9], [33, 229, 10, 9], [0, 234, 8, 5]]: # halls
		r = minf(r, maxf(absf(x - h[0]) - h[2], absf(z - h[1]) - h[3]))
	return r

func _put(key: String, solid, leaves, p: Vector3, s: float, col: Color, far := false, tiny := false, lm = null) -> void:
	var k := "%s|%d" % [key, int(floor((p.z + 80.0) / SLICE))]
	if not bins.has(k): bins[k] = {"solid": solid, "leaves": leaves, "t": [], "c": [], "far": far, "tiny": tiny, "lm": lm if lm else leafm}
	bins[k].t.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(.92, 1.12), s)), p)); bins[k].c.append(col)

func _flush() -> void:
	for k in bins:
		var b: Dictionary = bins[k]
		for part in ["solid", "leaves"]:
			if b[part] == null: continue
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = b[part]; mm.instance_count = b.t.size()
			for i in b.t.size(): mm.set_instance_transform(i, b.t[i]); mm.set_instance_color(i, b.c[i] if part == "leaves" or b.far else Color.WHITE)
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.material_override = b.lm if part == "leaves" else (farm if b.far else barkm); add_child(n)
			if b.tiny: small.append(n)
			elif not b.far: big.append(n)
			if b.far: far_.append(n)
	bins.clear()

func tick(focus: Vector3) -> void: grassm.set_shader_parameter("who", focus)
func quality(high: bool, phone: bool) -> void:
	var k := 1.0 if not phone and high else (.6 if not phone else (.42 if high else .22))
	for n in big: n.visibility_range_end = (112.0 if high else 80.0) if not phone else (62.0 if high else 44.0)
	for n in small: n.visibility_range_end = (58.0 if high else 42.0) if not phone else 34.0
	for n in small: n.multimesh.visible_instance_count = int(n.multimesh.instance_count * k)
	for n in far_: n.visible = high or not phone

# ---------- meshes ----------
class Leaves:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	func quad(o: Vector3, x: Vector3, y: Vector3, nor: Vector3, col: Color, cell: Vector2, sway := 1.0, nor2 = null) -> void:
		var s := v.size()
		for k in [[-1, 0], [1, 0], [1, 1], [-1, 1]]:
			v.append(o + x * k[0] + y * k[1]); n.append((nor if nor2 == null or k[1] == 0 else nor2).normalized()); c.append(col); uv.append((cell + Vector2(.02 + .96 * (k[0] * .5 + .5), .98 - .96 * k[1])) * .5); uv2.append(Vector2(sway, 0))
		ix.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
	func done() -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func _dir() -> Vector3:
	var y := rng.randf_range(-1, 1); var a := rng.randf() * TAU; var r := sqrt(1.0 - y * y); return Vector3(cos(a) * r, y, sin(a) * r)

# a ball of leaf cards whose normals point away from its centre, so it shades as one soft mass
func _clump(L: Leaves, o: Vector3, r: Vector3, n: int, size: float, lo: Color, hi: Color, cell: Vector2) -> void:
	for i in n:
		var d := _dir(); d.y = d.y * .9 + .1; var p := o + d * r * rng.randf_range(.62, 1.0)
		var f := (d + Vector3(rng.randf_range(-.6, .6), rng.randf_range(-.3, .6), rng.randf_range(-.6, .6))).normalized(); var x := f.cross(Vector3.UP if absf(f.y) < .9 else Vector3.RIGHT).normalized().rotated(f, rng.randf() * TAU); var y := x.cross(f)
		var s := size * rng.randf_range(.75, 1.2)
		L.quad(p - y * s, x * s, y * s * 2.0, d + Vector3(0, .25, 0), lo.lerp(hi, clampf(d.y * .5 + .5 + rng.randf_range(-.15, .15), 0, 1)), cell)

func _trunk(m, h: float, r: float, bend: Vector3, col: Color, roots := 7) -> Array:
	var rr := []; var pts := []
	for i in 10:
		var f := i / 9.0; var p := Vector3(0, h * f, 0) + bend * f * f + Vector3(sin(f * 7.0) * .12, 0, cos(f * 6.0) * .12) * r * 2.0
		var rad := r * (1.0 - f * .72) * (1.0 + .75 * pow(1.0 - f, 9.0)); rr.append(M.ring(p, rad, rad * .94, 0)); pts.append(p)
	m.loft(rr, Color("44603f"), 10, 0.0, 1.0, 2.0, col)
	for i in roots:
		var a := TAU * i / roots + rng.randf_range(-.3, .3); var d := Vector3(cos(a), 0, sin(a))
		m.spike(d * r * .75 + Vector3(0, r * 1.15, 0), d + Vector3(0, -.45, 0), r * rng.randf_range(2.6, 4.2), r * .34, r * .3, Vector3(0, -.12, 0), 0, Color("3f5a3c"), Color("35443a"))
	return pts

func _cedar(sd: int) -> Array:
	rng.seed = sd; var m := M.new(); var L := Leaves.new(); var h := 19.0; var bark := Color("4a3a44")
	var pts := _trunk(m, h, .82, Vector3(rng.randf_range(-.8, .8), 0, rng.randf_range(-.8, .8)), bark, 8)
	for i in 7: var a := rng.randf() * TAU; m.spike(pts[3 + i % 5], Vector3(cos(a), .1, sin(a)), rng.randf_range(1.4, 2.8), .1, .1, Vector3(0, -.3, 0), 0, bark)
	for t in 9:
		var f := t / 8.0; var y := lerpf(7.0, h + .4, f); var c: Vector3 = pts[mini(9, int(y / h * 9))]; var n := 13 - t; var len_ := lerpf(5.0, 1.6, f)
		for i in n:
			var a := TAU * i / n + t * .7 + rng.randf_range(-.2, .2); var d := Vector3(cos(a), 0, sin(a)); var o := Vector3(c.x, y + rng.randf_range(-.5, .5), c.z); var side := d.cross(Vector3.UP); var l := len_ * rng.randf_range(.8, 1.15)
			var lo := Color("1f4a34").lerp(Color("2f6a40"), f); var hi := Color("3f8a4a").lerp(Color("5aa858"), f)
			L.quad(o, side * l * .42, d * l * .55 + Vector3(0, .12 * l, 0), d * .4 + Vector3(0, .8, 0), lo, Vector2(0, 1), .5)
			L.quad(o + d * l * .3, side * l * .46, d * l * .62 + Vector3(0, -.42 * l, 0), d + Vector3(0, .35, 0), hi, Vector2(0, 1), 1.2)
	return [m.commit(false), L.done()]

func _broad(sd: int) -> Array:
	rng.seed = sd; var m := M.new(); var L := Leaves.new(); var bark := Color("54434a"); var h := 7.0
	var bend := Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8)); var pts := _trunk(m, h, .5, bend, bark, 6)
	var lo := Color("1f4d33"); var hi := Color("6fae4c")
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf_range(-.3, .3); var o: Vector3 = pts[5 + i % 4]; var d := Vector3(cos(a), rng.randf_range(.35, .9), sin(a)); var l := rng.randf_range(2.6, 4.4)
		m.spike(o, d, l, .17, .17, Vector3(0, .3, 0), 0, bark); var e := o + d.normalized() * l * .95 + Vector3(0, .4, 0); var r := rng.randf_range(1.5, 2.3)
		_clump(L, e, Vector3(r, r * .68, r), 26, .82, lo, hi, Vector2(0, 0))
	_clump(L, pts[9] + Vector3(0, 1.7, 0), Vector3(2.7, 1.7, 2.7), 44, .9, lo, hi.lightened(.08), Vector2(0, 0))
	for i in 5: # hanging vines
		var a := rng.randf() * TAU; var o: Vector3 = pts[8] + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 3.2) + Vector3(0, .3, 0); m.loft([M.ring(o, .025, .025, 0), M.ring(o - Vector3(.1, rng.randf_range(1.5, 3.0), 0), .015, .015, 0)], Color("3f6a3c"), 4, 0.0, .5)
	return [m.commit(false), L.done()]

func _maple(sd: int) -> Array:
	rng.seed = sd; var m := M.new(); var L := Leaves.new(); var bark := Color("3d2a34"); var pts := _trunk(m, 4.6, .34, Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), bark, 5)
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-.3, .3); var o: Vector3 = pts[4 + i % 5]; var d := Vector3(cos(a), rng.randf_range(.3, .8), sin(a)); var l := rng.randf_range(1.8, 3.2)
		m.spike(o, d, l, .11, .11, Vector3(0, .2, 0), 0, bark); var r := rng.randf_range(1.1, 1.7)
		_clump(L, o + d.normalized() * l * .95 + Vector3(0, .3, 0), Vector3(r, r * .55, r), 22, .66, Color("7a1426"), Color("ee4a34"), Vector2(1, 0))
	_clump(L, pts[9] + Vector3(0, .9, 0), Vector3(1.9, 1.1, 1.9), 30, .7, Color("8a1828"), Color("ff6a3c"), Vector2(1, 0))
	return [m.commit(false), L.done()]

func _far_tree() -> ArrayMesh:
	rng.seed = 5; var m := M.new(); m.loft([M.ring(Vector3.ZERO, .9, .9, 0), M.ring(Vector3(0, 2, 0), .55, .55, 0), M.ring(Vector3(0, 20, 0), .25, .25, 0)], Color("26443c"), 6, 0.0, 0.0)
	for i in 6: var y := 6.5 + i * 2.7; var r := 4.2 - i * .55; m.loft([M.ring(Vector3(0, y, 0), r, r, 0), M.ring(Vector3(0, y + 1.0, 0), r * .55, r * .55, 0), M.ring(Vector3(0, y + 3.4, 0), .1, .1, 0)], Color("1f4a3a").lerp(Color("2f6a4a"), i / 5.0), 9, 0.0, 0.0)
	return m.commit(false)

func _fern() -> ArrayMesh:
	rng.seed = 6; var L := Leaves.new()
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-.2, .2); var d := Vector3(cos(a), 0, sin(a)); var s := d.cross(Vector3.UP); var l := rng.randf_range(.8, 1.15); var c := Color("2f7a42").lerp(Color("63b350"), rng.randf())
		L.quad(Vector3.ZERO, s * l * .27, (d * .62 + Vector3(0, .78, 0)) * l, Vector3(0, 1, 0) - d * .2, c, Vector2(1, 1), .6, Vector3(0, 1, 0) + d * .7)
	return L.done()
func _bush() -> ArrayMesh:
	rng.seed = 7; var L := Leaves.new(); _clump(L, Vector3(0, .5, 0), Vector3(.85, .55, .85), 20, .5, Color("1c4a30"), Color("5f9f48"), Vector2(0, 0)); _clump(L, Vector3(.7, .35, .3), Vector3(.5, .4, .5), 9, .42, Color("1c4a30"), Color("5f9f48"), Vector2(0, 0)); return L.done()

func _tuft() -> ArrayMesh:
	rng.seed = 8; var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for i in 9:
		var a := rng.randf() * TAU; var o := Vector3(rng.randf_range(-.22, .22), 0, rng.randf_range(-.22, .22)); var d := Vector3(cos(a), 0, sin(a)); var s := d.cross(Vector3.UP) * .028; var h := rng.randf_range(.26, .56); var b := v.size(); var col := Color("2f7a3c").lerp(Color("7fbf4e"), rng.randf())
		for k in [[-1, 0.0], [1, 0.0], [-.8, .5], [.8, .5], [0, 1.0]]: v.append(o + s * k[0] + d * h * .5 * k[1] * k[1] + Vector3(0, h * k[1], 0)); n.append(Vector3.UP); c.append(col); uv.append(Vector2(.5, k[1]))
		ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2, b + 2, b + 3, b + 4])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

func _shroom() -> ArrayMesh:
	rng.seed = 9; var m := M.new()
	for i in 5:
		var p := Vector3(rng.randf_range(-.35, .35), 0, rng.randf_range(-.35, .35)); var h := rng.randf_range(.14, .4); var r := h * .42
		m.loft([M.ring(p, r * .28, r * .28, 0), M.ring(p + Vector3(0, h, 0), r * .2, r * .2, 0)], Color("cfe8c8"), 6, 0.0, .5)
		m.loft([M.ring(p + Vector3(0, h * .92, 0), r, r, 0), M.ring(p + Vector3(0, h * 1.12, 0), r * .8, r * .8, 0), M.ring(p + Vector3(0, h * 1.3, 0), r * .25, r * .25, 0)], Color("58d8b0"), 9, 1.0, .5)
	return m.commit(false)

func _rope(p: Vector3) -> void: # paper charms on a straw rope, for a tree somebody prays to
	var m := M.new(); var rr := 2.05
	for i in 26:
		var a := TAU * i / 26.0; var a2 := TAU * (i + 1) / 26.0; var y := 3.4 + sin(a * 2.0) * .12
		m.ball(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(.3, .2, .3), 0, Color("d8b878") if i % 2 else Color("c09a5c"), 0.0, 8)
		if i % 4 == 0: for k in 3: m.box(Transform3D(Basis(Vector3.UP, -a + PI * .5), Vector3(cos(a) * (rr + .2), y - .42 - k * .34, sin(a) * (rr + .2)) + Vector3(-sin(a), 0, cos(a)) * (.1 if k % 2 else -.1)), Vector3(.3, .32, .02), 0, Color("f6f2e6"), 0.0, .6)
	w._add(m, p)

func _rocks() -> void:
	for sl in 9:
		var m := M.new(); var n := 0
		for i in 26:
			var z := -28.0 + sl * 24.0 + rng.randf() * 24.0; var x: float = w.path_x(z) + rng.randf_range(-20, 20) * (1.0 if z > 24 else 1.5); var room := _room(x, z)
			if room < -.4 or room > 12 or z > 186: continue
			var s := rng.randf_range(.35, 1.3); var p := Vector3(x, s * .2, z); n += 1
			if i % 9 == 0: # fallen log
				var a := rng.randf() * TAU; var d := Vector3(cos(a), .02, sin(a)); var rr := []
				for k in 6: var q := p + d * (k - 2.5) * 1.1; rr.append([q + Vector3(0, .2, 0), Vector3(0, .42, 0), d.cross(Vector3.UP) * .42, 0, 0, 0.0])
				m.loft(rr, Color("4a3c40"), 9); for k in 4: m.ball(p + d * (k - 1.5) * 1.3 + Vector3(0, .55, 0), Vector3(.6, .16, .38), 0, Color("3f7a44"), 0.0, 8, .5)
			else:
				m.ball(p, Vector3(s * rng.randf_range(.9, 1.3), s * .7, s), 0, Color("5a6470"), 0.0, 7); m.ball(p + Vector3(0, s * .28, 0), Vector3(s * .95, s * .5, s * .85), 0, Color("3f7a48"), 0.0, 8, .6)
		if n: w._add(m)

func _shafts() -> void: # light falling through the leaves
	for i in 30:
		var z := rng.randf_range(-18, 24) if i < 11 else rng.randf_range(28, 180); var side := 1 if i % 2 else -1; var x: float = w.path_x(z) + side * rng.randf_range(4, 9)
		if i < 11: var a := rng.randf() * TAU; x = sin(a) * rng.randf_range(17, 25); z = cos(a) * rng.randf_range(17, 25)
		if z < -17: continue
		var q := QuadMesh.new(); q.size = Vector2(rng.randf_range(1.4, 3.4), 17); var f := MeshInstance3D.new(); f.mesh = q; f.position = Vector3(x, 6.5, z); f.rotation = Vector3(0, PI + rng.randf_range(-.5, .5), .38)
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shaft.gdshader"); sm.set_shader_parameter("seed", i * 1.7); sm.set_shader_parameter("col", Color(.85, .95, .5).lerp(Color(.4, .8, .9), smoothstep(40.0, 130.0, z))); f.material_override = sm; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)
