class_name Spark
extends MultiMeshInstance3D
# The little stars that rise and fade around a legendary outfit. All of it happens in the shader, so it costs next to nothing.
const CODE := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled, skip_vertex_transform;\nuniform vec3 col; varying float a;\nvoid vertex() { float i = float(INSTANCE_ID), u = TIME * 0.45 + i * 0.618, n = floor(u), f = u - n, g = i * 2.4 + n * 1.7, r = 0.75 + fract(i * 0.37) * 0.55; a = pow(sin(3.14159 * f), 2.0); vec3 p = vec3(cos(g) * r, 0.3 + fract(i * 0.71 + n * 0.29) * 3.4 + f * 0.6, sin(g) * r); VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz + vec3(VERTEX.xy, 0.0); NORMAL = vec3(0.0, 0.0, 1.0); }\nvoid fragment() { vec2 q = abs(UV * 2.0 - 1.0); float d = length(q), s = max(0.0, 1.0 - d); float star = pow(s, 4.0) + 0.05 * s / (0.05 + q.x * q.y * 30.0); ALBEDO = col * star * a; }"
static var sh: Shader
func _init(c: Color) -> void:
	if not sh: sh = Shader.new(); sh.code = CODE
	var q := QuadMesh.new(); q.size = Vector2.ONE * .2; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("col", Vector3(c.r, c.g, c.b)); q.material = m
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.mesh = q; multimesh.instance_count = 14; cast_shadow = 0; custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 5, 4))
	for i in 14: multimesh.set_instance_transform(i, Transform3D())
