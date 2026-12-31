class_name State
# Everything about the run in progress. A new one is made for every run.
var dist := 0.0; var v := 14.0; var lane := 0.0; var target := 0; var lv := 0.0; var lean := 0.0; var h := 0.0; var vy := 0.0; var vy0 := 10.0; var slide := 0.0
var t := 0.0; var gap := .6; var inv := 0.0; var slow := 0.0; var shake := 0.0; var pending := 0; var leg_t := 0.0; var ph := 0.0; var ts := 1.0; var q_at := 70 + randf() * 40; var swing := 0.0
var hang := NAN; var hang_a := 0.0; var bonus := 0.0; var combo := 0; var nm_last := -9.0; var nm_total := 0; var nm_slow := 0.0; var land_t := 9.0; var take_t := 9.0; var land_v := 0.0
var fov_kick := 0.0; var q_zoom := 0.0; var map_dist := {}; var q_wins := 0; var jump_at := -9.0; var jump_m := -1; var dive := false; var rolling := false; var up := 0.0; var look := -1.0; var look_at := 8.0
var lane_t := -9.0; var slide_t := -9.0; var step_ph := 0; var hb_t := 0.0; var flap_t := 0.0
var owl_st := "chase"; var owl_t := 0.0; var owl_next := 11 + randf() * 5; var owl_lane := 0; var owl_hit := false; var owl_whistle := false; var boss := {}; var boss_at := 2000.0
var fall := {}; var want := Callable(); var ramp := 0.0
var cyc := .05; var coins := 0; var coin_t := -9.0; var coin_run := 0; var coin_lane := 0; var next_theme := "beach"
var hp := 3; var x2 := 0.0; var mag := 0.0; var up_at := 120 + randf() * 60; var killer := ""
