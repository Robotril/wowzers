class_name Game
extends Node
# The run itself: input, movement, hits, the camera, and moving between home, run and game over.
const UPN := 1.05   # seconds to get back on your feet after a knockout
var s := State.new(); var mode := "load"; var clock := 0.0; var aspect := 1.0
var view := SubViewport.new(); var world := World.new(); var owl := Owl.new(); var events := Events.new(); var ui: UI; var cam := Camera3D.new(); var post: Post
var runners := {}; var me: Runner; var leg: World.Leg; var next_leg: World.Leg = null; var preview := ""; var trying := ""; var shade: MeshInstance3D
var cam_yaw := 0.0; var p_yaw := 0.0; var look := Vector3(0, .4, 0); var cam_z := 9.0; var cam_y := 5.0; var menu_t := 0.0; var sel_t := 9.0; var drawn := 0; var lesson := {}; var marks := {}
static var A := Moves.Pose.new(); static var B := Moves.Pose.new()

func _ready() -> void:
	var f := Data.form(Save.pick, Save.wears(Save.pick)); var t0 := Time.get_ticks_msec()
	if not Later.exists(f) and Later.base:   # the one you play with isn't in the first download: wait for it behind the loading picture
		set_process(false); set_process_input(false); Later.form(f)
		while not Later.exists(f) and Time.get_ticks_msec() - t0 < 12000: await get_tree().process_frame
		set_process(true); set_process_input(true)
	Later.g = self; randomize(); ui = UI.new(); ui.g = self; post = Post.new(); post.setup(self); add_child(post); add_child(ui); view.add_child(world); world.setup(self)
	view.add_child(cam); cam.fov = 62; cam.near = .1; cam.far = 300; cam.position = Vector3(0, 1.6, 6); cam.current = true
	owl.setup(self); world.add_child(owl); events.g = self; world.add_child(events); shade = world.blob(1.8, .03); world.add_child(shade)
	for k in Data.ORDER: var r := Runner.new(k, Save.wears(k)); runners[k] = r; world.add_child(r); r.position.x = 0.0 if k == Save.pick else 4.6; r.visible = k == Save.pick
	me = runners[Save.pick]; get_window().size_changed.connect(resize); resize(); boot()
func boot() -> void:
	mode = "menu"
	if OS.has_feature("web"): ask_weather = str(JavaScriptBridge.eval("((new URLSearchParams(location.search).get('weather') || '').match(/^(sun|fog|rain)$/) || [''])[0]", true))
	reset(); ui.home(); await get_tree().process_frame; await get_tree().process_frame; Later.mark("home"); Later.behind()
func scenes_in(d: String) -> Array:
	var o := []
	for f in DirAccess.get_files_at("res://assets/" + d):
		var n := f.trim_suffix(".remap")
		if n.ends_with(".scn") and not o.has(d + "/" + n.get_basename()): o.append(d + "/" + n.get_basename())
	return o
func warm_some(n: int) -> bool:   # draw each kind of material once, too small to notice, so its shader is ready before it is needed. A few per frame; false when all are done
	var hold := Node3D.new(); cam.add_child(hold); hold.position = Vector3(0, 0, -6); var q := BoxMesh.new(); q.size = Vector3.ONE * .002; var left := false
	for f in DirAccess.get_files_at("res://assets/mat"):
		var k := f.trim_suffix(".remap"); if Later.warmed.has(k) or (k.begins_with("char_") and k.get_basename().trim_prefix("char_") not in Data.START): continue
		if n == 0: left = true; break
		var m: Material = load("res://assets/mat/" + k); Later.warmed[k] = true; var sig: String = m.shader.resource_path if m is ShaderMaterial and m.shader else k
		if Later.warmed.has(sig): continue   # same shader, other colours
		Later.warmed[sig] = true; n -= 1; var o: GeometryInstance3D
		if "prop" in sig or "body" in sig:   # these are drawn as a crowd
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); mm.set_instance_custom_data(0, Color(0, 0, 1, 0)); o = MultiMeshInstance3D.new(); o.multimesh = mm
			hold.add_child(o); o.material_override = m; o.cast_shadow = 1   # and some of them one at a time too
		o = MeshInstance3D.new(); o.mesh = q
		o.material_override = m; o.cast_shadow = 0 if "/basic" in sig else 1; hold.add_child(o)
	if not left and not Later.warmed.has("own"):   # the ones made in code: road paint, shadow under your feet, light on the sea floor
		Later.warmed.own = true
		for i in 4:
			if not marks.has(i): mark(i, 0, 0); marks[i].visible = false
		for m in [marks[0].mesh.material, shade.mesh.material, world.caustic.mesh.material, world.drift.rain.material_override]: var o := MeshInstance3D.new(); o.mesh = q; o.material_override = m; o.cast_shadow = 0; hold.add_child(o)
	await get_tree().process_frame; await get_tree().process_frame; hold.queue_free(); return left
func on_stage() -> bool: return mode in ["menu", "load"] and preview == ""
func pick_theme(cur := "") -> String:
	if Save.map != "mix" and Save.map_open(Save.map) and Later.has(Save.map): return Save.map
	var o := Save.open_maps().filter(func(k): return k != cur and Later.has(k)); return o.pick_random()
func reset(teach := false) -> void:
	for l in world.legs.duplicate(): world.drop_leg(l)
	next_leg = null; end_lesson(); events.clear(); world.clear_near(-1e9); world.clear_coins(-1e9); world.clear_ups(); world.clear_fx(); s = State.new(); events.dcam = []; owl.ring.visible = false
	var th := preview if preview and mode == "menu" and Later.has(preview) else pick_theme()
	if teach and th not in ["beach", "street"]:
		th = "beach"
	world.roll_weather(teach); leg = world.make_leg(th, "lesson" if teach else "start")
	if not teach:
		world.populate(-40, world.corner_z() + 24)
	world.seed_fins(); cam_yaw = 0; p_yaw = 0; s.next_theme = pick_theme(th); place(me)
func place(r: Runner) -> void: r.position = Vector3.ZERO; r.rotation = Vector3.ZERO; r.scale = Vector3.ONE; r.body.position = Vector3.ZERO; r.body.rotation = Vector3.ZERO; r.body.scale = Vector3.ONE * r.sc
func resize() -> void:
	var w := get_window().size; aspect = maxf(.2, float(w.x) / maxf(1, w.y)); cam_z = clampf(3.4 / (tan(deg_to_rad(31)) * aspect), 7, 13); cam_y = 3.6 + cam_z * .2; ui.fit(); post.fit()

# ---------- home, run, game over ----------
func choose(k: String) -> void:
	stop_trying(); Save.pick = k; Save.store(); me = runners[k]; me.wear(Save.wears(k)); sel_t = 0; spin_l = 0; spin_v = 0; ui.dress()
var spin_l := 0.0; var spin_v := 0.0   # tap the character: one slow turn all the way round. Another tap on the way adds one more
func spin() -> void: spin_l = minf(spin_l + TAU, 9.5); turn = ""
func spin_tick(dt: float) -> void:
	if spin_l <= 0: return
	spin_v += (minf(1.75, spin_l * 1.8 + .05) - spin_v) * (1 - exp(-5 * dt)); spin_l -= spin_v * dt; turn_at = maxf(turn_at, menu_t + 5)
	if spin_l <= 0: spin_l = 0; spin_v = 0
func _unhandled_input(e: InputEvent) -> void:   # a tap no button took (a finger arrives here as a mouse too)
	if mode != "menu" or ui.panel_open() or not (e is InputEventMouseButton and e.pressed and e.button_index == 1): return
	var at: Vector2 = e.position * Vector2(view.size) / Vector2(get_window().size); var o := cam.project_ray_origin(at); var d := cam.project_ray_normal(at); var p := o - d * (o.z / d.z)
	if absf(p.x) < .75 and p.y > -.15 and p.y < 2.2: spin()
var turn := ""; var turn_t := 0.0; var turn_at := 6.0   # looking round on the home screen
func look_round(d: int) -> void: turn = "turnr" if d > 0 else "turnl"; turn_t = 0; turn_at = menu_t + 7 + randf() * 5
func cycle(d: int) -> void: choose(Data.ORDER[(Data.ORDER.find(Save.pick) + d + Data.ORDER.size()) % Data.ORDER.size()]); look_round(d)
func stop_trying() -> void:
	if trying:
		trying = ""
		me.wear(Save.wears(Save.pick))
		ui.dress()
func outfit(id: String) -> void:   # tap an outfit you own to wear it, or one you don't to see it on
	if Save.owns(Save.pick, id): trying = ""; Save.outfit[Save.pick] = id; Save.store()
	else: trying = id
	me.wear(id); sel_t = 0; ui.dress(id)
func price(id: String) -> int:
	for o in Data.OUTFITS[Save.pick]:
		if o[0] == id:
			return o[2]
	return 0
func to_open(k: String) -> Array:   # can you open this character now, and what does the button say? [yes or no, words before the coin or alone, words after the coin]
	var u: Dictionary = Data.UNLOCK[k]; var runs := int(Save.stats.get("runs", 0))
	if u.has("coins"): return [true, "Unlock", Data.commas(u.coins)] if Save.coins >= u.coins else [false, "", Data.commas(u.coins - Save.coins) + " more to unlock"]
	if u.has("meters"): return [Save.best >= u.meters, "Unlock" if Save.best >= u.meters else "Run %s m to unlock" % Data.commas(u.meters), ""]
	if u.has("runs"): return [runs >= u.runs, "Unlock" if runs >= u.runs else "%d more run%s to unlock" % [u.runs - runs, "" if u.runs - runs == 1 else "s"], ""]
	return [false, u.get("soon", "Coming soon"), ""]
func unlock() -> void:
	var k := Save.pick
	if Save.is_open(k) or not to_open(k)[0]: return
	Save.coins -= int(Data.UNLOCK[k].get("coins", 0)); Save.owned["char:" + k] = 1; Save.store(); sel_t = 0; spin(); ui.dress(trying); Sound.play("fanfare"); Save.buzz(40)
func buy() -> void:
	if not Save.is_open(Save.pick): unlock(); return
	var c := price(trying)
	if not trying or Save.coins < c:
		return
	Save.coins -= c; Save.owned[Save.pick + ":" + trying] = 1; outfit(trying); Sound.play("fanfare"); Save.buzz(40)
func play() -> void:
	if not Save.is_open(Save.pick): return
	stop_trying(); preview = ""; start()
func start(up := false) -> void:
	if mode == "load": return
	if not Later.ready_for(Save.map): mode = "load"; ui.loading(0); await get_tree().process_frame; await Later.wait(Save.map); ui.loaded()   # you were quicker than the download
	mode = "run"; reset(not Save.lesson_done); Later.mark("run")
	if not Save.lesson_done: lesson = {"step": 0, "t": 0.0, "lanes": 0, "z": -17.0, "done": false, "o": {}}; s.q_at = 1e9; s.owl_next = 1e9; s.boss_at = 1e9
	elif up: s.up = UPN
	for k in runners: runners[k].visible = k == Save.pick
	me.last_key = ""; me.reset(); owl.place(2.4 + s.gap * 8); drawn = 0; look = Vector3(0, 1, -12); ui.run(); ui.zone(Data.THEMES[leg.theme].name); ui.hint("The Chickcharney of Andros is after you!", 3.4); get_tree().create_timer(.35).timeout.connect(Sound.creep)
func over() -> void:
	mode = "over"; var d := int(s.dist + s.bonus); var was := Save.best; Save.best = maxi(d, was); Save.coins += s.coins; var opened := []
	for m in Data.MAPS:
		if m[2] > was and m[2] <= Save.best:
			opened.push_front(Data.THEMES[m[0]].name)
	for r in Save.runs: r.last = false
	Save.runs.append({"d": d, "c": Save.pick, "m": leg.theme, "last": true}); Save.runs.sort_custom(func(a, b): return a.d > b.d); Save.runs = Save.runs.slice(0, 10); var st := Save.stats
	var add := func(o: Dictionary, k: String, v: float) -> void: o[k] = int(o.get(k, 0) + v)
	add.call(st, "runs", 1)
	add.call(st, "dist", d)
	add.call(st, "nm", s.nm_total)
	add.call(st, "qte", s.q_wins)
	for x in ["deaths", "chars", "maps"]:
		if not st.has(x):
			st[x] = {}
	add.call(st.deaths, events.kind, 1)
	add.call(st.chars, Save.pick, 1)
	for m in s.map_dist:
		add.call(st.maps, m, s.map_dist[m])
	Save.store()
	Later.art(events.kind); ui.over(d, was, opened)
	if opened or d > was:
		get_tree().create_timer(.5).timeout.connect(Sound.play.bind("fanfare" if opened else "chime"))
func home() -> void:
	mode = "menu"
	reset()
	menu_t = 0; turn = ""; turn_at = 6
	for k in runners:
		runners[k].wear(Save.wears(k))
		runners[k].last_key = ""
		runners[k].position.x = 0.0 if k == Save.pick else 4.6
	ui.home()

# ---------- input ----------
func move(d: int) -> void:
	if mode == "menu": cycle(d); return
	if mode != "run": return
	if events.prompting(): events.input("left" if d < 0 else "right"); return
	var jz := world.corner_z()
	if events.turning():   # near a junction, left/right means turn
		events.turn_input(d)
		if s.pending and jz >= -.4: do_turn(d)
		return
	if jz > -24 and jz < 2.6:
		if d in leg.allowed:
			s.pending = d
			if jz >= -.4: do_turn(d)
		return
	if s.fall: s.want = move.bind(d); return   # remembered until you are back on your feet
	var nt := clampi(s.target + d, -1, 1)
	if nt != s.target:
		s.lane_t = s.t
		Sound.play("swoosh")
		if lesson:
			lesson.lanes += 1
	s.target = nt
func jump() -> void:
	if mode != "run": return
	if events.prompting(): events.input("jump")
	elif s.swing > 0: pass
	elif s.fall: s.want = jump
	elif s.h == 0: hop()
	else: s.jump_at = s.t
func slide() -> void:
	if mode != "run": return
	if events.prompting(): events.input("slide"); return
	if s.swing > 0: return
	if s.fall: s.want = slide; return
	s.slide_t = s.t; s.jump_at = -9; Sound.play("swish")
	if s.h > 0: s.dive = true; s.vy = minf(s.vy, -13)
	else: s.slide = .72; s.rolling = false
var from := Vector2.INF; var acted := false
var ask_weather := ""   # for tests: always this weather
var finger := 0   # the finger last put down. An iPhone gives every touch a new, large number, so it can't be assumed to be 0
func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed(): Sound.begin()
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode if e.physical_keycode else e.keycode
		if ui.panel_open():
			if k == KEY_ESCAPE: ui.close_panel()
			return
		elif mode == "run":
			match k:
				KEY_LEFT, KEY_A: move(-1)
				KEY_RIGHT, KEY_D: move(1)
				KEY_UP, KEY_W, KEY_SPACE: jump()
				KEY_DOWN, KEY_S: slide()
				_: return
			get_viewport().set_input_as_handled()
		elif mode == "menu" and k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]: move(-1 if k in [KEY_LEFT, KEY_A] else 1); get_viewport().set_input_as_handled()
		elif mode == "menu" and k in [KEY_ENTER, KEY_SPACE] and not ui.has_focus_ui(): play(); get_viewport().set_input_as_handled()
		elif mode == "over" and k in [KEY_ENTER, KEY_SPACE] and not ui.has_focus_ui(): start(true); get_viewport().set_input_as_handled()
		elif mode == "over" and k in [KEY_ESCAPE, KEY_M]: home()
	if mode != "run": from = Vector2.INF; return
	var at := Vector2.INF; var down := false; var up := false   # swipes: a finger, or a mouse held down
	if e is InputEventScreenTouch and (e.pressed or e.index == finger): finger = e.index; at = e.position; down = e.pressed; up = not e.pressed
	if e is InputEventMouseButton and e.button_index == 1 and e.device != InputEvent.DEVICE_ID_EMULATION: at = e.position; down = e.pressed; up = not e.pressed
	if down:
		from = at
		acted = false
		if ui.on_button(at):
			from = Vector2.INF
	elif up:
		if from != Vector2.INF and not acted:
			jump()
	if up: from = Vector2.INF
	if from != Vector2.INF and ((e is InputEventScreenDrag and e.index == finger) or (e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION)):
		var d: Vector2 = e.position - from
		if d.length() < 28:
			return
		acted = true; from = e.position
		if absf(d.x) > absf(d.y): move(1 if d.x > 0 else -1)
		elif d.y > 0: slide()
		else: jump()

# ---------- the run ----------
func hop(v := 10.0) -> void: s.vy = v; s.vy0 = v; s.slide = 0; s.dive = false; s.take_t = 0; s.jump_at = -9; s.jump_m = -1; Sound.play("hop")
func landed(v: float) -> void:
	if v < -6: s.land_t = 0; s.land_v = minf(1, -v / 14); world.dust(s.lane * Data.LW, 0, 10 if s.dive else 7); Sound.play("land")
	if s.t - s.jump_at < .18 and mode == "run": hop(); return   # you pressed jump just before touching down
	if s.dive: s.dive = false; s.slide = .72; s.rolling = true; s.slide_t = s.t   # swiped down in the air: land in a roll
func near_miss() -> void:   # barely made it: bonus, a beat of slow motion and a tap; close calls within 3 s chain into a combo
	s.combo = s.combo + 1 if s.t - s.nm_last < 3 else 1; s.nm_last = s.t; s.nm_total += 1; var pts := 25 * s.combo; s.bonus += pts; s.nm_slow = .32; s.fov_kick = .6
	ui.cheer(["Close call!", "Whoa!", "Inches!", "Too close!"].pick_random() + " +" + str(pts), s.combo); Sound.play("whoosh"); Sound.close_call(s.combo); Save.buzz(10)
func say(t: String) -> void: ui.cheer(t, 1)
# ---------- hits: nothing is ever run through. Low things trip you: over the top, down, and back up. Bars and tall things throw you flat on your back
# and go flying themselves. Hitting something else before you've recovered floors you again, but the Chickcharney only gains once. ----------
# each fall: recorded clip that carries you over (its phase when you catch your feet, clear the top, and land), then the one that gets you up (from, to, seconds)
const FALLS := {"flip": ["stumble", .1, .235, .3, .22, "kipup", .3, .85, .8], "face": ["trip2", .33, .47, .62, .24, "standup", .3, .95, .8], "back": ["", 0, 0, 0, .72, "kipup", .28, .85, .8]}
func stumble(o: Dictionary) -> void:
	var free := s.inv > 0; var low: bool = o.type == "crate"
	s.shake = .45; Sound.play("hit_" + Data.KNOCK[o.k]); Save.buzz(45)
	if not free and not hurt(): s.killer = Data.KNOCK[o.k]; events.die("owl"); return
	floored(["flip", "face"].pick_random() if low else "back", o)
	var deep: float = o.m.position.z + o.bz + .35
	if deep > .8 and low: s.fall.o = {}; world.fling(o, signf(o.m.position.x - s.lane * Data.LW))   # you came at it from the side: it is kicked away and you go down where it stood
	elif deep > 0: world.scroll(-minf(deep, .8))   # at speed a frame can end inside it: back to the point of contact
	ui.pow_word("OOF!" if low else "BONK!")
	if not low: world.fling(o)
func floored(k: String, o := {}) -> void:   # down you go: over the top of o, or flat on your back
	var low := k != "back"; s.fall = {"k": k, "t": 0.0, "o": o, "over": 0.0 if low else 1.0, "top": o.top if o and low else 0.0, "h": s.h, "down": 0.0}
	s.h = 0; s.vy = 0; s.dive = false; s.slide = 0; s.rolling = false; s.look = -1; s.want = Callable(); s.jump_at = -9; s.target = roundi(s.lane)
func hurt() -> bool:   # every hit costs a heart. True while you have one left
	if lesson: return true
	s.hp -= 1; ui.life(true)
	if s.hp <= 0: return false
	s.gap = maxf(.12, s.gap - .3); Sound.play("hoot")
	if s.hp == 1: Sound.creep(); ui.hint("Last heart! The Chickcharney is right behind you!", 2)
	return true
func bystander(car: bool) -> void:
	var i: int = [0, 1, 2, 3].pick_random() if car else [0, 1, 3].pick_random(); var r := s
	get_tree().create_timer(.85).timeout.connect(func():
		if s == r and mode == "run": Sound.play("say_%d" % (i + 1)); ui.hint("“" + Data.SAY[i] + "”", 2.2))
func take_up(k: String) -> void:
	Save.buzz(25); Sound.play("fanfare" if k == "card" else "chime")
	match k:
		"salad":
			if s.hp < Data.HP: s.hp += 1; say("Conch salad! Heart back")
			else: s.coins += 10; ui.coin(s.coins); say("Conch salad! +10 coins")
		"colada": s.x2 = Data.UPS.colada; say("Piña colada! Double score")
		"magnet": s.mag = Data.UPS.magnet; say("Coin magnet!")
		"card": Save.cards = mini(3, Save.cards + 1); Save.store(); say("Phone card! Extra life")
	ui.life()
func revive() -> void:   # an extra life: the call goes through and you are back on your feet, all hearts full
	Save.cards -= 1; Save.store(); var wall: bool = events.kind == "wall"; world.clear_fx(); events.clear(); events.dcam = []; mode = "run"; place(me); me.visible = true; me.last_key = ""
	s.hp = Data.HP; s.gap = .9; s.inv = 2.5; s.fall = {}; s.want = Callable(); s.h = 0; s.vy = 0; s.slide = 0; s.dive = false; s.rolling = false; s.swing = 0; s.hang = NAN; s.pending = 0; s.ts = 1; s.killer = ""; s.up = UPN; s.q_at = s.dist + 90; s.target = roundi(s.lane); s.owl_st = "chase"; s.owl_t = 0; s.owl_next = s.t + 9
	world.clear_near(-26)
	if wall: do_turn(leg.allowed[0])
	ui.life(); Sound.play("fanfare"); Save.buzz(60); ui.zone("Phone card used. Keep running!", 2.6)
func falling(dt: float) -> float:   # how fast the road moves while you are down
	var f := s.fall; var F: Array = FALLS[f.k]; f.t += dt; var v := 0.0
	if f.over < 1:   # going over the top; a short catch first, so you feel the hit
		v = 1.5 if f.t < .09 else 7.5
		f.over = clampf((f.o.m.position.z + f.o.bz + .3) / (2 * f.o.bz + .9), f.over, 1) if f.o else minf(1, f.over + dt * 4)
		if f.t > .9: f.over = 1.0
		return v
	var was: float = f.down; f.down += dt; var land: float = .36 if f.k == "back" else .12
	if f.k == "back" and f.down < .38: v = -7.0 * (1 - f.down / .38)
	elif f.k != "back": v = 6.5 * maxf(0, 1 - f.down / .4)
	v += s.v * .5 * Data.smooth(F[4] + F[8] * .55, F[4] + F[8], f.down)
	if was < land and f.down >= land: s.shake = .25; Sound.play("hit_body"); world.dust(s.lane * Data.LW, .8 if f.k == "back" else -.4, 9)
	if f.down >= F[4] + F[8]:
		s.fall = {}; s.inv = 1.0; s.ramp = .5; var w := s.want; s.want = Callable()
		if w.is_valid(): w.call()
	return v
func down_pose(f: Dictionary) -> void:   # the pose for each part of a fall
	var m := me; var F: Array = FALLS[f.k]; m.mv_pose = null; m.mv_tau = .05; m.body.rotation = Vector3.ZERO; m.body.position = Vector3.ZERO; var Hw := 1.9 * m.sc
	if f.over < 1:
		m.mv_key = f.k; m.mv_pose = Moves.at(A, F[0], lerpf(F[1], F[2], f.over)); m.mv_stand = maxf(f.h * (1 - minf(1, f.t / .2)), (f.top + .06) * Data.smooth(0, .1, f.t))
	elif f.down >= F[4]: m.mv_key = "up"; m.mv_tau = .09; m.mv_pose = Moves.at(A, F[5], lerpf(F[6], F[7], (f.down - F[4]) / F[8])); m.mv_stand = maxf(0, m.mv_pose.p.w) * Hw
	elif f.k != "back": m.mv_key = f.k; m.mv_pose = Moves.at(A, F[0], lerpf(F[2], F[3], f.down / F[4])); m.mv_stand = f.top * maxf(0, 1 - f.down / .13)
	else:   # folded round the hit, then thrown flat
		var k := minf(1, f.down / .36); m.mv_key = "thrown"; m.r[Runner.HIPS].x = 1.5 * Data.smooth(.0, .9, k); m.r[Runner.TORSO].x = -.5 * (1 - k); m.r[Runner.HEAD].x = -.35 * (1 - k) - .1
		for i in 2: var sd := 1 if i else -1; m.r[Runner.ARM0 + i] = Vector3(1.7 - k * 1.3, 0, sd * (.35 + k * .9)); m.r[Runner.ELBOW0 + i].x = .5; m.r[Runner.LEG0 + i] = Vector3(1.2 * (1 - k) + .15 + i * .25, 0, sd * .2); m.r[Runner.KNEE0 + i].x = -.4 - i * .4
		m.mv_stand = maxf(f.h * (1 - k), sin(k * PI) * .75) - (.62 * k * k if m.key == "shark" else 0.0)   # his tail presses into the ground
func grab(c: World.Coin) -> void:   # each coin in a row plays the next note of a rising steel-pan scale
	s.coins += 1; s.coin_run = s.coin_run + 1 if s.t - s.coin_t < .9 else 0; s.coin_t = s.t; Sound.coin(s.coin_run); world.sparkle(Vector3(c.x, c.y, c.z)); ui.coin(s.coins)
	if s.coins % 50 == 0: Sound.play("chime"); Save.buzz(14); say(str(s.coins) + " coins!")
func blocked(o: Dictionary, z0: float, z1: float) -> bool:   # swept from last frame to this one, so nothing slips through at speed
	var reach: float = o.bz * .85 + .18
	if z1 < -reach or z0 > o.bz * .5 or absf(s.lane * Data.LW - o.m.position.x) > .34 + minf(1, o.bx) * .72:
		return false
	return o.type == "coral" or (s.h < o.top - (.4 if z1 > 0 else .16) if o.type == "crate" else not (s.slide > 0 or s.dive))
func do_turn(d: int) -> void:   # turn the whole world 90 degrees so the new road runs straight ahead, and swing the camera round to follow
	var was := leg.theme
	world.swing(d)
	if not next_leg:
		next_leg = world.make_leg(s.next_theme)
	if next_leg.theme == "street" and leg.theme != "street": world.roll_weather(lesson != null and not lesson.is_empty())
	leg = next_leg; next_leg = null; world.legs.erase(leg); world.legs.append(leg); leg.n.visible = true; leg.n.position = Vector3(0, -Data.THEMES[leg.theme].floor, -Data.PH); leg.n.rotation = Vector3.ZERO
	if lesson: lesson.o = {}   # the lesson lays its own obstacles
	else: world.populate(-30, world.corner_z() + 24)
	s.next_theme = pick_theme(leg.theme)
	s.leg_t = s.t
	if leg.theme != was:
		ui.zone(Data.THEMES[leg.theme].name)
	var a := d * PI / 2; cam_yaw += a; p_yaw += a; s.lane = 0; s.lv = 0; s.target = 0; s.lean = 0; s.pending = 0; events.tq = ""; s.ts = 1; s.q_at = maxf(s.q_at, s.dist + 35); ui.hint("")
func update(dt: float) -> void:
	s.t += dt; s.slow = maxf(0, s.slow - dt); s.inv = maxf(0, s.inv - dt); s.shake = maxf(0, s.shake - dt); s.v = minf(14 + s.dist * .005, 36); s.up = maxf(0, s.up - dt); s.ramp = maxf(0, s.ramp - dt)   # faster the further you get
	var sp := falling(dt) if s.fall else s.v * (.6 if s.slow > 0 else 1.0) * (Data.smooth(.45, 1, 1 - s.up / UPN) if s.up > 0 else 1.0) * (1 - s.ramp * .9); var d := sp * dt; s.dist += maxf(0, d)
	if s.owl_st != "stalk": s.gap += clampf([0, .36, .62, .9][s.hp] - s.gap, -dt * .3, dt * .08)   # the fewer hearts you have, the closer the owl runs
	if lesson: teach(dt)
	else: owl.brain(dt)
	if mode != "run": return
	var hung := s.swing > 0 and not is_nan(s.hang)
	if hung:
		s.h = s.hang
		s.vy = 0
		s.dive = false
	var n := maxi(1, ceili(dt * 120)); var h := dt / n   # body physics in steps of 1/120 s, so jumps and lane changes are identical at 30, 60 or 120 frames a second
	for i in n:
		s.lv += ((s.target - s.lane) * 484 - s.lv * 44) * h; s.lane += s.lv * h; s.lean += ((s.target - s.lane) - s.lean) * minf(1, 10 * h)
		if hung or (s.h == 0 and s.vy <= 0): continue
		s.h += s.vy * h - 14 * h * h
		s.vy -= 28 * h
		if s.h <= 0:
			var v := s.vy
			s.h = 0
			s.vy = 0
			landed(v)
	s.land_t += dt
	s.take_t += dt
	s.map_dist[leg.theme] = s.map_dist.get(leg.theme, 0.0) + maxf(0, d)
	if s.slide > 0:
		s.slide -= dt
	world.fly(dt); world.scroll(d); world.coin_tick(dt, d)
	if not next_leg and s.t - s.leg_t > .6: next_leg = world.make_leg(s.next_theme); world.legs.erase(next_leg); next_leg.n.visible = false   # the next stretch is made ahead of time
	var jz := world.corner_z()
	if not events.q and not s.boss and not s.fall and s.dist > s.q_at and jz < -48: events.start()
	if not s.boss and not events.q and events.tq == "" and s.dist > s.boss_at and jz < -70: owl.start_boss()
	events.update(dt, sp)
	if mode != "run":
		return
	if s.pending and jz >= -.4: do_turn(s.pending)
	else:   # every junction is a quick-time event: a clear arrow, slow motion, and a generous window right up to the corner
		if events.tq == "" and not events.prompting() and jz > -24 and jz < -1: events.start_turn()
		if events.turning(): ui.ring(clampf((jz + 24) / 26.6, 0, 1))
		if jz > 2.6: events.die("wall"); return
	for o in world.obs:
		var z: float = o.m.position.z
		if not o.hit and z > -2 and blocked(o, z - d, z):
			o.hit = true
			if s.fall: world.fling(o)   # already down: it is knocked aside
			else: stumble(o)
			if mode != "run":
				return
		if not o.hit and not o.nm and not s.fall and z > .75:
			o.nm = true; var dl := absf(s.lane - o.lane)
			if (dl > .6 and dl < 1.2 and s.t - s.lane_t < .45) or (dl < .6 and ((o.type == "crate" and s.h < o.top + .35) or (o.type == "limbo" and s.t - s.slide_t < .35))): near_miss()
	world.sweep()

# ---------- first run: the road teaches you. Each move is painted on the ground just before you need it, and nothing moves on until you've done it once ----------
const STEPS := [["", "Move", "both"], ["crate", "Jump", "up"], ["limbo", "Slide", "down"], ["coral", "Go round", "both"]]
func mark(i: int, x: float, z: float) -> void:
	for k in marks: marks[k].visible = k == i
	if i < 0: return
	if not marks.has(i):
		var o := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(2, 4.4); var m := ShaderMaterial.new(); m.shader = world.code("shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;\nuniform sampler2D t : filter_linear_mipmap_anisotropic;\nvoid fragment() { ALBEDO = vec3(1.0); ALPHA = texture(t, UV).a; }"); m.set_shader_parameter("t", world.tex(world.extra["paint_" + ["move", "jump", "slide", "go"][i]])); p.material = m; o.mesh = p; o.cast_shadow = 0; world.add_child(o); marks[i] = o
	marks[i].visible = true; marks[i].position = Vector3(x, .04, z)
func task(i: int) -> void:   # only with room to finish before the next corner; otherwise the lesson waits until you have turned it
	lesson.step = i; lesson.done = false; lesson.o = world.take(STEPS[i][0], roundi(s.target), -36) if events.tq == "" and world.corner_z() < -70 else {}
func teach(dt: float) -> void:
	var L := lesson; L.t += dt; s.gap = maxf(s.gap, .55)
	if events.tq != "" or (L.step in [1, 2, 3] and not L.o):
		ui.cue(""); mark(-1, 0, 0)
		if L.step in [1, 2, 3] and events.tq == "": task(L.step)
		return
	if L.step == 0:
		L.z += s.v * dt
		if L.z > 5:
			L.z = -26.0
		mark(0, roundi(s.target) * Data.LW, L.z)
		ui.cue("left right")
		if L.lanes >= 2:
			ui.cue("")
			task(1)
	elif L.step <= 3:
		var o: Dictionary = L.o; var z: float = o.m.position.z; var ty: String = STEPS[L.step][0]; mark(L.step, o.lane * Data.LW, z + 4.6); var ok: bool = s.h > 0 if ty == "crate" else s.slide > 0 if ty == "limbo" else roundi(s.target) != o.lane
		if ok:
			if z > -12:
				L.done = true
		if not ok and ty == "coral": L.done = false
		s.ts = .14 if not L.done and not o.hit and z > -7.5 and z < 0 else 1.0
		if z > -20 and z < 0 and not L.done: ui.cue(STEPS[L.step][2] if ty != "coral" else "left right" if o.lane == 0 else "right" if o.lane < 0 else "left")
		else: ui.cue("")
		if o.hit:
			if not s.fall: task(L.step)   # back on your feet: try that one again
		elif z > 1.2:
			s.ts = 1
			if L.step < 3: task(L.step + 1)
			else: L.step = 4; L.t = 0.0
	else:
		ui.cue(""); marks[3].position.z += s.v * dt; ui.hint("At a corner, " + ("swipe" if ui.touch else "press") + " the way you want to go")
		if L.t > 2.6: end_lesson(); Save.lesson_done = true; Save.store(); s.q_at = s.dist + 80; s.owl_next = s.t + 8; s.boss_at = s.dist + 2000; world.populate(-40, maxf(world.corner_z() + 24, -160)); ui.pow_word("RUN!")
func end_lesson() -> void: lesson = {}; mark(-1, 0, 0); ui.cue(""); ui.hint("")

# ---------- how the runner looks ----------
func hump(t: float, d: float) -> float: return sin(PI * sqrt(t / d)) if t < d else 0.0   # quick hit, soft release
func choose_move(dt: float, sl: bool, air: bool, fast: float) -> void:
	var m := me; var was := m.mv_key; var Hw := 1.9 * m.sc; m.mv_dt = dt; m.mv_pose = null; m.mv_stand = 0; m.mv_tau = .07
	if s.up > 0: m.mv_key = "up"; m.mv_pose = Moves.at(A, "standup", minf(1, .1 + (1 - s.up / UPN) * .9)); m.mv_tau = .08; return
	if s.swing > 0: m.mv_key = "swing"; m.mv_stand = NAN; m.mv_tau = .09; return
	if sl:
		m.mv_tau = .05
		if s.rolling:
			m.mv_key = "roll"
			m.mv_pose = Moves.at(A, "roll", pow(maxf(0, 1 - s.slide / .72), .85))
			m.body.rotation.x = 0
			m.body.position.z = 0
		else: m.mv_key = "slide"
		return
	if air:   # the recorded jump is stretched to fit the arc you are actually on, taking off from whichever foot is down
		if s.jump_m < 0: s.jump_m = 1 if Moves.apart(Moves.at(A, "jump", .05).q, m.last_q) > Moves.apart(Moves.at(B, "jump", .05, true).q, m.last_q) else 0
		m.mv_key = "air"; m.mv_pose = Moves.at(A, "jump", .06 + clampf((s.vy0 - s.vy) / (2 * s.vy0), 0, 1) * .8, s.jump_m == 1); m.mv_stand = s.h; m.mv_tau = .06; return
	var tt := 1 - s.slow
	if s.slow > 0 and tt < .52:
		m.mv_key = "trip"
		m.mv_pose = Moves.at(A, "trip", (.1 + tt * .85) / 1.55)
		m.mv_tau = .06
		m.mv_stand = maxf(0, m.mv_pose.p.w) * Hw
		return
	m.mv_key = "run"
	m.mv_tau = .13 if was == "trip" else .12 if was == "up" else .075
	if was != "" and was != "run":
		s.ph = m.run_phase(fast) * TAU
	var p := Moves.run(A, fposmod(s.ph / TAU, 1), m.key, fast); m.mv_pose = p; m.mv_stand = maxf(0, p.p.w) * Hw
	# a quick glance over the shoulder while the Chickcharney is close behind and the road is clear
	if s.look < 0 and s.t > s.look_at:
		s.look_at = s.t + 9 + randf() * 6
		if s.gap < .62 and not events.q and events.tq == "" and not s.boss and not lesson and s.owl_st == "chase" and not world.obs.any(func(o): return o.m.position.z > -s.v * 1.5 and o.m.position.z < 1):
			s.look = 0
	if s.look >= 0:
		s.look += dt / 1.15
		if s.look >= 1 or events.q or events.tq != "":
			s.look = -1
		else: Moves.mix(p, Moves.at(B, "look", .08 + s.look * .55), Data.smooth(0, .22, s.look) * (1 - Data.smooth(.72, 1, s.look)), 1, 6)
func pose(dt: float) -> void:
	var m := me; var air := s.h > .05; var sl := s.slide > 0 and not air; var fast := clampf((s.v - 14) / 22, 0, 1); s.ph += dt * (13.5 + fast * 5) * (.85 if s.slow > 0 else 1.0); m.reset()   # legs turn over faster as you speed up, so feet don't skate
	if s.swing > 0:   # both hands on the vine above, legs trailing the swing
		var a := s.hang_a; m.r[Runner.ARM0] = Vector3(-3.0 - a * .3, 0, .12); m.r[Runner.ARM1] = Vector3(-3.0 - a * .3, 0, -.12); m.r[Runner.ELBOW0].x = .15; m.r[Runner.ELBOW1].x = .15; m.r[Runner.LEG0].x = .5 - a * .8; m.r[Runner.LEG1].x = .2 - a * .8; m.r[Runner.KNEE0].x = -.7; m.r[Runner.KNEE1].x = -1.0; m.r[Runner.TORSO].x = -a * .4
	elif sl:   # slide: lean back, lead leg straight out, trailing leg tucked, one hand trailing on the ground
		var sh := sin(s.t * 34) * .02; m.r[Runner.LEG0].x = .42 + sh; m.r[Runner.KNEE0].x = -.08; m.r[Runner.FOOT0].x = .1; m.r[Runner.LEG1] = Vector3(.52, 0, .5); m.r[Runner.KNEE1].x = -2.62; m.r[Runner.FOOT1].x = -.75
		m.r[Runner.ARM0] = Vector3(-.75, 0, -.35); m.r[Runner.ELBOW0].x = .15; m.r[Runner.ARM1] = Vector3(1.1, 0, .5); m.r[Runner.ELBOW1].x = .5; m.r[Runner.TORSO].x = -.3 + sh; m.r[Runner.HEAD].x = -.55
	var sp := floori(s.ph / PI + .33)   # a footstep on each foot plant
	if sp != s.step_ph:
		s.step_ph = sp
		if not air and not sl and s.swing <= 0 and not s.fall:
			Sound.step(leg.theme)
			if Data.SURF[leg.theme] == "sand":
				world.dust(s.lane * Data.LW, .2, 1)
	m.body.rotation.x = 1.15 if sl else 0.0; m.body.position = Vector3(0, .3 - 1.9 * m.sc * .41, -1.1 * m.sc) if sl else Vector3.ZERO; choose_move(dt, sl, air, fast)
	if s.fall: down_pose(s.fall); m.mv_dt = dt
	var q := hump(s.land_t, .22) * .07 * s.land_v
	m.body.scale = Vector3(1 + q * .8, 1 - q, 1 + q * .8) * m.sc
	if sl and floori(s.t * 12) != floori((s.t - dt) * 12):
		world.dust(s.lane * Data.LW, .3, 1)
	m.position = Vector3(s.lane * Data.LW, s.h, 0); m.visible = true; p_yaw *= exp(-11 * dt); m.rotation = Vector3(0, p_yaw - s.lv * .035, -s.lean * .25); m.sync("run")   # turn into the lane change
func menu_tick(dt: float) -> void:
	s.t += dt; world.water_z += 3 * dt; menu_t += dt; sel_t += dt; turn_t += dt
	if turn_t > 1.17: turn = ""
	if menu_t > turn_at: look_round([-1, 1].pick_random())
	spin_tick(dt); var at := Data.ORDER.find(Save.pick)
	var n := Data.ORDER.size()
	for i in n:   # only the chosen one is on the beach; the others wait out of view
		var r: Runner = runners[Data.ORDER[i]]
		var rel := (i - at + n) % n; var to := (n - rel if rel * 2 > n else -rel) * 4.6
		if absf(to - r.position.x) > 6:
			r.position.x = to
		r.position.x += (to - r.position.x) * (1 - exp(-9 * dt))
		r.rotation = Vector3(0, PI - r.position.x * .22 - (spin_l if r == me else 0.0), 0)
		r.visible = absf(r.position.x) < 4 and not r.blank
		if not r.visible:
			continue
		var q := exp(-sel_t * 4.5) * sin(sel_t * 17) * .14 if r == me else 0.0; r.body.scale = Vector3(1 + q * .6, 1 - q, 1 + q * .6) * r.sc; r.body.rotation = Vector3.ZERO; r.body.position = Vector3(0, maxf(0, sin(minf(1, sel_t * 2.6) * PI)) * .35 if r == me else 0.0, 0); r.stance(menu_t, r == me); r.mv_dt = dt; r.mv_tau = .16
		if r == me and turn: r.mv_key = "turn"; r.mv_pose = Moves.at(A, turn, turn_t / 1.17); r.mv_stand = r.body.position.y
		else: r.mv_key = "stance"; r.mv_pose = null; r.mv_stand = NAN
		r.sync("menu")   # clay squash and stretch when picked

# ---------- frame ----------
func _process(raw: float) -> void:
	if mode == "load": return
	step(minf(raw, .05))
func step(rdt: float) -> void:
	clock += rdt
	if mode == "run":
		s.nm_slow = maxf(0, s.nm_slow - rdt)
		s.cyc = fmod(s.cyc + rdt / 160, 1)
	var dt := rdt * (s.ts * (.45 if s.nm_slow > 0 else 1.0) if mode == "run" else 1.0); var was := mode; var z0 := world.water_z
	match mode:
		"run":
			update(dt)
			if mode == "run":
				pose(dt)
				owl.pose(dt)
				score()
		"menu": menu_tick(rdt)
		"dying":
			s.t += rdt
			events.update_death(rdt)
			me.mv_key = "die"
			me.mv_pose = null
			me.mv_dt = rdt
			me.mv_tau = .06
			me.mv_stand = NAN if events.kind in ["vine", "shark"] else 0.0
			me.body.position = Vector3.ZERO
			me.body.rotation = Vector3.ZERO
			me.sync("dying")
			if events.kind != "owl":
				owl.pose(rdt * .3)
		"over": s.t += rdt
	world.fx_tick(rdt)
	Sound.raining = world.weather == "rain"; Sound.ambience(rdt, "" if on_stage() else leg.theme, mode, world.night, not s.boss.is_empty())
	if on_stage():
		Sound.bed("waves", .06, rdt)
	if mode == "run":
		if events.prompting() or events.turning():   # heartbeat in slow motion
			s.hb_t -= rdt
			if s.hb_t <= 0:
				Sound.play("heart")
				s.hb_t = .72
		if s.owl_st != "chase" or s.boss or s.gap < .35:
			s.flap_t -= rdt
			if s.flap_t <= 0:
				Sound.play("flap", 1.0 if s.boss or s.owl_st != "chase" else (.35 - s.gap) * 3 + .3)
				s.flap_t = .3
	cam_yaw *= exp(-5 * rdt); world.sky.rotation.y = cam_yaw; world.environment(rdt); world.wildlife(dt if mode == "run" else rdt, world.water_z - z0 if mode == "run" else 3 * rdt)
	owl.visible = mode != "menu"; events.beasts(); camera(rdt); world.detail(cam.position)
	shade.visible = mode != "menu" and me.visible and me.position.y > -.5; var hh := maxf(0, me.position.y); shade.position = Vector3(me.position.x, .03, me.position.z); shade.scale = Vector3.ONE * (1 + hh * .25); shade.mesh.material.set_shader_parameter("op", maxf(.15, 1 - hh * .35)); post.tick(rdt)
func score() -> void:
	var d := int(s.dist + s.bonus)
	if d / 250 > drawn / 250:
		Save.buzz(8); ui.tick()
		if d / 500 > drawn / 500: world.party(); Sound.play("fanfare"); s.fov_kick = maxf(s.fov_kick, .5); say(Data.commas(d / 500 * 500) + " m")
		else: Sound.play("ding")
	drawn = d; ui.score(d, 1 - maxf(0, s.gap))
func camera(rdt: float) -> void:
	var c := Vector3.ZERO; var l := Vector3.ZERO; var P := me.position; var roll := 0.0
	if mode == "menu" or mode == "load": var wide := aspect > 1.1; var dz := 3.5 if wide else maxf(4.95, 1.25 / (tan(deg_to_rad(31)) * aspect)); var y := 1.02 if wide else .8 + (dz - 4.95) * .1; c = Vector3(sin(menu_t * .2) * .18, y + .25, dz); l = Vector3(0, y, 0)
	elif mode == "run": c = Vector3(P.x * .45, cam_y + sin(clock * 60) * s.shake * .25, cam_z).rotated(Vector3.UP, cam_yaw); l = Vector3(P.x * .3, 1, -12).rotated(Vector3.UP, cam_yaw)
	else:
		if events.dcam: var a := events.dcam; c = events.spot + Vector3(a[0], 0, a[2]); c.y = a[1]; l = events.spot + Vector3(a[3], 0, a[5]); l.y = a[4]
		else: var up := minf(P.y, 6) if events.kind == "owl" else 0.0; c = Vector3(P.x * .5 + 1.6, 3.2 + up * .6, P.z + 6.5); l = Vector3(P.x, 1 + up, P.z - 1)
		if mode == "over": c = (c - l).rotated(Vector3.UP, sin(clock * .25) * .35) + l   # slow drift around the scene behind the game-over card
	if s.shake > 0 and mode != "run": s.shake = maxf(0, s.shake - rdt); c.x += sin(clock * 70) * s.shake * .3
	var k := 1 - exp(-6 * rdt); cam.position = cam.position.lerp(c, minf(1, k * 3) if mode == "run" else k); look = look.lerp(l, minf(1, k * 3))
	if mode == "run":   # speed feel: wider lens and speed lines as you go faster, a kick on close calls, a lean into turns
		s.fov_kick = maxf(0, s.fov_kick - rdt * 1.5); s.q_zoom = maxf(0, s.q_zoom - rdt * 1.4); var f := 62 + minf(9, (s.v - 14) * .4) + s.fov_kick * 6 - sin(minf(1, s.q_zoom) * PI) * 9; cam.fov += (f - cam.fov) * minf(1, rdt * 4); roll = cam_yaw * .06; ui.speed(clampf((s.v - 21) / 16, 0, .55))
	else: cam.fov = 62; ui.speed(0)
	if cam.position.distance_to(look) > .01: cam.look_at(look); cam.rotate_object_local(Vector3.BACK, roll)
