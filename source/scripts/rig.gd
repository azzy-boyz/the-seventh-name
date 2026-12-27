extends Node3D
# Skeleton, keyframed poses and cross-fading for every fighter.
const C = preload("res://scripts/chars.gd")
var sk: Skeleton3D
var mi: MeshInstance3D
var mat: ShaderMaterial
var omat: ShaderMaterial
var base_l: Vector3
var tip_l: Vector3
var clip := "idle"
var t := 0.0
var speed := 1.0
var blend := 0.12
var bt := 1.0
var from_q := []
var from_p := Vector3.ZERO
var cur_q := []
var cur_p := Vector3.ZERO
var spin := 0.0; var from_spin := 0.0
var tumble := 0.0; var from_tumble := 0.0 # degrees around the hips, + is backwards
var phase := 0.0
var run_amt := 1.0
var lean := 0.0
var kind := ""; var facem: ShaderMaterial
var lean_v := Vector2.ZERO; var lean_p := Vector2.ZERO; var lean_t := Vector2.ZERO # springy body tilt (x forward, y sideways)
var look := 0.0; var look_c := 0.0; var punch := 0.0; var punch_v := 0.0
static var noise_tex: Texture2D
static var CLIPS := {}

func setup(k: String) -> void:
	kind = k
	if CLIPS.is_empty(): _make_clips()
	if noise_tex == null: noise_tex = load("res://art/noise.png")
	sk = Skeleton3D.new(); add_child(sk)
	for i in C.NAMES.size():
		sk.add_bone(C.NAMES[i])
		var p: Vector3 = C.POS[i]
		if C.PARENT[i] >= 0:
			sk.set_bone_parent(i, C.PARENT[i]); p -= C.POS[C.PARENT[i]]
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, p))
		cur_q.append(Quaternion.IDENTITY); from_q.append(Quaternion.IDENTITY)
	sk.reset_bone_poses()
	var d := C.get_mesh(k)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/toon.gdshader"); mat.set_shader_parameter("noise", noise_tex)
	omat = ShaderMaterial.new(); omat.shader = load("res://shaders/outline.gdshader"); omat.set_shader_parameter("noise", noise_tex)
	mat.next_pass = omat
	mi = MeshInstance3D.new(); mi.mesh = d[0]; base_l = d[1] - C.POS[C.HAR]; tip_l = d[2] - C.POS[C.HAR]
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	sk.add_child(mi)
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	if k == "jin" or k == "shion":
		var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = "head"
		var f := MeshInstance3D.new(); f.mesh = C.face_mesh()
		var fm := ShaderMaterial.new(); facem = fm; fm.shader = load("res://shaders/face.gdshader"); fm.set_shader_parameter("tex", load("res://art/face.png" if k == "jin" else "res://art/face2.png"))
		f.material_override = fm; ba.add_child(f)
	_eval(0.0); _apply()

func play(name_: String, spd := 1.0, bl := 0.1, restart := true) -> void:
	if not restart and clip == name_:
		speed = spd; return
	from_q = cur_q.duplicate(); from_p = cur_p; from_spin = wrapf(spin, -180, 180); from_tumble = wrapf(tumble, -180, 180)
	clip = name_; t = 0.0; speed = spd; blend = bl; bt = 0.0

func eyes(open_: bool) -> void: if facem: facem.set_shader_parameter("tex", load("res://art/face.png" if open_ else "res://art/face_shut.png"))

func length() -> float:
	return CLIPS[clip][-1][0] if CLIPS.has(clip) else 1.0

func tick(dt: float) -> void:
	t += dt * speed; bt += dt
	var h := minf(dt, .033)
	lean_v += ((lean_t - lean_p) * 190.0 - lean_v * 15.0) * h; lean_p += lean_v * h
	punch_v += (-punch * 260.0 - punch_v * 17.0) * h; punch += punch_v * h
	look_c = lerp_angle(look_c, look, 1.0 - exp(-dt * 9.0))
	_eval(dt); _apply()

func bone_world(b: int, local := Vector3.ZERO) -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(b) * local)
func tip() -> Vector3: return bone_world(C.HAR, tip_l)
func base() -> Vector3: return bone_world(C.HAR, base_l)

static func E(x: float, y: float, z: float) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))

func _eval(dt: float) -> void:
	var q := []
	q.resize(17)
	var p := Vector3.ZERO
	var sp := 0.0; var tu := 0.0
	if clip == "run" or clip == "march":
		phase += dt * speed * TAU
		var pose := _run(phase) if clip == "run" else _march(phase)
		for i in 17: q[i] = _pq(pose, i)
		p = pose.get("pos", Vector3.ZERO)
	else:
		var ks: Array = CLIPS[clip]
		var tt := t
		if ks[0].size() > 2: tt = fmod(t, ks[-1][0])
		var i := 0
		while i < ks.size() - 2 and tt > ks[i + 1][0]: i += 1
		var a: Array = ks[i]; var b: Array = ks[min(i + 1, ks.size() - 1)]
		var f := clampf((tt - a[0]) / maxf(.0001, b[0] - a[0]), 0.0, 1.0)
		var es: float = b[1].get("ease", 0.0)
		f = f * f * (3.0 - 2.0 * f) if es == 0.0 else ease(f, es)
		if es == 0.0 and i > 0 and i + 2 < ks.size(): # flow through the key instead of stopping on it
			var pre: Dictionary = ks[i - 1][1]; var post: Dictionary = ks[i + 2][1]
			var w := clampf((tt - a[0]) / maxf(.0001, b[0] - a[0]), 0.0, 1.0)
			for k in 17:
				var qa := _pq(a[1], k); var qb := _pq(b[1], k)
				q[k] = qa.spherical_cubic_interpolate_in_time(qb, _pq(pre, k), _pq(post, k), w, b[0] - a[0], ks[i - 1][0] - a[0], ks[i + 2][0] - a[0]) if qa.dot(qb) > .2 else qa.slerp(qb, f)
		else:
			for k in 17: q[k] = _pq(a[1], k).slerp(_pq(b[1], k), f)
		p = (a[1].get("pos", Vector3.ZERO) as Vector3).lerp(b[1].get("pos", Vector3.ZERO), f)
		sp = lerpf(a[1].get("spin", 0.0), b[1].get("spin", 0.0), f); tu = lerpf(a[1].get("tumble", 0.0), b[1].get("tumble", 0.0), f)
	var w := clampf(bt / maxf(blend, .001), 0.0, 1.0)
	w = w * w * (3 - 2 * w)
	for i in 17: cur_q[i] = from_q[i].slerp(q[i], w)
	cur_p = from_p.lerp(p, w)
	spin = lerpf(from_spin, sp, w); tumble = lerpf(from_tumble, tu, w)

func _pq(pose: Dictionary, i: int) -> Quaternion:
	var e = pose.get(C.NAMES[i])
	return Quaternion.IDENTITY if e == null else E(e[0], e[1], e[2])

func _apply() -> void:
	for i in 17: sk.set_bone_pose_rotation(i, cur_q[i])
	# secondary motion: the torso trails behind sudden movement, the head finds its target
	sk.set_bone_pose_rotation(C.HIPS, Quaternion.from_euler(Vector3(-lean_p.x * .5, 0, -lean_p.y)) * cur_q[C.HIPS])
	sk.set_bone_pose_rotation(C.SPINE, cur_q[C.SPINE] * Quaternion.from_euler(Vector3(-lean_p.x * .3 + punch * .5, 0, lean_p.y * .25)))
	sk.set_bone_pose_rotation(C.CHEST, cur_q[C.CHEST] * Quaternion.from_euler(Vector3(punch, lean_p.y * .2, lean_p.y * .2)))
	sk.set_bone_pose_rotation(C.HEAD, Quaternion.from_euler(Vector3(lean_p.x * .3 - punch * .8, look_c, lean_p.y * .35)) * cur_q[C.HEAD])
	sk.set_bone_pose_position(0, C.POS[0] + cur_p)
	sk.rotation.y = deg_to_rad(spin)
	sk.rotation.z = lean
	sk.position = Vector3.ZERO
	if absf(tumble) > .1: # flips turn around the hips, not the feet
		var c: Vector3 = C.POS[0] + cur_p; var b := Basis(Vector3.UP, deg_to_rad(spin)) * Basis(Vector3.RIGHT, deg_to_rad(tumble)); sk.basis = b; sk.position = c - b * c

# arms-back sprint
static func _run(f: float) -> Dictionary:
	var s := sin(f); var c := cos(f); var s2 := sin(f * 2.0 + .6)
	var kl := 62.0 - 58.0 * c - 14.0 * maxf(0.0, s); var kr := 62.0 + 58.0 * c - 14.0 * maxf(0.0, -s)
	return {"pos": Vector3(s * .018, -.085 + s2 * .05, 0), "hips": [-15 + s2 * 2, s * 15, -c * 4], "spine": [-13, -s * 10, c * 3], "chest": [-9 - s2 * 2, -s * 15, 0], "neck": [13, 0, 0], "head": [19 + s2 * 2, s * 9, 0],
		"uaR": [-44 - s * 16, 0, 17 + s2 * 3], "faR": [20 + s * 10, 0, 0], "haR": [-146 + s2 * 6, 0, 0], "uaL": [-40 + s * 26, 0, -16 - s2 * 3], "faL": [30 - s * 18, 0, 0], "haL": [0, 0, 0],
		"thL": [30 + s * 58, 0, -2], "shL": [-clampf(kl, 4, 128), 0, 0], "ftL": [-8 - s * 30, 0, 0], "thR": [30 - s * 58, 0, 2], "shR": [-clampf(kr, 4, 128), 0, 0], "ftR": [-8 + s * 30, 0, 0]}

static func _march(f: float) -> Dictionary:
	var s := sin(f); var c := cos(f)
	return {"pos": Vector3(0, -.05 + absf(c) * .03, 0), "hips": [-4, s * 8, 0], "spine": [-8, -s * 6, 0], "chest": [-4, -s * 6 - 8, 0], "head": [8, 0, 0],
		"uaR": [38, -8, 14], "faR": [62, 0, 0], "haR": [-30, 0, 0], "uaL": [30 - s * 14, -20, -10], "faL": [66, 0, 0],
		"thL": [8 + s * 32, 0, -3], "shL": [-(26 - c * 24), 0, 0], "ftL": [4, 0, 0], "thR": [8 - s * 32, 0, 3], "shR": [-(26 + c * 24), 0, 0], "ftR": [4, 0, 0]}

static func _mix(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate(); r.merge(b, true); return r

static func _make_clips() -> void:
	var V := func(x, y, z): return Vector3(x, y, z)
	var guard := {"pos": Vector3(0, -.085, 0), "hips": [0, -28, 0], "spine": [-6, 6, 0], "chest": [-4, 8, 0], "head": [6, 14, 0],
		"uaR": [28, -6, 14], "faR": [58, 0, 0], "haR": [-52, 0, 0], "uaL": [34, -34, -8], "faL": [72, 0, 0], "haL": [0, 0, 0],
		"thL": [34, 18, -4], "shL": [-40, 0, 0], "ftL": [8, 0, 0], "thR": [-16, 0, 10], "shR": [-30, 0, 0], "ftR": [22, 0, 0]}
	var guard2 := _mix(guard, {"pos": Vector3(0, -.1, 0), "chest": [-7, 8, 0], "uaR": [25, -6, 16], "uaL": [31, -34, -10], "head": [9, 14, 0]})
	CLIPS["idle"] = [[0.0, guard, true], [.9, guard2], [1.8, guard]]
	var lungeL := {"thL": [62, 0, -4], "shL": [-62, 0, 0], "ftL": [4, 0, 0], "thR": [-38, 0, 8], "shR": [-16, 0, 0], "ftR": [36, 0, 0]}
	var lungeR := {"thR": [62, 0, 4], "shR": [-62, 0, 0], "ftR": [4, 0, 0], "thL": [-38, 0, -8], "shL": [-16, 0, 0], "ftL": [36, 0, 0]}
	# 1: right to left
	var a1w := _mix(guard, {"pos": V.call(0, -.12, .04), "hips": [0, -40, 0], "spine": [-4, -18, 0], "chest": [0, -30, 0], "head": [4, 62, 0], "uaR": [78, -58, 0], "faR": [55, 0, 0], "haR": [-40, 0, 0], "uaL": [60, -50, 0], "faL": [50, 0, 0]})
	var a1s := _mix(lungeL, {"pos": V.call(0, -.2, -.06), "hips": [-6, 18, 0], "spine": [-10, 16, 0], "chest": [-4, 26, 0], "head": [10, -44, 0], "uaR": [82, 26, 0], "faR": [10, 0, 0], "haR": [-84, 0, 0], "uaL": [-30, 0, -46], "faL": [40, 0, 0]})
	var a1f := _mix(a1s, {"hips": [-6, 30, 0], "chest": [-4, 36, 0], "head": [10, -60, 0], "uaR": [74, 58, 0], "faR": [34, 0, 0]})
	CLIPS["atk1"] = [[0.0, guard], [.07, a1w], [.15, _mix(a1s, {"ease": .4})], [.26, a1f], [.5, guard]]
	# 2: left to right backhand
	var a2w := _mix(a1f, {"uaR": [72, 74, 0], "faR": [62, 0, 0]})
	var a2s := _mix(lungeR, {"pos": V.call(0, -.2, -.08), "hips": [-6, -26, 0], "spine": [-8, -16, 0], "chest": [-2, -26, 0], "head": [10, 56, 0], "uaR": [92, -48, 0], "faR": [8, 0, 0], "haR": [-84, 0, 0], "uaL": [-20, 0, -50], "faL": [30, 0, 0]})
	var a2f := _mix(a2s, {"hips": [-6, -36, 0], "chest": [0, -34, 0], "uaR": [100, -82, 0], "faR": [20, 0, 0]})
	CLIPS["atk2"] = [[0.0, a1f], [.06, a2w], [.14, _mix(a2s, {"ease": .4})], [.25, a2f], [.5, guard]]
	# 3: overhead cut
	var a3w := _mix(lungeL, {"pos": V.call(0, .1, 0), "hips": [6, -8, 0], "spine": [10, 0, 0], "chest": [14, 0, 0], "head": [-10, 0, 0], "uaR": [168, 8, 0], "faR": [52, 0, 0], "haR": [-30, 0, 0], "uaL": [164, -10, 0], "faL": [58, 0, 0], "thL": [70, 0, 0], "shL": [-80, 0, 0]})
	var a3s := _mix(lungeL, {"pos": V.call(0, -.34, -.14), "hips": [-16, 0, 0], "spine": [-18, 0, 0], "chest": [-18, 0, 0], "head": [30, 0, 0], "uaR": [62, 14, 0], "faR": [6, 0, 0], "haR": [-76, 0, 0], "uaL": [66, -22, 0], "faL": [16, 0, 0], "thL": [92, 0, -6], "shL": [-88, 0, 0], "thR": [-46, 0, 10], "shR": [-20, 0, 0]})
	CLIPS["atk3"] = [[0.0, a2f], [.11, a3w], [.2, _mix(a3s, {"ease": .35})], [.36, a3s], [.62, guard]]
	# 4: spinning finisher
	var a4w := _mix(a1w, {"pos": V.call(0, -.22, 0), "spin": -30.0})
	var a4s := _mix(a1s, {"pos": V.call(0, .16, -.1), "spin": 190.0, "uaR": [88, -10, 0], "thL": [50, 0, -10], "shL": [-90, 0, 0], "thR": [-30, 0, 16], "shR": [-50, 0, 0]})
	var a4e := _mix(a1f, {"pos": V.call(0, -.3, -.1), "spin": 360.0, "uaR": [70, 70, 0]})
	CLIPS["atk4"] = [[0.0, a3s], [.1, a4w], [.22, a4s], [.32, _mix(a4e, {"ease": .5})], [.5, a4e], [.78, _mix(guard, {"spin": 360.0})]]
	# heavy: rising cut
	var h0 := _mix(guard, {"pos": V.call(0, -.32, .05), "hips": [-8, -46, 0], "spine": [-20, -10, 0], "chest": [-10, -20, 0], "head": [24, 60, 0], "uaR": [-30, -30, 24], "faR": [20, 0, 0], "haR": [-100, 0, 0], "thL": [84, 20, 0], "shL": [-96, 0, 0], "thR": [-10, 0, 10], "shR": [-76, 0, 0]})
	var h1 := {"pos": V.call(0, .12, -.1), "hips": [8, 22, 0], "spine": [12, 10, 0], "chest": [14, 14, 0], "head": [-6, -40, 0], "uaR": [165, 0, 12], "faR": [6, 0, 0], "haR": [-70, 0, 0], "uaL": [-30, 0, -40], "faL": [30, 0, 0], "thR": [66, 0, 0], "shR": [-88, 0, 0], "thL": [-14, 0, 0], "shL": [-6, 0, 0], "ftL": [-30, 0, 0]}
	CLIPS["heavy"] = [[0.0, guard], [.16, h0], [.27, _mix(h1, {"ease": .35})], [.44, h1], [.72, guard]]
	# Iron Gate slam
	var s0 := _mix(a3w, {"pos": V.call(0, .9, 0), "thL": [80, 0, 0], "shL": [-110, 0, 0], "thR": [30, 0, 0], "shR": [-100, 0, 0]})
	CLIPS["slam"] = [[0.0, h0], [.26, s0], [.38, _mix(a3s, {"ease": 2.2, "pos": V.call(0, -.42, -.1)})], [.62, _mix(a3s, {"pos": V.call(0, -.42, -.1)})], [.9, guard]]
	var dsh := {"pos": V.call(0, -.24, 0), "hips": [-30, 0, 0], "spine": [-22, 0, 0], "chest": [-14, 0, 0], "neck": [20, 0, 0], "head": [30, 0, 0], "uaR": [-62, 0, 14], "faR": [6, 0, 0], "haR": [-150, 0, 0], "uaL": [-62, 0, -14], "faL": [6, 0, 0], "thL": [92, 0, 0], "shL": [-96, 0, 0], "thR": [-26, 0, 0], "shR": [-20, 0, 0], "ftR": [-30, 0, 0]}
	var skid := _mix(guard, {"pos": V.call(0, -.2, .1), "hips": [16, -34, 0], "spine": [8, 0, 0], "chest": [6, 0, 0], "head": [-14, 24, 0], "uaR": [-20, 0, 40], "faR": [20, 0, 0], "haR": [-90, 0, 0], "uaL": [50, -10, -40], "faL": [30, 0, 0], "thL": [66, 0, -6], "shL": [-34, 0, 0], "ftL": [20, 0, 0], "thR": [20, 0, 12], "shR": [-84, 0, 0], "ftR": [16, 0, 0]})
	CLIPS["skid"] = [[0.0, skid], [.13, skid], [.34, guard2], [.5, guard]]
	CLIPS["dash"] = [[0.0, dsh], [.22, dsh], [.36, guard]]
	var hu := {"pos": V.call(0, -.1, .06), "hips": [10, 20, 0], "spine": [16, 14, 0], "chest": [16, 14, 0], "head": [18, 20, 0], "uaR": [30, 0, 50], "faR": [40, 0, 0], "haR": [-60, 0, 0], "uaL": [40, 0, -50], "faL": [40, 0, 0], "thL": [-10, 0, -6], "shL": [-30, 0, 0], "thR": [26, 0, 6], "shR": [-46, 0, 0]}
	CLIPS["hurt"] = [[0.0, hu], [.12, hu], [.34, guard]]
	var kn := {"pos": V.call(0, -.5, 0), "hips": [-6, 0, 0], "spine": [-20, 0, 0], "chest": [-16, 0, 0], "neck": [-12, 0, 0], "head": [-26, 0, 0], "uaR": [36, 0, 16], "faR": [34, 0, 0], "haR": [-10, 0, 0], "uaL": [14, 0, -10], "faL": [20, 0, 0], "thL": [86, 0, -6], "shL": [-92, 0, 0], "ftL": [8, 0, 0], "thR": [6, 0, 6], "shR": [-98, 0, 0], "ftR": [-50, 0, 0]}
	CLIPS["kneel"] = [[0.0, hu], [.5, kn], [3.0, kn]]
	CLIPS["rise"] = [[0.0, kn], [.5, kn], [1.1, guard]]
	# oath: sheathe, then draw
	var u0 := _mix(guard, {"pos": V.call(0, -.3, 0), "hips": [-10, -40, 0], "spine": [-18, -10, 0], "chest": [-10, -6, 0], "head": [24, 52, 0], "uaR": [36, 60, 0], "faR": [74, 0, 0], "haR": [-60, 60, 0], "uaL": [10, -20, -14], "faL": [70, 0, 0], "thL": [80, 10, 0], "shL": [-92, 0, 0], "thR": [-20, 0, 12], "shR": [-60, 0, 0]})
	CLIPS["ult"] = [[0.0, guard], [.2, u0], [.75, u0], [.83, _mix(a2s, {"ease": .3})], [1.35, a2f], [1.6, guard]]
	# hold for the title screen
	CLIPS["pose"] = [[0.0, _mix(guard, {"hips": [0, 0, 0], "pos": V.call(0, -.01, 0), "spine": [2, 0, 0], "chest": [2, -6, 0], "head": [-4, 14, 0], "uaR": [-6, 0, 20], "faR": [10, 0, 0], "haR": [-46, 0, 0], "uaL": [2, 0, -12], "faL": [14, 0, 0], "thL": [4, 0, -7], "shL": [-4, 0, 0], "ftL": [0, 0, 0], "thR": [-3, 0, 8], "shR": [-4, 0, 0], "ftR": [4, 0, 0]}), true], [3.0, {}]]
	CLIPS["pose"][1][1] = _mix(CLIPS["pose"][0][1], {"chest": [5, -6, 0], "head": [-7, 14, 0]}); CLIPS["pose"].append([6.0, CLIPS["pose"][0][1]])
	# parry, combo finishers, air combo
	var p0 := _mix(guard, {"pos": V.call(0, -.14, 0), "hips": [0, -14, 0], "chest": [0, -4, 0], "head": [4, 8, 0], "uaR": [92, 30, 0], "faR": [46, 0, 0], "haR": [-40, 70, 0], "uaL": [96, -34, 0], "faL": [40, 0, 0]})
	CLIPS["parry"] = [[0.0, p0], [.2, p0], [.42, guard]]
	CLIPS["riposte"] = [[0.0, p0], [.08, _mix(a1w, {})], [.17, _mix(a1s, {"ease": .4})], [.3, a1f], [.5, guard]]
	CLIPS["cyclone"] = [[0.0, a1w], [.1, _mix(a4w, {"spin": 0.0})], [.5, _mix(a4s, {"spin": 900.0, "pos": V.call(0, .05, 0), "uaL": [88, 80, 0], "faL": [4, 0, 0]})], [.62, _mix(a4e, {"spin": 1080.0})], [.95, _mix(guard, {"spin": 1080.0})]]
	var f0 := _mix(guard, {"pos": V.call(0, -.14, .08), "hips": [0, -46, 0], "chest": [0, -14, 0], "head": [4, 56, 0], "uaR": [30, 30, 10], "faR": [100, 0, 0], "haR": [-60, 0, 0]})
	var f1 := _mix(lungeL, {"pos": V.call(0, -.2, -.1), "hips": [-8, 10, 0], "chest": [-4, 10, 0], "head": [12, -20, 0], "uaR": [86, 4, 0], "faR": [6, 0, 0], "haR": [-84, 0, 0], "uaL": [-30, 0, -40], "faL": [30, 0, 0]})
	var fl := [[0.0, f0]]
	for i in 6: fl.append([.09 + i * .1, _mix(f1, {"uaR": [[86, 72, 98][i % 3], [4, -14, 16][i % 3], 0], "ease": .5})]); fl.append([.13 + i * .1, f0])
	fl.append([.76, a1w]); fl.append([.86, _mix(a1s, {"ease": .4})]); fl.append([1.0, a1f]); fl.append([1.25, guard]); CLIPS["flurry"] = fl
	var tuck := {"thL": [70, 0, 0], "shL": [-100, 0, 0], "thR": [20, 0, 0], "shR": [-70, 0, 0]}
	CLIPS["leap"] = [[0.0, h0], [.12, _mix(h1, tuck)], [3.0, _mix(h1, tuck)]]
	CLIPS["air1"] = [[0.0, _mix(a1w, tuck)], [.09, _mix(_mix(a1s, tuck), {"ease": .4})], [.2, _mix(a1f, tuck)], [3.0, _mix(a1f, tuck)]]
	CLIPS["air2"] = [[0.0, _mix(a2w, tuck)], [.09, _mix(_mix(a2s, tuck), {"ease": .4})], [.2, _mix(a2f, tuck)], [3.0, _mix(a2f, tuck)]]
	CLIPS["air3"] = [[0.0, _mix(_mix(a4w, tuck), {"spin": 0.0})], [.2, _mix(_mix(a4s, tuck), {"spin": 360.0})], [3.0, _mix(_mix(a4s, tuck), {"spin": 360.0})]]
	CLIPS["airslam"] = [[0.0, s0], [.1, s0], [.2, _mix(a3s, {"pos": V.call(0, 0, 0)})], [3.0, _mix(a3s, {"pos": V.call(0, 0, 0)})]]
	CLIPS["land"] = [[0.0, _mix(a3s, {"pos": V.call(0, -.42, -.1)})], [.25, _mix(a3s, {"pos": V.call(0, -.42, -.1)})], [.5, guard]]
	# twin blades
	var x0 := _mix(guard, {"pos": V.call(0, -.24, 0), "hips": [-10, 0, 0], "chest": [-10, 0, 0], "head": [18, 0, 0], "uaR": [70, 70, 0], "faR": [50, 0, 0], "haR": [-60, 0, 0], "uaL": [80, -70, 0], "faL": [50, 0, 0], "haL": [-60, 0, 0]})
	var x1 := _mix(lungeL, {"pos": V.call(0, -.26, -.12), "hips": [-14, 0, 0], "chest": [-4, 0, 0], "head": [18, 0, 0], "uaR": [64, -72, 0], "faR": [4, 0, 0], "haR": [-84, 0, 0], "uaL": [64, 72, 0], "faL": [4, 0, 0], "haL": [-84, 0, 0]})
	CLIPS["x_wind"] = [[0.0, guard], [.2, x0], [3.0, x0]]
	CLIPS["x_hit"] = [[0.0, x0], [.08, _mix(x1, {"ease": .4})], [.35, x1], [.65, guard]]
	var kn0 := _mix(guard, {"uaR": [70, 100, 0], "faR": [80, 0, 0], "chest": [0, 30, 0], "head": [4, -10, 0]})
	CLIPS["throw_wind"] = [[0.0, guard], [.2, kn0], [3.0, kn0]]
	CLIPS["throw_hit"] = [[0.0, kn0], [.08, _mix(a2s, {"ease": .4})], [.3, a2s], [.6, guard]]
	CLIPS["shield"] = [[0.0, _mix(guard, {"hips": [0, 14, 0], "chest": [0, 0, 0], "head": [4, -10, 0], "uaL": [44, -24, 0], "faL": [50, 0, 0], "haL": [-94, 24, 0]}), true], [1.0, {}]]
	CLIPS["shield"][1][1] = CLIPS["shield"][0][1]
	# enemies
	CLIPS["e_wind"] = [[0.0, guard], [.25, _mix(a3w, {"pos": V.call(0, -.02, .05), "thL": [30, 0, 0], "shL": [-30, 0, 0]})], [3.0, _mix(a3w, {"pos": V.call(0, -.02, .05), "thL": [30, 0, 0], "shL": [-30, 0, 0]})]]
	CLIPS["e_hit"] = [[0.0, _mix(a3w, {"pos": V.call(0, 0, 0)})], [.1, _mix(a3s, {"ease": .4})], [.4, a3s], [.75, guard]]
	CLIPS["sw_wind"] = [[0.0, guard], [.3, a1w], [3.0, a1w]]
	CLIPS["sw_hit"] = [[0.0, a1w], [.13, _mix(a1s, {"ease": .5})], [.35, a1f], [.7, guard]]
	CLIPS["sb_hit"] = [[0.0, a2w], [.13, _mix(a2s, {"ease": .5})], [.35, a2f], [.7, guard]]
	var t0 := _mix(guard, {"pos": V.call(0, -.14, .1), "hips": [0, -56, 0], "chest": [0, -14, 0], "head": [4, 66, 0], "uaR": [-26, 40, 10], "faR": [96, 0, 0], "haR": [-66, 0, 0], "uaL": [62, -40, 0], "faL": [24, 0, 0]})
	var t1 := _mix(lungeL, {"pos": V.call(0, -.24, -.12), "hips": [-10, 10, 0], "spine": [-8, 6, 0], "chest": [-4, 10, 0], "head": [14, -20, 0], "uaR": [80, 0, 0], "faR": [8, 0, 0], "haR": [-84, 0, 0], "uaL": [70, -40, 0], "faL": [30, 0, 0]})
	CLIPS["th_wind"] = [[0.0, guard], [.28, t0], [3.0, t0]]
	CLIPS["th_hit"] = [[0.0, t0], [.09, _mix(t1, {"ease": .4})], [.36, t1], [.7, guard]]
	var b0 := _mix(guard, {"hips": [0, -60, 0], "spine": [0, -10, 0], "chest": [0, -10, 0], "head": [0, 76, 0], "uaL": [88, 70, 0], "faL": [2, 0, 0], "haL": [0, 0, 0], "uaR": [84, -20, 0], "faR": [40, 110, 0], "haR": [0, 0, 0]})
	var b1 := _mix(b0, {"uaR": [84, -70, 0], "faR": [120, 0, 0]})
	CLIPS["bow_wind"] = [[0.0, guard], [.3, b0], [.8, b1], [4.0, b1]]
	CLIPS["bow_hit"] = [[0.0, b1], [.06, _mix(b1, {"uaR": [70, -100, 0], "faR": [40, 0, 0]})], [.5, guard]]
	CLIPS["fly"] = [[0.0, _mix(hu, {"pos": V.call(0, .1, 0), "hips": [70, 0, 0], "thL": [40, 0, -14], "thR": [20, 0, 14], "uaL": [90, 0, -50], "uaR": [80, 0, 50]})], [3.0, _mix(hu, {"pos": V.call(0, .1, 0), "hips": [80, 0, 0], "thL": [30, 0, -14], "thR": [40, 0, 14], "uaL": [100, 0, -60], "uaR": [90, 0, 60]})]]
	CLIPS["lie"] = [[0.0, _mix(hu, {"pos": V.call(0, -.82, 0), "hips": [88, 0, 0], "spine": [0, 0, 0], "chest": [0, 0, 0], "uaL": [20, 0, -70], "uaR": [20, 0, 80], "faL": [10, 0, 0], "thL": [8, 0, -14], "shL": [-30, 0, 0], "thR": [4, 0, 10], "shR": [-6, 0, 0]})], [3.0, {}]]
	CLIPS["lie"][1][1] = CLIPS["lie"][0][1]
	CLIPS["getup"] = [[0.0, CLIPS["lie"][0][1]], [.45, kn], [.8, guard]]
	CLIPS["roar"] = [[0.0, guard], [.3, _mix(guard, {"pos": V.call(0, -.2, 0), "spine": [-24, 0, 0], "chest": [-20, 0, 0], "uaR": [40, 30, 0], "uaL": [40, -30, 0]})], [.6, _mix(guard, {"hips": [4, 0, 0], "spine": [14, 0, 0], "chest": [16, 0, 0], "head": [20, 0, 0], "uaR": [30, -30, 70], "faR": [50, 0, 0], "uaL": [30, 30, -70], "faL": [50, 0, 0]})], [1.5, _mix(guard, {"hips": [4, 0, 0], "spine": [16, 0, 0], "chest": [18, 0, 0], "head": [24, 0, 0], "uaR": [30, -30, 74], "faR": [50, 0, 0], "uaL": [30, 30, -74], "faL": [50, 0, 0]})], [1.9, guard]]
	_sit_clips(guard, kn)
	_more_clips(guard, guard2, lungeL, lungeR, {"a1w": a1w, "a1s": a1s, "a1f": a1f, "a2w": a2w, "a2s": a2s, "a2f": a2f, "a3w": a3w, "a3s": a3s, "a4w": a4w, "a4s": a4s, "h0": h0, "h1": h1, "s0": s0, "u0": u0, "hu": hu, "kn": kn, "f0": f0, "f1": f1, "lie": CLIPS["lie"][0][1]})

# cross-legged with the sword across the knees; the leg angles come from the directions the limbs should point in
static func _eul(b: Basis) -> Array: var e := b.get_euler(); return [rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)]
static func _sit_clips(guard: Dictionary, kn: Dictionary) -> void:
	var sit := {"pos": Vector3(0, -.80, 0), "hips": [-4, 0, 0], "spine": [2, 0, 0], "chest": [4, 0, 0], "neck": [-4, 0, 0], "head": [-8, 0, 0]}
	for k in [-1, 1]:
		var d := Vector3(.78 * k, -.02 - .05 * (k + 1), -.62).normalized(); var f := Vector3(-.62 * k, .10 if k < 0 else -.02, -.78); f = (f - d * f.dot(d)).normalized(); var s := "L" if k < 0 else "R"
		sit["th" + s] = _eul(Basis((-d).cross(f), -d, f)); sit["sh" + s] = [-132 + 6 * k, 0, 0]; sit["ft" + s] = [-30, 0, 0]
	sit.merge({"uaL": [20, 8, -14], "faL": [66, -26, 0], "haL": [0, 0, 0], "uaR": [16, -8, 14], "faR": [62, 18, 0]}, true)
	var up := E(4, 0, 0) * E(16, -8, 14) * E(62, 18, 0) # turn the hand so that the blade lies level across the knees
	var blade: Quaternion = Quaternion(Vector3(0, 0, -1), Vector3(-.97, .10, -.22).normalized()); sit["haR"] = _eul(Basis(up.inverse() * blade))
	var br := _mix(sit, {"chest": [7, 0, 0], "head": [-10, 0, 0]})
	CLIPS["meditate"] = [[0.0, sit, true], [2.2, br], [4.4, sit]]
	CLIPS["wake"] = [[0.0, sit], [.7, _mix(sit, {"chest": [-2, 0, 0], "head": [10, 0, 0]})], [3.0, _mix(sit, {"chest": [-2, 0, 0], "head": [10, 0, 0]})]]
	CLIPS["stand"] = [[0.0, _mix(sit, {"head": [10, 0, 0]})], [.75, kn], [1.5, guard], [1.8, guard]]

static func _more_clips(guard: Dictionary, guard2: Dictionary, lungeL: Dictionary, lungeR: Dictionary, k: Dictionary) -> void:
	# ---- second sword string: rising backhand, lunge, heel kick, somersault cut
	var b1w := _mix(guard, {"pos": Vector3(0, -.34, .03), "hips": [-10, 34, 0], "spine": [-18, 14, 0], "chest": [-12, 26, 0], "head": [26, -58, 0], "uaR": [34, 74, 0], "faR": [44, 0, 0], "haR": [-96, 0, 0], "uaL": [-34, 0, -30], "faL": [40, 0, 0], "thR": [78, 0, 6], "shR": [-92, 0, 0], "thL": [-14, 0, -8], "shL": [-62, 0, 0]})
	var b1s := _mix(lungeR, {"pos": Vector3(0, -.08, -.1), "hips": [4, -24, 0], "spine": [8, -14, 0], "chest": [12, -26, 0], "head": [-4, 52, 0], "uaR": [138, -44, 0], "faR": [6, 0, 0], "haR": [-72, 0, 0], "uaL": [-36, 0, -54], "faL": [20, 0, 0]})
	CLIPS["b1"] = [[0.0, guard], [.07, b1w], [.15, _mix(b1s, {"ease": .4})], [.28, _mix(b1s, {"chest": [16, -36, 0], "uaR": [156, -62, 0]})], [.5, guard]]
	var b2w := _mix(k.f0, {"pos": Vector3(0, -.24, .14), "hips": [0, -60, 0], "chest": [0, -22, 0], "head": [6, 78, 0], "uaR": [58, -30, 14], "faR": [112, 0, 0], "haR": [-54, 0, 0], "uaL": [84, 20, 0], "faL": [6, 0, 0], "thR": [30, 0, 8], "shR": [-70, 0, 0]})
	var b2s := _mix(k.f1, {"pos": Vector3(0, -.36, -.26), "hips": [-16, 24, 0], "spine": [-12, 12, 0], "chest": [-4, 18, 0], "head": [22, -48, 0], "uaR": [88, 12, 0], "uaL": [-54, 0, -30], "thL": [90, 0, -4], "shL": [-84, 0, 0], "thR": [-52, 0, 6], "shR": [-6, 0, 0]})
	CLIPS["b2"] = [[0.0, b1s], [.08, b2w], [.15, _mix(b2s, {"ease": .3})], [.32, b2s], [.52, guard]]
	var kick := {"pos": Vector3(0, .1, -.04), "hips": [24, 0, -8], "spine": [16, 0, 0], "chest": [12, 0, 0], "head": [-14, 0, 0], "uaR": [-40, 0, 58], "faR": [30, 0, 0], "haR": [-110, 0, 0], "uaL": [40, 0, -70], "faL": [60, 0, 0], "thR": [104, 0, 4], "shR": [-4, 0, 0], "ftR": [22, 0, 0], "thL": [-26, 0, -4], "shL": [-16, 0, 0], "ftL": [-24, 0, 0]}
	var chamber := _mix(kick, {"thR": [96, 0, 10], "shR": [-124, 0, 0], "hips": [4, 0, 0], "pos": Vector3(0, .02, 0)})
	CLIPS["b3"] = [[0.0, b2s], [.09, _mix(chamber, {"spin": 170.0})], [.18, _mix(kick, {"spin": 352.0, "ease": .5})], [.29, _mix(kick, {"spin": 372.0})], [.42, _mix(k.a1w, {"spin": 368.0})], [.62, _mix(guard, {"spin": 360.0})]]
	var ball := {"hips": [-30, 0, 0], "spine": [-26, 0, 0], "chest": [-20, 0, 0], "head": [-10, 0, 0], "thL": [112, 0, -4], "shL": [-128, 0, 0], "thR": [104, 0, 4], "shR": [-122, 0, 0]}
	var over := _mix(k.a3w, ball)
	CLIPS["b4"] = [[0.0, _mix(k.h0, {})], [.1, _mix(over, {"pos": Vector3(0, .75, 0), "tumble": -110.0})], [.23, _mix(over, {"pos": Vector3(0, .95, 0), "tumble": -290.0})], [.31, _mix(k.a3s, {"pos": Vector3(0, -.42, -.12), "tumble": -360.0, "ease": 2.0})], [.56, _mix(k.a3s, {"pos": Vector3(0, -.42, -.12), "tumble": -360.0})], [.84, _mix(guard, {"tumble": -360.0})]]
	# ---- cut straight out of a dodge
	var sl := _mix(lungeL, {"pos": Vector3(0, -.5, -.1), "hips": [-24, 34, 0], "spine": [-16, 12, 0], "chest": [-6, 22, 0], "head": [30, -56, 0], "uaR": [66, 52, 0], "faR": [8, 0, 0], "haR": [-84, 0, 0], "uaL": [-46, 0, -40], "faL": [14, 0, 0], "thL": [108, 0, -8], "shL": [-112, 0, 0], "thR": [-36, 0, 14], "shR": [-14, 0, 0]})
	CLIPS["rush"] = [[0.0, _mix(k.u0, {"pos": Vector3(0, -.4, 0)})], [.1, _mix(sl, {"ease": .3})], [.34, sl], [.58, guard]]
	# ---- executions
	var away := _mix(k.a2f, {"pos": Vector3(0, -.4, -.1), "hips": [-14, -30, 0], "head": [18, 40, 0]})
	var flick := _mix(guard, {"pos": Vector3(0, -.04, 0), "hips": [0, -8, 0], "chest": [4, -12, 0], "head": [10, 6, 0], "uaR": [18, -8, 62], "faR": [4, 0, 0], "haR": [-70, 0, 0], "uaL": [4, 0, -14], "faL": [20, 0, 0], "thL": [8, 0, -8], "shL": [-8, 0, 0], "thR": [-6, 0, 10], "shR": [-8, 0, 0]})
	var raise := _mix(flick, {"uaR": [96, 28, 0], "faR": [70, 0, 0], "haR": [-30, 0, 0], "chest": [4, 10, 0]})
	CLIPS["exec1"] = [[0.0, guard], [.16, k.u0], [.24, _mix(k.a2s, {"ease": .3})], [.36, away], [.74, away], [.92, raise], [1.02, _mix(flick, {"ease": .4})], [1.2, flick], [1.4, guard]]
	var stomp := _mix(kick, {"pos": Vector3(0, .5, -.1), "thR": [92, 0, 0], "thL": [30, 0, 0], "shL": [-110, 0, 0]})
	CLIPS["exec2"] = [[0.0, k.h0], [.13, _mix(stomp, {"shR": [-90, 0, 0]})], [.2, _mix(stomp, {"ease": .4})], [.34, _mix(over, {"pos": Vector3(0, 1.25, .1), "tumble": 180.0})], [.5, _mix(k.s0, {"pos": Vector3(0, 1.1, 0), "tumble": 360.0})], [.62, _mix(k.a3s, {"pos": Vector3(0, -.42, -.12), "tumble": 360.0, "ease": 2.2})], [.95, _mix(k.a3s, {"pos": Vector3(0, -.42, -.12), "tumble": 360.0})], [1.25, _mix(guard, {"tumble": 360.0})]]
	CLIPS["chiburi"] = [[0.0, guard], [.2, raise], [.32, _mix(flick, {"ease": .35})], [.85, flick], [1.1, _mix(k.u0, {"pos": Vector3(0, -.06, 0), "spine": [-4, -6, 0], "hips": [0, -20, 0], "thL": [20, 10, 0], "shL": [-24, 0, 0], "thR": [-8, 0, 8], "shR": [-14, 0, 0], "head": [14, 26, 0]})], [1.6, guard]]
	CLIPS["flourish"] = [[0.0, guard], [.3, raise], [.5, _mix(flick, {"uaR": [60, -40, 40], "haR": [-200, 0, 0]})], [.7, _mix(flick, {"uaR": [20, -8, 50], "haR": [-300, 0, 0]})], [.95, _mix(flick, {"uaR": [40, 0, 24], "haR": [-430, 0, 0]})], [1.4, _mix(guard, {"haR": [-412, 0, 0]})]]
	# ---- dodges by direction
	CLIPS["roll_f"] = [[0.0, _mix(ball, {"pos": Vector3(0, -.3, 0)})], [.09, _mix(ball, {"pos": Vector3(0, -.42, 0), "tumble": -130.0, "uaR": [70, 0, 10], "faR": [80, 0, 0], "uaL": [70, 0, -10], "faL": [80, 0, 0]})], [.2, _mix(ball, {"pos": Vector3(0, -.42, 0), "tumble": -300.0, "uaR": [50, 0, 14], "faR": [80, 0, 0], "uaL": [60, 0, -10], "faL": [80, 0, 0]})], [.29, _mix(guard, {"pos": Vector3(0, -.3, 0), "tumble": -360.0, "thL": [80, 0, 0], "shL": [-96, 0, 0]})], [.45, _mix(guard, {"tumble": -360.0})]]
	var arch := {"hips": [18, 0, 0], "spine": [22, 0, 0], "chest": [20, 0, 0], "head": [24, 0, 0], "uaR": [170, 0, 14], "faR": [6, 0, 0], "haR": [-150, 0, 0], "uaL": [172, 0, -14], "faL": [4, 0, 0], "thL": [10, 0, -6], "shL": [-24, 0, 0], "thR": [-14, 0, 6], "shR": [-40, 0, 0]}
	CLIPS["flip_b"] = [[0.0, _mix(guard, {"pos": Vector3(0, -.3, 0)})], [.07, _mix(arch, {"pos": Vector3(0, .15, 0), "tumble": 70.0})], [.17, _mix(arch, {"pos": Vector3(0, .5, 0), "tumble": 200.0})], [.29, _mix(guard, {"pos": Vector3(0, -.28, 0), "tumble": 360.0})], [.45, _mix(guard, {"tumble": 360.0})]]
	var whirl := _mix(guard, {"pos": Vector3(0, -.26, 0), "hips": [-12, 0, 0], "spine": [-10, 0, 0], "uaR": [40, 0, 74], "faR": [10, 0, 0], "haR": [-90, 0, 0], "uaL": [40, 0, -70], "faL": [20, 0, 0], "thL": [50, 0, -10], "shL": [-80, 0, 0], "thR": [-10, 0, 20], "shR": [-40, 0, 0]})
	CLIPS["spin_l"] = [[0.0, _mix(whirl, {"spin": 0.0})], [.15, _mix(whirl, {"spin": 210.0, "pos": Vector3(0, .02, 0)})], [.29, _mix(whirl, {"spin": 360.0})], [.45, _mix(guard, {"spin": 360.0})]]
	CLIPS["spin_r"] = [[0.0, _mix(whirl, {"spin": 0.0})], [.15, _mix(whirl, {"spin": -210.0, "pos": Vector3(0, .02, 0)})], [.29, _mix(whirl, {"spin": -360.0})], [.45, _mix(guard, {"spin": -360.0})]]
	# ---- enemies: new attacks
	CLIPS["leap_wind"] = [[0.0, guard], [.22, _mix(k.h0, {"uaR": [-20, -20, 20]})], [3.0, _mix(k.h0, {"uaR": [-20, -20, 20]})]]
	CLIPS["leap_hit"] = [[0.0, k.h0], [.16, _mix(k.s0, {"pos": Vector3(0, .2, 0)})], [.36, _mix(k.s0, {"pos": Vector3(0, .2, 0)})], [.44, _mix(k.a3s, {"ease": 2.0})], [.72, k.a3s], [1.0, guard]]
	CLIPS["whirl_hit"] = [[0.0, k.a1w], [.12, _mix(k.a4s, {"spin": 190.0, "pos": Vector3(0, -.1, 0)})], [.3, _mix(k.a4s, {"spin": 560.0, "pos": Vector3(0, -.1, 0)})], [.45, _mix(k.a1f, {"spin": 720.0})], [.8, _mix(guard, {"spin": 720.0})]]
	var bash0 := _mix(guard, {"pos": Vector3(0, -.24, .1), "hips": [-6, 34, 0], "chest": [-4, 16, 0], "head": [10, -44, 0], "uaL": [16, -40, 0], "faL": [104, 0, 0], "haL": [-110, 24, 0], "uaR": [-20, 0, 30]})
	var bash1 := _mix(lungeL, {"pos": Vector3(0, -.24, -.16), "hips": [-14, -22, 0], "chest": [-6, -18, 0], "head": [16, 34, 0], "uaL": [84, -8, 0], "faL": [22, 0, 0], "haL": [-100, 10, 0], "uaR": [-40, 0, 40], "faR": [20, 0, 0], "haR": [-90, 0, 0]})
	CLIPS["bash_wind"] = [[0.0, guard], [.25, bash0], [3.0, bash0]]
	CLIPS["bash_hit"] = [[0.0, bash0], [.09, _mix(bash1, {"ease": .4})], [.4, bash1], [.75, guard]]
	CLIPS["fkick_hit"] = [[0.0, chamber], [.08, _mix(kick, {"hips": [44, 0, 0], "ease": .4})], [.34, _mix(kick, {"hips": [44, 0, 0]})], [.5, _mix(ball, {"tumble": 0.0})], [.75, guard]]
	CLIPS["drop"] = [[0.0, _mix(ball, {"tumble": -180.0, "uaR": [150, 0, 30], "uaL": [60, 0, -60]})], [.3, _mix(ball, {"tumble": -360.0, "uaR": [120, 0, 40], "uaL": [60, 0, -60]})], [3.0, _mix(ball, {"tumble": -360.0, "uaR": [120, 0, 40], "uaL": [60, 0, -60]})]]
	# ---- being hit, and dying
	CLIPS["hurt_l"] = [[0.0, _mix(k.hu, {"hips": [6, 40, 10], "spine": [4, 24, 14], "chest": [4, 30, 14], "head": [10, 34, 16], "uaL": [70, 0, -70]})], [.13, _mix(k.hu, {"hips": [6, 44, 12], "spine": [4, 26, 16], "chest": [4, 34, 16], "head": [6, 20, 16], "uaL": [60, 0, -80]})], [.36, guard]]
	CLIPS["hurt_r"] = [[0.0, _mix(k.hu, {"hips": [6, -44, -10], "spine": [4, -24, -14], "chest": [4, -32, -14], "head": [10, -30, -16], "uaR": [60, 0, 80]})], [.13, _mix(k.hu, {"hips": [6, -48, -12], "spine": [4, -26, -16], "chest": [4, -36, -16], "head": [6, -18, -16], "uaR": [50, 0, 88]})], [.36, guard]]
	CLIPS["hurt_low"] = [[0.0, _mix(k.hu, {"pos": Vector3(0, -.2, .1), "hips": [-26, 0, 0], "spine": [-34, 0, 0], "chest": [-24, 0, 0], "head": [-14, 0, 0], "uaR": [60, 30, 0], "faR": [90, 0, 0], "uaL": [60, -30, 0], "faL": [90, 0, 0], "thL": [40, 0, -6], "shL": [-60, 0, 0], "thR": [20, 0, 8], "shR": [-60, 0, 0]})], [.16, _mix(k.hu, {"pos": Vector3(0, -.24, .1), "hips": [-30, 0, 0], "spine": [-36, 0, 0], "chest": [-26, 0, 0], "head": [-20, 0, 0], "uaR": [60, 30, 0], "faR": [96, 0, 0], "uaL": [60, -30, 0], "faL": [96, 0, 0], "thL": [44, 0, -6], "shL": [-66, 0, 0], "thR": [24, 0, 8], "shR": [-70, 0, 0]})], [.4, guard]]
	var face := _mix(k.lie, {"hips": [-88, 0, 0], "uaL": [150, 0, -40], "uaR": [40, 0, 70], "thL": [-4, 0, -12], "thR": [6, 0, 12], "head": [0, 50, 0]})
	CLIPS["die_knee"] = [[0.0, _mix(k.hu, {})], [.28, _mix(k.kn, {"thL": [4, 0, -8], "shL": [-100, 0, 0], "spine": [10, 0, 0], "chest": [10, 0, 0], "head": [20, 0, 0], "uaR": [6, 0, 20], "uaL": [6, 0, -20]})], [.62, _mix(k.kn, {"thL": [4, 0, -8], "shL": [-100, 0, 0], "spine": [-8, 0, 0], "head": [-20, 0, 0], "uaR": [0, 0, 14], "uaL": [0, 0, -14]})], [.86, _mix(face, {"ease": 2.0})], [3.0, face]]
	CLIPS["die_spin"] = [[0.0, k.hu], [.2, _mix(k.hu, {"pos": Vector3(0, .1, 0), "spin": 260.0, "uaR": [70, 0, 90], "uaL": [70, 0, -90], "thL": [40, 0, -10], "shL": [-70, 0, 0]})], [.42, _mix(face, {"pos": Vector3(0, -.4, 0), "hips": [-50, 0, 0], "spin": 500.0})], [.55, _mix(face, {"spin": 540.0})], [3.0, _mix(face, {"spin": 540.0})]]
	CLIPS["die_flip"] = [[0.0, k.hu], [.16, _mix(k.hu, {"pos": Vector3(0, .4, 0), "tumble": 120.0, "uaR": [120, 0, 60], "uaL": [130, 0, -60]})], [.36, _mix(k.hu, {"pos": Vector3(0, .3, 0), "tumble": 280.0, "uaR": [90, 0, 80], "uaL": [90, 0, -80], "thL": [50, 0, -10], "thR": [30, 0, 12]})], [.52, _mix(k.lie, {"tumble": 360.0, "ease": 2.0})], [3.0, _mix(k.lie, {"tumble": 360.0})]]
