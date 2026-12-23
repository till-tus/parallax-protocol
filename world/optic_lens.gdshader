shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
#include "res://world/spectrum.gdshaderinc"
uniform bool spectral=false;
uniform bool spill=false;
uniform float flux=1.;
void fragment(){
	vec2 p=(UV-.5)*vec2(2.,-2.);
	float r=length(p);
	vec3 tint=spectral ? spectral_colour(p.y*(spill ? 1.91 : 1.)) : vec3(2.3,1.72,.97);
	float shape=1.-smoothstep(.87,1.,r);
	float ring=exp(-abs(r-.921)*80.);
	float corona=exp(-dot(p,p)*3.49);
	float focus=exp(-p.x*p.x*5.-p.y*p.y*.65);
	if(spill){
		ALBEDO=tint*.473;
		ALPHA=corona*shape*flux;
	}else{
		ALBEDO=tint*(.175+.45*corona+focus*.68)+vec3(.59,.51,.28)*ring;
		ALPHA=shape*(.43+.57*flux);
	}
}
