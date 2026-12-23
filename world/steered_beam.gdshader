shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;
uniform float gain = 1.0;

void fragment() {
	// The shooter initially looks straight down the beam at eye height.
	// Fade the near section so it cannot wash out the sight or the target.
	float fade = smoothstep(1.5, 4.0, length(VERTEX));
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float core = pow(face, 8.0);
	ALBEDO = mix(vec3(0.13, 1.62, 2.4), vec3(1.6, 2.4, 2.8), core);
	ALPHA = (0.25 + 0.69 * core) * fade * gain;
}
