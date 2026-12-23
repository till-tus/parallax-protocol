shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;
uniform bool rainbow=false;
uniform bool shaft=false;
uniform vec3 tint : source_color=vec3(1.,0.85,0.61);
uniform float power=1.;
void fragment(){
	float v=UV.y;
	float center=abs(v-0.5)*2.;
	float rim=1.-smoothstep(0.28,1.,center);
	float falloff=pow(max(0.001,1.-center),4.);
	vec3 col=tint*2.35;
	float alpha=rim*0.25+falloff*1.5;
	if(rainbow){
		vec3 hue=clamp(abs(mod(v*4.85+vec3(0.,4.,2.),6.)-3.)-1.,0.,1.);
		col=hue*hue*0.94+vec3(0.016);
		alpha=(1.-smoothstep(0.59,1.,center))*min(0.94,power*0.63);
	}
	if(shaft){
		col=tint*6.;
		alpha=(1.-smoothstep(0.0,1.0,center))*smoothstep(0.,0.4,UV.x)*(1.-smoothstep(0.48,1.,UV.x))*power*0.61;
	}
	ALBEDO=col*(shaft ? 1.0 : power);
	ALPHA=alpha;
}
