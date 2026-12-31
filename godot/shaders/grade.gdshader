shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D t : filter_linear, repeat_disable; uniform sampler2D b : filter_linear, repeat_disable; uniform vec3 sun_p; uniform float mb = 0.0; uniform float on = 1.0;
void fragment() {
	vec3 c = texture(t, UV).rgb;
	if (on > 0.5) {
		vec2 q = UV - vec2(0.5, 0.48); float e = smoothstep(0.3, 0.72, length(q)) * mb;   // speed blur: only near the edges, the runner stays sharp
		if (e > 0.001) { for (int i = 1; i < 5; i++) c += texture(t, UV - q * e * float(i)).rgb; c *= 0.2; }
		c += texture(b, UV).rgb * 0.32;
		if (sun_p.z > 0.001) { vec2 st = (sun_p.xy - UV) * 0.11, u = UV; vec3 ry = vec3(0.0); float w = 1.0; for (int i = 0; i < 8; i++) { u += st; ry += texture(b, u).rgb * w; w *= 0.86; } c += ry * sun_p.z; }
		float l = dot(c, vec3(0.299, 0.587, 0.114)); c = mix(vec3(l), c, 1.12); c = (c - 0.5) * 1.06 + 0.5; c *= vec3(1.0175, 1.0, 0.9775);
		c *= 0.95; c -= max(c - 0.76, 0.0) * 0.5; c += vec3(-0.012, 0.0, 0.018) * (1.0 - l);
		vec2 d = UV - 0.5; c *= 1.0 - 0.32 * dot(d, d) * 1.7;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
