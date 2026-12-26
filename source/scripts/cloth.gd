extends MeshInstance3D
# A ribbon of cloth: verlet points hanging from a bone.
var rig; var bone := 0; var at := Vector3.ZERO; var side := Vector3.RIGHT
var pts: Array[Vector3] = []; var old: Array[Vector3] = []
var seg := .1; var w0 := .12; var w1 := .1; var stiff := Vector3.ZERO; var grav := 7.0; var flutter := 1.0; var ph := 0.0
var im := ImmediateMesh.new()

func setup(r, b: int, a: Vector3, n: int, length: float, wa: float, wb: float, col: Color, trim: Color, out: Vector3, fl := 1.0) -> void:
	rig = r; bone = b; at = a; seg = length / n; w0 = wa; w1 = wb; stiff = out; flutter = fl; ph = a.x * 20.0 + length * 3.0
	mesh = im; top_level = true; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cloth.gdshader")
	m.set_shader_parameter("col", col); m.set_shader_parameter("trim", trim); material_override = m
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 20, 120))
	for i in n + 1: pts.append(Vector3.ZERO); old.append(Vector3.ZERO)
	reset()

func reset() -> void:
	var p: Vector3 = rig.bone_world(bone, at)
	for i in pts.size(): pts[i] = p + Vector3.DOWN * seg * i; old[i] = pts[i]

func tick(dt: float) -> void:
	if dt <= 0.0: return
	var p: Vector3 = rig.bone_world(bone, at)
	if p.distance_to(pts[0]) > 2.5: reset()
	var B: Basis = rig.global_transform.basis
	var out: Vector3 = B * stiff
	var T := Time.get_ticks_msec() * .001
	pts[0] = p
	var h: float = minf(dt, .033)
	for i in range(1, pts.size()):
		var f := float(i) / pts.size()
		var vel := (pts[i] - old[i]) * pow(.04, h)
		old[i] = pts[i]
		var wind := Vector3(sin(T * 2.3 + ph + i * .7), .25 * sin(T * 3.1 + i), cos(T * 1.9 + ph + i * .5)) * flutter * 2.2
		pts[i] += vel.limit_length(.5) + (Vector3.DOWN * grav + wind + out * (6.0 * (1.0 - f))) * h * h
	for k in 4:
		pts[0] = p
		for i in range(1, pts.size()):
			var d := pts[i] - pts[i - 1]
			var l := maxf(d.length(), .0001)
			var c := d * ((l - seg) / l)
			if i == 1: pts[i] -= c
			else: pts[i] -= c * .5; pts[i - 1] += c * .5
			if pts[i].y < .03: pts[i].y = .03
	var s: Vector3 = (B * side).normalized()
	im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var a := pts[maxi(i - 1, 0)]; var b := pts[mini(i + 1, pts.size() - 1)]
		var tan_ := (b - a).normalized()
		var f := float(i) / (pts.size() - 1)
		var ss := (s - tan_ * s.dot(tan_)).normalized() * lerpf(w0, w1, f) * .5
		var nn := ss.cross(tan_).normalized()
		im.surface_set_normal(nn); im.surface_set_uv(Vector2(0, f)); im.surface_add_vertex(pts[i] - ss)
		im.surface_set_normal(nn); im.surface_set_uv(Vector2(1, f)); im.surface_add_vertex(pts[i] + ss)
	im.surface_end()
