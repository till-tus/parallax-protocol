shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Render only the back face of a skewed box of sunlight, then clip to the
// nearest opaque surface. Looking up a shaft never exposes a crossing quad.
uniform sampler2D opaque_depth : hint_depth_texture,repeat_disable,filter_nearest;
uniform vec3 tint : source_color=vec3(1.,.83,.57);
uniform bool roof=false;
uniform float gain=1.;
varying vec3 v;
varying vec3 view_p;
varying flat vec3 local_eye;
void vertex(){
	v=VERTEX;
	view_p=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	local_eye=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz;
}
float density(vec3 p){
	float d=clamp(p.z+.5,0.,1.);
	float fall=(1.-smoothstep(.12,1.,d))*(.118+.882*smoothstep(.0,.093,d));
	if(roof){
		float r=length(p.xy*2.);
		if(r<=.662 || r>=.944)return 0.;
		float stroke=abs(fract(atan(p.x,p.y)*2.864789+.5)-.5);
		float annulus=smoothstep(.662,.734,r)*(1.-smoothstep(.881,.944,r));
		return annulus*fall*smoothstep(.012,.118,stroke)*(.21+.792*(1.-smoothstep(.0,.147,abs(stroke-.201))));
	}
	float u=abs(fract(p.x*8.+.5)-.5);
	float y=1.-smoothstep(.292,.496,abs(p.y));
	float shades=.075+.297*smoothstep(.011,.168,u)+.968*exp(-abs(u-.119)*26.);
	shades*=smoothstep(.014,.063,u)*(1.-smoothstep(.459,.5,abs(p.x)));
	return fall*y*shades;
}
void fragment(){
	vec3 dir=v-local_eye;
	vec3 inv=1./(dir+mix(vec3(-.000001),vec3(.000001),step(vec3(0.),dir)));
	vec3 t0=(-.5-local_eye)*inv;
	vec3 t1=(.5-local_eye)*inv;
	vec3 slab=min(t0,t1);
	float enter=max(max(slab.x,slab.y),max(.0,slab.z));
	float z=textureLod(opaque_depth,SCREEN_UV,0.).x;
	vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	// The opaque sample and the volume surface lie on the same eye
	// ray. Their depth ratio also gives the ratio of their lengths.
	float dist=length(view_p);
	float finish=min(1.,abs(hit.z)/max(.000001,abs(hit.w*view_p.z)));
	if(finish<=enter)discard;
	float stride=(finish-enter)/7.;
	float total=.0;
	for(int i=0;i<7;i++){
		float t=enter+stride*(float(i)+.5);
		total+=density(local_eye+dir*t);
	}
	float value=dist*stride*total;
	vec3 sun=normalize(vec3(-.7469,1.,-.5036));
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(view_p,0.)).xyz);
	float light=.61+.88*pow(max(.0,dot(ray,sun)),3.);
	ALBEDO=tint*vec3(1.3,1.04,.991);
	ALPHA=min(.319,value*.042*light)*gain;
}
