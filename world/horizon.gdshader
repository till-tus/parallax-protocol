shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float phase=-1.;
uniform float spin = 0.35;
uniform vec3 glow : source_color=vec3(1.0,0.37,0.07);
uniform float lean=-0.19;
uniform float lens_shift=0.;
uniform float flux=1.;
void vertex(){
	vec4 pivot=MODEL_MATRIX[3];
	if(lens_shift>0.){
		vec3 to_lens=INV_VIEW_MATRIX[3].xyz-pivot.xyz;
		pivot.xyz+=to_lens/max(.001,length(to_lens))*lens_shift*length(MODEL_MATRIX[0].xyz);
	}
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),
	vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),
	vec4(INV_VIEW_MATRIX[2].xyz*length(MODEL_MATRIX[2].xyz),0.),pivot);
}
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,73.566)))*12712.133);}
float n(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=(UV-0.5)*2.;
	p=mat2(vec2(cos(lean),sin(lean)),vec2(-sin(lean),cos(lean)))*p;
	float t=(phase<0.?TIME:phase)*spin;
	float rad=length(p);
	float arc=atan(p.y,p.x);
	float mainR=0.346;
	float horizon=1.-smoothstep(mainR-0.008,mainR+0.002,rad);
	float lens=exp(-abs(rad-0.369)*23.);
	float ring=exp(-abs(rad-0.355)*170.);
	float y=p.y+0.042*sin(2.4*p.x+0.41);
	vec2 uv=vec2(p.x,y*4.8);
	float theta=atan(uv.y,uv.x);
	float disc=length(uv);
	float disk=exp(-abs(disc-0.55)*5.5)*smoothstep(0.2,0.5,disc);
	float shade=0.27+0.85*n(vec2(7.*sin(theta+t+disc),disc*72.));
	float beams=(0.4+0.6*n(vec2(7.*cos(arc+t*1.2),rad*89.)));
	float intensity=1.8*disk*shade+1.4*beams*lens+ring*3.1;
	intensity+=0.1*exp(-abs(rad-0.35)*5.)+exp(-abs(y)*36.)*0.91;
	intensity*=1.08+0.41*p.x;
	float asymmetry=.5+.5*cos(theta+disc*4.76+.74*t);
	float core=exp(-abs(rad-.352)*268.);
	float bands=sin(71.37*disc+sin(11.*theta-3.*t)*.91+t*2.85);
	float grain=.5+.5*bands;
	vec3 plasma=mix(glow,vec3(1.0,.883,.544),smoothstep(.795,2.581,intensity));
	plasma=mix(plasma,vec3(1.0,.237,.306),(.096+.25*asymmetry)*smoothstep(.431,.951,disc));
	float strength=3.85*(1.-exp(-.446*intensity*(.77+.23*grain)));
	vec3 color=plasma*strength+vec3(.118,.054,.21)*lens;
	color+=vec3(.121,.237,.653)*exp(-abs(rad-.404)*114.)*beams;
	color+=vec3(1.33,1.04,.98)*core;
	color=mix(color,vec3(0.0011,0.0009,0.007),horizon);
	float through=exp(-abs(y+0.03)*88.)*horizon;
	color+=through*glow*0.65;
	ALBEDO=color*flux;
	ALPHA=max(horizon,clamp((intensity*2.7+0.34*lens)*(1.-smoothstep(0.72,1.0,rad)),0.,1.));
}
