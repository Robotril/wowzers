shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// layered waves give a moving surface; at low angles it mirrors the sky, and the sun throws glints
global uniform vec3 g_fog_c; global uniform float g_fog_n; global uniform float g_fog_f; global uniform float g_time; global uniform float g_night; global uniform float g_off; global uniform vec3 g_skyc;
uniform vec3 deep = vec3(0.0431, 0.4353, 0.5608); uniform vec3 shallow = vec3(0.1647, 0.8314, 0.8235); uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 tint = vec3(1.0);
varying vec3 v_w;
vec2 wave(vec2 p, vec2 d, float f, float sp, float a) { return d * cos(dot(p, d) * f + g_time * sp) * a * f; }
void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_w, 1.0); POSITION.z = POSITION.w * (0.00002 * 2.0 - 1.0); }
void fragment() {
	vec2 p = v_w.xz + vec2(0.0, g_off);
	vec2 g = wave(p, vec2(0.8, 0.6), 0.5, 1.2, 0.5) + wave(p, vec2(-0.5, 0.86), 0.85, 1.6, 0.3) + wave(p, vec2(0.2, -0.98), 1.6, 2.2, 0.14) + wave(p, vec2(-0.9, -0.3), 3.0, 3.0, 0.06) + wave(p, vec2(0.6, -0.8), 5.3, 3.8, 0.03);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y)), v = normalize(CAMERA_POSITION_WORLD - v_w); float dist = length(CAMERA_POSITION_WORLD - v_w), fr = pow(1.0 - max(dot(n, v), 0.0), 4.0), day = 1.0 - g_night * 0.75;
	vec3 col = mix(shallow, deep, smoothstep(8.0, 70.0, dist)) * tint; col = mix(col, g_skyc, fr * 0.7);
	col += sun_col * pow(max(dot(reflect(-v, n), sun_dir), 0.0), 160.0) * 1.3 * day;
	float sp = sin(p.x * 3.7 + g_time * 2.0) * sin(p.y * 4.3 - g_time * 1.7); col += sun_col * smoothstep(0.965, 1.0, sp) * 0.18 * (1.0 - fr) * day;
	ALBEDO = clamp(mix(col, g_fog_c, smoothstep(g_fog_n, g_fog_f, dist)), 0.0, 1.0);
}
