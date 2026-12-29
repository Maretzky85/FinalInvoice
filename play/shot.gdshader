shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// custom.x shape: 0 bolt, 1 enemy orb, 2 missile, 3 crescent, 4 mine, 5 saw, 6 flame, 7 beam, 8 lightning, 9 warning line, 10 enemy dart, 11 rail
// plus 100 for every upgrade of the weapon (play/growth.gd): what those add is in grown()
// custom.y = age, custom.z = aspect (length / width), custom.w = seed
varying flat vec4 c; varying flat vec4 q; varying flat float up;
const float ROOM = 0.95;          // space around an upgraded shot, in half widths
void vertex() {
	c = COLOR; q = INSTANCE_CUSTOM; up = floor((q.x + 0.5) / 100.0); q.x -= up * 100.0;
	if (up > 0.0 && q.x != 3.0 && q.x != 5.0) VERTEX.xz *= 1.0 + ROOM * vec2(q.x == 7.0 || q.x == 8.0 ? 0.0 : min(1.0, 1.0 / q.z), min(1.0, q.z));
	UV = VERTEX.xz * 2.0;
}
float h(float n) { return fract(sin(n * 127.1) * 43758.5); }
mat2 rot(float a) { float si = sin(a); float co = cos(a); return mat2(vec2(co, si), vec2(-si, co)); }
float box(vec2 p, vec2 b) { vec2 d = abs(p) / b; return max(d.x, d.y); }
// Pictures of enemy shots: rgb + coverage. All have a dark rim and a white core.
vec4 foe(float s, vec2 u, vec3 tint, float t, float sd) {
	vec3 rim = vec3(0.1, 0.0, 0.05); vec3 fill = tint * 1.3; vec3 w = vec3(1.0);
	float r = length(u); float d = r; float hot = step(r, 0.42 + 0.08 * sin(t * 22.0)); float edge = 0.76;
	if (s == 20.0) { d = u.x > 0.1 ? length(vec2((u.x - 0.1) / 0.9, u.y)) : box(u - vec2(-0.4, 0.0), vec2(0.6, 1.0)); hot = step(abs(u.y), 0.38) * step(-0.1, u.x) * step(u.x, 0.6); if (u.x < -0.35) fill *= 0.55; }
	else if (s == 21.0) { vec2 p = rot(t * 5.0) * u; float bite = length(p - vec2(0.42, 0.0)) / 0.62; d = max(r, 1.76 - bite); hot = step(d, 0.8) * step(r, 0.72) * step(p.x, -0.25); edge = 0.84; }
	else if (s == 22.0) { vec2 p = rot(t * 9.0) * u; float an = atan(p.y, p.x); d = r / (0.62 + 0.38 * cos(an * 4.0)); hot = step(r, 0.3); edge = 0.7; }
	else if (s == 23.0) { d = box(u, vec2(0.92)); hot = fract(sd * 7.0) > 0.5 ? step(box(u, vec2(0.2, 0.5)), 1.0) : step(box(u, vec2(0.46, 0.56)), 1.0) * step(1.0, box(u, vec2(0.18, 0.28))); }
	else if (s == 24.0) { float an = atan(u.y, u.x) - t * 9.0 + r * 5.0; hot = step(0.35, sin(an * 2.0)) * step(r, 0.74); hot = max(hot, step(r, 0.24)); }
	else if (s == 25.0) { vec2 p = rot(sin(t * 6.0) * 0.35) * u; d = box(p, vec2(0.95, 0.85)) + 0.16 * step(0.0, sin(p.x * 16.0)) * step(0.66, abs(p.y)); hot = step(box(p - vec2(0.0, 0.2), vec2(0.5, 0.12)), 1.0) + step(box(p + vec2(0.0, 0.2), vec2(0.5, 0.12)), 1.0); edge = 0.8; }
	else if (s == 26.0) { vec2 p = vec2(u.y, -u.x); p.y = -p.y; hot = step(length(p - vec2(0.0, -0.1)), 0.62) + step(box(p - vec2(0.0, 0.45), vec2(0.3, 0.26)), 1.0); hot = min(hot, 1.0) * step(0.2, length(vec2(abs(p.x) - 0.26, p.y + 0.08))); if (length(p) < 0.6) fill = rim; }
	else if (s == 27.0) { vec2 p = rot(t * 3.0) * u; hot = step(r, 0.6) * step(0.13, length(abs(p) - vec2(0.21))); if (r < 0.6) fill = rim; edge = 0.82; }
	else if (s == 28.0) { vec2 p = rot(t * 4.0) * u; hot = step(r, 0.46); if (r < 0.32 && abs(p.x + 0.06) < 0.07) { hot = 0.0; fill = rim; } if (abs(p.y) > 0.62) hot = 1.0; hot *= step(r, 0.76); }
	else if (s == 29.0) { d = box(u, vec2(0.95, 0.9)); hot = step(box(u, vec2(0.7, 0.62)), 1.0); float fold = abs(abs(u.y) * 0.62 - (u.x + 0.6) * 0.6); if (fold < 0.09 && u.x < 0.0) { hot = 0.0; } }
	else if (s == 30.0) { d = box(u, vec2(0.92)); vec2 sq = step(vec2(0.0), u); hot = 0.0; if (abs(sq.x - sq.y) > 0.5) fill = rim * 0.5; hot = step(box(u, vec2(0.26)), 1.0); }
	else if (s == 31.0) { float hw = u.x > 0.35 ? sqrt(max(0.0, 1.0 - pow((u.x - 0.35) / 0.65, 2.0))) : (u.x + 1.0) / 1.35; d = u.x < -0.98 ? 2.0 : abs(u.y) / max(hw, 0.001); if (hw < 0.35) d = max(d, 0.0); d = max(d, u.x > 0.35 ? length(vec2((u.x - 0.35) / 0.65, u.y)) : 0.0); hot = step(length(vec2((u.x - 0.35) * 1.5, u.y)), 0.42); edge = 0.7; }
	else if (s == 32.0) { d = box(u, vec2(0.9, 0.96)); hot = step(0.0, sin((u.y + u.x * 0.6 - t * 1.5) * 9.0)) * step(d, 0.72); edge = 0.8; }
	else { d = max(abs(u.y) + (u.x) * 0.95, -u.x * 1.1 - 0.05 + (0.55 - abs(u.y)) * 0.75); hot = step(d, 0.4); edge = 0.74; }
	float a = step(d, 0.97); vec3 col = d > edge ? rim : mix(fill, w, clamp(hot, 0.0, 1.0));
	return vec4(col, a);
}
// Pictures of your shots: x = coverage, y = how white, z = brightness of the colour.
vec3 own(float s, vec2 u, float asp, float t, float sd) {
	float r = length(u); float a = 0.0; float hot = 0.0; float k = 1.0;
	if (s == 40.0) { float d = abs(u.x - 0.45 + abs(u.y) * 0.75); a = smoothstep(0.42, 0.2, d) * smoothstep(1.0, 0.8, abs(u.y)); hot = smoothstep(0.2, 0.05, d) * a; float e = abs(u.x + 0.25 + abs(u.y) * 0.75); a = max(a, 0.6 * smoothstep(0.25, 0.1, e) * smoothstep(0.75, 0.6, abs(u.y))); }
	else if (s == 41.0) { float w = (u.x + 1.0) * 0.5; a = smoothstep(1.0, 0.3, abs(u.y) / max(w, 0.02)) * w * smoothstep(1.0, 0.94, u.x); hot = smoothstep(0.55, 0.85, u.x) * a; }
	else if (s == 42.0) { float d = abs(u.x) + abs(u.y); a = step(d, 0.95); k = u.y > 0.0 ? 1.15 : 0.6; hot = step(d, 0.95) * step(0.78, d) * 0.7 + step(abs(u.y), 0.08) * step(d, 0.8) * 0.8; }
	else if (s == 43.0) { float ph = u.x * asp * 1.6 - t * 30.0; float f = smoothstep(1.0, 0.7, abs(u.x)); a = smoothstep(0.24, 0.08, abs(u.y)); hot = a; a = max(a, smoothstep(0.24, 0.08, abs(u.y - 0.7 * sin(ph)))); a = max(a, smoothstep(0.24, 0.08, abs(u.y + 0.7 * sin(ph)))); a *= f; hot *= f; }
	else if (s == 44.0) { float an = atan(u.y, u.x); float e = 0.84 + 0.1 * sin(an * 5.0 + t * 14.0) + 0.05 * sin(an * 9.0 - t * 21.0); a = smoothstep(e, e - 0.12, r); k = 0.55 + 0.6 * step(0.2, sin(an * 3.0 - t * 12.0 + r * 7.0)); hot = smoothstep(0.42, 0.25, r); }
	else if (s == 45.0) { float f = abs(u.y) < 0.33 ? 0.0 : 0.62; float yy = abs(u.y) - f; float x = u.x + f * 0.7; float d = length(vec2(max(abs(x) - 0.3, 0.0), yy) / vec2(0.32, 0.3)); a = smoothstep(1.0, 0.7, d); hot = smoothstep(0.6, 0.3, d); }
	else if (s == 46.0) { vec2 p = rot(t * 7.0) * u; float b = box(p, vec2(0.86, 0.6)); a = step(b, 1.0) + step(box(p - vec2(0.0, -0.7), vec2(0.28, 0.16)), 1.0); a = min(a, 1.0); k = b > 0.82 ? 0.45 : 0.95; hot = step(abs(abs(p.x) - 0.45), 0.08) * step(b, 0.82) * 0.8; }
	else if (s == 47.0) { a = smoothstep(1.0, 0.9, r) * smoothstep(0.55, 0.72, r); hot = smoothstep(0.7, 0.8, r) * smoothstep(0.95, 0.85, r); a = max(a, 0.22 * step(r, 0.9)); float g = smoothstep(0.24, 0.1, length(u - vec2(0.3, -0.3))); a = max(a, g); hot = max(hot, g); }
	else if (s == 48.0) { vec2 p = rot(t * 6.0) * u; p = abs(p); float d = max(p.x * 0.866 + p.y * 0.5, p.y) / 0.88; a = step(d, 1.0); k = d > 0.7 ? 1.25 : 0.4; hot = step(d, 0.34) + step(0.88, d) * 0.6; }
	else if (s == 49.0) { float w = (u.x + 1.0) * 0.5; float head = length(vec2((u.x - 0.7) * asp, u.y)); a = max(smoothstep(1.0, 0.6, head), 0.8 * smoothstep(1.0, 0.2, abs(u.y) / max(w, 0.02)) * w * step(u.x, 0.7) * (0.7 + 0.3 * sin(u.x * 18.0 + t * 40.0))); hot = smoothstep(0.7, 0.3, head); }
	else if (s == 50.0) { float an = atan(u.y, u.x) + t * 11.0; float e = 0.55 + 0.42 * pow(abs(cos(an * 4.0)), 3.0); a = step(r, e); k = r > 0.45 ? 1.1 : 0.55; hot = step(r, 0.24); }
	else if (s == 51.0) { vec2 o = vec2(cos(t * 14.0), sin(t * 14.0)) * 0.7; float d = min(length(u - o), length(u + o)); float core = smoothstep(0.42, 0.28, r); a = max(core, smoothstep(0.27, 0.15, d)); a = max(a, 0.3 * smoothstep(0.1, 0.02, abs(r - 0.7))); hot = max(smoothstep(0.28, 0.12, r), smoothstep(0.15, 0.05, d)); }
	else if (s == 52.0) { float an = atan(u.y, u.x) + t * 8.0 - 2.5 / (r + 0.25); a = step(r, 0.96); k = r < 0.45 ? 0.0 : 0.35 + 0.9 * step(0.0, sin(an * 3.0)); hot = smoothstep(0.08, 0.02, abs(r - 0.5)); }
	else if (s == 53.0) { vec2 g = floor((u * 0.5 + 0.5) * vec2(5.0, 3.0)); a = step(0.42, h(g.x + g.y * 7.0 + floor(t * 14.0) * 3.0 + sd * 50.0)) * step(abs(u.x), 0.99) * step(abs(u.y), 0.99); hot = step(3.0, g.x) * a * 0.8; }
	else if (s == 54.0) { float body = step(abs(u.y), 0.5 * (1.0 - max(0.0, u.x - 0.35) * 1.45)) * step(-0.45, u.x); float fin = step(abs(u.y), 0.9) * step(-0.55, u.x) * step(u.x, -0.15 - abs(u.y) * 0.25); float fl = step(abs(u.y), 0.5 * (u.x + 1.0) * (0.8 + 0.3 * sin(t * 60.0))) * step(u.x, -0.5); a = max(max(body, fin), fl); hot = max(fl * 0.8, body * step(abs(u.y + 0.15), 0.1) * step(u.x, 0.5)); k = fin > body ? 0.6 : 1.0; }
	else if (s == 56.0) { a = step(r, 0.96); k = r > 0.74 ? 0.35 : 1.0; hot = smoothstep(0.45, 0.3, length(u - vec2(0.2, -0.2))); }
	else if (s == 57.0) { float d = u.x > 0.2 ? length(vec2((u.x - 0.2) / 0.8, u.y)) : box(u - vec2(-0.4, 0.0), vec2(0.6, 1.0)); a = step(d, 0.97); k = d > 0.76 ? 0.3 : (u.x < -0.35 ? 0.65 : 1.0); hot = step(abs(u.y + 0.3), 0.14) * step(d, 0.7); }
	else if (s == 58.0) { float bar = step(0.45, u.x) * step(abs(u.y), 0.95); float leg = step(0.62, abs(u.y)) * step(abs(u.y), 0.95); a = max(bar, leg) * step(abs(u.x), 0.96); k = 0.95; hot = step(0.72, u.x) * a * 0.8; }
	else if (s == 59.0) { float e = 0.12 * sin(atan(u.y, u.x) * 7.0 + t * 30.0); a = smoothstep(0.98, 0.86, r + e) * smoothstep(0.42, 0.6, r + e); a = max(a, 0.18 * step(r, 0.8)); hot = smoothstep(0.62, 0.72, r + e) * smoothstep(0.86, 0.76, r + e); }
	else if (s == 63.0) { vec2 p = rot(sd * 6.28 + t * 0.8) * u; vec2 q2 = p - vec2(-0.75, 0.0); float an = atan(q2.y, q2.x); float w = 0.34 * smoothstep(1.02, 0.5, abs(an)); float d = abs(length(q2) - 1.05) / max(w, 0.01); a = step(d, 1.0) * step(abs(an), 0.98); k = d > 0.72 || abs(an) > 0.84 ? 0.3 : 1.1; hot = step(abs(length(q2) - 1.12), 0.05) * step(abs(an), 0.55) * 0.8; } // banana
	else if (s == 64.0) { vec2 p = rot(t * 7.0) * u; a = step(r, 0.97); k = r > 0.84 ? 0.95 : 0.42; float hole = min(length(p - vec2(0.34, 0.16)), min(length(p - vec2(0.34, -0.16)), length(p - vec2(0.02, 0.0)))); if (hole < 0.13) { k = 0.0; } hot = smoothstep(0.2, 0.08, length(u - vec2(0.45, -0.45))); } // bowling ball
	else if (s == 65.0) { float w = (0.95 - u.x) * 0.5; float y = abs(u.y); a = step(y, w) * step(-0.95 + 0.55 * (1.0 - min(1.0, y / 0.5)) * step(y, 0.5), u.x); k = u.y > 0.0 ? 0.65 : 1.1; hot = step(y, 0.07) * a + (u.y < 0.0 ? 0.45 : 0.0) * a; } // paper plane
	else if (s == 66.0) { vec2 p = rot(sd * 6.28 + t * 9.0) * u; float d = min(min(length(p - vec2(0.42, 0.1)), length(p - vec2(-0.3, 0.42))), min(length(p - vec2(-0.32, -0.36)), length(p - vec2(0.2, -0.45)))); a = step(d, 0.5); k = d > 0.38 ? 0.6 : 1.0; hot = step(d, 0.34) * 0.75 * step(0.2, r); } // popcorn
	else { float d = length(vec2(max(abs(u.x) - 0.5, 0.0) * 2.0, abs(abs(u.y) - 0.6) * 2.7)); a = smoothstep(1.0, 0.6, d); hot = smoothstep(0.6, 0.2, d); }
	return vec3(clamp(a, 0.0, 1.0), clamp(hot, 0.0, 1.0), k);
}
// Waves and blades are large: they are marked inside their own shape, or nobody would see the enemy. A ripple, or a lit piece of the ring, per upgrade; the last one is gold.
vec3 marked(float n, float s, vec2 u, float t, vec3 tint) {
	float hit = 0.0; float i = 0.0;
	if (s == 3.0) {
		float d = (1.32 - length(u - vec2(-0.55, 0.0))) / 0.15; i = floor(d);
		hit = smoothstep(0.3, 0.1, abs(d - i - 0.5)) * smoothstep(0.95 - 0.07 * i, 0.6 - 0.07 * i, abs(u.y)) * 0.5 * step(0.0, i);
	} else {
		float r = length(u); float an = fract((atan(u.y, u.x) - t * 4.0) / 6.2832) * 6.0; i = floor(an);
		hit = 1.4 * smoothstep(0.11, 0.06, abs(r - 0.18)) * smoothstep(0.5, 0.36, abs(an - i - 0.5));
	}
	return (n >= 6.0 && i == 5.0 ? vec3(1.0, 0.85, 0.45) : mix(tint, vec3(1.0), s == 5.0 ? 0.5 : 0.0)) * hit * step(i, n - 1.0);
}
// What the upgrades add around a shot, one thing each: light to be added. n = upgrades, asp = length / width.
vec3 grown(float n, float s, vec2 u, float asp, float t, float sd, vec3 tint) {
	vec2 half_ = vec2(max(asp, 1.0), max(1.0, 1.0 / asp)); vec2 p = u * half_;
	float d = length(max(abs(p) - (half_ - 1.0), 0.0)); vec3 pale = mix(tint, vec3(1.0), 0.6);
	vec3 o = tint * smoothstep(1.9, 0.6, d) * (0.16 + 0.035 * n);                                                                  // 1: glows
	if (n >= 2.0) o += tint * 0.55 * smoothstep(0.16, 0.0, abs(d - 1.12));                                                         // 2: a rim
	if (s == 8.0) return o * (0.7 + 0.1 * n);
	if (s == 7.0) {                                                                                                                // beams: pulses run along the edge, more and more
		if (n >= 3.0) o += pale * smoothstep(0.2, 0.05, abs(abs(p.y) - 1.3)) * step(1.0 - 0.13 * (n - 2.0), fract(p.x * 0.09 - t * 3.0));
		return n >= 6.0 ? o + vec3(1.0, 0.85, 0.45) * 0.7 * smoothstep(0.12, 0.0, abs(abs(p.y) - 1.62)) : o;
	}
	if (n >= 3.0) o += pale * smoothstep(0.2, 0.06, abs(abs(p.y) - half_.y - 0.36)) * smoothstep(0.75, 0.35, abs(p.x));            // 3: a spark on each side
	if (n >= 4.0) o += tint * 1.2 * smoothstep(0.34, 0.0, abs(p.y)) * step(p.x, -half_.x * 0.7) * (0.6 + 0.4 * sin(t * 40.0));      // 4: a tail
	if (n >= 5.0) { vec2 m = vec2(cos(t * 11.0 + sd * 6.28), sin(t * 11.0 + sd * 6.28)) * (half_ + 0.5); o += pale * smoothstep(0.36, 0.14, min(length(p - m), length(p + m))); }      // 5: two moons
	if (n >= 6.0) o += vec3(1.0, 0.85, 0.45) * (0.75 + 0.25 * sin(t * 18.0)) * smoothstep(0.15, 0.03, abs(d - 1.5));                // 6: a gold crown
	return o;
}
void fragment() {
	vec2 u = UV; float s = floor(q.x + 0.5); float a = 0.0; float hot = 0.0; float add = 0.6; vec3 col = c.rgb;
	float r = length(u);
	if (s == 60.0) { // enemy shield: rim, honeycomb glint, flash when hit
		float an = atan(u.y, u.x); vec2 g = abs(fract(u * 3.0 + vec2(0.0, 0.5 * step(0.5, fract(u.x * 1.5)))) - 0.5);
		a = smoothstep(1.0, 0.94, r) * smoothstep(0.8, 0.96, r) * (0.75 + 0.25 * sin(an * 3.0 + q.y * 3.0));
		a = max(a, step(r, 0.95) * (0.08 + 0.35 * q.w + step(0.42, max(g.x, g.y)) * (0.1 + 0.4 * q.w)) * smoothstep(0.1, 0.9, r + q.w * 0.5));
		hot = q.w * 0.5 + 0.35 * smoothstep(0.93, 0.97, r); a *= c.a; add = 0.5;
	} else if (s == 61.0) { // armour: four riveted corner plates
		vec2 p = abs(u); float cor = step(0.62, min(p.x, p.y)) * step(max(p.x, p.y), 0.98) * step(1.38, p.x + p.y);
		float ins = step(0.68, min(p.x, p.y)) * step(max(p.x, p.y), 0.92) * step(1.5, p.x + p.y); a = cor; col = ins > 0.5 ? c.rgb * (u.y < 0.0 ? 1.0 : 0.7) : vec3(0.08, 0.05, 0.06); add = 0.0;
	} else if (s == 62.0) { // missile lock: four brackets that close and turn
		vec2 p = rot((1.0 - q.w) * 2.4) * u; vec2 ap = abs(p); float m1 = max(ap.x, ap.y); float m2 = min(ap.x, ap.y);
		a = step(m1, 0.96) * step(0.84, m1) * step(0.5, m2); a = max(a, q.w >= 1.0 ? step(abs(ap.x + ap.y - 0.24), 0.05) : 0.0); a *= q.w >= 1.0 ? 0.65 + 0.35 * step(0.0, sin(q.y * 18.0)) : 0.9; add = 0.0; col = c.rgb;
	} else if (s >= 40.0) {
		vec3 o = own(s, u, q.z, q.y, q.w); a = o.x; hot = o.y; col = c.rgb * o.z; add = 0.35;
	} else if (s >= 20.0) {
		vec4 o = foe(s, u, c.rgb, q.y, q.w); col = o.rgb; a = o.a; add = 0.0;
	} else if (s == 0.0) { // capsule bolt, x = forward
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
	vec3 more = vec3(0.0);
	if (up > 0.0) {
		a *= step(max(abs(u.x), abs(u.y)), 1.0);
		if (s == 6.0) col = mix(col, vec3(0.75, 0.9, 1.0), up * 0.11 * clamp(1.0 - q.y * 2.0, 0.0, 1.0));          // flames burn whiter instead
		else if (s == 3.0 || s == 5.0) more = marked(up, s, u, q.y, c.rgb);
		else more = grown(up, s, u, q.z, q.y, q.w, c.rgb) * (s == 8.0 ? c.a : 1.0);
	}
	col = mix(col, vec3(1.0), hot);
	if (add > 0.0) col *= 1.25;
	if (a < 0.01 && max(more.r, max(more.g, more.b)) < 0.01) discard;
	ALBEDO = col * a + more; ALPHA = a * (1.0 - add);
}
