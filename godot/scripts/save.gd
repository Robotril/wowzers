extends Node
# What the game remembers between visits. In a browser it also picks up progress from the original web version, if it was played at the same address.
const FILE := "user://island-dash.json"
var best := 0; var pick := "shark"; var map := "mix"; var turned := false; var lesson_done := false
var gfx := "auto"; var haptics := true; var music := 1.0; var sfx := 1.0; var muted := false
var outfit := {}; var owned := {}; var coins := 0; var cards := 0; var runs := []; var stats := {}
const KEYS := ["best", "pick", "map", "turned", "lesson_done", "gfx", "haptics", "music", "sfx", "outfit", "owned", "coins", "cards", "runs", "stats"]
var kept := "shark"
var frozen := false   # tests don't touch the real save

func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else from_web()
	if d is Dictionary:
		for k in KEYS:
			if d.has(k):
				if typeof(get(k)) == typeof(d[k]) or (d[k] is float and (get(k) is int or get(k) is float)):
					set(k, d[k])
	if pick not in Data.ORDER or not is_open(pick): pick = "shark"
	kept = pick
	if not map_open(map): map = "mix"
func from_web():
	if not OS.has_feature("web"): return null
	var js := "(()=>{const g=(k,d)=>{try{const v=localStorage.getItem(k);return v==null?d:v}catch(e){return d}},p=(k,d)=>{try{return JSON.parse(g(k,''))||d}catch(e){return d}};if(g('idBest',null)==null&&g('idCoins',null)==null)return '';return JSON.stringify({best:+g('idBest',0)||0,coins:+g('idCoins',0)||0,cards:+g('idCards',0)||0,pick:g('bbChar','shark'),map:g('bbMap','mix'),turned:g('bbTurned','')==='1',lesson_done:g('idTut','')==='1',outfit:p('idOutfit',{}),owned:p('idOwned',{}),runs:p('idRuns',[]),stats:p('idStats',{})})})()"
	var s = JavaScriptBridge.eval(js, true); return JSON.parse_string(s) if s else null
func store() -> void:
	if frozen: return
	var d := {}
	for k in KEYS:
		d[k] = get(k)
	if is_open(pick): kept = pick
	d.pick = kept   # a locked character is only being looked at
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
func map_open(k: String) -> bool: return k == "mix" or best >= Data.map_need(k)
func open_maps() -> Array: return Data.THEMES.keys().filter(map_open)
func is_open(c: String) -> bool: return not Data.UNLOCK.has(c) or owned.has("char:" + c)   # is this character yours?
func owns(c: String, o: String) -> bool: return o == "classic" or owned.has(c + ":" + o)
func wears(c: String) -> String: var o: String = outfit.get(c, "classic"); return o if owns(c, o) else "classic"
func buzz(ms: int) -> void:
	if haptics:
		Input.vibrate_handheld(ms)
