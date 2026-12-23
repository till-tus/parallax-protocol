shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://world/spectrum.gdshaderinc"

// The back faces of a unit box constrain rasterization. Clip the camera ray
// against the four tapered planes, entrance/exit lenses and opaque geometry
// before integrating the elliptical section. Camera-inside rays work too.
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 source_radius=vec2(.07);
uniform vec2 target_radius=vec2(.35,.9);
uniform bool spectral=false;
uniform float flux=1.;
uniform float phase=0.;
uniform float power=1.;
varying vec3 local_point;
varying flat vec3 local_camera;
varying flat vec3 dimensions;

void vertex(){
	dimensions=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_camera=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz*dimensions;
	local_point=VERTEX*dimensions;
}

vec2 restrict_half(vec2 span,float num,float den){
	if(abs(den)<.00001){
		if(num<0.)return vec2(1.,0.);
		return span;
	}
	float t=num/den;
	if(den>0.)span.y=min(span.y,t);
	else span.x=max(span.x,t);
	return span;
}

void fragment(){
	vec3 dir=normalize(local_point-local_camera);
	vec3 eye=local_camera+vec3(0.,0.,dimensions.z*.5);
	float scene=textureLod(opaque_depth,SCREEN_UV,0.).x;
	vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,scene,1.);
	float opaque=length(hit.xyz)/max(.000001,abs(hit.w));
	vec2 span=vec2(0.,opaque);
	vec2 slope=(target_radius-source_radius)/dimensions.z;
	vec2 origin=1.79*(source_radius+slope*eye.z);
	vec2 drift=1.79*slope*dir.z;
	span=restrict_half(span,dimensions.z-eye.z,dir.z);
	span=restrict_half(span,eye.z,-dir.z);
	span=restrict_half(span,origin.x-eye.x,dir.x-drift.x);
	span=restrict_half(span,origin.x+eye.x,-dir.x-drift.x);
	span=restrict_half(span,origin.y-eye.y,dir.y-drift.y);
	span=restrict_half(span,origin.y+eye.y,-dir.y-drift.y);
	if(span.x>=span.y)discard;
	float weight=0.;
	vec3 radiance=vec3(0.);
	float ray_step=(span.y-span.x)/14.;
	for(int s=0;s<14;s++){
		float t=span.x+ray_step*(float(s)+.5);
		vec3 p=eye+dir*t;
		vec2 radius=source_radius+slope*p.z;
		vec2 uv=p.xy/radius;
		float r2=dot(uv,uv);
		float haze=exp(-r2*1.88);
		float core=exp(-r2*12.3)*2.9;
		vec3 col=vec3(2.21,1.435,.834)+core*vec3(.84,.9,1.02);
		float density=core+.14*haze;
		if(spectral){
			float y=uv.y+.04*uv.x*uv.x;
			float band=exp(-uv.x*uv.x*3.47)*(1.-smoothstep(.72,1.123,abs(y)));
			float thread=sin(21.*y+.82*uv.x+2.93*p.z-phase*1.25);
			// Scattering viewed down through the fan favours the outer
			// wavelengths. A slight cross-axis spread survives overhead.
			float overhead=smoothstep(.34,.992,abs(dir.y));
			vec3 tint=spectral_colour(mix(y,y*.48+uv.x*.956,overhead));
			float split=smoothstep(.0,.091,p.z/dimensions.z);
			col=mix(vec3(2.16,2.03,1.936),tint+vec3(.054,.064,.082)*haze,split);
			density=band*(1.+.035*thread)+.104*haze;
		}
		float amount=density*ray_step/radius.x;
		weight+=amount;
		radiance+=col*amount;
	}
	if(weight<.003)discard;
	float reach=(dimensions.z-(eye.z+dir.z*span.y))/.41;
	float lens=exp(-reach*reach);
	ALBEDO=radiance/weight*power*(.67+.33*flux)*(1.+lens*.19);
	float fade=smoothstep(.08,1.74,span.x+.25);
	ALPHA=min(.924,1.-exp(-weight*(spectral ? 1.47 : 1.65)))*(.23+.77*flux)*(.45+.55*fade);
}
