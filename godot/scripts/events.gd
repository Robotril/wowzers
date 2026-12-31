class_name Events
extends Node3D
# Quick-time events: one threat per stretch, in slow motion, answered with one move. They are physical: your input moves you,
# and what happens is decided by where you are when the threat arrives. Also every way to be knocked out.
const KEY := {"shark": "", "crab": "Jump!", "vine": "Grab the vine!", "banner": "Slide!", "mast": "Jump the mast!"}
const POW := {"shark": "CHOMP!", "crab": "PINCH!", "car": "BAM!", "wall": "BONK!", "banner": "WHACK!", "mast": "BONK!", "pig": "OINK!", "vine": "SPLOOSH!", "owl": "GOTCHA!"}
class Q:
	var kind := ""; var need := ""; var o: Node3D; var n := {}; var side := 0; var open := 0; var lane := 0; var z0 := 0.0; var phase := "prompt"; var t := 0.0; var buffer := ""; var grab_req := false; var grab := false; var released := false; var landed := false; var breach := false; var from := Vector3.ZERO; var splashed := false; var beast: ShaderMaterial; var hurt := false; var honk := false
var g: Game; var q: Q = null; var tq := ""; var made := {}
var kind := ""; var t := 0.0; var spot := Vector3.ZERO; var dcam := []; var once := {}

func prompting() -> bool: return q != null and q.phase == "prompt"
func turning() -> bool: return tq == "prompt"
func ground(o: Node3D) -> void: o.position.y = 0
func things(k: String) -> Dictionary:   # built once, then put back to its starting pose each time
	if not made.has(k):
		var o: Node3D = g.world.scene("things/" + k).instantiate(); add_child(o); var all := [o]; all.append_array(o.find_children("*", "Node3D", true, false)); var at := []; var n := {}
		for c in all: c.rotation_order = EULER_ORDER_XYZ; at.append([c, c.transform]); n[String(c.name)] = c
		made[k] = {"o": o, "at": at, "n": n}
	for a in made[k].at: a[0].transform = a[1]
	made[k].o.visible = true; return made[k]
func clear() -> void:
	if q: q.o.visible = false
	q = null; tq = ""; once = {}

# ---------- the events ----------
func start(force := "") -> void:
	var s := g.s; var k: String = force if force else Data.EVENTS[g.leg.theme]; var Z := -15.0; g.world.clear_near(-48); var e := Q.new(); e.kind = k; e.lane = roundi(s.target); var d := things(k); e.o = d.o; e.n = d.n
	match k:
		"shark", "pig":
			e.side = [-1, 1].pick_random() if e.lane == 0 else e.lane; e.need = "right" if e.side < 0 else "left"; e.o.position = Vector3(e.side * (9.0 if k == "shark" else 7.5), -2.0 if k == "shark" else 0.0, Z)
		"car":   # the car comes from the side you are steering away from, so the prompt and the way out always agree
			e.open = [e.lane - 1, e.lane + 1].filter(func(l): return l >= -1 and l <= 1).pick_random(); e.need = "left" if e.open < e.lane else "right"; e.side = 1 if e.open < e.lane else -1; e.o.position = Vector3(e.side * 8.5, 0, Z); e.o.rotation.y = e.side * PI / 2; Sound.play("skid")
		"crab": e.need = "jump"; e.o.position = Vector3(e.lane * Data.LW, -1.9, Z)
		"banner": e.need = "slide"; e.side = [-1, 1].pick_random(); e.o.position = Vector3(e.side * 3.6, 0, Z); e.n.arm.rotation.y = PI
		"mast": e.need = "jump"; e.side = [-1, 1].pick_random(); e.o.position = Vector3(e.side * 3.7, 0, Z)
		"vine": e.need = "jump"; e.o.position = Vector3(0, 0, Z - 2)
	if k in ["shark", "crab"]: e.beast = load("res://assets/mat/" + ("reefshark" if k == "shark" else "crab") + ".tres")
	var way: int = e.open if k == "car" else e.lane - e.side if k in ["shark", "pig"] else e.lane; g.world.clear_ups(-22, -9)   # the coins move over and show the way out
	for c in g.world.coins:
		if c.got < 0 and c.z < -5 and c.z > -48:
			if (c.z < Z + .5 and c.z > Z - 8.5) if k == "vine" else (k in ["crab", "mast"] and absf(c.z - Z) < 2.4): c.out = .001
			else: c.tx = (way if c.z < -8 else e.lane) * Data.LW
	e.z0 = e.o.position.z; q = e; s.ts = .32 + minf(.22, s.dist * .00007)   # less slow motion the further you get
	var label: String = KEY.get(k, "")
	if label == "":
		label = ("Swerve " if k == "car" else "Dodge ") + e.need + "!"
	g.ui.prompt(e.need, label, g.ui.how(e.need)); Save.buzz(18); s.q_zoom = 1
func start_turn() -> void:
	var a := g.leg.allowed; var both := a.size() > 1; var d := "either" if both else "left" if a[0] < 0 else "right"; tq = "prompt"; g.s.ts = .5; g.s.q_zoom = .6
	g.ui.prompt("split" if both else d, "Turn left or right!" if both else "Turn " + d + "!", g.ui.how(d)); Save.buzz(15)
func turn_input(d: int) -> void:
	if d not in g.leg.allowed: g.ui.relabel("Other way!"); Save.buzz(8); return
	g.s.pending = d; tq = "ok"; g.s.ts = 1; g.s.q_wins += 1; g.ui.prompt_ok(["Nice!", "Smooth!", "Clean!"].pick_random(), .5); Sound.play("chime"); Save.buzz(10)
func input(a: String) -> void:
	var s := g.s
	if a == "left" or a == "right":
		var nt := clampi(s.target + (-1 if a == "left" else 1), -1, 1)
		if nt != s.target:
			s.target = nt
			s.lane_t = s.t
			Sound.play("swoosh")
	if a == "jump":
		if q.kind == "vine":
			if not q.grab_req: q.grab_req = true; Sound.play("hop"); g.ui.relabel("Reach!")   # you reach for the vine; you catch it when you get to it
		elif q.kind in ["crab", "mast"]: q.buffer = "jump"   # a slightly early jump is held until the right moment
		elif s.h == 0: g.hop()
	if a == "slide":
		if q.kind == "banner": q.buffer = "slide"
		else: s.slide = .7; s.slide_t = s.t; Sound.play("swish")
func win() -> void:
	var s := g.s; q.phase = "ok"; q.t = 0; s.ts = 1; s.q_wins += 1; g.ui.prompt_ok(["Nice!", "Smooth!", "Too easy!", "Clean!"].pick_random(), .65); Sound.play("chime"); Save.buzz(12)
	s.q_at = s.dist + maxf(55, 95 - s.dist * .01) + randf() * 60   # events come round more often as the run goes on
const OUCH := {"shark": ["chomp", "snap"], "crab": ["snap", "thud"], "car": ["thud", "hit_barrier"], "banner": ["hit_fringe", "ooh"], "mast": ["hit_spar"], "pig": ["hit_pig", "thud"]}
const NEAR := {"shark": -1.3, "crab": -.9, "car": -1.35, "pig": -1.0, "mast": -.35, "banner": -.45}
func fail() -> void:
	var s := g.s; g.ui.hide_prompt(); s.ts = 1; var k := q.kind
	if k == "vine" or not g.hurt(): q.phase = "fail"; s.hp = 0; g.ui.life(); die(k); return   # there is no getting up from the bottom of a swamp
	q.phase = "ok"; q.hurt = true; q.t = 0; s.shake = .5; Save.buzz(70); g.ui.pow_word(POW[k]); OUCH[k].map(func(n): Sound.play(n)); s.q_at = s.dist + maxf(55, 95 - s.dist * .01) + randf() * 60
	if k == "mast": g.floored(["flip", "face"].pick_random(), {"m": q.o, "type": "crate", "bx": 4.0, "bz": .3, "top": .55})
	else: g.floored("back")
	if k == "car" or (k != "crab" and randf() < .5): g.bystander(k == "car")
func safe() -> bool:
	var s := g.s; var lane := roundi(s.lane)
	match q.kind:
		"shark", "pig": return (lane - q.lane) * q.side < 0   # moving towards it is no escape
		"car": return (lane - q.open) * q.side <= 0
		"crab": return s.h > .45 or lane != q.lane
		"mast": return s.h > .45
		"banner": return s.slide > 0
	return false
func contact() -> void:   # the threat has reached you: are you somewhere safe? With hearts to spare you have until it actually touches you
	if safe(): win()
	elif g.s.hp > 1 and q.kind != "vine": q.phase = "hit"; g.s.ts = 1
	else: fail()
func nose(vx: float, vy: float) -> void: q.o.rotation.z = -q.side * atan2(vy, absf(vx))   # the body follows the path it is flying
func update(dt: float, sp: float) -> void:
	if not q: return
	var s := g.s; var o := q.o; var n := q.n; o.position.z += sp * dt; q.t += dt; var p := minf(1, (o.position.z - q.z0) / (-2.6 - q.z0)); var pr := q.phase == "prompt"
	if q.phase == "hit":
		if safe(): win()
		elif o.position.z >= NEAR[q.kind]: o.position.z = NEAR[q.kind]; fail()
		if g.mode != "run": return
	var lx := q.lane * Data.LW; var H := PI / 2
	if pr: g.ui.ring(p)
	match q.kind:
		"shark":
			if pr:
				var dx := q.side * 10 - lx; o.position.x = q.side * 10 - dx * p; o.position.y = -2 + sin(p * H) * 3.4; nose(dx, cos(p * H) * 5.3); n.body.rotation.y = q.side * (H + .3); n.body.rotation.z = q.side * (.2 - p * .3); n.jaw.rotation.x = .2 + p * .6
				if not q.breach and o.position.y > -1.3: q.breach = true; g.world.splash(Vector3(o.position.x, -.7, o.position.z), 0xe8fbff, 20, true, 1.6); Sound.play("breach")
			elif q.phase == "ok":   # missed you: it sails on over the sand and dives into the water beyond the foam
				if q.from == Vector3.ZERO: q.from = o.position
				var k := minf(1, q.t); var x1 := -q.side * 11.0; var z1 := -15.0 if g.aspect < 1 else -7.0; var vy := 3.4; var gr := q.from.y + vy + 2.1   # tall screens see less to the sides, so it lands further ahead there
				o.position = Vector3(q.from.x + (x1 - q.from.x) * k, q.from.y + vy * q.t - gr * q.t * q.t, q.from.z + (z1 - q.from.z) * k * k * (3 - 2 * k) + 4.8 * k * (1 - k) * (1 - k)); nose(x1 - q.from.x, vy - 2 * gr * q.t)
				n.body.rotation.y = q.side * (H + .3 - .75 * Data.smooth(0, .8, k)); n.body.rotation.z = q.side * (-.1 - k * .5); n.jaw.rotation.x = .05
				if not q.splashed and o.position.y < -.5: q.splashed = true; var at := Vector3(o.position.x, -.7, o.position.z); g.world.splash(at, 0xe8fbff, 30, true, 2.2); g.world.splash(at, 0xffffff, 12, false, 1.3)
				if k >= 1: o.visible = false; o.position.z = 17   # under water: done
		"pig":
			if pr: o.position.x = q.side * 7.5 + (lx - q.side * 7.5) * minf(1, p * 1.05)
			elif q.phase == "ok": o.position.x -= q.side * (5.5 if q.hurt else 5 * maxf(0, 1 - q.t * 5)) * dt   # skids to a halt where you were
			o.rotation.y = q.side * H; n.p.position.y = absf(sin(s.t * 16)) * .25; n.p.rotation.x = sin(s.t * 16) * .08
		"car":   # skids in and stops just short of the open lane
			var e := 1 - pow(1 - minf(1, p * 1.6), 3) if pr else 1.0; var bx := q.open * Data.LW + q.side * 2.95; o.position.x = q.side * 8.5 + (bx - q.side * 8.5) * e + (q.side * 9 * pow(maxf(0, q.t - .55), 2) if q.hurt else 0.0); o.rotation.y = q.side * H * (1 - e) - q.side * H * e + sin(e * PI) * .4 * q.side
			if q.hurt and not q.honk and q.t > .5: q.honk = true; Sound.play("honk")
		"crab": o.position.y = minf(0, o.position.y + dt * 3); claws(.2 + maxf(0, sin(s.t * 14)) * .6); o.position.x += ((-5.0 if q.lane > 0 else 5.0) * dt if q.t > .3 else 0.0) if q.hurt else sin(s.t * 6) * dt * 1.5
		"banner":
			var a := minf(1, p * 1.1); n.arm.rotation.y = PI - q.side * a * H   # from beside you to right across the road, whichever side the pole is on
			if q.phase == "ok": n.arm.rotation.y += -q.side * minf(1.5, q.t * 3)
		"mast":
			var a := minf(1, pow(maxf(0, p) * 1.25, 2.2)); n.p.rotation.z = q.side * a * H
			if a >= 1 and not q.landed: q.landed = true; Sound.play("thud"); s.shake = .25; Save.buzz(15)
		"vine":   # once you reach it you hang from its tip and swing across the gap like a pendulum, letting go on the far side
			var L := 4.8; var pz := o.position.z
			if not q.grab and q.phase != "fail":
				if not q.released: n.vine.rotation.x = sin(s.t * 1.5) * .12
				if q.grab_req and not q.released and pz > -3.6 and pz < 3:
					q.grab = true
					n.vine.position.x = roundi(s.lane) * Data.LW
					s.target = roundi(s.lane)
					s.swing = 1
					Sound.play("whoosh")
					Save.buzz(15)
					if pr:
						win()
			if q.grab:
				var th := asin(clampf(pz / L, -1, 1)); n.vine.rotation.x = th; s.hang = maxf(.2, 7.6 - L * cos(th) - 2.25); s.hang_a = th
				if pz > 3.6: q.grab = false; q.released = true; s.swing = 0; s.hang = NAN; s.vy = 5; s.vy0 = 5
			elif q.released: n.vine.rotation.x += (0 - n.vine.rotation.x) * minf(1, dt * 2)
	if q.phase == "prompt":
		if q.buffer == "jump" and p >= .55 and s.h == 0: q.buffer = ""; g.hop(11.5)
		if q.buffer == "slide" and p >= .7: q.buffer = ""; s.rolling = false; s.slide = 1.2; s.slide_t = s.t; Sound.play("swish")
		if p >= 1:
			if q.kind == "vine": fail()
			else: contact()
	if q and q.phase == "ok" and o.position.z > 16: o.visible = false; q = null
func claws(a: float) -> void: q.n["pin-1"].rotation.z = -a; q.n["pin1"].rotation.z = a
func beasts() -> void:   # the shark's jaw and tail and the crab's claws and legs are moved by the graphics chip
	if q and q.beast: q.beast.set_shader_parameter("bt", g.s.t); q.beast.set_shader_parameter("act", q.n.jaw.rotation.x if q.kind == "shark" else absf(q.n.pin1.rotation.z))

# ---------- knock-outs: each one has its own animation, camera cut and impact word ----------
func die(k: String) -> void:
	if g.mode != "run": return
	Later.art(k); g.mode = "dying"; kind = k; t = 0; once = {}; var s := g.s; g.me.visible = true; g.owl.ring.visible = false; s.boss = {}; g.ui.hide_prompt(); g.ui.cue(""); g.ui.hint(""); s.ts = 1; spot = g.me.position; Save.buzz(90); Sound.duck(.4, 2)
	var sd := (q.side if q.side else 1) if q else 1   # camera cuts to a side view so you can see what got you
	dcam = {"shark": [-sd * 4.2, 2.6, 5.2, sd * 1.2, 1, -1], "crab": [2.6, 1.3, 2.9, .2, .6, -.4], "car": [5.8, 2.6, 3.4, 0, 1, .5], "pig": [sd * .6, 2.5, 6.6, -sd * .9, .9, 0], "banner": [3.4, 2.4, 4.2, 0, 1.2, -.8], "mast": [3.6, 2.2, 3.6, 0, .8, -1]}.get(k, [])
	match k:
		"owl": s.gap = 0; Sound.play("hoot"); Sound.creep(); g.ui.pow_word(POW.owl)
		"wall": s.shake = .5; Sound.play("thud"); Sound.play("hit_plank")
		"car": Sound.play("skid")
func first(k: String) -> bool:
	if once.has(k): return false
	once[k] = true; return true
func hit(snd: Array) -> void:
	if first("hit"):
		g.ui.pow_word(POW[kind])
		snd.map(func(x): Sound.play(x))
		Save.buzz(70)
		g.s.shake = maxf(g.s.shake, .35)
func stars(snd := false) -> bool:
	if not first("stars"): return false
	g.world.dizzy(g.me)
	if snd:
		Sound.play("thud")
	return true
func spin(x: float, y: float, z: float, a: float, ax: String) -> void:   # a body in the air spins about its middle, not its feet
	var c := .95
	var P := g.me
	if ax == "x":
		P.rotation.x = a
	else: P.rotation.z = a
	P.position = Vector3(x + (c * sin(a) if ax == "z" else 0.0), y - c * cos(a), z - (c * sin(a) if ax == "x" else 0.0))
func near(v: float) -> float: return minf(1, v)
func update_death(dt: float) -> void:
	t += dt; var s := g.s; var P := g.me; var m := P; var o: Node3D = q.o if q else null; var n: Dictionary = q.n if q else {}; var sd := (q.side if q.side else 1) if q else 1; var H := PI / 2
	match kind:
		"owl":
			var w := g.owl
			if t < .35: w.v[0] += (P.position.x - w.v[0]) * near(dt * 14); w.v[1] += -w.v[1] * near(dt * 14); w.v[2] += (P.position.z + .4 - w.v[2]) * near(dt * 14); w.v[4] = -1.6; w.v[5] = 1.6
			else:
				var k := t - .35; w.v[1] = k * k * 3 + k * 2; w.v[2] -= dt * 3; w.v[4] = -1.2 - sin(t * 16) * .9; w.v[5] = 1.2 + sin(t * 16) * .9
				P.position = Vector3(w.v[0], maxf(0, w.v[1] - .9), w.v[2] - .2); m.flail(t); P.rotation.x = -.3
			w.apply()
		"wall":
			if t < .12: g.world.scroll(9 * dt)
			if t > .1: hit([])
			var k := near(t / .25); P.scale = Vector3(1 + .25 * (1 - absf(1 - k * 2)), 1, 1 - .55 * maxf(0, 1 - absf(t - .2) * 6))
			if t > .22: m.limp(dt)
			if t > .3: P.rotation.x = minf(1.5, P.rotation.x + dt * (2 + (t - .3) * 14)); P.position.z = spot.z + near((t - .3) * 3) * 1.1; P.position.y = maxf(0, sin(near((t - .3) * 2.5) * PI) * .6) + minf(.14, (t - .3) * .4)   # bounces off and lands flat on the back
			if t > .72: stars(true)
		"vine":
			if t < .5: var d := s.v * dt * (1 - t * 2); g.world.scroll(d); o.position.z += d
			P.position.y -= 6 * t * dt + (dt * 2 if t > .2 else 0.0); P.rotation.x = minf(.7, P.rotation.x + dt * 1.5); m.flail(t)
			if P.position.y < -.2 and first("splash"): g.world.splash(Vector3(P.position.x, -.2, P.position.z), 0x9fc7a6); g.ui.pow_word(POW.vine); Save.buzz(50)
		"shark":
			if t < .2: o.position = o.position.lerp(Vector3(spot.x, 1.1, spot.z - 1.1), near(dt * 14)); n.jaw.rotation.x = 1.0; n.body.rotation.z *= .8; o.rotation.z *= .8   # lunge, jaws wide
			else:
				hit(["chomp", "snap", "growl"]); n.jaw.rotation.x = .05
				if t < .95: o.position.y = 1.1 + sin(t * 8) * .15; n.body.rotation.x = sin(t * 30) * .22; n.body.rotation.y = sd * (H + .3) + sin(t * 24) * .3   # thrash
				else:   # wheels round and leaps back into the water it came from, you in its jaws
					var k := near((t - .95) / .85); var x1 := sd * 10.5; o.position = Vector3(spot.x + (x1 - spot.x) * k, 1.1 + k * 4.6 - k * k * 7.4, spot.z - 1.1 - k * 2.5); dcam[3] = (x1 - spot.x) * k * .8
					n.body.rotation.x *= .8; n.body.rotation.y = sd * (H + .3 - (PI + .3) * Data.smooth(0, .35, k)); n.body.rotation.z *= .9; o.rotation.z = sd * atan2(4.6 - 14.8 * k, 9) * Data.smooth(.1, .4, k)
					if o.position.y < -.6 and first("splash"): g.world.splash(Vector3(o.position.x, -.7, o.position.z), 0xf2b8b8, 28, false, 2.2)
				var f: Vector3 = o.basis * (n.body.basis * Vector3(0, -.1, -1.25)); P.position = o.position + f - Vector3(0, .35, 0); P.rotation = Vector3(0, 0, sd * 1.35); m.flail(t, .6); P.visible = o.position.y > -1.4   # you, held in its jaws
		"crab":
			o.position = o.position.lerp(Vector3(spot.x + .55, 0, spot.z - .85), near(dt * 10))
			if t <= .25: claws(.8)
			else:
				hit(["snap", "chomp"])
				if t < 1.5:   # hop on one foot, clutching the pinched one
					P.position.y = absf(sin(t * 9)) * .45; P.rotation = Vector3(0, sin(t * 4) * .6, sin(t * 9) * .12); m.r[Runner.LEG1].x = .9; m.r[Runner.KNEE1].x = -1.9; m.r[Runner.LEG0].x = sin(t * 18) * .2; m.r[Runner.ARM0] = Vector3(.9, 0, .5); m.r[Runner.ARM1] = Vector3(.9, 0, -.5); m.r[Runner.ELBOW0].x = .3; m.r[Runner.ELBOW1].x = .3; m.r[Runner.HEAD].x = .5; n.pin1.rotation.z = .1
				else: m.limp(dt); P.rotation.x = minf(1.5, P.rotation.x + dt * (2 + (t - 1.5) * 14)); P.rotation.y *= 1 - near(dt * 8); P.position.y += (.14 - P.position.y) * near(dt * 8); stars(true); claws(.2 + maxf(0, sin(t * 16)) * .7); o.rotation.z = sin(t * 10) * .15   # victory dance
		"car":
			if t < .14: o.position = o.position.lerp(Vector3(spot.x, 0, spot.z - 2.35), near(dt * 16)); o.rotation.y += (PI - o.rotation.y) * near(dt * 16)
			elif t < .45: hit(["thud", "hit_barrier"])   # freeze-frame on impact
			else:
				var k := minf(t - .45, 1.0)
				if first("honk"):
					Sound.play("honk")
				spin(spot.x + k * .5, .95 - .8 * k + 6.4 * k * (1 - k), spot.z + k * 2.9, k * 7.85, "x"); P.rotation.z = sin(k * PI) * .35
				if t <= 1.45: m.flail(t, 1 - k * .5)
				else:
					m.limp(dt)
					P.rotation.z = 0
					if stars(true):
						s.shake = .3
		"banner":
			if t > .05: hit(["thud", "ooh"])
			if t < 1: P.rotation.y = PI * 4 * (1 - (1 - t) * (1 - t)); P.position.x = spot.x - sd * t * 1.2; m.flail(t, .5)
			else:
				m.limp(dt)
				P.rotation.y = 0
				P.rotation.x = minf(1.5, P.rotation.x + dt * (1.5 + (t - 1) * 14))
				P.position.y += (.14 - P.position.y) * near(dt * 6)
				if stars():
					g.world.splash(P.position + Vector3(0, .1, 0), 0xff3d6e, 18, true)
		"mast":
			if t < .2: g.world.scroll(s.v * dt * .6); o.position.z += s.v * dt * .6
			else: hit(["hit_spar", "crack"])
			if t > .15: m.limp(dt); P.rotation.x = minf(1.45, P.rotation.x + dt * 6); P.position.z = spot.z - near(t) * 1.4; P.position.y = maxf(0, sin(near(t * 2) * PI) * .5)
			if t > .7: stars()
		"pig":
			if t < .15: o.position.x += (spot.x + sd * .9 - o.position.x) * near(dt * 14)
			else:
				hit(["thud", "hit_pig"]); var k := minf(t - .15, 1.1); var e := k / 1.1
				if e < 1: spin(spot.x - sd * e * 2.6, .95 - .75 * e + 6 * e * (1 - e), spot.z, sd * e * 7.85, "z"); m.flail(t, 1 - e * .5)
				else: m.limp(dt)
				o.position.x -= sd * 3 * dt * maxf(0, 1 - k); n.p.position.y = absf(sin(t * 16)) * .2
				if k >= 1.1 and stars(): g.world.splash(P.position + Vector3(0, .05, 0), 0xfff4dc, 14, true)
			o.rotation.y = sd * H
	if kind == "shark": pass
	if t >= Data.DIE_LEN[kind]:
		if Save.cards > 0: g.revive()
		else: g.over()
