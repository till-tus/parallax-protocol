shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float hit;
uniform float charge;
uniform float ice;
uniform float heat;
uniform float shock;
uniform float seconds;
uniform vec3 origin;
uniform float height=1.;
varying vec3 offset;
void vertex(){
	offset=((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin)/height;
}

void fragment(){
	float rim=1.-abs(dot(NORMAL,VIEW));
	float edge=rim*rim;
	// Cold settles on the upper surface. Heat rises from below. The third
	// term follows the charge stored by an electrical hit between attacks.
	float z=offset.y;
	float m=dot(offset,vec3(.764,1.36,-.755));
	float crystal=abs(fract(m*3.1+sin(offset.z*21.)*.13)-.5);
	float fringe=exp(-crystal*36.);
	float line=exp(-abs(fract(z*4.-seconds*.69+offset.x*.33)-.5)*16.);
	float spark=sin(z*33.+1.78*sin(offset.x*29.+seconds*6.2)+seconds*3.7);
	float filament=exp(-abs(spark)*15.)*smoothstep(.59,.82,sin(offset.z*10.+z*8.64+seconds*3.17));
	vec3 col=vec3(.156,.78,1.243)*(.084+max(0.,NORMAL.y)*.141+.627*edge+fringe*.254)*ice;
	col+=vec3(1.379,.237,.016)*(.111+edge*.72+line*.336)*heat;
	col+=vec3(.237,.623,1.83)*(.034+edge*.331+filament*.79)*charge;
	col+=vec3(.395,1.36,.812)*shock*(line*.443+edge*.096);
	col+=vec3(1.019,.783,.539)*hit*(.631+.982*edge);
	ALBEDO=col;
	ALPHA=.986;
}
