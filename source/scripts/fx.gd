extends Node3D
# Slashes, sparks, rings, afterimages and damage numbers.
var arc: ArrayMesh; var quad: QuadMesh; var flat: PlaneMesh
var live := []
var font: Font
var nums: Array[Label3D] = []; var ni := 0
var shard_mesh: Mesh
var trails := {}
var lights: Array[OmniLight3D] = []; var li := 0

func _ready() -> void:
	font = load("res://fonts/ui700.woff2")
	quad = QuadMesh.new(); flat = PlaneMesh.new(); flat.size = Vector2(2, 2)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		var f := i / 40.0; var a := lerpf(-1.9, 1.9, 1.0 - f)
		for y in 2:
			var r := lerpf(.35, 1.0, y)
			st.set_uv(Vector2(f, y)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(sin(a) * r, 0, -cos(a) * r))
	arc = st.commit()
	for i in 4:
		var o := OmniLight3D.new(); o.omni_range = 9; o.light_energy = 0; o.visible = false; add_child(o); lights.append(o)
	for i in 40:
		var l := Label3D.new(); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.font = font; l.outline_size = 14; l.outline_modulate = Color("14081c"); l.visible = false; l.fixed_size = true; l.pixel_size = .0011; l.render_priority = 5; l.outline_render_priority = 4
		add_child(l); nums.append(l)
	var pm := PrismMesh.new(); pm.size = Vector3(.07, .16, .015); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; pm.material = m; shard_mesh = pm

func clear() -> void:
	for l in live: l.n.queue_free()
	live.clear()
	for k in trails: trails[k].pts.clear()
	for n in nums: n.visible = false

func _mk(mesh: Mesh, sh: String, col: Color, life: float) -> Dictionary:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % sh); m.set_shader_parameter("col", col); m.set_shader_parameter("p", 0.0); n.material_override = m
	add_child(n); var d := {"n": n, "m": m, "t": 0.0, "life": life, "vel": Vector3.ZERO, "k": sh}; live.append(d); return d

# yaw = facing, roll tilts the cut, flip reverses its direction
func slash(pos: Vector3, yaw: float, roll: float, size: float, col: Color, flip := false, life := .22, pitch := 0.0) -> Dictionary:
	var d := _mk(arc, "slash", col, life)
	d.n.position = pos
	d.n.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(-size if flip else size, size, size))
	return d

func burst(pos: Vector3, size: float, col: Color, life := .14) -> void:
	var d := _mk(quad, "burst", col, life); d.n.position = pos; d.n.scale = Vector3.ONE * size; d.m.set_shader_parameter("seed", randf() * 6.0); d.n.custom_aabb = AABB(Vector3.ONE * -1, Vector3.ONE * 2)

func light(pos: Vector3, col: Color, e := 3.0) -> void:
	var o := lights[li]; li = (li + 1) % lights.size(); o.position = pos; o.light_color = col; o.light_energy = e; o.visible = true

func lane(pos: Vector3, yaw: float, length: float, w: float, life: float, col := Color(.3, .9, 1)) -> Dictionary:
	var d := _mk(flat, "ring", col, life); d.n.position = pos + Vector3(-sin(yaw), 0, -cos(yaw)) * length * .5 + Vector3(0, .05, 0); d.n.rotation.y = yaw; d.n.scale = Vector3(w, 1, length * .5); d.m.set_shader_parameter("mode", 2.0); d["enemy"] = true; return d

func dust(pos: Vector3, dir: Vector3, n := 5, col := Color(.72, .7, .9, .8)) -> void:
	for i in n:
		var d := _mk(quad, "puff", col, randf_range(.3, .55)); d.n.position = pos + Vector3(randf_range(-.25, .25), .12, randf_range(-.25, .25)); var s := randf_range(.35, .8); d.n.scale = Vector3.ONE * s
		d.vel = dir * randf_range(.6, 2.0) + Vector3(randf_range(-.8, .8), randf_range(.3, 1.1), randf_range(-.8, .8)); d.m.set_shader_parameter("seed", randf() * 9.0)

# ribbon that follows a blade; call every frame while it cuts
func trail(id: String, a: Vector3, b: Vector3, col: Color, on: bool) -> void:
	if not trails.has(id):
		var n := MeshInstance3D.new(); var im := ImmediateMesh.new(); n.mesh = im; n.custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 30, 700)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/trail.gdshader"); n.material_override = m; add_child(n); trails[id] = {"n": n, "im": im, "m": m, "pts": []}
	var t: Dictionary = trails[id]
	if on: t.pts.push_front([a, b]); t.m.set_shader_parameter("col", col)
	elif t.pts.size() > 0: t.pts.pop_back()
	while t.pts.size() > (13 if on else maxi(0, t.pts.size() - 1)): t.pts.pop_back()
	t.im.clear_surfaces()
	if t.pts.size() < 3: return
	t.im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var N: int = t.pts.size() - 1
	for i in N * 3 + 1: # smooth between frames
		var f := i / 3.0; var k := mini(int(f), N - 1); var u := f - k
		var p0: Array = t.pts[maxi(k - 1, 0)]; var p1: Array = t.pts[k]; var p2: Array = t.pts[k + 1]; var p3: Array = t.pts[mini(k + 2, N)]
		for e in 2:
			t.im.surface_set_uv(Vector2(f / N, e)); t.im.surface_add_vertex((p1[e] as Vector3).cubic_interpolate(p2[e], p0[e], p3[e], u))
	t.im.surface_end()

func ring(pos: Vector3, size: float, col: Color, life := .45) -> void:
	var d := _mk(flat, "ring", col, life); d.n.position = pos + Vector3(0, .05, 0); d.n.scale = Vector3(size, 1, size); d.m.set_shader_parameter("mode", 1.0)

func warn(pos: Vector3, size: float, life: float) -> Dictionary:
	var d := _mk(flat, "ring", Color(1, .16, .14), life); d.n.position = pos + Vector3(0, .04, 0); d.n.scale = Vector3(size, 1, size); d["enemy"] = true; return d

func shards(pos: Vector3, dir: Vector3, n: int, col: Color, sp := 6.0) -> void:
	var p := CPUParticles3D.new(); p.mesh = shard_mesh; p.amount = n; p.one_shot = true; p.explosiveness = 1.0; p.lifetime = .7; p.local_coords = false
	p.direction = dir if dir.length() > .1 else Vector3.UP; p.spread = 55; p.initial_velocity_min = sp * .35; p.initial_velocity_max = sp; p.gravity = Vector3(0, -9, 0)
	p.angular_velocity_min = -600; p.angular_velocity_max = 600; p.angle_max = 360; p.scale_amount_min = .4; p.scale_amount_max = 1.3
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; p.color = col
	p.position = pos; add_child(p); p.emitting = true
	live.append({"n": p, "m": null, "t": 0.0, "life": .9, "vel": Vector3.ZERO, "k": "p"})

func ghost(rig, col: Color, life := .35) -> void:
	if DisplayServer.get_name() == "headless": return
	var n := MeshInstance3D.new(); n.mesh = rig.mi.bake_mesh_from_current_skeleton_pose(); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = col; n.material_override = m
	add_child(n); n.global_transform = rig.mi.global_transform
	live.append({"n": n, "m": m, "t": 0.0, "life": life, "vel": Vector3.ZERO, "k": "ghost", "a": col.a})

func number(pos: Vector3, txt: String, col: Color, size := 44) -> void:
	var l := nums[ni]; ni = (ni + 1) % nums.size()
	l.text = txt; l.modulate = col; l.font_size = size; l.position = pos + Vector3(randf_range(-.3, .3), randf_range(0, .3), randf_range(-.3, .3)); l.visible = true
	l.set_meta("t", 0.0); l.set_meta("s", size)

func tick(dt: float, edt: float) -> void:
	for o in lights:
		if o.visible: o.light_energy = move_toward(o.light_energy, 0, dt * 16); o.visible = o.light_energy > .02
	for i in range(live.size() - 1, -1, -1):
		var d: Dictionary = live[i]
		var h := edt if d.has("enemy") else dt
		d.t += h
		if d.t >= d.life:
			d.n.queue_free(); live.remove_at(i); continue
		var p: float = d.t / d.life
		d.n.position += d.vel * h
		if d.k == "ghost": d.m.albedo_color.a = d.a * (1.0 - p)
		elif d.m != null: d.m.set_shader_parameter("p", p)
	for l in nums:
		if l.visible:
			var t: float = l.get_meta("t") + dt; l.set_meta("t", t)
			l.position.y += dt * 1.1 * maxf(0.0, 1.0 - t * 1.4)
			var s: float = 1.0 + 1.1 * maxf(0.0, 1.0 - t * 9.0)
			l.scale = Vector3.ONE * s
			l.modulate.a = clampf((.75 - t) * 5.0, 0, 1); l.outline_modulate.a = l.modulate.a
			if t > .75: l.visible = false
