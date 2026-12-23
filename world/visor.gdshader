shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec3 edge_color : source_color;
uniform bool round_face=false;
uniform float anticipation=0.;
uniform float spent=0.;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec3 n=normalize(NORMAL);
	float f=pow(clamp(1.-abs(dot(n,VIEW)),0.,1.),2.);
	vec2 uv=pos.xy;
	vec3 vitreous=normalize(n+vec3(uv*vec2(.34,.472),0.));
	vec3 r=reflect(-VIEW,vitreous);
	float light=r.y+r.x*.194+pos.y*.373;
	float grain=pow(max(0.,1.-abs(light-.54)*3.),3.);
	float highlight=exp(-abs(light-.672)*41.);
	float glass=smoothstep(.16,.71,light);
	float slit=1.-smoothstep(.0,.48,abs(uv.y-.112*abs(uv.x)));
	vec3 cold=vec3(.022,.048,.128)+edge_color*.083;
	vec3 fire=vec3(.071,.004,.005)*slit*smoothstep(.0,.21,abs(uv.x));
	if(round_face)fire*=.7;
	vec3 base=mix(vec3(.004,.006,.02),cold*.26,glass);
	float slope=abs(uv.x)-uv.y*.397;
	float sweep=1.-smoothstep(.013,.113,abs(slope-.619+anticipation*.427));
	float lip=smoothstep(.316,.542,abs(uv.x))*slit+.25*sweep;
	fire+=vec3(.98,.149,.034)*anticipation*lip;
	fire*=1.-spent*.83;
	ALBEDO=base;
	ROUGHNESS=.21;
	METALLIC=.48;
	SPECULAR=.334;
	EMISSION=cold*(.23*glass+.69*grain+.618*highlight)+fire+(.297*edge_color+.06)*f;
}
