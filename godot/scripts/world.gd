class_name World
extends Node3D
# Everything around the runner: road stretches, obstacles, coins, sky, sea, light, wildlife and little effects. The world scrolls past a runner who stays at the origin.
const A := "res://assets/"
const COINS := 150
class Leg:
	var n: Node3D; var theme := ""; var len := 0.0; var jl := 0.0; var allowed := PackedInt32Array(); var arms := {}; var peds := []; var chunks := []
class Fx:
	var o: Node3D; var kind := ""; var t := 0.0; var life := 1.0; var v := Vector3.ZERO; var g := 0.0; var y := 0.0; var big := 1.0; var m: ShaderMaterial; var pool := ""
class Coin:
	var x := 0.0; var y := 0.0; var z := 0.0; var got := -1.0; var out := 0.0; var tx := NAN
var g: Game; var prop_info: Dictionary; var boxes: Dictionary; var extra: Dictionary; var props := {}; var scenes := {}
var legs: Array[Leg] = []; var last_variant := {}; var obs := []; var pool := {}
var coins: Array[Coin] = []; var ups := []; var up_pool := {}; var coin_mm := MultiMesh.new(); var fx: Array[Fx] = []; var fxpool := {}; var mats := {}
var sky := Node3D.new(); var life: Node3D; var sun := DirectionalLight3D.new(); var sea := MeshInstance3D.new(); var sea_m: ShaderMaterial; var sky_m: ShaderMaterial; var stars_m := ShaderMaterial.new(); var stars: MultiMeshInstance3D
var stage: Node3D; var birds: Node3D; var reef: Node3D; var isles: Node3D; var beams: Node3D; var flies: Node3D; var moon: Node3D; var fins: Node3D; var jumpers: Node3D; var caustic := MeshInstance3D.new(); var foam: Material; var isle: Material; var beam: Material
var drift := {}; var water_z := 0.0; var run_z := 0.0; var night := 0.0; var env := {}; var mover := {}; var lod_t := 0; var flat := false; var weather := "sun"; var wet := 1.0

func setup(game: Game) -> void:
	g = game; prop_info = read("props.json"); boxes = read("things.json"); extra = read("life.json")
	foam = load(A + "mat/foam.tres"); isle = load(A + "mat/isle.tres"); beam = load(A + "mat/beam.tres")
	sun.rotation_order = EULER_ORDER_YXZ; add_child(sun); sun.look_at_from_position(Vector3(7, 16, 8), Vector3.ZERO); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 44; sun.directional_shadow_fade_start = .85; sun.shadow_bias = .06; sun.shadow_normal_bias = 1.2; sun.shadow_blur = 1.0
	add_child(sky); sky_m = shader("sky"); sky_m.set_shader_parameter("cl", tex(extra.cloud)); var dome := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 240; sm.height = 480; sm.radial_segments = 32; sm.rings = 16; sm.material = sky_m; dome.mesh = sm; sky.add_child(dome); huge(dome)
	sea_m = shader("sea"); var pm := PlaneMesh.new(); pm.size = Vector2(800, 800); pm.material = sea_m; sea.mesh = pm; sea.position.y = -.7; add_child(sea); huge(sea)
	life = load(A + "life.scn").instantiate(); add_child(life); stage = life.get_node("stage"); birds = life.get_node("birds"); reef = life.get_node("reef"); isles = life.get_node("isles"); beams = life.get_node("beams"); flies = life.get_node("flies"); moon = life.get_node("moon"); fins = life.get_node("fins"); jumpers = life.get_node("jumpers")
	for n in [birds, reef, isles, beams, flies, moon]: life.remove_child(n); n.owner = null; sky.add_child(n)
	for n in isles.get_children(): huge(n)
	for n in jumpers.get_children(): mover[n] = {"t": -randf() * 4, "go": false, "x": 0.0, "z": 0.0, "dx": 0.0}
	for n in birds.get_children(): mover[n] = {"vx": signed(2, 5), "ph": randf() * 6}
	for n in fins.get_children(): mover[n] = {"sp": 6 + randf() * 8, "ph": randf() * 6}
	for n in reef.get_children():
		var k := n.name.rstrip("0123456789")
		mover[n] = {"k": k, "sp": randf_range(.8, 2), "vx": signed(1.5, 4) if k == "fish" else signed(1, 2), "ph": randf() * 6}
		if k == "school":
			mover[n].fish = n.get_children().map(func(f): return [f, randf() * 6.28, .8 + randf() * .8, randf() * .8])
	for n in flies.get_children(): mover[n] = {"t": 0.0, "to": n.position}
	var cm := PlaneMesh.new(); cm.size = Vector2(40, 90); var cs := ShaderMaterial.new(); cs.shader = code("shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;\nuniform sampler2D m : filter_linear_mipmap, repeat_enable; uniform vec2 o; uniform float a = 0.3;\nvoid fragment() { vec4 c = texture(m, UV * vec2(5.0, 11.0) + o); ALBEDO = vec3(1.0); ALPHA = c.a * a; }")
	cs.set_shader_parameter("m", tex(extra.glint)); cm.material = cs; caustic.mesh = cm; caustic.position = Vector3(0, .13, -35); sky.add_child(caustic)
	stars_m.shader = load("res://shaders/stars.gdshader"); stars = many(420, func(i): var a := randf() * TAU; var e := .08 + randf() * 1.3; return [Vector3(cos(a) * cos(e) * 150, sin(e) * 120 + 6, sin(a) * cos(e) * 150 - 40), Color.WHITE], stars_m); sky.add_child(stars)
	drifts("junk", 260, Data.FEST, {"size": .16, "fall": 1.2, "vary": .6, "sway": .6, "swayf": 3.0, "lo": 0.0, "hi": 9.0}, 9); drifts("forest", 90, [0x6a9e3a, 0x9cbf4a, 0xc9a43a, 0x4f7f2a], {"size": .2, "fall": .5, "vary": .6, "sway": .8, "swayf": 1.4, "lo": 0.0, "hi": 7.0}, 9); drifts("sea", 120, [0xffffff, 0xe6fbff], {"size": .14, "fall": -.6, "vary": 1.0, "sway": 0.0, "swayf": 1.0, "lo": -.6, "hi": 1.5}, 22)
	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/rain.gdshader"); drift.rain = many(420, func(_i): return [Vector3(randf_range(-9, 9), randf_range(0, 10), randf_range(-34, 5)), Color.WHITE], rm); sky.add_child(drift.rain); drift.rain.visible = false
	coin_mm.transform_format = MultiMesh.TRANSFORM_3D; coin_mm.mesh = load(A + "things/coin.res"); coin_mm.instance_count = COINS; coin_mm.visible_instance_count = 0; var cn := MultiMeshInstance3D.new(); cn.multimesh = coin_mm; cn.custom_aabb = AABB(Vector3(-9, -2, -250), Vector3(18, 12, 270)); cn.cast_shadow = 0; add_child(cn)
	for k in ["top", "bot", "disk", "cloud", "tint", "sun_col", "sky", "ground", "beam"]: env[k] = Vector3.ONE * .7
	env.merge({"near": 25.0, "far": 110.0, "light": .6, "sun": .9, "amt": 1.0, "disc": Vector2(1, 0)}); environment(100.0)
func load_prop(k: String) -> void:   # a piece of scenery and its lighter copies for further away
	for p in ["", "_lo", "_far"]:
		var f: String = A + "props/" + k + p + ".res"
		if not props.has(k + p) and (p == "" or prop_info[k].get(p.trim_prefix("_"), false)) and ResourceLoader.exists(f): props[k + p] = load(f)
func prop(k: String, p := "") -> Mesh:
	if not props.has(k + p): load_prop(k)
	return props[k + p]
func read(f: String): return JSON.parse_string(FileAccess.get_file_as_string(A + f))
func tex(n: String) -> Texture2D: return load(A + "tex/" + n + ".webp")
func shader(n: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + n + ".gdshader"); return m
var codes := {}   # each small shader is built once and shared
func code(c: String) -> Shader:
	if not codes.has(c): var s := Shader.new(); s.code = c; codes[c] = s
	return codes[c]
func huge(n: GeometryInstance3D) -> void: n.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800); n.cast_shadow = 0
func signed(a: float, b: float) -> float: return randf_range(a, b) * (1 if randf() < .5 else -1)
func flat_mat(hex: int, solid := false) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/gen/basic_nz_shadows_disabled_blend_fog.gdshader"); m.set_shader_parameter("u_color", Data.c3(hex)); m.set_shader_parameter("u_op", 1.0 if solid else .9); return m
func blob(size: float, y: float) -> MeshInstance3D:
	var o := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(size, size); var m := ShaderMaterial.new(); m.shader = code("shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;\nuniform float op = 1.0;\nvoid fragment() { ALBEDO = vec3(0.08, 0.04, 0.14); ALPHA = 0.55 * op * clamp(1.0 - (length(UV - 0.5) * 64.0 - 2.0) / 29.0, 0.0, 1.0); }"); p.material = m; o.mesh = p; o.position.y = y; o.cast_shadow = 0; return o
func many(n: int, f: Callable, m: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = n
	for i in n: var a: Array = f.call(i); var p: Vector3 = a[0]; mm.set_instance_transform(i, Transform3D(Basis(), p)); mm.set_instance_color(i, a[1]); mm.set_instance_custom_data(i, Color(p.x, p.y, p.z, randf()))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; huge(o); return o
func drifts(k: String, n: int, cols: Array, u: Dictionary, w: float) -> void:
	var m := shader("drift")
	for x in u:
		m.set_shader_parameter(x, u[x])
	var o := many(n, func(_i): var c := Data.c3(cols.pick_random()); return [Vector3(signed(7.5, 22) if k == "sea" else randf_range(-w, w), randf_range(u.lo, u.hi), randf_range(-70, 8)), Color(c.x, c.y, c.z)], m); sky.add_child(o); drift[k] = o

# ---------- roads ----------
func scene(p: String) -> PackedScene:
	if not scenes.has(p): scenes[p] = load(A + p + ".scn")
	return scenes[p]
func variants(th: String) -> Array: return ["%s_start" % th, "%s_0" % th, "%s_1" % th, "%s_2" % th]
func make_leg(th: String, kind := "") -> Leg:   # one straight stretch of road; it ends in a corner you have to turn at
	if kind == "": var o := [0, 1, 2, 2].filter(func(i): return i != last_variant.get(th, -1)); var i: int = o.pick_random(); last_variant[th] = i; kind = str(i)
	var l := Leg.new(); l.n = scene("legs/%s_%s" % [th, kind]).instantiate(); l.theme = th; l.len = l.n.get_meta("len"); l.jl = l.n.get_meta("jl"); l.allowed = l.n.get_meta("allowed"); l.n.position.y = -Data.THEMES[th].floor
	for c in l.n.get_children():
		if c.name.begins_with("arm"): l.arms[int(String(c.name).trim_prefix("arm"))] = c
		if c.has_meta("kind"): l.chunks.append(c)
	if th == "street":   # people out for a walk: their stride is tied to the distance they cover, so feet don't slide
		for k in ["man", "woman", "elder"]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = prop(k, "_lo"); mm.instance_count = 4; var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = load(A + "mat/" + k + "_walk.tres"); o.cast_shadow = 0; o.custom_aabb = AABB(Vector3(-8, 0, l.jl), Vector3(16, 4, l.len + 14)); l.n.add_child(o)
			for i in 4: var c := Data.c3([0xffffff, 0xffd34d, 0xff7a66, 0x58cfc4, 0x7fb4ff, 0xff9ac4, 0xb8e07a, 0xffb05c].pick_random()); mm.set_instance_color(i, Color(c.x, c.y, c.z)); l.peds.append({"mm": mm, "i": i, "x": signed(5.5, 6.4), "z": randf_range(l.jl + 12, -4), "dir": signed(1, 1), "yaw": 0.0, "sp": randf_range(1, 1.6), "sc": randf_range(.94, 1.06), "lo": l.jl + 10, "hi": -2.0})
	add_child(l.n); legs.append(l); return l
func drop_leg(l: Leg) -> void: l.n.queue_free(); legs.erase(l)
func corner_z() -> float: return g.leg.n.position.z + g.leg.jl
func scroll(d: float) -> void:
	for l in legs: l.n.position.z += d
	for o in obs: o.m.position.z += d
	for u in ups: u.m.position.z += d
	water_z += d
	for l in legs.duplicate():
		if l != g.leg and (minf(l.n.position.z, l.n.position.z - l.len * cos(l.n.rotation.y)) > 100 or (l != legs[-2] and g.s.t - g.s.leg_t > 1.5)):
			drop_leg(l)
func swing(d: int) -> void:   # turn the whole world 90 degrees so the new road runs straight ahead
	var jz := corner_z(); var th := d * PI / 2; var old := g.leg
	for l in legs: var p := l.n.position; p.z -= jz; l.n.position = p.rotated(Vector3.UP, th); l.n.rotation.y += th
	if old.arms.has(d): old.arms[d].visible = false
	clear_near(-1e9); clear_coins(-1e9); clear_ups(); seed_fins()

# ---------- obstacles: "crate" = jump it, "limbo" = slide under it, "coral" = go round it ----------
func take(type: String, lane: int, z: float) -> Dictionary:
	var v: Array = boxes[g.leg.theme][type]; var i := randi() % v.size(); var k := "%s_%s_%d" % [g.leg.theme, type, i]; var p: Array = pool.get_or_add(k, []); var m: Node3D
	if p.size(): m = p.pop_back(); m.visible = true
	else: m = scene("things/" + k).instantiate(); add_child(m)
	m.position = Vector3(lane * Data.LW, 0, z); m.rotation = Vector3.ZERO; var o := {"m": m, "k": k, "lane": lane, "type": type, "bx": v[i][0], "bz": v[i][1], "top": v[i][2], "hit": false, "nm": false}; obs.append(o); return o
func drop(o: Dictionary) -> void: o.m.visible = false; pool[o.k].append(o.m)
func clear_near(z: float) -> void:
	for o in obs:
		if o.m.position.z > z:
			drop(o)
	obs = obs.filter(func(o): return o.m.visible)
func fling(o: Dictionary, way := 0.0) -> void:   # knocked off the road, tumbling
	var side := way if way else signf(o.m.position.x) if absf(o.m.position.x) > .5 else [-1.0, 1.0].pick_random(); o.hit = true; o.fly = Vector3(side * randf_range(7, 9), randf_range(6, 8), -5); o.turn = Vector3(randf_range(-7, -4), randf_range(-3, 3), -side * randf_range(4, 7)); dust(o.m.position.x, o.m.position.z, 6)
func fly(dt: float) -> void:
	for o in obs:
		if o.has("fly"):
			o.fly.y -= 22 * dt; o.m.position += o.fly * dt; o.m.rotation += o.turn * dt
			if o.m.position.y < -3: o.m.position.z = 7   # out of sight below the road: swept up
func sweep() -> void:
	for o in obs:
		if o.m.position.z > 6:
			drop(o)
	obs = obs.filter(func(o): return o.m.visible)
func populate(from: float, to: float) -> void:
	var z := from
	while z > to: spawn(z); z -= maxf(11, 26 - g.s.dist * .003) + randf() * 8
	seed_coins()
func spawn(z: float) -> void:
	var lane := randi() % 3 - 1; var r := randf(); var other := (lane + 2 + randi() % 2) % 3 - 1; var hard := minf(.45, g.s.dist * .00025)   # more doubled-up obstacles as the run goes on
	if r < .32:
		take("crate", lane, z)
		if randf() < hard:
			take(["limbo", "coral"].pick_random(), other, z)
	elif r < .58:
		take("limbo", lane, z)
		if randf() < hard:
			take("crate", other, z)
	else:
		take("coral", lane, z)
		if randf() < .4 + hard:
			take("coral", other, z)

# ---------- coins ----------
func add_coin(lane: int, y: float, z: float) -> void:
	if coins.size() < COINS:
		var c := Coin.new()
		c.x = lane * Data.LW
		c.y = y
		c.z = z
		coins.append(c)
func clear_coins(z: float) -> void:
	if z < -1e8: coins.clear(); coin_mm.visible_instance_count = 0; return
	for c in coins:
		if c.z > z and c.got < 0 and c.out == 0:
			c.out = .001
func seed_coins(z := -9.0) -> void:   # one unbroken trail to the next corner, always along an open lane; now and then it follows the jump over a crate or runs low under a bar, and it carries the pickups
	var rows := []; var s := g.s
	for o in obs:
		var at: float = o.m.position.z; var q := rows.filter(func(k): return absf(k.z - at) < 1)
		if q.is_empty(): rows.append({"z": at, "l": ["", "", ""]}); q = [rows[-1]]
		q[0].l[o.lane + 1] = o.type
	rows.sort_custom(func(m, n): return m.z > n.z); var v := maxf(14, s.v); const T0 := .286; const GAP := 2.3; var end := corner_z() + 5; var lane := s.coin_lane
	for i in rows.size() + 1:
		var far: float = rows[i].z if i < rows.size() else end; var next := lane; var how := ""
		if i < rows.size():
			var a: Array = rows[i].l; var open: Array = [-1, 0, 1].filter(func(l): return a[l + 1] == ""); var cr := a.find("crate"); var li := a.find("limbo"); var room := T0 * v + 3
			if cr >= 0 and randf() < .4 and z - far > room + 2 and (i + 1 >= rows.size() or far - rows[i + 1].z > room + 2): next = cr - 1; how = "arc"
			elif li >= 0 and randf() < .3: next = li - 1; how = "low"
			elif not (lane in open and randf() < .55): next = open.pick_random()
		var mid := (z + far) / 2; var stop := far + T0 * v + GAP * .6 if how == "arc" else far
		while z > stop:
			var l := lane if z > mid else next
			if lesson_over() and z > far + 4 and z < mid - 1 and s.dist - z > s.up_at: add_up(l, z); s.up_at = s.dist - z + 170 + randf() * 90
			else: add_coin(l, .6 if how == "low" and z < far + 4 else .95, z)
			z -= GAP
		if how == "arc":
			for k in range(-3, 4): var t := k / 3.0 * T0; add_coin(next, 2.885 - 14 * t * t, far - t * v)
			z = far - T0 * v - GAP
		if how == "low":
			for k in 2: add_coin(next, .6, z); z -= GAP
		lane = next
	s.coin_lane = lane
func lesson_over() -> bool: return g.lesson.is_empty()

# ---------- pickups: conch salad gives a heart back, a piña colada doubles your score, a magnet pulls coins in, a phone card (very rare) is an extra life ----------
func add_up(lane: int, z: float, k := "") -> void:
	if k == "": k = "card" if randf() < .02 else (["salad", "salad", "salad", "colada", "colada", "magnet", "magnet"] if g.s.hp < Data.HP else ["colada", "magnet"]).pick_random()
	var p: Array = up_pool.get_or_add(k, []); var m: Node3D
	if p.size(): m = p.pop_back(); m.visible = true
	else: m = scene("things/up_" + k).instantiate(); add_child(m)
	m.scale = Vector3.ONE; m.position = Vector3(lane * Data.LW, 0, z); ups.append({"k": k, "m": m, "b": m.get_node("b"), "got": -1.0})
func drop_up(u: Dictionary) -> void: u.m.visible = false; up_pool[u.k].append(u.m); ups.erase(u)
func clear_ups(z0 := -1e9, z1 := 1e9) -> void:
	for u in ups.duplicate():
		if u.m.position.z > z0 and u.m.position.z < z1: drop_up(u)
func up_tick(dt: float, d: float) -> void:   # the road has already carried them along by d
	var s := g.s
	for u in ups.duplicate():
		var m: Node3D = u.m; u.b.rotation.y = sin(s.t * 2.4) * .7 if u.k == "card" else s.t * 1.8; u.b.position.y = .4 + sin(s.t * 3) * .1
		if u.got >= 0:
			u.got += dt / .25; m.position.x += (s.lane * Data.LW - m.position.x) * minf(1, dt * 16); m.position.y += dt * 5; m.position.z = minf(m.position.z, -.2); m.scale = Vector3.ONE * maxf(.01, (1 + u.got * .4) * (1 - u.got * u.got))
			if u.got >= 1: drop_up(u)
		elif m.position.z > -1 and m.position.z - d < 1 and absf(m.position.x - s.lane * Data.LW) < 1.1 and s.h < 2 and not s.fall: u.got = 0.0; g.take_up(u.k); sparkle(m.position + Vector3(0, 1.2, 0)); sparkle(m.position + Vector3(0, 1.2, 0))
		elif m.position.z > 6: drop_up(u)
	if s.x2 > 0: s.x2 -= dt; s.bonus += maxf(0, d)
	if s.mag > 0: s.mag -= dt
func coin_tick(dt: float, d: float) -> void:
	var s := g.s; var n := 0; var tall := 1.1 if s.slide > 0 else 2.3; var px := s.lane * Data.LW
	up_tick(dt, d)
	for i in range(coins.size() - 1, -1, -1):
		var c := coins[i]; c.z += d; var gone := false
		if c.got < 0:
			if s.mag > 0 and c.z > -9 and c.z < 1: var k := minf(1, dt * 11); c.x += (px - c.x) * k; c.y += (s.h + 1 - c.y) * k
			elif not is_nan(c.tx): var k := minf(1, dt * 9); c.x += (c.tx - c.x) * k; c.y += (.95 - c.y) * k
		if c.out > 0: c.out += dt * 5; gone = c.out >= 1
		elif c.got < 0:
			if c.z > -.9 and c.z - d < .9 and absf(c.x - px) < 1 and c.y > s.h - .25 and c.y < s.h + tall + .35: c.got = 0; g.grab(c)
			else: gone = c.z > 5
		else: c.got += dt / .2; gone = c.got >= 1
		if gone: coins.remove_at(i); continue
		var q := maxf(0, c.got); var k := (1 + sin(q * PI) * .5) * (1 - q * q) if c.got >= 0 else 1 - c.out
		if c.got >= 0: c.x += (px - c.x) * minf(1, dt * 18); c.z -= d * .92   # a collected coin pops, spins and is pulled in
		coin_mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, s.t * 22 if c.got >= 0 else s.t * 3.4 + c.z * .22) * Basis.from_scale(Vector3.ONE * maxf(.001, k)), Vector3(c.x, c.y + (q * .9 if c.got >= 0 else sin(s.t * 3 + c.z * .35) * .05), c.z))); n += 1
	coin_mm.visible_instance_count = n

# ---------- splashes, dust, sparkles, dizzy stars ----------
var shapes := {}
func bit(kind: String, m: ShaderMaterial, at: Vector3, life_: float, v := Vector3.ZERO, gr := 0.0, sc := 1.0) -> Fx:
	var f := Fx.new(); var p: Array = fxpool.get_or_add(kind, []); f.kind = kind; f.life = life_; f.v = v; f.g = gr; f.y = at.y; f.big = sc; f.pool = kind; f.m = m
	if shapes.is_empty():
		var sm := SphereMesh.new(); sm.radius = .07; sm.height = .14; sm.radial_segments = 6; sm.rings = 3; var tm := TorusMesh.new(); tm.inner_radius = .5; tm.outer_radius = .7; tm.rings = 28; tm.ring_segments = 3; var pf := SphereMesh.new(); pf.radius = .22; pf.height = .44; pf.radial_segments = 8; pf.rings = 4; var sp := SphereMesh.new(); sp.radius = .09; sp.height = .18; sp.radial_segments = 4; sp.rings = 1; shapes = {"drop": sm, "paper": sm, "ring": tm, "puff": pf, "spark": sp}
	var o: MeshInstance3D = p.pop_back() if p.size() else null
	if not o: o = MeshInstance3D.new(); o.mesh = shapes[kind]; o.cast_shadow = 0; add_child(o)
	o.visible = true; o.material_override = m; o.position = at; o.rotation = Vector3.ZERO; o.scale = Vector3.ONE * sc; f.o = o; fx.append(f); return f
func colour(hex: int) -> ShaderMaterial:
	if not mats.has(hex): mats[hex] = flat_mat(hex)
	return mats[hex]
func splash(at: Vector3, col := 0xe8fbff, n := 16, quiet := false, big := 1.0) -> void:   # big: a heavy body hitting the water throws a taller, wider column
	bit("ring", flat_mat(col), at + Vector3(0, .03, 0), 1.1, Vector3.ZERO, 0, big)
	for i in n: var a := randf() * TAU; var v := (2 + randf() * 3) * sqrt(big); bit("drop", colour(col), at, 1.2, Vector3(cos(a) * v * .5, (4 + randf() * 4) * sqrt(big), sin(a) * v * .5), 14, big * randf_range(.7, 1.3))
	if not quiet: Sound.play("splash")
func dust(x: float, z: float, n: int) -> void:
	for i in n:
		bit("puff", flat_mat(0xe9dcc4), Vector3(x + randf_range(-.4, .4), .15, z + randf_range(-.3, .3)), .5, Vector3(randf_range(-1.2, 1.2), .6, randf_range(.5, 2)), 0, .4)
func sparkle(at: Vector3) -> void:
	for i in 6:
		var a := i / 6.0 * TAU + randf()
		var q := 1.8 + randf() * 1.6
		bit("spark", colour(0xfff1a8), at + Vector3(0, 0, .2), .38, Vector3(cos(a) * q, sin(a) * q, 0))
func party() -> void:   # every 500 m: a burst of confetti beside the road
	for i in 34: var sd := 1 if i % 2 else -1; bit("paper", colour(Data.FEST[i % 7]), Vector3(sd * 3.6, .4, -7 - randf() * 2), 1.5, Vector3(-sd * (1 + randf() * 3), 5 + randf() * 4, -g.s.v * .25 + randf() * 3), 9).o.scale = Vector3(1.5, .5, 2.2)
func dizzy(who: Runner) -> void:
	var o := Node3D.new()
	who.hat_at.add_child(o)
	o.global_transform = Transform3D(Basis(), who.hat_at.global_position + Vector3(0, .55, 0))
	var m := colour(0xffd23f)
	for i in 4:
		var s := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = .1
		b.height = .2
		b.radial_segments = 5
		b.rings = 1
		s.mesh = b
		s.material_override = m
		s.cast_shadow = 0
		var a := i / 4.0 * TAU
		s.position = Vector3(cos(a) * .35, 0, sin(a) * .35)
		o.add_child(s)
	var f := Fx.new(); f.o = o; f.kind = "dizzy"; f.life = 9; fx.append(f)
func fx_tick(dt: float) -> void:
	for i in range(fx.size() - 1, -1, -1):
		var f := fx[i]; f.t += dt; var k := minf(1, f.t / f.life); var o := f.o
		match f.kind:
			"ring": o.scale = Vector3(1, .02, 1) * (1 + k * 4) * f.big; f.m.set_shader_parameter("u_op", .8 * (1 - k))
			"drop":
				f.v.y -= f.g * dt
				o.position += f.v * dt
				if o.position.y < f.y - .2:
					o.visible = false
			"paper": f.v.y -= f.g * dt; o.position += f.v * dt; o.rotation += Vector3(8, 5, 0) * dt
			"puff": o.position += f.v * dt; o.scale = Vector3.ONE * (.4 + k * .9); f.m.set_shader_parameter("u_op", .7 * (1 - k))
			"spark": o.position += (f.v - Vector3(0, k * 4, 0)) * dt; o.scale = Vector3.ONE * 1.3 * (1 - k) + Vector3.ONE * .001
			"dizzy": o.global_basis = Basis(Vector3.UP, f.t * 5)
		if k >= 1: end(f); fx.remove_at(i)
func end(f: Fx) -> void:
	if f.pool: f.o.visible = false; fxpool[f.pool].append(f.o)
	else: f.o.queue_free()
func clear_fx() -> void:
	for f in fx: end(f)
	fx.clear()

# ---------- sky, light, wildlife ----------
func seed_fins() -> void:
	for i in fins.get_child_count():
		fins.get_child(i).position = Vector3((1 if i % 2 else -1) * (9 + randf() * 7), 0, -12 - i * 22 - randf() * 8)
func gset(k: String, v) -> void: RenderingServer.global_shader_parameter_set(k, v)
func roll_weather(calm := false) -> void:
	var r := randf(); weather = "sun" if calm or r < .5 else "fog" if r < .75 else "rain"
	if g.ask_weather != "": weather = g.ask_weather
func environment(dt: float) -> void:   # colours, fog and light follow the map you're on and the time of day
	var on := g.on_stage(); var th: String = "beach" if on or not g.leg else g.leg.theme; var T: Dictionary = Data.SUNSET if on else Data.WEATHER[weather] if th == "street" else Data.THEMES[th]; var k := 1 - exp(-2.5 * dt); var under := th in ["ocean", "forest"]; var c := .05 if g.mode == "menu" else g.s.cyc
	night = Data.smooth(.44, .54, c) * (1 - Data.smooth(.85, .97, c)) * (.75 if under else 1.0); var dusk := maxf(0, 1 - absf(c - .47) / .07) + maxf(0, 1 - absf(c - .91) / .06) * .8
	var MOON := Data.c3(0x8ea6ff); var NB := Data.c3(0x1b2452); var md: Array = Data.THEMES[th].mood
	var to := func(key: String, v: Vector3) -> void: env[key] = env[key].lerp(v, k)
	to.call("sky", Data.c3(md[0]).lerp(MOON, night * .6)); to.call("ground", Data.c3(md[1]).lerp(NB, night * .6)); to.call("beam", Data.c3(md[2]))
	to.call("top", Data.c3(T.top).lerp(Data.c3(0x6a4c9c), dusk * .55).lerp(Data.c3(0x070b24), night * .9)); to.call("bot", Data.c3(T.bot).lerp(Data.c3(0xff9466), dusk * .55).lerp(NB, night * .85))
	to.call("sun_col", Data.c3(T.get("sun_col", 0xfff4dc)).lerp(MOON, night)); to.call("disk", Data.c3(T.get("disk", 0xfff2a8))); to.call("cloud", Data.c3(T.get("cloud", 0xffffff)).lerp(NB, night * .7)); to.call("tint", Data.c3(T.get("sea", 0xffffff)).lerp(NB, night * .55))
	env.near += (T.near - env.near) * k; env.far += (T.far * (1 - night * .25) - env.far) * k; env.light += (T.light * (1 - .45 * night) - env.light) * k; env.sun += (T.sun * (1 - .6 * night) - env.sun) * k; env.amt += ((0.0 if under else float(T.get("clouds", .85))) - env.amt) * k
	var skyc: Vector3 = env.top.lerp(env.bot, .45); gset("g_fog_c", env.bot); gset("g_fog_n", env.near); gset("g_fog_f", env.far); gset("g_sky", env.sky * env.light); gset("g_ground", env.ground * env.light); gset("g_sun", env.sun_col * env.sun); gset("g_skyc", skyc); gset("g_night", night); gset("g_off", -water_z); gset("g_flat", 1.0 if flat else 0.0)
	gset("g_rim", env.disk.lerp(MOON, night).lerp(Vector3.ONE, .35) * .42 * (1 - .35 * night)); gset("g_time", g.clock)
	sky_m.set_shader_parameter("top", env.top); sky_m.set_shader_parameter("bot", env.bot); sky_m.set_shader_parameter("sun_col", env.disk); sky_m.set_shader_parameter("cloud_col", env.cloud); sky_m.set_shader_parameter("cloud_amt", env.amt); env.disc = env.disc.lerp(T.get("disc", Vector2(1, 0)), k); sky_m.set_shader_parameter("disc", env.disc); sky_m.set_shader_parameter("t", g.s.t); sky_m.set_shader_parameter("sun_dir", sun_dir())
	sea_m.set_shader_parameter("sun_dir", Vector3(-.16, .12, -1).normalized() if on else Vector3(.25, .35, -1).normalized()); sea_m.set_shader_parameter("sun_col", env.disk); sea_m.set_shader_parameter("tint", env.tint)
	moon.visible = night > .3; stars.visible = night > .02; stars_m.set_shader_parameter("op", night * .95); foam.set_shader_parameter("u_uvo", Vector2(sin(g.s.t * .9) * .09, sin(g.s.t * .23) * .05)); foam.set_shader_parameter("u_op", (.72 + cos(g.s.t * .9) * .2) * (1 - night * .55)); beam.set_shader_parameter("u_color", env.beam)
	var water := th in ["beach", "wreck", "pigs"]
	sea.visible = water
	isles.visible = water and not on
	if isles.visible:
		isle.set_shader_parameter("u_color", env.bot.lerp(Data.c3(0x2c6a78), .42 * (1 - night * .6)))
	birds.visible = not under and night < .5; reef.visible = th == "ocean"; beams.visible = under and night < .6; caustic.visible = th == "ocean"; flies.visible = th == "forest"; fins.visible = th == "beach" and not on; stage.visible = on
	drift.rain.visible = th == "street" and weather == "rain"; wet += ((2.1 if drift.rain.visible else 1.0) - wet) * k; gset("g_wet", wet)
	drift.junk.visible = th == "junk"; drift.forest.visible = th == "forest"; drift.sea.visible = water
	for l in legs: l.n.visible = not on
	for o in obs: o.m.visible = not on
func sun_dir() -> Vector3: return Vector3(-.16, .1, -1).normalized() if g.on_stage() else Vector3(11, 32, -130).normalized() if g.leg and g.leg.theme == "street" else Vector3(40, 26, -130).normalized()   # over Bay Street it stands in the gap between the shops
func wildlife(dt: float, d: float) -> void:   # d: how far the world moved this frame
	var now := g.clock; run_z += d
	for k in drift:
		if drift[k].visible:
			drift[k].material_override.set_shader_parameter("run", run_z)
	if birds.visible:
		for b in birds.get_children():
			var u: Dictionary = mover[b]
			b.position.x += u.vx * dt
			if absf(b.position.x) > 55:
				b.position.x *= -.98
		for b in birds.get_children(): var f := sin(now * 9 + mover[b].ph) * .5; b.get_child(0).rotation.z = f; b.get_child(1).rotation.z = -f
	if fins.visible and g.mode == "run":
		for f in fins.get_children():
			var u: Dictionary = mover[f]
			f.position.z += d - minf(u.sp, g.s.v * .8) * dt
			f.position.y = sin(now * 2 + u.ph) * .05
			if f.position.z > 18:
				f.position.z -= 140
				f.position.x = signf(f.position.x) * (9 + randf() * 7)
	var shore: bool = g.leg.theme == "beach" and not g.on_stage()
	for f in jumpers.get_children():   # fish jumping off the shoreline
		var u: Dictionary = mover[f]
		u.t += dt
		f.visible = shore and u.t >= 0
		if not f.visible:
			continue
		if not u.go: u.go = true; var sd := signed(1, 1); u.x = sd * randf_range(8, 18); u.z = randf_range(-55, -12); u.dx = -sd * randf_range(1.2, 2.2)
		var k: float = u.t / 1.1
		u.z += d
		u.x += u.dx * dt
		f.position = Vector3(u.x, -.7 + sin(minf(1, k) * PI) * 1.7, u.z)
		f.rotation = Vector3(-cos(minf(1, k) * PI) * 1.1, atan2(u.dx, 0) + PI / 2, 0)
		if k >= 1:
			u.t = -randf_range(1.5, 5)
			u.go = false
	for l in legs:
		for p in l.peds:   # slow down, turn on the spot, walk back
			if p.z < p.lo: p.dir = 1.0
			elif p.z > p.hi: p.dir = -1.0
			p.yaw = move_toward(p.yaw, 0.0 if p.dir > 0 else PI, 3 * dt); p.z += cos(p.yaw) * p.sp * dt; p.mm.set_instance_transform(p.i, Transform3D(Basis(Vector3.UP, p.yaw) * Basis.from_scale(Vector3.ONE * p.sc), Vector3(p.x, .1, p.z))); p.mm.set_instance_custom_data(p.i, Color(p.x, p.z, cos(p.yaw), 0))
	if flies.visible:
		for f in flies.get_children():
			var u: Dictionary = mover[f]
			u.t -= dt
			if u.t <= 0:
				u.t = randf_range(.4, 1.4)
				u.to = Vector3(randf_range(-5, 5), randf_range(1, 3.5), randf_range(-28, -5))
		for f in flies.get_children():
			var u: Dictionary = mover[f]
			if f.position.distance_to(u.to) > .2:
				f.transform = Transform3D(Basis.looking_at(f.position - u.to), f.position.lerp(u.to, minf(1, dt * 2.5)))
	if reef.visible: caustic.mesh.material.set_shader_parameter("o", Vector2(sin(g.s.t * .6) * .15, -run_z * 11 / 90)); caustic.mesh.material.set_shader_parameter("a", .26 + sin(g.s.t * 2.1) * .08)
	if reef.visible:
		for n in reef.get_children():
			reef_life(n, mover[n], dt, d, now)
func reef_life(n: Node3D, u: Dictionary, dt: float, d: float, now: float) -> void:
	match u.k:
		"bubble":
			n.position.y += u.sp * dt
			n.position.z += d * .8
			if n.position.y > 9:
				n.position.y = 0
		"fish":
			n.position.x += u.vx * dt
			n.position.z += d * .5
			n.rotation.y = 0.0 if u.vx > 0 else PI
			n.get_node("tail").rotation.y = sin(g.s.t * 14 + n.position.x) * .5
			if absf(n.position.x) > 32:
				n.position.x = -signf(u.vx) * 30
		"school":
			n.position.z += d * .4; n.position.x += sin(now * .3 + u.ph) * dt
			for f in u.fish: f[1] += dt * u.sp * 1.2; f[0].position = Vector3(cos(f[1]) * f[2], f[3] + sin(f[1] * 2) * .15, sin(f[1]) * f[2]); f[0].rotation.y = -f[1]
		"turtle":
			n.position.x += u.vx * dt
			n.position.z += d * .3
			n.rotation.y = -PI / 2 if u.vx > 0 else PI / 2
			for i in 4:
				n.get_node("fl%d" % i).rotation.z = sin(now * 2.5 + i) * .5
			if absf(n.position.x) > 25: u.vx = -signf(n.position.x) * absf(u.vx)
		"jelly": n.position.y += sin(now * 1.4 + u.ph) * dt * .5; n.scale.y = 1 + sin(now * 3 + u.ph) * .12; n.position.z += d * .35
	if n.position.z > 8: n.position.z -= 70
func detail(cam: Vector3) -> void:   # lighter copies of the scenery further away
	lod_t += 1
	if lod_t % 8:
		return
	for l in legs:
		for c in l.chunks:
			var k: String = c.get_meta("kind"); var i: Dictionary = prop_info[k]; var d: float = (l.n.transform * c.get_meta("mid")).distance_to(cam) - c.get_meta("rad"); c.visible = d < env.far + 12
			var m: Mesh = prop(k, "_far") if i.far and d > 24 else prop(k, "_lo") if i.lo and d > (5 if i.far else 26) else prop(k)
			if c.multimesh.mesh != m:
				c.multimesh.mesh = m
