shader_type spatial;
render_mode unshaded, cull_back;
// A section of a lamellar ice crystal. Refraction is internal, so fast
// hostile shots behind an opaque facet never leak through to the player.
uniform float charge=1.;
varying vec3 local;
varying vec3 plane;
varying flat vec3 eye;
void vertex(){
	local=VERTEX;
	plane=NORMAL;
	eye=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz;
}
float hash(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.103,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float bubbles(vec2 p){
	float seed=hash(floor(p));
	vec2 center=.218+vec2(seed,hash(floor(p)+3.71))*.564;
	float radius=length(fract(p)-center);
	return smoothstep(.736,.838,seed)*(1.-smoothstep(.046,.131,radius));
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float side=clamp(dot(plane,vec3(-.72,.47,.71))*.406+.527,0.,1.);
	float fres=pow(max(0.,1.-abs(dot(n,VIEW))),2.34);
	vec3 r=reflect(-VIEW,n);
	vec3 u=normalize(local-eye);
	vec3 film=local+refract(u,normalize(plane),.716)*.69;
	vec2 layer=vec2(dot(film,vec3(.55,.02,.78)),film.y);
	float height=clamp(local.y*.938+.437,0.,1.);
	// Angular fractures, deep reflections and entrained gas bubbles.
	float flaw=abs(.18+layer.y+.23*abs(layer.x+.36)-.06*abs(layer.x-.31));
	float ridge=abs(.286-layer.y+.212*layer.x+.051*abs(layer.x+.81));
	float boundary=.05+layer.y+.21*layer.x+.13*film.z;
	float veins=exp(-106.*flaw)+.43*exp(-197.*ridge);
	float frost=pow(1.-height,3.)+.44*pow(height,6.);
	float bubbles_here=bubbles(layer*vec2(11.,31.))*min(1.,.025/max(.001,length(fwidth(layer))));
	float strata=.55+.45*cos(8.67*layer.y+.67*film.z+2.67*layer.x);
	float band=exp(-abs(r.x*.312+r.y+.27)*21.);
	vec3 deep=vec3(.017,.051,.172);
	vec3 mid=mix(vec3(.037,.193,.428),vec3(.29,.689,.84),side);
	vec3 bright=vec3(.52,1.27,1.37);
	vec3 col=mix(deep,mid,.29+.57*height+.16*strata);
	col+=vec3(.02,.197,.297)*smoothstep(.0,.017,boundary);
	col+=vec3(.04,.16,.172)*smoothstep(.0,.011,layer.x*.34-layer.y);
	col=mix(col,bright,(.32*side+.47)*frost);
	col+=vec3(.24,.57,.674)*veins+vec3(.394,.795,.825)*bubbles_here;
	vec3 dispersion=.5+.5*cos(vec3(.21,2.4,4.7)+r.x*2.7+film.z*3.1);
	col+=fres*(vec3(.239,.701,.765)+dispersion*.368)+vec3(.17,.31,.388)*band;
	col+=vec3(.11,.34,.45)*max(0.,plane.y);
	ALBEDO=col*mix(.434,1.,charge);
}
