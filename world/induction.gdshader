shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Each quadrant is an independent, readable copy of the experiment charge.
uniform vec3 tint:source_color=vec3(.46,.93,1.);
uniform float radius=1.;
uniform float power=1.;
uniform float charge=1.;
uniform float phase=0.;
uniform float surge=0.;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 uv=p.xz/radius;
	float r=length(uv);
	float v=atan(uv.x,uv.y)/6.2831853;
	float a=fract(4.*v+.5);
	float b=abs(fract(a*12.)-.5);
	float aa=clamp(fwidth(r),.001,.086);
	float tick=1.-smoothstep(.259,.426+aa,b);
	float base=1.-smoothstep(.071,.077+aa,abs(r-.869));
	float fraction=1.-smoothstep(charge,charge+.016,a);
	if(charge>.996)fraction=1.;
	float slits=tick*base;
	float glint=exp(-abs(r-.638)*49.)+.63*exp(-abs(r-.312)*52.);
	float helix=exp(-abs(fract(v*3.+r*.757+phase)-.5)*22.)*smoothstep(.13,.25,r)*(1.-smoothstep(.36,.753,r));
	float centre=1.-smoothstep(.13,.21,r);
	vec3 steel=vec3(.021,.036,.087)+tint*.044;
	ALBEDO=mix(steel,vec3(.127,.142,.19),slits);
	METALLIC=.398;
	SPECULAR=.285;
	ROUGHNESS=.309;
	EMISSION=tint*(slits*fraction*1.287+(.384*glint+.413*helix+.628*centre+.02)*power+surge*(.57*base+.881*glint));
}
