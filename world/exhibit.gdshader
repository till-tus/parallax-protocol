shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 tint : source_color=vec3(.39,.92,1.);
uniform float phase;
uniform float proximity;
uniform float gain=1.;
void fragment(){
	float h=1.-UV.y;
	float strand=fract(UV.x*41.);
	float offset=13.7*floor(UV.x*41.);
	float glint=fract(h-phase*.756+sin(offset)*2.1);
	float lines=smoothstep(.71,.95,strand)*smoothstep(.64,.99,glint)*.295;
	float front=fract(h-phase);
	float waves=smoothstep(.97,.991,front)*.129;
	float fade=1.-smoothstep(.0,.97,h);
	float rim=1.-abs(dot(NORMAL,VIEW));
	float line=exp(-abs(fract(UV.x*6.-phase*.106-h*.184)-.5)*39.);
	ALBEDO=tint*(1.+proximity*.518);
	ALPHA=(fade*(.044+waves+lines+rim*rim*.136+line*.208)+exp(-h*17.)*.322)*gain;
}
