extends Node
# The home screen comes up first; everything a run needs is read in and drawn once behind it, a little per frame, so nothing stutters later.
# In a browser the first download only holds the home screen and the two maps that are open from the start. The other maps follow behind the scenes, and end-screen pictures are fetched while you are still falling. Everywhere else it is all there already.
var g: Game; var here := {}; var base := ""; var rush := false; var core := false; var done := 0; var total := 1; var pics := {}; var warmed := {}
func _ready() -> void:
	for k in Data.THEMES: here[k] = k in Data.EARLY or ResourceLoader.exists("res://assets/legs/" + k + "_start.scn")
	if OS.has_feature("web"): base = str(JavaScriptBridge.eval("new URL('.', location.href).href", true))
func mark(n: String) -> void:   # shows up in the browser's timing tools
	if OS.has_feature("web"): JavaScriptBridge.eval("performance.mark('%s'); window.onMark && onMark('%s')" % [n, n])
func has(k: String) -> bool: return here.get(k, true)
func all_in() -> bool: return not here.values().has(false)
func fetch(file: String) -> PackedByteArray:
	for i in 4:
		var h := HTTPRequest.new(); add_child(h); var e := h.request(base + file); var r: Array = await h.request_completed if e == OK else [1, 0, [], PackedByteArray()]; h.queue_free()
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200: return r[3]
		await get_tree().create_timer(2.0 * (i + 1)).timeout
	return PackedByteArray()
func pack(n: String) -> bool:   # download a pack and open it
	var b: PackedByteArray
	while b.is_empty():
		b = await fetch(n + ".pck")
		if b.is_empty(): await get_tree().create_timer(15).timeout
	var p := "/tmp/" + n + ".pck"; var f := FileAccess.open(p, FileAccess.WRITE); f.store_buffer(b); f.close(); var good := ProjectSettings.load_resource_pack(p, false)
	if not good: push_error(n + " did not open")
	return good
func skin(tex: Dictionary, o: String) -> Texture2D:   # an outfit's texture, or the everyday one while it is still on its way
	var p: String = "res://assets/tex/" + tex.get(o, tex.classic) + ".webp"
	return load(p if ResourceLoader.exists(p) else "res://assets/tex/" + tex.classic + ".webp")
var coming := {}
func exists(f: String) -> bool: return ResourceLoader.exists("res://assets/char/" + f + ".res")
func form(f: String) -> void:   # a character or outfit with a model of its own comes in a small pack of its own, when you first look at it
	if exists(f) or not base: return
	if not coming.has(f): coming[f] = true; await pack("skin_" + f); coming.erase(f)
	while coming.has(f): await get_tree().process_frame
func bring(r: Runner, f: String) -> void:
	await form(f)
	if exists(f) and g and g.mode == "menu" and Data.form(r.key, r.wish) == f:
		r.wear(r.wish)
		if r == g.me: g.sel_t = 0; g.ui.dress()
func behind() -> void:
	await prepare(); mark("ready"); core = true
	if all_in(): return
	if await pack("outfits"):
		for r in g.runners.values(): var o: String = r.wish; r.worn = ""; r.wear(o)
	for k in Data.ORDER: await form(Data.form(k, Save.wears(k))); dress_all()
	if not await pack("later"): return
	await prepare()
	for k in here: here[k] = true
	mark("maps")
	if g.mode == "menu" and g.preview: g.reset()
func dress_all() -> void:
	if g.mode == "menu" and not g.trying:
		for k in g.runners: g.runners[k].wear(Save.wears(k))
func prepare() -> void:   # read in the scenery that has arrived and get its shaders ready
	var todo := (g.scenes_in("things") + g.scenes_in("legs")).filter(func(x): return not g.world.scenes.has(x)); done = 0; total = todo.size() + 32
	for k in g.world.prop_info: g.world.load_prop(k); await quiet()
	for x in todo: g.world.scene(x); done += 1; await quiet()
	while await g.warm_some(8 if rush else 1): done = mini(total, done + (8 if rush else 1)); await quiet()
var last := 0
func quiet() -> void:   # leave the game time to draw; while you are running, wait until you are done
	if rush:
		if Time.get_ticks_msec() - last > 80: g.ui.loading(minf(1, float(done) / total)); await get_tree().process_frame; last = Time.get_ticks_msec()
		return
	await get_tree().process_frame; await get_tree().process_frame
	while g.mode not in ["menu", "over"] and not rush: await get_tree().process_frame
func ready_for(k: String) -> bool: return core and has(k)
func wait(k: String) -> void:   # you want to run before it is all in: get on with it
	rush = true
	while not ready_for(k): await get_tree().process_frame
	rush = false
func art(k: String) -> void:
	if not pics.has(k): pics[k] = null; fill(k)
func fill(k: String) -> void:
	var p := "res://assets/art/" + k + ".webp"
	if ResourceLoader.exists(p): pics[k] = load(p); return
	if not base: return
	var b := await fetch("art/" + k + ".webp"); var im := Image.new()
	if b.is_empty() or im.load_webp_from_buffer(b) != OK: pics.erase(k); return
	pics[k] = ImageTexture.create_from_image(im)
