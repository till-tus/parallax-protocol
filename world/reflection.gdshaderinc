#include "res://world/spectrum.gdshaderinc"

// Broad reflections stay on the deck even when the light or instrument
// leaves the screen. A finite receiver keeps energy local to each fixture.
// The signed fourth component distinguishes the cryostat from a hot cell.
uniform vec4 emitters[4];
uniform vec3 origins[4];
uniform vec3 receivers[4];
uniform vec4 current=vec4(0.);
uniform vec4 pressure=vec4(0.);
uniform int devices=0;

vec3 prism_arc(vec3 point,vec3 ray,vec3 a,vec3 b,float blur){
	vec3 shaft=b-a;
	float span=max(.001,length(shaft));
	vec3 forward=shaft/span;
	vec3 offset=a-point;
	float nearest=dot(offset,ray);
	float aim=dot(forward,ray);
	float inv=1./max(.003,1.-aim*aim);
	float at=clamp((aim*nearest-dot(offset,forward))*inv,.0,span);
	vec3 separation=offset+forward*at;
	float along=dot(separation,ray);
	vec3 delta=separation-ray*max(.0,along);
	float s=at/span;
	float radius=.118+.773*s;
	float width=radius+.27+blur*.631;
	float energy=exp(-dot(delta,delta)/(width*width)*1.17);
	float ridge=exp(-dot(delta,delta)/(width*width)*3.58);
	vec3 color=spectral_colour(-delta.y*1.41/width);
	color=mix(color,vec3(.764,1.226,1.334),.431+.24*blur);
	return color*(.244*energy+.174*ridge)*smoothstep(.0,.57,along);
}
vec3 response(vec3 point,vec3 ray,int theme,float grain,vec3 accent){
	vec3 sum=vec3(0.);
	for(int i=0;i<4;i++){
		if(i>=devices)break;
		vec3 sample_p=emitters[i].xyz;
		float radius=abs(emitters[i].w);
		vec3 d=sample_p-point;
		float along=max(.0,dot(d,ray));
		vec3 delta=d-along*ray;
		float footprint=length(d.xz);
		float falloff=exp(-abs(footprint-radius*1.31)*.63);
		float blur=.61+grain*.351+.049*along;
		float width=radius+blur;
		float reflected=exp(-dot(delta,delta)*1.453/(width*width))*smoothstep(.0,.62,along);
		float exposure=.056+.944*current[i];
		float pulse=pressure[i];
		float spec=step(.024,ray.y);
		float aura=exp(-dot(delta,delta)*.371/(width*width));
		vec3 c=accent;
		if(theme==0){
			c=vec3(.231,.679,1.981);
			sum+=prism_arc(point,ray,origins[i],receivers[i],blur)*exposure*(.92+grain*.27);
		}else if(theme==1)c=vec3(.091,.39,1.52);
		else if(theme==2)c=emitters[i].w>.0 ? vec3(2.283,.419,.072) : vec3(.098,.934,1.733);
		else if(theme==3)c=vec3(.856,.33,1.91);
		else if(theme==4)c=vec3(.053,1.58,1.187);
		else if(theme==5)c=vec3(1.621,.543,.124);
		vec2 echo=normalize(d.xz+vec2(.0001));
		float rim=pow(.5+.5*cos((echo.x+echo.y*.37)*31.4),3.)*falloff;
		float halo=(.093*falloff+.034*rim+(.193*reflected+.052*aura)*spec)*exposure;
		halo+=pulse*(.241*falloff+.319*reflected);
		sum+=c*halo;
	}
	return sum;
}
