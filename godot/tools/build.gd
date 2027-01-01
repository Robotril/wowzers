extends SceneTree
# Turns the raw export (.raw, made by tools/export.js) into Godot resources under assets/.
# Run: godot --headless --path godot --import   then   godot --path godot -s tools/build.gd   (not --headless for the second: crowds of props are only stored when there is a real display, or xvfb-run)
const R := "res://.raw/"
const A := "res://assets/"
var bin: PackedByteArray
var j: Dictionary
var mats := {}
var props := {}
var shaders := {}
var pj: Dictionary

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shaders/gen"))
	build_props(); build_chars(); build_things(); build_life(); build_moves()
	for f in DirAccess.get_files_at(R):
		if f.begins_with("leg_") and f.ends_with(".json"): build_leg(f.get_basename())
	print("built: ", mats.size(), " materials, ", shaders.size(), " shaders"); quit()

func open(n: String) -> void:
	bin = FileAccess.get_file_as_bytes(R + n + ".bin"); j = JSON.parse_string(FileAccess.get_file_as_string(R + n + ".json"))
func floats(r) -> PackedFloat32Array: return bin.slice(int(r[0]), int(r[0]) + int(r[1]) * 4).to_float32_array()
func ints(r) -> PackedInt32Array: return bin.slice(int(r[0]), int(r[0]) + int(r[1]) * 4).to_int32_array()
func v3(a) -> Vector3: return Vector3(a[0], a[1], a[2])
func tex(n) -> Texture2D: return load(A + "tex/" + n + ".webp")

func shader(kind: String, modes: Array, defs: Array) -> Shader:
	var key := kind + "_" + "_".join(modes + defs).to_lower().replace(" ", "").replace(".", "p").replace("blend_add", "add").replace("cull_disabled", "two").replace("depth_draw_never", "nz")
	key = key.trim_suffix("_"); if shaders.has(key): return shaders[key]
	var p := "res://shaders/gen/" + key + ".gdshader"; var rm: Array = (["unshaded"] if kind == "basic" else []) + ["fog_disabled", "ambient_light_disabled"] + modes
	var s := "shader_type spatial;\nrender_mode " + ", ".join(rm) + ";\n"; for d in defs: s += "#define " + d + "\n"
	s += "#include \"res://shaders/" + kind + ".gdshaderinc\"\n"
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close(); var sh := Shader.new(); sh.code = s; sh.take_over_path(p); shaders[key] = sh; return sh

func material(sh: Shader, u: Dictionary, name := "") -> ShaderMaterial:
	var h := name if name else str(hash([sh.resource_path, var_to_str(u)])); if mats.has(h): return mats[h]
	var m := ShaderMaterial.new(); m.shader = sh; for k in u: m.set_shader_parameter(k, u[k])
	var p := A + "mat/" + h + ".tres"; ResourceSaver.save(m, p); m.take_over_path(p); mats[h] = m; return m

func mat(i: int, on_char := false) -> ShaderMaterial:
	var m: Dictionary = j.mats[i]; var modes := []; var defs := []; var u := {"u_color": v3(m.color)}
	if m.side == 2: modes.append("cull_disabled")
	if m.add: modes.append("blend_add")
	if m.tr: defs.append("BLEND"); u.u_op = m.op
	if m.map: defs.append("MAP"); u.u_map = tex(m.map)
	if m.vc: defs.append("VC")
	if m.type == "MeshBasicMaterial":
		if m.tag == "isle": defs.append("FAR 0.00001")
		elif m.fog: defs.append("FOG")
		if m.tr: modes.append_array(["depth_draw_never", "shadows_disabled"])
		return material(shader("basic", modes, defs), u, m.tag)
	if m.dt == false: return material(shader("basic", [], ["FOG", "LAMB", "FAR 0.00003"]), {"u_color": u.u_color})   # the wide ground under a stretch of road: always behind everything on it
	if m.spec: u.u_spec = v3(m.spec)
	u.u_shin = m.shin if m.shin else 1.0
	if m.emis and m.tag not in ["lamp", "window"]: u.u_emis = v3(m.emis)
	if m.emap: defs.append("EMAP")
	if m.nmap: defs.append("NMAP"); u.u_nmap = tex(m.nmap); u.u_ns = Vector2(m.nscale, -m.nscale)
	if m.smap: defs.append("SMAP"); u.u_smap = tex(m.smap)
	if m.kind.begins_with("wet"): defs.append("WET"); u.u_wet = tex(cloud()); u.u_wetk = Vector2(.1, .5) if m.kind == "wetasphalt" else Vector2(.05, .22)
	if m.kind == "rim": defs.append_array(["RIM 1.0", "RIM_POW 2.6", "SKIN"])
	if m.tag in ["lamp", "window", "jelly"]: defs.append(m.tag.to_upper())
	return material(shader("phong", modes, defs), u, m.tag if m.tag in ["wet"] else "")
var _cloud := ""
func cloud() -> String:
	if not _cloud: _cloud = JSON.parse_string(FileAccess.get_file_as_string(R + "life.json")).extra.cloud
	return _cloud

func geo(i: int, m: Material, skinned := false) -> ArrayMesh:
	var g: Dictionary = j.geos[i]; var a := []; a.resize(Mesh.ARRAY_MAX); var p := floats(g.p); var n := p.size() / 3; var P := PackedVector3Array(); P.resize(n); var N := PackedVector3Array(); N.resize(n); var fn := floats(g.n) if g.has("n") else PackedFloat32Array()
	for k in n: P[k] = Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]); N[k] = Vector3(fn[k * 3], fn[k * 3 + 1], fn[k * 3 + 2]) if fn.size() else Vector3.UP
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N
	if g.has("uv"):
		var f := floats(g.uv); var U := PackedVector2Array(); U.resize(n)
		for k in n: U[k] = Vector2(f[k * 2], f[k * 2 + 1])
		a[Mesh.ARRAY_TEX_UV] = U
	if g.has("c"):
		var f := floats(g.c); var C := PackedColorArray(); C.resize(n)
		for k in n: C[k] = Color(f[k * 3], f[k * 3 + 1], f[k * 3 + 2])
		a[Mesh.ARRAY_COLOR] = C
	var ix: PackedInt32Array
	if g.has("i"): ix = ints(g.i)
	else: ix = PackedInt32Array(range(n))
	for k in range(0, ix.size(), 3): var s := ix[k + 1]; ix[k + 1] = ix[k + 2]; ix[k + 2] = s   # Godot winds its triangles the other way round
	a[Mesh.ARRAY_INDEX] = ix
	if skinned: a[Mesh.ARRAY_BONES] = ints(g.j); a[Mesh.ARRAY_WEIGHTS] = floats(g.w)
	var me := ArrayMesh.new()
	if not g.has("i"): a = weld(a)
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, 0 if skinned else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); me.surface_set_material(0, m); return me
func weld(a: Array) -> Array:   # share identical corners
	var seen := {}; var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var U = a[Mesh.ARRAY_TEX_UV]; var C = a[Mesh.ARRAY_COLOR]; var keep := PackedInt32Array(); var map := PackedInt32Array(); map.resize(P.size())
	for k in P.size():
		var key := [P[k], N[k], U[k] if U else 0, C[k] if C else 0]; var at: int = seen.get(key, -1)
		if at < 0: at = keep.size(); seen[key] = at; keep.append(k)
		map[k] = at
	var b := []; b.resize(Mesh.ARRAY_MAX); var p2 := PackedVector3Array(); var n2 := PackedVector3Array(); for k in keep: p2.append(P[k]); n2.append(N[k])
	b[Mesh.ARRAY_VERTEX] = p2; b[Mesh.ARRAY_NORMAL] = n2
	if U:
		var u2 := PackedVector2Array()
		for k in keep: u2.append(U[k])
		b[Mesh.ARRAY_TEX_UV] = u2
	if C:
		var c2 := PackedColorArray()
		for k in keep: c2.append(C[k])
		b[Mesh.ARRAY_COLOR] = c2
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; for k in ix.size(): ix[k] = map[ix[k]]
	b[Mesh.ARRAY_INDEX] = ix; return b

func save(res: Resource, p: String) -> void: var e := ResourceSaver.save(res, p, ResourceSaver.FLAG_COMPRESS); assert(e == OK); res.take_over_path(p)

func prop_mat(k: String, c: Dictionary, walk := false) -> ShaderMaterial:
	var u := {"u_map": tex(c.map), "u_h": c.h, "u_shin": 16.0, "u_spec": Vector3.ONE * .102}
	if c.has("beast"):
		if c.beast == 2: u.u_shin = 14.0; u.u_spec = Vector3(.11, .09, .07); u.zc = c.zc; return material(shader("phong", ["cull_disabled"], ["MAP", "OWL", "RIM 1.0", "RIM_POW 2.6"]), u, "owl")
		u.u_shin = 30.0; u.u_spec = Vector3(.078, .094, .11); u.u_lift = .22; return material(shader("phong", ["cull_disabled"], ["MAP", "SHARK" if k == "reefshark" else "CRAB", "RIM 0.35", "RIM_POW 3.0"]), u, k)
	if c.body: u.u_shin = 10.0; u.u_spec = Vector3.ONE * .078; u.u_lift = c.lift; return material(shader("phong", [], ["MAP", "BODY " + str(3 if walk else int(c.body)), "RIM 0.7", "RIM_POW 2.6"]), u, k + ("_walk" if walk else ""))
	var defs := ["MAP", "PROP"]; if c.leaf: defs.append("LEAF"); u.u_leaf = c.leaf
	if c.wall: defs.append("WALL")
	else: defs.append("TINT")
	if c.leaf or c.lift or c.wall: u.u_lift = c.lift if c.lift else (.16 if c.leaf else .12)
	return material(shader("phong", ["cull_disabled"] if c.leaf else [], defs), u, k)

func build_props() -> void:
	open("props"); pj = j.props; var info := {}
	for k in pj:
		var c: Dictionary = pj[k]; var m := prop_mat(k, c)
		if c.get("body", 0) == 1: prop_mat(k, c, true)
		for part in ["g", "lo", "far"]:
			if c[part] >= 0: var me := geo(int(c[part]), m); save(me, A + "props/" + k + ("" if part == "g" else "_" + part) + ".res"); props[k + ("" if part == "g" else "_" + part)] = me
		info[k] = {"lo": c.lo >= 0, "far": c.far >= 0, "body": c.get("body", 0)}
		if k == "owl": info[k].glow = c.glow; info[k].head = c.head
	var f := FileAccess.open(A + "props.json", FileAccess.WRITE); f.store_string(JSON.stringify(info))

var mesh_cache := {}
func node(d: Dictionary) -> Node3D:
	var o: Node3D; var mi := 0
	if d.has("inst"): o = instances(d.inst)
	elif d.has("prop"):
		if d.has("tint"): o = one(d.prop, d.tint)
		else: o = MeshInstance3D.new(); o.mesh = props[d.prop]
	elif d.has("g"):
		var key := [int(d.g), int(d.m)]; if not mesh_cache.has(key): mesh_cache[key] = geo(int(d.g), mat(int(d.m)))
		o = MeshInstance3D.new(); o.mesh = mesh_cache[key]
	elif not d.has("kids") and not d.has("n"): return null
	else: o = Node3D.new()
	var t: Array = d.t; o.transform = Transform3D(Basis(Quaternion(t[3], t[4], t[5], t[6]).normalized()) * Basis.from_scale(Vector3(t[7], t[8], t[9])), v3(t))
	if o is GeometryInstance3D and not d.has("cs") and not d.has("inst"): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d.has("n"): o.name = d.n
	for k in d.get("kids", []):
		var c := node(k)
		if c: o.add_child(c)
	if o.get_class() == "Node3D" and o.get_child_count() == 0 and not d.has("n"): return null
	return o
func custom(o: Transform3D) -> Color: return Color(o.origin.x, o.origin.z, o.basis.z.normalized().z, 0)
func one(k: String, tint) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.instance_count = 1; mm.mesh = props[k]; mm.set_instance_transform(0, Transform3D.IDENTITY); mm.set_instance_color(0, Color(tint[0], tint[1], tint[2])); mm.set_instance_custom_data(0, Color(0, 0, 1, 0))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; return o
func instances(d: Dictionary) -> MultiMeshInstance3D:
	var n := int(d.n); var M := floats(d.m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.instance_count = n; mm.mesh = props.get(d.k + "_lo", props[d.k]); var C = floats(d.c) if d.c else null
	for i in n:
		var b := i * 16; var t := Transform3D(Vector3(M[b], M[b + 1], M[b + 2]), Vector3(M[b + 4], M[b + 5], M[b + 6]), Vector3(M[b + 8], M[b + 9], M[b + 10]), Vector3(M[b + 12], M[b + 13], M[b + 14]))
		mm.set_instance_transform(i, t); mm.set_instance_color(i, Color(C[i * 3], C[i * 3 + 1], C[i * 3 + 2]) if C else Color.WHITE); mm.set_instance_custom_data(i, custom(t))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.set_meta("kind", d.k); o.set_meta("mid", v3(d.mid)); o.set_meta("rad", d.rad); return o
func scene(d: Dictionary, p: String, meta := {}) -> void:
	var o := node(d); for k in meta: o.set_meta(k, meta[k])
	own(o, o); var ps := PackedScene.new(); ps.pack(o); save(ps, p); o.free()
func own(o: Node, root: Node) -> void:
	for c in o.get_children(): c.owner = root; own(c, root)

func build_leg(n: String) -> void:
	open(n); mesh_cache.clear(); scene(j.tree, A + "legs/" + n.trim_prefix("leg_") + ".scn", {"theme": j.theme, "len": j.len, "jl": j.jl, "back": j.back, "allowed": PackedInt32Array(j.allowed)})
func build_things() -> void:
	open("things"); mesh_cache.clear(); var info := {}
	for th in j.obst:
		info[th] = {}
		for ty in j.obst[th]:
			info[th][ty] = []
			for i in j.obst[th][ty].size(): var o: Dictionary = j.obst[th][ty][i]; scene(o.tree, A + "things/%s_%s_%d.scn" % [th, ty, i]); info[th][ty].append(o.box)
	for q in j.qte: scene(j.qte[q], A + "things/" + q + ".scn")
	for u in j.ups: scene(j.ups[u], A + "things/up_" + u + ".scn")
	save(geo(int(j.coin.g), mat(int(j.coin.m))), A + "things/coin.res")
	var f := FileAccess.open(A + "things.json", FileAccess.WRITE); f.store_string(JSON.stringify(info))
func build_life() -> void:
	open("life"); mesh_cache.clear(); scene(j.tree, A + "life.scn"); var f := FileAccess.open(A + "life.json", FileAccess.WRITE); f.store_string(JSON.stringify(j.extra))
func build_chars() -> void:
	for k in Array(DirAccess.get_files_at(R)).filter(func(x): return x.begins_with("char_") and x.ends_with(".json")).map(func(x): return x.trim_prefix("char_").get_basename()):
		open("char_" + k); mesh_cache.clear(); var u := {"u_map": tex(j.tex.classic), "u_shin": 22.0, "u_spec": Vector3.ONE * .133}; var defs := ["MAP", "RIM 1.0", "RIM_POW 2.6", "SKIN"]
		if j.nmap: defs.append("NMAP"); u.u_nmap = tex(j.nmap)
		if j.glow: defs.append("EMAP"); u.u_emis = Vector3.ONE * j.glow
		var me := geo(int(j.g), material(shader("phong", [], defs), u, "char_" + k), true); save(me, A + "char/" + k + ".res")
		var sk := Skin.new(); for i in j.bones.size(): var m: Array = j.bones[i].ib; sk.add_bind(i, Transform3D(v3(m.slice(0, 3)), v3(m.slice(4, 7)), v3(m.slice(8, 11)), v3(m.slice(12, 15))))
		save(sk, A + "char/" + k + "_skin.res")
		for h in j.hats: scene(j.hats[h], A + "char/" + k + "_" + h + ".scn")
		var d := j.duplicate(); for x in ["geos", "mats", "hats", "g", "nmap", "glow"]: d.erase(x)
		for b in d.bones: b.erase("ib"); b.erase("t")
		d.hats = j.hats.keys(); var f := FileAccess.open(A + "char/" + k + ".json", FileAccess.WRITE); f.store_string(JSON.stringify(d))
func build_moves() -> void:   # recorded movement, as plain numbers
	var b := FileAccess.get_file_as_bytes(R + "moves.bin"); var f := FileAccess.open(A + "moves.dat", FileAccess.WRITE); f.store_buffer(b.compress(FileAccess.COMPRESSION_DEFLATE)); var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(R + "moves.json")); h.bytes = b.size()
	var g := FileAccess.open(A + "moves.json", FileAccess.WRITE); g.store_string(JSON.stringify(h))
