shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D t : filter_linear, repeat_disable; uniform vec2 px;
void fragment() { vec3 o = texture(t, UV).rgb * 0.1; float w = 0.1;
	for (int i = 1; i < 25; i++) { float r = sqrt(float(i) / 24.0) * 8.0, a = float(i) * 2.399963, k = exp(-r * r * 0.035); o += texture(t, UV + vec2(cos(a), sin(a)) * r * px).rgb * k; w += k; }
	COLOR = vec4(o / w, 1.0); }
