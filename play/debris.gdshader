shader_type spatial;
render_mode skip_vertex_transform, shadows_disabled, cull_disabled;
uniform float now = 0.0;
varying flat vec3 vc;
void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz; vec3 sz = MODEL_MATRIX[1].xyz; vec3 tm = MODEL_MATRIX[2].xyz;
	float age = now - tm.x; float u = age / max(tm.y, 0.001);
	float s = (u < 0.0 || u >= 1.0) ? 0.0 : 1.0 - u * u;
	float a = age * sz.z + INSTANCE_CUSTOM.y * 6.283;
	vec3 ax = normalize(vec3(INSTANCE_CUSTOM.y - 0.5, INSTANCE_CUSTOM.z - 0.5, INSTANCE_CUSTOM.w - 0.5) + 0.001);
	vec3 q = VERTEX * vec3(sz.x, sz.y * 0.4, sz.y);
	q = q * cos(a) + cross(ax, q) * sin(a) + ax * dot(ax, q) * (1.0 - cos(a));
	vec3 n = NORMAL * cos(a) + cross(ax, NORMAL) * sin(a) + ax * dot(ax, NORMAL) * (1.0 - cos(a));
	vec3 p = MODEL_MATRIX[3].xyz + vel * age * (1.0 - 0.3 * clamp(u, 0.0, 1.0)) + vec3(0.0, -0.5 * tm.z * age * age, 0.0) + q * s;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vc = COLOR.rgb;
	UV = vec2(u, 0.0);
}
void fragment() { ALBEDO = vc; ROUGHNESS = 1.0; EMISSION = vec3(1.0, 0.35, 0.05) * max(0.0, 0.7 - UV.x * 1.6); }
