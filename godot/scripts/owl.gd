class_name Owl
extends Node3D
# The Chickcharney. It chases, and every so often picks a move based on how bold it is. Its wings, legs and head are bent by the shader.
enum { X, Y, Z, RY, W0, W1, L0, L1, HZ }
var g: Game; var v := PackedFloat32Array([0, 0, 9, 0, -.2, .2, 0, 0, .35]); var raw := PackedFloat32Array(); var shown := PackedFloat32Array(); var off := PackedFloat32Array(); var key := ""
var rig := Node3D.new(); var head := Node3D.new(); var mat: ShaderMaterial; var ring := MeshInstance3D.new(); var ring_mat: ShaderMaterial
func setup(game: Game) -> void:
	g = game; var info: Dictionary = g.world.prop_info.owl; add_child(rig); rig.scale = Vector3.ONE * .6
	var m := MeshInstance3D.new(); m.mesh = load("res://assets/props/owl.res"); m.extra_cull_margin = 6; rig.add_child(m); mat = m.mesh.surface_get_material(0)
	head.rotation_order = EULER_ORDER_XYZ; rig.add_child(head); head.position = Vector3(info.head[0], info.head[1], info.head[2])
	var q := QuadMesh.new(); var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/glow.gdshader"); q.material = gm
	for e in info.glow: var s := MeshInstance3D.new(); s.mesh = q; s.position = Vector3(e[0], e[1], e[2]); s.scale = Vector3.ONE * e[3]; s.cast_shadow = 0; head.add_child(s)
	add_child(g.world.blob(3.2, .13)); var tm := TorusMesh.new(); tm.inner_radius = .55; tm.outer_radius = .85; tm.rings = 32; tm.ring_segments = 3; ring.mesh = tm; ring.scale.y = .02
	ring_mat = g.world.flat_mat(0xff3b3b); ring.material_override = ring_mat; ring.cast_shadow = 0; ring.visible = false; g.world.add_child(ring); raw = v.duplicate(); shown = v.duplicate(); off.resize(9)
func place(z: float) -> void: v = PackedFloat32Array([0, 0, z, 0, -.2, .2, 0, 0, .35]); raw = v.duplicate(); shown = v.duplicate(); off.fill(0); key = ""; apply()
func apply() -> void:
	position = Vector3(v[X], v[Y], v[Z]); rotation = Vector3(0, v[RY], 0); var hy := PI - v[RY]; head.rotation = Vector3(0, hy, v[HZ])
	mat.set_shader_parameter("wing", absf(v[W1])); mat.set_shader_parameter("head", Vector2(hy, v[HZ])); mat.set_shader_parameter("legs", Vector2(v[L0], v[L1]))
func bold() -> float: return minf(1, g.s.dist / 3000)
func brain(dt: float) -> void:
	var s := g.s; s.owl_t += dt
	if s.boss: return boss(dt)
	if s.owl_st != "chase" or s.t < s.owl_next or g.events.prompting() or g.events.turning(): return
	var b := bold(); var r := randf() * (2.3 + b); var act := "swoop" if r < 1 else "feint" if r < 1.6 else "stalk" if r < 1.9 + b * .3 else "dive"; s.owl_st = act; s.owl_t = 0; s.owl_lane = roundi(s.target)
	match act:
		"swoop": s.gap = maxf(.1, s.gap - .15); Sound.creep(); Sound.play("hoot"); Save.buzz(20)
		"feint": Sound.play("hoot")
		"dive": warn()
func warn() -> void: Sound.creep(); Sound.play("screech"); g.ui.hint("The Chickcharney is diving. Move!", 1.4); Save.buzz(40)
func finish() -> void: var s := g.s; s.owl_st = "chase"; s.owl_t = 0; s.owl_next = s.t + maxf(6, 16 - bold() * 8) + randf() * 5; ring.visible = false
func strike(lane: int) -> void: # the dive: a red target appears on your lane, the owl climbs ahead, then plunges; be elsewhere when it lands
	var s := g.s
	if absf(s.lane - lane) < .5 and s.inv <= 0 and s.swing <= 0 and not s.fall:
		s.shake = .45; Sound.play("screech"); Sound.play("hit_body"); Save.buzz(45)
		if not g.hurt(): g.events.die("owl"); return
		g.floored("back"); g.ui.pow_word("GOTCHA!")
	elif not s.fall: g.near_miss()
func start_boss() -> void:
	var s := g.s; s.boss = {"t": 0.0, "next": 2.0, "n": 0, "dive": -1.0, "hit": false, "whistle": false, "lane": 0}; ring.visible = false; s.owl_st = "chase"
	g.world.clear_near(-70); Sound.creep(); Sound.play("hoot"); g.ui.pow_word("BOSS!"); g.ui.zone("Here comes the Chickcharney", 2.4); Save.buzz(60)
func boss(dt: float) -> void:
	var s := g.s; var b: Dictionary = s.boss; b.t += dt
	if b.t > 15: s.boss = {}; ring.visible = false; s.bonus += 200; s.gap = .9; s.boss_at = s.dist + 2000; finish(); g.ui.zone("You shook it off. +200 m", 2.4); Sound.play("ok"); return
	if b.dive < 0 and b.t > b.next: b.dive = 0.0; b.lane = roundi(s.target); b.n += 1; Save.buzz(15); Sound.play("screech")
	if b.dive >= 0:
		b.dive += dt; var tele := maxf(.6, 1 - b.n * .04)
		if b.dive > tele - .3 and not b.whistle: b.whistle = true; Sound.play("dive")
		if b.dive > tele + .26 and not b.hit: b.hit = true; strike(b.lane)
		if s.boss and b.dive > tele + .6: b.dive = -1.0; b.hit = false; b.whistle = false; b.next = b.t + maxf(1, 2.2 - b.n * .08); ring.visible = false
func ss(k: float) -> float: return Data.smooth(0, 1, k)
func flap(f := 1.0) -> void: v[W0] = -1.3 - sin(g.s.t * 18) * .9 * f; v[W1] = 1.3 + sin(g.s.t * 18) * .9 * f; v[L0] = .9; v[L1] = .9
func pose(dt: float) -> void:   # every move flows out of the last one: turns, flight paths and wings carry over
	v = raw.duplicate(); var s := g.s; var st := s.owl_st; var bs := not s.boss.is_empty() and g.mode == "run"; move(dt)
	if bs or st not in ["chase", "stalk"]: v[Y] -= sin(s.t * 18) * .12   # body lifts on each downbeat
	var k := ("bossdive" if bs and s.boss.dive >= 0 else "boss") if bs else st; var tau := (.14 if k == "bossdive" else .4) if bs else .22 if st == "chase" else .16; var f := exp(-dt / tau); var cut := k != key; key = k; raw = v.duplicate()
	for i in 9:
		if cut: off[i] = shown[i] - v[i]
		off[i] *= f; v[i] += off[i]
	shown = v.duplicate(); apply()
func mark(lane: float, z: float, k: float) -> void: ring.visible = true; ring.position = Vector3(lane * Data.LW, .035, z); var q := 1 + sin(g.s.t * 18) * .12; ring.scale = Vector3(q, .02, q); ring_mat.set_shader_parameter("u_op", .45 + k * .45)
func put(x: float, y: float, z: float) -> void: v[X] = x; v[Y] = y; v[Z] = z
func move(dt: float) -> void:
	var s := g.s; var z := 2.4 + s.gap * 8; var lx := s.lane * Data.LW; var t := s.owl_t
	if s.boss and g.mode == "run":   # boss: hovers ahead of you facing back, then dives through your lane
		var b: Dictionary = s.boss; v[RY] = PI; flap(.8)
		if b.dive >= 0:
			var tele := maxf(.6, 1 - b.n * .04); var k: float = b.dive / tele; mark(b.lane, -.4, minf(1, k))
			if k < 1: put(b.lane * Data.LW, 4.2 - k * .8, -9 + k * 2)
			else: var d := minf(1, (b.dive - tele) / .35); var e := ss((b.dive - tele - .35) / .25); put(b.lane * Data.LW, 3.4 - d * 3 + e * 4, -7 + d * 9 + e * 5)
		else: put(sin(s.t * 1.3) * 2.4, 3.6 + sin(s.t * 2.6) * .4, -9)
		return
	if g.mode == "run" and s.owl_st != "chase":
		match s.owl_st:
			"swoop":   # sweeps low over your head to the road ahead and circles back
				var k := minf(1, t / 2.6)
				var a := sin(k * PI)
				put(lx + sin(k * 6.28) * 2, .2 + a * 3.4, z + (-11 - z) * a)
				v[RY] = PI * ss((k - .3) / .3) * (1 - ss((k - .85) / .15))
				flap()
				if k >= 1:
					finish()
			"feint":   # rears up and lunges, then pulls back: pure intimidation
				var k := minf(1, t / 1.3)
				var a := sin(k * PI)
				put(lx, a * 2.2, z - a * (z - 1.2))
				v[RY] = 0
				flap(1.2)
				if k >= 1:
					finish()
			"stalk":   # drops out of sight and goes quiet... then strikes from above
				if t < 3.5: v[Z] += (16 - v[Z]) * minf(1, dt * 2); v[Y] = 0
				else: s.owl_st = "dive"; s.owl_t = 0; s.owl_lane = roundi(s.target); warn()
			"dive":
				var tele := maxf(.8, 1.3 - bold() * .4)
				if t < tele: var k := t / tele; mark(s.owl_lane, -1.5, k); put(s.owl_lane * Data.LW, 5 * ss(k * 1.8), z + (-6 - z) * ss(k * 1.25)); v[RY] = PI; flap()
				else:
					if not s.owl_whistle: s.owl_whistle = true; Sound.play("dive")
					var d := minf(1, (t - tele) / .3)
					if d < 1:
						mark(s.owl_lane, -1.5, 1)
					else: ring.visible = false
					var e := ss((t - tele - .3) / .6); put(s.owl_lane * Data.LW, 5 - d * 4.4 + sin(e * PI) * 3.6 - e * .6, -6 + d * 4.5 + e * (z + 1.5)); v[RY] = PI * (1 - ss(e * 1.4 - .4)); flap(.3 + e * .7)
					if d >= 1 and not s.owl_hit: s.owl_hit = true; strike(s.owl_lane)
					if t > tele + .9: s.owl_hit = false; s.owl_whistle = false; finish()
		return
	var p := s.ph * .92; v[RY] = 0; v[Z] += (z - v[Z]) * minf(1, 6 * dt); v[Y] += (0 - v[Y]) * minf(1, 6 * dt); v[X] += (lx - v[X]) * minf(1, 3 * dt)
	var sw := sin(p); v[L0] = sw * .8; v[L1] = -sw * .8; v[W0] = -.15 - absf(sw) * .5; v[W1] = .15 + absf(sw) * .5; v[HZ] = .35 + sin(s.t * 3) * .12; v[Y] = maxf(v[Y], absf(sw) * .12)
