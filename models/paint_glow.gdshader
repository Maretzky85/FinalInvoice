shader_type spatial;
render_mode unshaded, shadows_disabled;
// Neon lines in the colour of the paint job.
uniform vec3 tint : source_color = vec3(1.0);
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint * max(COLOR.r, max(COLOR.g, COLOR.b)) * 1.5 + vec3(0.35) * f * f;
}
