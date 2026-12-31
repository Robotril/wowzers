shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D t : filter_linear, repeat_disable; uniform vec2 px;
void fragment() { vec3 o = vec3(0.0);   // only nearly white spots glow: the sun, glints, lamps
	for (int i = 0; i < 4; i++) { vec3 c = texture(t, UV + (vec2(float(i % 2), float(i / 2)) - 0.5) * px * 2.0).rgb; o += c * smoothstep(0.985, 1.0, dot(c, vec3(0.3, 0.5, 0.2))); }
	COLOR = vec4(o * 0.25, 1.0); }
