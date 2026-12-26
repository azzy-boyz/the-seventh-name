extends Node3D
const Rig = preload("res://scripts/rig.gd")
func _ready():
	var w := WorldEnvironment.new(); w.environment = Environment.new(); w.environment.background_mode = Environment.BG_COLOR; w.environment.background_color = Color("3b3556"); add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 150, 0); l.light_energy = 1.0; add_child(l)
	var set_ := 0
	var clips := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="): set_ = int(a.split("=")[1])
	var items := []
	if set_ == 2:
		for r in [180, 215, 0]: items.append(["shion", "pose", 0.0, r])
		for k in [["ninja","idle"],["shield","shield"],["shion","x_wind"],["shion","x_hit"],["jin","parry"]]: items.append([k[0], k[1], 0.1, 160])
	elif set_ == 3:
		for p in [["b1", .07], ["b1", .16], ["b2", .08], ["b2", .2], ["b3", .09], ["b3", .2], ["b4", .1], ["b4", .2], ["b4", .35], ["rush", .15], ["exec1", .4], ["exec1", 1.1], ["exec2", .2], ["exec2", .4], ["exec2", .55], ["chiburi", .5], ["flourish", .5], ["roll_f", .05], ["roll_f", .15], ["flip_b", .08], ["flip_b", .17], ["flip_b", .24], ["spin_l", .1], ["spin_r", .2]]: items.append(["jin", p[0], p[1], 130])
		for p in [["leap_hit", .3], ["whirl_hit", .2], ["bash_hit", .15], ["fkick_hit", .2], ["drop", .15], ["hurt_l", .1], ["hurt_r", .1], ["hurt_low", .1], ["die_knee", .5], ["die_knee", 1.0], ["die_spin", .3]]: items.append([{"b": "shield", "f": "ninja"}.get(p[0][0], "ashigaru"), p[0], p[1], 130])
	elif set_ == 0:
		for r in [0, 180, 90]: items.append(["jin", "pose", 0.0, r])
		for k in ["ashigaru", "spear", "archer", "brute", "goro"]: items.append([k, "idle", 0.0, 160])
	else:
		for c in ["idle", "run", "dash", "hurt", "kneel"]: items.append(["jin", c, .1, 130])
		for p in [["atk1", .07], ["atk1", .16], ["atk2", .06], ["atk2", .15], ["atk3", .11], ["atk3", .22], ["atk4", .22], ["atk4", .4], ["heavy", .16], ["heavy", .3], ["slam", .26], ["slam", .5], ["ult", .5], ["ult", .9]]: items.append(["jin", p[0], p[1], 130])
		for p in [["bow_wind", .9], ["th_wind", .4], ["th_hit", .1]]: items.append([{"b": "archer", "t": "spear"}[p[0][0]], p[0], p[1], 130])
	var cols: int = {1: 7, 3: 9}.get(set_, 4)
	for i in items.size():
		var it: Array = items[i]
		var r := Rig.new(); add_child(r); r.setup(it[0]); r.play(it[1], 1.0, .0001); r.tick(it[2] if it[1] != "run" else .0); r.bt = 1.0
		if it[1] == "run": r.phase = 1.2
		if it[1] == "kneel": r.t = 1.0
		r.tick(0.0)
		r.position = Vector3((i % cols - (cols - 1) / 2.0) * (2.3 if set_ % 2 == 0 else 2.6), -(i / cols) * 2.8, 0); r.rotation_degrees.y = it[3]
	var cam := Camera3D.new(); add_child(cam); cam.fov = 30; cam.position = Vector3(0, -.4 if set_ % 2 == 0 else -1.8, 10.5 if set_ % 2 == 0 else 18); cam.current = true
	if set_ == 2 : pass
	await get_tree().create_timer(.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/sheet%d.png" % set_)
	get_tree().quit()
