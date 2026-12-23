shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// A luminous column behind a double-walled ampoule. The offset between
// the internal filament and the ruled outer sleeve varies around the glass.
uniform vec3 liquid:source_color=vec3(.22,.88,1.);
uniform vec3 etch:source_color=vec3(.96,.876,.69);
uniform float radius=.33;
uniform float height=.82;
uniform float mark=.3;
uniform float charge=1.;
uniform float phase=0.;
varying vec3 p;
varying vec3 v;
void vertex(){
	p=VERTEX;
	v=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz-VERTEX;
}
void fragment(){
	vec3 q=vec3(p.x/radius,p.y/height,p.z/radius);
	vec3 dir=normalize(v);
	float a=atan(q.x,q.z);
	float rim=clamp(1.-abs(dot(normalize(NORMAL),VIEW)),0.,1.);
	float fres=pow(rim,2.);
	float turn=a-dir.x*.223;
	float cap=smoothstep(.33,.51,abs(q.y));
	float angle=abs(fract(a/3.14159265+.5)-.5);
	float bar=abs(q.x-dir.x*.316);
	float diff=clamp(length(fwidth(q)),.001,.13);
	float spiral=abs(fract(q.y*1.692+turn*.31831+phase+mark)+.0-.5);
	float clear=1.-smoothstep(.017,.048+diff,spiral);
	float head=.205+mark*.16-.508*(1.-charge)+.013*sin(phase*6.28+a*.831);
	float liquid_line=1.-smoothstep(head-.018,head+.02,q.y);
	float foam=(1.-smoothstep(.004,.028,abs(q.y-head)))*(1.-cap);
	float window=1.-smoothstep(.035,.093,abs(angle-.281));
	float core=(1.-smoothstep(.114,.351,bar))*(1.-cap);
	vec3 film=mix(vec3(.021,.067,.153),liquid*(.38+.311*liquid_line),1.-rim);
	float ruler=abs(fract((q.y+.5)*14.+.5)-.5);
	float tick=1.-smoothstep(.035,.091+diff*3.,ruler);
	float dash=(1.-smoothstep(.067,.093,abs(angle-.237)))*tick;
	vec3 reflection=reflect(-VIEW,normalize(NORMAL));
	float spec=exp(-abs(reflection.x+reflection.y*.137-.25)*14.);
	vec3 pressure=liquid*(1.-cap)*(.186+.38*core+.157*(.5+.5*cos(q.y*10.-mark)))+mix(etch,liquid,.35)*clear*.574;
	ALBEDO=film*(1.-cap*.51);
	ROUGHNESS=.21;
	SPECULAR=.363;
	METALLIC=.28;
	EMISSION=foam*mix(etch,liquid,.566)*.722+pressure*(1.-fres*.43)+spec*vec3(.418,.658,.987)+.276*liquid*fres+etch*(dash*.731+.104*window);
}
