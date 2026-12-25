shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.055;
void vertex() {
	VERTEX += normalize(vec3(UV, UV2.x)) * width;
}
void fragment() {
	ALBEDO = vec3(0.012, 0.01, 0.025);
}
