extends Node3D
# The Kurogane shrine courtyard, built from code.
const M = preload("res://scripts/meshlib.gd")
var mat: ShaderMaterial; var line: ShaderMaterial; var props := []
var noise: Texture2D
var rng := RandomNumberGenerator.new()
var snow: CPUParticles3D
var hall_light: OmniLight3D
var skym: ShaderMaterial; var env: Environment; var sun: DirectionalLight3D; var leaves: CPUParticles3D; var mistm: ShaderMaterial; var cool := 0.0; var win_col := "ffb060"; var burning := true; var gates := []; var forest; var flies: CPUParticles3D
const Forest = preload("res://scripts/forest.gd")
const HOT := {"hor": Vector3(.30, .34, .20), "mid": Vector3(.05, .17, .17), "top": Vector3(.015, .05, .09), "glo": Vector3(.60, .26, .05), "halo": Vector3(.42, .40, .16), "ma": Vector3(1, .93, .70), "mb": Vector3(.92, .76, .48), "c1": Vector3(.07, .19, .18), "c2": Vector3(.03, .10, .12)}
const MTN := {"hor": Vector3(.46, .17, .16), "mid": Vector3(.12, .09, .25), "top": Vector3(.02, .03, .12), "glo": Vector3(.85, .28, .05), "halo": Vector3(.20, .22, .42), "ma": Vector3(.96, .95, 1), "mb": Vector3(.76, .78, .92), "c1": Vector3(.24, .11, .20), "c2": Vector3(.10, .06, .16)}
const Mount = preload("res://scripts/mount.gd"); var mount
const FOG := Color(.13, .33, .27)
const COLD := {"hor": Vector3(.10, .42, .52), "mid": Vector3(.04, .14, .30), "top": Vector3(.012, .03, .11), "glo": Vector3(.05, .22, .26), "halo": Vector3(.10, .32, .42), "ma": Vector3(.86, .97, 1), "mb": Vector3(.58, .80, .90), "c1": Vector3(.05, .18, .30), "c2": Vector3(.02, .07, .17)}
static func path_x(z: float) -> float: return 7.0 * sin((z - 20.0) * PI / 80.0) if z > 20.0 and z < 180.0 else 0.0

func _ready() -> void:
	rng.seed = 7; noise = load("res://art/noise.png")
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/toon.gdshader"); mat.set_shader_parameter("noise", noise); mat.set_shader_parameter("rim_amt", .3); mat.set_shader_parameter("shade", Color(.46, .60, .66))
	var o := ShaderMaterial.new(); o.shader = load("res://shaders/outline.gdshader"); o.set_shader_parameter("width", .006); mat.next_pass = o; line = o
	var we := WorldEnvironment.new(); var e := Environment.new()
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader"); sm.set_shader_parameter("noise", noise)
	skym = sm; env = e
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 16; e.fog_depth_end = 95; e.fog_density = .80; e.fog_sky_affect = 0.0; e.fog_light_color = FOG; e.fog_light_energy = 1.0
	var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.glow_enabled = true; e.glow_intensity = .55; e.glow_bloom = .02; e.glow_hdr_threshold = 1.0
	we.environment = e; add_child(we)
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 152, 0); sun.light_color = Color("fff0cf"); sun.light_energy = .95
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 34; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.2
	add_child(sun)
	hall_light = OmniLight3D.new(); hall_light.position = Vector3(0, 5, -22); hall_light.omni_range = 20; hall_light.light_color = Color("ff7a2e"); hall_light.light_energy = 1.1; add_child(hall_light)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(240, 440); g.mesh = pm; g.position.z = 110
	var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/ground.gdshader"); gm.set_shader_parameter("noise", noise); g.material_override = gm; add_child(g)
	_hall(Vector3(0, 0, -31), 1.0, 0.0); _hall(Vector3(-27, 0, -20), .62, .9); _hall(Vector3(27, 0, -20), .62, -.9)
	_torii(); _fence(); _mountains(); _road(); _lake(); _mist()
	for a in [.35, .8, 1.35, 1.95, 2.45, 2.85, -.35, -.8, -1.35, -1.95, -2.45, -2.85]:
		if absf(a) > 2.7: continue
		_lantern(Vector3(sin(a) * 19.6, 0, cos(a) * 19.6))
	forest = Forest.new(); add_child(forest); forest.setup(self)
	burning = true; mount = Mount.new(); add_child(mount); mount.setup(self)
	snow = _particles(150, Color(.80, .95, .70, 1), .02, Vector3(16, 1, 16), Vector3(-.6, -1.6, .3), 7.0, 8.0)
	add_child(snow)
	leaves = _particles(90, Color(.85, .1, .2), .11, Vector3(15, 2, 15), Vector3(-1.1, -.9, .5), 8.0, 6.0); leaves.angular_velocity_min = -160; leaves.angular_velocity_max = 160; leaves.angle_max = 360; leaves.tangential_accel_min = -.6; leaves.tangential_accel_max = .6
	var lm := QuadMesh.new(); lm.size = Vector2(.15, .085); var lmm := StandardMaterial3D.new(); lmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lmm.vertex_color_use_as_albedo = true; lmm.cull_mode = BaseMaterial3D.CULL_DISABLED; lm.material = lmm; leaves.mesh = lm; leaves.particle_flag_rotate_y = true; leaves.color = Color(.9, .12, .2); add_child(leaves)
	flies = _particles(46, Color(1.6, 2.6, .5), .055, Vector3(13, 1.4, 13), Vector3(.25, .12, .2), 5.0, 1.6); flies.spread = 180; flies.tangential_accel_min = -.5; flies.tangential_accel_max = .5
	var fg := GradientTexture2D.new(); fg.fill = GradientTexture2D.FILL_RADIAL; fg.fill_from = Vector2(.5, .5); fg.fill_to = Vector2(.5, 0); fg.gradient = Gradient.new(); fg.gradient.set_color(0, Color.WHITE); fg.gradient.set_color(1, Color(1, 1, 1, 0)); fg.gradient.add_point(.22, Color.WHITE); fg.gradient.add_point(.3, Color(1, 1, 1, .3))
	var fm: StandardMaterial3D = flies.mesh.material; fm.albedo_texture = fg; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; (flies.mesh as QuadMesh).size = Vector2(.17, .17)
	var fc := Curve.new(); for k in 9: fc.add_point(Vector2(k / 8.0, [0, 1, .15, 1, .5, .1, 1, .3, 0][k]))
	flies.scale_amount_curve = fc; add_child(flies)
	var em := _particles(70, Color(3, .8, .25), .035, Vector3(22, 1, 8), Vector3(.8, 2.2, 1.6), 6.0, .5); em.position = Vector3(0, 1, -20); add_child(em)

func _particles(n: int, col: Color, size: float, ext: Vector3, dir: Vector3, life: float, y: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = ext; p.position.y = y
	p.direction = dir.normalized(); p.spread = 14; p.gravity = Vector3.ZERO; p.initial_velocity_min = dir.length() * .6; p.initial_velocity_max = dir.length() * 1.2
	p.scale_amount_min = .5; p.scale_amount_max = 1.5
	var q := QuadMesh.new(); q.size = Vector2(size, size); var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; p.mesh = q
	return p

func _add(m, pos := Vector3.ZERO, ry := 0.0, s := 1.0) -> MeshInstance3D:
	if m.v.is_empty(): return null
	var i := MeshInstance3D.new(); i.mesh = m.commit(false); i.material_override = mat; i.position = pos; i.rotation.y = ry; i.scale = Vector3.ONE * s; add_child(i); props.append(i); return i

func _b(m, p: Vector3, s: Vector3, c: String, rot := Vector3.ZERO, kind := 0.0, taper := 1.0, line := 1.0) -> void:
	m.box(Transform3D(Basis.from_euler(rot), p), s, 0, Color(c), kind, line, taper)

func _roof(m, y: float, w: float, d: float, h: float) -> void:
	# swept eaves: a square loft that flares at the bottom
	var rr := []
	for k in [[0.0, 1.0], [.05, 1.0], [.18, .84], [.45, .62], [.8, .47], [1.0, .42]]:
		rr.append(M.ring(Vector3(0, y + k[0] * h, 0), w * k[1] * .5, d * k[1] * .5, 0))
	m.loft(rr, Color("4a4372"), 32, 0.0, 1.0, 7.0)
	_b(m, Vector3(0, y + h + .12, 0), Vector3(w * .46, .35, .5), "2f2a4a")
	for k in [-1, 1]:
		m.spike(Vector3(w * .22 * k, y + h + .2, 0), Vector3(k, .6, 0), 1.3, .16, .2, Vector3(0, 1.4, 0), 0, Color("c9973c"))
		for z in [-1, 1]: m.spike(Vector3(w * .47 * k, y + .2, d * .47 * z), Vector3(k, .25, z), 1.3, .3, .14, Vector3(0, 1.1, 0), 0, Color("4a4372"))

func _hall(pos: Vector3, s: float, ry: float) -> void:
	var m := M.new()
	_b(m, Vector3(0, .6, 0), Vector3(21, 1.2, 12), "6a6388"); _b(m, Vector3(0, .3, 7), Vector3(7, .6, 2), "7a7398"); 
	_b(m, Vector3(0, 3.6, 0), Vector3(17, 4.8, 8), "3a1a2a")
	for i in 7:
		var x := -9.0 + i * 3.0
		m.loft([M.ring(Vector3(x, 1.2, 4.6), .26, .26, 0), M.ring(Vector3(x, 6, 4.6), .22, .22, 0)], Color("b02a34"), 8)
	for i in 6: _b(m, Vector3(-7.5 + i * 3.0, 3.4, 4.05), Vector3(2.1, 3.6, .1), win_col, Vector3.ZERO, 1.0, 1.0, 0.0)
	for i in 6:
		for j in 3: _b(m, Vector3(-8.3 + i * 3.0 + j * .8, 3.4, 4.12), Vector3(.07, 3.6, .06), "3a1a2a", Vector3.ZERO, 0.0, 1.0, 0.0)
		_b(m, Vector3(-7.5 + i * 3.0, 3.4, 4.12), Vector3(2.1, .08, .06), "3a1a2a", Vector3.ZERO, 0.0, 1.0, 0.0)
	_b(m, Vector3(0, 6.0, 4.6), Vector3(19, .5, .4), "b02a34")
	_roof(m, 6.2, 24, 15, 3.2)
	_b(m, Vector3(0, 10.2, 0), Vector3(10, 2.2, 5.5), "3a1a2a")
	for i in 3: _b(m, Vector3(-3 + i * 3.0, 10.2, 2.8), Vector3(1.8, 1.3, .1), win_col, Vector3.ZERO, 1.0, 1.0, 0.0)
	_roof(m, 11.2, 15, 9.5, 3.0)
	_add(m, pos, ry, s)
	if not burning: return
	for i in 9:
		var p := Vector3(rng.randf_range(-9, 9), [6.5, 8.6, 11.8, 1.2][i % 4], rng.randf_range(2, 5))
		_flame(pos + Basis(Vector3.UP, ry) * p * s, rng.randf_range(3, 5.4) * s, rng.randf_range(4.5, 8) * s)

func _flame(p: Vector3, w: float, h: float) -> void:
	var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.center_offset = Vector3(0, .5, 0); f.mesh = q; f.position = p; f.scale = Vector3(w, h, 1)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/flame.gdshader"); m.set_shader_parameter("noise", noise); m.set_shader_parameter("seed", rng.randf() * 5.0)
	f.material_override = m; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2)); add_child(f)

func _torii() -> void:
	var m := M.new()
	for k in [-1, 1]:
		m.loft([M.ring(Vector3(3.6 * k, 0, 0), .52, .52, 0), M.ring(Vector3(3.6 * k, .7, 0), .5, .5, 0), M.ring(Vector3(3.6 * k, .72, 0), .38, .38, 0), M.ring(Vector3(3.2 * k, 7.2, 0), .32, .32, 0)], Color("c42836"), 12)
		m.loft([M.ring(Vector3(3.6 * k, 0, 0), .56, .56, 0), M.ring(Vector3(3.6 * k, .7, 0), .54, .54, 0)], Color("2f2a45"), 12)
	_b(m, Vector3(0, 5.6, 0), Vector3(8.4, .5, .4), "c42836"); _b(m, Vector3(0, 6.3, 0), Vector3(.7, 1.0, .25), "2f2a45")
	var rr := []
	for i in 13:
		var f := i / 12.0 * 2.0 - 1.0
		rr.append([Vector3(f * 5.6, 7.3 + f * f * .6, 0), Vector3(0, .3, 0), Vector3(0, 0, .42), 0, 0, 0.0])
	m.loft(rr, Color("c42836"), 8, 0.0, 1.0, 5.0)
	for r in rr: r[0] += Vector3(0, .42, 0); r[1] *= .5; r[2] *= 1.25
	m.loft(rr, Color("2f2a45"), 8, 0.0, 1.0, 5.0)
	for i in 5:
		var x := -2.4 + i * 1.2
		_b(m, Vector3(x, 5.0, 0), Vector3(.26, .8, .03), "f2eef8", Vector3(0, 0, .1 * (i - 2)))
	_add(m, Vector3(0, 0, 22.5))

func _fence() -> void:
	var m := M.new(); var n := 64
	for i in n:
		var a := TAU * i / n
		if cos(a) > .955: continue
		var p := Vector3(sin(a) * 21.4, 0, cos(a) * 21.4)
		_b(m, p + Vector3(0, .5, 0), Vector3(.2, 1.0, .2), "a8303c", Vector3(0, a, 0)); _b(m, p + Vector3(0, 1.05, 0), Vector3(.26, .1, .26), "e8e4f2", Vector3(0, a, 0))
		if cos(a + TAU / n) > .955: continue
		var a2 := a + TAU / n * .5
		for y in [.45, .85]: _b(m, Vector3(sin(a2) * 21.4, y, cos(a2) * 21.4), Vector3(2.12, .1, .09), "a8303c", Vector3(0, a2, 0))
	_add(m)

func _lantern(p: Vector3) -> void:
	var m := M.new(); var c := "8a83a8"
	_b(m, Vector3(0, .12, 0), Vector3(.8, .24, .8), c); m.loft([M.ring(Vector3(0, .2, 0), .2, .2, 0), M.ring(Vector3(0, 1.1, 0), .16, .16, 0)], Color(c), 8)
	_b(m, Vector3(0, 1.18, 0), Vector3(.66, .16, .66), c); _b(m, Vector3(0, 1.48, 0), Vector3(.4, .44, .4), "ffb050", Vector3.ZERO, 1.0, 1.0, 0.0)
	for k in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: _b(m, Vector3(.2 * k[0], 1.48, .2 * k[1]), Vector3(.09, .46, .09), c)
	_b(m, Vector3(0, 1.84, 0), Vector3(.95, .3, .95), c, Vector3.ZERO, 0.0, .35); _b(m, Vector3(0, 1.98, 0), Vector3(.62, .12, .62), "eceaf8", Vector3.ZERO, 0.0, .6); m.ball(Vector3(0, 2.1, 0), Vector3(.1, .14, .1), 0, Color(c))
	_add(m, p, atan2(p.x, p.z))

func _tree(p: Vector3, s: float) -> void:
	var m := M.new(); var bark := Color("3d2a44")
	var rr := []; var q := Vector3.ZERO
	for i in 7:
		var f := i / 6.0
		rr.append(M.ring(q, .34 * (1.0 - f * .65), .34 * (1.0 - f * .65), 0)); q += Vector3(rng.randf_range(-.22, .22), .62, rng.randf_range(-.22, .22))
	m.loft(rr, bark, 9)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf(); var h: float = rng.randf_range(2.2, 3.6)
		m.spike(Vector3(0, h, 0), Vector3(cos(a), .7, sin(a)), 2.4, .12, .12, Vector3(0, .3, 0), 0, bark)
	for i in 15:
		var a := i * 2.4; var r := 2.0 * sqrt(rng.randf()); var y := 4.4 + rng.randf_range(-.7, 1.5) - r * .25
		var sz := rng.randf_range(.75, 1.25)
		m.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3(sz, sz * .72, sz), 0, Color(["c4243a", "d63a42", "a81c36", "e0524a"][i % 4]), 0.0, 9)
	_add(m, p, rng.randf() * TAU, s)

func _mountains() -> void:
	var m := M.new()
	var spots := []
	for i in 14:
		var a := lerpf(PI * .55, PI * 1.45, i / 13.0); spots.append([sin(a) * rng.randf_range(62, 78), cos(a) * rng.randf_range(60, 76), .6 if cos(a) < -.6 else 1.0])
	for i in 13:
		for k in [-1, 1]: spots.append([k * rng.randf_range(52, 74), -10.0 + i * 21.0 + rng.randf_range(-6, 6), 1.0])
	for i in 9: var a := lerpf(-1.2, 1.2, i / 8.0); spots.append([sin(a) * 74, 205 + cos(a) * rng.randf_range(68, 80), .5 if absf(a) < .5 else 1.0])
	for q in spots:
		var h: float = rng.randf_range(12, 27) * q[2]; var w := rng.randf_range(14, 23); var c := Vector3(q[0], -2, q[1]); var t := smoothstep(40.0, 150.0, q[1])
		var col := Color("1f4a48").lerp(Color("245070"), t)
		m.loft([M.ring(c, w, w, 0), M.ring(c + Vector3(1, h * .55, 0), w * .46, w * .5, 0), M.ring(c + Vector3(.5, h * .74, 0), w * .26, w * .28, 0)], col, 7, 0.0, 0.0)
		m.loft([M.ring(c + Vector3(.5, h * .72, 0), w * .28, w * .3, 0), M.ring(c + Vector3(0, h, 0), .4, .4, 0)], Color("3f7a6c").lerp(Color("9fd0dc"), t), 7, 0.0, 0.0)
	_add(m)

# red gates, then bamboo, then the lake shore
func _road() -> void:
	for i in 8:
		var z := 27.0 + i * 3.4; var m := M.new(); var tx := atan2(path_x(z + 1) - path_x(z - 1), 2.0)
		for k in [-1, 1]:
			m.loft([M.ring(Vector3(3.5 * k, 0, 0), .34, .34, 0), M.ring(Vector3(3.5 * k, .5, 0), .33, .33, 0)], Color("2f2a45"), 10); m.loft([M.ring(Vector3(3.5 * k, .5, 0), .25, .25, 0), M.ring(Vector3(3.3 * k, 5, 0), .22, .22, 0)], Color("d8303a"), 10)
		_b(m, Vector3(0, 4.1, 0), Vector3(7.4, .32, .26), "d8303a"); _b(m, Vector3(0, 5.1, 0), Vector3(8.6, .4, .46), "d8303a"); _b(m, Vector3(0, 5.42, 0), Vector3(9.1, .26, .62), "2f2a45")
		_add(m, Vector3(path_x(z), 0, z), tx)
	for i in 5:
		for k in [-1, 1]: var z := 30.0 + i * 7.0; _lantern(Vector3(path_x(z) + 4.9 * k, 0, z))
	var bm := M.new(); var n := 0
	for i in 150: # bamboo
		var z := rng.randf_range(66, 128); var off := rng.randf_range(5.2, 24); var x := path_x(z) + off * (1 if i % 2 else -1); var ok := true
		for c in [60.0, 105.0, 150.0]: if Vector2(x - path_x(c), z - c).length() < 11.6: ok = false
		if not ok: continue
		_bamboo(bm, Vector3(x, 0, z)); n += 1
		if n % 45 == 0: _add(bm); bm = M.new()
	_add(bm)
	for i in 16: # shafts of moonlight
		var z := 70.0 + i * 6.8; var q := QuadMesh.new(); q.size = Vector2(rng.randf_range(1.6, 3.6), 15); var f := MeshInstance3D.new(); f.mesh = q; f.position = Vector3(path_x(z) + rng.randf_range(-6, 6), 6, z); f.rotation = Vector3(0, PI + rng.randf_range(-.5, .5), .38)
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shaft.gdshader"); sm.set_shader_parameter("seed", i * 1.7); f.material_override = sm; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)
	for c in [60.0, 105.0, 150.0]:
		var gm := M.new(); var cx := path_x(c)
		for j in 26: # low stones around each clearing
			var a := TAU * j / 26.0; var p := Vector3(cx + sin(a) * 11.2, 0, c + cos(a) * 11.2)
			if absf(p.x - path_x(p.z)) < 4.6 and absf(cos(a)) > .6: continue
			_b(gm, p + Vector3(0, .3, 0), Vector3(rng.randf_range(.6, 1.2), rng.randf_range(.6, 1.1), .7), "6f7492", Vector3(0, rng.randf() * 3, .1), 0.0, .7)
		_add(gm)
		for k in [-1, 1]: _lantern(Vector3(cx + 11.0 * k, 0, c + 5))
		for e in [-1, 1]: # paper seals that close the clearing during an ambush
			var z2: float = c + e * 11.0; var s := M.new()
			for j in 9: _b(s, Vector3((j - 4) * .95, 1.5, 0), Vector3(.5, 2.6, .03), "f6efe0", Vector3(0, 0, .06 * sin(j * 2.0)), 0.0, 1.0); _b(s, Vector3((j - 4) * .95, 1.5, -.025), Vector3(.12, 1.7, .03), "d01c30", Vector3(0, 0, .06 * sin(j * 2.0)), 1.0, 1.0, 0.0)
			_b(s, Vector3(0, 2.95, 0), Vector3(9, .1, .1), "d8b25a"); var g := _add(s, Vector3(path_x(z2), 0, z2)); g.visible = false; gates.append(g)

func seal(i: int, on: bool) -> void: # i = clearing index, -1 opens everything
	for j in gates.size(): gates[j].visible = on and j / 2 == i

func _bamboo(m, p: Vector3) -> void:
	var h := rng.randf_range(8, 14); var r := rng.randf_range(.07, .13); var tilt := Vector3(rng.randf_range(-.12, .12), 1, rng.randf_range(-.12, .12)); var col: Color = [Color("3f8f7a"), Color("2f7a74"), Color("57a583")][rng.randi() % 3]
	var rr := []; var seg := 7
	for i in seg:
		var f := i / float(seg); var q := p + tilt * h * f + Vector3(tilt.x, 0, tilt.z) * h * f * f
		var rad := r * (1.0 - f * .55); rr.append(M.ring(q, rad * 1.25, rad * 1.25, 0)); rr.append(M.ring(q + Vector3(0, .09, 0), rad, rad, 0))
	m.loft(rr, col, 6)
	for i in 5:
		var f := rng.randf_range(.5, .98); var q := p + tilt * h * f + Vector3(tilt.x, 0, tilt.z) * h * f * f; var a := rng.randf() * TAU
		m.spike(q, Vector3(cos(a), .15, sin(a)), rng.randf_range(1.2, 2.2), .2, .05, Vector3(0, -1.0, 0), 0, col.lightened(.12))

func _lake() -> void:
	var L := Vector3(0, 0, 205); var m := M.new()
	for i in 40:
		var a := TAU * i / 40.0
		if cos(a) < -.94: continue
		var p := L + Vector3(sin(a) * 21.6, 0, cos(a) * 21.6)
		m.loft([M.ring(p, .16, .16, 0), M.ring(p + Vector3(0, 1.05, 0), .13, .13, 0)], Color("3f5f7a"), 8); m.ball(p + Vector3(0, 1.1, 0), Vector3(.2, .12, .2), 0, Color("dff4fa"))
		if cos(a + TAU / 40.0) < -.94: continue
		var a2 := a + TAU / 80.0; _b(m, L + Vector3(sin(a2) * 21.6, .72, cos(a2) * 21.6), Vector3(3.4, .1, .1), "c8a66a", Vector3(0, a2, 0))
	_add(m)
	win_col = "8fe6ff"; burning = false
	_hall(L + Vector3(0, 0, 44), 1.05, PI); _hall(L + Vector3(-33, 0, 24), .6, 2.3); _hall(L + Vector3(33, 0, 24), .6, -2.3)
	for i in 12: # moon lanterns floating over the ice
		var a := TAU * i / 12.0 + .2; var g := M.new(); g.ball(Vector3.ZERO, Vector3(.34, .42, .34), 0, Color("a8efff"), 1.0, 12, 0.0); g.loft([M.ring(Vector3(0, .38, 0), .16, .16, 0), M.ring(Vector3(0, .46, 0), .16, .16, 0)], Color("24405a"), 10); g.loft([M.ring(Vector3(0, -.46, 0), .16, .16, 0), M.ring(Vector3(0, -.38, 0), .16, .16, 0)], Color("24405a"), 10)
		_add(g, L + Vector3(sin(a) * 23.5, 3.0 + sin(i * 2.0) * .9, cos(a) * 23.5))
	var t := M.new() # drowned gate, half under the ice
	for k in [-1, 1]: t.loft([M.ring(Vector3(4.4 * k, -1, 0), .5, .5, 0), M.ring(Vector3(4.0 * k, 6.5, 0), .42, .42, 0)], Color("2f7f9a"), 12)
	_b(t, Vector3(0, 5.0, 0), Vector3(10, .55, .45), "2f7f9a"); _b(t, Vector3(0, 6.7, 0), Vector3(12.4, .6, .9), "2f7f9a"); _b(t, Vector3(0, 7.15, 0), Vector3(13, .35, 1.1), "1c3450"); _add(t, L + Vector3(0, 0, 29), 0.0)
	for i in 10: var a := lerpf(-2.3, 2.3, i / 9.0); _frost_tree(L + Vector3(sin(a), 0, cos(a)) * rng.randf_range(25, 31), rng.randf_range(.9, 1.35))

func _frost_tree(p: Vector3, s: float) -> void:
	var m := M.new()
	m.loft([M.ring(Vector3.ZERO, .32, .32, 0), M.ring(Vector3(.2, 1.8, .1), .22, .22, 0), M.ring(Vector3(-.1, 3.6, 0), .12, .12, 0)], Color("2c4a66"), 8)
	for i in 34: var a := i * 2.4; var h := rng.randf_range(2.4, 4.4); m.spike(Vector3(cos(a) * .9, h + .6, sin(a) * .9), Vector3(cos(a), .3, sin(a)), rng.randf_range(1.6, 2.9), .17, .1, Vector3(0, -2.4, 0), 0, Color(["bfeaf2", "9fd4e4", "d8f6fa"][i % 3]))
	_add(m, p, rng.randf() * TAU, s)

func _mist() -> void:
	mistm = ShaderMaterial.new(); mistm.shader = load("res://shaders/mist.gdshader"); mistm.set_shader_parameter("noise", noise)
	for y in [.35, .8]:
		var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(110, 330); g.mesh = pm; g.position = Vector3(0, y, 105); g.material_override = mistm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)

func _mtn(focus: Vector3) -> void: # colours of the mountain and the burning village
	mount.tick(focus)
	if cool < 0: return
	cool = -1.0; mount.visible = true; snow.visible = false; flies.visible = false; leaves.color = Color(.9, .25, .12)
	for k in MTN: skym.set_shader_parameter(k, MTN[k])
	skym.set_shader_parameter("moon", Vector3(-.95, .52, -.75)); skym.set_shader_parameter("aurora", 0.0)
	sun.light_color = Color("c6d0ff"); sun.rotation_degrees = Vector3(-34, -128, 0)
	env.fog_light_color = Color(.24, .13, .22); env.fog_depth_begin = 34; env.fog_depth_end = 230; env.fog_density = .62; mat.set_shader_parameter("rim_col", Color(1, .55, .3))

func tick(dt: float, focus: Vector3) -> void:
	if focus.x > 300.0: leaves.position = Vector3(focus.x, focus.y + 6, focus.z); _mtn(focus); return
	if cool < 0: cool = 9.0; mount.visible = false; snow.visible = true; flies.visible = true; env.fog_depth_begin = 16; env.fog_depth_end = 95; env.fog_density = .80
	snow.position = Vector3(focus.x, 8, focus.z); leaves.position = Vector3(focus.x, 6, focus.z); flies.position = Vector3(focus.x, 1.7, focus.z); forest.tick(focus)
	hall_light.light_energy = 1.1 + .2 * sin(Time.get_ticks_msec() * .011) * sin(Time.get_ticks_msec() * .0047)
	var t := smoothstep(35.0, 140.0, focus.z)
	if absf(t - cool) < .002 and dt < 1.0: return
	cool = t
	for k in HOT: skym.set_shader_parameter(k, (HOT[k] as Vector3).lerp(COLD[k], t))
	skym.set_shader_parameter("moon", Vector3(.42, .62, -1) if t < .3 else Vector3(0, .36, 1)); skym.set_shader_parameter("aurora", smoothstep(.55, 1.0, t))
	sun.light_color = Color("fff0cf").lerp(Color("c8ecff"), t); sun.rotation_degrees = Vector3(-42, lerpf(152, 28, smoothstep(.2, .8, t)), 0)
	env.fog_light_color = FOG.lerp(Color(.10, .34, .46), t); mistm.set_shader_parameter("col", Color("4f8f78").lerp(Color("8fd0e0"), t)); mistm.set_shader_parameter("amt", lerpf(.16, .30, t))
	leaves.color = Color(.9, .12, .2).lerp(Color(.65, .95, 1), t)
	var rim := Color(.75, 1, .55).lerp(Color(.45, .85, 1), t); mat.set_shader_parameter("rim_col", rim)

func quality(high: bool, phone: bool) -> void:
	mat.next_pass = line if high and not phone else null # phones keep ink lines on the fighters only
	for i in props: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if high and not phone else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visibility_range_end = 0.0 if not phone or i.get_parent() == mount else 95.0
	sun.shadow_enabled = high or not phone; snow.amount = 260 if high and not phone else 90; leaves.amount = 90 if high and not phone else 35
	env.glow_enabled = high or not phone; forest.quality(high, phone); mount.quality(high, phone); flies.amount = 46 if not phone else 18
	RenderingServer.directional_shadow_atlas_set_size(2048 if not phone else 1024, true)
