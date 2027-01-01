shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// Trail3D supplies world-path tangents and signed half widths. Face the
// ribbon toward the camera, with a safe limit for shots coming straight back.
uniform float gain = 1.0;
varying float proximity;

void vertex() {
	vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 tangent = mat3(MODELVIEW_MATRIX) * CUSTOM0.xyz;
	vec3 side = cross(eye, tangent);
	side *= inversesqrt(max(dot(side, side), 0.000001));
	float radius = max(0., -eye.z * .036);
	eye += side * clamp(CUSTOM0.w, -radius, radius) * (1. - .82 * UV.x);
	proximity = smoothstep(.82, 2.4, -eye.z);
	POSITION = PROJECTION_MATRIX * vec4(eye, 1.);
}

void fragment() {
	float across = abs(UV.y * 2. - 1.);
	float core = 1. - smoothstep(.015, .225, across);
	float fringe = 1. - smoothstep(.55, 1., across);
	float edge = 1. - smoothstep(.02, .19, abs(across - .62));
	float fade = 1. - smoothstep(0., 1., UV.x);
	ALBEDO = COLOR.rgb * (1.46 + .32 * edge) + vec3(.51, .65, .71) * core;
	ALPHA = COLOR.a * gain * proximity * fade * (.23 * fringe + .55 * core + .22 * edge);
}
