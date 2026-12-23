shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float gap = 0.0;
uniform float remaining = 1.0;
uniform float gain = 1.0;
uniform bool gravity = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float height = local.y + 5.8;
	float angle = atan(local.x, local.z);
	float near_fade = smoothstep(0.18, 1.25, -VERTEX.z);
	float foot = 1.0 - smoothstep(0.045, 0.12, abs(height - 0.29));
	float bars = 1.0 - smoothstep(0.026, 0.075, abs(sin(angle * 16.0)));
	float glint = 0.0;
	float opacity = 0.0;
	vec3 hue = vec3(1.0, 0.065, 0.034);
	if (gap > 0.0) {
		// The signed angle to the nearest opening uses the same local +Z axis
		// and half-angle as the collision test, on both sides of the cylinder.
		float margin = acos(clamp(abs(cos(angle)), 0.0, 1.0)) - gap;
		float edge = 1.0 - smoothstep(0.012, 0.035, abs(margin));
		if (margin < 0.0) {
			hue = vec3(0.025, 1.0, 0.43);
			opacity = 0.92 * max(edge, foot);
			glint = foot;
		} else {
			float stripe = abs(fract(4.0 * angle / PI + 0.62 * height) - 0.5);
			glint = max(foot, max(edge, 0.46 * bars));
			opacity = 0.068 + 0.67 * glint + 0.12 * (1.0 - smoothstep(0.04, 0.09, stripe));
		}
	} else {
		hue = gravity ? vec3(0.53, 0.15, 1.0) : vec3(1.0, 0.34, 0.025);
		float front = 1.0 - smoothstep(0.014, 0.082, abs(height - remaining * 10.6));
		float chevron = abs(fract(0.58 * height + 0.45 * abs(sin(angle * 8.0)) - 2.0 * remaining) - 0.5);
		glint = max(foot, max(front, 0.5 * bars));
		opacity = 0.04 + 0.61 * glint + 0.17 * (1.0 - smoothstep(0.018, 0.065, chevron));
		if (!gravity) { opacity *= 0.63; }
	}
	ALBEDO = hue * (1.0 + 0.63 * glint);
	ALPHA = clamp(opacity, 0.0, 0.94) * gain * near_fade;
}
