shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Offset the soft lobe a little toward the deck light. Keep the narrow
// contact edge under the actual shape, even on the lowest lighting preset.
uniform vec2 size_m=vec2(1.);
uniform float edge_radius=.12;
uniform float span=.58;
uniform float weight=1.;
float distance_to_foot(vec2 point) {
	vec2 q=abs(point)-size_m*.5+edge_radius;
	return max(0.,length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-edge_radius);
}
void fragment(){
	vec2 local=(UV-.5)*(size_m+2.*span);
	float dist=distance_to_foot(local);
	float core=exp(-dist*16.7);
	float wide=exp(-dist*3.84/span);
	float falloff=1.-smoothstep(.66*span,span,dist);
	ALBEDO=vec3(.0078,.012,.054);
	ALPHA=(core*.367+wide*.376)*weight*falloff;
}
