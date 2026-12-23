shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Each photoelectric tile has chamfered corners and fine collector strips.
uniform vec3 cells:source_color=vec3(.11,.18,.4);
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 q=(p.xy+.5)*vec2(8.,14.);
	vec2 uv=abs(fract(q)-.5);
	vec2 aa=clamp(fwidth(q),.001,1.);
	float dist=max(max(uv.x,uv.y),dot(uv,vec2(.553)));
	float edge=smoothstep(.467-aa.x*.37,.502+aa.x*.41,dist);
	float g=.46+.47*cos(q.y*32.);
	float glare=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),4.);
	float band=.5+.5*cos(dot(floor(q),vec2(.608,.878))+.417*VIEW.x);
	float horizon=1.-smoothstep(.0,.53,abs(q.x*.62+q.y*.093-3.1+VIEW.x));
	vec3 col=mix(cells,cells*1.41+vec3(.021,.017,.024),band);
	vec3 contact=vec3(.171,.216,.255);
	ALBEDO=mix(col,contact,.68*edge);
	METALLIC=.28;
	ROUGHNESS=.296+.117*g;
	EMISSION=col*(.24+.32*horizon)+vec3(.041,.136,.317)*glare;
}
