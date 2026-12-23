shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://world/windows.gdshaderinc"
#include "res://world/temperatures.gdshaderinc"
#include "res://world/reflection.gdshaderinc"
uniform vec3 base_color : source_color=vec3(.57,.62,.71);
uniform vec3 ink : source_color=vec3(.83,.88,.96);
uniform vec3 accent : source_color=vec3(.31,.73,.96);
uniform float joints=3.;
uniform float gloss=.28;
uniform float center_radius=6.75;
uniform float variation=1.;
uniform int sector=0;
uniform float aperture=1.;
uniform vec4 section=vec4(1.,12.8,12.4,8.23);
uniform float tilt=0.;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1371,.1023,.0973));
	z+=dot(z,z.yzx+31.48);
	return fract((z.x+z.y)*z.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p); vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float line(float d,float w,float aa){
	float a=max(w*.32,aa);
	return (1.-smoothstep(w-a,w+a,abs(d)))*min(1.,w/a*1.78);
}
float glass_panels(vec2 p,float softness){
	float radius=length(p)/section.y;
	float soft=softness/section.y;
	float a=1.-smoothstep(.172-soft,.238+soft,abs(radius-.846));
	if(a==0.)return 0.;
	float theta=atan(p.x,p.y)*2.864789;
	float gap=abs(fract(theta+.5)-.5);
	return a*smoothstep(.047-softness*.06,.102+softness*.14,gap);
}
void fragment(){
	vec2 p=world_p.xz;
	vec2 g=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*p/joints;
	vec2 off=fract(g+.5)-.5;
	vec2 seam=(.5-abs(off))*joints;
	float a=clamp(length(fwidth(p))*.47,.001,.12);
	float s=min(seam.x,seam.y);
	float id=hash(floor(g+.5));
	float speckle=hash(floor(p*96.0))-.5;
	float patina=noise2(p*3.1)*.063+noise2(p*9.3)*.039;
	vec3 col=base_color*(.851+.133*id+patina+speckle*.014);
	float rad=length(p);
	float radius=13.6*section.x;
	float d=atan(p.y,p.x);
	float ring=line(rad-center_radius,.035,a)+line(rad-center_radius-.18,.01,a)*.72;
	ring+=line(rad-center_radius*.408,.046,a)*.94;
	ring+=line(rad-radius,.068,a)*smoothstep(.16,.19,abs(sin(d*4.)));
	float angle=abs(fract(d*15.27887)-.5)*2.;
	ring+=line(rad-center_radius+.18,.09,a)*line(angle-.96,.057,a*2.);
	float paths=line(min(abs(p.x),abs(p.y))-1.94,.033,a)*smoothstep(radius-.15,radius+.09,rad);
	float edge=max(abs(p.x),abs(p.y));
	float angle_ticks=abs(sin(d*32.));
	float calibration=line(rad-radius+.59,.17,a)*line(angle_ticks,.043,a*2.);
	float inlay=clamp((ring+paths+calibration)*variation,0.,1.);
	col=mix(col,ink,inlay*.92);
	float band=line(rad-radius+.24,.016,a)+line(rad-section.x*16.31,.04,a);
	col=mix(col,accent,band*.54*variation);
	float join=line(s,.011,a);
	col*=1.-.53*join;
	col+=vec3(.064)*line(s-.033,.01,a);
	float wall=17.*section.x;
	float ambient_corner=1.-smoothstep(wall-3.54,wall+.11,edge);
	float around=1.-smoothstep(.02,1.16,wall-edge);
	col*=.687+.313*ambient_corner-.211*around;
	vec3 sun=vec3(1.0,.585,.331);
	vec2 local=p-section.z*vec2(.748,.506);
	float sky_slits=glass_panels(local,.43);
	float grille=smoothstep(.06,.12,abs(fract((p.y-p.x*.474)*.233/section.x+.5)-.5));
	float streak=(1.-smoothstep(1.74,2.4,abs(p.x+5.33*section.x)))*grille;
	float flare=exp(-0.027*dot(p-vec2(-7.,-4.),p-vec2(-7.,-4.)));
	float window=side_light(world_p,section);
	float crown=upper_light(world_p,section);
	float sun_patch=(streak*.19+sky_slits*.37+flare*.22+1.43*window+1.127*crown)*aperture;
	col*=.939+.15*window*aperture;
	vec3 footing=mix(vec3(.02,.036,.091),accent*.18,.54);
	col+=footing*around;
	vec3 indirect=sun*sun_patch*(.463+.173*id);
	// Approximate the broad specular lobe of the high clerestory even if
	// screen-space reflections lose the window above the screen edge.
	vec3 world_ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	vec2 source=p+world_ray.xz*section.z/max(.076,world_ray.y);
	float soft_reflection=glass_panels(source,3.66);
	vec2 lateral=(vec2(wall)-p*sign(world_ray.xz))/max(abs(world_ray.xz),vec2(.042));
	float height=min(lateral.x,lateral.y)*world_ray.y;
	float window_band=smoothstep(section.w-3.28,section.w+1.328,height)*(1.-smoothstep(12.27,15.46,height));
	vec2 window_p=p+world_ray.xz*min(lateral.x,lateral.y);
	float edge_u=lateral.x<lateral.y ? window_p.y:window_p.x;
	float lights=smoothstep(.014,.21,abs(fract(edge_u/(4.29*section.x)+.5)-.5));
	vec3 lamp=mix(vec3(.57,.67,1.),vec3(1.,.778,.54),aperture*.62+.27*world_ray.x);
	indirect+=lamp*(soft_reflection*.086+window_band*(.21+.79*lights)*.467)*(.42+.58*aperture);
	indirect+=response(world_p,world_ray,sector,patina+id*.349,accent);
	float mirror=exp(-abs(height-section.w-.23)*.97);
	float downlight=exp(-abs(height-12.596)*1.311)*smoothstep(.163,.386,lights);
	indirect+=vec3(.513,.374,.219)*(.197*mirror+.577*downlight);
	indirect+=lamp*pow(max(0.,dot(world_ray,normalize(vec3(-.69,.67,-.39)))),26.)*aperture*.431;
	// Amber service strips under the overhead ring, with cool reflected
	// wall panels underneath. These dissolve when a tile faces the viewer.
	float well=smoothstep(.15,.43,world_ray.y)*(1.-smoothstep(.81,.939,world_ray.y));
	float ring_glow=exp(-abs(length(source)-section.y)*.71);
	indirect+=vec3(.243,.147,.072)*ring_glow*well;
	vec3 ground_tint=mix(accent,vec3(.89,.623,.395),.25+.41*aperture);
	indirect+=ground_tint*.082*pow(1.-world_ray.y,2.)*ambient_corner;
	indirect*=.752+.248*ambient_corner;
	if(sector==2 && circuits>0){
		float field=temperature(p);
		float heat=smoothstep(.0,6.37,field);
		float cold=smoothstep(.0,6.37,-field);
		float frozen=noise2(p*1.5+noise2(p*3.)*2.);
		col=mix(col,col*vec3(1.58,.72,.36),heat*.91);
		col=mix(col,col*vec3(.47,.87,1.58),cold*.66);
		indirect+=vec3(.57,.11,.015)*heat*heat*.33+vec3(.11,.41,.76)*cold*cold*(.115+.21*frozen);
	}
	if(sector==5){
		float pattern=sin(d*3.+log(rad+.5)*7.);
		indirect+=accent*.071*smoothstep(.85,1.,pattern);
	}
	ALBEDO=col;
	ROUGHNESS=gloss+id*.063+join*.234+patina*.374+speckle*.021;
	CLEARCOAT=.173;
	CLEARCOAT_ROUGHNESS=.386;
	METALLIC=.203;
	SPECULAR=.414;
	vec2 bevel=sign(off)*(1.-smoothstep(vec2(0.),vec2(.025+a),seam));
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bevel.x*.076,0.,bevel.y*.076,0.)).xyz);
	EMISSION=indirect*(1.-join*.37)+inlay*vec3(.033);
}
