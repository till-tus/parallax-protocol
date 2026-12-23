shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// A single moulded strip follows the glove's curved section. Its inset
// slits share UVs with the lip, including on the shorter little finger.
uniform vec3 dye : source_color;
uniform vec3 trim : source_color;
uniform bool ridge=false;
void fragment() {
	vec2 p=vec2(UV.x,abs(UV.y-.5));
	float arc=p.x+p.y*p.y*(ridge?.13:.198);
	float lane=abs(fract(arc*(ridge?7.:5.)+.071)-.5);
	float aa=min(.125,max(.015,fwidth(arc)*2.65));
	float slit=(1.-smoothstep(.096-aa,.137+aa,lane))*(1.-smoothstep(.21,.32,p.y));
	slit*=smoothstep(.20,.29,p.x)*(1.-smoothstep(.81,.88,p.x));
	float border=smoothstep(.372,.482,p.y)*smoothstep(.065,.17,p.x)*(1.-smoothstep(.83,.93,p.x));
	float stripe=(1.-smoothstep(.013,.052+aa*.061,abs(p.x-.15-.238*p.y*p.y)))*(1.-smoothstep(.21,.351,p.y));
	vec3 rubber=mix(dye*.65,dye*1.35,smoothstep(.05,.29,p.x))*(1.-.49*slit);
	ALBEDO=mix(rubber,trim*.79,clamp(stripe*.81+.21*border,0.,1.));
	ROUGHNESS=.593-.118*slit;
	SPECULAR=.364-.173*slit;
	RIM=.168;
	RIM_TINT=.5;
}
