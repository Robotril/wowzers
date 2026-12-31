shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// confetti, leaves and sea spray: little squares that drift on their own, worked out on the graphics chip. INSTANCE_CUSTOM: where each one starts, plus a random number
global uniform float g_time;
uniform float run = 0.0; uniform float fall = 1.0; uniform float vary = 0.2; uniform float sway = 0.6; uniform float swayf = 3.0; uniform float lo = 0.0; uniform float hi = 9.0; uniform float size = 0.16;
varying vec3 v_c;
void vertex() {
	float r = INSTANCE_CUSTOM.w; vec3 p = INSTANCE_CUSTOM.xyz;
	p.y = lo + mod(p.y - lo - g_time * fall * (1.0 + r * vary), hi - lo); p.z = mod(p.z + 70.0 + run, 78.0) - 70.0; p.x += sin(g_time * swayf + r * 40.0) * sway / swayf;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0) + vec4(VERTEX.xy * size, 0.0, 0.0)); v_c = COLOR.rgb;
}
void fragment() { ALBEDO = clamp(v_c, 0.0, 1.0); ALPHA = 0.9; }
