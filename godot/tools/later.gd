extends SceneTree
# Lists the files that only the locked maps use, one per line, in build/later.txt, and the outfits you have to buy in build/outfits.txt. tools/split.py moves those out of the first download.
const A := "res://assets/"
func ls(d: String, f: Callable) -> Array: return Array(DirAccess.get_files_at(A + d)).filter(func(x): return not x.ends_with(".import") and f.call(x)).map(func(x): return A + d + "/" + x)
func walk(p: String, seen: Dictionary) -> void:
	if seen.has(p): return
	seen[p] = true
	for d in ResourceLoader.get_dependencies(p): walk(d.get_slice("::", 2) if "::" in d else d, seen)
func _init() -> void:
	var early := ["beach", "street"]; var code := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"): code += FileAccess.get_file_as_string("res://scripts/" + f)
	var mine := func(x: String) -> bool: return x.get_slice("_", 0) not in ["forest", "ocean", "junk", "wreck", "pigs"]
	var used := {"man": 1, "woman": 1, "elder": 1}
	for p in ls("legs", mine) + [A + "life.scn"]:
		var n: Node = load(p).instantiate()
		for c in n.find_children("*", "", true, false):
			if c.has_meta("kind"): used[c.get_meta("kind")] = 1
		n.free()
	var prop := func(x: String) -> bool: return ("props/" + x.get_basename()) in code or used.has(x.get_basename().trim_suffix("_lo").trim_suffix("_far"))
	var core := {}; var rest := {}
	var own := ls("char", func(x): return x.ends_with(".json") and x.get_basename() not in Data.START).map(func(x): return x.get_file().get_basename())   # characters and outfits with a model of their own: one pack each
	var mine_too := func(x: String) -> bool: return not own.any(func(n): return x in [n + ".json", n + ".res", n + "_skin.res"])
	for p in ls("legs", mine) + ls("things", mine) + ls("props", prop) + ls("char", mine_too) + [A + "life.scn", "res://main.tscn"]: walk(p, core)
	for p in ls("legs", func(x): return not mine.call(x)) + ls("things", func(x): return not mine.call(x)) + ls("props", func(x): return not prop.call(x)): walk(p, rest)
	var had := {}
	for n in own:
		var seen := {}
		for x in [".json", ".res", "_skin.res"]: walk(A + "char/" + n + x, seen)
		var l := []
		for p in seen:
			if core.has(p): continue
			if p.begins_with(A): l.append(p); had[p] = 1; rest.erase(p)
			else: core[p] = 1   # shaders
		var h2 := FileAccess.open("res://build/skin_" + n + ".txt", FileAccess.WRITE); h2.store_string("\n".join(l)); h2.close()
	for p in ls("mat", func(x): return not had.has(A + "mat/" + x)):   # materials the code asks for by name, and any that nothing uses
		if not core.has(p): walk(p, core if p.ends_with("_walk.tres") else rest)
	var out := []
	for p in rest:
		if not core.has(p) and p.begins_with(A) and (not p.begins_with(A + "tex") or p.get_file().get_basename() not in code): out.append(p)
	var skins := []
	for k in Data.START:
		var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(A + "char/" + k + ".json")).tex
		for o in t:
			if o != "classic" and t[o] != t.classic: skins.append(A + "tex/" + t[o] + ".webp")
	out = out.filter(func(x): return x not in skins)
	var h := FileAccess.open("res://build/outfits.txt", FileAccess.WRITE); h.store_string("\n".join(skins)); h.close()
	var f := FileAccess.open("res://build/later.txt", FileAccess.WRITE); f.store_string("\n".join(out)); f.close(); print(out.size(), " files for later"); quit()
