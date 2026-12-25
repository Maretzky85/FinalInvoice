shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// custom.x shape: 0 bolt, 1 enemy orb, 2 missile, 3 crescent, 4 mine, 5 saw, 6 flame, 7 beam, 8 lightning, 9 warning line, 10 enemy dart, 11 rail
// custom.y = age, custom.z = aspect (length / width), custom.w = seed
varying flat vec4 c; varying flat vec4 q;
void vertex() { c = COLOR; q = INSTANCE_CUSTOM; UV = VERTEX.xz * 2.0; }
float h(float n) { return fract(sin(n * 127.1) * 43758.5); }
void fragment() {
	vec2 u = UV; float s = floor(q.x + 0.5); float a = 0.0; float hot = 0.0; float add = 0.6; vec3 col = c.rgb;
	float r = length(u);
	if (s == 0.0) { // capsule bolt, x = forward
		vec2 p = vec2(u.x * q.z, u.y); p.x = max(abs(p.x) - (q.z - 1.0), 0.0); float d = length(p);
		a = smoothstep(1.0, 0.45, d); hot = smoothstep(0.5, 0.1, d) * 0.85;
	} else if (s == 1.0) { // orb: dark rim, colour, pulsing white core. Must be readable on anything.
		float pul = 0.42 + 0.1 * sin(q.y * 22.0);
		a = step(r, 0.96); col = r > 0.8 ? vec3(0.1, 0.0, 0.05) : c.rgb * 1.3; hot = step(r, pul); add = 0.0;
	} else if (s == 10.0) {
		float d = abs(u.x) * 0.55 + abs(u.y); a = step(d, 0.95); col = d > 0.72 ? vec3(0.1, 0.0, 0.05) : c.rgb * 1.3; hot = step(d, 0.4); add = 0.0;
	} else if (s == 2.0) {
		float body = step(abs(u.y), 0.32 * (1.0 - max(0.0, u.x - 0.3))) * step(-0.35, u.x);
		float fl = step(abs(u.y), 0.3 * (u.x + 1.0) * (0.7 + 0.3 * sin(q.y * 60.0))) * step(u.x, -0.35);
		a = max(body, fl); col = body > 0.5 ? mix(vec3(0.9), c.rgb, step(0.45, u.x)) : vec3(1.0, 0.6, 0.15) * 1.6; add = 0.0;
	} else if (s == 12.0) { // enemy missile: black outline, blood red body, blinking halo. Yours are white.
		float w = 0.42 * (1.0 - max(0.0, u.x - 0.35) * 1.4) + 0.3 * step(u.x, -0.25) * step(-0.6, u.x);
		float body = step(abs(u.y), w) * step(-0.6, u.x); float inner = step(abs(u.y), w - 0.13) * step(-0.5, u.x) * step(u.x, 0.86);
		float fl = step(abs(u.y), 0.34 * (u.x + 1.0) * (0.7 + 0.3 * sin(q.y * 60.0))) * step(u.x, -0.6);
		float halo = smoothstep(1.0, 0.55, r) * step(0.0, sin(q.y * 26.0)) * 0.45;
		a = max(max(body, fl), halo); col = inner > 0.5 ? mix(vec3(0.85, 0.05, 0.12), vec3(1.0, 0.85, 0.2), step(0.5, u.x)) : (body > 0.5 ? vec3(0.08, 0.0, 0.03) : (fl > 0.5 ? vec3(1.0, 0.3, 0.5) : vec3(1.0, 0.1, 0.2))); add = 0.0;
	} else if (s == 3.0) {
		float d = length(u - vec2(-0.55, 0.0)); a = smoothstep(1.5, 1.35, d) * smoothstep(0.95, 1.4, d) * smoothstep(1.0, 0.75, abs(u.y)); hot = smoothstep(1.25, 1.4, d) * a * 0.8;
	} else if (s == 4.0) {
		float an = atan(u.y, u.x) + q.y * 2.0; float rr = 0.6 + 0.32 * step(0.4, cos(an * 6.0)); a = step(r, rr); hot = step(r, 0.25) * step(0.0, sin(q.y * 14.0)); col = r < 0.45 ? c.rgb : c.rgb * 0.45; add = 0.0;
	} else if (s == 5.0) {
		float an = atan(u.y, u.x) + q.y * 18.0; float t = fract(an / 6.2832 * 8.0); a = step(r, 0.7 + 0.28 * t) * step(0.3, r); hot = step(0.62 + 0.28 * t, r) * a * 0.8; col = c.rgb * (0.45 + 0.4 * t); add = 0.0;
	} else if (s == 6.0) {
		float n = h(floor((u.x + q.w * 9.0) * 5.0) + floor((u.y + q.w * 7.0) * 5.0) * 17.0); a = step(r + n * 0.35, 1.0); col = mix(vec3(1.0, 0.9, 0.4), c.rgb, clamp(q.y * 3.0 + r * 0.5, 0.0, 1.0)) * 1.3; a *= clamp(1.6 - q.y * 2.6, 0.0, 1.0); add = 0.7;
	} else if (s == 7.0 || s == 11.0) {
		float w = abs(u.y) * (1.0 + 0.12 * sin(u.x * q.z * 1.5 - q.y * 50.0)); a = smoothstep(1.0, 0.5, w); hot = smoothstep(0.6, 0.3, w);
		if (s == 7.0) { a *= 0.75; hot = smoothstep(0.4, 0.08, w) * 0.8; }
		if (s == 11.0) { a *= 1.0 - q.y; hot *= 1.0 - q.y; }
	} else if (s == 8.0) {
		a = smoothstep(1.0, 0.1, abs(u.y)); hot = smoothstep(0.45, 0.1, abs(u.y)); a *= c.a; hot *= c.a;
	} else {
		a = step(abs(u.y), 0.5) * (0.25 + 0.25 * step(0.5, fract(u.x * q.z * 0.12 - q.y * 4.0))); add = 0.5;
	}
	col = mix(col, vec3(1.0), hot);
	if (add > 0.0) col *= 1.25;
	if (a < 0.01) discard;
	ALBEDO = col * a; ALPHA = a * (1.0 - add);
}
