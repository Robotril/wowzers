shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// gradient sky with a sun, clouds drifting across it, all from one small tiling noise picture
global uniform float g_night;
uniform sampler2D cl : filter_linear_mipmap, repeat_enable; uniform vec3 top; uniform vec3 bot; uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 cloud_col; uniform float t; uniform float cloud_amt = 1.0; uniform vec2 disc = vec2(1.0, 0.0);
varying vec3 v_d;
float fbm(vec2 p) { return textureLod(cl, p * 0.2, 0.0).r; }
void vertex() { v_d = VERTEX; POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z = POSITION.w * (0.000004 * 2.0 - 1.0); }
void fragment() {
	vec3 d = normalize(v_d); float h = d.y, sd = max(dot(d, sun_dir), 0.0), day = 1.0 - g_night;
	vec3 col = mix(bot, top, smoothstep(-0.02, 0.55, h));
	col += sun_col * (pow(sd, 6.0) * 0.14 + pow(sd, 40.0) * 0.26) * day; float ds = smoothstep(0.9989, 0.9995, sd) * day * disc.x; col = mix(col + sun_col * 0.85 * ds, sun_col * vec3(1.06, 1.0, 0.82), ds * disc.y);
	if (h > 0.0) { vec2 uv = d.xz / (h + 0.2) * 1.5 + vec2(t * 0.012, t * 0.004); float c = smoothstep(0.5, 0.8, fbm(uv)) * cloud_amt * smoothstep(0.0, 0.14, h);
		vec3 cc = mix(cloud_col * 0.8, cloud_col * 1.06 + sun_col * 0.28 * pow(sd, 3.0) * day, fbm(uv * 1.7 + 3.0)); col = mix(col, cc, c * 0.88); }
	ALBEDO = clamp(col, 0.0, 1.0);
}
