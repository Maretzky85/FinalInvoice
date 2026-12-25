shader_type spatial;
render_mode unshaded, shadows_disabled;
// Neon: colour with a hot core where the face looks at the camera.
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * 1.7 + vec3(0.35) * f * f;
}
