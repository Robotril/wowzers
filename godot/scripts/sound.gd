extends Node
# Two channels: "Sfx" carries every effect, "Music" carries the songs. Each has its own slider.
const S := "res://assets/sfx/"
# recorded sounds first, then the small made ones: [file, loudness]
const FILES := {"splash": ["fx_splash.mp3", .9], "breach": ["fx_breach.mp3", .7], "flap": ["fx_owl_flap.mp3", .8]}
const TRACKS := ["steel-pan-sunrise", "soca-shoreline", "sunset-marimba", "junkanoo-night"]
const FADE := 5.0
var bank := {}; var pool: Array[AudioStreamPlayer] = []; var at := 0
var decks: Array[AudioStreamPlayer] = []; var level := [0.0, 0.0]; var on := -1; var order := []; var left := 0.0; var now_playing := ""; var duck_to := 1.0; var duck_t := 0.0; var duck_k := 1.0; var started := false
var beds := {}; var ev := 1.0; var beat := 0.0; var beat_i := 0; var last_creep := -99.0; var clock := 0.0; var songs: JavaScriptObject

func _ready() -> void:
	for f in ["thud", "skid", "chomp", "whoosh", "ok", "snap", "honk", "hop", "land", "swish", "swoosh", "nm", "heart", "chime", "screech", "dive", "kick", "tom", "cow", "whistle", "drip", "frog", "cricket", "bubble", "horn", "growl", "squeal", "crack", "ooh", "pop", "coin", "ding", "fanfare", "hoot"]: bank[f] = [load(S + f + ".wav"), 1.0]
	for f in FILES: bank[f] = [load(S + FILES[f][0]), FILES[f][1]]
	for f in ["sand", "wood", "road"]: bank["step_" + f] = [load(S + "step_" + f + ".mp3"), 1.0]
	for f in Data.KNOCK.values() + ["body"]: bank["hit_" + f] = [load(S + "hit_" + f + ".mp3"), .8 if f == "body" else 1.0]
	for i in range(1, 5): bank["say_%d" % i] = [load(S + "say_%d.mp3" % i), 1.0]
	bank.creep = [load(S + "owl-creep.mp3"), .85]
	for i in 20: var p := AudioStreamPlayer.new(); p.bus = &"Sfx"; add_child(p); pool.append(p)
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = &"Music"; add_child(p); decks.append(p)
	for b in ["waves", "rumble", "air", "rain", "gulls"]:
		var p := AudioStreamPlayer.new(); p.bus = &"Sfx"; var st: AudioStream = load(S + ("gulls.mp3" if b == "gulls" else "bed_" + b + ".wav"))
		if st is AudioStreamMP3: st.loop = true
		elif st is AudioStreamWAV: st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length() * st.mix_rate)
		p.stream = st; p.volume_db = -80; add_child(p); beds[b] = [p, 0.0]
	if OS.has_feature("web"): songs = JavaScriptBridge.get_interface("songs")   # in a browser the page itself streams the music, see web/shell.html
	volumes()
func volumes() -> void:
	if songs: songs.volume(0.0 if Save.muted else Save.music * Save.music * .8 * duck_k)
	AudioServer.set_bus_volume_db(1, linear_to_db(maxf(.0001, 0.0 if Save.muted else Save.sfx))); AudioServer.set_bus_volume_db(2, linear_to_db(maxf(.0001, 0.0 if Save.muted else Save.music * Save.music * .8 * duck_k)))
func play(k: String, vol := 1.0, pitch := 1.0) -> void:
	if Save.muted or not started or not bank.has(k): return
	var p := pool[at]; at = (at + 1) % pool.size(); p.stream = bank[k][0]; p.volume_db = linear_to_db(maxf(.0001, bank[k][1] * vol)); p.pitch_scale = pitch if not FILES.has(k) and not k.begins_with("hit_") else pitch * randf_range(.94, 1.06); p.play()
func coin(n: int) -> void: play("coin", 1.0, pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24][mini(10, n)] / 12.0))   # a rising steel-pan scale
func close_call(n: int) -> void: play("nm", 1.0, (1 + minf(8, n) * .11) / 1.11)
func step(th: String) -> void: var s: String = Data.SURF[th]; play("step_" + ("sand" if s == "reef" else s), (.14 if s == "reef" else .2) * randf_range(.85, 1.15), (.7 if s == "reef" else 1.0) * randf_range(.9, 1.1))
func creep() -> void:
	if clock - last_creep > 9:
		last_creep = clock
		play("creep")
func begin() -> void:   # the first tap starts the sound; browsers don't allow it earlier
	if started: return
	started = true
	for b in beds:
		beds[b][0].play()
	if songs: songs.begin()
	else: deck(0, .3)
func duck(to := .45, secs := 1.6) -> void: duck_to = to; duck_t = secs
func next() -> String:
	if order.is_empty():
		order = TRACKS.duplicate(); order.shuffle()
		if order[0] == now_playing: order.append(order.pop_front())
	return order.pop_front()
func deck(i: int, start: float) -> void: now_playing = next(); decks[i].stream = load("res://assets/music/" + now_playing + ".mp3"); left = decks[i].stream.get_length(); level[i] = start; on = i; decks[i].play()
# four tracks in a shuffled order on two players, crossing over for a few seconds. It runs on its own: crashing or going home never restarts it
func _process(dt: float) -> void:
	dt = minf(dt, .1); clock += dt
	if on >= 0:
		left -= dt
		if left < FADE + .4:
			deck(1 - on, 0.0)
		for i in 2: level[i] = move_toward(level[i], 1.0 if i == on else 0.0, dt / FADE); decks[i].volume_db = linear_to_db(maxf(.0001, sin(level[i] * PI / 2)))
		if level[1 - on] <= 0 and decks[1 - on].playing: decks[1 - on].stop()
	if duck_t > 0 or duck_k < 1:
		duck_t -= dt
		duck_k = lerpf(duck_k, duck_to if duck_t > 0 else 1.0, 1 - exp(-dt / (.08 if duck_t > 0 else .5)))
		if duck_t <= 0 and duck_k > .995:
			duck_k = 1.0
	if duck_t > 0 or duck_k < 1: volumes()
	elif duck_t > -1: duck_t = -2.0; volumes()
var raining := false
func ambience(dt: float, th: String, mode: String, night: float, boss: bool) -> void:
	if not started: return
	var sea := th in ["beach", "pigs", "wreck"]; var t := clock
	bed("waves", (.045 + .04 * maxf(0, sin(t * .55)) + .015 * sin(t * 1.7)) if sea else 0.0, dt); bed("rumble", {"street": .045, "ocean": .09, "junk": .025}.get(th, 0.0), dt); bed("air", .012 if th == "forest" else 0.0, dt); bed("rain", .05 if th == "street" and raining else 0.0, dt); bed("gulls", .1 * (1 - night) if sea else 0.0, dt)
	ev -= dt
	if ev <= 0:
		ev = randf_range(.35, 1.4)
		match th:
			"forest": play("drip" if randf() < .7 else "frog", 1.0, randf_range(.85, 1.3))
			"ocean": play("bubble", 1.0, randf_range(.8, 1.4))
			"street":
				if randf() < .18:
					play("horn")
			"junk":
				if randf() < .12:
					play("whistle")
		if night > .5 and th != "ocean" and randf() < .7: play("cricket")
	if mode == "run" and boss:
		beat -= dt
		if beat <= 0:
			beat = .42
			play("tom" if beat_i % 2 else "kick", 1.2)
			beat_i += 1
func bed(b: String, v: float, dt: float) -> void: beds[b][1] = lerpf(beds[b][1], v, 1 - exp(-dt / .4)); beds[b][0].volume_db = linear_to_db(maxf(.0001, beds[b][1]))
