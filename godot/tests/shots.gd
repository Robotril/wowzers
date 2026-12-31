extends Node
# Plays scripted moments and saves pictures of them. godot --path godot --resolution 390x844 res://tests/shots.tscn -- OUTDIR home beach:run ...
var g: Game
func _ready() -> void:
	Save.frozen = true; Save.lesson_done = true; Save.best = 12000; Save.coins = 420; Save.gfx = "high"; seed(7); var a := OS.get_cmdline_user_args(); var out: String = a[0]
	g = load("res://main.tscn").instantiate(); add_child(g)
	while g.ui.page != "home": await get_tree().process_frame
	await wait(.6); g.set_process(false); var t0 := Time.get_ticks_msec()
	for k in a.slice(1): await moment(k); await shot(out + "/" + k.replace(":", "_") + ".png")
	print("done in ", Time.get_ticks_msec() - t0, " ms"); get_tree().quit()
func go(n: int, dt := 1.0 / 60) -> void:
	for i in n:
		g.step(dt)
func shot(p: String) -> void:
	RenderingServer.render_loop_enabled = true   # frames are only drawn for the picture itself; needs --fixed-fps so waits still last as long
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(p); RenderingServer.render_loop_enabled = false
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func moment(k: String) -> void:
	var p := k.split(":"); var th := p[0]; g.ui.close_panel()
	if th == "home":
		if g.mode != "menu": g.home()
		if p.size() > 1:
			if p[1] in Data.ORDER:
				g.choose(p[1])
				if p.size() > 2:
					g.outfit(p[2])
			else: g.ui.open_panel(p[1])
		go(90); await wait(.8); return
	Save.map = th; g.start(); var how := p[1] if p.size() > 1 else "run"; g.s.inv = 0; g.s.q_at = 1e9
	match how:
		"run": go(75)
		"jump": go(20); g.world.clear_near(-1e9); g.jump(); go(18)
		"slide": go(20); g.world.clear_near(-1e9); g.slide(); go(16)
		"turn":
			while not g.events.turning():
				g.world.clear_near(-1e9)
				go(1)
		"q", "ok", "die": # an event: when it starts, once dodged (or not)
			go(10); g.events.start(); var e := g.events.q; var at := float(p[2]) if p.size() > 2 else .6
			if how == "q":
				while e.o.position.z < lerpf(e.z0, -2.6, at):
					go(1)
			else:
				if how == "ok": g.jump() if e.need == "jump" else g.slide() if e.need == "slide" else g.move(-1 if e.need == "left" else 1)
				var lim := 2000
				while e.phase == "prompt" and lim: go(1); lim -= 1
				go(int(at * 60))
			if how == "die" and g.mode == "over": await wait(1.2)
		"over": go(200); g.events.die("wall"); go(140); await wait(1.3)
		"hit":   # beach:hit:crate:0.3[:side] runs into something and stops that long after the hit
			go(20); g.world.clear_near(-1e9); g.s.inv = 0; g.world.take(p[2], 0, -9); g.s.gap = .9
			while not g.s.fall: go(1)
			if p.size() > 5: g.s.fall.k = p[5]
			go(int(float(p[3]) * 60)); g.ui.visible = p.size() < 5
			if p.size() > 4: g.cam.position = Vector3(3.4, 1.3, .3); g.cam.look_at(Vector3(0, .8, 0)); g.cam.fov = 75
		"boss": g.world.clear_near(-1e9); g.owl.start_boss(); go(170)
	await wait(.15)
