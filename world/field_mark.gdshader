shader_type texture_blit;
render_mode blend_disabled;

// The outer ring shows range. These inner marks show which way the
// field acts, even for players who cannot distinguish the two colours.
void blit() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float a = atan(p.y, p.x);
	float phase = MODULATE.a;
	float value;
	if (MODULATE.r < .5) {
		float direction = MODULATE.g * 2. - 1.;
		float across = abs(fract(a * 12. / TAU + .5) - .5) * r;
		float chevron = direction * r + across * .58;
		float row = abs(fract(chevron * 3. - phase * 2.) - .5);
		float head = 1. - smoothstep(.038, .079, row);
		float wing = 1. - smoothstep(.078, .094, across);
		value = head * wing * .84;
	} else if (MODULATE.g < .5) {
		// Twelve crystal spines with paired, length-graded side branches.
		float ray = (fract(a * 12. / TAU + .5) - .5) * TAU / 12.;
		vec2 local = r * vec2(cos(ray), abs(sin(ray)));
		float spine = 1. - smoothstep(.005, .017, local.y);
		float step_d = abs(fract((local.x - local.y) * 7.) - .5);
		float branches = (1. - smoothstep(.036, .107, step_d)) *
				(1. - smoothstep(.025, .115, local.y + .065 * r));
		value = max(spine, branches) * (.49 + .26 * cos(TAU * (r - phase)));
	} else {
		// Broken heat ripples take the place of the ice as soon as it vents.
		float wave = abs(fract(r * 4. - phase * 3.) - .5);
		float arcs = smoothstep(.18, .38, abs(sin(a * 6. + r * 2.)));
		value = (1. - smoothstep(.029, .104, wave)) * arcs * .76;
	}
	value *= smoothstep(.19, .33, r) * (1. - smoothstep(.81, 1., r));
	COLOR0 = vec4(vec3(value), 1.);
}
