shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform float op = 0.0;
void vertex() { vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); POSITION = PROJECTION_MATRIX * (v + vec4(VERTEX.xy * 0.42, 0.0, 0.0)); POSITION.z = POSITION.w * (0.000006 * 2.0 - 1.0); }
void fragment() { ALBEDO = vec3(1.0); ALPHA = op; }
