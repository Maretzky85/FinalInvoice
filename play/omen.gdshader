shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// The shadow of something large: the silhouette in "shape", softened.
uniform sampler2D shape : filter_linear, repeat_disable;
void fragment() {
	float a = 0.0;
	for (int x = -2; x <= 2; x++) for (int y = -2; y <= 2; y++) a += texture(shape, UV + vec2(float(x), float(y)) * 0.011).a;
	ALBEDO = vec3(0.01, 0.0, 0.03);
	ALPHA = a / 25.0 * 0.62;
}
