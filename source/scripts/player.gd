extends Node3D
const Rig = preload("res://scripts/rig.gd"); const Cl = preload("res://scripts/cloth.gd"); const C = preload("res://scripts/chars.gd")
const RED := Color(1, .1, .2)
# name, clip, duration, chain-from, hit time, range, half-arc, damage, knockback, lunge, slash roll, flip
const ATK := [
	{"clip": "atk1", "dur": .46, "chain": .24, "hit": .11, "rng": 2.7, "arc": 95, "dmg": 12, "kb": 3.0, "lunge": 1.5, "roll": -.18, "flip": false},
	{"clip": "atk2", "dur": .46, "chain": .23, "hit": .10, "rng": 2.7, "arc": 95, "dmg": 12, "kb": 3.0, "lunge": 1.4, "roll": -.25, "flip": true},
	{"clip": "atk3", "dur": .58, "chain": .33, "hit": .17, "rng": 3.0, "arc": 65, "dmg": 19, "kb": 4.0, "lunge": 1.7, "roll": 1.45, "flip": true},
	{"clip": "atk4", "dur": .72, "chain": .52, "hit": .22, "rng": 3.4, "arc": 180, "dmg": 30, "kb": 9.0, "lunge": 1.2, "roll": .1, "flip": false}]
# the second string: same rhythm, different body
const ATK_B := [
	{"clip": "b1", "dur": .48, "chain": .24, "hit": .11, "rng": 2.8, "arc": 95, "dmg": 12, "kb": 3.0, "lunge": 1.5, "roll": .75, "flip": true},
	{"clip": "b2", "dur": .5, "chain": .25, "hit": .12, "rng": 3.5, "arc": 42, "dmg": 14, "kb": 3.5, "lunge": 2.2, "roll": 1.5, "flip": false},
	{"clip": "b3", "dur": .6, "chain": .36, "hit": .16, "rng": 2.7, "arc": 80, "dmg": 18, "kb": 7.0, "lunge": 1.5, "roll": -.05, "flip": false, "kick": true},
	{"clip": "b4", "dur": .84, "chain": .58, "hit": .31, "rng": 3.5, "arc": 180, "dmg": 32, "kb": 8.0, "lunge": 2.0, "roll": 1.5, "flip": true, "ground": true}]
const RUSH := {"clip": "rush", "dur": .55, "chain": .3, "hit": .1, "rng": 3.3, "arc": 110, "dmg": 20, "kb": 4.0, "lunge": 3.4, "roll": .06, "flip": true}
var g; var rig; var cloths := []
var hp := 100.0; var max_hp := 100.0
var gauge := 0.0
var state := "free"; var st := 0.0; var facing := 0.0; var vel := Vector3.ZERO
var combo := 0; var cur := {}; var did_hit := false; var buf := ""; var buf_t := 0.0
var dash_n := 2; var dash_max := 2; var dash_cd := 0.0; var dash_dir := Vector3.ZERO; var perfect := false
var inv := 0.0; var hits_total := 0; var slam_cd := 0.0
var up := {}
var flash := 0.0; var lunge_v := 0.0; var ghost_t := 0.0; var since_atk := 9.0; var bot_cd := 0.0
var rage_t := 0.0
var str_b := false; var since_dash := 9.0; var idle_t := 0.0; var exec_cd := 0.0; var victim = null; var exec_k := 0; var chib := false
var air_n := 0; var air_t = null; var air_hold := 0.0; var pvel := Vector3.ZERO; var hit_i := 0; var landed := 0; var step_ph := 0.0; var parried := false; var cut := []
const CYCLONE := {"clip": "cyclone", "dur": .92, "chain": .7, "hits": [.14, .26, .38, .52], "hit": .14, "rng": 3.3, "arc": 180, "dmg": 13, "kb": 2.0, "lunge": 2.4, "roll": .05, "flip": false, "last": 2.0}
const FLURRY := {"clip": "flurry", "dur": 1.15, "chain": .98, "hits": [.09, .19, .29, .39, .49, .59, .84], "hit": .09, "rng": 3.4, "arc": 48, "dmg": 9, "kb": .8, "lunge": 1.6, "roll": .0, "flip": false, "last": 3.4}

func setup(game) -> void:
	g = game
	rig = Rig.new(); add_child(rig); rig.setup("jin")
	for d in [[C.NECK, Vector3(-.05, .03, .1), 8, .95, .15, .12, 1.0], [C.NECK, Vector3(.06, .02, .1), 7, .75, .13, .1, 1.3]]:
		var c := Cl.new(); rig.add_child(c); c.setup(rig, d[0], d[1], d[2], d[3], d[4], d[5], Color("d3182f"), Color("4a0a18"), Vector3(0, .2, 1.4), d[6]); cloths.append(c)
	for k in [-1, 1]:
		var c := Cl.new(); rig.add_child(c); c.setup(rig, C.HIPS, Vector3(.1 * k, -.02, .14), 6, .62, .2, .26, Color("eceaf2"), Color("c3142c"), Vector3(.1 * k, 0, .5), .5); cloths.append(c)

func reset() -> void:
	up = {}; max_hp = 100.0 + 12.0 * g.save.m_hp; hp = max_hp; gauge = 15.0 * g.save.m_gauge; state = "free"; st = 0; combo = 0; buf = ""; dash_max = 2 + (1 if g.save.m_dash > 0 else 0); dash_n = dash_max; air_t = null; dash_cd = 0; inv = 1.0; hits_total = 0; slam_cd = 0; vel = Vector3.ZERO; since_atk = 9.0; exec_cd = 0; victim = null; chib = false; since_dash = 9.0; str_b = true
	position = g.start_pos; facing = g.start_yaw; rotation.y = facing; rig.play("rise", 1.0, .001); rig.tick(.01)
	for c in cloths: c.reset()

func n(k: String) -> int: return up.get(k, 0)
func dmg_mult() -> float: return (1.0 + .2 * n("edge") + .06 * g.save.m_dmg) * (1.6 if n("double") else 1.0)
func aspd() -> float: return 1.0 + .12 * n("swift")
func reach() -> float: return 1.0 + .2 * n("reach")

func press(a: String) -> void: buf = a; buf_t = .28

func _fwd() -> Vector3: return Vector3(-sin(facing), 0, -cos(facing))
func _face(d: Vector3) -> void:
	if d.length_squared() > .0001: facing = atan2(-d.x, -d.z)

func tick(dt: float, mv: Vector3) -> void:
	st += dt; since_dash += dt; exec_cd -= dt; buf_t -= dt; inv -= dt; slam_cd -= dt; since_atk += dt
	if dash_n < dash_max:
		dash_cd -= dt
		if dash_cd <= 0: dash_n += 1; dash_cd = .85
	flash = maxf(0, flash - dt * 6); rig.mat.set_shader_parameter("flash", flash)
	if g.bot: mv = _bot(dt)
	match state:
		"free": _free(dt, mv)
		"atk": _atk(dt, mv)
		"dash": _dash(dt, mv)
		"slam": _slam(dt)
		"parry": _parry(dt, mv)
		"exec": _exec(dt)
		"air": _air(dt)
		"airslam": _airslam(dt)
		"hurt":
			vel = vel.move_toward(Vector3.ZERO, dt * 30)
			if st > .3: _to_free()
			elif buf == "dodge" and buf_t > 0 and st > .1: _start_dash(mv)
		"ult": _ult(dt)
		"dead", "cut": vel = vel.move_toward(Vector3.ZERO, dt * 20)
	position += vel * dt
	position = g.clamp_pos(position)
	if not state in ["air", "airslam"]: position.y = move_toward(position.y, 0, dt * 14)
	# body follows its own momentum
	var acc: Vector3 = (vel - pvel) / maxf(dt, .001); pvel = pvel.lerp(vel, 1.0 - exp(-dt * 16)); var la: Vector3 = acc * Basis(Vector3.UP, facing)
	if dt > .001: rig.lean_t = Vector2(clampf(-la.z * .0035, -.3, .3), clampf(la.x * .0045, -.34, .34))
	var nt = g.nearest(position, 9.0); var lk := 0.0
	if nt and state == "free": var ld: Vector3 = nt.position - position; lk = clampf(wrapf(atan2(-ld.x, -ld.z) - rotation.y, -PI, PI), -1.0, 1.0)
	rig.look = lk
	rotation.y = lerp_angle(rotation.y, facing, 1.0 - exp(-dt * 24))
	rig.tick(dt)
	for c in cloths: c.tick(dt)
	var cutting: bool = state in ["atk", "air", "airslam", "slam", "exec"] or (state == "ult" and st > .75)
	if dt > .001: g.fx.trail("jin", rig.base(), rig.tip(), blade_col(), cutting)
	if state == "free" and rig.clip == "run": # footfalls
		var ph: float = floor(rig.phase / PI)
		if ph != step_ph: step_ph = ph; g.fx.dust(position, -vel.normalized(), 2)

func blade_col() -> Color: return Color(1, .38, .06) if n("ember") else (Color(.3, .75, 1) if n("frost") else RED)

func _to_free() -> void: state = "free"; st = 0

func _free(dt: float, mv: Vector3) -> void:
	if _try(mv): return
	if chib and st > .12 and mv.length() < .2 and not rig.clip in ["exec1", "exec2"]: chib = false; rig.play("chiburi", 1.0, .1); g.snd("slash2", 1.7, -12)
	var tv := mv * 7.2
	vel = vel.lerp(tv, 1.0 - exp(-dt * 14))
	if mv.length() > .15:
		_face(mv); rig.play("run", 1.55 * clampf(vel.length() / 7.2, .4, 1.0), .12, false)
	elif rig.clip == "run":
		if vel.length() > 4.0: rig.play("skid", 1.0, .06); g.fx.dust(position + _fwd() * .4, _fwd() * 1.6, 7); g.snd("dash", .6, -14)
		else: rig.play("idle", 1.0, .16)
	elif rig.clip != "idle" and rig.t > (.45 if not rig.clip in ["chiburi", "flourish", "exec1", "exec2"] else rig.length()): rig.play("idle", 1.0, .2, false)
	idle_t = idle_t + dt if rig.clip == "idle" else 0.0
	if idle_t > 3.5 and g.nearest(position, 9.0) == null: idle_t = 0; rig.play("flourish", 1.0, .2); g.snd("whoosh", 1.6, -12)

func _try(mv: Vector3) -> bool:
	if buf_t <= 0 or buf == "": return false
	var b := buf
	match b:
		"light":
			if since_atk > .55: combo = 0
			var v = _victim(mv)
			if v: _start_exec(v)
			elif since_dash < .22: _begin(RUSH.duplicate(), mv); combo = 1; g.snd("whoosh", 1.4, -4)
			else:
				if combo == 0: str_b = not str_b
				_start_atk(combo, mv); combo = (combo + 1) % 4
		"heavy":
			if since_atk < .5 and combo == 2: _begin(CYCLONE.duplicate(), mv); combo = 0; g.snd("whoosh", 1.3)
			elif since_atk < .5 and combo == 3: _begin(FLURRY.duplicate(), mv); combo = 0
			else: _start_heavy(mv)
		"parry": state = "parry"; st = 0; parried = false; vel = Vector3.ZERO; rig.play("parry", 1.0, .03); g.snd("cue", 1.5, -14)
		"dodge":
			if not _start_dash(mv): return false
		"slam":
			if not g.has_slam or slam_cd > 0: buf = ""; return false
			state = "slam"; st = 0; did_hit = false; rig.play("slam", 1.0, .06); inv = .75; slam_cd = 7.0; g.snd("whoosh", .8)
			var t = g.nearest(position, 7.0)
			if t: _face(t.position - position)
		"ult":
			if gauge < 100: buf = ""; return false
			gauge = 0; state = "ult"; st = 0; did_hit = false; rig.play("ult", 1.0, .08); inv = 2.2; vel = Vector3.ZERO; g.start_ult()
	buf = ""; return true

func _aim(mv: Vector3, dist: float) -> Node3D:
	var want := mv if mv.length() > .2 else _fwd()
	if g.lock and is_instance_valid(g.lock) and not g.lock.dead and g.lock.position.distance_to(position) < dist + 3: return g.lock
	var best = null; var bs := 1e9
	for e in g.enemies:
		if e.dead or e.untouch(): continue
		var d: Vector3 = e.position - position; d.y = 0
		var l: float = d.length() - e.rad
		if l > dist: continue
		var s: float = l * (1.6 - (want.dot(d.normalized()) if l > .01 else 1.0))
		if s < bs: bs = s; best = e
	return best

func _start_atk(i: int, mv: Vector3) -> void:
	_begin((ATK_B if str_b else ATK)[i].duplicate(), mv)
	cur["i"] = i

func _begin(a: Dictionary, mv: Vector3) -> void:
	cur = a; state = "atk"; st = 0; did_hit = false; since_atk = 0; hit_i = 0; landed = 0; rig.punch_v += .6
	var t := _aim(mv, 6.0)
	var go: float = a.lunge
	if t:
		var d := t.position - position; d.y = 0; _face(d); go = clampf(d.length() - t.rad - 1.15, 0.0, a.lunge + 2.6)
	elif mv.length() > .2: _face(mv)
	lunge_v = go / .15
	rig.play(a.clip, aspd(), .045)

func _start_heavy(mv: Vector3) -> void:
	_begin({"clip": "heavy", "dur": .7, "chain": .46, "hit": .23, "rng": 3.1, "arc": 75, "dmg": 26, "kb": 3.0, "lunge": 1.4, "roll": 1.35, "flip": false, "launch": 7.5}, mv); combo = 0

func _atk(dt: float, mv: Vector3) -> void:
	since_atk = 0
	var t := st * aspd()
	if t < .17 or (t < cur.hit + .02): vel = _fwd() * (lunge_v if t > .02 else 0.0) * (1.0 if t < .17 else 0.0)
	else: vel = vel.move_toward(Vector3.ZERO, dt * 60)
	if cur.has("hits"):
		while hit_i < cur.hits.size() and t >= cur.hits[hit_i]:
			var h: Dictionary = cur.duplicate(); hit_i += 1; did_hit = true
			if hit_i == cur.hits.size(): h.dmg *= cur.last; h.kb = 9.0; h["launch"] = 5.0
			if cur.clip == "flurry" and hit_i < cur.hits.size(): h.roll = randf_range(-1.5, 1.5); h.flip = hit_i % 2 == 0; h["thin"] = true; position = g.clamp_pos(position + _fwd() * .18)
			_strike(h)
		if cur.clip == "cyclone" and t < .5: vel = _fwd() * 4.5; inv = maxf(inv, .05)
	elif not did_hit and t >= cur.hit:
		did_hit = true; _strike(cur)
	if cur.clip == "heavy" and landed > 0 and t > .28 and buf_t > 0 and buf == "light":
		var q = g.air_target(position)
		if q: _start_air(q); return
	if buf_t > 0 and buf == "parry" and t > .1 and not cur.has("hits"): _try(mv); return
	if buf_t > 0 and buf == "dodge" and t > .06: if _start_dash(mv): return
	if t >= cur.chain:
		if _try(mv): return
		if mv.length() > .3 and t > cur.chain + .12: _to_free(); return
	if t >= cur.dur: _to_free()

func _strike(a: Dictionary) -> void:
	var r: float = a.rng * reach()
	var col := blade_col()
	var p := position + Vector3(0, 1.15, 0) + _fwd() * .25
	if a.has("kick"): g.fx.slash(p, facing, a.roll, r * .8, Color(1, .9, .85), a.flip, .2); g.fx.burst(p + _fwd() * 1.3, 1.6, Color(1, .8, .6), .12); g.snd("whoosh", 1.2, -4)
	else: g.fx.slash(p, facing, a.roll, r * .98, col, a.flip, .24)
	if a.clip in ["atk4", "b2", "rush", "heavy"]: g.fx.slash(p + Vector3(0, .1, 0), facing, a.roll + .16, r * .8, Color(1, .75, .5), a.flip, .3)
	if a.has("ground"): g.fx.ring(position + _fwd() * 1.2, 3.0, col, .35); g.fx.dust(position + _fwd() * 1.2, Vector3.ZERO, 10); g.fx.shards(position + _fwd() * 1.2, Vector3.UP, 10, Color(.25, .4, .28), 7); g.snd("quake", 1.5, -7)
	elif a.arc >= 180: g.fx.slash(p, facing + PI, a.roll, r * .98, col, a.flip, .28)
	g.snd("slash%d" % (randi() % 3), randf_range(.92, 1.1) * (.8 if a.has("launch") or a.arc >= 180 else 1.0))
	var c: int = g.hit_arc(position, _fwd(), r, a.arc, a.dmg, a.kb, a.get("launch", 0.0), (a.arc >= 180 and not a.has("hits")) or a.has("launch"))
	landed += c; rig.punch_v += .8 if c == 0 else -1.4
	if a.clip in ["atk4", "b4"] and n("crescent"):
		for k in ([0] if n("crescent") == 1 else [-.35, 0, .35]): g.crescent(position, facing + k, 30.0)
	if c == 0: g.shake(.02)

func _start_dash(mv: Vector3) -> bool:
	if dash_n <= 0: return false
	dash_n -= 1; dash_cd = .85; var prev_dir := _fwd()
	state = "dash"; st = 0; buf = ""; combo = 0 if since_atk > .5 else combo
	dash_dir = mv.normalized() if mv.length() > .2 else -_fwd()
	perfect = false; cut = []; inv = maxf(inv, .32); g.fx.dust(position, -dash_dir * 2.0, 6); _face(dash_dir if mv.length() > .2 else _fwd())
	var clip := "roll_f" if randf() < .5 else "dash"
	if mv.length() <= .2: clip = "flip_b"
	elif prev_dir.length() > .1:
		var turn := prev_dir.signed_angle_to(dash_dir, Vector3.UP)
		if absf(turn) > 2.2: clip = "flip_b"; _face(prev_dir)
		elif absf(turn) > .6: clip = "spin_l" if turn > 0 else "spin_r"
	rig.play(clip, 1.0, .04); g.snd("dash", randf_range(.95, 1.08)); ghost_t = 0
	if n("after"):
		g.after_cut(position, 26.0 * n("after"))
	return true

func _dash(dt: float, mv: Vector3) -> void:
	vel = dash_dir * (19.0 if st < .17 else lerpf(19.0, 5.0, (st - .17) / .09))
	ghost_t -= dt
	if ghost_t <= 0: ghost_t = .045; g.fx.ghost(rig, Color(1, .12, .25, .55) if not perfect else Color(.4, .75, 1, .6))
	if g.has_swallow:
		for e in g.enemies.duplicate():
			if not e.dead and not e.untouch() and not e in cut and e.position.distance_to(position) < 1.5 + e.rad: cut.append(e); g.fx.slash(e.chest(), facing, randf_range(-1, 1), 2.2, Color(.3, .85, 1), false, .2); g._hit(e, 22.0 * dmg_mult(), dash_dir, 2, 0, false); g.snd("slash2", 1.3, -6)
	if st > .2 and buf_t > 0:
		since_dash = 0
		if _try(mv): return
	if st > .27: _to_free(); since_dash = 0

func dodged() -> void: # an attack passed through us while dashing
	if state == "dash" and not perfect and st < .26:
		perfect = true; gauge = minf(100, gauge + 12); dash_n = mini(dash_max, dash_n + 1); g.flash_step()

# ---- executions: a weak or stunned enemy right in front of you
func _victim(mv: Vector3):
	if exec_cd > 0: return null
	var t = _aim(mv, 3.2)
	if t == null or t.dead or t.heavy() or t.position.y > .4 or t.shield_up or t.state == "spawn": return null
	if t.hp > t.max_hp * .3 and not (t.state == "stagger" and t.st < -.05): return null
	return t

func _start_exec(t) -> void:
	victim = t; exec_k = randi() % 2; exec_cd = 5.0; state = "exec"; st = 0; hit_i = 0; since_atk = 0; combo = 0; vel = Vector3.ZERO
	var d: Vector3 = (t.position - position) * Vector3(1, 0, 1); _face(d); rotation.y = facing
	t._cancel(); t.enter("stagger"); t.st = -1.2; t.vel = Vector3.ZERO; t.facing = facing + PI; t.rig.play("hurt_low", .4, .06)
	rig.play(["exec1", "exec2"][exec_k], 1.0, .05); inv = 1.2; g.exec_start(); g.snd("cue", .7)

func _exec(dt: float) -> void:
	inv = maxf(inv, .1); since_atk = 0; vel = Vector3.ZERO; var ok: bool = is_instance_valid(victim) and not victim.dead
	if exec_k == 0: # draw cut: through them and out the other side
		if st > .17 and st < .29: vel = _fwd() * 34.0
		if hit_i == 0 and st > .24:
			hit_i = 1; var c: Vector3 = (victim.chest() if ok else position + Vector3(0, 1.2, 0))
			for q in 3: g.fx.slash(c, facing + q * .5, -.5 + q * .55, 3.4, blade_col(), q % 2 == 0, .3)
			g.fx.ghost(rig, Color(1, .15, .25, .6), .4); g.snd("slash2", .8); g.snd("ult1", 1.7, -9)
		if hit_i == 1 and st > .5: hit_i = 2; _finish(ok, _fwd(), 5.0)
		if st > .74 and buf_t > 0: _to_free(); _try(Vector3.ZERO); return
		if st > 1.3: _to_free()
	else: # kick off, flip, come down blade first
		if st < .14: vel = _fwd() * 5.0
		if hit_i == 0 and st > .17:
			hit_i = 1; g.snd("big"); g.hit_stop(.06); g.shake(.25)
			if ok: g.fx.burst(victim.chest(), 2.4, Color(1, .85, .6), .15); g._hit(victim, 1.0, _fwd(), 0, 0, false); victim.rig.play("hurt", .4, .03)
		if st > .2 and st < .38: vel = -_fwd() * 5.0
		if st > .46 and st < .6: vel = _fwd() * 14.0
		if hit_i == 1 and st > .6:
			hit_i = 2; g.fx.slash(position + Vector3(0, 1.2, 0) + _fwd() * .4, facing, 1.5, 3.6, blade_col(), true, .3); g.fx.ring(position + _fwd(), 3.0, blade_col(), .4); g.fx.dust(position + _fwd(), Vector3.ZERO, 10); g.snd("slash0", .7); _finish(ok, _fwd(), 6.0)
		if st > .85 and buf_t > 0: _to_free(); _try(Vector3.ZERO); return
		if st > 1.15: _to_free()

func _finish(ok: bool, d: Vector3, kb: float) -> void:
	gauge = minf(100, gauge + 6)
	if ok: g.exec_hit(victim, d, kb)
	victim = null

func last_kill() -> void: chib = true

func _slam(dt: float) -> void:
	vel = _fwd() * (9.0 if st > .1 and st < .34 else 0.0)
	if not did_hit and st > .37:
		did_hit = true; g.quake(position + _fwd() * 1.2, 5.2, 48.0, true)
	if st > .82: _to_free()

func _ult(dt: float) -> void:
	vel = Vector3.ZERO
	if not did_hit and st > .8:
		did_hit = true; g.ult_hit()
	if st > 1.5: _to_free()

func hurt(d: float, from: Vector3, kb := 6.0, who = null) -> bool:
	if state == "dead" or state == "cut": return false
	if state == "parry" and st < .24: _parried(from, who); return false
	if state == "dash" and st < .28: dodged(); return false
	if inv > 0 or g.god: return false
	if n("mirror") and randf() < .15 * n("mirror"): g.toast("MIRROR"); g.fx.burst(position + Vector3(0, 1.2, 0), 2.5, Color(.7, .9, 1), .2); return false
	d *= pow(.82, n("iron")) * (1.3 if n("double") else 1.0)
	if g.gm == "train": d = 0.0
	if g.gm == "onecut": d = 9999.0
	hp -= d; g.run_dmg += d
	if hp <= 0 and g.save.m_life > 0 and not g.life_used and g.gm != "onecut": g.life_used = true; up["breath"] = n("breath") + 1
	if hp <= 0 and n("breath") > 0:
		up["breath"] -= 1; hp = 30; inv = 2.0; g.toast("LAST BREATH"); g.quake(position, 5.0, 40.0, false)
	flash = 1.0; rig.mat.set_shader_parameter("flash_col", Color(1, .3, .3)); g.hurt_fx(d)
	if hp <= 0: hp = 0; state = "dead"; rig.play("kneel", 1.0, .1); g.player_died(); return true
	if not state in ["ult", "slam", "airslam", "exec"]:
		state = "hurt"; st = 0; var v := position - from; v.y = 0; vel = v.normalized() * kb; rig.play(["hurt", "hurt_l", "hurt_r"][randi() % 3], 1.0, .03); inv = .55; combo = 0
	return true

func _parry(dt: float, mv: Vector3) -> void:
	vel = vel.move_toward(Vector3.ZERO, dt * 40)
	if parried and buf_t > 0 and st > .05:
		if buf == "light" or buf == "heavy": buf = ""; _begin({"clip": "riposte", "dur": .5, "chain": .3, "hit": .12, "rng": 3.4, "arc": 100, "dmg": 34.0 * (1.0 + .5 * n("riposte")), "kb": 5.0, "lunge": 2.4, "roll": -.1, "flip": false, "launch": 0.01}, mv); return
		if _try(mv): return
	if st > (.42 if not parried else .5): _to_free()

func _parried(from: Vector3, who) -> void:
	var d := from - position; d.y = 0; _face(d); rotation.y = facing
	parried = true; st = 0; inv = .45; gauge = minf(100, gauge + 14); vel = -d.normalized() * 3.0; rig.play("parry", 1.0, .01); rig.punch_v += 3.0
	g.parry_fx(position + Vector3(0, 1.25, 0) + _fwd() * .6)
	if who: who.parried(d.normalized())

func _start_air(t) -> void:
	state = "air"; st = 0; air_n = 0; air_t = t; air_hold = .55; buf = ""; inv = .4; rig.play("leap", 1.0, .05); g.snd("whoosh", 1.5, -4); g.fx.ring(position, 1.8, Color(.9, .85, 1), .3); g.fx.dust(position, Vector3.ZERO, 8); t.juggle = .6; t.vy = maxf(t.vy, 3.0)

func _air(dt: float) -> void:
	inv = maxf(inv, .12); air_hold -= dt; vel = Vector3.ZERO; since_atk = 0
	if is_instance_valid(air_t) and not air_t.dead:
		var d: Vector3 = air_t.position - position; d.y = 0; _face(d); var want: Vector3 = air_t.position - d.normalized() * 1.35; position.x = lerpf(position.x, want.x, 1 - exp(-dt * 16)); position.z = lerpf(position.z, want.z, 1 - exp(-dt * 16))
	position.y = lerpf(position.y, 2.1, 1 - exp(-dt * 13)) if air_hold > 0 else maxf(0, position.y - dt * 9)
	if buf_t > 0 and st > .16 and air_hold > 0:
		var mx := 3 + n("sky")
		if buf == "heavy" or (buf == "light" and air_n >= mx): buf = ""; state = "airslam"; st = 0; did_hit = false; rig.play("airslam", 1.0, .04); g.snd("whoosh", .8); return
		if buf == "light":
			buf = ""; st = 0; air_hold = .48; rig.play(["air1", "air2", "air3"][air_n % 3], aspd(), .03); air_n += 1
			g.fx.slash(position + Vector3(0, 1.1, 0), facing, [-.4, .5, 1.3][air_n % 3], 2.7 * reach(), blade_col(), air_n % 2 == 0, .22); g.snd("slash%d" % (randi() % 3), 1.15)
			g.air_cut(position, 3.0 * reach(), 13.0 * (1.0 + .25 * n("sky")))
	if position.y <= 0.01 and air_hold <= 0: rig.play("land", 1.6, .06); g.fx.dust(position, Vector3.ZERO, 6); _to_free()

func _airslam(dt: float) -> void:
	inv = .2; vel = _fwd() * 2.0
	if st > .13 and not did_hit:
		position.y -= dt * 34
		if position.y <= 0: position.y = 0; did_hit = true; st = .5; rig.play("land", 1.0, .02); g.quake(position + _fwd() * .8, 3.6 * reach(), 34.0 * (1.0 + .25 * n("sky")), true)
	if did_hit: vel = Vector3.ZERO; if st > .85: _to_free()

# used only for automated play-testing
func _bot(dt: float) -> Vector3:
	bot_cd -= dt
	if state == "dead": return Vector3.ZERO
	if g.mode == "play" and g.travel and g.nearest(position, 16.0) == null: var goal: Vector3 = g.goal_point(position); return (goal - position).normalized()
	if state == "air": press("light")
	for e in g.enemies:
		if e.state == "wind" and not e.dead and e.wind_left() < .16 and e.position.distance_to(position) < e.atk_range() + 1.0 and bot_cd <= 0:
			bot_cd = .35
			if randf() < g.bot_skill: press("parry" if randf() < .3 else "dodge"); var s: Vector3 = (position - e.position).cross(Vector3.UP).normalized(); return s
	var t = g.nearest(position, 60.0)
	if not t: return Vector3.ZERO
	var d: Vector3 = t.position - position; d.y = 0
	if gauge >= 100 and d.length() < 6: press("ult")
	elif d.length() < 3.6 + t.rad and buf_t <= 0:
		if randf() < .05 or (rig.clip == "heavy" and state == "atk" and landed > 0 and randf() < .2): press("heavy" if rig.clip != "heavy" else "light")
		elif g.has_slam and randf() < .05: press("slam")
		else: press("light")
	return d.normalized() if d.length() > 1.8 else Vector3.ZERO
