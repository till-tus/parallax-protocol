shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
uniform vec3 tint : source_color;
uniform float sweep;
uniform float strength;
uniform bool inner_waves = true;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float ticks = smoothstep(0.18, 0.26, abs(sin(a * 32.0)));
	float border = 1.0 - smoothstep(0.002, 0.009, abs(r - 0.988));
	float bars = (1.0 - smoothstep(0.004, 0.013, abs(r - 0.957))) * ticks;
	float wave = fract(r * 3.0 + sweep * 0.71);
	float trace = inner_waves ? pow(wave, 7.0) * (1.0 - smoothstep(0.75, 0.992, r)) : 0.;
	ALBEDO = tint * 1.62;
	ALPHA = (border * 0.65 + bars * 0.27 + trace * 0.34) * strength;
}
