extends Node3D
const World = preload("res://scripts/world.gd"); const Fx = preload("res://scripts/fx.gd"); const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd"); const Hud = preload("res://scripts/hud.gd")
const CARDS := [
	{"id": "edge", "kan": "斬", "name": "Keen Edge", "desc": "Every cut deals 20% more damage.", "max": 5, "rare": false},
	{"id": "swift", "kan": "速", "name": "Swift Hand", "desc": "Attack 12% faster.", "max": 4, "rare": false},
	{"id": "blood", "kan": "血", "name": "Blood Price", "desc": "Each kill gives back 2 health.", "max": 3, "rare": false},
	{"id": "step", "kan": "歩", "name": "Flash Step", "desc": "Hold one more dodge.", "max": 2, "rare": false},
	{"id": "after", "kan": "影", "name": "Afterimage", "desc": "Dodging leaves a shadow that cuts everyone near it.", "max": 3, "rare": false},
	{"id": "crescent", "kan": "月", "name": "Crescent", "desc": "The fourth hit of a combo throws a flying slash. A second level throws three.", "max": 2, "rare": false},
	{"id": "thunder", "kan": "雷", "name": "Thunder Bell", "desc": "Every eighth hit calls lightning that jumps between enemies.", "max": 3, "rare": false},
	{"id": "ember", "kan": "炎", "name": "Ember Blade", "desc": "Your cuts set enemies on fire for three seconds.", "max": 3, "rare": false},
	{"id": "iron", "kan": "鉄", "name": "Iron Vow", "desc": "Take 18% less damage.", "max": 3, "rare": false},
	{"id": "reach", "kan": "長", "name": "Long Reach", "desc": "Your cuts reach 20% further.", "max": 2, "rare": false},
	{"id": "exec", "kan": "滅", "name": "Executioner", "desc": "Deal 60% more damage to enemies below a third of their health.", "max": 2, "rare": false},
	{"id": "rage", "kan": "怒", "name": "Black Rage", "desc": "The oath gauge fills 35% faster.", "max": 3, "rare": false},
	{"id": "frost", "kan": "氷", "name": "Frost Edge", "desc": "Your cuts slow enemies for two seconds.", "max": 2, "rare": false},
	{"id": "riposte", "kan": "返", "name": "Riposte", "desc": "Your counter after a parry deals 50% more damage.", "max": 3, "rare": false},
	{"id": "sky", "kan": "空", "name": "Sky Dancer", "desc": "One more cut in air combos, and they deal 25% more damage.", "max": 3, "rare": false},
	{"id": "mirror", "kan": "鏡", "name": "Still Mirror", "desc": "A 15% chance that a blow passes straight through you.", "max": 2, "rare": false},
	{"id": "breath", "kan": "命", "name": "Last Breath", "desc": "The next blow that would kill you doesn't, and it throws enemies back.", "max": 1, "rare": true},
	{"id": "double", "kan": "刃", "name": "Double Edge", "desc": "Deal 60% more damage. Take 30% more.", "max": 1, "rare": true},
	{"id": "storm", "kan": "七", "name": "Seven Cuts", "desc": "Your oath strike hits twice.", "max": 1, "rare": true}]
const META := [
	{"id": "m_hp", "kan": "命", "name": "Kurogane Blood", "desc": "12 more health", "max": 5, "cost": 40},
	{"id": "m_dmg", "kan": "力", "name": "Old Sword Hand", "desc": "6% more damage", "max": 5, "cost": 40},
	{"id": "m_gauge", "kan": "誓", "name": "Half-Sworn", "desc": "Start with 15% more of the oath gauge", "max": 3, "cost": 35},
	{"id": "m_luck", "kan": "七", "name": "Seven's Favour", "desc": "Rare oaths appear more often", "max": 3, "cost": 60},
	{"id": "m_dash", "kan": "歩", "name": "Mountain Legs", "desc": "One more dodge", "max": 1, "cost": 160},
	{"id": "m_life", "kan": "返", "name": "Second Ink", "desc": "Survive one deadly blow every run", "max": 1, "cost": 260}]
const MODES := [
	{"id": "story", "kan": "山", "name": "Story", "desc": "From the mountain to the lake."},
	{"id": "endless", "kan": "夜", "name": "Endless Night", "desc": "Waves that never stop, a boss every fifth.", "best": "b_endless", "unit": "waves"},
	{"id": "boss", "kan": "鬼", "name": "Boss Rush", "desc": "Goro and Shion, stronger every time.", "best": "b_boss", "unit": "bosses"},
	{"id": "three", "kan": "三", "name": "Three Minutes", "desc": "Cut down as many as you can.", "best": "b_three", "unit": "slain"},
	{"id": "onecut", "kan": "一", "name": "One Cut", "desc": "One hit kills them. One hit kills you.", "best": "b_onecut", "unit": "slain"},
	{"id": "train", "kan": "道", "name": "Training", "desc": "You can't die. Learn every move."}]
const STREAM := ["three", "onecut", "train"]
const Mount = preload("res://scripts/mount.gd")
const START := [[Vector3(0, 0, 8), 0.0], [Vector3(0, 0, 196), PI], [Vector3(600, 0, -98), 0.0]] # shrine, lake, village
const RUN_THOUGHTS := [[-16.0, "That bell. Someone is still ringing it."], [-42.0, "Why was I on the mountain? Who told me to wait there?"], [-70.0, "The soldiers wear our own crest."]]
const ROAD := [{"ninja": 4, "ashigaru": 6}, {"shield": 3, "spear": 5, "archer": 3, "ninja": 2}, {"brute": 1, "ninja": 6, "shield": 2, "ashigaru": 4}]
const ROAD_NAME := ["Under the Red Gates", "The Bamboo Dark", "The Last Lantern"]
const CLEAR := [60.0, 105.0, 150.0]
const LAKE := Vector3(0, 0, 205)
const THOUGHTS := [[26.0, "Forty gates. I counted them as a child. Who was holding my hand?"], [74.0, "The bamboo is cut at the height of my shoulder. All of it, in one line."], [92.0, "They keep saying a name. It sounds like mine."], [120.0, "Goro was crying. Why would a murderer cry?"], [138.0, "Someone ran this way that night. The footprints are still frozen."], [170.0, "Swallow Lake. She is already waiting."]]
const WAVES := [{"ashigaru": 8}, {"ashigaru": 10, "spear": 3}, {"ashigaru": 9, "spear": 5, "archer": 3}, {"brute": 1, "ashigaru": 11, "spear": 4}, {"brute": 2, "ashigaru": 11, "spear": 6, "archer": 4}]
const ORD := ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth", "Tenth", "Eleventh", "Twelfth"]
const WAVE_SUB := ["They are already on the steps", "Spears among them", "Watch the rooftops for arrows", "Something large is coming", "They will not stop"]
const DEATH_ICE := ["The ice closes over you, and gives you back.", "She steps away from your body. She has seen you get up before.", "Swallow Lake keeps what falls in it. It will not keep you."]
const DEATH := ["You wake in the courtyard. The ink on the scroll is wet again.", "The oath will not let you rest. Six names, and one you cannot read.",
	"You remember the snow. You do not remember who was standing in it.", "The soldiers never shout your name. They whisper it.",
	"The handwriting on the list is yours. You do not remember writing it.", "One of them looked at you tonight, and he was afraid.",
	"The gate was barred from the outside. You keep coming back to that.", "The seventh name is hidden under old blood. It isn't theirs.",
	"Your hands knew the sword before you did.", "Why did nobody run towards the gate? Why did they all run from the courtyard?"]
var gm := "story"; var base_wave := 0; var mount_i := 0; var restart_wave := 0; var fromcam: Transform3D
var start_pos := Vector3(0, 0, 8); var start_yaw := 0.0; var travel := false; var engaged := false; var sealed := -1; var zone := 0; var lock = null; var has_swallow := false; var life_used := false
var picks_left := 0; var cine := 0.0; var patrol_z := 0.0; var thought := 0; var last_boss := "goro"; var earned := 0; var elite_due := false; var ret_mode := "title"
var touch := false; var stick_id := -1; var stick_o := Vector2.ZERO; var stick_v := Vector2.ZERO; var look_id := -1
var key_light: OmniLight3D; var world; var fx; var pl; var hud; var cam: Camera3D; var screen: ShaderMaterial
var enemies := []; var tokens := []; var queue := []; var spawn_t := 0.0; var wave := 0; var wave_t := 0.0; var kills := 0; var combo := 0; var combo_t := 0.0; var best_combo := 0
var mode := "title"; var mt := 0.0; var boss = null; var has_slam := false; var after_boss := false
var yaw := 0.0; var pitch := -.2; var trauma := 0.0; var shoulder := .45; var fovk := 0.0; var cam_p := Vector3.ZERO; var hs := 0.0; var slow := 0.0; var gslow := 0.0
var fxv := {"lines": 0.0, "invert": 0.0, "slow": 0.0, "gray": 0.0, "hurt": 0.0, "low": 0.0, "ab": 0.0, "cool": 0.0}
var arrows := []; var waves_ := []; var crescs := []; var bolts := []; var run_dmg := 0.0; var run_t := 0.0; var god := false; var pad := false
var save := {"runs": 0, "best": 0, "kills": 0, "deaths": 0, "slam": false, "sens": 1.0, "vol": .8, "music": .7, "full": true, "gfx": true, "ink": 0, "swallow": false, "m_hp": 0, "m_dmg": 0, "m_gauge": 0, "m_luck": 0, "m_dash": 0, "m_life": 0, "b_endless": 0, "b_boss": 0, "b_three": 0, "b_onecut": 0, "ck": {}}
var sfx := {}; var voices := []; var vi := 0; var mus := {}; var mus_now := ""; var pause_ui: Control
var bot := false; var bot_skill := .75; var log_t := 0.0; var shots := {}; var noshow := false; var bot_runs := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inputs(); _load()
	world = World.new(); add_child(world); fx = Fx.new(); add_child(fx)
	pl = Player.new(); add_child(pl); pl.setup(self)
	cam = Camera3D.new(); cam.fov = 64; cam.near = .1; cam.far = 220; add_child(cam); cam.current = true
	var l1 := CanvasLayer.new(); l1.layer = 1; add_child(l1)
	var cr := ColorRect.new(); cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; screen = ShaderMaterial.new(); screen.shader = load("res://shaders/screen.gdshader"); cr.material = screen; l1.add_child(cr); cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var l2 := CanvasLayer.new(); l2.layer = 2; add_child(l2); hud = Hud.new(); hud.g = self; l2.add_child(hud)
	var l3 := CanvasLayer.new(); l3.layer = 3; add_child(l3); _pause_menu(l3)
	for i in 20: var p := AudioStreamPlayer.new(); add_child(p); voices.append(p)
	for f in ["slash0", "slash1", "slash2", "hit0", "hit1", "hit2", "big", "dash", "whoosh", "cue", "thud", "growl", "parry", "quake", "ult0", "ult1", "arrow", "kill", "hurt", "pick", "card", "wave", "slowmo", "thunder", "death", "clang", "smoke", "flurry", "buy"]:
		var pa := "res://audio/%s.wav" % f
		if ResourceLoader.exists(pa): sfx[f] = load(pa)
	for f in ["title", "battle", "boss", "lake", "shion"]:
		var pa := "res://audio/%s.ogg" % f
		if ResourceLoader.exists(pa):
			var s = load(pa); s.loop = true; var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -60; add_child(p); mus[f] = p
	key_light = OmniLight3D.new(); key_light.light_color = Color("ffd6c4"); key_light.omni_range = 16; key_light.light_energy = 1.5; key_light.position = Vector3(-2.2, 2.6, 5.6); add_child(key_light)
	touch = DisplayServer.is_touchscreen_available() and (OS.has_feature("web") or OS.has_feature("mobile"))
	if OS.has_feature("web"): save.full = false
	has_slam = save.slam; has_swallow = save.swallow; _apply_settings()
	for a in OS.get_cmdline_user_args():
		if a == "--bot": bot = true
		if a.begins_with("--skill="): bot_skill = float(a.split("=")[1])
		if a.begins_with("--seed="): seed(int(a.split("=")[1]))
		if a == "--god": god = true
		if a.begins_with("--wave="): wave = int(a.split("=")[1]) - 1
		if a.begins_with("--shots="): for t in a.split("=")[1].split(","): shots[float(t)] = true
		if a.begins_with("--mode="): gm = a.split("=")[1]
		if a == "--slam": has_slam = true
		if a == "--touch": touch = true; _apply_settings()
	if DisplayServer.get_name() == "headless": noshow = true
	if "--inputtest" in OS.get_cmdline_user_args(): _inputtest()
	if "--screens" in OS.get_cmdline_user_args(): _screens(); return
	if bot:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if "--mount" in OS.get_cmdline_user_args(): opening()
		else: start_run(wave)
	else: to_title()

# ---------- setup ----------
func _inputs() -> void:
	var K := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "light": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE, KEY_C], "ult": [KEY_E, KEY_R], "slam": [KEY_Q], "parry": [KEY_F], "lock": [KEY_TAB], "pause": [KEY_ESCAPE, KEY_P]}
	var B := {"light": JOY_BUTTON_X, "heavy": JOY_BUTTON_Y, "dodge": JOY_BUTTON_A, "ult": JOY_BUTTON_RIGHT_SHOULDER, "slam": JOY_BUTTON_LEFT_SHOULDER, "parry": JOY_BUTTON_B, "lock": JOY_BUTTON_RIGHT_STICK, "pause": JOY_BUTTON_START}
	for k in K:
		InputMap.add_action(k, .25)
		for c in K[k]: var e := InputEventKey.new(); e.physical_keycode = c; InputMap.action_add_event(k, e)
	for k in B: var e := InputEventJoypadButton.new(); e.button_index = B[k]; InputMap.action_add_event(k, e)
	for d in [["left", JOY_AXIS_LEFT_X, -1], ["right", JOY_AXIS_LEFT_X, 1], ["up", JOY_AXIS_LEFT_Y, -1], ["down", JOY_AXIS_LEFT_Y, 1]]:
		var e := InputEventJoypadMotion.new(); e.axis = d[1]; e.axis_value = d[2]; InputMap.action_add_event(d[0], e)
	for m in [["light", MOUSE_BUTTON_LEFT], ["heavy", MOUSE_BUTTON_RIGHT], ["lock", MOUSE_BUTTON_MIDDLE], ["parry", MOUSE_BUTTON_XBUTTON1]]:
		var e := InputEventMouseButton.new(); e.button_index = m[1]; InputMap.action_add_event(m[0], e)

func key(a: String) -> String:
	if touch: return {"light": "Tap", "heavy": "Rising cut", "dodge": "Dodge", "ult": "Oath", "slam": "Gate", "pause": "Pause", "parry": "Parry", "lock": ""}[a]
	if pad: return {"light": "X", "heavy": "Y", "dodge": "A", "ult": "RB", "slam": "LB", "pause": "Start", "parry": "B", "lock": "Right stick"}[a]
	return {"light": "Left click", "heavy": "Right click", "dodge": "Space", "ult": "E", "slam": "Q", "pause": "Esc", "parry": "F", "lock": "Tab"}[a]

func _load() -> void:
	if FileAccess.file_exists("user://save.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
		if d is Dictionary: for k in d: if save.has(k) and typeof(d[k]) in ([TYPE_DICTIONARY] if k == "ck" else [TYPE_FLOAT, TYPE_BOOL]): save[k] = d[k]
func _save() -> void:
	if bot: return
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(save))
func _apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(.0001, save.vol)))
	if DisplayServer.get_name() != "headless" and world:
		var vp := get_viewport(); var web := OS.has_feature("web"); var phone := touch
		vp.msaa_3d = Viewport.MSAA_4X if save.gfx and not web else (Viewport.MSAA_2X if save.gfx and not phone else Viewport.MSAA_DISABLED)
		vp.scaling_3d_scale = (1.0 if save.gfx else .7) if not phone else (.7 if save.gfx else .5)
		world.quality(save.gfx, phone)
	if not bot and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if save.full else DisplayServer.WINDOW_MODE_WINDOWED)

func _pause_menu(l: CanvasLayer) -> void:
	pause_ui = ColorRect.new(); pause_ui.color = Color(.03, .01, .05, .78); l.add_child(pause_ui); pause_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pause_ui.visible = false
	var th := Theme.new(); th.default_font = load("res://fonts/ui700.woff2"); th.default_font_size = 23; pause_ui.theme = th
	for s in [["normal", Color("241530")], ["hover", Color("8a1428")], ["pressed", Color("e0203a")], ["focus", Color("8a1428")]]:
		var sb := StyleBoxFlat.new(); sb.bg_color = s[1]; sb.skew = Vector2(.12, 0); sb.content_margin_left = 24; sb.content_margin_right = 24; sb.content_margin_top = 8; sb.content_margin_bottom = 8; th.set_stylebox(s[0], "Button", sb)
	var cc := CenterContainer.new(); pause_ui.add_child(cc); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 420; v.add_theme_constant_override("separation", 8); cc.add_child(v)
	var h := Label.new(); h.text = "Paused"; h.add_theme_font_override("font", load("res://fonts/brush.woff2")); h.add_theme_font_size_override("font_size", 44); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	var mk := func(t: String, f: Callable): var b := Button.new(); b.text = t; b.pressed.connect(f); v.add_child(b); return b
	var first = mk.call("Resume", func(): _pause(false)); pause_ui.set_meta("first", first)
	mk.call("Restart", func(): _pause(false); _bank(); restart())
	for s in [["Look speed", "sens", .2, 3.0], ["Sound", "vol", 0.0, 1.0], ["Music", "music", 0.0, 1.0]]:
		var l1 := Label.new(); l1.text = s[0]; l1.add_theme_font_size_override("font_size", 20); v.add_child(l1)
		var sl := HSlider.new(); sl.min_value = s[2]; sl.max_value = s[3]; sl.step = .05; sl.value = save[s[1]]; sl.custom_minimum_size.y = 22; v.add_child(sl)
		sl.value_changed.connect(func(x): save[s[1]] = x; _apply_settings())
	mk.call("Graphics: beautiful or fast", func(): save.gfx = not save.gfx; _apply_settings(); hud.pop("Beautiful" if save.gfx else "Fast"))
	if not OS.has_feature("web"): mk.call("Fullscreen on or off", func(): save.full = not save.full; _apply_settings())
	mk.call("Quit to title", func(): pause_ui.visible = false; _bank(); to_title())
	if not OS.has_feature("web"): mk.call("Quit game", func(): _bank(); _save(); get_tree().quit())

func _pause(on: bool) -> void:
	pause_ui.visible = on; mode = "pause" if on else "play"; hud.mode = mode; mt = 0
	Input.emulate_mouse_from_touch = on or not touch
	if on: pause_ui.get_meta("first").grab_focus()
	else: _save()
	_mouse()
func _mouse() -> void:
	if noshow or bot: return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode in ["play", "lines", "mount"] else Input.MOUSE_MODE_VISIBLE

# ---------- flow ----------
func to_title() -> void:
	mode = "title"; hud.mode = "title"; mt = 0; pl.rig.eyes(true); Input.emulate_mouse_from_touch = not touch; _clear(); zone = 0; travel = false; sealed = -1; pl.reset(); world.tick(9, Vector3.ZERO); pl.position = Vector3(0, 0, 2); pl.facing = PI; pl.rotation.y = PI; pl.rig.play("pose", 1, .001); pl.state = "cut"; pl.rig.tick(.01)
	for c in pl.cloths: c.reset()
	music("title"); _mouse(); hud.fade = 1

func _clear() -> void:
	for e in enemies: e.queue_free()
	for a in arrows: a.n.queue_free()
	enemies.clear(); tokens.clear(); queue.clear(); arrows.clear(); waves_.clear(); crescs.clear(); fx.clear(); boss = null; lock = null; cine = 0; hs = 0; slow = 0; gslow = 0

# from = the wave before the first one to fight; -1 is the village, 0 the shrine, 6 the road, 9 and up the lake
func start_run(from := 0, ck := {}) -> void:
	_clear(); wave = from; kills = 0; combo = 0; best_combo = 0; run_dmg = 0; run_t = 0; after_boss = false; life_used = false; picks_left = 0; sealed = -1; world.seal(0, false); pl.rig.eyes(true)
	zone = 0; travel = false; engaged = false; thought = 0; patrol_z = 38.0; base_wave = maxi(from, 0)
	if gm == "story":
		zone = 2 if from < 0 else (1 if from >= 9 else 0); travel = from >= 6 and from < 9
		if from >= 6 and ck.is_empty(): picks_left = 3
	else: zone = {"three": 2, "onecut": 1}.get(gm, 0); picks_left = {"endless": 1, "boss": 3, "three": 2}.get(gm, 0)
	start_pos = START[zone][0]; start_yaw = START[zone][1]
	if gm == "story" and from >= 6 and from < 9: start_pos = Vector3(0, 0, 12); start_yaw = PI
	if bot and from > 6 and from < 9 and gm == "story": start_pos = Vector3(World.path_x(CLEAR[from - 7]), 0, CLEAR[from - 7])
	pl.reset(); world.tick(9, pl.position)
	if not ck.is_empty(): # wake up on the ice with the oaths you reached it with
		for k in ck.up: pl.up[k] = int(ck.up[k])
		pl.dash_max += pl.n("step"); pl.dash_n = pl.dash_max; life_used = ck.life; pl.gauge = maxf(pl.gauge, 40)
	yaw = start_yaw; pitch = -.18; mode = "play"; hud.mode = "play"; mt = 0; hud.fade = .7; hud.hp_lag = 1; save.runs += 1; Input.emulate_mouse_from_touch = not touch
	fxv.gray = 0; music("battle"); _mouse(); cam_p = Vector3.ZERO
	if picks_left > 0: cards_open()
	else: next_wave()

func start_mode(i: int, fresh := false) -> void:
	gm = MODES[i].id; snd("pick")
	if gm != "story": start_run(0)
	elif save.ck.is_empty() or fresh: opening()
	else: start_run(int(save.ck.wave) - 1, save.ck)

# after a defeat: the ice, the village or the shrine, whichever you fell at
func restart() -> void:
	if gm == "story" and restart_wave >= 10 and not save.ck.is_empty(): start_run(int(save.ck.wave) - 1, save.ck)
	else: start_run(-1 if gm == "story" and restart_wave <= 0 else 0)

# ---- the mountain
func opening() -> void:
	start_run(-1); _clear(); wave = -1; engaged = false; travel = true; mode = "mount"; hud.mode = "mount"; mt = 0; mount_i = 0; hud.fade = 1.6; hud.bt = 99; music("title")
	start_pos = Vector3(600, Mount.TOP + .16, -1.2); start_yaw = 0; pl.position = start_pos; pl.facing = 0; pl.rotation.y = 0; pl.state = "cut"; pl.vel = Vector3.ZERO; pl.rig.play("meditate", 1, .001); pl.rig.tick(.01); pl.rig.eyes(false); world.tick(9, pl.position); _mouse()
	for c in pl.cloths: c.reset()

func _mount() -> void:
	var ev := [[1.0, "The mountain is quiet. You do not remember climbing it."], [4.5, "The wind changes. It smells of smoke."], [5.9, "eyes"], [7.0, "look"], [7.4, "The village is burning."], [10.0, "stand"], [11.9, "go"]]
	while mount_i < ev.size() and mt >= ev[mount_i][0]:
		var e: String = ev[mount_i][1]; mount_i += 1
		match e:
			"eyes": pl.rig.eyes(true); pl.rig.play("wake", 1, .12); snd("cue", .6); hud.cutin = 0.0
			"look": snd("quake", .5, -4); snd("parry", .32, -6)
			"stand": pl.rig.play("stand", 1, .15); snd("whoosh", .8, -6); fromcam = cam.global_transform; yaw = 0; pitch = -.18; cam_p = Vector3.ZERO
			"go": mount_go(); return
			_: hud.think(e)
	if mount_i == 2 and fmod(mt, 2.4) < .017: snd("parry", .32, -16)

func mount_go() -> void:
	mode = "play"; hud.mode = "play"; mt = 0; hud.tht = 99; hud.cutin = 9; pl.state = "free"; pl.st = 0; pl.rig.eyes(true); pl.inv = .5; run_t = 0
	if pl.rig.clip != "stand": pl.rig.play("stand", 1.6, .1)
	cam_p = Vector3.ZERO; yaw = 0; pitch = -.18; next_wave(); _mouse()

func _goto(z: int) -> void:
	if z == zone: return
	zone = z; fx.clear(); pl.position = START[z][0]; pl.facing = START[z][1]; pl.rotation.y = pl.facing; pl.vel = Vector3.ZERO; yaw = pl.facing; pitch = -.18; cam_p = Vector3.ZERO; hud.fade = 1.0; world.tick(9, pl.position)
	for c in pl.cloths: c.reset()

func score() -> int: return maxi(0, wave - 1) if gm in ["endless", "boss"] else kills
func _bank() -> void: # turn the run into ink
	earned = kills + maxi(0, wave - 1 - base_wave) * 6 if gm != "train" else 0; hud.record = false
	if gm == "story": save.best = maxf(save.best, wave); restart_wave = wave
	else:
		var b: String = "b_" + gm
		if save.has(b) and score() > save[b]: save[b] = score(); hud.record = true
	save.ink += earned; save.kills += kills; kills = 0; base_wave = maxi(wave - 1, 0); _save()

func clamp_pos(p: Vector3) -> Vector3:
	if sealed >= 0: return _in_circle(p, Vector3(World.path_x(CLEAR[sealed]), 0, CLEAR[sealed]), 10.4)
	if zone == 2:
		var v := _in_circle(p, Mount.VIL, 18.0)
		if not travel: return v
		var r := Vector3(0, p.y, clampf(p.z, Mount.END - 2, 0)); r.x = clampf(p.x, Mount.path_x(r.z) - 3.0, Mount.path_x(r.z) + 3.0); var l := _in_circle(p, Vector3(600, 0, 1), 3.8)
		if r.distance_squared_to(p) < v.distance_squared_to(p): v = r
		return l if l.distance_squared_to(p) < v.distance_squared_to(p) else v
	if not travel: return _in_circle(p, arena(), 20.0)
	var best := p; var bd := 1e9
	var strip := Vector3(0, p.y, clampf(p.z, 16.0, 188.0)); strip.x = clampf(p.x, World.path_x(strip.z) - 4.2, World.path_x(strip.z) + 4.2)
	var opts := [strip, _in_circle(p, Vector3.ZERO, 20.0), _in_circle(p, LAKE, 20.0)]
	for c in CLEAR: opts.append(_in_circle(p, Vector3(World.path_x(c), 0, c), 10.4))
	for o in opts:
		var d: float = o.distance_squared_to(p)
		if d < bd: bd = d; best = o
	return best
func _in_circle(p: Vector3, c: Vector3, r: float) -> Vector3:
	var d := Vector2(p.x - c.x, p.z - c.z)
	if d.length() > r: d = d.normalized() * r
	return Vector3(c.x + d.x, p.y, c.z + d.y)
func at_edge(p: Vector3) -> bool: return clamp_pos(p + (p - pl.position).normalized() * .4).distance_to(p) < .2
func arena() -> Vector3: return Vector3(World.path_x(CLEAR[sealed]), 0, CLEAR[sealed]) if sealed >= 0 else [Vector3.ZERO, LAKE, Mount.VIL][zone]
func target_z() -> float: return Mount.VIL.z if zone == 2 else CLEAR[wave - 7] if wave >= 7 and wave <= 9 else 205.0
func goal_point(p: Vector3) -> Vector3:
	if zone == 2: var q := maxf(p.z - 5.0, Mount.VIL.z); return Vector3(Mount.path_x(q), p.y, q)
	var z := minf(p.z + 5.0, target_z()) if p.z < target_z() else p.z - 5.0; return Vector3(World.path_x(z), 0, z)

func after_village() -> void:
	_lines(["There is no one left here to save.", "The last soldier looks up at you, and he begs.", "In your sleeve is a list of seven names, in your own handwriting.", "*Everyone who was here. No one is spared.", "You can read six. The first one is waiting at the shrine."], cards_open)

var after_lines: Callable
func _lines(l: Array, then: Callable) -> void:
	hud.lines = l; hud.lt = 0; mode = "lines"; hud.mode = "lines"; mt = 0; after_lines = then; _mouse()

func next_wave() -> void:
	if bot and wave > 0: print("BOT t=%03.0f cleared %d hp=%.0f taken=%.0f" % [run_t, wave, pl.hp, run_dmg])
	wave += 1; wave_t = 0; queue.clear(); engaged = true; spawn_t = .9; elite_due = wave in [5, 9, 10] or (wave > 11 and wave % 2 == 0)
	if gm != "story": _mode_wave(); return
	if wave >= 10 and wave <= 12: save.ck = {"wave": wave, "up": pl.up.duplicate(), "life": life_used}; _save()
	if wave == 1: _goto(0)
	if wave == 0: travel = true; engaged = false; music("battle"); hud.say("The Village Is Burning", "Run down the mountain")
	elif wave == 6: _fill({"goro": 1}); music("boss")
	elif wave >= 7 and wave <= 10:
		travel = true; engaged = false; sealed = -1; world.seal(0, false); music("lake")
		if wave == 7: hud.say("Leave the Shrine", "Follow the red gates down the mountain")
	elif wave == 11: _fill({"shion": 1}); music("shion")
	elif wave > 11 and (wave - 11) % 5 == 0: _fill({"goro" if (wave - 11) % 10 == 5 else "shion": 1}); music("boss")
	elif wave <= 5: _fill(WAVES[wave - 1]); hud.say(ORD[wave - 1] + " Wave", WAVE_SUB[wave - 1]); music("battle"); snd("wave", 1, -4)
	else:
		var q := wave - 10
		_fill({"brute": 1 + q / 3, "ninja": 4 + q / 2, "shield": 2 + q / 3, "ashigaru": 6 + q / 2, "spear": 3, "archer": 2 + q / 4}); hud.say("The Night Goes On", "Wave %d" % (wave - 1)); music("lake"); snd("wave", 1, -4)

func _mode_wave() -> void:
	var nm: String = MODES[MODES.map(func(m): return m.id).find(gm)].name
	if gm in STREAM: hud.say(nm, {"three": "Go", "onecut": "Don't get touched", "train": "Pause to leave"}[gm]); music("battle" if gm != "onecut" else "shion"); snd("wave", 1, -4); return
	if gm == "boss": _goto((wave - 1) % 2); _fill({["goro", "shion"][(wave - 1) % 2]: 1}); music(["boss", "shion"][(wave - 1) % 2]); return
	_goto([0, 2, 1][((wave - 1) / 5) % 3]); var k := (wave / 5) % 2
	if wave % 5 == 0: _fill({["shion", "goro"][k]: 1}); music(["shion", "boss"][k]); return
	var q := {"ashigaru": 6 + wave / 2}
	if wave > 1: q["spear"] = 2 + wave / 4
	if wave > 2: q["archer"] = 1 + wave / 5
	if wave > 3: q["ninja"] = 1 + wave / 2
	if wave > 5: q["shield"] = 1 + wave / 4
	if wave > 6: q["brute"] = wave / 7
	_fill(q); hud.say("Wave %d" % wave, ["The shrine", "Swallow Lake", "The burning village"][zone]); music(["battle", "lake", "battle"][zone]); snd("wave", 1, -4)

# modes where enemies keep coming until time or luck runs out
func _stream(dt: float) -> void:
	spawn_t -= dt; var want: int = {"three": 7 + int(run_t / 30), "onecut": mini(11, 4 + int(run_t / 12)), "train": 3}[gm] - (2 if touch and gm != "train" else 0)
	if spawn_t <= 0 and remaining() < want:
		spawn_t = .35; var pool := ["ashigaru", "ashigaru", "spear"]
		if gm == "train" or run_t > 15: pool.append_array(["ninja", "ashigaru"])
		if gm == "train" or run_t > 35: pool.append_array(["shield", "ninja", "archer"])
		if gm != "train" and run_t > 60 and randf() < .06: pool = ["brute"]
		_spawn(pool.pick_random())
	if gm == "train": pl.hp = minf(pl.max_hp, pl.hp + dt * 40); pl.gauge = minf(100, pl.gauge + dt * 12)
	if gm == "three" and run_t >= 180.0: time_up()

func time_up() -> void:
	pl.state = "cut"; pl.vel = Vector3.ZERO; pl.rig.play("chiburi", 1, .1); snd("ult1", .7); shake(.5); _over("Time", "")

func _fill(w: Dictionary) -> void:
	for k in w: for i in w[k]: queue.append(k)
	queue.shuffle()

func _travel() -> void:
	if engaged: return
	if zone == 2:
		if thought < RUN_THOUGHTS.size() and pl.position.z < RUN_THOUGHTS[thought][0]: hud.think(RUN_THOUGHTS[thought][1]); snd("parry", .32, -10); thought += 1
		if pl.position.distance_to(Mount.VIL) < 14.0: engaged = true; travel = false; wave_t = 0; spawn_t = .4; _fill({"ashigaru": 9, "spear": 2}); hud.say("The Burning Village", "Cut them down"); snd("wave"); shake(.3)
		return
	var c := Vector3(World.path_x(target_z()), 0, target_z()); var d: float = pl.position.distance_to(c)
	if thought < THOUGHTS.size() and pl.position.z > THOUGHTS[thought][0]: hud.think(THOUGHTS[thought][1]); thought += 1
	if pl.position.z > patrol_z and enemies.size() < 4 and target_z() - pl.position.z > 17.0:
		patrol_z = pl.position.z + 15.0
		for i in 3: var z: float = pl.position.z + 11.0 + i * 1.5; _spawn(["ashigaru", "ninja", "spear"][(i + int(z)) % 3], Vector3(World.path_x(z) + (i - 1) * 2.0, 0, z))
	if wave <= 9 and d < 7.0:
		engaged = true; sealed = wave - 7; world.seal(sealed, true); _fill(ROAD[sealed]); wave_t = 0; spawn_t = .5; hud.say(ROAD_NAME[sealed], "Ambush"); snd("wave"); shake(.4)
		for e in enemies: if not e.dead: e.position = clamp_pos(e.position)
	elif wave == 10 and d < 13.0:
		engaged = true; travel = false; zone = 1; _fill({"ninja": 7, "shield": 4, "spear": 4, "archer": 3, "brute": 1}); wave_t = 0; spawn_t = .9; hud.say("Swallow Lake", "Her students guard the ice"); snd("wave"); save.best = maxf(save.best, wave)

func level(big := false) -> float:
	if big: return {"boss": .7 + (wave - 1) * .16, "endless": .6 + (wave / 5 - 1) * .35}.get(gm, 1.0 + maxf(0, wave - 11) * .10)
	if gm != "story": return {"endless": 1.0 + (wave - 1) * .11, "three": 1.0 + run_t / 200.0}.get(gm, 1.0)
	return 1.0 + maxf(0, wave - 1) * .09 + maxf(0, wave - 6) * .10
func remaining() -> int:
	var c := queue.size()
	for e in enemies: if not e.dead: c += 1
	return c

func _spawn(k: String, at = null) -> void:
	var p := Vector3.ZERO; var ctr := arena(); var lim := 19.0 if sealed < 0 else 10.0; var big: bool = k in ["goro", "shion"]
	for t in 12:
		var a := randf() * TAU; var r := randf_range(7.5, 11.5) * (1.0 if sealed < 0 else .72)
		p = pl.position + Vector3(sin(a), 0, cos(a)) * r
		if Vector2(p.x - ctr.x, p.z - ctr.z).length() < lim: break
	p = clamp_pos(p)
	if at != null: p = at
	if big: p = ctr + Vector3(0, 0, -9 if pl.position.z > ctr.z - 2 and zone == 0 else 9)
	var e := Enemy.new(); add_child(e); e.setup(self, k, p, level(big)); enemies.append(e)
	if not big and (elite_due and k in ["ashigaru", "spear", "ninja", "shield"]) or ((wave > 6 or gm == "three") and not big and randf() < .05): elite_due = false; e.make_elite()
	if k == "ninja" or (k in ["ashigaru", "shield"] and at == null and randf() < .35): e.drop = true; e.position.y = randf_range(8, 11); e.rig.play("drop", 1, .001); snd("whoosh", 1.2, -12)
	else: fx.ring(p, 1.8 if not big else 5.0, Color(.8, .1, .25) if zone != 1 else Color(.2, .7, .9), .5); fx.dust(p, Vector3.ZERO, 4, Color(.3, .1, .3, .9) if zone != 1 else Color(.4, .75, .85, .9))
	if big:
		boss = e; hud.boss_lag = 1; e.enter("roar"); e._diss(0); e.rig.play("roar" if k == "goro" else "x_hit", 1.0 if k == "goro" else .35, .1); snd("growl" if k == "goro" else "slowmo", .6 if k == "goro" else .8, 3); shake(.7); cine = 1.9
		hud.say("Goro Iwakabe" if k == "goro" else "Shion of the Swallows", ("The first name on the list" if k == "goro" else "The second name on the list") if gm == "story" else ("Boss %d" % wave if gm == "boss" else "Wave %d" % wave))
		e.st = -.9; pl.state = "cut"; pl.vel = Vector3.ZERO; pl.rig.play("idle", 1, .2); var d: Vector3 = p - pl.position; yaw = atan2(-d.x, -d.z); pl.facing = yaw

func cards_open() -> void:
	mode = "cards"; hud.mode = "cards"; mt = 0; hud.ct = 0; hud.sel = 1; snd("card")
	var pool := []
	for c in CARDS:
		if pl.n(c.id) < c.max: pool.append(c)
	pool.shuffle(); hud.cards = []
	for c in pool:
		if hud.cards.size() == 3: break
		if c.rare and randf() > .35 + .2 * save.m_luck: continue
		hud.cards.append(c)
	_mouse()

func pick(i: int) -> void:
	if i >= hud.cards.size() or mt < .3: return
	var c: Dictionary = hud.cards[i]; pl.up[c.id] = pl.n(c.id) + 1
	if c.id == "step": pl.dash_max += 1; pl.dash_n = pl.dash_max
	snd("pick"); pl.hp = minf(pl.max_hp, pl.hp + 20); mode = "play"; hud.mode = "play"; mt = 0; _mouse(); pl.buf = ""; picks_left -= 1
	if picks_left > 0: cards_open()
	else: next_wave()

func player_died() -> void:
	snd("death"); shake(.9); gslow = 1.4; save.deaths += 1
	if bot: print("BOT died gm=%s wave=%d t=%.0f kills=%d best_combo=%d up=%s boss_hp=%s" % [gm, wave, run_t, kills, best_combo, pl.up, "%.2f" % (boss.hp / boss.max_hp) if boss else "-"])
	_over({"onecut": "One was enough", "endless": "The night goes on without you"}.get(gm, "The oath is not finished"), DEATH_ICE[int(save.deaths) % 3] if gm == "story" and wave >= 10 else DEATH[(int(save.deaths) - 1) % DEATH.size()])

func _over(title: String, line: String) -> void:
	_stats(); _bank(); mode = "dead"; mt = 0; hud.lt = 0; hud.dead_title = title; hud.lines = [line]; hud.mode = "dead"; music("title"); _mouse()
	if earned > 0: hud.stats.append("+%d ink" % earned)
	if hud.record: snd("buy")

func place(w := -1) -> String:
	if w < 0: w = wave
	if gm != "story":
		var m: Dictionary = MODES[MODES.map(func(x): return x.id).find(gm)]
		return m.name if gm == "train" else "%s: %d %s" % [m.name, score(), m.unit]
	if w <= 0: return "Fell in the burning village"
	if w <= 5: return "Fell at the shrine, wave %d" % maxi(w, 1)
	if w == 6: return "Fell to Goro at the shrine"
	if w <= 9: return "Fell on the road, ambush %d of 3" % (w - 6)
	if w == 10: return "Fell at Swallow Lake"
	if w == 11: return "Fell to Shion at Swallow Lake"
	return "Fell deep in the night, wave %d" % (w - 1)
func _stats() -> void:
	hud.stats = [place(), "%d slain in %d:%02d" % [kills, int(run_t) / 60, int(run_t) % 60], "Longest combo: %d hits" % best_combo]

func boss_phase(e) -> void: hud.pop("THE GATE BURNS" if e.kind == "goro" else "THE SWALLOW WAKES"); shake(.8); snd("growl" if e.kind == "goro" else "thunder", .5 if e.kind == "goro" else 1.0, 4); fxv.ab = 1.0; fx.light(e.chest(), Color(1, .4, .2) if e.kind == "goro" else Color(.3, .8, 1), 6); fx.ring(e.position, 9, Color(1, .3, .1), .6); hit_stop(.12); fxv.invert = .8; if pl.position.distance_to(e.position) < 5: pl.vel = (pl.position - e.position).normalized() * 16
func boss_died(e) -> void:
	kills += 1; snd("ult1"); snd("thunder", .7); hit_stop(.25); gslow = 2.4; fxv.invert = 1.0; shake(1.0); fx.burst(e.chest(), 7, Color(1, .4, .2), .4); fx.shards(e.chest(), Vector3.UP, 40, Color(.9, .1, .2), 11)
	for o in enemies.duplicate(): if o != e and not o.dead: o._die(Vector3.UP, 2)
	if bot: print("BOT beat " + e.kind + " t=%.0f hp=%.0f dmg_taken=%.0f combo=%d up=%s" % [run_t, pl.hp, run_dmg, best_combo, pl.up])
	pl.state = "cut"; mode = "bossend"; mt = 0; music("title")
	last_boss = e.kind; save.ink += 60 if gm == "story" else 30; lock = null
	if gm != "story": pl.hp = minf(pl.max_hp, pl.hp + 45); _save(); return
	if e.kind == "goro": save.slam = true; has_slam = true
	else: save.swallow = true; has_swallow = true
	pl.hp = minf(pl.max_hp, pl.hp + 40); save.best = maxf(save.best, wave); _save()

# ---------- combat ----------
func nearest(p: Vector3, r: float):
	var b = null; var bd := r
	for e in enemies:
		if e.dead or e.hidden_: continue
		var d: float = e.position.distance_to(p) - e.rad
		if d < bd: bd = d; b = e
	return b

func hit_arc(p: Vector3, f: Vector3, r: float, arc: float, dmg: float, kb: float, launch: float, big: bool) -> int:
	var c := 0
	for e in enemies.duplicate():
		if e.dead or e.untouch(): continue
		var d: Vector3 = e.position - p; d.y = 0; var l := d.length()
		if l - e.rad > r or (l > .7 + e.rad and rad_to_deg(f.angle_to(d)) > arc): continue
		_hit(e, dmg * pl.dmg_mult(), d / l if l > .01 else f, kb, launch, big); c += 1
	if c > 0: hit_stop(.055 if not big else .1); shake(.16 if not big else .34); fxv.ab = maxf(fxv.ab, .25 if not big else .7); snd("hit%d" % (randi() % 3), randf_range(.92, 1.08)); if big: snd("big", 1, -3); fovk = 3.0 if big else 1.0
	return c

func _hit(e, dmg: float, dir: Vector3, kb: float, launch: float, big: bool, count := true) -> void:
	if pl.n("exec") and e.hp < e.max_hp * .34: dmg *= 1.0 + .6 * pl.n("exec")
	if gm == "onecut": dmg = 9999.0
	dmg *= randf_range(.92, 1.1); var crit := randf() < .1
	if crit: dmg *= 1.75
	var c: Vector3 = e.chest()
	fx.burst(c - dir * .3 + Vector3(randf_range(-.2, .2), randf_range(-.2, .3), 0), 1.7 if not big else 2.8, Color(1, .35, .25), .13); fx.shards(c, dir + Vector3.UP * .5, 5 if not big else 10, Color(.92, .08, .2), 7)
	if pl.n("ember"): e.burn = 3.0
	if pl.n("frost"): e.frost = 1.4 + .8 * pl.n("frost")
	fx.light(c - dir * .6 + Vector3(0, .4, 0), pl.blade_col().lerp(Color(1, .8, .6), .4), 2.6 if not big else 5.0)
	e.damage(dmg, dir, kb, launch, big or crit, Color(1, .8, .25) if crit else Color(1, .96, .9))
	if count:
		combo += 1; combo_t = 2.6; hud.combo_pop = 1; best_combo = maxi(best_combo, combo); pl.hits_total += 1
		pl.gauge = minf(100, pl.gauge + 1.7 * (1.0 + .35 * pl.n("rage")))
		if pl.n("thunder") and pl.hits_total % 8 == 0: _thunder(e)

func air_target(p: Vector3):
	for e in enemies: if not e.dead and e.state == "air" and e.position.distance_to(p) < 5.0: return e
	return null
func air_cut(p: Vector3, r: float, dmg: float) -> void:
	var c := 0
	for e in enemies.duplicate():
		if e.dead or e.untouch() or e.position.y < .3 or Vector2(e.position.x - p.x, e.position.z - p.z).length() > r + e.rad: continue
		var d: Vector3 = (e.position - p) * Vector3(1, 0, 1); e.juggle = .55; _hit(e, dmg * pl.dmg_mult(), d.normalized(), .4, 0, false); c += 1
	if c: hit_stop(.05); shake(.14); snd("hit%d" % (randi() % 3), 1.1)
func parry_fx(p: Vector3) -> void:
	snd("parry", randf_range(1.0, 1.1)); fx.burst(p, 3.4, Color(1, .85, .4), .2); fx.shards(p, Vector3.UP, 16, Color(1, .8, .35), 10); fx.light(p, Color(1, .85, .5), 7); hit_stop(.13); shake(.35); slow = maxf(slow, .45); fxv.ab = 1.0; fxv.invert = .35; fovk = -5; hud.pop("PARRY")
	for a in arrows: if a.n.position.distance_to(pl.position) < 2.2 and not a.has("mine"): _reflect(a)
func _reflect(a: Dictionary) -> void:
	var t = nearest(pl.position, 30.0); a["mine"] = true; a.t = 0.0; a.v = ((t.chest() - a.n.position).normalized() if t else -a.v.normalized()) * 34.0; a.n.look_at(a.n.position + a.v)

func _thunder(e) -> void:
	snd("thunder", randf_range(.95, 1.1)); var at: Vector3 = e.position; var done := []
	for i in 2 + pl.n("thunder"):
		var b = null; var bd := 7.0
		for o in enemies:
			if o.dead or o in done: continue
			var d: float = o.position.distance_to(at)
			if d < bd: bd = d; b = o
		if b == null: break
		_bolt(at + Vector3(0, 9 if i == 0 else 1.2, 0), b.chest()); done.append(b); at = b.position
		fx.burst(b.chest(), 2.6, Color(.5, .8, 1), .18); _hit(b, 22.0 * pl.dmg_mult(), Vector3.UP, .1, 0, false, false)

func _bolt(a: Vector3, b: Vector3) -> void:
	var im := ImmediateMesh.new(); var n := MeshInstance3D.new(); n.mesh = im; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.4, 2.0, 3.0); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; n.material_override = m; fx.add_child(n)
	var s := (b - a).cross(cam.global_position - a).normalized(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 10:
		var f := i / 9.0; var p := a.lerp(b, f) + (s * randf_range(-.4, .4) + Vector3.UP * randf_range(-.2, .2)) * (0.0 if i in [0, 9] else 1.0)
		im.surface_add_vertex(p - s * .06); im.surface_add_vertex(p + s * .06)
	im.surface_end(); fx.live.append({"n": n, "m": m, "t": 0.0, "life": .18, "vel": Vector3.ZERO, "k": "ghost", "a": 1.0})

func crescent(p: Vector3, f: float, dmg: float) -> void:
	var d: Dictionary = fx.slash(p + Vector3(0, 1.1, 0), f, .1, 2.0, Color(1, .15, .3), false, .75)
	d.vel = Vector3(-sin(f), 0, -cos(f)) * 19; crescs.append({"d": d, "dmg": dmg, "hit": []}); d.m.shader = load("res://shaders/slash.gdshader"); d["hold"] = true

func after_cut(p: Vector3, dmg: float) -> void:
	bolts.append({"t": .28, "p": p, "dmg": dmg})

func quake(p: Vector3, r: float, dmg: float, mine: bool) -> void:
	fx.ring(p, r * 1.15, Color(1, .75, .3) if mine or dmg > 0 else Color(1, .35, .2), .5); fx.ring(p, r * .7, Color(1, 1, 1), .3); fx.shards(p + Vector3(0, .2, 0), Vector3.UP, 16, Color(.35, .28, .45), 9); shake(.55); snd("quake", randf_range(.9, 1.1)); fx.dust(p, Vector3.ZERO, 12); fx.light(p + Vector3(0, 1, 0), Color(1, .6, .3), 5); fxv.ab = maxf(fxv.ab, .6)
	if dmg > 0:
		hit_stop(.08)
		for e in enemies.duplicate():
			var d: Vector3 = e.position - p; d.y = 0
			if not e.dead and not e.untouch() and d.length() - e.rad < r: _hit(e, dmg * pl.dmg_mult(), d.normalized(), 6, 8.5, true)

func boss_wave(p: Vector3, dmg: float) -> void:
	fx.warn(p, 1, .01); waves_.append({"p": p, "r": 3.0, "dmg": dmg, "hit": false}); fx.ring(p, 19, Color(1, .4, .15), 1.7)

func arrow(from: Vector3, to: Vector3, dmg: float, sp := 19.0, col := Color(2.2, 1.0, .4), _who = null) -> void:
	var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.045, .045, 1.0); n.mesh = b; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col; n.material_override = m; add_child(n)
	n.position = from; n.look_at(to); arrows.append({"n": n, "v": (to - from).normalized() * sp, "t": 0.0, "dmg": dmg}); snd("arrow", 1, -6)

func take_token(e) -> bool:
	tokens = tokens.filter(func(x): return is_instance_valid(x) and not x.dead and x.token)
	if e.kind == "archer":
		var c := 0
		for t in tokens: if t.kind == "archer": c += 1
		if c >= 2: return false
	elif tokens.size() >= ({"onecut": 2 + int(run_t / 30), "three": 4, "train": 1}.get(gm, 2 + wave / 2)): return false
	e.token = true; tokens.append(e); return true
func give_token(e) -> void: e.token = false; tokens.erase(e)

func killed(e) -> void:
	kills += 1; snd("kill", randf_range(.9, 1.1), -3); pl.gauge = minf(100, pl.gauge + e.D.pts * .5 * (1.0 + .35 * pl.n("rage")))
	if pl.n("blood"): pl.hp = minf(pl.max_hp, pl.hp + 2 * pl.n("blood"))
	fx.shards(e.chest(), Vector3.UP, 14, Color(.85, .06, .16), 8)
	if e.elite: kills += 9; hud.pop("ELITE SLAIN"); pl.hp = minf(pl.max_hp, pl.hp + 15)
	if lock == e: lock = nearest(pl.position, 12.0)
	if remaining() == 0 and mode == "play" and engaged and pl.state != "dead": gslow = .9; fxv.lines = 1; hit_stop(.14); pl.last_kill()

func exec_start() -> void: slow = maxf(slow, .3); fovk = -12; fxv.ab = .6; shake(.1)
func exec_hit(e, d: Vector3, kb: float) -> void:
	fx.light(e.chest(), Color(1, .4, .3), 7); fx.shards(e.chest(), d + Vector3.UP, 22, Color(.9, .06, .16), 10); shake(.5); fxv.invert = .5; fxv.lines = .8; fovk = 6; hit_stop(.12); snd("big", .9); hud.pop("EXECUTION")
	pl.hp = minf(pl.max_hp, pl.hp + 4); _hit(e, 999.0, d, kb, 0, true)

func start_ult() -> void: snd("ult0"); slow = 1.6; hud.kflash = 99; fovk = -14; fxv.slow = 1; hud.cutin = 0.0
func ult_hit() -> void:
	snd("ult1"); snd("thunder", .8, -4); fxv.ab = 1.0; fx.light(pl.position + Vector3(0, 2, 0), Color(1, .2, .3), 9); hud.kflash = 0; fxv.invert = 1; shake(.8); hit_stop(.16); fxv.lines = 1; fovk = 12
	for i in 9:
		var a := randf() * TAU; var r := randf_range(1, 5)
		fx.slash(pl.position + Vector3(sin(a) * r, randf_range(.7, 2), cos(a) * r), randf() * TAU, randf_range(-1.4, 1.4), randf_range(3, 5.5), Color(1, .08, .2), i % 2 == 0, randf_range(.25, .5), randf_range(-.4, .4))
	for k in (2 if pl.n("storm") else 1):
		for e in enemies.duplicate():
			if not e.dead and not e.untouch() and e.position.distance_to(pl.position) < 9.5: _hit(e, 105.0 * pl.dmg_mult(), (e.position - pl.position).normalized(), 8, 7, true, k == 0)

func flash_step() -> void: slow = 1.15; snd("slowmo"); hud.pop("FLASH STEP"); fxv.slow = 1; fovk = 6
func hit_stop(t: float) -> void: hs = maxf(hs, t)
func shake(a: float) -> void: trauma = minf(1, trauma + a)
func toast(s: String) -> void: hud.pop(s)
func hurt_fx(d: float) -> void: fxv.hurt = .8; shake(.4); hit_stop(.07); snd("hurt"); combo = 0
func rank() -> Array:
	for r in [[60, "S", Color("ffd34d")], [40, "A", Color("ff5a3c")], [25, "B", Color("ff7ab0")], [12, "C", Color("9fc4ff")]]: if combo >= r[0]: return [r[1], r[2]]
	return ["D", Color("c9bfd2")]

# ---------- audio ----------
func snd(k: String, pitch_ := 1.0, db := 0.0) -> void:
	if not sfx.has(k) or noshow: return
	var v: AudioStreamPlayer = voices[vi]; vi = (vi + 1) % voices.size(); v.stream = sfx[k]; v.pitch_scale = pitch_; v.volume_db = db; v.play()
func music(k: String) -> void:
	if mus_now == k or noshow: return
	mus_now = k
	if mus.has(k): mus[k].play()

# ---------- input ----------
func act(a: String) -> void:
	match a:
		"go":
			match mode:
				"title":
					if mt < .5: return
					snd("pick")
					if save.runs == 0: start_mode(0)
					else: act("modes")
				"dead": if mt > .7: snd("pick"); restart()
				"mount": if mt > .6: mount_go()
				"win": if mt > .6: pl.state = "free"; after_boss = true; cards_open()
				"lines":
					if mt < .25: return
					if hud.lt < hud.lines.size() * 1.15: hud.lt = 99.0; mt = 0
					else: after_lines.call()
		"modes": if mt > .3 and mode in ["title", "dead"]: ret_mode = mode; mode = "modes"; hud.mode = "modes"; hud.sel = 0; mt = 0; snd("card"); _mouse()
		"fresh": if mt > .3: start_mode(0, true)
		"road": if save.slam and mt > .4: gm = "story"; snd("pick"); start_run(6)
		"shrine": if mt > .3: ret_mode = mode; mode = "shrine"; hud.mode = "shrine"; hud.sel = 0; mt = 0; snd("card"); _mouse()
		"back": if mode in ["shrine", "modes"]: mode = ret_mode; hud.mode = ret_mode; mt = 1.0; _save(); _mouse()
		"title": to_title()
		"install": JavaScriptBridge.eval("window.t7nInstall && window.t7nInstall()")
		_:
			if a.begins_with("buy"): _buy(int(a.substr(3)))
			elif a.begins_with("mode") and mt > .25: start_mode(int(a.substr(4)))

func _buy(i: int) -> void:
	hud.sel = i; var m: Dictionary = META[i]; var l := int(save[m.id]); var c: int = m.cost * (l + 1)
	if l >= m.max or save.ink < c: snd("clang", 1.0, -8); return
	save.ink -= c; save[m.id] = l + 1; snd("buy"); _save()

func _tap(p: Vector2) -> void:
	for b in hud.btns: if b.rect.has_point(p): act(b.act); return
	if mode == "cards": for i in hud.rects.size(): if hud.rects[i].has_point(p): pick(i); return
	if mode in ["title", "dead", "win", "lines", "mount"]: act("go")

func _touch(ev: InputEvent) -> void:
	var p: Vector2 = ev.position if ev is InputEventScreenTouch or ev is InputEventScreenDrag else Vector2.ZERO
	if ev is InputEventScreenTouch:
		if not ev.pressed:
			if ev.index == stick_id: stick_id = -1; stick_v = Vector2.ZERO
			if ev.index == look_id: look_id = -1
			return
		if mode == "pause": return
		if mode != "play": _tap(p); return
		for b in hud.pad_btns:
			if p.distance_to(b.c) < b.r * 1.12:
				b["t"] = 0.0
				if b.a == "pause": _pause(true)
				else: pl.press(b.a)
				return
		if p.x < hud.size.x * .42 and stick_id < 0: stick_id = ev.index; stick_o = p; stick_v = Vector2.ZERO
		elif look_id < 0: look_id = ev.index
	elif ev is InputEventScreenDrag and mode == "play":
		if ev.index == stick_id: stick_v = ((p - stick_o) / 62.0).limit_length(1.0)
		elif ev.index == look_id: yaw -= ev.relative.x * .0062 * save.sens; pitch = clampf(pitch - ev.relative.y * .004 * save.sens, -.95, .35)

func _input(ev: InputEvent) -> void:
	if bot: return
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		if not touch: touch = true; Input.emulate_mouse_from_touch = mode == "pause"
		_touch(ev); return
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > .4): pad = true; touch = false
	elif ev is InputEventKey or (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION): pad = false; touch = false
	if ev is InputEventMouseMotion:
		if mode == "play": yaw -= ev.relative.x * .0026 * save.sens; pitch = clampf(pitch - ev.relative.y * .0022 * save.sens, -.95, .35)
		elif mode == "cards":
			for i in hud.rects.size(): if hud.rects[i].has_point(hud.get_local_mouse_position()): hud.sel = i
		elif mode in ["shrine", "modes"]:
			for i in hud.btns.size(): if hud.btns[i].rect.has_point(hud.get_local_mouse_position()) and i < META.size(): hud.sel = i
		return
	if ev.is_action_pressed("pause"):
		match mode:
			"play": _pause(true)
			"pause": _pause(false); get_viewport().set_input_as_handled()
			"win", "dead": if mt > .5: to_title()
			"shrine", "modes": act("back")
			"mount", "lines": act("go")
			"title": if mt > .5 and not OS.has_feature("web"): _save(); get_tree().quit()
		return
	if mode == "pause": return
	if mode == "play":
		for a in ["light", "heavy", "dodge", "ult", "slam", "parry"]: if ev.is_action_pressed(a) and not ev.is_echo(): pl.press(a)
		if ev.is_action_pressed("lock"): lock = null if lock else nearest(pl.position, 16.0)
		return
	if ev is InputEventMouseButton:
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _tap(hud.get_local_mouse_position())
		return
	var go: bool = ev.is_action_pressed("light") or ev.is_action_pressed("dodge") or (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ENTER, KEY_KP_ENTER])
	if mode == "cards":
		if ev is InputEventKey and ev.pressed and ev.keycode in [KEY_1, KEY_2, KEY_3]: pick(ev.keycode - KEY_1)
		elif ev.is_action_pressed("left"): hud.sel = posmod(hud.sel - 1, hud.cards.size())
		elif ev.is_action_pressed("right"): hud.sel = posmod(hud.sel + 1, hud.cards.size())
		elif go: pick(hud.sel)
	elif mode in ["shrine", "modes"]:
		if ev.is_action_pressed("up") or ev.is_action_pressed("left"): hud.sel = posmod(hud.sel - 1, META.size())
		elif ev.is_action_pressed("down") or ev.is_action_pressed("right"): hud.sel = posmod(hud.sel + 1, META.size())
		elif go: act(("buy%d" if mode == "shrine" else "mode%d") % hud.sel)
	elif go: act("go")
	elif ev.is_action_pressed("ult") and mode in ["title", "dead"]: act("shrine")
	elif ev.is_action_pressed("slam") and mode in ["title", "dead"]: act("road")
	elif ev.is_action_pressed("lock") and mode in ["title", "dead"]: act("modes")

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play" and not bot: _pause(true)

# The browser frees the mouse on Esc without telling the game, and phones differ a lot in speed.
var had_mouse := false; var slow_t := 0.0; var phone_lv := 0
func _web(dt: float) -> void:
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if had_mouse and not held and mode == "play" and not touch: _pause(true)
	had_mouse = held and mode == "play"
	if not touch or mode != "play" or mt < 3.0 or phone_lv >= 3: return
	slow_t = maxf(0, slow_t + (dt if dt > .029 else -dt * 1.5))
	if slow_t > 2.0:
		slow_t = 0; phone_lv += 1; get_viewport().scaling_3d_scale = [.7, .58, .5, .42][phone_lv]
		if phone_lv == 2: world.quality(false, true)

# ---------- loop ----------
func _process(rdt: float) -> void:
	var dt := minf(rdt, .05); mt += dt
	hud.fade = move_toward(hud.fade, 0, dt * 2.2); hud.tick(dt)
	if OS.has_feature("web"): _web(rdt)
	if not touch and not bot and mode == "play" and save.gfx and mt > 3.0 and DisplayServer.get_name() != "headless": # step down once if the computer can't keep up
		slow_t = maxf(0, slow_t + (rdt if rdt > .03 else -rdt * 2.0))
		if slow_t > 4.0: slow_t = 0; save.gfx = false; _apply_settings(); toast("FASTER GRAPHICS")
	for k in mus: mus[k].volume_db = move_toward(mus[k].volume_db, linear_to_db(maxf(.0001, save.music)) - 5 if k == mus_now else -60.0, dt * (45 if k != mus_now else 90)); if k != mus_now and mus[k].volume_db <= -59 and mus[k].playing: mus[k].stop()
	if mode in ["pause", "cards", "lines", "shrine", "modes"]:
		if mode == "lines" and bot: _botlog(dt)
		if mode == "cards" and bot and mt > .4: pick(randi() % hud.cards.size())
		_screen(dt); return
	var gdt := dt
	hs -= dt
	if hs > 0: gdt *= .03
	gslow -= dt
	if gslow > 0: gdt *= .28
	slow -= gdt
	var edt := gdt * (.13 if slow > 0 else 1.0)
	fxv.slow = move_toward(fxv.slow, 1.0 if slow > 0 else 0.0, dt * 5)
	var mv := Vector3.ZERO
	if mode == "play" and not bot:
		var v := Input.get_vector("left", "right", "up", "down")
		if stick_id >= 0: v = stick_v
		mv = Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)
		var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if rs.length() > .15: yaw -= rs.x * 3.2 * dt * save.sens; pitch = clampf(pitch - rs.y * 2.0 * dt * save.sens, -.95, .35)
	if cine > 0:
		cine -= dt
		if cine <= 0 and pl.state == "cut" and mode == "play": pl.state = "free"; pl.st = 0
	if lock and (not is_instance_valid(lock) or lock.dead or lock.position.distance_to(pl.position) > 22): lock = null
	pl.tick(gdt, mv)
	for e in enemies.duplicate(): if is_instance_valid(e): e.tick(edt)
	if zone == 2 and mode != "dead" and (travel or mode == "mount"): pl.position.y = Mount.floor_y(pl.position) if mode == "play" else Mount.TOP + .16 - .16 * smoothstep(10.0, 11.0, mt)
	if mode == "mount": _mount()
	_separate(); _projectiles(gdt, edt); fx.tick(gdt, edt); world.tick(dt, pl.position)
	if mode == "play":
		run_t += gdt; wave_t += gdt; combo_t -= gdt
		if combo_t <= 0: combo = 0
		if travel: _travel()
		if gm in STREAM: _stream(edt)
		elif not queue.is_empty():
			spawn_t -= edt
			if spawn_t <= 0 and enemies.size() < (7 + wave if wave < 6 else 10) - (3 if touch else 0): spawn_t = .32; _spawn(queue.pop_back())
		elif engaged and boss == null and remaining() == 0 and pl.state != "dead" and gslow <= 0 and enemies.is_empty():
			if gm == "story" and wave == 0: after_village()
			else: cards_open()
		elif boss and boss.kind == "goro" and boss.phase2 and not boss.dead and wave_t > 1 and enemies.size() < 3 and randf() < edt * .12: _spawn("ashigaru")
	elif mode == "bossend" and mt > 3.0:
		if boss: boss.dead = true; boss.enter("dead"); boss = null
		if gm != "story": pl.state = "free"; cards_open(); return
		if last_boss == "goro": _lines(["His memory opens inside you.", "He is leaning on the shrine gate with all his weight.", "People are begging on the other side of it.", "He is weeping. He does not let go.", "*He was not keeping them in. He was keeping something from getting out."], _win)
		else: _lines(["Her memory opens inside you.", "She was the fastest of them all, and she is running.", "Not from an army. There is no army.", "She looks back once, at a boy standing alone in the snow.", "*He is holding your sword."], _win)
	elif mode == "dead" and bot and mt > 1.0: get_tree().quit()
	key_light.visible = mode == "title"
	_camera(dt); _screen(dt)
	if bot: _botlog(dt)

func _win() -> void:
	_stats(); hud.stats[0] = "Goro is defeated" if last_boss == "goro" else "Shion is defeated"; mode = "win"; hud.mode = "win"; mt = 0; _mouse()

func _separate() -> void:
	for i in enemies.size():
		var a = enemies[i]
		if a.dead or a.state == "air": continue
		for j in range(i + 1, enemies.size()):
			var b = enemies[j]
			if b.dead or b.state == "air": continue
			_push(a, b, a.rad + b.rad + .15, .5 if a.heavy() == b.heavy() else (0.1 if a.heavy() else .9))
		if pl.state != "dash" and not (a.state == "strike" and a.move == "slam"): _push(a, pl, a.rad + .4, .3 if not a.heavy() else 0.0)
func _push(a, b, r: float, ka: float) -> void:
	var d: Vector3 = b.position - a.position; d.y = 0; var l := d.length()
	if l < r and l > .001: var o := d / l * (r - l); a.position -= o * ka; b.position += o * (1.0 - ka)

func _projectiles(gdt: float, edt: float) -> void:
	for i in range(arrows.size() - 1, -1, -1):
		var a: Dictionary = arrows[i]; a.t += edt; a.n.position += a.v * edt
		var q: Vector3 = a.n.position - (pl.position + Vector3(0, 1, 0)); var gone: bool = a.t > 2.0
		if a.has("mine"):
			for e in enemies.duplicate(): if not e.dead and not e.untouch() and e.chest().distance_to(a.n.position) < 1.0 + e.rad: _hit(e, 45.0 * pl.dmg_mult(), a.v.normalized(), 6, 0, true); hit_stop(.06); gone = true; break
		elif absf(q.y) < 1.1 and Vector2(q.x, q.z).length() < .5:
			if pl.state == "dash": pl.dodged()
			elif pl.hurt(a.dmg, a.n.position - a.v, 4): gone = true
		if gone: a.n.queue_free(); arrows.remove_at(i)
	for i in range(waves_.size() - 1, -1, -1):
		var w: Dictionary = waves_[i]; w.r += edt * 11.5
		if not w.hit and absf(pl.position.distance_to(w.p) - w.r) < .5: w.hit = true; pl.hurt(w.dmg, w.p, 8)
		if w.r > 20: waves_.remove_at(i)
	for i in range(crescs.size() - 1, -1, -1):
		var c: Dictionary = crescs[i]
		if not (c.d in fx.live): crescs.remove_at(i); continue
		for e in enemies.duplicate():
			if e.dead or e in c.hit: continue
			var d: Vector3 = e.position - c.d.n.position; d.y = 0
			if d.length() < 2.0 + e.rad: c.hit.append(e); _hit(e, c.dmg * pl.dmg_mult(), c.d.vel.normalized(), 4, 0, false)
	for i in range(bolts.size() - 1, -1, -1):
		var b: Dictionary = bolts[i]; b.t -= gdt
		if b.t <= 0: bolts.remove_at(i); fx.slash(b.p + Vector3(0, 1, 0), randf() * TAU, .2, 2.8, Color(.7, .1, 1), false, .3); fx.slash(b.p + Vector3(0, 1, 0), randf() * TAU, -.3, 2.8, Color(1, .1, .5), true, .3); hit_arc(b.p, Vector3.FORWARD, 2.8, 181, b.dmg, 3, 0, false)

func _camera(dt: float) -> void:
	if mode == "title":
		var a := sin(mt * .16) * .22
		cam.fov = 40; cam.position = pl.position + Vector3(sin(a) * 3.9 - 1.25, 1.25 + sin(mt * .2) * .06, cos(a) * 3.9); cam.look_at(pl.position + Vector3(-1.2, 1.52, 0)); return
	if mode == "mount" and mt < 10.0: _mount_cam(); return
	if bot:
		if zone == 2 and travel: var q: Vector3 = goal_point(pl.position) - pl.position; yaw = lerp_angle(yaw, atan2(-q.x, -q.z), 1 - exp(-dt * 3))
		var t = nearest(pl.position, 60)
		if t: var d: Vector3 = t.position - pl.position; yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1 - exp(-dt * 2)); 
	var tgt: Vector3 = pl.position + Vector3(0, 1.45, 0); var dist := 4.9; var sh := .45
	if zone == 1 and boss == null: dist = 5.3
	if touch: dist += .4
	if lock and mode == "play": var ld: Vector3 = lock.position - pl.position; yaw = lerp_angle(yaw, atan2(-ld.x, -ld.z), 1 - exp(-dt * 7)); dist += .6; sh = .9
	if boss and not boss.dead: dist = 6.6; tgt.y += .45; sh = 1.5
	if pl.state == "ult": dist = 3.3
	if pl.state == "exec": dist = 3.7
	if mode == "bossend" and boss: tgt = boss.position + Vector3(0, 1.8, 0); dist = 5.5
	if cam_p == Vector3.ZERO: cam_p = tgt
	shoulder = lerpf(shoulder, sh, 1 - exp(-dt * 3))
	cam_p = cam_p.lerp(tgt, 1.0 - exp(-dt * 11))
	var B := Basis.from_euler(Vector3(pitch, yaw, 0))
	trauma = maxf(0, trauma - dt * 1.7); var s := trauma * trauma; var T := Time.get_ticks_msec() * .001
	var n := Vector3(sin(T * 71) + sin(T * 113), sin(T * 83) + sin(T * 97), 0) * .5 * s
	var p := cam_p + B * Vector3(shoulder, .1, dist)
	if zone == 2 and travel: p.y = maxf(p.y, Mount.floor_y(p) + 1.9); for k in 3: var q := p.lerp(cam_p, .25 + k * .2); p.y += maxf(0, Mount.floor_y(q) + .7 - q.y)
	elif not travel and sealed < 0: var q := _in_circle(p, arena(), 24.0 if zone != 2 else 20.0); p.x = q.x; p.z = q.z
	elif absf(p.z - World.path_x(0)) > 24.0 and p.z < 183.0: p.x = clampf(p.x, World.path_x(p.z) - (2.7 if sealed < 0 else 9.6), World.path_x(p.z) + (2.7 if sealed < 0 else 9.6))
	p.y = maxf(p.y, .35)
	cam.position = p + B * (n * .28); cam.basis = Basis.looking_at(cam_p + B * Vector3(shoulder, .1, 0) - p) * Basis.from_euler(Vector3(n.y * .03, n.x * .03, n.x * .05))
	if mode == "mount": cam.global_transform = fromcam.interpolate_with(cam.global_transform, smoothstep(10.0, 11.7, mt))
	if cine > 0 and boss: # boss entrance
		var f: Vector3 = boss.fwd(); var k: float = 1.0 - cine / 1.9; var sc: float = boss.D.scale; var sd := f.cross(Vector3.UP)
		cam.position = boss.position + f * lerpf(3.0, 2.2, k) * sc + sd * lerpf(1.3, .7, k) * sc + Vector3(0, lerpf(.7, 1.35, k) * sc, 0); cam.look_at(boss.position + Vector3(0, 1.42 * sc, 0) + sd * -.35 * sc)
	fovk = lerpf(fovk, 0, 1 - exp(-dt * 7)); cam.fov = 64 + fovk + clampf(pl.vel.length() - 7, 0, 12) * .7

func _mount_cam() -> void:
	var o: Vector3 = pl.position; var k: float
	if mt < 4.2: k = smoothstep(-1.0, 5.5, mt); cam.fov = 42; cam.position = o + Vector3(lerpf(3.6, 2.2, k), lerpf(1.5, .9, k), lerpf(-6.2, -4.2, k)); cam.look_at(o + Vector3(-.5, .95, 0))
	elif mt < 7.0: k = (mt - 4.2) / 2.8; cam.fov = 30; cam.position = o + Vector3(lerpf(-.95, -.7, k), .82, lerpf(-2.3, -1.9, k)); cam.look_at(o + Vector3(.1, .72, 0))
	else: k = smoothstep(7.0, 10.2, mt); cam.fov = lerpf(46, 34, k); cam.position = o + Vector3(lerpf(.55, 1.1, k), lerpf(1.0, 2.7, k), lerpf(1.9, 3.4, k)); cam.look_at(o + Vector3(lerpf(.2, .4, k), lerpf(.5, -2.6, k), -14))

func _screen(dt: float) -> void:
	fxv.lines = move_toward(fxv.lines, .55 if pl.state == "dash" and mode == "play" else 0.0, dt * 2.6); fxv.invert = move_toward(fxv.invert, 0, dt * 7); fxv.hurt = move_toward(fxv.hurt, 0, dt * 2)
	fxv.ab = move_toward(fxv.ab, 0, dt * 5); fxv.cool = world.cool
	fxv.gray = move_toward(fxv.gray, .85 if mode == "dead" else 0.0, dt * 2); fxv.low = 1.0 if mode == "play" and pl.hp < 28 else 0.0
	for k in fxv: screen.set_shader_parameter(k, fxv[k])

func _botlog(dt: float) -> void:
	log_t += dt
	if not noshow: # capture runs only: skip drawing until just before a screenshot (needs --fixed-fps; no GPU particles)
		var near := false
		for t in shots: if t - log_t < .2: near = true
		RenderingServer.render_loop_enabled = near or shot_busy > 0
	for t in shots.keys():
		if log_t >= t: shots.erase(t); _shot(t)
	if shots.is_empty() and shot_busy == 0 and not noshow: get_tree().quit()
	if log_t > 1500: print("BOT timeout wave=", wave, " left=", remaining()); get_tree().quit()
	if mode == "lines" or mode == "win":
		if "--endless" in OS.get_cmdline_user_args():
			if mode == "lines": after_lines.call(); return
			pl.state = "free"; cards_open()
		else: print("BOT win"); get_tree().quit()

var shot_busy := 0
func _shot(t: float) -> void:
	shot_busy += 1
	await RenderingServer.frame_post_draw
	if OS.get_environment("SHOT") != "": print("DRAW ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k tris")
	get_viewport().get_texture().get_image().save_png("/tmp/shot_%s%05.2f.png" % [OS.get_environment("SHOT"), t]); shot_busy -= 1

# only the frames that are saved get drawn (needs --fixed-fps; remove if GPU particles are added)
func _snap(nm: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png("/tmp/ui_%s.png" % nm)

# captures every menu once, for checking the layout
func _screens() -> void:
	RenderingServer.render_loop_enabled = false
	var snap := _snap
	var wait := func(s): await get_tree().create_timer(s).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	to_title(); hud.fade = 0; await wait.call(1.2); await snap.call("title")
	hud.poster = true; await snap.call("poster"); hud.poster = false
	after_village(); hud.lt = 9; await snap.call("intro")
	save.runs = 1; save.ck = {"wave": 11, "up": {"edge": 2}, "life": false}; save.b_three = 84; mt = 1; mode = "title"; act("modes"); hud.sel = 2; await snap.call("modes"); gm = "story"
	start_run(0); pl.up = {"edge": 1}; cards_open(); hud.cards = [CARDS[0], CARDS[5], CARDS[13]]; hud.ct = 2; hud.fade = 0; await snap.call("cards")
	mode = "play"; hud.mode = "play"; _pause(true); await snap.call("pause"); _pause(false)
	for i in 7: _spawn("ashigaru"); enemies[-1].position = pl.position + Vector3(sin(i * .9) * 3.4, 0, -cos(i * .9) * 3.4); enemies[-1].enter("move"); enemies[-1]._diss(0)
	save.ink = 210; save.m_hp = 2; save.slam = true; mt = 1; mode = "title"; act("shrine"); await snap.call("shrine"); act("back"); mode = "play"; hud.mode = "play"
	hud.bt = 99; pl.gauge = 100; pl.inv = 9; pl.press("ult")
	for q in [.12, .2, .3, .2, .1]: await wait.call(q); await snap.call("ult%d" % int(mt * 1000))
	_clear(); pl.reset(); wave = 4; kills = 41; best_combo = 37; run_t = 183; pl.hp = 1; pl.inv = 0; pl.hurt(50, pl.position + Vector3.FORWARD); hud.lt = 3; await wait.call(1.6); await snap.call("dead")
	start_run(10, save.ck); pl.inv = 0; pl.up = {}; save.m_life = 0; pl.hurt(500, pl.position + Vector3.FORWARD); hud.lt = 3; await wait.call(1.6); await snap.call("dead_ice")
	_win(); await snap.call("win")
	touch = true; start_run(9); pl.up = {}; mode = "play"; hud.mode = "play"; picks_left = 0; has_slam = true; hud.fade = 0
	for i in 4: _spawn("ninja" if i % 2 else "shield"); enemies[-1].position = pl.position + Vector3(sin(i * .7 - 1) * 4.0, 0, cos(i * .7 - 1) * 4.0); enemies[-1].enter("move"); enemies[-1]._diss(0)
	enemies[0].make_elite(); await wait.call(1.0); await snap.call("touch"); get_tree().quit()

# drives the real keyboard and mouse path from title to restart
func _inputtest() -> void:
	noshow = true
	var wait := func(s): await get_tree().create_timer(s).timeout
	var press := func(k, down):
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
	var click := func(b):
		for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = d; Input.parse_input_event(e)
	var ok := func(n, c): print("TEST %s: %s" % ["pass" if c else "FAIL", n])
	save.runs = 0; save.ck = {}
	await wait.call(.8); ok.call("title", mode == "title"); god = true; click.call(1); await wait.call(1.5); ok.call("mountain opening", mode == "mount" and pl.position.y > 33 and pl.rig.clip == "meditate")
	click.call(1); await wait.call(.3); ok.call("skip to the run down", mode == "play" and wave == 0 and travel); press.call(KEY_W, true); await wait.call(2.0); ok.call("runs down the slope", pl.position.z < -10 and pl.position.y < 32); press.call(KEY_W, false)
	pl.position = Vector3(600, 0, -102); await wait.call(.3); ok.call("village fight starts", engaged and not travel and queue.size() + enemies.size() > 5); await wait.call(1.0); queue.clear(); for e in enemies: if not e.dead: e._die(Vector3.UP, 1)
	await wait.call(3.0); ok.call("village lines", mode == "lines"); click.call(1); await wait.call(.4); click.call(1); await wait.call(.5); ok.call("card after the village", mode == "cards"); press.call(KEY_1, true); press.call(KEY_1, false); await wait.call(.4); ok.call("shrine reached", mode == "play" and wave == 1 and zone == 0 and pl.position.x < 100); pl.up = {}
	var z: float = pl.position.z; press.call(KEY_W, true); await wait.call(.5); ok.call("W moves forward", pl.position.z < z - 1.5); press.call(KEY_W, false); await wait.call(.3)
	click.call(1); await wait.call(.1); ok.call("left click attacks", pl.state == "atk" and pl.cur.clip == "atk1"); await wait.call(.25); click.call(1); await wait.call(.15); ok.call("combo continues", pl.cur.clip == "atk2")
	await wait.call(1.3); click.call(2); await wait.call(.1); ok.call("right click rising cut", pl.cur.clip == "heavy"); await wait.call(1.0)
	press.call(KEY_SPACE, true); await wait.call(.06); ok.call("space dodges", pl.state == "dash"); press.call(KEY_SPACE, false); await wait.call(.6)
	press.call(KEY_Q, true); await wait.call(.05); ok.call("Q locked before Goro", pl.state != "slam" or save.slam); press.call(KEY_Q, false)
	press.call(KEY_F, true); await wait.call(.06); ok.call("F parries", pl.state == "parry"); pl.hurt(20, pl.position + Vector3(0, 0, -2), 6, null); ok.call("parry blocks damage", pl.hp >= pl.max_hp - 40 and pl.parried); press.call(KEY_F, false); await wait.call(.8)
	pl.gauge = 100; press.call(KEY_E, true); await wait.call(.1); ok.call("E oath strike", pl.state == "ult"); press.call(KEY_E, false); await wait.call(2.0)
	press.call(KEY_ESCAPE, true); press.call(KEY_ESCAPE, false); await wait.call(.2); ok.call("pause", mode == "pause" and pause_ui.visible); press.call(KEY_ESCAPE, true); press.call(KEY_ESCAPE, false); await wait.call(.2); ok.call("resume", mode == "play")
	queue.clear(); for e in enemies: if not e.dead: e._die(Vector3.UP, 1)
	await wait.call(3.0); ok.call("cards after a wave", mode == "cards"); press.call(KEY_1, true); press.call(KEY_1, false); await wait.call(.2); ok.call("card picked", mode == "play" and wave == 2 and pl.up.size() == 1)
	pl.dash_max = 2
	god = false; pl.inv = 0; pl.up = {}; pl.state = "free"; pl.hurt(500, Vector3.ZERO); await wait.call(1.5); ok.call("defeat screen", mode == "dead"); save.ink = 100; press.call(KEY_E, true); press.call(KEY_E, false); await wait.call(.2); ok.call("shrine opens", mode == "shrine"); press.call(KEY_ENTER, true); press.call(KEY_ENTER, false); await wait.call(.1); ok.call("upgrade bought", save.m_hp == 1 and save.ink == 60); press.call(KEY_ESCAPE, true); press.call(KEY_ESCAPE, false); await wait.call(.2); click.call(1); await wait.call(.1); ok.call("instant restart", mode == "play" and wave == 1 and pl.hp == 112)
	god = false; start_run(9); picks_left = 0; pl.up = {"edge": 2, "step": 1}; mode = "play"; next_wave(); ok.call("lake checkpoint saved", int(save.ck.wave) == 10 and save.ck.up.edge == 2); wave = 10; save.ck.wave = 10; await wait.call(.3); ok.call("lake fight", zone == 1 and wave == 10)
	pl.inv = 0; pl.up = {}; life_used = true; pl.hurt(900, Vector3.ZERO); await wait.call(1.5); ok.call("dead on the ice", mode == "dead"); click.call(1); await wait.call(.3); ok.call("restart on the ice", mode == "play" and wave == 10 and zone == 1 and pl.position.z > 190 and pl.n("edge") == 2 and pl.dash_max >= 3)
	var ink0: float = save.ink; pl.inv = 0; pl.up = {}; life_used = true; pl.hurt(900, Vector3.ZERO); ok.call("no ink for doing nothing", save.ink == ink0); await wait.call(1.0)
	_save(); save.ck = {}; bot = false; _load(); ok.call("checkpoint survives a restart of the game", not save.ck.is_empty() and int(save.ck.wave) == 10); to_title(); await wait.call(.8); click.call(1); await wait.call(.5); ok.call("modes menu", mode == "modes")
	for i in range(1, 6):
		start_mode(i); await wait.call(.2)
		while mode == "cards": mt = 1; pick(0)
		await wait.call(2.5); ok.call("mode " + gm, mode == "play" and (enemies.size() > 0 or boss != null) and wave == 1); pl.inv = 0; pl.state = "free"; life_used = true; pl.up = {}; if gm == "three": run_t = 179.9
		pl.hurt(900 if gm != "onecut" else 1, Vector3.ZERO); await wait.call(1.2); ok.call("ends " + gm, mode == ("dead" if gm != "train" else "play"))
	get_tree().quit()
