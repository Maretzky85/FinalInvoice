shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// One quad per particle, animated here. Instance transform: origin = start, basis.x = velocity, basis.y = (size0, size1, spin), basis.z = (birth, life, gravity).
// custom.x = kind: 0 fireball, 1 spark streak, 2 smoke, 3 ring, 4 flash, 5 neon square (Tron voxel); custom.y = seed, custom.z = drag
uniform float now = 0.0;
varying flat vec4 vcol;
varying flat vec4 info; // kind, age 0..1, seed
void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 sz = MODEL_MATRIX[1].xyz;
	vec3 tm = MODEL_MATRIX[2].xyz;
	float age = now - tm.x;
	float u = age / max(tm.y, 0.001);
	float kind = floor(INSTANCE_CUSTOM.x + 0.5);
	float drag = max(INSTANCE_CUSTOM.z, 0.001);
	float tt = (1.0 - exp(-drag * age)) / drag;
	vec3 p = MODEL_MATRIX[3].xyz + vel * tt + vec3(0.0, -0.5 * tm.z * age * age, 0.0);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float grow = (kind == 3.0 || kind == 4.0) ? 1.0 - pow(1.0 - clamp(u, 0.0, 1.0), 3.0) : clamp(u, 0.0, 1.0);
	float s = mix(sz.x, sz.y, grow);
	vec2 c = VERTEX.xy * 2.0;
	if (u < 0.0 || u >= 1.0) s = 0.0;
	if (kind == 1.0) {
		vec2 d = (VIEW_MATRIX * vec4(vel * exp(-drag * age) + vec3(0.0, -tm.z * age, 0.0), 0.0)).xy;
		float l = length(d);
		vec2 a = l > 0.001 ? d / l : vec2(0.0, 1.0);
		float w = s * (1.0 - u);
		v.xy += a * c.y * (w + l * 0.035) + vec2(-a.y, a.x) * c.x * w;
	} else {
		float an = sz.z * age + INSTANCE_CUSTOM.y * 6.283;
		v.xy += mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * c * s;
	}
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	UV = c;
	vcol = COLOR;
	info = vec4(kind, u, INSTANCE_CUSTOM.y, s);
}
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float k = info.x; float u = info.y; float sd = info.z * 37.0;
	float r = length(UV);
	vec3 col = vcol.rgb; float a = 0.0; float add = 0.0;
	if (k == 0.0) {          // comic fireball: hard bands, dissolves into dark smoke
		float n = noise(UV * 2.6 + sd) * 0.65 + noise(UV * 6.0 - sd) * 0.35;
		float edge = 1.0 - r - n * 0.35;
		float cut = u * u * 0.75;
		if (edge < cut * 0.55 || n < u * u * 0.8) discard;
		float heat = edge * 1.6 + n * 0.5 - u * 1.25 + 0.35;
		col = heat > 0.85 ? vec3(1.0, 0.98, 0.8) : heat > 0.5 ? mix(vec3(1.0, 0.8, 0.2), vcol.rgb, 0.25) : heat > 0.2 ? mix(vec3(1.0, 0.35, 0.05), vcol.rgb, 0.45) : heat > -0.05 ? vec3(0.35, 0.06, 0.07) : vec3(0.05, 0.04, 0.07);
		a = 1.0; add = heat > 0.2 ? 0.0 : 0.25;
	} else if (k == 1.0) {
		a = smoothstep(1.0, 0.4, abs(UV.x)) * smoothstep(1.0, 0.2, abs(UV.y));
		col = mix(vcol.rgb, vec3(1.0), 0.5 * a) * 1.5; add = 0.8;
	} else if (k == 2.0) {
		float n = noise(UV * 2.2 + sd);
		if (1.0 - r - n * 0.45 < u * 0.5) discard;
		a = (1.0 - u) * 0.75 * vcol.a; add = 0.0;
	} else if (k == 3.0) {
		float w = min(0.13, 0.45 / max(info.w, 0.1)) * (1.0 - u) + 0.01;
		a = step(abs(r - (1.0 - w)), w) * (1.0 - u * u); add = 0.6; col *= 1.15;
	} else if (k == 4.0) {
		a = pow(max(0.0, 1.0 - r), 2.0) * (1.0 - u); add = 1.0; col = mix(col, vec3(1.0), 0.5) * 2.0;
	} else {
		float q = max(abs(UV.x), abs(UV.y));
		a = (step(0.72, q) + 0.25) * (1.0 - u); add = 0.6; col *= 1.8;
	}
	if (a < 0.004) discard;
	ALBEDO = col * a;
	ALPHA = a * (1.0 - add);
}
