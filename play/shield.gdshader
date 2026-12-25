shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform float power = 1.0;
uniform vec4 tint : source_color = vec4(0.16, 0.9, 1.0, 1.0);
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	vec2 g = abs(fract(UV * vec2(18.0, 9.0) + vec2(step(1.0, mod(UV.y * 9.0, 2.0)) * 0.5, 0.0)) - 0.5);
	float hexl = step(0.42, max(g.x, g.y));
	ALBEDO = tint.rgb * (f + hexl * 0.35 + 0.1);
	ALPHA = clamp(power, 0.0, 1.0);
}
