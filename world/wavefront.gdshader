shader_type spatial;
render_mode unshaded, cull_back, blend_add, shadows_disabled, depth_draw_never;
uniform vec3 tint : source_color=vec3(.11,.76,1.);
uniform float age=0.;
uniform float gain=1.;
uniform bool shell=false;
varying vec3 u;
varying vec3 eye;
void vertex(){
	u=VERTEX;
	eye=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float t=age;
	float near_fade=smoothstep(.57,2.1,-eye.z);
	float fade=(1.-smoothstep(.42,.996,t))*gain*near_fade;
	vec3 dir=normalize(u+vec3(.0,.0001,.0));
	float streak=cos(17.2*dir.y+6.6*dir.z+17.8*dir.x+t*6.8);
	float ridge=abs(sin(29.3*dir.y-17.8*dir.x+dir.z*11.37-t*3.1));
	if(shell){
		// The shock front is a thin shell. A ray through its centre sees
		// essentially no glow. The tangent line catches a split, white rim.
		float view_cos=clamp(dot(normalize(NORMAL),VIEW),0.,1.);
		float edge=pow(1.-view_cos,4.3);
		float second=exp(-abs(view_cos-.362-.043*streak)*42.);
		float contour=exp(-abs(view_cos-.154)*73.);
		float gap=.24+.76*smoothstep(-.731,.312,streak+.45*ridge);
		float vapor=edge*.631+second*.173+contour*.689;
		ALBEDO=mix(tint*1.72,vec3(1.75,1.56,1.412),contour*.747);
		ALPHA=vapor*gap*fade*.78;
	}else{
		float light=.27+.61*pow(max(0.,dot(normalize(NORMAL),VIEW)),1.44);
		ALBEDO=mix(tint*2.186,vec3(1.741,1.692,1.653),light*.49);
		ALPHA=fade*light*(.63+.37*ridge);
	}
}
