extends RefCounted
# Procedural character models. Every character shares the same 17-bone body.
const M = preload("res://scripts/meshlib.gd")
enum { HIPS, SPINE, CHEST, NECK, HEAD, UAL, FAL, HAL, UAR, FAR, HAR, THL, SHL, FTL, THR, SHR, FTR }
const NAMES := ["hips", "spine", "chest", "neck", "head", "uaL", "faL", "haL", "uaR", "faR", "haR", "thL", "shL", "ftL", "thR", "shR", "ftR"]
const PARENT := [-1, 0, 1, 2, 3, 2, 5, 6, 2, 8, 9, 0, 11, 12, 0, 14, 15]
const POS := [Vector3(0, .98, 0), Vector3(0, 1.10, 0), Vector3(0, 1.28, 0), Vector3(0, 1.49, 0), Vector3(0, 1.57, 0),
	Vector3(-.2, 1.44, 0), Vector3(-.2, 1.16, 0), Vector3(-.2, .90, 0), Vector3(.2, 1.44, 0), Vector3(.2, 1.16, 0), Vector3(.2, .90, 0),
	Vector3(-.1, .94, 0), Vector3(-.1, .51, 0), Vector3(-.1, .09, 0), Vector3(.1, .94, 0), Vector3(.1, .51, 0), Vector3(.1, .09, 0)]
static var cache := {}

static func get_mesh(kind: String) -> Array:
	if not cache.has(kind):
		cache[kind] = _build(kind)
	return cache[kind]

static func H(s: String) -> Color: return Color(s)

static func _build(kind: String) -> Array:
	var m := M.new()
	var tip := Vector3(.2, .87, -1.08)
	var base := Vector3(.2, .85, -.25)
	match kind:
		"jin": _jin(m)
		"ashigaru": _soldier(m, H("5a63a0"), H("6d2036"), H("3b3d66")); _kasa(m, H("8a6a45")); _katana(m, H("cfd6e6"), H("222"))
		"spear":
			_soldier(m, H("41808a"), H("a8622a"), H("2d4d58")); _kasa(m, H("54343a"))
			m.loft([M.ring(Vector3(.2, .85, .9), .016, .016, HAR), M.ring(Vector3(.2, .85, .899), .016, .016, HAR)], H("5a3a28"), 6)
			_rod(m, Vector3(.2, .85, 1.0), Vector3(.2, .85, -1.15), .017, HAR, H("5a3a28"))
			_blade(m, Vector3(.2, .85, -1.15), .42, .045, 0.0, HAR, H("dfe6f2"))
			m.spike(Vector3(.2, .85, -1.1), Vector3(0, -1, .3), .22, .05, .03, Vector3(0, 0, .5), HAR, H("b01f2e"))
			tip = Vector3(.2, .85, -1.55); base = Vector3(.2, .85, -1.0)
		"archer":
			_soldier(m, H("74559a"), H("c8a24a"), H("44345e")); _hood(m, H("74559a"))
			_bow(m); tip = Vector3(-.2, .85, -.2); base = tip
		"shield", "shield_b":
			_soldier(m, H("6a5a8a"), H("c23a52"), H("54506e")); _kasa(m, H("5e3a48")); _katana(m, H("cfd6e6"), H("222"))
			if kind == "shield":
				m.loft([[Vector3(-.2, .82, -.17), Vector3(.36, 0, 0), Vector3(0, .56, 0), HAL, HAL, 0.0], [Vector3(-.2, .82, -.22), Vector3(.35, 0, 0), Vector3(0, .55, 0), HAL, HAL, 0.0]], H("5a4a64"), 16, 0.0, 1.0, 5.0)
				for y in [-.3, 0.0, .3]: m.box(Transform3D(Basis.IDENTITY, Vector3(-.2, .82 + y, -.225)), Vector3(.68, .05, .03), HAL, H("d8a53a"))
				m.loft([[Vector3(-.2, .82, -.2), Vector3(.13, 0, 0), Vector3(0, .13, 0), HAL, HAL, 0.0], [Vector3(-.2, .82, -.27), Vector3(.1, 0, 0), Vector3(0, .1, 0), HAL, HAL, 0.0]], H("c23a52"), 14)
		"ninja":
			_ninja(m); tip = Vector3(.2, .87, -.78)
		"shion":
			_shion(m); tip = Vector3(.2, .87, -.98)
		"brute": _brute(m); tip = Vector3(.24, .85, -1.45); base = Vector3(.24, .85, -.5)
		"goro": _goro(m); tip = Vector3(.24, .85, -1.75); base = Vector3(.24, .85, -.6)
	return [m.commit(), base, tip]

static func _rod(m, a: Vector3, b: Vector3, r: float, bone: int, col: Color, kind := 0.0) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized()
	var u := s.cross(d)
	m.loft([[a, s * r, u * r, bone, bone, 0.0], [b, s * r, u * r, bone, bone, 0.0]], col, 8, kind)

static func _blade(m, from: Vector3, length: float, w: float, curve: float, bone: int, col: Color) -> void:
	var rr := []
	for i in 9:
		var f := i / 8.0
		var k := 1.0 if f < .82 else maxf(.04, 1.0 - (f - .82) / .18)
		rr.append([from + Vector3(0, curve * f * f, -length * f), Vector3(.007, 0, 0), Vector3(0, w * k, 0), bone, bone, 0.0])
	m.loft(rr, col, 6, 3.0, .7)

static func _katana(m, col: Color, grip: Color, guard := Color("c9a24b")) -> void:
	_rod(m, Vector3(.2, .85, .14), Vector3(.2, .85, -.13), .018, HAR, grip)
	m.box(Transform3D(Basis.IDENTITY, Vector3(.2, .85, -.14)), Vector3(.075, .095, .018), HAR, guard)
	_blade(m, Vector3(.2, .85, -.14), .96, .021, .07, HAR, col)

# limbs shared by everybody. s = thickness
static func _limbs(m, sleeve: Color, skin: Color, leg: Color, shin: Color, foot: Color, s := 1.0, wide := 1.0) -> void:
	for k in [-1, 1]:
		var ua: int = UAL if k < 0 else UAR
		var x: float = .2 * k
		var th: int = THL if k < 0 else THR
		# arm
		m.loft([M.ring(Vector3(x * .86, 1.475, 0), .035 * s, .05 * s, ua, CHEST, .5), M.ring(Vector3(x * .97, 1.455, 0), .062 * s, .068 * s, ua, CHEST, .2),
			M.ring(Vector3(x, 1.38, 0), .06 * s, .064 * s, ua), M.ring(Vector3(x, 1.24, 0), .05 * s, .054 * s, ua), M.ring(Vector3(x, 1.19, 0), .047 * s, .05 * s, ua, ua + 1, .3),
			M.ring(Vector3(x, 1.14, 0), .046 * s, .05 * s, ua, ua + 1, .75), M.ring(Vector3(x, 1.08, 0), .047 * s, .051 * s, ua + 1), M.ring(Vector3(x, .93, 0), .034 * s, .037 * s, ua + 1)], sleeve, 12)
		# hand (closed fist)
		m.loft([M.ring(Vector3(x, .94, 0), .027 * s, .03 * s, ua + 1, ua + 2, .5), M.ring(Vector3(x, .9, 0), .032 * s, .04 * s, ua + 2), M.ring(Vector3(x, .85, -.005), .036 * s, .046 * s, ua + 2), M.ring(Vector3(x, .81, -.005), .024 * s, .032 * s, ua + 2)], skin, 10, 2.0)
		# leg
		var lx: float = .1 * k
		m.loft([M.ring(Vector3(lx * .8, 1.0, 0), .075 * s, .09 * s, HIPS), M.ring(Vector3(lx, .9, 0), .092 * s * wide, .102 * s * wide, th, HIPS, .3), M.ring(Vector3(lx, .74, 0), .088 * s * wide, .096 * s * wide, th),
			M.ring(Vector3(lx, .57, 0), .078 * s * wide, .084 * s * wide, th, th + 1, .25), M.ring(Vector3(lx, .48, 0), .076 * s * wide, .082 * s * wide, th, th + 1, .75), M.ring(Vector3(lx, .36, .005), .07 * s * wide, .076 * s * wide, th + 1), M.ring(Vector3(lx, .27, .005), .05 * s, .055 * s, th + 1)], leg, 14)
		m.loft([M.ring(Vector3(lx, .33, .005), .052 * s, .058 * s, th + 1), M.ring(Vector3(lx, .2, .005), .045 * s, .05 * s, th + 1), M.ring(Vector3(lx, .08, 0), .038 * s, .045 * s, th + 1, th + 2, .5)], shin, 10)
		m.loft([[Vector3(lx, .055, .075), Vector3(.032 * s, 0, 0), Vector3(0, .04, 0), th + 2, th + 2, 0.0], [Vector3(lx, .06, .03), Vector3(.042 * s, 0, 0), Vector3(0, .058, 0), th + 2, th + 2, 0.0],
			[Vector3(lx, .045, -.07), Vector3(.045 * s, 0, 0), Vector3(0, .043, 0), th + 2, th + 2, 0.0], [Vector3(lx, .035, -.16), Vector3(.036 * s, 0, 0), Vector3(0, .03, 0), th + 2, th + 2, 0.0]], foot, 10)

static func _torso(m, col: Color, s := 1.0, sash = null) -> void:
	m.loft([M.ring(Vector3(0, .92, 0), .125 * s, .1 * s, HIPS), M.ring(Vector3(0, 1.0, 0), .14 * s, .105 * s, HIPS), M.ring(Vector3(0, 1.1, 0), .125 * s, .095 * s, SPINE, HIPS, .4), M.ring(Vector3(0, 1.2, 0), .135 * s, .1 * s, SPINE, CHEST, .5),
		M.ring(Vector3(0, 1.33, 0), .165 * s, .118 * s, CHEST), M.ring(Vector3(0, 1.43, .003), .17 * s, .108 * s, CHEST), M.ring(Vector3(0, 1.48, .005), .125 * s, .08 * s, CHEST), M.ring(Vector3(0, 1.505, .005), .06 * s, .055 * s, CHEST, NECK, .5)], col, 18, 0.0, 1.0, 2.4)
	if sash != null:
		m.loft([M.ring(Vector3(0, 1.02, 0), .15 * s, .118 * s, HIPS), M.ring(Vector3(0, 1.075, 0), .147 * s, .117 * s, HIPS), M.ring(Vector3(0, 1.12, 0), .138 * s, .11 * s, HIPS, SPINE, .5)], sash, 18, 0.0, 1.0, 2.4)

const HEADR := [[1.572, .018, .02, -.062], [1.588, .042, .046, -.045], [1.62, .066, .076, -.018], [1.66, .081, .092, -.004], [1.70, .088, .1, 0.0], [1.75, .089, .102, .004], [1.79, .078, .09, .006], [1.82, .05, .058, .008], [1.835, .015, .02, .008]]
static func _hs(p: Vector3, s: float) -> Vector3: return Vector3(p.x * s, 1.57 + (p.y - 1.57) * s, p.z * s)

static func _head(m, skin: Color, s := 1.12) -> void:
	m.loft([M.ring(Vector3(0, 1.47, .008), .05, .052, CHEST, NECK, .7), M.ring(Vector3(0, 1.54, .004), .043, .046, NECK), M.ring(Vector3(0, 1.62, .01), .044, .048, HEAD)], skin, 12, 2.0)
	var rr := []
	for r in HEADR: rr.append(M.ring(_hs(Vector3(0, r[0], r[3]), s), r[1] * s, r[2] * s, HEAD))
	m.loft(rr, skin, 20, 2.0)
	for k in [-1, 1]: m.ball(_hs(Vector3(.088 * k, 1.685, .012), s), Vector3(.012, .028, .018), HEAD, skin, 2.0, 8)

# curved patch that carries the painted face
static func face_mesh(s := 1.12) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var X := 14; var Y := 14
	for j in Y + 1:
		var y := lerpf(1.585, 1.765, float(j) / Y)
		var a: Array = HEADR[0]
		for i in HEADR.size() - 1:
			if y >= HEADR[i][0] and y <= HEADR[i + 1][0]:
				var f: float = (y - HEADR[i][0]) / (HEADR[i + 1][0] - HEADR[i][0])
				a = [y, lerpf(HEADR[i][1], HEADR[i + 1][1], f), lerpf(HEADR[i][2], HEADR[i + 1][2], f), lerpf(HEADR[i][3], HEADR[i + 1][3], f)]
		for i in X + 1:
			var u := float(i) / X
			var x: float = lerpf(-.98, .98, u) * a[1]
			var z: float = a[3] - a[2] * sqrt(maxf(0.0, 1.0 - pow(x / a[1], 2))) - .0025
			st.set_uv(Vector2(.5 - x / .18, 1.0 - float(j) / Y)) # viewer sees +X on the left
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(_hs(Vector3(x, y, z), s) - POS[HEAD])
	for j in Y:
		for i in X:
			var q := j * (X + 1) + i
			for k in [q, q + 1, q + X + 2, q, q + X + 2, q + X + 1]: st.add_index(k)
	return st.commit()

static func _jin(m) -> void:
	var white := H("eceaf2"); var black := H("3a3650"); var red := H("c3142c"); var skin := H("f6cfb4"); var hair := H("35304c"); var tipc := H("d42a3a")
	_torso(m, black, 1.0, red)
	_limbs(m, black, skin, H("454060"), H("d9d6e4"), H("332d45"), 1.0, 1.28)
	_head(m, skin)
	# open haori over the shoulders: back shell, two front lapels, wide short sleeves
	for k in [-1, 1]:
		var ua: int = UAL if k < 0 else UAR
		var x: float = .2 * k
		m.loft([M.ring(Vector3(x * .8, 1.49, .002), .06, .07, CHEST, ua, .4), M.ring(Vector3(x * 1.0, 1.462, 0), .082, .085, ua, CHEST, .25), M.ring(Vector3(x * 1.03, 1.36, .004), .09, .098, ua), M.ring(Vector3(x * 1.05, 1.24, .01), .1, .115, ua), M.ring(Vector3(x * 1.05, 1.205, .012), .102, .118, ua)], white, 14)
		m.loft([M.ring(Vector3(x * 1.05, 1.222, .011), .107, .122, ua), M.ring(Vector3(x * 1.05, 1.2, .012), .107, .123, ua)], red, 14)
		m.loft([[Vector3(.115 * k, 1.49, -.045), Vector3(.05, 0, 0), Vector3(0, 0, .055), CHEST, CHEST, 0.0], [Vector3(.125 * k, 1.38, -.085), Vector3(.05, 0, 0), Vector3(0, 0, .05), CHEST, CHEST, 0.0], [Vector3(.12 * k, 1.22, -.07), Vector3(.045, 0, 0), Vector3(0, 0, .05), SPINE, CHEST, .5], [Vector3(.125 * k, 1.08, -.07), Vector3(.045, 0, 0), Vector3(0, 0, .05), HIPS, SPINE, .5], [Vector3(.145 * k, .9, -.075), Vector3(.05, 0, 0), Vector3(0, 0, .045), HIPS, (THL if k < 0 else THR), .35], [Vector3(.155 * k, .78, -.08), Vector3(.052, 0, 0), Vector3(0, 0, .04), HIPS, (THL if k < 0 else THR), .5]], white, 10)
		m.loft([[Vector3(.068 * k, 1.5, -.06), Vector3(.013, 0, 0), Vector3(0, 0, .02), CHEST, CHEST, 0.0], [Vector3(.076 * k, 1.38, -.128), Vector3(.014, 0, 0), Vector3(0, 0, .014), CHEST, CHEST, 0.0], [Vector3(.076 * k, 1.22, -.114), Vector3(.014, 0, 0), Vector3(0, 0, .014), SPINE, CHEST, .5], [Vector3(.08 * k, 1.08, -.115), Vector3(.014, 0, 0), Vector3(0, 0, .014), HIPS, SPINE, .5], [Vector3(.095 * k, .9, -.118), Vector3(.014, 0, 0), Vector3(0, 0, .014), HIPS, (THL if k < 0 else THR), .35], [Vector3(.103 * k, .78, -.118), Vector3(.014, 0, 0), Vector3(0, 0, .014), HIPS, (THL if k < 0 else THR), .5]], red, 6)
	m.loft([[Vector3(0, 1.5, .045), Vector3(.12, 0, 0), Vector3(0, 0, .05), CHEST, CHEST, 0.0], [Vector3(0, 1.4, .06), Vector3(.18, 0, 0), Vector3(0, 0, .075), CHEST, CHEST, 0.0], [Vector3(0, 1.22, .05), Vector3(.158, 0, 0), Vector3(0, 0, .075), SPINE, CHEST, .5], [Vector3(0, 1.08, .055), Vector3(.165, 0, 0), Vector3(0, 0, .08), HIPS, SPINE, .5], [Vector3(0, .94, .065), Vector3(.185, 0, 0), Vector3(0, 0, .08), HIPS, HIPS, 0.0]], white, 16)
	# clan crest on the back
	m.loft([[Vector3(0, 1.36, .13), Vector3(.055, 0, 0), Vector3(0, .055, 0), CHEST, CHEST, 0.0], [Vector3(0, 1.36, .141), Vector3(.053, 0, 0), Vector3(0, .053, 0), CHEST, CHEST, 0.0]], red, 18)
	m.box(Transform3D(Basis(Vector3.BACK, .785), Vector3(0, 1.36, .144)), Vector3(.045, .045, .008), CHEST, white)
	# scarf ring
	m.loft([M.ring(Vector3(0, 1.475, 0), .088, .088, CHEST), M.ring(Vector3(0, 1.505, -.004), .108, .108, CHEST, NECK, .4), M.ring(Vector3(0, 1.545, -.004), .1, .102, NECK), M.ring(Vector3(0, 1.58, 0), .078, .082, NECK)], red, 16)
	# hair
	var hs := 1.12
	m.ball(_hs(Vector3(0, 1.755, .022), hs), Vector3(.118, .118, .126), HEAD, hair, 0.0, 16)
	m.ball(_hs(Vector3(0, 1.69, .05), hs), Vector3(.096, .085, .075), HEAD, hair, 0.0, 14)
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for i in 9: # fringe
		var f := i / 8.0 - .5
		var ln := 0.13 + .045 * (1.0 - absf(f) * 1.2) + rng.randf() * .02
		m.spike(_hs(Vector3(f * .16, 1.8 - absf(f) * .05, -.055 + absf(f) * .055), hs), Vector3(f * 1.7 + .12, .1, -1.0), ln, .034, .018, Vector3(f * .3 + .2, -2.6, .5), HEAD, hair, hair.lerp(tipc, .25))
	for k in [-1, 1]:
		for i in 3: # side locks
			m.spike(_hs(Vector3(.085 * k, 1.75 - .02 * i, -.02 + i * .03), hs), Vector3(k * .9, -.3, -.15 + i * .2), .16 + .02 * i, .03, .022, Vector3(-k * .4, -1.6, .1 + .3 * i), HEAD, hair, hair.lerp(tipc, .3))
	for i in 46: # crown and back, spread evenly over the skull
		var g := i * 2.39996
		var hgt := 1.0 - i / 45.0 * 1.25
		var rr := sqrt(maxf(0.0, 1.0 - hgt * hgt))
		var dir := Vector3(cos(g) * rr, hgt, sin(g) * rr)
		if dir.z < -.25 and dir.y < .8: continue
		var out := (dir + Vector3(0, .35 - maxf(0.0, -hgt) * 1.3, .55)).normalized()
		var ln2 := .17 + .1 * maxf(0.0, dir.z) + rng.randf() * .07 - (.05 if hgt < -.1 else 0.0)
		m.spike(_hs(Vector3(0, 1.755, .025) + dir * Vector3(.07, .068, .075), hs), out, ln2, .052, .04, Vector3(0, .15 if hgt > .3 else -.35, .3), HEAD, hair, hair.lerp(tipc, .75))
	_katana(m, H("f2f5ff"), H("7a1020"))
	# scabbard on the left hip
	_rod(m, Vector3(-.17, 1.06, -.22), Vector3(-.2, .84, .62), .023, HIPS, H("19131f"))
	_rod(m, Vector3(-.17, 1.06, -.22), Vector3(-.1715, 1.049, -.18), .029, HIPS, H("c9a24b"))

static func _soldier(m, cloth: Color, accent: Color, armor: Color) -> void:
	_torso(m, cloth, 1.0, accent)
	_limbs(m, cloth, H("4a4058"), cloth.darkened(.25), H("a59a92"), H("2a2126"), 1.0, 1.2)
	_head(m, H("2b2734"))
	# do (cuirass) and skirt plates
	m.loft([M.ring(Vector3(0, 1.12, 0), .15, .122, SPINE), M.ring(Vector3(0, 1.24, 0), .165, .13, SPINE, CHEST, .6), M.ring(Vector3(0, 1.38, 0), .18, .135, CHEST), M.ring(Vector3(0, 1.45, 0), .15, .115, CHEST)], armor, 16, 3.0, 1.0, 2.6)
	for i in 6:
		var a := TAU * i / 6.0 + .52
		var p := Vector3(sin(a) * .16, .93, cos(a) * .135)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -.22)
		m.box(Transform3D(b, p), Vector3(.13, .2, .022), (HIPS if absf(p.x) < .06 else (THL if p.x < 0 else THR)) if p.z < 0.05 else HIPS, armor, 3.0)
		m.box(Transform3D(b, p + b * Vector3(0, -.085, .002)), Vector3(.135, .03, .026), (HIPS if absf(p.x) < .06 else (THL if p.x < 0 else THR)) if p.z < 0.05 else HIPS, accent)
	for k in [-1, 1]:
		var ua: int = UAL if k < 0 else UAR
		m.box(Transform3D(Basis(Vector3.BACK, .32 * k), Vector3(.255 * k, 1.38, 0)), Vector3(.03, .19, .16), ua, armor, 3.0)
		m.box(Transform3D(Basis(Vector3.BACK, .32 * k), Vector3(.285 * k, 1.3, 0)), Vector3(.034, .03, .165), ua, accent)
	# mask with glowing slits
	m.loft([M.ring(Vector3(0, 1.585, -.062), .045, .055, HEAD), M.ring(Vector3(0, 1.64, -.03), .082, .092, HEAD), M.ring(Vector3(0, 1.69, -.02), .094, .1, HEAD)], accent, 14, 3.0)
	for k in [-1, 1]:
		m.box(Transform3D(Basis(Vector3.BACK, .3 * k), Vector3(.04 * k, 1.722, -.112)), Vector3(.045, .014, .012), HEAD, H("ff5a3c"), 1.0, 0.0)

static func _kasa(m, col: Color) -> void:
	m.loft([M.ring(Vector3(0, 1.755, .005), .25, .25, HEAD), M.ring(Vector3(0, 1.775, .005), .252, .252, HEAD), M.ring(Vector3(0, 1.84, .005), .15, .15, HEAD), M.ring(Vector3(0, 1.905, .005), .018, .018, HEAD)], col, 18)

static func _hood(m, col: Color) -> void:
	m.ball(Vector3(0, 1.74, .02), Vector3(.122, .135, .13), HEAD, col, 0.0, 14)
	m.loft([M.ring(Vector3(0, 1.45, .01), .13, .11, CHEST), M.ring(Vector3(0, 1.54, .01), .09, .09, NECK), M.ring(Vector3(0, 1.62, .03), .09, .08, HEAD)], col, 14)

static func _bow(m) -> void:
	var rr := []
	for i in 13:
		var f := i / 12.0 * 2.0 - 1.0
		rr.append([Vector3(-.2, .85 + .16 * (1 - f * f) * 0.0, -.02) + Vector3(0, -.16 + .16 * (1.0 - f * f) , -f * .72), Vector3(.012, 0, 0), Vector3(0, .014, 0), HAL, HAL, 0.0])
	m.loft(rr, H("7a3b2a"), 6)
	_rod(m, Vector3(-.2, .69, -.72), Vector3(-.2, .69, .7), .003, HAL, H("e8e2d0"))

static func _brute(m) -> void:
	var skin := H("b8414a"); var dark := H("43334e"); var gold := H("c9973c")
	_torso(m, skin, 1.34, dark)
	_limbs(m, skin, skin, H("5a4a74"), dark, dark, 1.42, 1.1)
	_head(m, skin, 1.1)
	m.loft([M.ring(Vector3(0, 1.0, -.03), .12, .12, HIPS), M.ring(Vector3(0, 1.14, -.05), .19, .155, SPINE), M.ring(Vector3(0, 1.26, -.03), .19, .15, SPINE, CHEST, .5)], skin, 16)
	for i in 9: # bead necklace
		var a := lerpf(-1.9, 1.9, i / 8.0)
		m.ball(Vector3(sin(a) * .17, 1.46 - cos(a) * .06, -cos(a) * .165 + .02), Vector3.ONE * .036, CHEST, H("e9dcc0"), 0.0, 8)
	# oni mask, horns, mane
	m.loft([M.ring(Vector3(0, 1.575, -.06), .065, .062, HEAD), M.ring(Vector3(0, 1.65, -.035), .1, .1, HEAD), M.ring(Vector3(0, 1.75, -.02), .108, .108, HEAD), M.ring(Vector3(0, 1.8, -.01), .085, .09, HEAD)], H("e9e2d6"), 14)
	for k in [-1, 1]:
		m.spike(Vector3(.06 * k, 1.81, -.05), Vector3(k * .6, 1, -.5), .26, .035, .035, Vector3(-k * .4, .9, .2), HEAD, gold)
		m.box(Transform3D(Basis(Vector3.BACK, .45 * k), Vector3(.046 * k, 1.715, -.128)), Vector3(.055, .02, .014), HEAD, H("ffb13c"), 1.0, 0.0)
		m.spike(Vector3(.045 * k, 1.61, -.125), Vector3(k * .2, 1, -.3), .07, .012, .012, Vector3(0, .3, 0), HEAD, H("fff4dd"))
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.625, -.128)), Vector3(.1, .02, .014), HEAD, H("5a1018"))
	for i in 9:
		var f := i / 8.0 * 2.0 - 1.0
		m.spike(Vector3(f * .07, 1.8 - absf(f) * .05, .05), Vector3(f, .5, 1), .3, .06, .045, Vector3(0, -1.2, .2), HEAD, H("efe8ef"), H("9a8fb0"))
	# kanabo
	_rod(m, Vector3(.24, .85, .25), Vector3(.24, .85, -.4), .025, HAR, H("5a3a28"))
	m.loft([[Vector3(.24, .85, -.4), Vector3(.045, 0, 0), Vector3(0, .045, 0), HAR, HAR, 0.0], [Vector3(.24, .85, -1.3), Vector3(.1, 0, 0), Vector3(0, .1, 0), HAR, HAR, 0.0], [Vector3(.24, .85, -1.45), Vector3(.08, 0, 0), Vector3(0, .08, 0), HAR, HAR, 0.0]], H("5c566e"), 8, 3.0)
	for r in 4:
		for i in 5:
			var a := TAU * i / 5.0 + r * .6
			m.spike(Vector3(.24, .85, -.62 - r * .2) + Vector3(cos(a), sin(a), 0) * (.055 + r * .012), Vector3(cos(a), sin(a), 0), .075, .022, .022, Vector3.ZERO, HAR, gold)

static func _goro(m) -> void:
	var iron := H("56618a"); var gold := H("d8a53a"); var red := H("a3172a"); var skin := H("c98d6c")
	_torso(m, H("443a58"), 1.42, red)
	_limbs(m, H("5a4866"), H("3a3348"), H("4a3e5c"), iron, H("3a3348"), 1.45, 1.12)
	_head(m, skin, 1.12)
	m.loft([M.ring(Vector3(0, 1.08, 0), .215, .18, SPINE), M.ring(Vector3(0, 1.22, 0), .235, .195, SPINE, CHEST, .6), M.ring(Vector3(0, 1.4, 0), .26, .195, CHEST), M.ring(Vector3(0, 1.5, 0), .18, .14, CHEST)], iron, 18, 3.0, 1.0, 2.8)
	# gate bands across the chest
	for y in [1.16, 1.28, 1.4]: m.box(Transform3D(Basis.IDENTITY, Vector3(0, y, -.18)), Vector3(.36, .028, .05), CHEST if y > 1.25 else SPINE, gold)
	for x in [-.1, 0.0, .1]: m.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.28, -.176)), Vector3(.028, .3, .05), CHEST, gold)
	for i in 8:
		var a := TAU * i / 8.0 + .39
		var p := Vector3(sin(a) * .235, .86, cos(a) * .2)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -.25)
		var bn: int = HIPS if (absf(p.x) < .1 or p.z > .1) else (THL if p.x < 0 else THR)
		m.box(Transform3D(b, p), Vector3(.155, .32, .03), bn, iron, 3.0)
		m.box(Transform3D(b, p + b * Vector3(0, -.14, .003)), Vector3(.16, .035, .036), bn, gold)
		m.box(Transform3D(b, p + b * Vector3(0, .02, .003)), Vector3(.16, .022, .036), bn, red)
	for k in [-1, 1]:
		var ua: int = UAL if k < 0 else UAR
		for q in 3:
			m.box(Transform3D(Basis(Vector3.BACK, (.75 - q * .22) * k), Vector3((.27 + q * .035) * k, 1.5 - q * .09, 0)), Vector3(.05, .15, .26 - q * .02), ua, [iron, red, iron][q], 3.0)
		m.loft([M.ring(Vector3(.2 * k, 1.1, 0), .082, .088, ua + 1), M.ring(Vector3(.2 * k, .94, 0), .07, .075, ua + 1)], iron, 10, 3.0)
	# kabuto with a crescent crest, beard, glowing eyes
	m.ball(Vector3(0, 1.765, .012), Vector3(.128, .125, .135), HEAD, iron, 3.0, 16)
	m.loft([M.ring(Vector3(0, 1.735, .01), .15, .16, HEAD), M.ring(Vector3(0, 1.76, .01), .132, .14, HEAD)], gold, 16)
	for q in 3:
		m.loft([[Vector3(0, 1.72 - q * .055, .05), Vector3(.15 + q * .025, 0, 0), Vector3(0, 0, .115 + q * .02), HEAD, HEAD, 0.0], [Vector3(0, 1.68 - q * .055, .055), Vector3(.165 + q * .025, 0, 0), Vector3(0, 0, .125 + q * .02), HEAD, HEAD, 0.0]], [red, iron, red][q], 14)
	for k in [-1, 1]:
		m.spike(Vector3(.02 * k, 1.8, -.135), Vector3(k * 1.0, .35, -.1), .36, .04, .014, Vector3(-k * .6, 1.9, 0), HEAD, gold, H("ffe08a"))
		m.box(Transform3D(Basis(Vector3.BACK, .4 * k), Vector3(.042 * k, 1.705, -.113)), Vector3(.045, .015, .012), HEAD, H("ffcf4a"), 1.0, 0.0)
	m.loft([M.ring(Vector3(0, 1.59, -.06), .06, .06, HEAD), M.ring(Vector3(0, 1.64, -.035), .085, .09, HEAD), M.ring(Vector3(0, 1.675, -.025), .09, .092, HEAD)], H("1e1a26"), 12)
	for i in 5: m.spike(Vector3((i - 2) * .028, 1.61, -.1), Vector3((i - 2) * .1, -1, -.25), .17, .026, .02, Vector3(0, -.2, .3), HEAD, H("d9d4de"), H("8d859c"))
	# tetsubo built like a gate bar
	_rod(m, Vector3(.24, .85, .45), Vector3(.24, .85, -.5), .028, HAR, H("5a1a20"))
	m.loft([[Vector3(.24, .85, -.5), Vector3(.06, 0, 0), Vector3(0, .06, 0), HAR, HAR, 0.0], [Vector3(.24, .85, -1.55), Vector3(.135, 0, 0), Vector3(0, .135, 0), HAR, HAR, 0.0], [Vector3(.24, .85, -1.75), Vector3(.11, 0, 0), Vector3(0, .11, 0), HAR, HAR, 0.0]], iron, 8, 3.0)
	for z in [-.75, -1.1, -1.45]:
		var r: float = .06 + (-z - .5) * .072 + .014
		m.loft([[Vector3(.24, .85, z), Vector3(r, 0, 0), Vector3(0, r, 0), HAR, HAR, 0.0], [Vector3(.24, .85, z - .05), Vector3(r, 0, 0), Vector3(0, r, 0), HAR, HAR, 0.0]], gold, 8)

static func _ninja(m) -> void:
	var cl := H("2f6f80"); var dk := H("234552"); var ac := H("ff6a4a")
	_torso(m, cl, .94, ac); _limbs(m, cl, H("3a4a58"), dk, H("8fb0b8"), H("243640"), .92, 1.05); _head(m, H("e8b99c"), 1.08); _hood(m, dk)
	m.loft([M.ring(Vector3(0, 1.585, -.062), .05, .058, HEAD), M.ring(Vector3(0, 1.64, -.03), .086, .096, HEAD), M.ring(Vector3(0, 1.685, -.02), .094, .102, HEAD)], ac, 14)
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.775, -.105)), Vector3(.13, .05, .03), HEAD, H("aab8c8"), 3.0)
	for k in [-1, 1]:
		m.box(Transform3D(Basis(Vector3.BACK, .3 * k), Vector3(.04 * k, 1.722, -.118)), Vector3(.045, .016, .012), HEAD, H("9ff4ff"), 1.0, 0.0)
		m.spike(Vector3(.04 * k, 1.56, .1), Vector3(k * .3, .1, 1), .55, .07, .02, Vector3(k * .4, -.9, .5), NECK, ac)
	for k in [-1, 1]:
		var b: int = HAL if k < 0 else HAR
		_rod(m, Vector3(.2 * k, .85, .1), Vector3(.2 * k, .85, -.1), .017, b, H("222")); m.box(Transform3D(Basis.IDENTITY, Vector3(.2 * k, .85, -.11)), Vector3(.07, .07, .016), b, H("8fa0b0"))
		_blade(m, Vector3(.2 * k, .85, -.11), .66, .02, 0.0, b, H("dfeaf6"))

static func _shion(m) -> void:
	var w := H("e6f2fa"); var teal := H("1f8fa8"); var navy := H("2a3a6a"); var skin := H("f8d9c6"); var hair := H("6fa8d8"); var hd := H("35529a")
	_torso(m, w, .88, teal); _limbs(m, w, skin, navy, w, navy, .84, 1.0); _head(m, skin, 1.1)
	# split kimono skirt
	for k in [-1, 1]:
		var th: int = THL if k < 0 else THR
		m.loft([[Vector3(.05 * k, 1.05, 0), Vector3(.1, 0, 0), Vector3(0, 0, .12), HIPS, HIPS, 0.0], [Vector3(.085 * k, .88, 0), Vector3(.125, 0, 0), Vector3(0, 0, .15), HIPS, th, .4], [Vector3(.11 * k, .68, .02), Vector3(.14, 0, 0), Vector3(0, 0, .18), th, HIPS, .2], [Vector3(.12 * k, .55, .03), Vector3(.15, 0, 0), Vector3(0, 0, .2), th, th, 0.0]], w, 14)
		m.loft([[Vector3(.12 * k, .575, .028), Vector3(.154, 0, 0), Vector3(0, 0, .204), th, th, 0.0], [Vector3(.12 * k, .535, .03), Vector3(.156, 0, 0), Vector3(0, 0, .206), th, th, 0.0]], teal, 14)
		var ua: int = UAL if k < 0 else UAR
		m.loft([M.ring(Vector3(.2 * k, 1.2, 0), .055, .06, ua, ua + 1, .5), M.ring(Vector3(.2 * k, 1.05, .02), .075, .1, ua + 1), M.ring(Vector3(.2 * k, .95, .04), .085, .14, ua + 1)], w, 12)
		m.loft([M.ring(Vector3(.2 * k, .965, .038), .089, .144, ua + 1), M.ring(Vector3(.2 * k, .94, .042), .09, .147, ua + 1)], teal, 12)
		_rod(m, Vector3(.2 * k, .85, .13), Vector3(.2 * k, .85, -.12), .017, (HAL if k < 0 else HAR), navy)
		m.box(Transform3D(Basis(Vector3.BACK, .785), Vector3(.2 * k, .85, -.13)), Vector3(.07, .07, .016), (HAL if k < 0 else HAR), H("e0c060"))
		_blade(m, Vector3(.2 * k, .85, -.13), .86, .02, .05, (HAL if k < 0 else HAR), H("d8f6ff"))
		m.loft([[Vector3(.055 * k, 1.5, -.045), Vector3(.02, 0, 0), Vector3(0, 0, .03), CHEST, CHEST, 0.0], [Vector3(.01 * k, 1.32, -.115), Vector3(.022, 0, 0), Vector3(0, 0, .014), CHEST, CHEST, 0.0]], teal, 8)
		m.ball(Vector3(.058 * k, 1.36, -.075), Vector3(.062, .058, .055), CHEST, w)
	m.loft([[Vector3(0, 1.13, .1), Vector3(.13, 0, 0), Vector3(0, .09, 0), SPINE, SPINE, 0.0], [Vector3(0, 1.13, .17), Vector3(.12, 0, 0), Vector3(0, .08, 0), SPINE, SPINE, 0.0]], teal, 12, 0.0, 1.0, 4.0)
	var hs := 1.1
	m.ball(_hs(Vector3(0, 1.755, .02), hs), Vector3(.113, .11, .118), HEAD, hair, 0.0, 16); m.ball(_hs(Vector3(0, 1.69, .045), hs), Vector3(.098, .085, .078), HEAD, hair, 0.0, 14)
	for i in 8:
		var f := i / 7.0 - .5
		m.spike(_hs(Vector3(f * .15, 1.8 - absf(f) * .05, -.055 + absf(f) * .055), hs), Vector3(f * 1.6, .1, -1.0), .15 + .02 * absf(f), .036, .018, Vector3(-f * .2, -2.7, .5), HEAD, hair, hd)
	for k in [-1, 1]:
		m.spike(_hs(Vector3(.086 * k, 1.76, -.03), hs), Vector3(k * .7, -.4, -.3), .36, .032, .024, Vector3(-k * .5, -1.6, .1), HEAD, hair, hd)
		m.spike(_hs(Vector3(.05 * k, 1.85, .07), hs), Vector3(k * 1.0, .5, .5), .3, .05, .016, Vector3(k * .3, .5, 1.2), HEAD, teal, H("bff4ff"))
	m.ball(_hs(Vector3(0, 1.82, .11), hs), Vector3(.05, .05, .05), HEAD, H("e0c060"))
	for i in 5: m.spike(_hs(Vector3((i - 2) * .02, 1.82, .13), hs), Vector3((i - 2) * .16, .35, 1), .75 + .1 * (2 - absi(i - 2)), .06, .05, Vector3((i - 2) * .1, -2.2, .3), HEAD, hair, hd)
