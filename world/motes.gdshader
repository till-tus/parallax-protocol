shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
#include "res://world/temperatures.gdshaderinc"
uniform float time=0.;
uniform int sector=0;
uniform float strength=1.;
uniform vec3 tint : source_color;
varying vec3 glow;
varying float fade;
varying float angle;
varying float beam;
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	vec3 p=MODEL_MATRIX[3].xyz;
	float seed=r.y*6.28318;
	float speed=.17+r.z*.53;
	float t=time*speed+seed;
	p.xz+=vec2(sin(t),cos(t*.69+seed))*.67;
	float y=mod(p.y+time*(.17+.43*r.z),10.);
	float spot=0.28+.72*(1.0-smoothstep(0.,2.83,abs(p.x+p.y-5.62)));
	glow=mix(vec3(1.,.823,.459),tint,r.y)*1.46;
	angle=seed+.67*t;
	beam=0.;
	if (sector==2 && circuits>0){
		float field=temperature(p.xz);
		bool hot=field>0.;
		y=mod(p.y+(hot ? 1.335:-.615)*time*speed,10.);
		glow=hot ? vec3(2.,.641,.18):vec3(.68,1.35,1.77);
		spot=.37+.63*smoothstep(.15,5.75,abs(field));
		beam=hot ? .83:0.;
	}else if (sector==5 || sector==3){
		float rot=time*(.67+r.w*.5)/max(length(p.xz),2.);
		p.xz=mat2(vec2(cos(rot),sin(rot)),vec2(-sin(rot),cos(rot)))*p.xz;
		y=p.y+0.38*sin(t*1.3);
		spot=.73;
	}else if (sector==1){
		beam=.74;
		glow=tint*2.3;
		spot*=1.33;
	}else if (sector==4){
		y=p.y+sin(t*.71+p.x)*.69;
	}
	p.y=y;
	vec3 eye=(VIEW_MATRIX*vec4(p,1.)).xyz;
	float d=length(eye);
	float twinkle=.5+.5*cos(t*4.3);
	fade=spot*strength*(.36+.64*twinkle)*smoothstep(1.37,4.24,d)*(1.-smoothstep(20.,34.,d));
	fade*=smoothstep(.0,1.61,y)*(1.-smoothstep(8.97,10.1,y));
	float size=(.081+pow(r.x,4.)*.296)*(.55+.45*twinkle)*clamp(d*.295,.65,1.5);
	eye.xy+=VERTEX.xy*size*vec2(1.-.56*beam,1.+.42*beam);
	POSITION=PROJECTION_MATRIX*vec4(eye,1.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	p=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*p;
	float z=min(abs(p.x),abs(p.y));
	float star=exp(-19.*z)*(1.-smoothstep(0.,.892,d));
	float a=.91*exp(-19.*d*d)+.35*star*(1.-beam)+.134*exp(-2.87*d*d);
	ALBEDO=glow;
	ALPHA=a*fade;
}
