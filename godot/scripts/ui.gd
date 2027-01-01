class_name UI
extends Control
# Every screen: home, the run, prompts, game over and the side boards. Sizes are in rem, like the original page, so it all grows with the screen.
const INK := Color("0b2340"); const AQUA := Color("0f8fa6"); const DEEP := Color("0d5f86"); const GOLD := Color("ffc93c"); const PINK := Color("ff7a3d"); const PALE := Color("d6f1f4"); const SEG := Color("17395c")
const ICONS := {"heart": '<path d="M12 20.5C5 15 3 12 3 8.7A4.7 4.7 0 0112 6.5a4.7 4.7 0 019 2.2c0 3.3-2 6.3-9 11.8z"/>', "card": '<path stroke-linejoin="round" d="M3 6h18v12H3zM3 10h18M7 14.5h4"/>', "magnet": '<path d="M5 4v8a7 7 0 0014 0V4M5 8h4M15 8h4M9 4v8a3 3 0 006 0V4M5 4h4M15 4h4"/>', "left": '<path d="M15 5l-7 7 7 7"/>', "right": '<path d="M9 5l7 7-7 7"/>', "up": '<path d="M12 19V5M5 12l7-7 7 7"/>', "down": '<path d="M12 5v14M5 12l7 7 7-7"/>', "sound": '<path d="M4 9v6h4l5 4V5L8 9z"/><path d="M16.5 8.5a5 5 0 010 7M19 6a8.5 8.5 0 010 12"/>', "mute": '<path d="M4 9v6h4l5 4V5L8 9z"/><path d="M17 9l5 6M22 9l-5 6"/>', "split": '<path d="M12 21v-7M12 14L6 8M12 14l6-6M6 8H3V5M6 8V5H3M18 8h3V5M18 8V5h3"/>', "trophy": '<path d="M8 4h8v5a4 4 0 01-8 0zM8 6H4.5a3 3 0 003.5 4M16 6h3.5A3 3 0 0116 10M12 13v4M8.5 20h7M10 17h4"/>', "gear": '<path stroke-linejoin="round" d="M19.0 10.4L22.1 10.4L22.1 13.6L19.0 13.6L18.1 15.8L20.3 18.0L18.0 20.3L15.8 18.1L13.6 19.0L13.6 22.1L10.4 22.1L10.4 19.0L8.2 18.1L6.0 20.3L3.7 18.0L5.9 15.8L5.0 13.6L1.9 13.6L1.9 10.4L5.0 10.4L5.9 8.2L3.7 6.0L6.0 3.7L8.2 5.9L10.4 5.0L10.4 1.9L13.6 1.9L13.6 5.0L15.8 5.9L18.0 3.7L20.3 6.0L18.1 8.2z"/><circle cx="12" cy="12" r="3"/>', "owl": '<path d="M6 4l2.5 3h7L18 4v9a6 6 0 01-12 0z"/><circle cx="9.5" cy="11" r="1.8"/><circle cx="14.5" cy="11" r="1.8"/><path d="M11 14.5l1 1.2 1-1.2"/>', "flag": '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>', "lock": '<path d="M5 11h14v9H5zM8 11V8a4 4 0 018 0v3"/>', "x": '<path d="M5.5 5.5l13 13M18.5 5.5l-13 13"/>'}
class Art extends Control:   # a control that draws itself with a function
	var f: Callable
	func _init(fn := Callable()) -> void: f = fn; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if f:
			f.call(self)
var g: Game; var rem := 16.0; var W := 390.0; var H := 844.0; var wide := false; var short := false; var touch := false; var page := ""; var root := Control.new(); var icons := {}; var sf := 1.0
var spicy: Font = load("res://assets/fonts/spicy-rice.ttf"); var bold: Font = load("res://assets/fonts/overlock-black.ttf"); var fonts := {}
var hud: Control; var menu: Control; var dlg: Control; var panel: Control; var panel_kind := ""; var cover: Control; var fxl: Control; var life_a: Art; var boost_a: Art; var boost_on := false; var solids := {}
var d_num: Label; var d_m: Label; var d_best: Label; var bar: Art; var close := .4; var coin_box: Control; var coin_n: Label; var zone_l: Label; var hint_l: Label; var nm_l: Label; var qte: Control; var q_label: Label; var q_key: Label; var q_ring: Art; var q_icon: TextureRect; var q_p := 0.0; var q_ok := false; var cue_a: Art; var cue_k := ""
var name_l: Label; var dots: Control; var pic: TextureRect; var purse_l: Label; var buy_b: Button; var map_b: Button; var go: Control; var lock_b: HBoxContainer; var play_b: Button; var streaks: ColorRect; var burst: ColorRect; var pow_a: Art; var last_d := 0; var coin_c := 0; var last_over := []; var tw := {}; var worn := ""

func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; root.mouse_filter = MOUSE_FILTER_IGNORE; add_child(root); touch = DisplayServer.is_touchscreen_available()
func fit() -> void:   # any change of screen size lays everything out again
	var w := get_window()
	sf = 1.0
	if OS.has_feature("web") or OS.has_feature("mobile"):
		sf = maxf(1, DisplayServer.screen_get_scale())
	w.content_scale_factor = sf; W = w.size.x / sf; H = w.size.y / sf; rem = clampf(7 + minf(W, H) * .015, 16, 36); wide = W / H >= 1.1; short = H <= 560; icons.clear(); solids.clear(); fonts.clear(); build()
func R(x: float) -> float: return x * rem

# ---------- small building blocks ----------
func disp(px: float) -> Font:
	var k := roundi(px)
	if not fonts.has(k):
		var f := FontVariation.new()
		f.base_font = spicy
		f.spacing_space = roundi(px * .16)
		f.spacing_glyph = roundi(px * .01)
		fonts[k] = f
	return fonts[k]
func style(c: Control, px: float, display: bool, col := Color.WHITE, stroke := 0.0) -> void:
	c.add_theme_font_override("font", disp(px) if display else bold)
	c.add_theme_font_size_override("font_size", roundi(px))
	if c is Label:
		c.add_theme_color_override("font_color", col)
	if stroke > 0: c.add_theme_color_override("font_outline_color", INK); c.add_theme_constant_override("outline_size", roundi(px * stroke * STROKE))
const STROKE := 1.0
func text(t: String, size: float, display := true, stroke := 0.0, col := Color.WHITE) -> Label:   # size in rem
	var l := Label.new(); l.text = t; l.mouse_filter = MOUSE_FILTER_IGNORE; style(l, R(size), display, col, stroke); return l
func para(l: Label, w: float, centre := false) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	l.add_theme_constant_override("line_spacing", 0)
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
func icon(n: String, px: float, col := Color.WHITE, sw := 2.6) -> Texture2D:
	var k := "%s%d%s%s" % [n, px, col, sw]
	if not icons.has(k):
		var im := Image.new(); var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#%s" stroke-width="%s" stroke-linecap="square" stroke-linejoin="miter">%s</svg>' % [col.to_html(false), sw, ICONS[n]]; im.load_svg_from_string(svg, maxf(.1, px * sf / 24.0)); icons[k] = ImageTexture.create_from_image(im)
	return icons[k]
func solid(n: String, px: float, fill: Color) -> Texture2D:   # the same icon, filled in and with a dark edge
	var k := "%s%d%s" % [n, px, fill]
	if not solids.has(k):
		var im := Image.new(); im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="-2 -2 28 28" fill="#%s" stroke="#0b2340" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round">%s</svg>' % [fill.to_html(false), ICONS[n]], maxf(.1, px * sf / 28.0)); solids[k] = ImageTexture.create_from_image(im)
	return solids[k]
func pict(n: String, size: float, col := Color.WHITE, sw := 2.6) -> TextureRect: var t := TextureRect.new(); t.texture = icon(n, R(size), col, sw); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2.ONE * R(size); t.mouse_filter = MOUSE_FILTER_IGNORE; return t
func box(col: Color, r: float, border := 0.0, bc := INK) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(roundi(r))
	b.corner_detail = 12
	if border > 0:
		b.set_border_width_all(roundi(border))
		b.border_color = bc
	return b
func pad(b: StyleBoxFlat, l: float, t: float, r := -1.0, bt := -1.0) -> StyleBoxFlat: b.content_margin_left = l; b.content_margin_top = t; b.content_margin_right = r if r >= 0 else l; b.content_margin_bottom = bt if bt >= 0 else t; return b
func put(c: Control, to: Control, x: float, y: float, w: float, h: float) -> Control: to.add_child(c); c.position = Vector2(x, y); c.size = Vector2(w, h); c.pivot_offset = c.size / 2; return c
func button(face: Color, over_c: Color, radius: float, act: Callable, press := .95) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_ALL
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, box(face, radius))
	for st in ["hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(st, box(face if touch else over_c, radius))
	var f := box(Color.TRANSPARENT, radius + 4, 4, Color.WHITE)
	f.draw_center = false
	f.set_expand_margin_all(6)
	b.add_theme_stylebox_override("focus", f if not touch else StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.pressed.connect(act); b.button_down.connect(func(): anim(b, "press").tween_property(b, "scale", Vector2.ONE * press, .08)); b.button_up.connect(func(): anim(b, "press").tween_property(b, "scale", Vector2.ONE, .16)); return b
func ink(b: Button, c: Color) -> void:
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(n, c)
func round_btn(n: String, size: float, act: Callable, sw := 2.6) -> Button: var b := button(INK, DEEP, R(size), act, .9); b.icon = icon(n, R(1.25), Color.WHITE, sw); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_constant_override("icon_max_width", roundi(R(1.25))); b.custom_minimum_size = Vector2.ONE * R(size); return b
func big(t: String, size: float, act: Callable) -> Button:   # the yellow button: it has a thick orange edge underneath and presses down onto it
	var b := button(Color.TRANSPARENT, Color.TRANSPARENT, R(3), act, 1.0); style(b, R(size), true); ink(b, INK); b.add_theme_color_override("font_disabled_color", INK); b.text = t; var a := Art.new(); a.show_behind_parent = true; a.set_anchors_preset(PRESET_FULL_RECT); b.add_child(a)
	a.f = func(c: Art) -> void:
		var dn := b.button_pressed; var off := b.disabled; var e := R(.1 if dn else .4); var o := R(.22); var y := R(.3) if dn else 0.0; var s := b.size; var rad := s.y / 2; var hot := b.is_hovered() and not touch
		c.draw_style_box(box(INK, rad + o), Rect2(-o, y - o, s.x + o * 2, s.y + o * 2 + e)); c.draw_style_box(box(Color("7e90a3") if off else PINK, rad), Rect2(0, y + e, s.x, s.y)); c.draw_style_box(box(Color("b9c6d2") if off else Color("ffd866") if hot else GOLD, rad), Rect2(0, y, s.x, s.y))
	var redo := func(): a.queue_redraw()
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, pad(box(Color.TRANSPARENT, 0), 0, R(.6), 0, 0))
	for sg in [b.button_down, b.button_up, b.mouse_entered, b.mouse_exited]: sg.connect(redo)
	redo.call(); return b
func coin_art(size: float) -> Art:
	var a := Art.new(func(c: Art) -> void: var r := R(size) / 2; var m := c.size / 2; c.draw_circle(m, r + R(.14), INK, true, -1, true); c.draw_circle(m, r, Color("f29a1f"), true, -1, true); c.draw_circle(m, r - R(.22), GOLD, true, -1, true)); a.custom_minimum_size = Vector2(R(size), R(size)); a.size_flags_vertical = SIZE_SHRINK_CENTER; return a
func anim(o: Object, k := "a") -> Tween:
	var id := str(o.get_instance_id()) + k
	if tw.has(id) and tw[id].is_valid():
		tw[id].kill()
	tw[id] = create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT); tw[id].bind_node(o); return tw[id]
func hbox(gap: float) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", roundi(R(gap))); h.mouse_filter = MOUSE_FILTER_IGNORE; return h
func vbox(gap: float) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", roundi(R(gap))); v.mouse_filter = MOUSE_FILTER_IGNORE; return v
func gap(h: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = R(h); c.mouse_filter = MOUSE_FILTER_IGNORE; return c
func layer() -> Control:   # one full-screen sheet
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size = Vector2(W, H); root.add_child(c); return c
func radial(code: String) -> ColorRect: var r := ColorRect.new(); r.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = g.world.code("shader_type canvas_item;\nuniform float op = 0.0; uniform float asp = 1.0;\nvoid fragment() { " + code + " }"); m.set_shader_parameter("asp", W / H); r.material = m; return r

# ---------- laying it all out ----------
func build() -> void:
	for c in root.get_children(): c.queue_free()
	var was_panel := panel_kind; panel = null; dlg = null; cover = null
	var ray := "vec2 d = (UV - vec2(0.5, %s)) * vec2(asp, 1.0); float a = degrees(atan(d.x, -d.y)) + 360.0, m = mod(a, %s), w = fwidth(a); float l = smoothstep(%s - w, %s, m) * (1.0 - smoothstep(%s - w, %s, m)); float q = length((UV - vec2(0.5, %s)) * 1.414); COLOR = vec4(1.0, 1.0, 1.0, l * %s * smoothstep(%s, %s, q) * op);"
	var v := radial("float q = length((UV - vec2(0.5, 0.45)) * vec2(1.414, 1.28)); COLOR = vec4(0.024, 0.07, 0.094, 0.28 * smoothstep(0.62, 1.0, q));"); put(v, root, 0, 0, W, H)
	streaks = radial(ray % ["0.42", "5.6", "5.0", "5.0", "5.6", "5.6", "0.42", "0.35", "0.38", "0.8"]); put(streaks, root, 0, 0, W, H); burst = radial(ray % ["0.32", "8.2", "7.0", "7.0", "8.2", "8.2", "0.32", "0.5", "0.26", "0.62"]); put(burst, root, 0, 0, W, H)
	build_hud(); build_menu(); pow_a = null
	match page:
		"home": home()
		"run": run(); score(last_d, close); coin(coin_c, false)
		"over": over(last_over[0], last_over[1], last_over[2], false)
		_: loading(0)
	if was_panel: open_panel(was_panel)
func build_hud() -> void:
	hud = layer(); hud.visible = false; var fs := clampf(W * .07 / rem, 2.1, 3.1); d_num = put(text("0", fs, true, .14), hud, 16, 12 - R(fs) * .08, 10, R(fs) * 1.1); d_m = put(text("m", fs * .5, true, .14), hud, 0, 0, 10, R(fs) * .5); d_num.position.y = 12 - R(fs) * .13; d_num.reset_size(); d_m.reset_size(); d_m.position.y = d_num.position.y + base(d_num) - base(d_m)
	life_a = put(Art.new(draw_life), hud, 16, 12 + R(fs) + R(.3), R(11), R(2)); coin_box = hbox(.4); put(coin_box, hud, 16, 12 + R(fs) + R(2.45), 100, R(1.5)); coin_box.add_child(coin_art(1.35)); coin_n = text("0", 1.35, false, .2); coin_box.add_child(coin_n); coin_box.visible = false
	d_best = put(text("Best " + Data.commas(Save.best) + " m" if Save.best else "", 1, false, .22), hud, 16, 0, 200, R(1.2)); bar = Art.new(draw_bar); put(bar, hud, 16, 0, R(9.5), R(1.4)); boost_a = put(Art.new(draw_boosts), hud, 16, 0, R(7), R(2.4)); lay_hud()
	var mb := round_btn("mute" if Save.muted else "sound", 3, func(): Save.muted = not Save.muted; Sound.volumes(); hud.get_node("mute").icon = icon("mute" if Save.muted else "sound", R(1.25)), 2.6); mb.name = "mute"; mb.focus_mode = FOCUS_NONE; put(mb, hud, W - 12 - R(3), 12, R(3), R(3))
	zone_l = put(para(text("", clampf(W * .066 / rem, 1.8, 3.2), true, .14), W - 32, true), hud, 16, maxf(H * .2, R(14.4)), W - 32, R(3)); zone_l.modulate.a = 0
	hint_l = put(para(text("", clampf(W * .065 / rem, 1.7, 2.8), true, .16), W - R(2), true), hud, R(1), H * .82 - R(9), W - R(2), R(9)); hint_l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	nm_l = put(para(text("", clampf(W * .05 / rem, 1.4, 2.2), true, .16, GOLD), W, true), hud, 0, H * .34, W, R(3)); nm_l.modulate.a = 0
	var rs := clampf(W * .23, 96, 132); var ls := clampf(W * .08 / rem, 2, 3.4); qte = Control.new(); qte.mouse_filter = MOUSE_FILTER_IGNORE; var qh := rs + R(.5) * 2 + R(ls) + R(1.4); put(qte, hud, 0, maxf(H * .29, R(8)) - qh / 2, W, qh); qte.visible = false
	q_ring = Art.new(func(c: Art) -> void:
		var m := c.size / 2; c.draw_circle(m, rs * .5, INK, true, -1, true)
		if q_p < 1: c.draw_arc(m, rs * .46, -PI / 2, -PI / 2 + TAU * (1 - q_p), 64, Color("8bd450") if q_ok else GOLD, rs * .08, true)); put(q_ring, qte, W / 2 - rs / 2, 0, rs, rs); q_icon = pict("up", rs * .54 / rem, Color.WHITE, 4); put(q_icon, q_ring, rs * .23, rs * .23, rs * .54, rs * .54)
	q_label = put(para(text("", ls, true, .14), W, true), qte, 0, rs + R(.3), W, R(ls)); q_key = put(para(text("", 1.15, false, .24), W, true), qte, 0, rs + R(.8) + R(ls), W, R(1.4))
	cue_a = Art.new(draw_cue)
	if wide:
		put(cue_a, hud, W * .88 - R(9), H * .84 - R(9), R(9), R(9))
	else: put(cue_a, hud, W / 2 - R(4.5), H * .97 - R(9), R(9), R(9))
	cue_a.visible = false
func base(l: Label) -> float: return l.get_theme_font("font").get_ascent(l.get_theme_font_size("font_size"))
func lay_hud() -> void:   # the best score and the chase line sit under the coins once you have some
	var fs := clampf(W * .07 / rem, 2.1, 3.1)
	var y := 12 + R(fs) + R(2.4) + (R(1.7) if coin_box.visible else 0.0)
	d_best.position.y = y
	if Save.best:
		y += R(1.35)
	bar.position.y = y + R(.6); boost_a.position.y = bar.position.y + R(3.1)
func draw_life(c: Art) -> void:   # hearts, then the phone cards you hold
	if not g.s: return
	var z := R(1.95)
	for i in Data.HP:
		var on := i < g.s.hp; var k := z if on else z * .86; c.draw_texture_rect(solid("heart", z, Color("ff4d5e") if on else Color("2a4560")), Rect2(Vector2(i * R(1.92) + (z - k) / 2 - R(.12), (z - k) / 2), Vector2.ONE * k), false, Color(1, 1, 1, 1.0 if on else .75))
	if Save.cards:
		var x := Data.HP * R(1.92) + R(.5); c.draw_texture_rect(solid("card", z, Color("58cfc4")), Rect2(x, 0, z, z), false); var nf := roundi(R(1.35)); var at := Vector2(x + z + R(.2), R(1.42)); c.draw_string_outline(bold, at, str(Save.cards), 0, -1, nf, roundi(nf * .22), INK); c.draw_string(bold, at, str(Save.cards), 0, -1, nf)
func life(hit := false) -> void:
	if not is_instance_valid(life_a): return
	life_a.queue_redraw()
	if hit: var t := anim(life_a); life_a.position.x = 16; t.tween_property(life_a, "position:x", 11.0, .07); t.tween_property(life_a, "position:x", 20.0, .1); t.tween_property(life_a, "position:x", 16.0, .12)
func draw_boosts(c: Art) -> void:   # what is running, and how much of it is left
	var x := 0.0; var sz := Vector2(R(3), R(2.3))
	for b in [["x2", g.s.x2 / Data.UPS.colada], ["magnet", g.s.mag / Data.UPS.magnet]]:
		if b[1] <= 0: continue
		c.draw_style_box(box(INK, R(.7)), Rect2(Vector2(x, 0), sz)); c.draw_style_box(box(GOLD, R(.17)), Rect2(x + R(.4), sz.y - R(.5), (sz.x - R(.8)) * b[1], R(.32)))
		if b[0] == "x2": var fz := roundi(R(1.35)); var w := disp(fz).get_string_size("x2", 0, -1, fz).x; c.draw_string(disp(fz), Vector2(x + (sz.x - w) / 2, R(1.42)), "x2", 0, -1, fz, GOLD)
		else: c.draw_texture_rect(icon("magnet", R(1.4)), Rect2(x + (sz.x - R(1.4)) / 2, R(.18), R(1.4), R(1.4)), false)
		x += sz.x + R(.5)
func draw_bar(c: Art) -> void:   # the chase: the Chickcharney slides along the line towards your flag
	var w := R(9.5) - R(1.6)
	var y := R(.4)
	c.draw_style_box(box(INK, R(.3)), Rect2(0, y, w, R(.6)))
	var f := (w - R(.6)) * close
	if f > 2:
		c.draw_style_box(box(PINK, R(.3)), Rect2(0, y, f, R(.6)))
	var r := R(.86); var m := Vector2(f + R(.85) - r, y + R(.3)); c.draw_circle(m, r, GOLD, true, -1, true); var i := R(1.15); c.draw_texture_rect(icon("owl", i, INK, 2.4), Rect2(m - Vector2.ONE * i / 2, Vector2.ONE * i), false); var fl := R(1.35)
	for o in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: c.draw_texture_rect(icon("flag", fl, INK), Rect2(Vector2(w + R(.25), y + R(.3) - fl / 2) + o, Vector2.ONE * fl), false)
	var nf := roundi(R(1)); var at := Vector2(0, y + R(2.05)); c.draw_string_outline(bold, at, "Chickcharney", 0, -1, nf, roundi(nf * .22), INK); c.draw_string(bold, at, "Chickcharney", 0, -1, nf, Color.WHITE)
	c.draw_texture_rect(icon("flag", fl), Rect2(w + R(.25), y + R(.3) - fl / 2, fl, fl), false)
func draw_cue(c: Art) -> void:   # a finger that shows the swipe, or the key to press
	var ds := cue_k.split(" ", false)
	var m := c.size / 2
	var T := Time.get_ticks_msec() / 1000.0
	if ds.is_empty():
		return
	if touch:
		var d: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[ds[0]]; var k := fmod(T, 1.15) / 1.15; var e := Data.smooth(.18, .62, k); var a := minf(1, k / .18) * (1 - Data.smooth(.78, 1, k)); var p := m + d * R(2.8) * (e * 2 - 1)
		c.draw_line(m - d * R(2.8), m + d * R(2.8 * (e * 2 - 1) - .6), Color(1, 1, 1, .55 * a), R(1.5)); c.draw_circle(p, R(1.5), Color(INK, a), true, -1, true); c.draw_circle(p, R(1.15), Color(1, 1, 1, a), true, -1, true)
	else:
		var x := m.x - (ds.size() * 3.8 + (ds.size() - 1) * .6) * rem / 2
		for i in ds.size():
			var dn := R(.4) if fmod(T + i * .5, 1.0) > .5 else 0.0; var r := Rect2(x + i * R(4.4), m.y - R(1.8) + dn, R(3.8), R(3.6)); c.draw_style_box(box(INK, R(.3)), Rect2(r.position - Vector2.ONE * R(.3), r.size + Vector2(R(.6), R(.6) + R(.5) - dn))); c.draw_style_box(box(Color.WHITE, 2), r); c.draw_texture_rect(icon(ds[i], R(2), INK, 4), Rect2(r.position + r.size / 2 - Vector2.ONE * R(1), Vector2.ONE * R(2)), false)
func build_menu() -> void:
	menu = layer(); menu.visible = false; var px := minf(W * .072, H * .2) if wide else minf(W * .19, H * .086); var logo := Art.new(draw_logo.bind(px)); var lw := px * 3.6; var lh := px * 1.64
	if wide: put(logo, menu, W * .04, H * .5 - lh * .62, lw, lh)
	else: put(logo, menu, W / 2 - lw / 2, clampf(H * .085, R(3.4), R(6)), lw, lh)
	logo.name = "logo"; logo.rotation_degrees = -4
	var a := R(3.0 if short else 3.6); var ax := W / 2 - minf(W * .16, H * .23) - R(1.8) if wide else maxf(12, W / 2 - R(13)); var ay := H * (.54 if wide else .5) - R(1.8)
	put(round_btn("left", a / rem, func(): g.cycle(-1), 3.4), menu, ax, ay, a, a); put(round_btn("right", a / rem, func(): g.cycle(1), 3.4), menu, W - ax - a, ay, a, a)
	put(round_btn("gear", 3, func(): open_panel("settings")), menu, W - 12 - R(3), 12, R(3), R(3)); put(round_btn("trophy", 3, func(): open_panel("records")), menu, 12, 12, R(3), R(3))
	var pu := hbox(.45); put(pu, menu, 12 + R(3.7), 12, 100, R(3)); pu.alignment = BoxContainer.ALIGNMENT_BEGIN; pu.add_child(coin_art(1.35)); purse_l = text("0", 1.35, true, .2); purse_l.size_flags_vertical = SIZE_SHRINK_CENTER; pu.add_child(purse_l)
	var nh := R(1.5 if short else 2.1); var oh := R(2.5 if short else 2.75); var gh := R(3 + 4.3 + 1) if not short else R(3 + 3.5 + .9); var bot := R(.3) if short else R(1) if wide else R(1.5); var by := H - bot - (0.0 if wide else gh + R(.85)); dots = hbox(0); dots.alignment = BoxContainer.ALIGNMENT_CENTER; put(dots, menu, 0, by - oh, W, oh)
	name_l = put(para(text("", nh / rem, true, .14), W, true), menu, 0, by - oh - R(0 if short else .35) - nh * 1.15, W, nh * 1.2); go = Control.new(); go.mouse_filter = MOUSE_FILTER_IGNORE; var bw := minf(R(17), W * .23) if wide else minf(R(19), W * .76); var gw := maxf(bw, R(17))
	put(go, menu, W - maxf(W * .04, 16) - (bw + gw) / 2 if wide else W / 2 - gw / 2, H - (maxf(H * .07, R(1.2)) if wide else bot) - gh, gw, gh)
	if wide:
		go.position.x = minf(go.position.x, W - 8 - gw)
	map_b = button(INK, DEEP, R(2), func(): open_panel("maps")); go.add_child(map_b); var mr := hbox(.7); mr.name = "row"; map_b.add_child(mr); mr.position = Vector2(R(.3), R(.3)); pic = TextureRect.new(); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; pic.custom_minimum_size = Vector2(R(3.4), R(2.4)); rounded(pic, .5); mr.add_child(pic)
	var ml := text("", 1.1, false); ml.name = "t"; mr.add_child(ml); mr.add_child(pict("right", 1, Color.WHITE, 3.4)); buy_b = button(Color.WHITE, Color.WHITE, R(2), g.buy); go.add_child(buy_b); buy_b.visible = false; buy_b.add_theme_stylebox_override("disabled", box(INK, R(2))); var br := hbox(.4); br.name = "row"; br.position = Vector2(R(1.2), 0); buy_b.add_child(br)
	var ph := R(3.5 if short else 4.3); play_b = big("Play", 1.9 if short else 2.4, g.play); put(play_b, go, gw / 2 - bw / 2, gh - ph, bw, ph); lock_b = hbox(.6); lock_b.alignment = BoxContainer.ALIGNMENT_CENTER; lock_b.mouse_filter = MOUSE_FILTER_IGNORE; lock_b.set_anchors_preset(PRESET_FULL_RECT); lock_b.offset_bottom = -R(.15); play_b.add_child(lock_b); lock_b.add_child(pict("lock", 1.4 if short else 1.8, INK, 3.0)); lock_b.add_child(text("Locked", 1.9 if short else 2.4, true, 0, INK)); lock_b.visible = false
func rounded(t: TextureRect, r: float) -> void:   # picture with round corners; r is a share of its height
	var m := ShaderMaterial.new(); m.shader = g.world.code("shader_type canvas_item;\nuniform float r = 0.5; uniform float a = 1.4; uniform float dim = 0.0; uniform vec2 crop = vec2(1.0);\nvoid fragment() { vec2 p = (abs(UV - 0.5) ) * vec2(a, 1.0) - (vec2(a, 1.0) * 0.5 - r); float d = length(max(p, 0.0)) - r; vec4 c = texture(TEXTURE, 0.5 + (UV - 0.5) * crop); float g = dot(c.rgb, vec3(0.3, 0.6, 0.1)); COLOR = vec4(mix(c.rgb, vec3(g) * 0.6, dim), c.a * (1.0 - smoothstep(-fwidth(d), 0.0, d))); }"); m.set_shader_parameter("r", r); var s := t.custom_minimum_size; m.set_shader_parameter("a", s.x / s.y); m.set_shader_parameter("crop", Vector2(minf(1, s.x / s.y / 1.6), minf(1, 1.6 / (s.x / s.y)))); t.stretch_mode = TextureRect.STRETCH_SCALE; t.material = m; t.mouse_filter = MOUSE_FILTER_IGNORE
func draw_logo(c: Art, px: float) -> void:
	var f := disp(px); var z := roundi(px); var o := roundi(px * .09 * STROKE); var w1 := f.get_string_size("Island", 0, -1, z).x; var w2 := f.get_string_size("Dash", 0, -1, z).x + px * .5; var x1 := 0.0 if wide else (c.size.x - w1) / 2; var x2 := px * .5 if wide else (c.size.x - w2) / 2 + px * .5; var rows := [["Island", x1, px * .76, GOLD], ["Dash", x2, px * 1.58, Color.WHITE]]
	for r in rows:
		for s in [[.13, PINK], [.1, PINK], [.07, INK], [.035, INK]]: var at := Vector2(r[1], r[2] + px * s[0]); c.draw_string_outline(f, at, r[0], 0, -1, z, o, s[1]); c.draw_string(f, at, r[0], 0, -1, z, s[1])
		c.draw_string_outline(f, Vector2(r[1], r[2]), r[0], 0, -1, z, o, INK); c.draw_string(f, Vector2(r[1], r[2]), r[0], 0, -1, z, r[3])

# ---------- home ----------
func loading(k: float) -> void:
	page = page if page else ""
	if not cover:
		cover = layer()
		var r := ColorRect.new()
		r.color = AQUA
		cover.add_child(r)
		r.size = Vector2(W, H)
		var px := minf(W * .19, H * .16)
		var l := Art.new(func(c: Art): var w := wide; wide = false; draw_logo(c, px); wide = w)
		put(l, cover, W / 2 - px * 1.8, H * .4 - px, px * 3.6, px * 1.64)
		l.rotation_degrees = -4
		var b := Art.new(func(c: Art): c.draw_style_box(box(INK, R(.4)), Rect2(Vector2.ZERO, c.size)); c.draw_style_box(box(GOLD, R(.4)), Rect2(0, 0, maxf(R(.8), c.size.x * c.get_meta("k", 0.0)), c.size.y)))
		b.name = "bar"
		put(b, cover, W / 2 - R(7), H * .6, R(14), R(.8))
	cover.get_node("bar").set_meta("k", k); cover.get_node("bar").queue_redraw()
func home() -> void:
	page = "home"
	if cover:
		var c := cover
		cover = null
		c.mouse_filter = MOUSE_FILTER_IGNORE
		var a := create_tween()
		a.tween_property(c, "modulate:a", 0.0, .35)
		a.tween_callback(c.queue_free)
	if dlg: dlg.queue_free(); dlg = null
	hud.visible = false
	menu.visible = true
	dress()
	var l: Control = menu.get_node("logo")
	if wide:
		l.modulate.a = 0
		anim(l).tween_property(l, "modulate:a", 1.0, .5)
	else: l.scale = Vector2.ONE * 1.2; l.modulate.a = 0; var t := anim(l).set_parallel(); t.tween_property(l, "scale", Vector2.ONE, .5); t.tween_property(l, "modulate:a", 1.0, .3)
var name_t := 0
func dress(flash := "") -> void:   # name, a colour dot for each outfit (tap a locked one to see it on, then buy it with coins), the place, the purse
	if not menu: return
	var nm: String = Data.NAMES[Save.pick]
	purse_l.text = Data.commas(Save.coins)
	name_t += 1
	var id := name_t
	for o in Data.OUTFITS[Save.pick]:
		if o[0] == flash:
			nm = o[1]
	name_l.text = nm
	if flash and not g.trying:
		get_tree().create_timer(1.9).timeout.connect(func(): if id == name_t: name_l.text = Data.NAMES[Save.pick])
	for c in dots.get_children(): dots.remove_child(c); c.queue_free()
	var on := g.trying if g.trying else Save.wears(Save.pick)
	for o in Data.OUTFITS[Save.pick]:
		var locked := not Save.owns(Save.pick, o[0])
		var b := button(Color.TRANSPARENT, Color.TRANSPARENT, R(1.4), g.outfit.bind(o[0]))
		b.custom_minimum_size = Vector2(minf(R(2.9), (W - R(1)) / Data.OUTFITS[Save.pick].size()), R(2.5 if short else 2.75)); var top: bool = o.size() > 3 and o[3].has("top")
		if Later.coming.has(Data.form(Save.pick, o[0])): b.modulate.a = .5   # on its way
		var col := Color(Data.SWATCH[Save.pick + ":" + o[0]])
		if locked:
			col = col.lerp(Color("4a5f75"), .55)
		var sel: bool = o[0] == on; var a := Art.new()
		a.f = func(c: Art) -> void:
			var m := c.size / 2; var r := R(.875) * (1.12 if sel else 1.0); var q := R(.95)
			if sel: c.draw_circle(m, r + R(.34 if top else .22), INK, true, -1, true)
			if sel and top: c.draw_circle(m, r + R(.2), GOLD, true, -1, true)
			c.draw_circle(m, r, Color.WHITE if sel else GOLD if top else INK, true, -1, true); c.draw_circle(m, r - R(.22), col, true, -1, true)
			if locked: c.draw_texture_rect(icon("lock", q), Rect2(m - Vector2.ONE * q / 2, Vector2.ONE * q), false)
		a.set_anchors_preset(PRESET_FULL_RECT); b.add_child(a); dots.add_child(b)
	var mix := Save.map == "mix"; pic.texture = load("res://assets/maps/" + ("junk" if mix else Save.map) + ".webp"); var row: HBoxContainer = map_b.get_node("row"); row.get_node("t").text = "Surprise me" if mix else Data.THEMES[Save.map].name; row.reset_size(); map_b.size = Vector2(row.get_combined_minimum_size().x + R(1.3), R(3)); map_b.position = Vector2(go.size.x / 2 - map_b.size.x / 2, 0); map_b.pivot_offset = map_b.size / 2; row.size.y = R(2.4)
	var mine := Save.is_open(Save.pick); play_b.disabled = not mine; play_b.text = "Play" if mine else ""; lock_b.visible = not mine; play_b.get_child(0).queue_redraw()
	buy_b.visible = not mine or g.trying != ""
	map_b.visible = not buy_b.visible
	if map_b.visible:
		return
	var br: HBoxContainer = buy_b.get_node("row")
	for c in br.get_children():
		br.remove_child(c)
		c.queue_free()
	var cost := g.price(g.trying) if g.trying else 0; var say: Array = g.to_open(Save.pick) if not mine else [true, "Buy", Data.commas(cost)] if Save.coins >= cost else [false, "", Data.commas(cost - Save.coins) + " more to buy"]
	buy_b.disabled = not say[0]; var tc := INK if say[0] else Color.WHITE
	if say[1]: br.add_child(text(say[1], 1.15, false, 0, tc))
	if say[2]: br.add_child(coin_art(1.35)); br.add_child(text(say[2], 1.15, false, 0, tc))
	buy_b.size = Vector2(br.get_combined_minimum_size().x + R(2.4), R(3)); br.size.y = R(3); buy_b.position = Vector2(go.size.x / 2 - buy_b.size.x / 2, 0); buy_b.pivot_offset = buy_b.size / 2; buy_b.scale = Vector2.ONE * .95; anim(buy_b, "in").tween_property(buy_b, "scale", Vector2.ONE, .18)

# ---------- in the run ----------
func run() -> void:
	page = "run"
	if is_instance_valid(pow_a): pow_a.queue_free()   # no leftovers from the last run
	close_panel()
	if dlg:
		dlg.queue_free()
		dlg = null
	menu.visible = false; hud.visible = true; qte.visible = false; coin_c = 0; coin_box.visible = false; nm_l.modulate.a = 0; hint_l.text = ""; life(); boost_a.queue_redraw(); d_best.text = "Best " + Data.commas(Save.best) + " m" if Save.best else ""; lay_hud(); get_viewport().gui_release_focus()
func score(d: int, c: float) -> void:
	if d != last_d or d_num.text == "0": last_d = d; d_num.text = str(d); var fs := d_num.get_theme_font_size("font_size"); d_m.position.x = 16 + d_num.get_theme_font("font").get_string_size(d_num.text, 0, -1, fs).x + fs * .1
	if absf(c - close) > .004: close = lerpf(close, c, .2); bar.queue_redraw()
func tick() -> void: d_num.pivot_offset = Vector2(0, d_num.size.y / 2); d_num.modulate = GOLD; var t := anim(d_num); t.tween_property(d_num, "scale", Vector2.ONE * 1.3, .15); t.tween_property(d_num, "scale", Vector2.ONE, .35); t.tween_property(d_num, "modulate", Color.WHITE, .1)
func coin(n: int, pop := true) -> void:
	coin_c = n
	if n < 1:
		return
	if not coin_box.visible: coin_box.visible = true; lay_hud()
	coin_n.text = str(n)
	if pop:
		coin_box.pivot_offset = Vector2(0, R(.7))
		coin_box.scale = Vector2.ONE * 1.22
		anim(coin_box).tween_property(coin_box, "scale", Vector2.ONE, .22)
func zone(t: String, secs := 2.6) -> void: zone_l.text = t; zone_l.modulate.a = 1; var a := anim(zone_l).set_trans(Tween.TRANS_LINEAR); a.tween_interval(secs - 1); a.tween_property(zone_l, "modulate:a", 0.0, 1.0)
func hint(t: String, secs := 0.0) -> void:   # secs 0 stays up until it is changed
	if hint_l and hint_l.text != t:
		hint_l.text = t
	if hint_l and secs > 0: var a := anim(hint_l, "hint"); a.tween_interval(secs); a.tween_callback(func(): if hint_l.text == t: hint_l.text = "")
func cue(t: String) -> void:
	if cue_a:
		cue_k = t
		cue_a.visible = t != ""
func cheer(t: String, n: int) -> void:
	nm_l.text = ("x%d " % n if n > 1 else "") + t; nm_l.pivot_offset = nm_l.size / 2; var k := minf(1 + (n - 1) * .12, 1.6); nm_l.position.y = H * .34 + 10; nm_l.scale = Vector2.ONE * .8 * k; nm_l.modulate.a = 0; var a := anim(nm_l); a.set_parallel(); a.tween_property(nm_l, "scale", Vector2.ONE * k, .2); a.tween_property(nm_l, "modulate:a", 1.0, .12); a.tween_property(nm_l, "position:y", H * .34, .2); a.set_parallel(false); a.tween_interval(.4); a.tween_property(nm_l, "modulate:a", 0.0, .25)
func how(n: String) -> String:
	if touch: return "Swipe " + {"jump": "up", "slide": "down", "either": "either way"}.get(n, n)
	return "Press " + {"jump": "the up arrow", "slide": "the down arrow", "left": "the left arrow", "right": "the right arrow", "either": "left or right"}[n]
func prompt(ic: String, l: String, k: String) -> void:
	zone_l.modulate.a = 0
	if tw.has(str(zone_l.get_instance_id()) + "a"):
		tw[str(zone_l.get_instance_id()) + "a"].kill()
	q_icon.texture = icon({"jump": "up", "slide": "down"}.get(ic, ic), q_icon.size.x, Color.WHITE, 4); q_label.text = l; q_label.modulate = Color.WHITE; q_key.text = k; q_ok = false; q_p = 0; qte.visible = true; qte.set_meta("n", qte.get_meta("n", 0) + 1); q_ring.queue_redraw(); q_ring.scale = Vector2.ONE * 1.7; q_ring.modulate.a = 0; var t := anim(q_ring).set_parallel(); t.tween_property(q_ring, "scale", Vector2.ONE, .3); t.tween_property(q_ring, "modulate:a", 1.0, .15)
func ring(p: float) -> void:
	if not q_ok:
		q_p = p
		q_ring.queue_redraw()
func relabel(t: String) -> void: q_label.text = t
func prompt_ok(t: String, secs: float) -> void: q_ok = true; q_label.text = t; q_label.modulate = GOLD; q_ring.queue_redraw(); var n: int = qte.get_meta("n", 0); get_tree().create_timer(secs).timeout.connect(func(): if is_instance_valid(qte) and qte.get_meta("n", 0) == n: qte.visible = false)
func hide_prompt() -> void: qte.visible = false
func speed(o: float) -> void: streaks.material.set_shader_parameter("op", o)
func pow_word(w: String) -> void:   # comic burst: a jagged star with alternating radii, recoloured per impact word
	if is_instance_valid(pow_a): pow_a.queue_free()
	var s := clampf(W * .62, 240, 420)
	var k := s / 1.35 / 220
	var pts := PackedVector2Array()
	for i in 28:
		var a := i / 28.0 * TAU - PI / 2
		var r := (62 if i % 2 else 96) * randf_range(.88, 1.12)
		pts.append(Vector2(cos(a) * r * 1.35, sin(a) * r) * k)
	var col := Color(Data.BURST.get(w, "ffe14d")); var me := Art.new(); pow_a = me; var fz := roundi(R(clampf(W * .11 / rem, 2.6, 5)))
	me.f = func(c: Art) -> void:
		c.draw_colored_polygon(pts, col)
		for y in range(-24, 25):
			for x in range(-30, 31):
				var p := Vector2(x, y) * 9 * k
				if Geometry2D.is_point_in_polygon(p, pts):
					c.draw_circle(p, 2.3 * k, Color(1, 1, 1, .45), true, -1, true)
		var line := pts.duplicate()
		line.append(pts[0])
		line.append(pts[1])
		c.draw_polyline(line, Color("0e1a1f"), 6 * k, true)
		for p in pts:
			c.draw_circle(p, 3 * k, Color("0e1a1f"), true, -1, true)
		var f := disp(fz); var wd := f.get_string_size(w, 0, -1, fz).x; c.draw_set_transform(Vector2.ZERO, deg_to_rad(-6)); var at := Vector2(-wd / 2, fz * .33); var o := roundi(fz * .09 * STROKE); var off := Vector2(fz * .05, fz * .06); c.draw_string_outline(f, at + off, w, 0, -1, fz, o, Color("0e1a1f")); c.draw_string(f, at + off, w, 0, -1, fz, Color("0e1a1f")); c.draw_string_outline(f, at, w, 0, -1, fz, o, Color("0e1a1f")); c.draw_string(f, at, w, 0, -1, fz, Color.WHITE)
	me.position = Vector2(W / 2, H * .3); root.add_child(me); me.scale = Vector2.ONE * .3; me.rotation_degrees = -14; var t := create_tween(); t.bind_node(me); t.tween_property(me, "scale", Vector2.ONE * 1.25, .12); t.parallel().tween_property(me, "rotation_degrees", 4.0, .12); t.tween_property(me, "scale", Vector2.ONE * .95, .08); t.parallel().tween_property(me, "rotation_degrees", -2.0, .08); t.tween_property(me, "scale", Vector2.ONE, .08); t.parallel().tween_property(me, "rotation_degrees", 0.0, .08); t.tween_interval(.88); t.tween_property(me, "modulate:a", 0.0, .19); t.tween_callback(me.queue_free)
	var b := anim(burst)
	b.tween_method(func(x: float): burst.material.set_shader_parameter("op", x), 1.0, 0.0, .45)
	var j := anim(g.post, "jolt")
	for o in [Vector2(6, -4), Vector2(-7, 3), Vector2(5, 4), Vector2(-3, -3), Vector2.ZERO]:
		j.tween_property(g.post, "position", o, .05)

# ---------- game over ----------
func over(d: int, was: int, opened: Array, fresh := true) -> void:
	page = "over"
	last_over = [d, was, opened]
	hud.visible = false
	menu.visible = false
	if dlg:
		dlg.queue_free()
	dlg = layer(); dlg.mouse_filter = MOUSE_FILTER_STOP; var sh := ColorRect.new(); sh.color = Color(.024, .07, .094, .45); sh.size = Vector2(W, H); sh.mouse_filter = MOUSE_FILTER_IGNORE; dlg.add_child(sh); var side := W >= H; var tiny := not side and H <= 640; var tot := minf(R(52 if short else 60), W - R(2)) if side else 0.0; var w := tot * (.57 if short else .48) if side else minf(R(30), W - R(2)); var frame := Panel.new(); frame.add_theme_stylebox_override("panel", box(INK, R(1.8))); dlg.add_child(frame); var img := TextureRect.new(); img.name = "art"; img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; img.mouse_filter = MOUSE_FILTER_IGNORE; frame.add_child(img); show_art(img, g.events.kind); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", pad(StyleBoxFlat.new(), R(1.6), R(.9 if short or tiny else 1.3), R(1.6), R(1.2 if short or tiny else 1.8))); p.get_theme_stylebox("panel").bg_color = Color.TRANSPARENT; frame.add_child(p); var v := vbox(0); p.add_child(v); var iw := w - R(3.2)
	if tiny: short = true
	if fresh: dlg.set_meta("joke", Data.HITJOKE[g.s.killer] if g.events.kind == "owl" and Data.HITJOKE.has(g.s.killer) else Data.JOKES[g.events.kind][1].pick_random()); last_joke = dlg.get_meta("joke")
	v.add_child(para(text(Data.JOKES[g.events.kind][0], 2.0 if short else clampf(W * .086 / rem, 1.9, 3.3)), iw)); v.add_child(gap(.5)); v.add_child(para(text(last_joke, 1.15, false), iw)); v.add_child(gap(.5 if short else 1.0))
	var st := hbox(.4); var ns := 3.2 if short else clampf(W * .18 / rem, 4, 5.8); var n := text("0", ns); st.add_child(n); var u := text("m", 1.15, false); u.size_flags_vertical = SIZE_SHRINK_END; n.resized.connect(func(): u.custom_minimum_size.y = u.get_theme_font("font").get_height(u.get_theme_font_size("font_size")) + n.get_theme_font("font").get_descent(n.get_theme_font_size("font_size")) * .75; u.vertical_alignment = VERTICAL_ALIGNMENT_TOP); st.add_child(u); var sp := Control.new(); sp.size_flags_horizontal = SIZE_EXPAND_FILL; st.add_child(sp); var bv := vbox(0); bv.size_flags_vertical = SIZE_SHRINK_END; var bl := text("Your best", 1.15, false); bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; bv.add_child(bl); var bh := hbox(.3); bh.alignment = BoxContainer.ALIGNMENT_END; bh.add_child(text(Data.commas(Save.best), 1.5)); var bm := text("m", 1.15, false); bm.size_flags_vertical = SIZE_SHRINK_END; bh.add_child(bm); bv.add_child(bh); st.add_child(bv); v.add_child(st); v.add_child(gap(.8))
	var can := ""
	for k in Data.ORDER:
		if can == "" and not Save.is_open(k) and Save.coins >= Data.UNLOCK[k].get("coins", 1e12): can = Data.NAMES[k]
	for o in Data.OUTFITS[Save.pick]:
		if can == "" and not Save.owns(Save.pick, o[0]) and Save.coins >= o[2]:
			can = o[1]
	var c := g.s.coins; var ch := hbox(.6); ch.add_child(coin_art(1.35)); ch.add_child(para(text("%d coin%s this run. " % [c, "" if c == 1 else "s"] + ("You have %s, enough for %s." % [Data.commas(Save.coins), can] if can else Data.commas(Save.coins) + " to spend on outfits."), 1.2, false), iw - R(2.1))); v.add_child(ch)
	var note := func(t: String, bg: Color, fg: Color) -> void: v.add_child(gap(.9)); var q := PanelContainer.new(); q.add_theme_stylebox_override("panel", pad(box(bg, R(.8)), R(.8), R(.6))); q.add_child(para(text(t, 1.05, false, 0, fg), iw - R(1.6))); v.add_child(q)
	if d > was: note.call("Your longest run yet." + (" You opened: " + ", ".join(opened.map(func(x): return x + " map")) + "." if opened else ""), GOLD, INK)
	if opened.is_empty():
		for m in Data.MAPS:
			if m[2] > Save.best:
				note.call("Run %s m to open %s.%s" % [Data.commas(m[2]), Data.THEMES[m[0]].name, " %s m short this time." % Data.commas(m[2] - d) if d >= Save.best else ""], SEG, Color.WHITE)
				break
	v.add_child(gap(.8 if short else 1.5)); var row := hbox(.8); var fs := clampf(W * .058 / rem, 1.4, 1.8); var hw := R(1.3) * 2 + disp(R(1.4)).get_string_size("Home", 0, -1, roundi(R(1.4))).x; var ag := big("Run again", fs, func(): g.start(true)); ag.custom_minimum_size = Vector2(iw - R(.8) - hw, R(3.5 if short else 4.3)); row.add_child(ag); var hm := button(Color.WHITE, PALE, R(3), g.home, .97); style(hm, R(1.4), true); ink(hm, INK); hm.text = "Home"; hm.custom_minimum_size = Vector2(hw, 0); row.add_child(hm); v.add_child(row)
	if tiny: short = false
	p.size = Vector2(w, 0); frame.position.y = -H * 3
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	p.reset_size(); var ih := 0.0
	if side: frame.size = Vector2(tot, maxf(p.size.y, tot * .52 * .72 if not short else 0.0)); p.position = Vector2(tot - w, (frame.size.y - p.size.y) / 2); crop(img, Vector2(tot - w, frame.size.y), Vector4(1, 0, 0, 1))
	else: ih = clampf(minf(w / 1.5, H - p.size.y - R(1)), H * .15, H * .38); frame.size = Vector2(w, p.size.y + ih); p.position = Vector2(0, ih); crop(img, Vector2(w, ih), Vector4(1, 1, 0, 0))
	var box_: Control = frame; var fitk := minf(1, (H - 8) / box_.size.y); box_.scale = Vector2.ONE * fitk; var y := (H - box_.size.y * fitk) / 2
	box_.position = Vector2((W - box_.size.x * fitk) / 2, y)
	if not touch:
		ag.grab_focus()
	if not fresh: n.text = Data.commas(d); return
	box_.position.y = -box_.size.y - 20; anim(box_).tween_property(box_, "position:y", y, .45); n.custom_minimum_size.x = n.get_theme_font("font").get_string_size(Data.commas(d), 0, -1, n.get_theme_font_size("font_size")).x; anim(n).set_trans(Tween.TRANS_QUART).tween_method(func(x: float): n.text = Data.commas(roundi(x)), 0.0, float(d), .9)
var last_joke := ""
func crop(t: TextureRect, sz: Vector2, corners: Vector4) -> void:   # fill the space with the middle of the picture; corners: which ones are round (top left, top right, bottom right, bottom left)
	t.position = Vector2.ZERO; t.size = sz; t.stretch_mode = TextureRect.STRETCH_SCALE; var m := ShaderMaterial.new()
	m.shader = g.world.code("shader_type canvas_item;\nuniform vec2 sz; uniform float r; uniform vec4 cn; uniform vec2 crop; varying vec2 q;\nvoid fragment() { vec2 p = UV * sz; float k = UV.y < 0.5 ? (UV.x < 0.5 ? cn.x : cn.y) : (UV.x < 0.5 ? cn.w : cn.z); vec2 a = abs(p - sz * 0.5) - (sz * 0.5 - r * k); float d = length(max(a, 0.0)) - r * k; vec4 c = texture(TEXTURE, vec2(0.5, 0.5 - (1.0 - crop.y) * 0.3) + (UV - 0.5) * crop * 0.975); COLOR = vec4(c.rgb, c.a * (1.0 - smoothstep(-1.0, 0.0, d) * step(0.5, k))); }")
	m.set_shader_parameter("sz", sz); m.set_shader_parameter("r", R(1.8)); m.set_shader_parameter("cn", corners); var a := sz.x / sz.y; m.set_shader_parameter("crop", Vector2(minf(1, a / 1.5), minf(1, 1.5 / a))); t.material = m
func show_art(t: TextureRect, k: String) -> void:
	for i in 200:   # it may still be on its way
		if not is_instance_valid(t): return
		if Later.pics.get(k): t.texture = Later.pics[k]; return
		await get_tree().create_timer(.05).timeout

# ---------- side boards: the route, records, settings ----------
func panel_open() -> bool: return panel != null
func close_panel() -> void:
	panel_kind = ""
	if panel:
		var p := panel
		panel = null
		p.queue_free()
	if g.preview:
		g.preview = ""
		if g.mode == "menu":
			g.reset()
			dress()
func open_panel(k: String) -> void:
	var again := panel != null
	var sc := 0
	if panel:
		sc = panel.get_node("s").scroll_vertical if panel_kind == k else 0
		panel.queue_free()
	panel_kind = k
	var w := minf(R(27), W)
	panel = Panel.new()
	panel.mouse_filter = MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", box(INK, 0))
	root.add_child(panel)
	panel.size = Vector2(w, H)
	panel.position = Vector2(W if not again else W - w, 0)
	if not again:
		anim(panel).tween_property(panel, "position:x", W - w, .4)
	var s := ScrollContainer.new()
	s.name = "s"
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.size = panel.size
	panel.add_child(s)
	var m := MarginContainer.new()
	for x in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + x, roundi(R(1.2)))
	s.add_child(m); m.size_flags_horizontal = SIZE_EXPAND_FILL; var v := vbox(0); m.add_child(v); var iw := w - R(2.4); var hd := hbox(0); var ti := text({"maps": "Where to?", "records": "Records", "settings": "Settings"}[k], 2.4); ti.size_flags_horizontal = SIZE_EXPAND_FILL; hd.add_child(ti); hd.add_child(round_btn("x", 2.9, close_panel, 3.4)); v.add_child(hd); v.add_child(gap(.5))
	match k:
		"maps": maps_board(v, iw)
		"records": records_board(v, iw)
		"settings": settings_board(v, iw)
	for c in v.find_children("*", "Control", true, false):
		if c.mouse_filter == MOUSE_FILTER_STOP:
			c.mouse_filter = MOUSE_FILTER_PASS
	if sc:
		await get_tree().process_frame
		if is_instance_valid(s):
			s.scroll_vertical = sc
func maps_board(v: Control, iw: float) -> void:   # the jitney route: every map is a stop, in the order your best run reaches them; tapping a closed stop shows it behind the menu
	v.add_child(para(text("Your best run is %s m. Run far enough and the next stop opens." % Data.commas(Save.best) if Save.best else "Run far enough and the next stop opens.", 1.05, false), iw))
	v.add_child(gap(1.2))
	var last := 0
	for i in Data.MAPS.size():
		if Save.map_open(Data.MAPS[i][0]):
			last = i
	var pw := R(7.4); var ph := pw * 260 / 416; var rh := maxf(ph, R(4.6)); var step := rh + R(.9)
	for i in Data.MAPS.size():
		var id: String = Data.MAPS[i][0]; var need: int = Data.MAPS[i][2]; var op := Save.map_open(id); var cur: bool = (g.preview if g.preview else Save.map) == id; var b := button(Color.TRANSPARENT, Color.TRANSPARENT, R(1.1), func(): pick_map(id), .98); b.custom_minimum_size = Vector2(iw, rh); var a := Art.new(); a.set_anchors_preset(PRESET_FULL_RECT)
		a.f = func(c: Art) -> void:
			var mid := rh / 2; var x := R(.8); var bw := R(.5); var up := INK.darkened(.35)
			if i > 0: c.draw_rect(Rect2(x - bw / 2, -R(.9), bw, mid + R(.9)), GOLD if i <= last else up)
			if i < Data.MAPS.size() - 1: c.draw_rect(Rect2(x - bw / 2, mid, bw, rh - mid), GOLD if i < last else up)
			c.draw_circle(Vector2(x, mid), R(.8), INK, true, -1, true)
			c.draw_circle(Vector2(x, mid), R(.42), GOLD if op else up, true, -1, true)
			if cur:
				c.draw_style_box(box(GOLD, R(1.05)), Rect2(R(2.1) - R(.3), mid - ph / 2 - R(.3), pw + R(.6), ph + R(.6)))
		b.add_child(a); var t := TextureRect.new(); t.texture = load("res://assets/maps/" + ("junk" if id == "mix" else id) + ".webp"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size = Vector2(pw, ph); rounded(t, R(.8) / ph); t.material.set_shader_parameter("dim", 0.0 if op else 1.0); put(t, b, R(2.1), (rh - ph) / 2, pw, ph)
		var tv := vbox(.15); tv.alignment = BoxContainer.ALIGNMENT_CENTER; var tw_ := iw - R(3) - pw; tv.add_child(para(text("Surprise me" if id == "mix" else Data.THEMES[id].name, 1.35), tw_)); tv.add_child(para(text("A different place after every turn." if id == "mix" else Data.MAPDESC[id] if op else "Opens at %s m.%s" % [Data.commas(need), " %s m to go." % Data.commas(need - Save.best) if Save.best else ""], 1, false), tw_)); put(tv, b, R(3) + pw, 0, tw_, rh); v.add_child(b); v.add_child(gap(.9))
func pick_map(id: String) -> void:
	if Save.map_open(id): Save.map = id; Save.store(); g.preview = ""; close_panel(); g.reset(); dress()
	else: g.preview = id; g.reset(); open_panel("maps")
func records_board(v: Control, iw: float) -> void:   # a departures board: every tile clatters through the alphabet and locks in
	v.add_child(para(text("Your ten longest runs.", 1.05, false), iw)); v.add_child(gap(1.2)); var rows := []; var SC := {"shark": "SHARK", "pine": "PINE ", "fish": "FISH ", "coco": "COCO ", "flam": "FLAM "}; var SM := {"beach": "SHORE", "street": "BAYST", "forest": "MANGR", "ocean": "REEF ", "junk": "JUNK ", "wreck": "WRECK", "pigs": "PIGS "}
	for i in 10: var r = Save.runs[i] if i < Save.runs.size() else null; rows.append([str(i + 1).lpad(2), SC.get(r.c, "?    ") if r else "-----", SM.get(r.m, "?    ") if r else "-----", str(int(r.d)).pad_zeros(5) if r else "-----", r != null and r.get("last", false)])
	var FL := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-"; var t0 := Time.get_ticks_msec(); var fz := minf(R(.95), (iw - R(1)) / (17 * 1.02 + 3 * .45 + 17 * .13)); var tile := Vector2(fz * 1.02, fz * 1.5); var bd := PanelContainer.new(); bd.add_theme_stylebox_override("panel", pad(box(Color("081a30"), R(.8)), R(.5), R(.7))); var a := Art.new(); a.custom_minimum_size = Vector2(iw - R(1), 10 * (tile.y + R(.4)) - R(.2)); bd.add_child(a)
	a.f = func(c: Art) -> void:
		var n := (Time.get_ticks_msec() - t0) / 75; var tw_ := 17 * (tile.x + 2) + 3 * fz * .45; var x0 := (c.size.x - tw_) / 2; var i := 0
		for y in 10:
			var x := x0
			for sg in 4:
				for ch in rows[y][sg]:
					var stop := 3 + int((i % 20) * .6 + i / 20 * 1.5 + (i * 7 % 3)); var k: String = ch if n >= stop else FL[(i * 13 + n) % FL.length()]; var at := Vector2(x + 1, y * (tile.y + R(.4))); c.draw_style_box(box(SEG, 3), Rect2(at, tile)); var cw := bold.get_string_size(k, 0, -1, roundi(fz)).x; c.draw_string(bold, at + Vector2((tile.x - cw) / 2, tile.y * .72), k, 0, -1, roundi(fz), GOLD if rows[y][4] else Color.WHITE); c.draw_rect(Rect2(at.x, at.y + tile.y / 2, tile.x, 1), INK); x += tile.x + 2; i += 1
				x += fz * .45
	v.add_child(bd); var tm := Timer.new(); tm.wait_time = .075; tm.autostart = true; tm.timeout.connect(a.queue_redraw); v.add_child(tm); v.add_child(gap(1.4)); v.add_child(text("All your runs", 1.7)); v.add_child(gap(.4)); var st := Save.stats
	var top := func(o: Dictionary) -> String: return "" if o.is_empty() else o.keys().reduce(func(x, y): return y if o[y] > o[x] else x)
	var fc: String = top.call(st.get("chars", {})); var fm: String = top.call(st.get("maps", {})); var rws := [["Runs", str(int(st.get("runs", 0)))], ["Total distance", Data.commas(int(st.get("dist", 0))) + " m"], ["Longest run", Data.commas(Save.best) + " m"], ["Close calls", str(int(st.get("nm", 0)))], ["Quick-time wins", str(int(st.get("qte", 0)))], ["Favorite runner", Data.NAMES.get(fc, "None yet")], ["Favorite map", Data.THEMES[fm].name if Data.THEMES.has(fm) else "None yet"]]
	var de: Dictionary = st.get("deaths", {})
	var ks := de.keys()
	ks.sort_custom(func(x, y): return de[x] > de[y])
	for k in ks.slice(0, 3):
		if Data.JOKES.has(k):
			rws.append(["Ended by: " + Data.JOKES[k][0], str(int(de[k]))])
	for r in rws: var h := hbox(1); var l := para(text(r[0], 1.05, false, 0, PALE), 10); l.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(l); h.add_child(text(r[1], 1.05, false)); v.add_child(h); v.add_child(gap(.5))
func seg(t: String, on: bool, act: Callable) -> Button:
	var b := button(Color.WHITE if on else SEG, Color.WHITE if on else DEEP, R(1.1), act, .97)
	b.text = t
	style(b, R(1.05), false)
	if on:
		ink(b, INK)
	b.custom_minimum_size = Vector2(R(4), R(2.9)); return b
func settings_board(v: Control, iw: float) -> void:
	var re := func(): Save.store(); open_panel("settings")
	var lab := func(t: String) -> void: v.add_child(gap(1.2)); v.add_child(text(t, 1.05, false)); v.add_child(gap(.4))
	lab.call("Graphics")
	var h := hbox(.3)
	for q in [["auto", "Auto"], ["low", "Low"], ["high", "High"]]:
		var b := seg(q[1], Save.gfx == q[0], func(): Save.gfx = q[0]; g.post.budget = 1.0; g.post.fit(); re.call())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h); v.add_child(gap(.5)); v.add_child(para(text({"auto": "Finds the best picture your device can run smoothly.", "low": "Fastest. Good for older phones and Chromebooks.", "high": "Best picture. Needs a fast device."}[Save.gfx], .95, false, 0, PALE), iw))
	for q in [["Vibration", Save.haptics, func(): Save.haptics = not Save.haptics; Save.buzz(15); re.call()], ["All sound", not Save.muted, func(): Save.muted = not Save.muted; Sound.volumes(); re.call()]]: lab.call(q[0]); var b := seg("On" if q[1] else "Off", q[1], q[2]); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; v.add_child(b)
	for q in [["Music", "music"], ["Sound effects", "sfx"]]:
		lab.call(q[0]); var s := HSlider.new(); s.min_value = 0; s.max_value = 100; s.value = Save.get(q[1]) * 100; s.custom_minimum_size = Vector2(iw, R(2.4)); var ba := box(SEG, R(.3)); ba.content_margin_top = R(.3); ba.content_margin_bottom = R(.3); s.add_theme_stylebox_override("slider", ba); var fi := box(GOLD, R(.3)); fi.content_margin_top = R(.3); fi.content_margin_bottom = R(.3); s.add_theme_stylebox_override("grabber_area", fi); s.add_theme_stylebox_override("grabber_area_highlight", fi)
		var im := Image.new()
		im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><circle cx="12" cy="12" r="11.5" fill="#ffc93c"/></svg>', R(1.4) * sf / 24)
		var tx := ImageTexture.create_from_image(im)
		tx.set_size_override(Vector2i.ONE * roundi(R(1.4)))
		for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
			s.add_theme_icon_override(n, tx)
		s.value_changed.connect(func(x: float): Save.set(q[1], x / 100); Sound.volumes(); Save.store()); v.add_child(s)
	v.add_child(gap(1.4))
	v.add_child(text("How to play", 1.7))
	v.add_child(gap(.4))
	for r in ([["Swipe left or right", "change lanes, turn corners"], ["Swipe up", "jump"], ["Swipe down", "slide"]] if touch else [["Left, right arrows", "change lanes, turn corners"], ["Up arrow, Space", "jump"], ["Down arrow", "slide"]]):
		var hb := hbox(1)
		var l := text(r[0], 1.05, false)
		l.custom_minimum_size.x = R(9.4)
		hb.add_child(l)
		var rr := para(text(r[1], 1.05, false), 10)
		rr.size_flags_horizontal = SIZE_EXPAND_FILL
		hb.add_child(rr)
		v.add_child(hb)
		v.add_child(gap(.4))
	v.add_child(gap(.6))
	for r in [["Conch salad", "Gives a heart back"], ["Piña colada", "Double score for 12 seconds"], ["Magnet", "Pulls coins in for 10 seconds"], ["Phone card", "An extra life. Very rare, and it keeps until you need it"]]:
		var hb := hbox(1); var l := text(r[0], 1.05, false); l.custom_minimum_size.x = R(9.4); l.size_flags_vertical = SIZE_SHRINK_BEGIN; hb.add_child(l); var rr := para(text(r[1], 1.05, false), 10); rr.size_flags_horizontal = SIZE_EXPAND_FILL; hb.add_child(rr); v.add_child(hb); v.add_child(gap(.4))
	v.add_child(gap(.5)); v.add_child(para(text("The bird behind you is a Chickcharney, the red-eyed creature of Andros folklore. Every hit costs a heart, and the fewer you have the closer it runs.", .95, false, 0, PALE), iw))
	v.add_child(gap(.9))
	var pb := seg("Practice the moves again", false, func(): Save.lesson_done = false; Save.store(); close_panel())
	pb.size_flags_horizontal = SIZE_SHRINK_BEGIN
	for st in ["normal", "hover", "pressed"]:
		pad(pb.get_theme_stylebox(st), R(1), 0)
	v.add_child(pb); v.add_child(gap(1)); v.add_child(para(text("Music and sound effects made with ElevenLabs. Running, jumping and tumbling from Mixamo motion capture. Lettering: Spicy Rice by Astigmatic and Overlock by Dario Manuel Muhafara, SIL Open Font License. Made with Godot Engine.", .95, false, 0, PALE), iw))
func has_focus_ui() -> bool: return get_viewport().gui_get_focus_owner() != null
func on_button(at: Vector2) -> bool: return hud.visible and hud.get_node("mute").get_global_rect().has_point(at)
func loaded() -> void:   # the loading cover comes off
	if cover: var c := cover; cover = null; c.queue_free()
func _process(_dt: float) -> void:
	if page == "run" and g.s and (g.s.x2 > 0 or g.s.mag > 0 or boost_on): boost_on = g.s.x2 > 0 or g.s.mag > 0; boost_a.queue_redraw()
	if cue_a and cue_a.visible:
		cue_a.queue_redraw()
