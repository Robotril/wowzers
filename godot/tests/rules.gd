extends Node
# Plays the game by itself and checks the rules. Run: godot --headless --fixed-fps 60 --path godot res://tests/rules.tscn -- events|turns|shop|hits|hearts|cards|bot|pickups|intro|touch|flags|soak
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
	while not Later.core: await get_tree().process_frame
	g.set_process(false)
	for part in OS.get_cmdline_user_args(): call(part)
	print("finished, wrong: ", bad); get_tree().quit(1 if bad else 0)
func go(n: int) -> void:
	for i in n: g.step(1.0 / 60)
func fresh(th: String) -> void:
	g.home(); Save.map = th; g.start(); g.s.owl_next = 1e9; g.s.boss_at = 1e9; g.s.q_at = 1e9; g.s.inv = 0; g.s.up_at = 1e9; Save.cards = 0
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
					fresh(th); g.s.dist = 60 + rep * 1500; g.s.target = lane; g.s.lane = lane; g.s.hp = 1; g.events.start(); var e := g.events.q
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
	g.home(); Save.coins = 999; g.choose("coco"); g.play(); ok("a locked character can be looked at, not played", g.mode == "menu" and g.me.key == "coco" and not Save.is_open("coco"))
	g.buy(); ok("can't unlock at 999 coins", not Save.is_open("coco") and Save.coins == 999)
	Save.coins = 1260; g.outfit("hula"); ok("its outfits can be tried on", g.me.form == "coco_hula"); g.buy(); ok("unlocks for 1,000 and keeps the try-on", Save.is_open("coco") and Save.coins == 260 and not Save.owns("coco", "hula") and g.trying == "hula")
	g.buy(); ok("then the outfit can be bought", Save.owns("coco", "hula") and Save.coins == 10 and Save.wears("coco") == "hula")
	g.choose("flam"); ok("the other one stays locked", not Save.is_open("flam")); g.choose("coco"); g.play(); ok("and played", g.mode == "run" and g.me.form == "coco_hula"); g.home()
	g.choose("shark"); g.outfit("hat"); g.play()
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
func wardrobe() -> void: wear_all(Data.START)
func wardrobe2() -> void: wear_all(["coco", "flam"])
func wear_all(who: Array) -> void:   # every outfit of every character: worn, standing on the ground, running
	g.home(); Save.coins = 0
	for k in who:
		for o in Data.OUTFITS[k]:
			Save.owned["char:" + k] = 1; Save.owned[k + ":" + o[0]] = 1; g.choose(k); g.outfit(o[0]); var tall := 0.0; go(20); tall = (g.me.global_transform * g.me.skel.transform * g.me.skel.get_bone_global_pose(g.me.idx.Head)).origin.y * g.me.sc; g.play(); var bad := ""; g.jump(); go(40); g.slide(); go(40)
			if g.mode != "run" or g.me.form != Data.form(k, o[0]) or g.me.worn != o[0]: bad = "not worn"
			if is_nan(g.me.body.position.y) or absf(g.me.lowest()) > .35: bad = "not on the ground: %.2f" % g.me.lowest()
			ok("%s %s runs, jumps and slides (head at %.2f) %s" % [k, o[0], tall, bad], bad == ""); g.home()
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
					fresh(th); g.s.gap = .9; g.s.dist = fast; go(10); g.s.hp = 3; g.world.clear_near(-1e9); var o: Dictionary = g.world.take(type, 0, -14)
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
					if not fell or up < 20 or through > .15 or g.s.target != 1 or g.s.hp != 2 or absf(g.s.gap - .6) > .1: out.append("%s %s %s fell=%s up=%d through=%.2f lane=%d gap=%.2f" % [type, "fast" if fast else "slow", "side" if side else "front", fell, up, through, g.s.target, g.s.gap])
		ok("hits on " + th + " " + "; ".join(out), out.is_empty())
func hearts() -> void:   # an event with hearts to spare floors you, costs one heart and the run goes on. On the last heart it ends, and a phone card brings you back from every ending
	for th in ["beach", "pigs", "street", "ocean", "junk", "wreck"]:
		var good := 0; var n := 0
		for lane in [-1, 0, 1]:
			for rep in 4:
				fresh(th); g.s.dist = 60 + rep * 1500; g.s.target = lane; g.s.lane = lane; g.events.start(); var k: String = g.events.q.kind
				if k == "vine": continue
				var d: float = g.s.dist; n += 1
				for i in 420:
					g.world.clear_near(-1e9); g.s.q_at = 1e9
					if g.events.turning(): g.move(g.leg.allowed[0])
					go(1)
				var fine: bool = g.mode == "run" and g.s.hp == 2 and g.s.dist > d + 25 and not g.s.fall
				good += int(fine)
				if not fine: print("  ", th, " ", k, " mode ", g.mode, " hp ", g.s.hp, " fall ", g.s.fall)
		ok("%s: knocked down by the event and running again %d of %d" % [th, good, n], good == n)
func cards() -> void:
	for k in Data.JOKES:
		fresh("street" if k == "car" else "forest" if k == "vine" else "beach"); Save.cards = 1; go(30); g.world.clear_near(-1e9)
		if k in ["owl", "wall", "sea"]: g.events.die(k)
		else:
			g.s.hp = 1
			for i in 40:
				g.s.dist = 60 + i * 97; g.events.clear(); g.events.start(k)
				if g.events.q and g.events.q.kind == k: break
			if g.events.q == null or g.events.q.kind != k: continue
		var seen := false; var d := -1.0
		for i in 1200:
			if g.mode == "dying": seen = true
			elif seen and d < 0: d = g.s.dist
			if seen and g.mode == "run" and g.events.turning(): g.move(g.leg.allowed[0])
			if d >= 0 and g.s.dist > d + 20: break
			go(1)
		ok("phone card after " + k, seen and g.mode == "run" and Save.cards == 0 and g.s.hp == 3 and g.s.dist > d + 3)
func pickups() -> void:
	for k in Data.UPS:
		fresh("beach"); g.world.clear_near(-1e9); g.world.clear_coins(-1e9); g.s.hp = 2; g.world.add_up(0, -12, k); var b: float = g.s.bonus; var d0: float = g.s.dist; go(90); var s := g.s
		ok("pick up " + k, s.hp == 3 if k == "salad" else s.x2 > 10 and s.bonus - b > (s.dist - d0) * .4 if k == "colada" else s.mag > 8 if k == "magnet" else Save.cards == 1)
	Save.cards = 0; var got := {}; fresh("beach"); g.s.up_at = 0
	for i in 60 * 60:
		g.s.inv = 1; go(1)
		got[g.s.up_at] = true
		if g.events.turning(): g.move(g.leg.allowed[0])
	ok("pickups on the road: %d in %d m" % [got.size(), g.s.dist], got.size() >= 3 and got.size() < 12)
func bot() -> void:   # plays whole runs by the rules, looking at every hit: was something really there? And is there always a coin trail?
	for sd in [3, 4, 5, 6]:
		seed(sd); fresh("mix"); var s := g.s; s.owl_next = 8; s.boss_at = 900; s.q_at = 120; s.up_at = 100; var phantom := 0; var hits_ := 0; var gapd := 0.0; var worst := 0.0; var coins0 := 0; var hp: int = s.hp; var through := 0; var got := {}
		for i in 60 * 75:
			if g.mode != "run": g.mode = "run"; break
			if s.hp < 2: s.hp = 3; hp = 3
			if g.events.turning(): g.move(g.leg.allowed[0])
			elif g.events.prompting(): press(g.events.q.need)
			elif i % 6 == 0 and not s.fall:
				var near: Array = g.world.obs.filter(func(o): return o.m.position.z < -1 and o.m.position.z > -maxf(9, s.v * .55) and o.lane == roundi(s.target) and not o.hit)
				if near and randf() < .93:
					var o: Dictionary = near[0]
					if o.type == "crate": if o.m.position.z > -s.v * .3: g.jump()
					elif o.type == "limbo": if o.m.position.z > -s.v * .3: g.slide()
					else: press("left" if o.lane > -1 and randf() < .5 or o.lane == 1 else "right")
				elif not near:
					var c: Array = g.world.coins.filter(func(q): return q.got < 0 and q.z < -6 and q.z > -14)
					if c: var l := roundi(c[0].x / Data.LW); if l != roundi(s.target): press("left" if l < s.target else "right")
			var was_fall: bool = not s.fall.is_empty(); go(1)
			if not s.fall.is_empty() and not was_fall:
				hits_ += 1; var real: bool = (s.fall.o and absf(s.fall.o.m.position.z) < 2.5) or g.world.obs.any(func(o): return o.hit and absf(o.m.position.z) < 3) or (g.events.q and g.events.q.hurt) or (g.owl.position.distance_to(g.me.position) < 2.6)
				if not real: phantom += 1; print("  nothing there at ", s.dist, " owl ", g.owl.position, " st ", s.owl_st)
			var cn: Array = g.world.coins.filter(func(q): return q.got < 0 and q.z < 0 and q.z > -30).map(func(q): return -q.z)
			if s.hang != s.hang and not g.events.q and g.world.corner_z() < -34 and s.leg_t + 1.5 < s.t: cn.append(0.0); cn.append(30.0); cn.sort(); for j in cn.size() - 1: worst = maxf(worst, cn[j + 1] - cn[j])
		ok("run %d: %d m, %d hits, %d of them phantom, widest coin gap %.0f m, %d coins" % [sd, s.dist, hits_, phantom, worst, s.coins], phantom == 0 and worst < 16)
func intro() -> void:   # the first-run lesson with clumsy players: every fall has its obstacle there and in sight, and corners never leave the lesson waiting for something that is gone
	for sd in 12:
		seed(sd); Save.lesson_done = false; g.start(true); var s := g.s; var bad := 0; var falls := 0; var turned := 0; var leg = g.leg; var n := 0; var rate: float = [.01, .03, .06][sd % 3]; var idle := 0
		while g.lesson and n < 60 * 240 and g.mode == "run":
			n += 1
			if not s.fall and randf() < rate: press(["left", "right", "jump", "slide"].pick_random())
			if g.events.turning() and randf() < .1: g.move(g.leg.allowed[0])
			var was: bool = not s.fall.is_empty(); go(1); s = g.s
			if g.leg != leg: leg = g.leg; turned += 1
			if g.lesson and g.lesson.step in [1, 2, 3]:
				var o: Dictionary = g.lesson.o
				if o and not s.fall and o not in g.world.obs: bad += 1
			if not s.fall.is_empty() and not was:
				falls += 1
				if not g.world.obs.any(func(o): return o.hit and o.m.visible and absf(o.m.position.z) < 2 and absf(o.m.position.x - s.lane * Data.LW) < 2): bad += 1
		ok("lesson %d: %d falls, %d corners, %d bad, %d s" % [sd, falls, turned, bad, n / 60], bad == 0 and (not g.lesson or g.mode != "run"))
func touch() -> void:   # swipes from a finger with any number (an iPhone counts up from a large one), and a tap on the character
	for id in [0, 1, 1833472913]:
		fresh("beach"); g.s.q_at = 1e9; g.s.owl_next = 1e9; swipe(id, Vector2(60, 0)); var a: float = g.s.target; swipe(id, Vector2(-60, 0)); swipe(id, Vector2(-60, 0)); var b: float = g.s.target; swipe(id, Vector2.ZERO); go(3); ok("finger %d moves and jumps" % id, a == 1 and b == -1 and g.s.h > 0)
		fresh("beach"); swipe(id, Vector2(0, 60)); ok("finger %d slides" % id, g.s.slide > 0)
	g.home()
	for k in Data.ORDER:
		g.choose(k); go(90); var y0 := g.me.rotation.y; g.spin(); var far := 0.0; var t := 0
		while g.spin_l > 0 and t < 600: go(1); t += 1; far = maxf(far, absf(g.me.rotation.y - y0))
		ok("%s turns all the way round in %.1f s" % [k, t / 60.0], far > 6.2 and absf(g.me.rotation.y - y0) < .02 and t > 180 and t < 360)
func swipe(id: int, by: Vector2) -> void:
	var e := InputEventScreenTouch.new(); e.index = id; e.position = Vector2(200, 400); e.pressed = true; g._input(e)
	if by: var d := InputEventScreenDrag.new(); d.index = id; d.position = Vector2(200, 400) + by; g._input(d)
	var u := InputEventScreenTouch.new(); u.index = id; u.position = Vector2(200, 400) + by; u.pressed = false; g._input(u)
func flags() -> void:   # the festival banner lies across your lane at the moment it hits you, from either side
	var seen := {}; seed(2)
	for i in 40:
		fresh("junk"); go(20); g.s.hp = 3; g.events.start(); var q = g.events.q
		if q.kind != "banner" or seen.has(q.side): continue
		while not g.s.fall and g.mode == "run": go(1)
		var tip: Vector3 = q.n.arm.global_transform * Vector3(0, 0, -6.6); seen[q.side] = signf(tip.x) != signf(q.side) and absf(tip.z) < 2
	ok("the banner is across the road when it hits, from both sides", seen.get(-1, false) and seen.get(1, false))
