extends Node3D
# The mountain where the story opens, the ridge path down, and the burning village at its foot.
const M = preload("res://scripts/meshlib.gd")
const O := Vector3(600, 0, 0) # everything here is placed around this point
const VIL := Vector3(600, 0, -114)
const TOP := 34.0; const END := -95.0
var w; var rng := RandomNumberGenerator.new(); var fires := []; var embers: CPUParticles3D; var ash: CPUParticles3D; var trees := []; var smokes := []

static func path_x(z: float) -> float: return 600.0 + (8.0 * sin(-z * PI / 47.5) if z < 0.0 and z > END else 0.0)
static func path_h(z: float) -> float: return TOP * pow(1.0 - clampf((-z - 4.0) / 88.0, 0.0, 1.0), 1.8)
static func floor_y(p: Vector3) -> float: # height of the ground under a point
	var x := p.x - 600.0; var z := p.z; var h := path_h(z); var off := maxf(0.0, absf(x - (path_x(z) - 600.0)) - 4.4)
	if z > -6.0: off = minf(off, maxf(0.0, Vector2(x, z - 1.0).length() - 5.0))
	var g := h * exp(-off * .085) # the ridge falls away on both sides
	g += minf(off * .5, 1.0) * (sin(x * .31 + z * .17) * 1.5 + sin(x * .13 - z * .23) * 2.0) * clampf(h / 8.0, 0.0, 1.0)
	if z > 5.0: g += (1.0 - exp(-(z - 5.0) * .07)) * (22.0 + 9.0 * sin(x * .11 + 1.0)) # the peak behind
	var dv := Vector2(x, z + 114.0).length()
	return lerpf(g, 0.0, smoothstep(34.0, 24.0, dv)) + smoothstep(46.0, 84.0, dv) * smoothstep(-60.0, -110.0, z) * 14.0

func setup(world) -> void:
	w = world; rng.seed = 44; _ground(); _village(); _trees(); _ledge()
	embers = w._particles(150, Color(3, .9, .25), .06, Vector3(20, 1, 20), Vector3(1.0, 3.0, 1.2), 5.0, 1.0); embers.position = VIL + Vector3(0, 1, 0); add_child(embers)
	ash = w._particles(110, Color(.75, .6, .62), .03, Vector3(14, 5, 14), Vector3(1.4, -.7, .8), 7.0, 6.0); add_child(ash)
	visible = false

func _ground() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 94; var nz := 122; var s := 2.0
	for j in nz + 1:
		for i in nx + 1:
			var x := (i - nx * .5) * s; x *= .55 + .45 * absf(x) / 94.0 # finer in the middle
			var z := 54.0 - j * s; st.add_vertex(Vector3(600.0 + x, floor_y(Vector3(600.0 + x, 0, z)), z))
	for j in nz:
		for i in nx: var a := j * (nx + 1) + i; for k in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]: st.add_index(k)
	st.generate_normals(); var g := MeshInstance3D.new(); g.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/terrain.gdshader"); m.set_shader_parameter("noise", w.noise); m.set_shader_parameter("vil", VIL); m.set_shader_parameter("org", O); g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)

func _own(n) -> void: # world helpers add to the world, this moves the piece under the mountain
	if n: n.reparent(self, false)

func _house(p: Vector3, ry: float, s: float, burnt: bool) -> void:
	var m := M.new(); var wood := "4a3038"; var wall := "b89a86" if not burnt else "4d3a40"
	w._b(m, Vector3(0, .25, 0), Vector3(8.6, .5, 6.6), "5d566e"); w._b(m, Vector3(0, 1.8, 0), Vector3(7.6, 2.8, 5.4), wall)
	for x in [-3.8, -1.3, 1.3, 3.8]: w._b(m, Vector3(x, 1.8, 2.75), Vector3(.26, 2.9, .2), wood)
	for y in [.6, 3.1]: w._b(m, Vector3(0, y, 2.75), Vector3(7.8, .2, .2), wood)
	w._b(m, Vector3(0, 1.75, 2.74), Vector3(2.0, 2.4, .08), "ff9a3c", Vector3.ZERO, 1.0, 1.0, 0.0)
	for x in [-2.55, 2.55]:
		w._b(m, Vector3(x, 2.0, 2.74), Vector3(1.5, 1.1, .08), "ffb24a", Vector3.ZERO, 1.0, 1.0, 0.0)
		for k in [-.4, 0, .4]: w._b(m, Vector3(x + k, 2.0, 2.8), Vector3(.08, 1.2, .06), wood)
	var rr := []
	for k in [[0.0, 1.0, 1.0], [.12, 1.0, 1.0], [.5, .82, .56], [.92, .62, .16], [1.0, .56, .1]]: rr.append(M.ring(Vector3(0, 3.0 + k[0] * 3.7, 0), 5.2 * k[1], 4.2 * k[2], 0))
	m.loft(rr, Color("6a5340") if not burnt else Color("35282f"), 28, 0.0, 1.0, 7.0, Color("8a6d4c") if not burnt else Color("4a2e2c"))
	w._b(m, Vector3(0, 6.8, 0), Vector3(6.4, .4, .7), "3a2a30")
	for k in 5: w._b(m, Vector3(-2.4 + k * 1.2, 6.95, 0), Vector3(.2, .3, 1.7), "3a2a30", Vector3(0, 0, .1))
	if burnt: # the roof has fallen in
		for k in 7: w._b(m, Vector3(-3 + k, 5.6 + sin(k * 2.0) * .5, .8 * sin(k * 5.0)), Vector3(.18, 3.4, .18), "2a1c22", Vector3(sin(k * 3.0) * .5, 0, cos(k * 2.0) * .5))
	_own(w._add(m, p, ry, s)); var B := Basis(Vector3.UP, ry)
	for i in (6 if burnt else 4):
		var q := Vector3([-2.6, 2.4, 0, -1.2, 3.4, -3.6][i], [4.2, 4.6, 6.2, 1.0, 1.2, 2.0][i], [1.6, 1.2, .3, 3.1, 2.6, 2.9][i]); w._flame(p + B * q * s, rng.randf_range(2.6, 4.4) * s, rng.randf_range(4.0, 7.5) * s); _own(w.get_child(w.get_child_count() - 1))

func _village() -> void:
	for i in 9:
		var a := lerpf(-2.45, 2.45, i / 8.0) + PI; var r := 27.0 + 2.0 * sin(i * 2.3); var p := VIL + Vector3(sin(a) * r, 0, cos(a) * r); _house(p, atan2(-sin(a), -cos(a)) + rng.randf_range(-.2, .2), rng.randf_range(.95, 1.2), i % 3 == 1)
	for i in 6: var a := i * 1.05 + .5; var p := VIL + Vector3(sin(a), 0, -absf(cos(a)) * .6 - .35) * rng.randf_range(38, 46); p.y = floor_y(p); _house(p, rng.randf() * TAU, 1.05, i % 2 == 0)
	for i in 8: # smoke that can be seen from the mountain
		var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.center_offset = Vector3(0, .5, 0); f.mesh = q; var a := i * .8; f.position = VIL + Vector3(sin(a) * 25, 5, cos(a) * 25 - 6); f.scale = Vector3(rng.randf_range(20, 30), rng.randf_range(44, 66), 1)
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/smoke.gdshader"); m.set_shader_parameter("noise", w.noise); m.set_shader_parameter("seed", i * .37); f.material_override = m; f.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2)); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f); smokes.append(f)
	var m := M.new(); var wood := "4a3038" # watch tower with the village bell
	for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: w._b(m, Vector3(k[0] * 1.1, 4.2, k[1] * 1.1), Vector3(.24, 8.6, .24), wood, Vector3(-k[1] * .06, 0, k[0] * .06))
	for y in [2.4, 4.8]: for k in [-1, 1]: w._b(m, Vector3(0, y, k * 1.15), Vector3(2.4, .16, .14), wood); w._b(m, Vector3(k * 1.15, y, 0), Vector3(.14, .16, 2.4), wood)
	w._b(m, Vector3(0, 7.2, 0), Vector3(3.0, .2, 3.0), wood); w._roof(m, 8.8, 4.4, 4.4, 1.4); m.loft([M.ring(Vector3(0, 7.7, 0), .42, .42, 0), M.ring(Vector3(0, 8.3, 0), .36, .36, 0), M.ring(Vector3(0, 8.6, 0), .12, .12, 0)], Color("c9973c"), 12); _own(w._add(m, VIL + Vector3(15.5, 0, -13)))
	for i in 14: # carts, barrels and beams around the square
		var a := rng.randf() * TAU; if cos(a) > .8: continue
		var p := VIL + Vector3(sin(a), 0, cos(a)) * rng.randf_range(18.6, 20.5); var b := M.new()
		if i % 3 == 0: b.loft([M.ring(Vector3(0, 0, 0), .4, .4, 0), M.ring(Vector3(0, .5, 0), .52, .52, 0), M.ring(Vector3(0, 1.0, 0), .4, .4, 0)], Color("6b4a34"), 12); w._b(b, Vector3(1.1, .4, .2), Vector3(.8, .8, .8), "7a5a3c", Vector3(0, .5, 0))
		elif i % 3 == 1: w._b(b, Vector3(0, .35, 0), Vector3(3.6, .3, .3), "2a1c22", Vector3(0, .4, .12)); w._b(b, Vector3(.4, .3, .5), Vector3(2.6, .26, .26), "2a1c22", Vector3(0, -.6, .05))
		else:
			w._b(b, Vector3(0, .9, 0), Vector3(2.2, .16, 1.2), "6b4a34", Vector3(0, 0, .22))
			for k in [-1, 1]: var ww := []; for q in 2: ww.append([Vector3(.2, .6, k * .7 + (q - .5) * .12), Vector3(.6, 0, 0), Vector3(0, .6, 0), 0, 0, 0.0])
			w._b(b, Vector3(1.6, .6, 0), Vector3(1.6, .1, .1), "6b4a34", Vector3(0, 0, -.3))
		_own(w._add(b, p, rng.randf() * TAU))
	for d in [[-12, -12, 26], [13, -8, 26], [0, 12, 20]]: var l := OmniLight3D.new(); l.position = VIL + Vector3(d[0], 6, d[1]); l.omni_range = d[2]; l.light_color = Color("ff7a2e"); l.light_energy = 1.3; add_child(l); fires.append(l)

func _trees() -> void:
	var fm: Node = w.forest; var ce: Array = fm._cedar(3); var far: ArrayMesh = fm._far_tree(); var near_ := []; var dist := []
	for i in 900:
		var x := rng.randf_range(-78, 78); var z := rng.randf_range(-180, 34); var p := Vector3(600 + x, 0, z); p.y = floor_y(p); var s := rng.randf_range(.6, 1.0)
		var pd := absf(p.x - path_x(z)) if z > END else 99.0; var dv := Vector2(x, z + 114).length()
		if pd < 7.5 or dv < 33.0 or Vector2(x, z).length() < 11.0: continue
		if absf(x) < 26.0 and z < 0.0 and p.y + 20.0 * s > 37.0 + z * .33: continue # keep the village in sight from the top
		if z > 4.0 and absf(x) < 16.0: continue
		var ok := true
		for q in dist: if absf(q.origin.x - p.x) < 3.6 and absf(q.origin.z - z) < 3.6: ok = false; break
		if not ok: continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3(0, .5, 0)); dist.append(t)
		if pd < 17.0 and z < -30.0: near_.append(t)
	for t in near_: dist.erase(t)
	for b in [[far, dist, fm.farm, false], [ce[0], near_, fm.barkm, true], [ce[1], near_, fm.leafm, true]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = b[0]; mm.instance_count = b[1].size()
		for i in b[1].size(): mm.set_instance_transform(i, b[1][i]); mm.set_instance_color(i, Color(.78, .82, 1.1))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = b[2]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); trees.append(n)
	for i in 5: # rocks along the path
		var m := M.new()
		for k in 14: var z := -8.0 - i * 17.0 - rng.randf() * 17.0; var x := path_x(z) + rng.randf_range(4.4, 9.0) * (1 if k % 2 else -1); var s := rng.randf_range(.4, 1.5); m.ball(Vector3(x, floor_y(Vector3(x, 0, z)) + s * .15, z), Vector3(s * 1.2, s * .8, s), 0, Color("565272"), 0.0, 7)
		_own(w._add(m))

func _ledge() -> void: # where he sits: flat stone, prayer ropes, a small stone shrine and one bent pine
	var m := M.new(); var y := TOP
	m.loft([M.ring(Vector3(0, y - .3, -1.2), 1.5, 1.25, 0), M.ring(Vector3(0, y + .1, -1.2), 1.45, 1.2, 0), M.ring(Vector3(0, y + .16, -1.2), 1.3, 1.05, 0)], Color("6a6388"), 9)
	for k in [-1, 1]: m.loft([M.ring(Vector3(4.2 * k, y - .5, 5.0), .16, .16, 0), M.ring(Vector3(4.3 * k, y + 2.9, 5.0), .12, .12, 0)], Color("b02a34"), 8)
	for i in 12:
		var f := i / 11.0; var p := Vector3(lerpf(-4.3, 4.3, f), y + 2.75 - sin(f * PI) * .45, 5.0); m.ball(p, Vector3(.42, .05, .05), 0, Color("d8b878"), 0.0, 6)
		if i % 2: w._b(m, p - Vector3(0, .36, 0), Vector3(.2, .5, .02), "f6f2e6", Vector3(0, 0, .12 * sin(i * 2.0)))
	_own(w._add(m, O)); var s := M.new(); var c := "8a83a8"
	w._b(s, Vector3(0, .2, 0), Vector3(1.3, .4, 1.1), c); w._b(s, Vector3(0, .85, 0), Vector3(.8, .9, .7), c); w._b(s, Vector3(0, .85, .36), Vector3(.4, .5, .04), "ffb050", Vector3.ZERO, 1.0, 1.0, 0.0); w._b(s, Vector3(0, 1.5, 0), Vector3(1.5, .4, 1.3), c, Vector3.ZERO, 0.0, .5); _own(w._add(s, O + Vector3(-3.1, y, 3.0), 2.4))
	var bend: Array = w.forest._maple(9); var tn := Vector3(4.6, y - .4, 3.2)
	for b in [[bend[0], w.mat], [bend[1], w.forest.leafm]]: var n := MeshInstance3D.new(); n.mesh = b[0]; n.material_override = b[1]; n.position = O + tn; n.scale = Vector3.ONE * .95; add_child(n)

func tick(focus: Vector3) -> void:
	ash.position = focus + Vector3(0, 6, 0); var T := Time.get_ticks_msec() * .001
	for i in fires.size(): fires[i].light_energy = 1.35 + .25 * sin(T * 11.0 + i * 2.0) * sin(T * 4.7 + i)
func quality(high: bool, phone: bool) -> void: # phones draw fewer smoke columns and embers
	for i in smokes.size(): smokes[i].visible = not phone or i % 2 == 0
	embers.amount = 150 if high and not phone else 60; ash.amount = 110 if high and not phone else 40
