shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color=vec3(.45,.87,1.);
uniform float phase=0.;
uniform float reaction=0.;
uniform float subdued=0.;
varying vec3 v;
varying float seed;

float hash(vec2 p){
	vec3 z=fract(p.xyx*vec3(.193,.107,.116));
	z+=dot(z,z.yzx+12.839);
	return fract((z.x+z.y)*z.z);
}
float noise2(vec2 uv){
	vec2 i=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	v=VERTEX;
	seed=dot(MODEL_MATRIX[3].xz,vec2(.268,-.723));
	VERTEX.xz+=.144*v.y*vec2(sin(phase*1.72+v.y*7.+seed),cos(phase*1.31+v.y*4.+seed));
	VERTEX.xz*=1.+.27*reaction;
}
void fragment(){
	float h=v.y;
	vec2 p=vec2(.64*v.x+.77*v.z+seed,1.68*h-phase*.449);
	float billow=noise2(p*3.1+v.xz*.7);
	float tufts=noise2(p*7.6+billow+phase*.18);
	float nebula=noise2(p*13.7+tufts);
	float texture_val=.49*billow+.34*tufts+.17*nebula;
	float facing=smoothstep(.02,.84,abs(dot(normalize(NORMAL),VIEW)));
	float jet=(1.-smoothstep(.019,.375,h))*(.493+.452*abs(sin(v.x*12.+v.z*17.+texture_val)));
	float roll=(1.-smoothstep(.111,1.,h))*smoothstep(.127,.754,texture_val);
	ALBEDO=mix(tint,vec3(.973,1.129,1.37),texture_val*.54)*(.914+.754*jet+.33*reaction);
	ALPHA=clamp((.59*roll+.61*jet)*facing*(1.-subdued*.21),0.,.78);
}
