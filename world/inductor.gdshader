shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never;

// Each arc is a swept cable with a fixed pair of terminal vertices. Small
// discharges branch inside the main arc and reconnect at the far electrode.
uniform float phase=0.;
uniform float reaction=0.;
uniform float subdued=0.;
uniform vec3 corona : source_color=vec3(.38,.72,1.);
varying float branch;
varying float path;
float hash(float n){return fract(sin(n*13.837+5.293)*18755.29);}
float shift(float t,float s){
	float v=phase*5.+s;
	float f=fract(v);
	f=f*f*(3.-2.*f);
	float id=floor(v);
	return mix(hash(t*13.37+id),hash(t*13.37+id+1.),f)-.5;
}
void vertex(){
	path=UV.x;
	branch=UV.y;
	float t=UV.x;
	float seed=dot(MODEL_MATRIX[3].xz,vec2(.17,.57))+UV.y;
	float swing=sin(3.14159265*t);
	vec2 noise=vec2(shift(t,seed),shift(t,seed+7.82));
	vec2 curl=vec2(sin(t*16.17+phase*3.+seed),sin(t*12.18-phase*2.7+seed));
	float spread=.267+.211*branch;
	VERTEX.yz+=swing*(vec2(.376,.15)+curl*spread+noise*(.266+reaction*.15));
}
void fragment(){
	float edge=abs(dot(normalize(NORMAL),VIEW));
	float terminal=pow(abs(2.*path-1.),3.);
	float wave=sin(path*21.-phase*7.);
	float t=pow(edge,4.)*(.92-.42*branch);
	vec3 color=mix(corona,vec3(.72,.925,1.42),t);
	ALBEDO=color*(2.14+.93*reaction+.61*wave+.82*terminal);
	ALPHA=(.4+.46*t-.167*branch)*(1.-.41*subdued);
}
