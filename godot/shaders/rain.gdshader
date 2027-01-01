shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// rain: streaks that fall on their own, worked out on the graphics chip. INSTANCE_CUSTOM: where each one starts, plus a random number
global uniform float g_time;
uniform float run = 0.0;
varying float v_a;
void vertex() {
	float r = INSTANCE_CUSTOM.w; vec3 p = INSTANCE_CUSTOM.xyz; vec2 k = vec2(VERTEX.x * 2.0, VERTEX.y + 0.5);
	p.y = mod(p.y - g_time * (15.0 + r * 5.0), 10.0) - 0.2; p.z = mod(p.z + 34.0 + run, 39.0) - 34.0;
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0); v.xy += vec2(k.x * 0.012 - k.y * 0.05, k.y * (0.5 + r * 0.35));
	v_a = (0.24 + 0.26 * r) * (0.35 + 0.65 * k.y); POSITION = PROJECTION_MATRIX * v;
}
void fragment() { ALBEDO = vec3(0.86, 0.92, 0.98); ALPHA = v_a; }
