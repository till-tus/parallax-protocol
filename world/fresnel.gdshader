shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://world/spectrum.gdshaderinc"

// The lens is a shallow solid of revolution. The grooves in the coating
// diffract the reflection of the sun independently of the observer's roll.
uniform float phase=0.;
uniform float reaction=0.;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float facing=abs(dot(VIEW,n));
	vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
	float edge=pow(1.-facing,2.);
	float rad=length(local.xz);
	float aa=clamp(fwidth(rad)*2.,.001,.3);
	float d=abs(fract(rad*11.7)-.5);
	float ridge=(1.-smoothstep(.012,.036+aa*11.,d))*min(1.,.017/aa);
	float rings=exp(-92.*abs(rad-.954))+exp(-124.*abs(rad-.732));
	float sun=clamp(dot(r,normalize(vec3(-.74,-1.,-.51))),0.,1.);
	float shear=.63*rad+.52*r.x-.37*r.z+.026*sin(phase*.9);
	vec3 spectral=spectral_colour(1.47*sin(shear*4.85+.9));
	float band=exp(-abs(shear-.466)*6.37);
	vec3 pearl=mix(vec3(.186,.43,.964),vec3(.69,.961,1.3),smoothstep(.64,1.,rad));
	ALBEDO=pearl*(.34+.87*edge+ridge*.58)+vec3(.75,.961,1.28)*rings;
	ALBEDO+=spectral*(.41+1.47*band+.66*edge+reaction*.49);
	ALBEDO+=vec3(1.,.86,.68)*(2.*pow(sun,28.)+4.*pow(sun,241.));
	ALPHA=clamp(.19+.317*edge+.158*ridge+.25*band+.22*rings+.16*reaction,.18,.89);
}
