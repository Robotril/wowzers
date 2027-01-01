class_name Runner
extends Node3D
# One character. The game turns a small set of joints (below); sync() copies those turns onto the sculpted model's bones, or puts recorded movement on it.
enum { ARM0, ARM1, ELBOW0, ELBOW1, LEG0, LEG1, KNEE0, KNEE1, FOOT0, FOOT1, TORSO, HEAD, HIPS }
var key := ""; var r := PackedVector3Array(); var hips_pos := Vector3(0, 1.9, 0); var sc := 1.0; var star_y := 0.0; var d: Dictionary
var body: Node3D      # squash, stretch and lean go on this one
var skel: Skeleton3D; var mesh: MeshInstance3D; var spark: Spark; var hat_at: BoneAttachment3D; var K := 1.0; var worn := ""
var idx := {}; var parent := PackedInt32Array(); var q0: Array[Quaternion] = []; var p0: Array[Vector3] = []; var al: Array[Quaternion] = []; var t: Array[Quaternion] = []; var rest: Array[Quaternion] = []
var fit_b := PackedInt32Array(); var fit_a: Array[Quaternion] = []; var hip_pq: Quaternion; var hip_s := Vector3.ONE; var touch := {}; var fing: Array = []; var curled := -1.0
# what is being played now
var mv_key := ""; var mv_pose: Moves.Pose = null; var mv_stand := NAN; var mv_tau := .07; var mv_dt := 0.0
var last_key := ""; var last_q := PackedVector4Array(); var last_t: Array[Quaternion] = []; var off: Array[Quaternion] = []; var hp := Vector3.ZERO; var ho := Vector3.ZERO
static var A := Moves.Pose.new(); static var B := Moves.Pose.new()

static func q4(a) -> Quaternion: return Quaternion(a[0], a[1], a[2], a[3]).normalized()
static func v3(a) -> Vector3: return Vector3(a[0], a[1], a[2])
func _init(k: String, o := "classic") -> void:
	Moves.setup(); key = k; r.resize(13); rotation_order = EULER_ORDER_XYZ; var f := Data.form(k, o)
	if not Later.exists(f): f = k
	blank = not Later.exists(f); build("fish" if blank else f); wear(o)
var form := ""; var blank := false; var wish := ""   # the model now on, whether it is only a stand-in until the real one has arrived, and the outfit you asked for
func build(n: String) -> void:   # put this character together from a model file; outfits with a model of their own come through here too
	if body: remove_child(body); body.queue_free()
	form = n; idx = {}; touch = {}; fing = []; curled = -1.0; parent.clear(); fit_b.clear(); last_t.clear(); off.clear(); last_key = ""; worn = ""; spark = null
	for a in [q0, p0, al, t, rest, fit_a]: a.clear()
	var f := "res://assets/char/" + n; d = JSON.parse_string(FileAccess.get_file_as_string(f + ".json")); K = d.K; sc = d.sc; star_y = d.starY
	body = Node3D.new(); body.scale = Vector3.ONE * sc; body.rotation_order = EULER_ORDER_XYZ; add_child(body)
	skel = Skeleton3D.new(); skel.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * K), Vector3.ZERO); body.add_child(skel)
	for i in d.bones.size():
		var b: Dictionary = d.bones[i]
		skel.add_bone(b.n)
		idx[b.n] = i
		parent.append(int(b.p))
		if b.p >= 0:
			skel.set_bone_parent(i, int(b.p))
		q0.append(q4(b.q0)); p0.append(v3(b.p0)); al.append(q4(b.al)); t.append(q0[i]); rest.append((q0[int(b.p)].inverse() if b.p >= 0 else Quaternion.IDENTITY) * q0[i])
		skel.set_bone_pose_position(i, v3(b.pos) if b.p >= 0 else p0[i]); skel.set_bone_pose_rotation(i, rest[i]); skel.set_bone_pose_scale(i, v3(b.s))
	var hm: Array = d.hipParent; hip_s = Vector3.ONE * v3(hm).length(); skel.set_bone_pose_scale(0, hip_s * v3(d.bones[0].s))
	for x in d.fit: fit_b.append(int(x.b) if x else -1); fit_a.append(q4(x.a) if x else Quaternion.IDENTITY)
	for x in d.touch: var a: PackedVector3Array = touch.get(int(x[0]), PackedVector3Array()); a.append(Vector3(x[1], x[2], x[3])); touch[int(x[0])] = a
	for x in d.fing: fing.append([int(x.b), q4(x.pi), v3(x.ax).normalized()])
	mesh = MeshInstance3D.new(); mesh.mesh = load(f + ".res"); mesh.skin = load(f + "_skin.res"); skel.add_child(mesh); mesh.skeleton = NodePath(".."); mesh.extra_cull_margin = 4; mesh.material_override = mesh.mesh.surface_get_material(0).duplicate()
	hat_at = BoneAttachment3D.new(); skel.add_child(hat_at); hat_at.bone_name = "Head"
	last_q.resize(22)
	for i in 22:
		last_t.append(Quaternion.IDENTITY)
		off.append(Quaternion.IDENTITY)
	reset(); sync("menu")
func wear(o: String) -> void:
	wish = o; var f := Data.form(key, o)
	if f != form or blank:
		if not Later.exists(f): Later.bring(self, f); return   # keep the old one on until it is here
		blank = false; build(f)
	if worn == o: return
	worn = o; var x := Data.info(key, o)
	if x.size() > 3 and x[3].has("spark") and not spark: spark = Spark.new(Color(x[3].spark)); body.add_child(spark)
	for c in hat_at.get_children():
		hat_at.remove_child(c)
		c.queue_free()
	mesh.material_override.set_shader_parameter("u_map", Later.skin(d.tex, o))
	if o in d.hats: hat_at.add_child(load("res://assets/char/%s_%s.scn" % [key, o]).instantiate())
func reset() -> void: r.fill(Vector3.ZERO); hips_pos = Vector3(0, 1.9, 0)

func turn(b: String, q: Quaternion) -> void: var i: int = idx[b]; t[i] = Quaternion(-q.x, q.y, -q.z, q.w) * al[i] * q0[i]
func sync(mode: String, fist := .95) -> void:
	var a := .22 if mode == "menu" else fist
	if a != curled:
		curled = a
		for f in fing:
			skel.set_bone_pose_rotation(f[0], (f[1] * Quaternion(f[2], a) * q0[f[0]]).normalized())
	if not (mv_pose and mode in ["run", "dying", "menu"]):   # recorded movement replaces all of this, so skip it then
		var H := Data.eq(r[HIPS]); var TT := H * Data.eq(r[TORSO]); var HD := TT * Data.eq(r[HEAD])
		turn("Hips", H); turn("Spine", H.slerp(TT, .33)); turn("Spine1", H.slerp(TT, .7)); turn("Spine2", TT); turn("Neck", TT.slerp(HD, .4)); turn("Head", HD)
		for i in 2:
			var s: String = ["Left", "Right"][i]; var U := TT * Data.eq(r[ARM0 + i]); turn(s + "Shoulder", TT.slerp(U, .12)); turn(s + "Arm", U); var E := U * Data.eq(r[ELBOW0 + i]); turn(s + "ForeArm", E); turn(s + "Hand", E)
			var L := H * Data.eq(r[LEG0 + i]); turn(s + "UpLeg", L); L *= Data.eq(r[KNEE0 + i]); turn(s + "Leg", L); L *= Data.eq(r[FOOT0 + i]); turn(s + "Foot", L); var toe: int = idx[s + "ToeBase"]; t[toe] = t[parent[toe]] * rest[toe]
	var pos := Vector3(-hips_pos.x / K, (hips_pos.y - 1.9) / K, -hips_pos.z / K) + p0[0]
	pos = move(pos)
	skel.set_bone_pose_position(0, pos)
	for i in fit_b:
		if i >= 0:
			var pa := parent[i]
			skel.set_bone_pose_rotation(i, (t[pa].inverse() * t[i] if pa >= 0 else t[i]).normalized())
	if not is_nan(mv_stand):   # stand on the ground
		var low := lowest()
		if mode != "dying" or low < mv_stand:
			body.position.y += mv_stand - low
func move(v: Vector3) -> Vector3:   # whenever the move changes, the leftover difference fades out bone by bone instead of popping
	var P := mv_pose
	if P:
		v = Vector3(P.p.x, P.p.y, P.p.z) * p0[0].y
	var cut := mv_key != last_key; var first := last_key == ""; var fade := exp(-mv_dt / mv_tau); last_key = mv_key
	if cut: ho = (v if first else hp) - v
	ho *= fade; v += ho; hp = v
	for n in fit_b.size():
		var b := fit_b[n]
		if b < 0:
			continue
		var w := P.q[n] if P else Vector4.ZERO; var q := Quaternion(w.x, w.y, w.z, w.w) * fit_a[n] if P else t[b]
		if cut:
			off[n] = Quaternion.IDENTITY if first else last_t[n] * q.inverse()
			if off[n].w < 0:
				off[n] = -off[n]
		if absf(off[n].w) < .99999: off[n] = off[n].normalized().slerp(Quaternion.IDENTITY, 1 - fade); q = off[n] * q
		q = q.normalized(); t[b] = q; last_t[n] = q; var l := q * fit_a[n].inverse(); last_q[n] = Vector4(l.x, l.y, l.z, l.w)
	return v
func lowest() -> float:
	var X := (transform * body.transform * skel.transform)
	if get_parent() is Node3D and get_parent().has_meta("slot"):
		X = get_parent().transform * X
	var y := 1e9; var row := Vector3(X.basis.x.y, X.basis.y.y, X.basis.z.y)
	for b in touch:
		var g := skel.get_bone_global_pose(b); var c := row * g.basis; var o := row.dot(g.origin) + X.origin.y
		for p in touch[b]: y = minf(y, c.dot(p) + o)
	return y
func run_phase(fast: float) -> float:   # rejoin the run at the step closest to how the legs are right now
	var bp := 0.0; var be := 9.0
	for i in 24:
		var e := Moves.apart(Moves.run(B, i / 24.0, key, fast).q, last_q)
		if e < be:
			be = e
			bp = i / 24.0
	return bp

func stance(tm: float, sel: bool) -> void:   # how each one stands about on the home screen
	reset(); var br := sin(tm * 2.2 + (1.0 if key == "pine" else 2.0 if key == "fish" else 0.0)); hips_pos.y = 1.9 + br * .012; r[TORSO].x = br * .015
	var ph := fmod(tm + (2.5 if key == "pine" else 4.6 if key == "fish" else 0.0), 7 + (1.3 if key == "pine" else 2.6 if key == "fish" else 0.0)); var k := ph / 1.5
	match key:
		"shark":
			for i in 2: var s := 1.0 if i else -1.0; r[ARM0 + i] = Vector3(.12, 0, s * .1); r[ELBOW0 + i] = Vector3(.35, 0, -s * .1)
			r[LEG0].z = -.1; r[LEG1].z = .1; r[HEAD] = Vector3(-.04, .12, 0)
		"pine":
			r[ARM0] = Vector3(.1, 0, -.05); r[ELBOW0] = Vector3(.3, 0, 0); r[ARM1] = Vector3(.35, 0, .45); r[ELBOW1] = Vector3(2.1 + sin(tm * 5) * .05, 0, .3 + sin(tm * 5) * .18); r[LEG0].z = -.08; r[LEG1].z = .08; r[HEAD] = Vector3(-.03, -.08, .06); r[TORSO].z = .03
		"fish", "coco", "flam":
			r[ARM1] = Vector3(-.15, 0, .55); r[ELBOW1] = Vector3(.25, 0, -1.55); r[ARM0] = Vector3(.05, 0, -.05); r[ELBOW0] = Vector3(.3, 0, 0); r[HIPS].z = .07; r[TORSO].z = -.09; r[LEG0].z = -.12; r[LEG1].z = -.03; r[HEAD] = Vector3(0, -.1, .1)
	if sel: hips_pos.y += maxf(0, sin(tm * 5)) * .05 * (1.0 if tm < 1.2 else 0.0)
	if k < 1: var b := sin(k * PI); r[HEAD].z = .12 - sin(k * PI * 2) * .35 * b; r[ARM0] = Vector3(.1 - b * 2.2, 0, -.12 - b * .3); r[ELBOW0].x = .35 + b * 1.2
func limp(dt: float) -> void:   # out cold: everything relaxes and flops open
	var k := minf(1, dt * 9)
	var to := func(j: int, x: float, z: float) -> void: r[j] = r[j].lerp(Vector3(x, 0, z), k)
	for i in 2:
		var s := 1.0 if i else -1.0; to.call(ARM0 + i, .5 if i else .15, s * 1.25); to.call(ELBOW0 + i, .9 if i else .3, 0); to.call(LEG0 + i, .35 if i else -.02, s * .2); to.call(KNEE0 + i, -.75 if i else -.1, 0); to.call(FOOT0 + i, -.3, s * .3)
	to.call(TORSO, 0, 0); to.call(HEAD, .1, .35); to.call(HIPS, 0, 0)
func flail(tm: float, f := 1.0) -> void: r[LEG0].x = sin(tm * 22) * .9 * f; r[LEG1].x = -sin(tm * 22) * .9 * f; r[ARM0].x = -2 + sin(tm * 25) * .6; r[ARM1].x = -2 - sin(tm * 25) * .6
