shader_type sky;

uniform vec3 top : source_color = vec3(0.038,0.07,0.17);
uniform vec3 horizon : source_color = vec3(0.63,0.86,1.0);
uniform vec3 bounce : source_color = vec3(0.57,0.59,0.76);
uniform bool studio = false;
uniform float height = 0.13;
uniform vec3 sunlight=vec3(-0.65,0.7,-0.43);

float hash(vec2 p){
	vec3 p3=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float clouds(vec2 p){
	float f=0.;
	float amp=0.5;
	for(int i=0;i<5;i++){
		f+=noise2(p)*amp;
		p=mat2(vec2(1.7,-1.05),vec2(1.,1.72))*p+12.9;
		amp*=0.514;
	}
	return f;
}
vec3 environment_color(vec3 d){
	vec3 tint=mix(horizon, top, pow(max(0.0,d.y),0.63));
	tint=mix(tint,bounce,smoothstep(0.0,0.55,-d.y));
	if(d.y>0.0) {
		vec2 repeat_cell=abs(fract(d.xz/d.y*vec2(1.0,0.62)+0.5)-0.5);
		float lightbox=(1.0-smoothstep(0.29,0.34,repeat_cell.x))*(1.0-smoothstep(0.36,0.40,repeat_cell.y));
		tint+=vec3(1.,0.975,0.95)*lightbox*smoothstep(0.50,0.94,d.y)*0.89;
	}
	return tint;
}
float stars(vec3 d,float density) {
	vec2 p=d.xy/max(abs(d.z)+0.43,0.01)*density;
	float id=hash(floor(p));
	return (1.0-smoothstep(0.0,0.24,length(fract(p)-0.5)))*smoothstep(0.983,0.999,id);
}

void sky(){
	vec3 dir=EYEDIR;
	float sun=max(0.0,dot(dir,normalize(sunlight)));
	vec3 col=environment_color(dir);
	if (studio) {
		col+=vec3(1.,0.82,0.51)*pow(sun,20.0)*0.45;
	} else if (AT_CUBEMAP_PASS) {
		col=mix(col,vec3(0.53,0.64,0.88),0.48);
		col+=vec3(1.,0.83,0.56)*pow(sun,13.)*1.72;
	} else {
		// Looking back along a curved atmospheric limb. A broad cloud
		// deck and three star scales keep the skylight legible in motion.
		float limb=dir.y-height+.08*dir.x+.022*dir.z;
		float horizon_light=smoothstep(-.032,.18,limb);
		float sunward=clamp(.65-.47*dir.x-.31*dir.z,0.,1.);
		float glow=exp(-abs(limb)*8.45);
		float mie=pow(sun,10.0);
		// Only the narrow overlap at the limb needs both procedural skies.
		vec3 space=vec3(0.);
		vec3 earth=vec3(0.);
		if(limb>-.006){
			space=top+(horizon*0.26+vec3(0.035,0.07,0.12))*glow;
			float stellar=stars(dir,152.)*1.47+stars(dir.zxy,83.)*1.15+stars(dir.zyx,46.)*.71;
			space+=stellar*mix(vec3(.688,.826,1.23),vec3(1.,.876,.69),sunward)*horizon_light;
			space+=vec3(0.14,0.16,0.33)*smoothstep(0.51,0.91,clouds(dir.xy*3.+dir.z*3.1));
		}
		if(limb<.011){
			vec2 uv=dir.xz/(max(0.01,height-dir.y)+0.4);
			float deck=clouds(uv*vec2(3.2,5.3)+1.2*clouds(uv*2.));
			float vapor=clouds(uv*vec2(12.,27.)+1.84*deck);
			float cloud=.619*deck+.381*vapor;
			earth=mix(vec3(0.023,0.13,0.48),horizon*0.86,cloud*0.84);
			earth=mix(earth,vec3(1.24,1.42,1.37),smoothstep(.495,.714,cloud));
			earth+=horizon*.531*pow(max(0.,vapor-.239),1.147);
			earth=mix(earth,vec3(0.032,0.055,0.19),smoothstep(0.03,1.,dir.z*0.53-dir.x*0.67));
		}
		col=mix(earth,space,smoothstep(-0.006,0.011,limb));
		vec3 air=mix(horizon,vec3(.118,.345,1.14),.265+.086*sunward);
		vec3 rim=mix(air,vec3(1.,.591,.309),sunward*sunward*.84);
		col+=air*glow*.471+rim*exp(-abs(limb)*48.)*1.13;
		col+=vec3(.54,.91,1.31)*exp(-abs(limb+.0017)*252.)*1.56;
		col+=vec3(.25,.187,.055)*exp(-abs(limb+.037)*71.)*sunward;
		col+=vec3(1.,0.76,0.43)*(mie*0.5+pow(sun,120.)*2.6+pow(sun,2200.)*6.+smoothstep(0.9994,0.99962,sun)*6.);
	}
	COLOR=col;
}
