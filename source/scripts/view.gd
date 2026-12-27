extends Node3D
# looks at the mountain from a few places, for checking (run with res://scripts/view.tscn)
const World = preload("res://scripts/world.gd"); const Rig = preload("res://scripts/rig.gd")
func _ready() -> void:
	var w := World.new(); add_child(w); w.quality(true, false); var p := Vector3(600, 34.16, -1.2); w.tick(9, p)
	var r := Rig.new(); add_child(r); r.setup("jin"); r.position = p; r.play("meditate", 1, .001); r.tick(.1); r.facem.set_shader_parameter("tex", load("res://art/face_shut.png"))
	var c := Camera3D.new(); c.far = 240; c.fov = 50; add_child(c); c.current = true; RenderingServer.render_loop_enabled = false
	var V := [[p + Vector3(1.6, .9, -3.6), p + Vector3(0, .7, 0)], [p + Vector3(1.5, 1.9, 4.2), p + Vector3(0, -5, -30)], [Vector3(612, 30, 6), Vector3(600, 34, -1)], [Vector3(600 + 8, 18, -30), Vector3(600, 2, -80)], [Vector3(600, 2.4, -92), Vector3(600, 2, -120)], [Vector3(560, 30, -60), Vector3(600, 10, -60)]]
	for i in V.size():
		c.position = V[i][0]; c.look_at(V[i][1]); RenderingServer.render_loop_enabled = true
		for k in 3: await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false; get_viewport().get_texture().get_image().save_png("/tmp/view%d.png" % i)
	print("DRAW ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k"); get_tree().quit()
