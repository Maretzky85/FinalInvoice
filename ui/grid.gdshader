shader_type canvas_item;
// Tron floor + retro sun + stars, drawn on one full-screen rectangle.
uniform vec4 line : source_color = vec4(0.16, 0.9, 1.0, 1.0);
uniform vec4 sky_top : source_color = vec4(0.03, 0.02, 0.07, 1.0);
uniform vec4 sky_low : source_color = vec4(0.25, 0.06, 0.30, 1.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.3, 0.5, 1.0);
uniform float horizon = 0.56;
uniform float speed = 0.6;
uniform float sun = 0.0;        // radius in heights
uniform vec2 sun_pos = vec2(0.5, 0.45);
uniform vec2 px = vec2(1920.0, 1080.0);

float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

void fragment() {
	vec2 p = UV * px;
	float hy = horizon * px.y;
	vec3 c;
	if (p.y < hy) {
		float u = p.y / hy;
		c = mix(sky_top.rgb, sky_low.rgb, u * u);
		vec2 cell = floor(p / 46.0);
		float r = h21(cell);
		vec2 sp = (cell + 0.2 + 0.6 * vec2(h21(cell + 3.0), h21(cell + 7.0))) * 46.0;
		if (r > 0.72) c += vec3(0.8, 0.9, 1.0) * smoothstep(2.4, 0.6, distance(p, sp)) * (0.5 + 0.5 * sin(TIME * 2.0 + r * 60.0)) * (1.0 - u * 0.7);
		if (sun > 0.0) {
			vec2 d = (p - sun_pos * px) / px.y;
			float rr = length(d);
			float slit = step(0.0, sin((d.y * 60.0) - TIME * 0.8) + 1.0 - smoothstep(-0.2, 1.0, d.y / sun) * 2.3);
			vec3 sc = mix(vec3(1.0, 0.85, 0.35), sun_col.rgb, clamp(d.y / sun * 0.6 + 0.5, 0.0, 1.0));
			c = mix(c, sc, smoothstep(sun + 0.0015, sun - 0.0015, rr) * slit);
			c += sun_col.rgb * 0.35 * exp(-max(rr - sun, 0.0) * 9.0) * (1.0 - step(rr, sun));
		}
		// halftone haze over the horizon
		vec2 g = mod(p + vec2(0.0, 0.0), 14.0) - 7.0;
		float hz = smoothstep(0.62, 1.0, u);
		c += line.rgb * 0.22 * smoothstep(hz * 7.0 + 0.7, hz * 7.0 - 0.7, length(g)) * hz;
	} else {
		float y = (p.y - hy) / (px.y - hy);
		float z = 1.0 / max(y, 0.004);
		vec2 g = vec2((p.x - px.x * 0.5) / px.y * z * 2.6, z * 1.7 + TIME * speed);
		vec2 w = fwidth(vec2(g.x, z * 1.7));
		vec2 a = abs(fract(g - 0.5) - 0.5);
		vec2 l = smoothstep(w * 1.6 + 0.012, vec2(0.0), a);
		vec2 gl = exp(-a * 9.0) * 0.16;
		float fade = smoothstep(0.0, 0.25, y);
		c = mix(sky_low.rgb * 0.8, sky_top.rgb * 0.9, smoothstep(0.0, 0.5, y));
		c += line.rgb * (max(l.x, l.y) * 0.75 + gl.x + gl.y) * fade;
	}
	c += line.rgb * 0.55 * exp(-abs(p.y - hy) / 9.0);
	COLOR = vec4(c, 1.0);
}
