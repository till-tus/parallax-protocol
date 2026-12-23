shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The graticule sits behind the front lens. The iris contracts when the
// operator braces the rail and opens as the bolt recoils.
uniform vec3 ink : source_color=vec3(1.,.51,.44);
uniform float brace=0.;
uniform float bolt=0.;
uniform float boost=0.;
uniform float radius=.0473;
varying vec3 local;
varying vec3 axis;
void vertex(){
	local=VERTEX;
	axis=(MODELVIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
}
float line(float d,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(d));}
void fragment(){
	vec2 at=vec2(local.x,-local.z)/radius;
	float v=clamp(dot(axis,VIEW),0.,1.);
	vec2 p=at+(axis.xy-VIEW.xy)*(.52-brace*.18);
	float r=length(at), l=length(p);
	float a=atan(p.y,p.x+.00001);
	float aa=clamp(fwidth(l),.006,.095);
	float barrel=1.-smoothstep(.72,.958,r);
	float blades=.685+.081*fract(a*1.432395+.5+bolt*.35-brace*.24);
	float iris=smoothstep(blades-aa,blades+aa,l+brace*.137-bolt*.094);
	float highlight=line(l-.751+brace*.137-bolt*.094,.013,aa);
	float b=.502+.213*bolt-.123*brace;
	float crossline=line(min(abs(p.x),abs(p.y)),.011,aa)*smoothstep(.11,.18,l);
	float marks=smoothstep(.72,.884,cos(a*20.))*(1.-smoothstep(.041,.078,abs(l-b)));
	float graticule=max(marks*.66,line(l-b,.014,aa))+(1.-smoothstep(.039,.084,l))+.42*crossline;
	float iris_falloff=1.-.86*iris;
	vec3 reticle=mix(ink,vec3(1.,.84,.22),boost)*(1.02+.45*brace);
	vec3 pupil=mix(vec3(.006,.013,.043),vec3(.04,.19,.3),pow(1.-clamp(l,0.,1.),1.8))*(.72+.28*brace);
	vec3 ring=vec3(.055,.108,.13)*highlight+vec3(.067,.041,.086)*iris*(.7+.3*sin(9.*a+8.*l));
	vec2 sheen=at+vec2(.258,-.19)+axis.xy*.31;
	float window=line(length(sheen)-.67,.054,.107)*smoothstep(.18,.7,at.y-at.x*.21);
	float strip=line(dot(at,vec2(.24,1.))-.34,.053,.08)*smoothstep(-.77,.5,-at.x);
	float edge=line(r-.9,.015,aa);
	ALBEDO=vec3(.012,.024,.044);
	ROUGHNESS=.164;
	METALLIC=.37;
	SPECULAR=.64;
	EMISSION=(pupil+ring+reticle*graticule*iris_falloff)*barrel*v
		+vec3(.37,.76,1.)*(.54*window+.17*strip)+reticle*.21*edge;
}
