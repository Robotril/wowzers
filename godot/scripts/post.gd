class_name Post
extends Control
# The 3D picture is drawn to its own surface, at a size the device can keep up with, then graded: glow, sun shafts, colour, a hint of speed blur.
var g: Game; var bright := SubViewport.new(); var blur := [SubViewport.new(), SubViewport.new()]; var rects := []; var grade := ShaderMaterial.new(); var show := TextureRect.new(); var mb := 0.0
var budget := 1.0; var slow := 0; var fast := 0; var acc := 0.0; var frames := 0; var low := false; var prev := 0.0; var f0 := 0.0; var capped := false   # what "Auto" has learnt about this device
var sizes := Vector2i.ZERO
func setup(game: Game) -> void:
	g = game; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; g.view.own_world_3d = true; g.view.msaa_3d = Viewport.MSAA_DISABLED; g.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; g.view.positional_shadow_atlas_size = 0; g.view.handle_input_locally = false; add_child(g.view)
	pass_(bright, "bright", g.view); pass_(blur[0], "blur", bright); pass_(blur[1], "blur", blur[0])
	grade.shader = load("res://shaders/grade.gdshader"); grade.set_shader_parameter("t", g.view.get_texture()); grade.set_shader_parameter("b", blur[1].get_texture()); show.material = grade; show.texture = g.view.get_texture(); show.set_anchors_preset(PRESET_FULL_RECT); show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; show.stretch_mode = TextureRect.STRETCH_SCALE; show.mouse_filter = MOUSE_FILTER_IGNORE; add_child(show)
func pass_(v: SubViewport, shader: String, from: SubViewport) -> void:
	v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR; add_child(v)
	var r := ColorRect.new(); r.set_anchors_preset(PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + shader + ".gdshader"); m.set_shader_parameter("t", from.get_texture()); r.material = m; v.add_child(r); rects.append([v, r, m, from])
func fit() -> void:   # total pixels drawn per frame is capped: big or very sharp screens would otherwise draw millions
	var w := Vector2(get_window().size)
	if w.x < 2 or w.y < 2:
		return
	low = Save.gfx == "low"; var touch := DisplayServer.is_touchscreen_available(); var cap := (3.2e6 if Save.gfx == "high" else .7e6 if low else 2.2e6 if touch else 1.5e6) * budget
	var k := minf(1, sqrt(cap / (w.x * w.y))); sizes = Vector2i(maxi(2, roundi(w.x * k)), maxi(2, roundi(w.y * k))); g.view.size = sizes; var q := Vector2i(maxi(1, sizes.x / 4), maxi(1, sizes.y / 4))
	for r in rects: r[0].size = q; r[1].size = q; r[0].render_target_update_mode = SubViewport.UPDATE_DISABLED if low else SubViewport.UPDATE_ALWAYS; r[2].set_shader_parameter("px", Vector2.ONE / Vector2(r[3].size))
	grade.set_shader_parameter("on", 0.0 if low else 1.0); g.world.flat = low; g.world.sun.visible = not low
func tick(dt: float) -> void:
	var s := g.s; mb += ((minf(.02, maxf(0, s.v * s.ts - 15) * .0014) if g.mode == "run" else 0.0) - mb) * .08; grade.set_shader_parameter("mb", mb)
	var d := g.world.sky.basis * g.world.sun_dir(); var at := g.cam.position + d * 200; var see := 0.0; var uv := Vector2.ZERO
	if not g.cam.is_position_behind(at): uv = g.cam.unproject_position(at) / Vector2(g.view.size); see = maxf(0, 1 - maxf(0, maxf(absf(uv.x * 2 - 1), absf(uv.y * 2 - 1)) - .9) * 2)
	grade.set_shader_parameter("sun_p", Vector3(uv.x, uv.y, see * .02 * (1 - g.world.night)))
	if Save.gfx == "auto" and g.mode == "run":   # "Auto" watches the real frame rate for a few seconds at a time and settles on a size that runs smoothly
		var d_ := get_process_delta_time(); var odd := d_ > .06 and prev < .06; prev = d_
		if odd: return   # one long frame is a hiccup, not a slow device
		acc += d_; frames += 1
		if acc > 1.2:
			var f := frames / acc; acc = 0; frames = 0
			if f < 55 and budget > .3 and not capped:
				slow += 1
				if slow > 1:
					slow = 0
					if budget == 1: f0 = f
					if budget < .5 and f < f0 + 2: capped = true; budget = 1.0   # smaller pictures don't help (the phone is saving power, say): keep it sharp
					else: budget *= .8 if f > 45 else .65
					fit()
			else: slow = 0
