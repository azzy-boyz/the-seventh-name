extends Control
var g; var brush: Font; var ui5: Font; var ui7: Font; var kan: Font
const INK := Color("120816"); const PAPER := Color("f4eee6"); const RED := Color("e0203a"); const GOLD := Color("ffc857")
var hp_lag := 1.0; var boss_lag := 1.0; var banner := ""; var banner_sub := ""; var bt := 99.0; var toast := ""; var tt := 99.0
var mode := "title"; var lines := []; var lt := 0.0; var sel := 0; var cards := []; var ct := 0.0; var kflash := 99.0
var record := false; var dead_title := "The oath is not finished"; var poster := false; var combo_pop := 0.0; var fade := 1.0; var stats := []; var rects := []; var btns := []; var pad_btns := []; var cutin := 9.0; var thought := ""; var tht := 99.0; var face: Texture2D

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	brush = FontVariation.new(); brush.base_font = load("res://fonts/brush.woff2")
	var fb: Array[Font] = []
	for i in 22: fb.append(load("res://fonts/kanji%d.woff2" % i))
	brush.fallbacks = fb
	face = load("res://art/face.png")
	ui5 = load("res://fonts/ui500.woff2"); ui7 = load("res://fonts/ui700.woff2")

func tick(dt: float) -> void:
	size = get_viewport_rect().size; bt += dt; tt += dt; lt += dt; ct += dt; kflash += dt; combo_pop = maxf(0, combo_pop - dt * 6)
	cutin += dt; tht += dt; _pads(dt)
	hp_lag = move_toward(hp_lag, g.pl.hp / g.pl.max_hp, dt * .5)
	if g.boss: boss_lag = move_toward(boss_lag, g.boss.hp / g.boss.max_hp, dt * .3)
	queue_redraw()

func say(a: String, b := "") -> void: banner = a; banner_sub = b; bt = 0
func think(s: String) -> void: thought = s; tht = 0
func pop(s: String) -> void: toast = s; tt = 0

func T(f: Font, p: Vector2, s: String, sz: int, c: Color, al := 0, ol := 0) -> void:
	# al: 0 left, 1 centre, 2 right
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var q := p - Vector2(w * .5 * al, 0)
	if ol > 0: draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ol, Color(INK, c.a))
	draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func P(pts: Array, c: Color) -> void:
	if c.a > .003: draw_colored_polygon(PackedVector2Array(pts), c)

func bar(p: Vector2, w: float, h: float, v: float, lag: float, c: Color, sk := 12.0) -> void:
	P([p + Vector2(-5 + sk * .2, -4), p + Vector2(w + 7 + sk, -4), p + Vector2(w + 5, h + 4), p + Vector2(-7, h + 4)], Color(INK, .88))
	for k in [[lag, Color(PAPER, .75)], [v, c]]:
		var x: float = w * clampf(k[0], 0, 1)
		if x > 1: P([p + Vector2(sk * .5, 0), p + Vector2(x + sk * .5, 0), p + Vector2(x, h), p + Vector2(0, h)], k[1])

func brushband(y: float, h: float, a: float, prog := 1.0) -> void:
	var W := size.x; var x1 := W * prog
	if x1 < 60: return
	var t0 := Vector2.ZERO; var b0 := Vector2.ZERO
	for i in 25:
		var f := i / 24.0
		var tp := Vector2(f * x1, y - h * .5 + sin(i * 2.7) * 5 + sin(i * 7.1) * 3); var bp := Vector2(f * x1, y + h * .5 + sin(i * 3.3) * 5 + cos(i * 6.1) * 3)
		if i > 0: P([t0, tp, bp, b0], Color(INK, a))
		t0 = tp; b0 = bp

func _draw() -> void:
	if g == null: return
	var W := size.x; var H := size.y
	btns = []
	if mode in ["play", "cards", "pause"]: _play(W, H)
	match mode:
		"title": _title(W, H)
		"lines": _lines(W, H)
		"cards": _cards(W, H)
		"dead": _dead(W, H)
		"win": _win(W, H)
		"shrine": _shrine(W, H)
		"modes": _modes(W, H)
		"mount": _mountain(W, H)
	if cutin < .72 and mode in ["play", "mount"]: _cutin(W, H)
	if kflash < .5:
		var a := 1.0 - smoothstep(.3, .5, kflash)
		T(brush, Vector2(W * .5, H * .5 + 210), "七", 620, Color(RED, a * .9), 1)
	if fade > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .01, .03, fade))

func _play(W: float, H: float) -> void:
	var pl = g.pl
	T(brush, Vector2(40, 58), "Jin Kurogane", 26, PAPER, 0, 8)
	var v: float = pl.hp / pl.max_hp
	bar(Vector2(40, 70), 330, 20, v, hp_lag, RED if v > .3 else RED.lerp(Color.WHITE, .5 + .5 * sin(Time.get_ticks_msec() * .015)))
	var full: bool = pl.gauge >= 100
	bar(Vector2(36, 101), 240, 9, pl.gauge / 100.0, 0, GOLD if not full else GOLD.lerp(Color.WHITE, .5 + .5 * sin(Time.get_ticks_msec() * .012)), 6)
	if full: T(ui7, Vector2(292, 113), "OATH READY  [%s]" % g.key("ult"), 20, GOLD, 0, 6)
	for i in pl.dash_max:
		var c := Vector2(48 + i * 24, 134)
		P([c + Vector2(0, -9), c + Vector2(8, 0), c + Vector2(0, 9), c + Vector2(-8, 0)], Color(PAPER if i < pl.dash_n else Color("4a3a55"), .95))
	if g.has_slam:
		var rdy: bool = pl.slam_cd <= 0
		T(ui7, Vector2(48 + pl.dash_max * 24 + 6, 141), ("IRON GATE [%s]" % g.key("slam") if not g.touch else "IRON GATE") if rdy else "IRON GATE %d" % ceil(pl.slam_cd), 18, GOLD if rdy else Color("8d7f98"), 0, 6)
	# wave
	T(ui7, Vector2(W - 40, 62), g_place(), 36, PAPER, 2, 8)
	if g.boss == null and g.engaged and not g.gm in g.STREAM: T(ui5, Vector2(W - 40, 88), "%d left" % g.remaining(), 20, Color(PAPER, .85), 2, 6)
	T(ui5, Vector2(W - 40, 112), "%d slain" % g.kills, 18, Color(PAPER, .6), 2, 6)
	# combo
	if g.combo >= 3:
		var s := 1.0 + combo_pop * .25; var a := clampf(g.combo_t * 2.0, 0, 1)
		var rk: Array = g.rank()
		T(brush, Vector2(W - 52, H * .42), rk[0], int(92 * s), Color(rk[1], a), 2, 14)
		T(ui7, Vector2(W - 52, H * .42 + 44), "%d hits" % g.combo, int(34 * s), Color(PAPER, a), 2, 8)
		draw_rect(Rect2(W - 172, H * .42 + 54, 120 * clampf(g.combo_t / 2.6, 0, 1), 4), Color(rk[1], a))
	if g.boss and g.cine <= 0:
		var bw := W * .5
		T(brush, Vector2(W * .5, H - 74), g.boss.title, 28, PAPER, 1, 9)
		bar(Vector2(W * .25, H - 58), bw, 15, g.boss.hp / g.boss.max_hp, boss_lag, Color("ff7a26") if not g.boss.phase2 else RED, 10)
	if g.travel and not g.engaged:
		var gz: float = g.target_z(); var dz: float = absf(gz - g.pl.position.z)
		T(ui7, Vector2(W * .5, 60 if not g.touch else 96), "%s   %d m" % ["Run to the village" if g.zone == 2 else "Follow the road" if g.wave < 10 else "Swallow Lake", int(dz)], 24, GOLD, 1, 8)
		var gp: Vector3 = g.goal_point(g.pl.position) - g.pl.position; var an: float = wrapf(atan2(-gp.x, -gp.z) - g.yaw, -PI, PI); var c := Vector2(W * .5, 92 if not g.touch else 126); var u := Vector2(-sin(an), -cos(an)); var v2 := Vector2(-u.y, u.x)
		P([c + u * 15, c + v2 * 10 - u * 8, c - u * 3, c - v2 * 10 - u * 8], GOLD)
	_think(W, H)
	if g.lock and is_instance_valid(g.lock) and not g.cam.is_position_behind(g.lock.chest()):
		var q: Vector2 = g.cam.unproject_position(g.lock.chest()); var r := 20.0 + 3.0 * sin(Time.get_ticks_msec() * .008)
		for k in 4: var d := Vector2.RIGHT.rotated(k * PI * .5 + PI * .25); var n := Vector2(-d.y, d.x); P([q + d * r, q + d * (r + 11) + n * 7, q + d * (r + 11) - n * 7], GOLD)
	for e in g.enemies: # attacks coming from outside the view
		if e.dead or e.state != "wind" or e.wind_left() > .55: continue
		var b: bool = g.cam.is_position_behind(e.chest()); var q: Vector2 = g.cam.unproject_position(e.chest())
		if not b and Rect2(Vector2.ZERO, size).grow(-20).has_point(q): continue
		var ld: Vector3 = e.position - g.pl.position; var an: float = wrapf(atan2(-ld.x, -ld.z) - g.yaw, -PI, PI); var u := Vector2(-sin(an), -cos(an)); var c := size * .5 + Vector2(u.x * W * .36, u.y * H * .36); var v2 := Vector2(-u.y, u.x)
		P([c + u * 26, c + v2 * 22 - u * 12, c - u * 2, c - v2 * 22 - u * 12], RED)
	if g.touch and mode == "play": _draw_pads()
	if tt < 1.3:
		var a := 1.0 - smoothstep(.9, 1.3, tt); var sc := 1.0 + maxf(0, .12 - tt) * 6
		T(brush, Vector2(W * .5, H * .27), toast, int(46 * sc), Color(GOLD, a), 1, 12)
	if bt < 2.6:
		var by := H * (.4 if g.cine <= 0 and (g.boss == null or bt > 2.6) else .8)
		var a := clampf(bt * 6, 0, 1) * (1.0 - smoothstep(2.1, 2.6, bt))
		brushband(by, 128 if banner_sub != "" else 96, .86 * a, clampf(bt * 5, .01, 1))
		T(brush, Vector2(W * .5, by + (12 if banner_sub != "" else 22)), banner, 62, Color(PAPER, a), 1)
		if banner_sub != "": T(ui5, Vector2(W * .5, by + 46), banner_sub, 22, Color(GOLD, a), 1)
	if ((g.wave in [0, 1] and g.wave_t < 16 and g.engaged) or g.gm == "train") and mode == "play" and not g.touch:
		var a := 1.0 - smoothstep(14, 16, g.wave_t if g.gm != "train" else 0.0)
		var tips: String = "%s  attack      %s  rising cut      %s  dodge      %s  parry      %s  oath strike" % [g.key("light"), g.key("heavy"), g.key("dodge"), g.key("parry"), g.key("ult")]
		T(ui7, Vector2(W * .5, H - 58), tips, 22, Color(PAPER, a), 1, 8); T(ui5, Vector2(W * .5, H - 30), "After a rising cut lands, attack again to follow them into the air.", 20, Color(GOLD, a), 1, 8)

func _think(W: float, H: float) -> void:
	if tht > 5.0 or thought == "": return
	T(brush, Vector2(W * .5, H - 96), thought, 27, Color(PAPER, clampf(tht * 3, 0, 1) * clampf((5.0 - tht) * 2, 0, 1)), 1, 10)

func _mountain(W: float, H: float) -> void:
	var b := 62.0 * (1.0 - smoothstep(10.4, 11.6, g.mt))
	draw_rect(Rect2(0, 0, W, b), Color.BLACK); draw_rect(Rect2(0, H - b, W, b), Color.BLACK); _think(W, H)
	if g.mt > 1.5 and g.mt < 10.0: T(ui5, Vector2(W - 36, H - 24), "%s  skip" % g.key("light"), 19, Color(PAPER, .6), 2)

func _modes(W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .01, .05, .86))
	T(brush, Vector2(W * .5, 92), "Choose your night", 50, PAPER, 1, 8); T(ui5, Vector2(W * .5, 130), "Every mode earns ink for the shrine, except training.", 20, Color(PAPER, .7), 1)
	var cw := 360.0; var ch := 176.0; var ice: bool = not g.save.ck.is_empty()
	for i in g.MODES.size():
		var m: Dictionary = g.MODES[i]; var p := Vector2(W * .5 - cw * 1.5 - 20 + (i % 3) * (cw + 20), 162 + (i / 3) * (ch + 18)); btns.append({"rect": Rect2(p, Vector2(cw, ch)), "act": "mode%d" % i})
		if i == sel: P([p + Vector2(-5, -5), p + Vector2(cw + 6, -6), p + Vector2(cw + 5, ch + 5), p + Vector2(-6, ch + 6)], GOLD)
		P([p, p + Vector2(cw, -2), p + Vector2(cw, ch), p + Vector2(-2, ch)], PAPER); P([p, p + Vector2(98, 0), p + Vector2(88, ch), p + Vector2(-2, ch)], INK)
		T(brush, p + Vector2(46, 106), m.kan, 66, RED, 1); T(brush, p + Vector2(112, 42), m.name, 27, INK); var y := 74.0
		for l in _wrap(m.desc if i > 0 or not ice else "Continue on the ice, with the oaths you had there.", cw - 130, 19): T(ui5, p + Vector2(112, y), l, 19, Color("3c2f42")); y += 24
		if m.has("best"): T(ui7, p + Vector2(112, 152), "Best: %d %s" % [g.save[m.best], m.unit] if g.save[m.best] > 0 else "Not played yet", 20, Color("8a1428"))
		elif i == 0: T(ui7, p + Vector2(112, 152), "Continue" if ice else "Begin", 20, Color("8a1428"))
	var yb := 162 + 2 * (ch + 18) + 18; var x := W * .5 - (230.0 if ice else 60.0)
	if ice: x += btn(Vector2(x, yb), "Story from the mountain", "fresh", Color("241530"), 24)
	btn(Vector2(x, yb), "Back", "back", Color("8a1428"), 24)

func _title(W: float, H: float) -> void:
	var gr := 48
	for i in gr: draw_rect(Rect2(0, 0, W * .62 * (1.0 - i / float(gr)), H), Color(.03, .01, .05, .026))
	T(brush, Vector2(84, H * .30), "The Seventh", 96, PAPER, 0, 14); T(brush, Vector2(84, H * .30 + 98), "Name", 118, RED, 0, 14)
	T(brush, Vector2(445, H * .30 + 96), "七名", 74, Color(RED, .85), 0, 10)
	T(ui5, Vector2(90, H * .30 + 142), "Kill the seven who destroyed your clan.", 24, Color(PAPER, .85), 0, 6)
	if poster: return
	var bl := .65 + .35 * sin(Time.get_ticks_msec() * .004)
	T(ui7, Vector2(90, H * .66), ("%s to begin" % g.key("light")) if g.save.runs == 0 else ("%s to play" % g.key("light")), 32, Color(GOLD, bl), 0, 8)
	var y := H * .72
	if not g.touch:
		for l in ["%s  move     %s  look     %s  lock on" % ["WASD" if not g.pad else "Left stick", "Mouse" if not g.pad else "Right stick", g.key("lock")], "%s  attack     %s  rising cut     %s  dodge" % [g.key("light"), g.key("heavy"), g.key("dodge")], "%s  parry     %s  oath strike     %s  %s" % [g.key("parry"), g.key("ult"), g.key("pause"), "quit" if not OS.has_feature("web") else "pause"]]:
			T(ui5, Vector2(90, y), l, 20, Color(PAPER, .75), 0, 6); y += 26
	_menu_btns(Vector2(90, H - 78))
	if g.save.runs > 0: T(ui5, Vector2(W - 50, H - 40), "%d slain in all      Defeats %d" % [g.save.kills, g.save.deaths], 20, Color(PAPER, .8), 2, 6)

func btn(p: Vector2, txt: String, act: String, col := Color("241530"), sz := 22) -> float:
	if g.touch and not act in ["back"] and mode != "modes": sz = 30; p.y -= 14
	var w := ui7.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 38; var r := Rect2(p, Vector2(w, sz * 2.0)); var hot: bool = r.has_point(get_local_mouse_position()) and not g.touch
	P([p + Vector2(7, 0), p + Vector2(w + 7, 0), p + Vector2(w, r.size.y), p + Vector2(0, r.size.y)], RED if hot else Color(col, .94)); T(ui7, p + Vector2(w * .5 + 3, r.size.y * .5 + sz * .36), txt, sz, PAPER, 1)
	btns.append({"rect": r, "act": act}); return w + 16

func _menu_btns(p: Vector2) -> void:
	var x0 := p.x
	var k := func(a): return "" if g.touch else "   [%s]" % g.key(a)
	if mode == "dead":
		if g.gm == "story" and g.wave >= 10: p.x += btn(p, "Start over", "fresh")
		p.x += btn(p, "Modes%s" % k.call("lock"), "modes")
	if g.save.runs > 0: p.x += btn(p, "Shrine: %d ink%s" % [g.save.ink, k.call("ult")], "shrine", Color("8a1428") if can_buy() else Color("241530"))
	if g.save.slam: p.x += btn(p, "Start on the road%s" % k.call("slam"), "road")
	if web_dl and mode == "title": p.x += btn(p, "Download the app", "install", Color("8a5a10"))
	menu_w = p.x - x0 - 16

var web_dl: bool = OS.has_feature("web") and str(JavaScriptBridge.eval("window.t7nCanInstall && window.t7nCanInstall() ? 'yes' : 'no'")) == "yes"

func can_buy() -> bool:
	for m in g.META: if g.save[m.id] < m.max and g.save.ink >= m.cost * (g.save[m.id] + 1): return true
	return false

func g_place() -> String:
	var w: int = g.wave
	match g.gm:
		"boss": return "BOSS %d" % maxi(w, 1)
		"three": var t := maxi(0, int(ceil(180.0 - g.run_t))); return "%d:%02d" % [t / 60, t % 60]
		"onecut": return "ONE CUT"
		"train": return "TRAINING"
		"endless": return "WAVE %d" % maxi(w, 1)
	if w <= 0: return "THE VILLAGE"
	if w <= 5: return "WAVE %d" % maxi(w, 1)
	if w == 6: return "GORO"
	if w <= 9: return "ROAD %d of 3" % (w - 6)
	if w == 10: return "SWALLOW LAKE"
	return "SHION" if w == 11 else "WAVE %d" % (w - 1)

func _shrine(W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .01, .05, .86))
	T(brush, Vector2(W * .5, 78), "The Name Shrine", 50, PAPER, 1, 8); T(ui7, Vector2(W * .5, 116), "%d ink" % g.save.ink, 28, GOLD, 1); T(ui5, Vector2(W * .5, 142), "What you write here stays with you in every run.", 20, Color(PAPER, .7), 1)
	var cw := 360.0; var ch := 176.0
	for i in g.META.size():
		var m: Dictionary = g.META[i]; var l := int(g.save[m.id]); var c: int = m.cost * (l + 1); var p := Vector2(W * .5 - cw * 1.5 - 20 + (i % 3) * (cw + 20), 168 + (i / 3) * (ch + 18)); var ok: bool = l < m.max and g.save.ink >= c
		btns.append({"rect": Rect2(p, Vector2(cw, ch)), "act": "buy%d" % i})
		if i == sel: P([p + Vector2(-5, -5), p + Vector2(cw + 6, -6), p + Vector2(cw + 5, ch + 5), p + Vector2(-6, ch + 6)], GOLD)
		P([p, p + Vector2(cw, -2), p + Vector2(cw, ch), p + Vector2(-2, ch)], PAPER if ok else Color("b9b0ba")); P([p, p + Vector2(98, 0), p + Vector2(88, ch), p + Vector2(-2, ch)], INK)
		T(brush, p + Vector2(46, 106), m.kan, 66, RED, 1); T(brush, p + Vector2(112, 40), m.name, 25, INK); T(ui5, p + Vector2(112, 72), m.desc, 19 if m.desc.length() < 30 else 17, Color("3c2f42"))
		for q in m.max: P([p + Vector2(118 + q * 22, 98), p + Vector2(126 + q * 22, 106), p + Vector2(118 + q * 22, 114), p + Vector2(110 + q * 22, 106)], RED if q < l else Color("8d8292"))
		T(ui7, p + Vector2(112, 152), "Complete" if l >= m.max else "%d ink" % c, 22, Color("8a1428") if ok else Color("5d5162"))
	btn(Vector2(W * .5 - 60, 168 + 2 * (ch + 18) + 14), "Back", "back", Color("8a1428"), 24)

func _cutin(W: float, H: float) -> void:
	var a := smoothstep(0.0, .09, cutin) * (1.0 - smoothstep(.6, .72, cutin)); var h := 190.0 * a; var y := H * .36; var sl := cutin * 60.0
	if h < 4: return
	draw_rect(Rect2(0, 0, W, H), Color(.04, 0, .03, .45 * a))
	var sk := 70.0
	P([Vector2(0, y - h * .5 + sk - 9), Vector2(W, y - h * .5 - sk - 9), Vector2(W, y + h * .5 - sk + 9), Vector2(0, y + h * .5 + sk + 9)], RED)
	P([Vector2(0, y - h * .5 + sk), Vector2(W, y - h * .5 - sk), Vector2(W, y + h * .5 - sk), Vector2(0, y + h * .5 + sk)], Color("e9b497"))
	draw_set_transform_matrix(Transform2D(Vector2(1, -2.0 * sk / W), Vector2(0, 1), Vector2(0, sk)))
	var x0 := W * .5 - 470 - sl
	P([Vector2(0, y - h * .5), Vector2(W, y - h * .5), Vector2(W, y - h * .2), Vector2(0, y - h * .3)], Color("d09a80"))
	draw_texture_rect_region(face, Rect2(x0, y - h * .5, 940, h), Rect2(0, 212 - 46 * a, 512, 104 * a))
	for i in 15: # hair falling across the band
		var x := -60.0 + i * W / 12.0 - sl * .6 + sin(i * 4.0) * 26; var l := h * (.30 + .34 * absf(sin(i * 2.3))) * (.62 if absf(x - W * .5) < 390 else 1.5)
		P([Vector2(x, y - h * .5), Vector2(x + 104, y - h * .5), Vector2(x + 30 + 26 * sin(i), y - h * .5 + minf(l, h))], Color("1c1828"))
	for i in 10: var x := fposmod(i * 331.0 - cutin * 2600.0, W + 400) - 200; var yy := y - h * .5 + fposmod(i * 73.0, h); draw_line(Vector2(x, yy), Vector2(x + 190, yy), Color(1, 1, 1, .5), 3)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _pads(dt: float) -> void:
	var W := size.x; var H := size.y
	if pad_btns.is_empty():
		for b in [["light", "斬", 58.0], ["heavy", "空", 42.0], ["dodge", "歩", 44.0], ["parry", "返", 38.0], ["ult", "七", 40.0], ["slam", "鉄", 36.0], ["pause", "", 26.0]]: pad_btns.append({"a": b[0], "k": b[1], "r": b[2], "c": Vector2.ZERO, "t": 9.0})
	var pos := {"light": Vector2(W - 118, H - 118), "heavy": Vector2(W - 118, H - 236), "dodge": Vector2(W - 238, H - 78), "parry": Vector2(W - 222, H - 182), "ult": Vector2(W - 222, H - 284), "slam": Vector2(W - 330, H - 150) if g.has_slam else Vector2(-999, 0), "pause": Vector2(W * .5, 34)}
	for b in pad_btns: b.c = pos[b.a]; b.t += dt

func _draw_pads() -> void:
	for b in pad_btns:
		var on: bool = b.t < .14; var c: Color = {"ult": GOLD, "light": RED}.get(b.a, PAPER)
		if (b.a == "ult" and g.pl.gauge < 100) or (b.a == "slam" and g.pl.slam_cd > 0) or (b.a == "dodge" and g.pl.dash_n == 0): c = Color("8d8292")
		draw_circle(b.c, b.r, Color(INK, .55 if not on else .9)); draw_arc(b.c, b.r, 0, TAU, 40, Color(c, .9), 4.0, true)
		if b.a == "ult": draw_arc(b.c, b.r + 6, -PI * .5, -PI * .5 + TAU * g.pl.gauge / 100.0, 40, GOLD, 5.0, true)
		if b.a == "pause": for k in [-6, 6]: draw_rect(Rect2(b.c + Vector2(k - 2.5, -8), Vector2(5, 16)), PAPER)
		else: T(brush, b.c + Vector2(0, b.r * .22), b.k, int(b.r * .84), c, 1); T(ui5, b.c + Vector2(0, b.r - 7), {"light": "Attack", "heavy": "Rise", "dodge": "Dodge", "parry": "Parry", "ult": "Oath", "slam": "Gate"}[b.a], 18, Color(PAPER, .92), 1, 5)
	if g.stick_id >= 0: draw_circle(g.stick_o, 62, Color(INK, .4)); draw_arc(g.stick_o, 62, 0, TAU, 40, Color(PAPER, .5), 3.0, true); draw_circle(g.stick_o + g.stick_v * 62, 27, Color(PAPER, .75))
	else: draw_arc(Vector2(132, H_() - 128), 58, 0, TAU, 40, Color(PAPER, .25), 3.0, true)
func H_() -> float: return size.y

func _lines(W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .01, .05, .74))
	var y := H * .5 - lines.size() * 27 + 16
	for i in lines.size():
		var a := clampf((lt - .25 - i * 1.15) * 1.8, 0, 1)
		var l: String = lines[i]; var hot := l.begins_with("*")
		T(brush, Vector2(W * .5, y), l.trim_prefix("*"), 30 if not hot else 40, Color(RED if hot else PAPER, a), 1); y += 54
	T(ui5, Vector2(W * .5, H - 46), "%s  continue" % g.key("light"), 20, Color(PAPER, .6), 1)

func _wrap(s: String, w: float, sz: int) -> Array:
	var out := []; var cur := ""
	for word in s.split(" "):
		var t := (cur + " " + word).strip_edges()
		if ui5.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: out.append(cur); cur = word
		else: cur = t
	out.append(cur); return out

func _cards(W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .01, .05, .62 * clampf(ct * 4, 0, 1)))
	T(brush, Vector2(W * .5, H * .17), "Swear an oath", 54, PAPER, 1, 10)
	T(ui5, Vector2(W * .5, H * .17 + 34), "Choose one. It lasts until you fall.", 21, Color(PAPER, .75), 1)
	rects = []
	var cw := 268.0; var ch := 350.0; var gap := 30.0; var x0 := W * .5 - (cw * 3 + gap * 2) * .5
	for i in cards.size():
		var c: Dictionary = cards[i]
		var a := clampf((ct - i * .07) * 5, 0, 1); var on := i == sel
		var p := Vector2(x0 + i * (cw + gap), H * .27 + (1.0 - a) * 60 - (12 if on else 0))
		rects.append(Rect2(p, Vector2(cw, ch)))
		var rare: bool = c.rare
		if on: P([p + Vector2(-7, -5), p + Vector2(cw + 9, -8), p + Vector2(cw + 6, ch + 7), p + Vector2(-9, ch + 9)], Color(GOLD if rare else RED, a))
		P([p, p + Vector2(cw, -3), p + Vector2(cw - 2, ch), p + Vector2(-3, ch + 2)], Color(PAPER if not rare else Color("ffe9bd"), a))
		P([p + Vector2(0, 0), p + Vector2(cw, -3), p + Vector2(cw, 118), p + Vector2(-1, 128)], Color(INK if not rare else Color("6b1022"), a))
		T(brush, p + Vector2(cw * .5, 92), c.kan, 82, Color(RED if not rare else GOLD, a), 1)
		T(brush, p + Vector2(cw * .5, 172), c.name, 31, Color(INK, a), 1)
		var y := 208.0
		for l in _wrap(c.desc, cw - 44, 21): T(ui5, p + Vector2(cw * .5, y), l, 21, Color("3c2f42", a), 1); y += 26
		var own: int = g.pl.n(c.id)
		T(ui7, p + Vector2(cw * .5, ch - 20), ("Rare" if rare else ("Level %d" % (own + 1) if c.max > 1 else "Oath")) + "   [%d]" % (i + 1), 18, Color("8a1428", a), 1)

func _dead(W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.05, .0, .02, .55 * clampf(lt * 2, 0, 1)))
	var a := clampf(lt * 2.5 - .5, 0, 1)
	brushband(H * .36, 170, .88 * a, clampf(lt * 3, .01, 1))
	T(brush, Vector2(W * .5, H * .36 + 6), dead_title, 58, Color(RED, a), 1)
	T(brush, Vector2(W * .5, H * .36 + 52), lines[0] if lines.size() else "", 25, Color(PAPER, a), 1)
	var y := H * .56
	for s in stats: T(ui7, Vector2(W * .5, y), s, 24, Color(PAPER, a), 1, 7); y += 32
	T(ui7, Vector2(W * .5, H * .80), ("%s  %s" % [g.key("light"), again()]) if not g.touch else "Tap to " + again(), 34, Color(GOLD, a * (.65 + .35 * sin(lt * 5))), 1, 9)
	if record: T(brush, Vector2(W * .5, H * .22), "New best", 44, Color(GOLD, a), 1, 9)
	if a > .5: _menu_btns(Vector2(W * .5 - menu_w * .5, H * .86))

var menu_w := 500.0
func again() -> String:
	if g.gm != "story": return "try again"
	return "rise again on the ice" if g.wave >= 10 else ("rise again in the village" if g.wave <= 0 else "rise again")

func _win(W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .01, .05, .7))
	T(brush, Vector2(W * .5, H * .24), "One name crossed out" if g.last_boss == "goro" else "Two names crossed out", 60, PAPER, 1, 10)
	T(brush, Vector2(W * .5, H * .34), "Power taken: " + ("Iron Gate" if g.last_boss == "goro" else "Swallow Step"), 36, GOLD, 1, 8)
	T(ui5, Vector2(W * .5, H * .34 + 34), ("Press %s to break the ground. You keep it in every run from now on." % g.key("slam")) if g.last_boss == "goro" else "Dodging through enemies now cuts them. You keep it in every run from now on.", 21, PAPER, 1, 6)
	var y := H * .50
	for s in stats: T(ui7, Vector2(W * .5, y), s, 24, PAPER, 1, 7); y += 32
	T(ui7, Vector2(W * .5, H * .78), g.key("light") + ("  leave the shrine: she is waiting at the lake" if g.last_boss == "goro" else "  keep fighting: the night goes on"), 30, GOLD, 1, 9)
	T(ui5, Vector2(W * .5, H * .78 + 38), "%s  return to the title" % g.key("pause"), 22, Color(PAPER, .8), 1, 6)
