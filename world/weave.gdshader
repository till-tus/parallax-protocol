shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 fabric : source_color=vec3(0.13,0.17,0.3);
varying vec3 local;
varying vec3 base_normal;
void vertex(){
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	base_normal=NORMAL;
}
// Project the two crossing fibres in object space and filter each axis.
// Thread scale is constant along the cuff and around the curved thumb.
vec2 twill(vec2 p){
	vec2 t=vec2(p.x+p.y*.46,p.y-p.x*.69)*vec2(1820.,1958.);
	vec2 weight=1.-smoothstep(vec2(1.37),vec2(3.14),fwidth(t));
	return sin(t+cos(t.yx)*.84)*weight;
}
void fragment(){
	vec3 w=pow(abs(base_normal),vec3(4.));
	w/=max(dot(w,vec3(1.)),.001);
	vec2 thread=w.x*twill(local.yz)+w.y*twill(local.zx)+w.z*twill(local.xy);
	vec3 n=normalize(NORMAL);
	float fibre=thread.x*thread.y;
	float satin=pow(max(0.,1.-abs(dot(n,VIEW))),3.);
	float fuzz=fibre*.214+dot(thread,vec2(.073,.048));
	float shadow=smoothstep(-.65,.85,n.y);
	vec3 dye=mix(fabric*vec3(.53,.58,.77),fabric*vec3(1.12,1.08,1.09),shadow);
	ALBEDO=dye*(1.+fuzz);
	NORMAL=normalize(n+vec3(thread,0.)*.078);
	ROUGHNESS=.704+fibre*.065;
	SPECULAR=.285;
	RIM=.267;
	RIM_TINT=.66;
	float wrap=pow(max(0.,dot(n,normalize(vec3(-.69,.75,.22)))),3.);
	EMISSION=(vec3(.028,.048,.095)+fabric*.55)*satin+wrap*vec3(.012,.009,.009);
}
