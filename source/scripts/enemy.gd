extends Node3D
const Rig = preload("res://scripts/rig.gd")
const KIND := {
	"ashigaru": {"hp": 46, "sp": 4.2, "dmg": 9, "rng": 2.1, "wind": .62, "scale": 1.0, "rad": .45, "pts": 5},
	"spear": {"hp": 56, "sp": 3.8, "dmg": 12, "rng": 3.5, "wind": .7, "scale": 1.03, "rad": .45, "pts": 7},
	"archer": {"hp": 34, "sp": 3.6, "dmg": 9, "rng": 13.0, "wind": 1.0, "scale": .98, "rad": .4, "pts": 7},
	"brute": {"hp": 300, "sp": 2.9, "dmg": 22, "rng": 3.4, "wind": .95, "scale": 1.5, "rad": .85, "pts": 20},
	"goro": {"hp": 2300, "sp": 3.4, "dmg": 20, "rng": 4.0, "wind": .7, "scale": 1.75, "rad": 1.05, "pts": 100},
	"ninja": {"hp": 58, "sp": 6.4, "dmg": 11, "rng": 5.4, "wind": .5, "scale": .97, "rad": .42, "pts": 9},
	"shield": {"hp": 70, "sp": 3.2, "dmg": 12, "rng": 2.3, "wind": .75, "scale": 1.08, "rad": .55, "pts": 11},
	"shion": {"hp": 2300, "sp": 6.0, "dmg": 15, "rng": 3.0, "wind": .5, "scale": 1.06, "rad": .5, "pts": 120}}
const Cl = preload("res://scripts/cloth.gd")
var landing := 0.0; var drop := false; var die_hold := .35; var react := false
var juggle := 0.0; var frost := 0.0; var hidden_ := false; var elite := false; var shield_up := false; var cloths := []; var storm := []; var title := "Goro Iwakabe, the Iron Gate"; var step_ph := 0.0; var pvel := Vector3.ZERO; var vdir := Vector3.ZERO; var fan_n := 0
var g; var rig; var kind := ""; var D: Dictionary
var hp := 1.0; var max_hp := 1.0; var rad := .45; var dead := false
var state := "spawn"; var st := 0.0; var facing := 0.0; var vel := Vector3.ZERO; var vy := 0.0
var cd := 0.0; var token := false; var did := false; var orbit := 1.0; var flash := 0.0; var diss := 1.0
var burn := 0.0; var burn_t := 0.0; var move := ""; var windup := .6; var warn_fx = null; var target := Vector3.ZERO; var from := Vector3.ZERO
var chain := 0; var phase2 := false; var poise := 0.0; var lvl := 1.0; var cued := false; var dmg := 1.0

func setup(game, k: String, pos: Vector3, level: float) -> void:
	g = game; kind = k; D = KIND[k]; lvl = level; max_hp = D.hp * level; hp = max_hp; rad = D.rad; position = pos; dmg = D.dmg * (1.0 + (level - 1.0) * .45)
	rig = Rig.new(); add_child(rig); rig.setup(k); rig.scale = Vector3.ONE * D.scale; rig.play("idle"); rig.t = randf() * 1.5
	cd = randf_range(.4, 1.6); orbit = 1.0 if randf() < .5 else -1.0; facing = atan2(-(g.pl.position - pos).x, -(g.pl.position - pos).z); rotation.y = facing
	shield_up = k == "shield"
	if k == "shion":
		title = "Shion of the Swallows"; rig.mat.set_shader_parameter("rim_col", Color(.4, .9, 1)); rig.mat.set_shader_parameter("rim_amt", .9)
		for q in [-1, 1]:
			var c := Cl.new(); rig.add_child(c); c.setup(rig, 1, Vector3(.09 * q, .0, .17), 8, 1.15, .11, .16, Color("2fa6c0"), Color("bff4ff"), Vector3(.5 * q, 0, 1.6), 1.4); cloths.append(c)
	_diss(1.0)

func make_elite() -> void:
	elite = true; max_hp *= 2.1; hp = max_hp; dmg *= 1.25; rig.scale *= 1.14; rad *= 1.12; rig.mat.set_shader_parameter("rim_col", Color(1, .75, .2)); rig.mat.set_shader_parameter("rim_amt", 3.2); rig.omat.set_shader_parameter("col", Color(.9, .5, .05))
func untouch() -> bool: return state == "spawn" or hidden_

func _diss(v: float) -> void:
	diss = v; rig.mat.set_shader_parameter("dissolve", v); rig.omat.set_shader_parameter("dissolve", v)
func wind_left() -> float: return windup - st
func atk_range() -> float: return 5.0 if move == "slam" or move == "charge" else D.rng
func boss() -> bool: return kind == "goro" or kind == "shion"
func heavy() -> bool: return kind == "goro" or kind == "brute" or kind == "shion"
func fwd() -> Vector3: return Vector3(-sin(facing), 0, -cos(facing))
func chest() -> Vector3: return position + Vector3(0, 1.2 * D.scale, 0)

func enter(s: String) -> void: state = s; st = 0
func release() -> void: token = false

func tick(dt: float) -> void:
	if frost > 0 and not dead: frost -= dt; dt *= .55 if not boss() else .82
	st += dt; cd -= dt; juggle -= dt
	flash = maxf(0, flash - dt * 14); rig.mat.set_shader_parameter("flash", maxf(flash, .3 if frost > 0 else 0.0)); rig.mat.set_shader_parameter("flash_col", Color.WHITE if flash > .05 else Color(.35, .75, 1))
	if burn > 0 and not dead:
		burn -= dt; burn_t -= dt
		if burn_t <= 0: burn_t = .5; damage(4.0 * g.pl.n("ember") * g.pl.dmg_mult(), Vector3.ZERO, 0, 0, false, Color(1, .6, .2)); g.fx.shards(chest(), Vector3.UP, 3, Color(1, .5, .1), 3)
	var P: Vector3 = g.pl.position
	var d := P - position; d.y = 0
	var dist := d.length(); var dir := d / maxf(dist, .001)
	match state:
		"spawn":
			if drop: # falls out of the trees
				_diss(maxf(0, 1.0 - st * 5.0)); vy -= 26 * dt; position.y = maxf(0, position.y + vy * dt)
				if position.y <= 0: drop = false; vy = 0; _diss(0); enter("move"); cd = maxf(cd, .5); rig.play("land", 1.3, .05); landing = .38; g.fx.dust(position, Vector3.ZERO, 8); g.fx.ring(position, 1.6, Color(.6, .8, .65), .3); g.snd("thud", 1.2, -9)
				rotation.y = facing; rig.tick(dt); return
			_diss(maxf(0, 1.0 - st * 1.8))
			if st > .6: _diss(0); enter("move")
		"move":
			if landing > 0: landing -= dt; vel = Vector3.ZERO
			else: _move(dt, dist, dir)
		"wind":
			var track := st < windup - .18 and move != "dashcut"
			if track: facing = lerp_angle(facing, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 9))
			vel = vel.move_toward(Vector3.ZERO, dt * 20)
			if not cued and st > windup - .34:
				cued = true; g.fx.burst(rig.tip() if kind != "archer" else chest(), 1.0 if not heavy() else 1.9, Color(1, .85, .3) if move != "charge" else Color(1, .3, .2), .2); g.snd("cue", 1.0 if not heavy() else .7, -6)
			if st >= windup: _strike()
		"strike": _striking(dt, dist, dir)
		"stagger":
			vel = vel.move_toward(Vector3.ZERO, dt * 22)
			if st > (.38 if not heavy() else .9): enter("move"); cd = maxf(cd, .3)
		"air":
			vy = maxf(vy, 0) * .9 if juggle > 0 and position.y > 1.6 else vy - 20 * dt
			position.y += vy * dt
			if position.y <= 0: position.y = 0; vy = 0; vel *= .2; enter("down"); rig.play("lie", 1, .08); g.fx.ring(position, 1.4, Color(.8, .75, .9), .25); g.snd("thud", 1.3, -6)
		"down":
			vel = vel.move_toward(Vector3.ZERO, dt * 20)
			if st > .45 and rig.clip == "lie": rig.play("getup", 1.0, .1)
			if st > 1.2: enter("move")
		"roar":
			vel = Vector3.ZERO
			if st > 1.5: enter("move"); cd = .2
		"dead":
			position.y = maxf(0, position.y + vy * dt); vy -= 18 * dt; vel = vel.move_toward(Vector3.ZERO, dt * 7)
			if position.y <= 0 and rig.clip == "fly": rig.play("lie", 1, .1)
			if st > die_hold: _diss(minf(1.0, (st - die_hold) * 1.7))
			if st > die_hold + .65 and g.boss != self: queue_free(); g.enemies.erase(self); return
	position += vel * dt
	if not (state == "strike" and move == "slam"): var py := position.y; position = g.clamp_pos(position); position.y = py
	var acc: Vector3 = (vel - pvel) / maxf(dt, .001); pvel = pvel.lerp(vel, 1.0 - exp(-dt * 14)); var la: Vector3 = acc * Basis(Vector3.UP, facing)
	if dt > .001: rig.lean_t = Vector2(clampf(-la.z * .003, -.25, .25), clampf(la.x * .003, -.25, .25))
	for c in cloths: c.visible = not hidden_; c.tick(dt)
	if dt > .001 and (boss() or kind == "ninja"): g.fx.trail(str(get_instance_id()), rig.base(), rig.tip(), Color(.25, .8, 1) if kind != "goro" else Color(1, .45, .1), state == "strike" and move != "slam" and not hidden_)
	rotation.y = facing
	rig.tick(dt)

func _move(dt: float, dist: float, dir: Vector3) -> void:
	facing = lerp_angle(facing, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 8))
	var want: float = D.rng - .35
	if kind == "archer": want = 10.0
	var sp: float = D.sp * (1.25 if phase2 else 1.0)
	var v := Vector3.ZERO
	var ready: bool = cd <= 0 and (boss() or token or g.take_token(self))
	if kind == "shion":
		if cd <= 0:
			var q := randf()
			if dist > 6.0: _wind("dashcut" if q < .6 else "fan")
			elif q < .34: _wind("cross")
			elif q < .62: _wind("dashcut")
			elif q < .78: _wind("fan")
			elif hp < max_hp * .8: _wind("storm")
			else: _wind("cross")
			return
		v = dir.cross(Vector3.UP) * orbit * sp * .55 + dir * clampf(dist - 5.0, -1, 1) * sp * .7
		if randf() < dt * .6: orbit = -orbit
		_go(dt, v); return
	if boss() and cd <= 0:
		if dist > 7.5 or randf() < dt * .5: _wind("charge" if randf() < .5 else "slam"); return
	if ready or boss():
		if kind == "ashigaru" and cd <= 0 and dist > 3.0 and dist < 5.2 and randf() < dt * 2.2: _wind(""); return
		if dist > want: v = dir * sp * (1.35 if token else 1.0)
		elif cd <= 0: _wind(""); return
		if kind == "archer" and dist < 16: _wind(""); return
	else: # circle the player outside of reach until it is our turn
		var ringd := (3.9 if kind != "archer" else 11.0) + (1.0 if kind == "brute" else 0.0)
		v = dir.cross(Vector3.UP) * orbit * sp * .38 + dir * clampf(dist - ringd, -1, 1) * sp
		if dist > ringd + 2: v = dir * sp
		if randf() < dt * .25: orbit = -orbit
	_go(dt, v)

func _go(dt: float, v: Vector3) -> void:
	vel = vel.lerp(v, 1.0 - exp(-dt * 7))
	if kind in ["ninja", "shion"] and vel.length() > 3.2: rig.play("run", 1.5 * clampf(vel.length() / 7.0, .5, 1.0), .15, false)
	elif vel.length() > .7: rig.play("march", clampf(vel.length() / D.scale * .36, .4, 1.8), .15, false)
	else: rig.play("shield" if shield_up else "idle", 1, .2, false)

func _wind(m: String) -> void:
	var from_far: bool = kind == "ashigaru" and g.pl.position.distance_to(position) > 2.9
	enter("wind"); did = false; cued = false; move = m; windup = D.wind * (.8 if phase2 else 1.0)
	if m == "": move = {"ashigaru": (["leap", "leap", "chop"] if from_far else ["chop", "sweep", "double", "double"]).pick_random(), "spear": "thrust" if randf() < .65 else "whirl", "archer": "shoot", "brute": "pound" if randf() < .6 else "swing", "goro": "swing", "ninja": ["dashcut", "dashcut", "kunai", "fkick"].pick_random(), "shield": "chop" if randf() < .5 or not shield_up else "bash", "shion": "cross"}[kind]
	if m == "slam": windup = 1.0 if not phase2 else .8
	if m == "charge": windup = .85
	if move in ["swing2", "double2"]: windup = .34 if move == "swing2" else .26
	if move == "dashcut":
		windup = .5 if fan_n == 0 or kind == "ninja" else .3
		vdir = (g.pl.position - position) * Vector3(1, 0, 1); vdir = vdir.normalized(); facing = atan2(-vdir.x, -vdir.z)
		warn_fx = g.fx.lane(position, facing, 8.5 if boss() else 6.5, .8, windup + .06)
	if move == "fan": windup = .5
	if move == "leap": windup = .55; warn_fx = g.fx.lane(position, atan2(-(g.pl.position - position).x, -(g.pl.position - position).z), 4.6, .7, .6, Color(1, .4, .2))
	if move == "fkick": windup = .45
	if move == "whirl": warn_fx = g.fx.warn(position, 3.3, windup + .1)
	if move == "cross": windup = .42
	if move == "storm": windup = .5
	rig.play({"leap": "leap_wind", "double": "sw_wind", "double2": "sb_hit", "whirl": "sw_wind", "bash": "bash_wind", "fkick": "leap_wind", "dashcut": "th_wind", "kunai": "throw_wind", "fan": "throw_wind", "cross": "x_wind", "storm": "roar", "chop": "e_wind", "sweep": "sw_wind", "thrust": "th_wind", "shoot": "bow_wind", "pound": "e_wind", "swing": "sw_wind", "swing2": "sb_hit", "smash": "e_wind", "slam": "roar", "charge": "th_wind"}[move], 1.0 if not move in ["swing2", "double2"] else .001, .15)
	if move == "pound": warn_fx = g.fx.warn(position + fwd() * 2.3, 2.9, windup + .1)
	if move == "smash": windup = .6; warn_fx = g.fx.warn(position + fwd() * 3.0, 3.4, .7)
	if move == "slam":
		target = g.pl.position; warn_fx = g.fx.warn(target, 5.0, windup + .55)
	if heavy() and kind != "shion": g.snd("growl", randf_range(.9, 1.1) * (1.0 if kind == "brute" else .8), -5)

func _strike() -> void:
	enter("strike"); did = false; from = position
	match move:
		"chop", "pound", "smash": rig.play("e_hit", 1.0, .03)
		"sweep", "swing": rig.play("sw_hit", 1.0, .03)
		"swing2", "double2": rig.play("sb_hit", 1.0, .03); if move == "double2": vel = fwd() * 6
		"double": rig.play("sw_hit", 1.1, .03); vel = fwd() * 6
		"whirl": rig.play("whirl_hit", 1.0, .03); vel = fwd() * 5
		"bash": rig.play("bash_hit", 1.0, .03); vel = fwd() * 13; g.fx.dust(position, -fwd(), 5)
		"leap": rig.play("leap_hit", 1.0, .03); target = position + fwd() * clampf(g.pl.position.distance_to(position) - .9, 1.0, 4.6); g.fx.dust(position, -fwd(), 5); g.snd("whoosh", 1.1, -8)
		"fkick": rig.play("fkick_hit", 1.0, .03); vel = fwd() * 15; g.snd("whoosh", 1.3, -6)
		"thrust": rig.play("th_hit", 1.0, .03); vel = fwd() * 9
		"shoot": rig.play("bow_hit", 1.0, .03); g.arrow(rig.bone_world(7), (g.pl.position + Vector3(0, 1.0, 0)), dmg); did = true
		"charge": rig.play("run", 1.4, .06); vel = fwd() * 17
		"dashcut": rig.play("sw_hit" if kind == "ninja" else "x_hit", 1.0, .02); vel = fwd() * (27.0 if boss() else 21.0); g.snd("dash", 1.25, -2); g.fx.dust(position, -fwd(), 5)
		"cross": rig.play("x_hit", 1.0, .03); vel = fwd() * 10
		"kunai", "fan":
			rig.play("throw_hit", 1.0, .03); did = true; var c := 1 if move == "kunai" else (5 if not phase2 else 8)
			for i in c:
				var a: float = facing + (i - (c - 1) * .5) * .2; var o := position + Vector3(0, 1.1, 0)
				g.arrow(o, o + Vector3(-sin(a), 0, -cos(a)) * 5.0, dmg * .8, 17.0, Color(.5, 1.6, 2.2), self)
		"storm":
			hidden_ = true; did = true; vel = Vector3.ZERO; g.snd("smoke"); g.fx.dust(position, Vector3.ZERO, 16, Color(.6, .9, 1, .9)); storm = []; g.toast("SWALLOW STORM")
			for i in (4 if not phase2 else 7): storm.append({"t": .15 + i * .42, "p": null, "w": 0.0})
		"slam": rig.play("slam", .8, .06); vy = 9.0

func _hitp(r: float, arc: float, mult := 1.0, kb := 7.0) -> void:
	var d: Vector3 = g.pl.position - position; d.y = 0
	if d.length() < r + .3 and (d.length() < .8 or rad_to_deg(fwd().angle_to(d)) < arc): g.pl.hurt(dmg * mult, position, kb, self)

func _striking(dt: float, dist: float, dir: Vector3) -> void:
	if move == "charge":
		if not did and dist < 2.1: did = true; g.pl.hurt(dmg * 1.1, position, 12, self)
		if fmod(st, .1) < dt: g.fx.ghost(rig, Color(1, .4, .1, .4))
		if st > .62 or g.at_edge(position): vel = Vector3.ZERO; g.shake(.2); _end(.8)
		return
	if move == "slam":
		if st < .55:
			position = from.lerp(target, st / .55); position.y = sin(st / .55 * PI) * 4.2
		elif not did:
			did = true; position = target; position.y = 0; vel = Vector3.ZERO; g.quake(position, 5.0, 0, false)
			if dist < 5.1: g.pl.hurt(dmg * 1.35, position, 13)
			if phase2: g.boss_wave(position, dmg * .8)
		elif st > 1.25: _end(1.0)
		return
	if move == "leap":
		if st < .4: var u := st / .4; position = g.clamp_pos(from.lerp(target, u)); position.y = sin(u * PI) * 1.7
		elif not did:
			did = true; position.y = 0; _hitp(2.2, 65); if state != "strike": return
			g.fx.slash(chest(), facing, 1.5, 2.4, Color(.6, .55, 1), true, .2); g.fx.dust(position + fwd(), Vector3.ZERO, 6); g.snd("slash1", .7, -7)
		elif st > .95: _end(randf_range(1.0, 2.0))
		return
	if move == "fkick":
		position.y = maxf(0, sin(minf(st / .36, 1.0) * PI) * .55)
		if not did and dist < 1.5: did = true; vel *= .2; g.fx.burst(g.pl.position + Vector3(0, 1.2, 0), 1.6, Color(.7, .95, 1), .15); g.pl.hurt(dmg, position, 11, self)
		if state != "strike": return
		if st > .34: vel = vel.move_toward(Vector3.ZERO, dt * 90)
		if st > .7: position.y = 0; _end(randf_range(.9, 1.8))
		return
	if move == "dashcut":
		if fmod(st, .06) < dt: g.fx.ghost(rig, Color(.3, .85, 1, .45), .3)
		if not did and dist < 1.6: did = true; g.fx.slash(g.pl.position + Vector3(0, 1.1, 0), facing, randf_range(-.8, .8), 2.6, Color(.3, .85, 1), false, .2); g.pl.hurt(dmg, position, 8, self)
		if state != "strike": return
		if st > .3: vel = vel.move_toward(Vector3.ZERO, dt * 130)
		if st > .42:
			fan_n += 1
			if boss() and fan_n < (2 if not phase2 else 4): _wind("dashcut")
			else: fan_n = 0; _end(randf_range(.7, 1.1) if boss() else randf_range(1.0, 2.0))
		return
	if move == "storm":
		_diss(minf(1.0, st * 6.0)); var left := false
		for q in storm:
			if q.t < 0: continue
			left = true; q.t -= dt
			if q.p == null and q.t <= .0:
				q.p = g.pl.position + g.pl.vel * .18; q.t = .5; q.w = 1.0; g.fx.warn(q.p, 2.5, .5)
			elif q.p != null and q.t <= .02:
				q.t = -1.0; g.snd("slash1", 1.2); g.snd("clang", 1.4, -10); var a := randf() * TAU
				position = Vector3(q.p.x, 0, q.p.z) + Vector3(sin(a), 0, cos(a)) * 1.2; facing = a; rotation.y = a; g.fx.ghost(rig, Color(.4, .9, 1, .8), .4)
				for k in 2: g.fx.slash(q.p + Vector3(0, 1, 0), a, .7 - 1.4 * k, 2.9, Color(.3, .85, 1), k == 0, .25)
				if Vector2(g.pl.position.x - q.p.x, g.pl.position.z - q.p.z).length() < 2.5: g.pl.hurt(dmg * .9, q.p, 5, self)
		if not left: hidden_ = false; _diss(0); g.fx.dust(position, Vector3.ZERO, 12, Color(.6, .9, 1, .9)); _end(1.5)
		return
	vel = vel.move_toward(Vector3.ZERO, dt * (30 if move in ["thrust", "bash"] else 14))
	if move in ["swing", "swing2"] and st < .1: vel = fwd() * 9
	if not did and st > .07:
		did = true
		var s: float = D.scale
		match move:
			"chop": _hitp(2.5, 55); g.fx.slash(chest(), facing, 1.5, 2.2, Color(.6, .55, 1), true, .2); g.snd("slash1", .8, -8)
			"sweep": _hitp(2.5, 85); g.fx.slash(chest(), facing, -.1, 2.3, Color(.6, .55, 1), false, .2); g.snd("slash0", .8, -8)
			"double", "double2": _hitp(2.5, 80, .75); g.fx.slash(chest(), facing, -.1 if move == "double" else .25, 2.3, Color(.6, .55, 1), move == "double2", .2); g.snd("slash0", .95, -8)
			"whirl":
				_hitp(3.4, 180); for k in 2: g.fx.slash(chest(), facing + PI * k, 0, 3.3, Color(.5, .9, 1), false, .26)
				g.snd("slash0", .7, -6)
			"bash": _hitp(2.3, 60, .8, 13); g.fx.burst(chest() + fwd() * .8, 2.0, Color(1, .85, .5), .15); g.snd("clang", .7, -4)
			"cross":
				_hitp(3.3, 80); for k in 2: g.fx.slash(chest(), facing, .7 - 1.4 * k, 3.1, Color(.3, .85, 1), k == 0, .24)
				g.snd("slash2", 1.1)
			"thrust": _hitp(3.6, 24); g.fx.slash(chest(), facing, 1.57, 2.0, Color(.5, .9, 1), true, .15); g.snd("slash2", .9, -8)
			"swing", "swing2": _hitp(4.3, 95, 1.0, 9); g.fx.slash(chest() - Vector3(0, .6, 0), facing, 0.0, 4.3, Color(1, .55, .15), move == "swing2", .26); g.snd("slash0", .55)
			"pound", "smash":
				var c := position + fwd() * (2.3 if move == "pound" else 3.0); var r := 2.9 if move == "pound" else 3.4
				g.quake(c, r, 0, false)
				if Vector2(g.pl.position.x - c.x, g.pl.position.z - c.z).length() < r: g.pl.hurt(dmg, position, 10, self)
	if state != "strike": return
	if move == "cross" and st > .34 and phase2 and chain % 2 == 0: chain += 1; _wind("dashcut"); return
	if move == "swing" and st > .3: _wind("swing2"); return
	if move == "double" and st > .26: _wind("double2"); return
	if move == "swing2" and st > .32 and boss() and (phase2 or chain % 2 == 0): chain += 1; _wind("smash"); return
	if st > .7: _end(randf_range(.8, 1.9) if not boss() else (.55 if phase2 else 1.0))

func _end(c: float) -> void:
	enter("move"); cd = c; release(); warn_fx = null; chain += 1; g.give_token(self)

func _cancel() -> void:
	if state == "strike" and move in ["leap", "fkick"]: position.y = 0
	if warn_fx and warn_fx in g.fx.live: warn_fx.t = warn_fx.life
	warn_fx = null; release(); g.give_token(self); cd = randf_range(.7, 1.5)

func parried(dir: Vector3) -> void:
	if dead: return
	if boss():
		poise += 95; _cancel(); fan_n = 0; _set2("stagger" if poise > 330 else "stagger", dir)
		if poise > 330: poise = 0; cd = 1.2; g.toast("GUARD BROKEN"); st = -1.0
	else: _cancel(); _set2("stagger", dir); st = -.55
func _set2(s: String, dir: Vector3) -> void: enter(s); vel = dir * 5.0; rig.play("hurt", .7, .03); rig.punch_v -= 4.0

func damage(d: float, dir: Vector3, kb: float, launch: float, big: bool, col := Color(1, .95, .85)) -> void:
	if dead or hidden_: return
	if shield_up and fwd().dot(dir) < -.1 and dir.length() > .1:
		if big: shield_up = false; rig.mi.mesh = rig.C.get_mesh("shield_b")[0]; g.toast("SHIELD BROKEN"); g.snd("parry", .7); g.fx.shards(chest() + fwd() * .4, -fwd(), 22, Color(.75, .5, .2), 9); _cancel(); _set2("stagger", dir); st = -.7
		else: d *= .15; g.snd("clang", randf_range(.9, 1.1)); g.fx.burst(chest() + fwd() * .5, 1.4, Color(1, .8, .4), .1); kb = 0; launch = 0; col = Color(.7, .7, .8)
	if kind == "ninja" and not big and state == "move" and randf() < .3 and hp > d: # slips away
		g.fx.dust(position, Vector3.ZERO, 9, Color(.5, .8, .85, .9)); g.snd("smoke", 1.2, -5); var a := randf() * TAU; position = g.clamp_pos(g.pl.position + Vector3(sin(a), 0, cos(a)) * 4.0); g.fx.dust(position, Vector3.ZERO, 7, Color(.5, .8, .85, .9)); cd = .35; return
	rig.punch_v -= 2.5 if not heavy() else .9
	hp -= d; flash = .8
	g.fx.number(chest() + Vector3(0, .6 * D.scale, 0), str(int(round(d))), col, 64 if big else 44)
	if hp <= 0: _die(dir, kb); return
	if juggle > -.2 and position.y > .5 and not heavy(): juggle = .5
	if boss() and not phase2 and hp < max_hp * .5:
		phase2 = true; _cancel(); vy = 0; position.y = 0; enter("roar"); rig.play("roar", 1.1, .1); g.boss_phase(self); rig.mat.set_shader_parameter("rim_col", Color(1, .2, .05)); rig.mat.set_shader_parameter("rim_amt", 2.4); return
	if kb <= 0 or state == "spawn": return
	if heavy():
		poise += d
		var lim := 85.0 * lvl if kind == "brute" else (330.0 if kind == "goro" else 260.0)
		if poise > lim and state != "roar" and state != "wind_" and not (state == "strike" and move in ["slam", "storm", "dashcut"]):
			poise = 0; _cancel(); enter("stagger"); rig.play("hurt", .45, .05); g.fx.burst(chest(), 3.0, Color(1, .8, .3), .2); g.snd("parry", .8); g.toast("GUARD BROKEN")
		return
	_cancel(); vel = dir * kb
	if launch > 0 or state == "air":
		enter("air"); vy = launch if launch > 0 else (3.2 if juggle <= 0 else 1.0); rig.play("fly", 1, .06); vel = dir * minf(kb, 2.5)
	elif state != "down": enter("stagger"); position.y = 0; var side := dir.dot(fwd().cross(Vector3.UP)); react = not react; rig.play("hurt_low" if big else ("hurt_l" if react else "hurt_r") if absf(side) < .5 else ("hurt_l" if side > 0 else "hurt_r"), 1.0, .02)

func _die(dir: Vector3, kb: float) -> void:
	dead = true; _cancel(); hp = 0
	if boss():
		hidden_ = false; _diss(0); vel = Vector3.ZERO; position.y = 0; enter("bossdead"); rig.play("kneel", .7, .1); g.boss_died(self); return
	enter("dead"); vel = dir * maxf(kb * 1.5, 6.0); vy = 4.5; var hi := position.y > .4; position.y = maxf(position.y, .05); var how: String = "fly" if hi else ["fly", "die_spin", "die_flip", "die_knee"].pick_random()
	if kind == "brute": how = "die_knee"
	if how == "die_knee": vy = 0; vel *= .25; die_hold = .95
	elif how != "fly": vy = 2.6; vel *= .7; die_hold = .6
	rig.play(how, 1, .05)
	g.killed(self)
