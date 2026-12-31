extends SceneTree
# Adds Mixamo clips to models/moves.bin (the web game reads it straight, tools/export.js passes it on to this project).
# Run: godot --headless --path godot -s tools/bake_moves.gd -- name=/path/to/Clip.fbx ...   A clip with a name already in there is replaced. The FBX files themselves stay out of the repository.
const FILE := "../models/moves.bin"
const FPS := 30.0
func _init() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join(FILE); var raw := FileAccess.get_file_as_bytes(path); var n := raw.decode_u32(0)
	var h: Dictionary = JSON.parse_string(raw.slice(4, 4 + n).get_string_from_utf8()); var data := raw.slice(4 + n); var st: int = h.bones.size() * 4 + 4
	for a in OS.get_cmdline_user_args():
		var name := a.get_slice("=", 0); var got := bake(a.get_slice("=", 1), h.bones); var keep := PackedByteArray(); var at := 0; var clips := {}
		for k in h.clips:   # repack without the clip being replaced
			if k == name: continue
			var c: Dictionary = h.clips[k]; keep.append_array(data.slice(int(c.at) * st * 2, (int(c.at) + int(c.n)) * st * 2)); c.at = at; at += int(c.n); clips[k] = {"at": c.at, "n": int(c.n), "dur": c.dur, "loop": int(c.loop), "dist": c.dist}
		clips[name] = {"at": at, "n": got.n, "dur": snappedf(got.dur, .0001), "loop": 0, "dist": snappedf(got.dist, .001)}; keep.append_array(got.d); data = keep; h.clips = clips; print(name, " ", clips[name], " hips ", got.path)
	var js := JSON.stringify(h)
	while (js.to_utf8_buffer().size() % 4) != 0: js += " "   # the numbers after it must start on an even byte
	var jb := js.to_utf8_buffer(); var out := PackedByteArray(); out.resize(4); out.encode_u32(0, jb.size()); out.append_array(jb); out.append_array(data); var f := FileAccess.open(path, FileAccess.WRITE); f.store_buffer(out); f.close(); quit()
func bake(file: String, bones: Array) -> Dictionary:
	var doc := FBXDocument.new(); var state := FBXState.new(); assert(doc.append_from_file(file, state) == OK); var root := doc.generate_scene(state, FPS); get_root().add_child(root)
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]; var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]; var an: Animation = null
	for k in ap.get_animation_list():
		if an == null or keys(ap.get_animation(k)) > keys(an): an = ap.get_animation(k)   # files can carry an empty placeholder take too
	var ids := []; var up := Transform3D.IDENTITY; var at: Node3D = sk
	while at: up = at.transform * up; at = at.get_parent() as Node3D
	for b in bones:
		var i := -1
		for j in sk.get_bone_count():
			if sk.get_bone_name(j).trim_prefix("mixamorig_").trim_prefix("mixamorig:") == b: i = j
		assert(i >= 0, b); ids.append(i)
	var rest := []
	for i in ids:
		rest.append((up * sk.get_bone_global_rest(i)))
	var hh: float = rest[0].origin.y; var floor_y := INF
	for r in rest: floor_y = minf(floor_y, r.origin.y)
	hh = rest[0].origin.y
	var n := maxi(2, roundi(an.length * FPS) + 1); var d := PackedByteArray(); d.resize(n * (bones.size() * 4 + 4) * 2); var o := 0; var pos := []; var low := []
	for f in n:
		var now := pose(sk, an, minf(an.length, f / FPS)); var y := INF
		for k in ids.size():
			var t: Transform3D = up * now[ids[k]]; var q: Quaternion = (t.basis.get_rotation_quaternion() * rest[k].basis.get_rotation_quaternion().inverse()).normalized()
			for v in [q.x, q.y, q.z, q.w]: d.encode_s16(o, roundi(v * 32767)); o += 2
			var thick: float = rest[k].origin.y if bones[k].ends_with("ToeBase") or bones[k].ends_with("Foot") else hh * .09
			y = minf(y, t.origin.y - thick)
		pos.append((up * now[ids[0]]).origin); low.append(y); o += 8
	for f in n:   # sideways and up-down travel of the hips are kept; the travel along the road is left to the game
		var p: Vector3 = pos[f]; var i := (f + 1) * (bones.size() * 4 + 4) * 2 - 8
		d.encode_s16(i, roundi((p.x - pos[0].x) / hh * 1e4)); d.encode_s16(i + 2, roundi(p.y / hh * 1e4)); d.encode_s16(i + 4, 0); d.encode_s16(i + 6, roundi(low[f] / hh * 1e4))
	var trace := []
	for f in range(0, n, maxi(1, n / 10)):
		trace.append("%.2f,%.2f,%.2f/%.2f" % [pos[f].x / hh, pos[f].y / hh, pos[f].z / hh, low[f] / hh])
	root.queue_free(); return {"n": n, "dur": an.length, "dist": (pos[-1].z - pos[0].z) / hh, "d": d, "path": trace}
func keys(a: Animation) -> int:
	var n := 0
	for i in a.get_track_count(): n += a.track_get_key_count(i)
	return n
func pose(sk: Skeleton3D, an: Animation, t: float) -> Array:   # where every bone is at this moment, worked out from the parents down
	var local := []; var out := []
	for i in sk.get_bone_count(): local.append(sk.get_bone_rest(i))
	for i in an.get_track_count():
		var b := sk.find_bone(an.track_get_path(i).get_concatenated_subnames())
		if b < 0: continue
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D: local[b].basis = Basis(an.rotation_track_interpolate(i, t))
		elif an.track_get_type(i) == Animation.TYPE_POSITION_3D: local[b].origin = an.position_track_interpolate(i, t)
	for i in local.size(): var p := sk.get_bone_parent(i); out.append(out[p] * local[i] if p >= 0 else local[i])
	return out
