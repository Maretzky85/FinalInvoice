shader_type spatial;
render_mode specular_disabled;
// The flat comic shading of toon.gdshader, with the hull colours replaced by a paint job. Dark gaps stay.
uniform vec3 main_col : source_color = vec3(1.0);
uniform vec3 second_col : source_color = vec3(0.0);
uniform int pattern = 0;      // 0 plain, 1 centre stripe, 2 band across, 3 tiger, 4 camouflage, 5 two side stripes, 6 flames from the nose
varying vec3 p;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5); }
float n(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = VERTEX; }
void fragment() {
	float lum = max(COLOR.r, max(COLOR.g, COLOR.b));
	float s = 0.0;
	if (pattern == 1) s = step(abs(p.x), 0.17);
	else if (pattern == 2) s = step(abs(p.z + p.x * sign(p.x) * 0.5 - 0.5), 0.2);
	else if (pattern == 3) s = step(0.5, fract(p.z * 1.5 + abs(p.x) * 0.7 + 0.25 * n(p.xz * 3.0)));
	else if (pattern == 4) s = step(0.52, n(p.xz * 2.4 + 5.0));
	else if (pattern == 5) s = step(abs(abs(p.x) - 0.42), 0.1);
	else if (pattern == 6) s = step(p.z + 0.35 * sin(abs(p.x) * 9.0) + 0.5 * n(p.xz * 4.0), 0.1);
	vec3 paint = mix(main_col, second_col, s) * clamp(0.12 + lum * 1.55, 0.0, 1.15);
	vec3 c = mix(COLOR.rgb, paint, 0.93 * smoothstep(0.08, 0.16, lum));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * 0.35;
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float b = 0.25 * smoothstep(-0.35, -0.3, d) + 0.35 * smoothstep(0.1, 0.15, d) + 0.4 * smoothstep(0.55, 0.6, d);
	DIFFUSE_LIGHT += b * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
