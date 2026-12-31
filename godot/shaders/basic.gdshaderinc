// plain, unlit colour (with or without fog), in the same screen-value maths as phong.gdshaderinc
global uniform vec3 g_fog_c; global uniform float g_fog_n; global uniform float g_fog_f; global uniform float g_time; global uniform vec3 g_sky; global uniform vec3 g_sun;
uniform vec3 u_color = vec3(1.0); uniform float u_op = 1.0; uniform vec2 u_uvo = vec2(0.0); uniform vec2 u_uvs = vec2(1.0);
#ifdef MAP
uniform sampler2D u_map : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
void vertex() {
	#ifdef BILL
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	#endif
	#ifdef FAR
	// the far backdrop is always behind the world: it writes a depth just short of "infinitely far", in its own fixed order
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z = POSITION.w * (FAR * 2.0 - 1.0);
	#endif
}
void fragment() {
	vec4 c = vec4(u_color, u_op);
	#ifdef MAP
	c *= texture(u_map, UV * u_uvs + u_uvo);
	#endif
	#ifdef VC
	c.rgb *= COLOR.rgb;
	#endif
	#ifdef LAMB
	c.rgb *= g_sky + g_sun * 0.8328;   // flat ground, lit from above
	#endif
	#ifdef FOG
	c.rgb = mix(c.rgb, g_fog_c, smoothstep(g_fog_n, g_fog_f, -VERTEX.z));
	#endif
	ALBEDO = clamp(c.rgb, 0.0, 1.0);
	#ifdef BLEND
	ALPHA = c.a;
	#endif
}
