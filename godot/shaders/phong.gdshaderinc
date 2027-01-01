// The look of the original game. Its colours were mixed directly in screen (sRGB) values, so everything here is worked out the same way
// and handed over as screen values, which is what this renderer takes for emission (light passes want linear, hence lin). The sun arrives as a second pass that adds onto the first.
global uniform float g_wet; global uniform vec3 g_fog_c; global uniform float g_fog_n; global uniform float g_fog_f;
global uniform vec3 g_sky; global uniform vec3 g_ground; global uniform vec3 g_sun; global uniform float g_flat;
global uniform vec3 g_rim; global uniform vec3 g_skyc; global uniform float g_time; global uniform float g_crowd; global uniform float g_night;
const vec3 SUN_DIR = vec3(0.3643, 0.8328, 0.4164);
vec3 lin(vec3 c) { return pow((clamp(c, 0.0, 1.0) + 0.055) / 1.055, vec3(2.4)) - vec3(0.000834); }

uniform vec3 u_color = vec3(1.0); uniform vec3 u_spec = vec3(0.11); uniform float u_shin = 14.0; uniform vec3 u_emis = vec3(0.0); uniform float u_op = 1.0;
#ifdef MAP
uniform sampler2D u_map : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
#ifdef NMAP
uniform sampler2D u_nmap : filter_linear_mipmap_anisotropic, repeat_enable; uniform vec2 u_ns = vec2(1.0);
#endif
#ifdef SMAP
uniform sampler2D u_smap : filter_linear_mipmap, repeat_enable;
#endif
#ifdef WET
uniform sampler2D u_wet : filter_linear_mipmap, repeat_enable; uniform vec2 u_wetk = vec2(0.1, 0.5);
#endif
uniform float u_h = 1.0; uniform float u_leaf = 0.0; uniform float u_lift = 0.0; uniform float u_beastlift = 0.0;
varying vec3 v_alb; varying float v_ss; varying float v_k; varying float v_py;

vec3 rX(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
vec3 rY(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x); }
vec3 rZ(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z); }

#ifdef BODY
// People are bent by the graphics chip: arms, hips and knees turn round fixed joints. ip: where this person stands, face: which way they walk
void bend(inout vec3 p, inout vec3 n, vec3 ip, float face) {
	vec3 q = p / u_h; float sd = q.x < 0.0 ? -1.0 : 1.0;
	float r = fract(sin(dot(floor(ip.xz * 8.0), vec2(12.99, 78.23))) * 43758.5), wl = smoothstep(0.42, 0.52, q.y); wl = 1.0 - wl;
	#if BODY == 2
	float th = 0.17, wa = smoothstep(th, th + 0.045, abs(q.x)) * step(0.55, q.y);
	#else
	float th = 0.125 + max(0.0, 0.8 - q.y) * 0.25, wa = smoothstep(th, th + 0.045, abs(q.x)) * step(0.42, q.y);
	#endif
	vec3 hip = vec3(sd * 0.07, 0.5, 0.0), sh = vec3(sd * 0.13, 0.79, 0.0), knee = vec3(sd * 0.1, 0.27, 0.0);
	#if BODY == 3
	float ph = ip.z * 4.2 * sign(face), am = abs(face), sw = sin(ph) * sd * am, kb = max(0.0, cos(ph) * sd) * 0.8 * am * (1.0 - smoothstep(0.23, 0.31, q.y));
	q = knee + rX(q - knee, kb); n = rX(n, kb);
	q = hip + rX(rZ(q - hip, -sd * 0.13 * wl), -sw * 0.48 * wl); n = rX(n, -sw * 0.48 * wl);
	q = sh + rX(rZ(q - sh, -sd * 0.62 * wa), sw * 0.5 * wa); n = rX(rZ(n, -sd * 0.62 * wa), sw * 0.5 * wa);
	q.y += abs(cos(ph)) * 0.012;
	#elif BODY == 2
	float t = g_time * 5.2 + r * 6.28, up = smoothstep(0.3, 0.62, q.y);
	q = sh + rZ(q - sh, sd * (0.12 + 0.32 * sin(t + sd)) * wa); n = rZ(n, sd * 0.3 * sin(t + sd) * wa);
	q.x += sin(t * 0.5) * 0.05 * up; q = rY(q, sin(t * 0.5) * 0.3 * up); n = rY(n, sin(t * 0.5) * 0.3 * up); q.y += abs(sin(t * 0.5)) * 0.035 * (1.0 - wl) + max(0.0, sin(t * 0.5) * sd) * 0.05 * wl;
	#else
	float t = g_time * (3.4 + r * 1.8) + r * 6.28, st = floor(fract(r * 7.13) * 4.0), az = -0.5, ax = 0.0;
	if (st < 1.0) az = 1.75 + 0.28 * sin(t * 2.0); else if (st < 2.0) az = sd > 0.0 ? 1.85 + 0.35 * sin(t * 2.0) : -0.5; else if (st < 3.0) { az = -0.82; ax = -1.45 + 0.22 * sin(t * 3.0) * sd; }
	q = hip + rZ(q - hip, -sd * 0.1 * wl); q = sh + rX(rZ(q - sh, sd * az * wa), ax * wa); n = rX(rZ(n, sd * az * wa), ax * wa);
	float lean = sin(t) * 0.05 * smoothstep(0.4, 0.7, q.y); q = rZ(q, lean); q.y += abs(sin(t)) * (st < 3.0 ? 0.03 : 0.006);
	#endif
	p = q * u_h;
}
#endif
#ifdef SHARK
uniform float bt = 0.0; uniform float act = 0.0;
void bend(inout vec3 p, inout vec3 n, vec3 ip, float face) {
	vec3 q = p / u_h; float back = smoothstep(-0.35, 1.0, q.z), jw = (1.0 - smoothstep(-0.72, -0.66, q.z)) * (1.0 - smoothstep(-0.03, 0.01, q.y)), a = (1.0 - min(1.0, act)) * 0.62 * jw;
	vec3 j = vec3(0.0, 0.0, -0.68); q = j + rX(q - j, -a); n = rX(n, -a);
	float w = sin(bt * 11.0 - q.z * 2.6) * 0.16 * back * back; q.x += w; n = rY(n, cos(bt * 11.0 - q.z * 2.6) * 0.35 * back); p = q * u_h;
}
#endif
#ifdef CRAB
uniform float bt = 0.0; uniform float act = 0.0;
void bend(inout vec3 p, inout vec3 n, vec3 ip, float face) {
	vec3 q = p / u_h; float sd = q.x < 0.0 ? -1.0 : 1.0, ax = abs(q.x), arm = smoothstep(0.44, 0.54, q.y) * smoothstep(0.2, 0.27, ax), leg = (1.0 - smoothstep(0.3, 0.45, q.y)) * smoothstep(0.12, 0.3, ax);
	vec3 c = vec3(sd * 0.24, 0.5, 0.0); float a = sd * (act * 0.42 + sin(bt * 5.0 + sd) * 0.06) * arm; q = c + rZ(q - c, a); n = rZ(n, a);
	float ph = bt * 20.0 + floor((q.z + 0.3) * 7.0) * 2.1 + sd; q.y += max(0.0, sin(ph)) * 0.07 * leg; q.z += cos(ph) * 0.045 * leg; q.y += sin(bt * 10.0) * 0.012 * (1.0 - leg); p = q * u_h;
}
#endif
#ifdef OWL
uniform float wing = 0.2; uniform float zc = 0.0; uniform vec2 head = vec2(0.0); uniform vec2 legs = vec2(0.0);
void bend(inout vec3 p, inout vec3 n, vec3 ip, float face) {
	vec3 q = p / u_h; float sd = q.x < 0.0 ? -1.0 : 1.0, ax = abs(q.x);
	float up = step(0.86, q.y) * (1.0 - step(0.17, ax)), wh = max(up, smoothstep(0.69, 0.83, q.y) * (1.0 - smoothstep(0.09, 0.135, ax)));
	float ww = (1.0 - up) * smoothstep(0.0, 0.075, ax - mix(0.125, 0.085, smoothstep(0.5, 0.7, q.y))) * smoothstep(mix(0.40, 0.30, step(0.15, ax)), mix(0.44, 0.32, step(0.15, ax)), q.y), wl = (1.0 - smoothstep(0.40, 0.47, q.y)) * (1.0 - ww);
	vec3 c = vec3(0.0, 0.8, zc), s = vec3(sd * 0.085, 0.76, zc), h = vec3(sd * 0.065, 0.44, zc);
	float fold = 1.0 - smoothstep(0.2, 1.05, wing), a = mix(wing - 1.35, -0.42, fold), tip = smoothstep(0.2, 0.5, ax) * (wing - 1.3) * 0.35 * (1.0 - fold), sweep = fold * 1.3;
	q = s + rY(rZ(q - s, sd * (a + tip) * ww), -sd * sweep * ww); n = rY(rZ(n, sd * (a + tip) * ww), -sd * sweep * ww);
	float lg = sd < 0.0 ? legs.x : legs.y, kn = -max(0.0, -lg) * 0.9 * (1.0 - smoothstep(0.33, 0.37, q.y));
	vec3 k = vec3(h.x, 0.36, zc); q = k + rX(q - k, kn * wl); q = h + rX(q - h, lg * wl); n = rX(n, (lg + kn) * wl);
	q = c + rZ(rY(q - c, head.x * wh), head.y * wh * 0.7); n = rZ(rY(n, head.x * wh), head.y * wh * 0.7);
	p = q * u_h;
}
#endif

void vertex() {
	v_py = VERTEX.y;
	#if defined(BODY) || defined(SHARK) || defined(CRAB) || defined(OWL)
	vec3 q = VERTEX, m = NORMAL; bend(q, m, vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y), INSTANCE_CUSTOM.z); VERTEX = q; NORMAL = m;
	#endif
	#ifdef LEAF
	float ph = g_time * 1.3 + INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y * 0.37, w = VERTEX.y * VERTEX.y * u_leaf * 0.1;
	vec3 o = VERTEX; VERTEX.x += (sin(ph) + 0.4 * sin(ph * 2.7 + o.z * 2.0)) * w; VERTEX.z += cos(ph * 0.8 + o.x) * w * 0.6;
	#endif
}

vec3 sunlight(vec3 N, vec3 L, vec3 V, vec3 alb, float ss) {
	float nl = max(dot(N, L), 0.0); vec3 H = normalize(L + V); float lh = max(dot(L, H), 0.0);
	vec3 F = u_spec + (vec3(1.0) - u_spec) * exp2((-5.55473 * lh - 6.98316) * lh);
	return nl * g_sun * (alb + F * 0.25 * (u_shin * 0.5 + 1.0) * pow(max(dot(N, H), 0.0), u_shin) * ss);
}

void fragment() {
	vec3 alb = u_color, N = normalize(NORMAL), V = normalize(VIEW); float ss = 1.0;
	#ifdef MAP
	vec4 tx = texture(u_map, UV); alb *= tx.rgb;
	#endif
	#ifdef PROP
	alb *= mix(0.6, 1.0, smoothstep(0.0, u_h * 0.22, v_py));
	#endif
	#if defined(WALL)
	{ float wm = smoothstep(0.12, 0.24, alb.r - max(alb.g, alb.b)) * (1.0 - smoothstep(0.1, 0.2, abs(alb.g - alb.b))); alb = mix(alb, COLOR.rgb * min(1.0, alb.r * 1.18), wm); }
	#elif defined(BODY)
	{ float lo = min(alb.r, min(alb.g, alb.b)), hi = max(alb.r, max(alb.g, alb.b)), y = v_py / u_h, wm = smoothstep(0.4, 0.62, lo) * (1.0 - smoothstep(0.16, 0.3, hi - lo)) * smoothstep(0.44, 0.5, y) * (1.0 - smoothstep(0.8, 0.84, y)); alb = mix(alb, COLOR.rgb * alb * 1.12, wm); }
	#elif defined(VC) || defined(TINT)
	alb *= COLOR.rgb;
	#endif
	#ifdef NMAP
	{ vec3 q0 = dFdx(VERTEX), q1 = dFdy(VERTEX); vec2 s0 = dFdx(UV), s1 = dFdy(UV); float sc = sign(s1.y * s0.x - s0.y * s1.x);
	  vec3 S = normalize((q0 * s1.y - q1 * s0.y) * sc + vec3(1e-9)), T = normalize((-q0 * s1.x + q1 * s0.x) * sc + vec3(1e-9)), mn = texture(u_nmap, UV).xyz * 2.0 - 1.0; mn.xy *= u_ns; N = normalize(S * mn.x + T * mn.y + N * mn.z); }
	#endif
	#ifdef SMAP
	ss = texture(u_smap, UV).r;
	#endif
	NORMAL = N; v_alb = alb; v_ss = ss;
	float wy = (INV_VIEW_MATRIX * vec4(N, 0.0)).y, dist = -VERTEX.z, fog = smoothstep(g_fog_n, g_fog_f, dist), facing = clamp(dot(N, V), 0.0, 1.0), wet = 0.0;
	vec3 emis = u_emis;
	#if defined(MAP) && defined(EMAP)
	emis *= tx.rgb;
	#endif
	#ifdef LAMP
	emis += vec3(1.0, 0.85, 0.45) * g_night;
	#endif
	#ifdef WINDOW
	emis += vec3(0.55, 0.4, 0.12) * g_night;
	#endif
	#ifdef JELLY
	emis += vec3(0.5, 0.2, 0.5) * g_night;
	#endif
	vec3 c = alb * mix(g_ground, g_sky, 0.5 * wy + 0.5) + emis;
	#ifdef WET
	wet = min(1.0, pow(1.0 - facing, 3.0) * g_wet * (u_wetk.x + u_wetk.y * smoothstep(0.46, 0.62, texture(u_wet, UV * 0.11).r)));
	#endif
	if (g_flat > 0.5) c += sunlight(N, normalize((VIEW_MATRIX * vec4(SUN_DIR, 0.0)).xyz), V, alb, ss);
	c = mix(mix(c, g_skyc, wet), g_fog_c, fog); v_k = (1.0 - wet) * (1.0 - fog);
	#ifdef LEAF
	c += alb * vec3(0.95, 1.0, 0.5) * u_lift;
	#else
	c += alb * u_lift;
	#endif
	#ifdef RIM
	c += g_rim * pow(1.0 - facing, RIM_POW) * RIM;
	#endif
	#ifdef OWL
	{ float eye = smoothstep(0.62, 0.8, alb.r) * smoothstep(0.32, 0.5, alb.r - alb.b); c += alb * 0.14 + alb * eye * 1.1; }
	#endif
	ALBEDO = vec3(1.0); EMISSION = clamp(c, 0.0, 1.0);
	#ifdef BLEND
	ALPHA = u_op;
	#endif
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 N = normalize(NORMAL), c = sunlight(N, LIGHT, normalize(VIEW), v_alb, v_ss) * ATTENUATION * v_k;
		#ifdef SKIN
		float d = dot(N, LIGHT); c += v_alb * vec3(1.0, 0.5, 0.34) * g_sun * (max(0.0, (d + 0.55) / 1.55) - max(0.0, d)) * 0.42;
		#endif
		DIFFUSE_LIGHT += lin(c);
	}
}
