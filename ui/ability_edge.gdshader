shader_type canvas_item;
render_mode unshaded;

uniform vec4 tint : source_color;
uniform int pilot;
uniform float phase;
uniform float strength;
uniform float opening;
uniform float ending;

float line_at(float distance_to_line, float width) {
	return 1.0 - smoothstep(0.0, width, abs(distance_to_line));
}

void fragment() {
	// In units of a 900-high frame, independent of HUD scale and aspect.
	vec2 edge = (0.5 - abs(SCREEN_UV - 0.5)) * (SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE) * 900.0;
	float depth = min(edge.x, edge.y);
	if (depth > 88.0) {
		discard;
	}
	// Bend both contours through the corners without a diagonal seam.
	float corner = max(0.0, 1.0 - abs(edge.x - edge.y) / 66.0);
	float d = depth - 16.5 * corner * corner;
	float x = edge.x + edge.y;
	float t = phase;
	float rim = 6.0 + 5.0 * opening;
	float detail = 0.0;
	vec3 accent = mix(tint.rgb, vec3(1.0), 0.62);
	if (pilot == 0) {
		// Dilation: a sliding clock scale with longer quarter marks.
		float tick = x / 23.0 - t * 0.65;
		float major = line_at(fract(tick * 0.25 + 0.5) - 0.5, 0.08);
		detail = line_at(fract(tick + 0.5) - 0.5, 0.065)
			* smoothstep(rim, rim + 2.0, d) * (1.0 - smoothstep(12.0, 15.0 + 7.0 * major, d));
	} else if (pilot == 1) {
		// Fusion: rolling tongues of heat.
		float flame = sin(x * 0.054 - 5.0 * t) + 0.6 * sin(x * 0.123 + 3.0 * t);
		rim += 3.0 + 3.1 * flame;
		detail = line_at(d - rim * 1.8, 3.4) * max(0.0, flame);
	} else if (pilot == 2) {
		// Mirror: interlocking bevels on a blue shield.
		float facet = abs(fract(x / 92.0) - 0.5);
		rim += min(5.0, facet * 25.0);
		detail = line_at(d - rim - 5.0, 1.8) * smoothstep(0.08, 0.22, facet);
	} else if (pilot == 3) {
		// Gravity: concentric arcs folding inward.
		float lens = sin(x * 0.021 - t * 1.8);
		rim += 4.0 * lens;
		detail = line_at(d - 16.0 - 8.0 * lens, 2.0) * (0.6 + 0.4 * lens);
	} else if (pilot == 4) {
		// Freeze: overlapping crystal facets.
		float ice = abs(fract(x / 57.0) - 0.5);
		float shard = max(0.0, 1.0 - 4.5 * ice);
		rim += shard * (10.0 + 6.0 * sin(x * 0.031));
		detail = line_at(d + ice * 30.0 - 19.0, 2.1);
	} else if (pilot == 5) {
		// Relay: paired traces with travelling contacts.
		float circuit = fract(x / 134.0);
		rim += 6.0 * smoothstep(0.19, 0.25, circuit) * (1.0 - smoothstep(0.71, 0.77, circuit));
		detail = line_at(d - rim - 5.0, 1.6) * (0.38 + line_at(fract(circuit - t * 0.72) - 0.5, 0.13));
	} else if (pilot == 6) {
		// Phase return: standing acoustic waves.
		float wave = sin(x * 0.102 - t * 4.5) * sin(x * 0.023 + t);
		rim += 5.0 + wave * 7.0;
		detail = line_at(d - 11.0 + wave * 7.0, 2.1);
	} else {
		// Double exposure: an offset cyan image of the amber rim.
		rim += 2.0 * sin(x * 0.044 - t * 2.0);
		accent = vec3(0.43, 0.96, 1.0);
		detail = line_at(d - 15.0 - 2.0 * sin(x * 0.044 - t * 2.0 + 1.3), 3.2);
	}
	float core = line_at(d - rim, 2.2);
	float glow = 1.0 - smoothstep(0.0, 78.0 + 10.0 * opening, depth);
	float light = 0.32 * glow * glow + 0.28 * line_at(d - rim, 11.0);
	light += 0.35 * core + 0.45 * detail;
	vec3 color = mix(tint.rgb, accent, clamp(0.49 * core + detail + ending * 0.28, 0.0, 1.0));
	COLOR = vec4(color, min(light, 0.94) * strength);
}
