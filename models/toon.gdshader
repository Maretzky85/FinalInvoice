shader_type spatial;
render_mode specular_disabled;
// Flat comic shading in three bands. Vertex colours are used as they are.
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * rim * 0.35;
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float b = 0.25 * smoothstep(-0.35, -0.3, d) + 0.35 * smoothstep(0.1, 0.15, d) + 0.4 * smoothstep(0.55, 0.6, d);
	DIFFUSE_LIGHT += b * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
