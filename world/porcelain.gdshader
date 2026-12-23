shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Soft bounced light from the instrument deck, with an enamel clear coat
// and very small-scale surface variation. Uses metres and world coordinates
// so panel grain is continuous across the instanced cladding.
#include "res://world/windows.gdshaderinc"
#include "res://world/temperatures.gdshaderinc"
uniform vec3 tint : source_color=vec3(1.,.92,.8);
uniform vec3 indirect : source_color=vec3(.73,.85,1.);
uniform float aperture=1.;
uniform vec4 section=vec4(1.,12.8,12.4,8.23);
uniform float weather=0.;
uniform float wear=.48;
varying vec3 world_p;
varying vec3 normal_world;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=MODEL_NORMAL_MATRIX*NORMAL;
}
float hash(vec2 p){
	vec3 p3=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec3 p=world_p;
	vec3 normal=normalize(normal_world);
	vec2 uv=vec2(dot(p,vec3(1.,.08,.22)),dot(p,vec3(.075,1.,1.)));
	float freckle=hash(floor(uv*93.3));
	float flake=noise2(uv*16.5);
	float wave=noise2(uv*.651);
	float scratch=smoothstep(.86,.95,noise2(uv*vec2(1.33,105.3)+wave))*(1.-smoothstep(.01,.08,length(fwidth(uv))));
	float blotch=.027*wave+.012*flake+.018*(freckle-.5)+.07*scratch;
	float wall=max(abs(p.x),abs(p.z));
	vec3 r=reflect(-VIEW,normalize(NORMAL));
	float fres=pow(max(0.,1.-abs(dot(NORMAL,VIEW))),3.7);
	float ao=smoothstep(.16,2.1,p.y);
	float kick=pow(max(0.,normal.y),2.);
	vec3 bounced=mix(indirect,vec3(1.08,1.02,.92),.439+.51*ao);
	vec3 col=tint*(1.+blotch*wear)*mix(bounced,vec3(1.1,1.04,.99),kick*.58);
	float left=1.-smoothstep(-15.,12.,p.x/section.x);
	// A displaced, broken patch of window light on the walls.
	vec3 source=p+vec3(-.748,1.,-.506)*(section.z-p.y);
	float gable=abs(length(source.xz)-section.y*.851)/section.x;
	float gap=abs(fract(atan(source.x,source.z)*2.86479+.5)-.5);
	float slit=(1.-smoothstep(2.1,3.8,gable))*smoothstep(.037,.158,gap);
	float warm=aperture*(slit*(.182+smoothstep(section.w-2.2,section.w+1.6,p.y)*.327)+.104*left);
	float exposed=clamp(dot(normal,normalize(-LIGHT_PATH))*.864+.489,.0,1.);
	float beam=side_light(p,section);
	float ray=upper_light(p,section);
	float sunward=exposed*aperture;
	col*=.944+.106*sunward*(ray+beam);
	vec3 reflection=vec3(1.,.632,.293)*(warm*.727+(.413*ray+.814*beam)*sunward);
	reflection+=indirect*.048*(1.-ao);
	float arch=pow(1.-clamp(abs(r.y-.51)*2.5,0.,1.),4.);
	reflection+=vec3(.91,.957,1.)*arch*.037;
	reflection+=indirect*fres*.283;
	float bevel=smoothstep(.56,.989,1.-abs(dot(normalize(NORMAL),VIEW)));
	reflection+=bevel*vec3(.168,.163,.148)*exposed;
	float ruler=smoothstep(.058,.17,abs(fract((source.z+source.x*.04)*.233/section.x+.5)-.5));
	reflection+=vec3(.94,.528,.294)*aperture*.179*left*ruler*pow(clamp(p.y*.135,0.,1.),1.6);
	float abutment=smoothstep(14.32,17.,min(abs(p.x),abs(p.z))/section.x);
	float edgeOcclusion=max(smoothstep(15.,17.05,wall/section.x),1.-smoothstep(.04,.57,p.y));
	float depth=(1.-smoothstep(1.03,4.76,p.y))*edgeOcclusion;
	col*=(1.-edgeOcclusion*.097-.17*abutment-.128*depth);
	reflection+=indirect*.052*depth;
	reflection*=1.-.36*abutment;
	if (abs(weather)>.01){
		float field=temperature(p.xz);
		float heat=smoothstep(-1.59,6.21,field)*weather;
		float ice=smoothstep(.89,6.19,-field)*weather;
		col=mix(col,col*vec3(1.18,.74,.57),heat);
		col=mix(col,col*vec3(.65,.94,1.23),ice);
		float frost=noise2(uv*3.1+noise2(uv*3.93)*1.61);
		reflection+=vec3(.15,.43,.72)*smoothstep(.61,.95,frost)*ice;
	}
	ALBEDO=col;
	ROUGHNESS=.294+.113*flake+.024*freckle;
	METALLIC=.147;
	SPECULAR=.327;
	CLEARCOAT=.148;
	CLEARCOAT_ROUGHNESS=.456;
	EMISSION=reflection;
}
