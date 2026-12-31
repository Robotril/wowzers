shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float r = length(UV - 0.5) * 2.0; vec4 a = vec4(1.0, 0.36, 0.22, 1.0), b = vec4(1.0, 0.09, 0.04, 0.6), c = vec4(0.9, 0.0, 0.0, 0.0); vec4 o = r < 0.35 ? mix(a, b, r / 0.35) : mix(b, c, min(1.0, (r - 0.35) / 0.65)); ALBEDO = o.rgb; ALPHA = o.a * 0.85; }
