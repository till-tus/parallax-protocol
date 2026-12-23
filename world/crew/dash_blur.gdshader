shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;

// The skinned mesh itself masks this pass. The arena, HUD and first-person
// viewport never receive a blur pass. Limit the shutter at close range.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 shutter;
uniform float strength;

void fragment() {
	vec4 p = PROJECTION_MATRIX * vec4(VERTEX, 1.);
	vec4 q = p + PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * shutter, 0.);
	vec2 offset = .5 * (q.xy / max(.05, q.w) - p.xy / max(.05, p.w));
	offset *= min(1., .016 * VIEWPORT_SIZE.y / max(1., length(offset * VIEWPORT_SIZE)));
	vec3 smear = vec3(0.);
	for (int i = -3; i <= 3; i++) {
		smear += textureLod(scene, SCREEN_UV + offset * (float(i) / 6.), 0.).rgb;
	}
	ALBEDO = smear / 7.;
	ALPHA = .67 * strength * smoothstep(.72, 1.65, -VERTEX.z);
}
