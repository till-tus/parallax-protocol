shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_add, fog_disabled;
varying vec4 hue;
void vertex(){
	vec4 data=INSTANCE_CUSTOM;
	vec3 a=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
	vec3 b=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz+data.xyz,1.)).xyz;
	vec2 dir=normalize((b.xy-a.xy)+vec2(.0001));
	vec2 side=vec2(-dir.y,dir.x);
	vec3 p=mix(a,b,UV.x);
	p.xy+=side*VERTEX.y*data.w*(1.-UV.x*.86);
	hue=COLOR;
	hue.a*=smoothstep(.68,1.55,length(p));
	POSITION=PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
	float a=abs(UV.y-.5)*2.;
	float hot=1.-smoothstep(.0,.236,a);
	float trail=1.-smoothstep(.026,1.0,UV.x);
	ALBEDO=mix(hue.rgb*1.72,vec3(2.,1.406,.91),.37*hot);
	ALPHA=hue.a*trail*(.48*hot+.69*exp(-5.*a*a));
}
