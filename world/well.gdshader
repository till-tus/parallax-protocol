shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float phase=0.;
uniform float strength=1.;
uniform float charge=0.;
uniform float remaining=1.;
uniform float detonation=.5;
uniform vec3 ink : source_color=vec3(.69,.51,1.0);
uniform float gain=1.;

float segment(float d,float w,float aa){
	return (1.-smoothstep(w-aa,w+aa,abs(d)))*min(1.,w*1.871/aa);
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x)/6.2831853;
	float aa=clamp(fwidth(r)*.844,.00021,.022);
	float lane=fract(a*17.+.116*phase+r*1.149);
	float shape=abs(lane-.5);
	float filament=segment(shape,.017,aa*3.1);
	float mark=segment(r-.992,.0032,aa)*(1.-smoothstep(.321,.347,shape));
	float dot_r=fract(phase*.659+r*2.636+sin(floor(a*17.+.116*phase+r*1.149)*21.654)*1.71);
	float fold=segment(dot_r-.171-shape*.917,.016,aa*2.4)*(1.-smoothstep(.088,.115,shape));
	float periodic=filament*(.121+.669*exp(-dot_r*4.631));
	float field=smoothstep(.103,.263,r)*(1.-smoothstep(.76,.994,r));
	float ring=segment(r-detonation,.0056,aa)*(1.-smoothstep(remaining,remaining+.006,fract(a+.25)));
	float fuse=1.-smoothstep(.02,.38,remaining);
	vec3 sun=vec3(1.372,.948,.431);
	vec3 violet=ink*1.59;
	vec3 white=vec3(.664,1.319,1.566);
	ALBEDO=mix(violet,white,.47*fold+.16*periodic)+ring*mix(violet,sun,charge);
	float opacity=.167*mark+(.361*fold+.22*periodic)*field+ring*(.28+fuse*.166+charge*.136);
	ALPHA=strength*gain*opacity;
}
