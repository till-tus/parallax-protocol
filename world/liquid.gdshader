shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float phase=-1.;
uniform float flow=1.0;
uniform float amplitude=0.12;
uniform float charge=1.;
uniform vec3 ink : source_color=vec3(.025,.055,.11);
uniform vec3 accent : source_color=vec3(.19,.5,1.0);
varying float height;
varying vec3 surface;
void vertex(){
	vec3 p=normalize(VERTEX);
	float t=(phase<0.?TIME:phase)*flow;
	vec3 arg=p*vec3(14.,12.,20.)+vec3(t,-1.7*t,t);
	vec3 a=sin(arg);
	float w=a.x*a.y*a.z;
	height=max(0.,w);
	// The derivative of the same travelling wave that moves the surface
	// bends the reflected skylight at the tip of each ferrofluid spike.
	float amp=amplitude*mix(.44,1.,charge);
	vec3 slope=cos(arg)*a.yzx*a.zxy*vec3(14.,12.,20.)*(2.*height*amp);
	slope.y+=cos(7.*p.y+t*2.)*.154;
	VERTEX+=NORMAL*(height*height*amp+sin(7.*p.y+t*2.)*.022);
	NORMAL=normalize(NORMAL-(slope-dot(slope,p)*p)*.72);
	surface=p;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float grazing=1.-clamp(dot(n,VIEW),0.,1.);
	float rim=grazing*grazing;
	vec3 ray=reflect(-VIEW,n);
	float v=ray.y+.168*ray.x;
	float light=exp(-abs(v-.482)*28.)+.35*exp(-abs(v-.662)*74.);
	float oil=.34*surface.y+.36*surface.x+.37*grazing+.32*height;
	vec3 tint=.5+.5*cos(vec3(.4,2.4,4.7)+18.37*oil);
	vec3 pigment=mix(accent,vec3(.413,.178,.735),tint.g*.693);
	ALBEDO=ink+pigment*(.04+height*height*.399);
	ROUGHNESS=.165+.075*tint.b;
	METALLIC=.832;
	SPECULAR=.51;
	CLEARCOAT=.534;
	CLEARCOAT_ROUGHNESS=.216;
	vec3 fusion=vec3(.78,1.,1.29)*light+.113*tint*rim;
	fusion+=accent*(.483*rim+.132*height);
	EMISSION=fusion*mix(.381,1.,charge);
}
