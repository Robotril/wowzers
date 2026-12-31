extends Node
# Plays the game by itself and checks the rules. Run: godot --headless --fixed-fps 60 --path godot res://tests/rules.tscn -- events|turns|shop|soak
var g: Game
var bad := 0
func ok(what: String, good: bool) -> void:
	if not good:
		bad += 1
	print(("ok    " if good else "WRONG ") + what)
func _ready() -> void:
	Save.frozen = true; Save.lesson_done = true; Save.best = 20000; Save.owned = {}; seed(11)
	g = load("res://main.tscn").instantiate(); add_child(g)
	while g.ui.page != "home": await get_tree().process_frame
	g.set_process(false)
	for part in OS.get_cmdline_user_args(): call(part)
	print("finished, wrong: ", bad); get_tree().quit(1 if bad else 0)
func go(n: int) -> void:
	for i in n: g.step(1.0 / 60)
func fresh(th: String) -> void:
	g.home(); Save.map = th; g.start(); g.s.owl_next = 1e9; g.s.boss_at = 1e9; g.s.q_at = 1e9; g.s.inv = 0
func press(need: String) -> void:
	match need:
		"jump": g.jump()
		"slide": g.slide()
		"left": g.move(-1)
		"right": g.move(1)
func events() -> void:   # every event, from every lane: the shown move saves you, doing nothing or going the other way does not
	for th in ["beach", "pigs", "street", "ocean", "junk", "wreck", "forest"]:
		for how in ["shown", "nothing", "away"]:
			var won := 0
			var total := 0
			var agree := true
			for lane in [-1, 0, 1]:
				for rep in 4:
					fresh(th); g.s.dist = 60 + rep * 1500; g.s.target = lane; g.s.lane = lane; g.events.start(); var e := g.events.q
					if e.need in ["left", "right"]: agree = agree and (e.need == "left") == (e.side > 0) and e.need in g.ui.q_label.text
					var side: bool = e.need in ["left", "right"]
					if how == "away" and not side: continue
					go(20)
					if how == "shown": press(e.need)
					elif how == "away": press("left" if e.need == "right" else "right")
					for i in 1500:
						if g.mode != "run" or g.events.q == null: break
						go(1)
					total += 1; won += int(g.mode == "run")
			if total: ok("%s, %s: survived %d of %d%s" % [th, how, won, total, "" if agree else ", PROMPT DISAGREES"], agree and won == (total if how == "shown" else 0))
func turns() -> void:   # corners: the arrow names a way that is open, taking it works, ignoring it ends the run
	var good := 0; var fine := 0; var hit := 0
	for i in 24:
		fresh(["beach", "street", "ocean", "forest", "junk", "wreck"][i % 6])
		while not g.events.turning(): g.world.clear_near(-1e9); g.s.inv = 1; go(1)
		var al: Array = g.leg.allowed.duplicate(); var l := g.ui.q_label.text; var before := g.leg
		good += int("left or right" in l if al.size() > 1 else ("left" if al[0] < 0 else "right") in l)
		g.s.inv = 0
		if i % 3 == 2:
			for n in 400:
				if g.mode == "run": go(1)
			hit += int(g.mode != "run" and g.events.kind == "wall")
		else:
			g.move(al[0])
			for n in 400:
				if g.leg == before and g.mode == "run": g.world.clear_near(-1e9); go(1)
			fine += int(g.leg != before and g.mode == "run")
	ok("corner arrows right %d of 24, turned %d of 16, hit the sign %d of 8" % [good, fine, hit], good == 24 and fine == 16 and hit == 8)
func shop() -> void:
	g.home(); Save.coins = 149; g.outfit("hat"); g.buy(); ok("can't buy at 149 coins", not Save.owns("shark", "hat") and Save.coins == 149)
	Save.coins = 200; g.buy(); ok("buys at 200 and wears it", Save.owns("shark", "hat") and Save.coins == 50 and Save.wears("shark") == "hat")
	for o in Data.OUTFITS.shark:
		if o[0] not in ["hat", "classic"]: g.outfit(o[0])
	g.play(); ok("a try-on comes off when you run", Save.wears("shark") == "hat" and g.me.worn == "hat")
	var n := 0; g.s.owl_next = 1e9; g.s.q_at = 1e9
	for i in 1500:
		for c in g.world.coins:
			if c.z > -9 and c.z < -2 and c.got < 0: g.s.target = roundi(c.x / Data.LW)
		g.s.inv = 1; go(1); n = g.s.coins
		if g.events.turning(): g.move(g.leg.allowed[0])
	ok("picks up coins (%d)" % n, n > 5); var had := Save.coins; g.events.die("wall"); go(400); ok("coins are paid out after the run", g.mode == "over" and Save.coins == had + n)
	Save.lesson_done = false; g.start(); var steps := 0
	for i in 60 * 90:
		if g.lesson.is_empty(): break
		if not g.lesson.done and i % 40 == 0: press(["left", "jump", "slide", "right"][(i / 40) % 4])
		steps = maxi(steps, g.lesson.step); go(1)
	ok("the practice run can be finished (reached step %d)" % steps, Save.lesson_done and g.mode == "run"); Save.lesson_done = true
	Save.frozen = false; Save.coins = 77; Save.pick = "pine"; Save.store(); Save.coins = 0; Save.pick = "shark"; Save._ready(); ok("progress is saved and read back", Save.coins == 77 and Save.pick == "pine"); DirAccess.remove_absolute(Save.FILE); Save.frozen = true
func soak() -> void:   # long runs with random moves and no way to lose: nothing may break, however far you get
	var far := 0
	for th in ["mix", "ocean", "wreck"]:
		fresh(th); g.s.owl_next = 5; g.s.boss_at = 700; g.s.q_at = 100
		for i in 60 * 100:
			g.s.inv = 1
			if g.mode != "run": g.mode = "run"; g.start(); g.s.dist = far + 200
			if g.events.turning(): g.move(g.leg.allowed[0])
			elif g.events.prompting(): press(g.events.q.need)
			elif i % 23 == 0: press(["left", "right", "jump", "slide"].pick_random())
			go(1); far = maxi(far, int(g.s.dist))
	ok("ran %d m" % far, far > 1000)
func hits() -> void:   # running into anything floors you, on every map: you go over low things and off tall ones, never through
	for th in Data.THEMES:
		var out := []
		for type in ["crate", "limbo", "coral"]:
			for fast in [0, 4000]:
				for side in [0, 1]:   # straight on, or changing lanes into it
					fresh(th); g.s.gap = .9; g.s.dist = fast; go(10); g.world.clear_near(-1e9); var o: Dictionary = g.world.take(type, 0, -14)
					if side: g.s.lane = 1; g.s.target = 1
					var through := 0.0; var fell := false; var n := 0; var up := 0; var pressed := false
					while n < 400 and g.mode == "run":
						if side and not pressed and o.m.position.z > -o.bz - (.4 if not fast else 3.2): pressed = true; g.move(-1)
						go(1); n += 1
						if g.s.fall:
							if not fell: g.move(1)   # pressed while down: must be remembered
							fell = true; var z: float = o.m.position.z
							if not o.has("fly") and absf(z) < o.bz and absf(g.s.lane * Data.LW - o.m.position.x) < .5: through = maxf(through, o.top - g.me.lowest())
							elif o.has("fly") and absf(z) < o.bz * .5 and absf(o.m.position.x - g.s.lane * Data.LW) < o.bx * .5 and o.m.position.y < 1: through = 9
						elif fell: up += 1
						if up > 20: break
					if not fell and side: continue   # slipped in just behind it
					if not fell or up < 20 or through > .15 or g.s.target != 1 or absf(g.s.gap - .5) > .2: out.append("%s %s %s fell=%s up=%d through=%.2f lane=%d gap=%.2f" % [type, "fast" if fast else "slow", "side" if side else "front", fell, up, through, g.s.target, g.s.gap])
		ok("hits on " + th + " " + "; ".join(out), out.is_empty())
