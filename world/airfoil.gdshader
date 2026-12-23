shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 tint : source_color=vec3(.08,.27,.54);
uniform vec3 specular_tint : source_color=vec3(.55,.75,1.);
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 r=reflect(-VIEW,n);
	float v=UV.y;
	float t=UV.x;
	float rim=1.-smoothstep(.0,.036,min(v,1.-v));
	float tip=smoothstep(.911,.918,t)+.7*(1.-smoothstep(.005,.011,abs(t-.87)));
	float stripe=max(rim,tip);
	vec3 silver=vec3(.754,.823,.92);
	vec3 col=mix(tint,silver,clamp(stripe*.951,0.,1.));
	float ring=exp(-abs(r.y+.65)*12.)*.67+exp(-abs(r.x+.14)*7.)*.479;
	float grain=cos(t*1213.+sin(t*832.))*(1.-smoothstep(.0012,.0033,fwidth(t)));
	ALBEDO=col*(.797+.231*t+.061*grain);
	EMISSION=col*(.086+.197*v)+specular_tint*(.27*ring+.15*tip+.086*rim);
	ROUGHNESS=.274+.062*v+.04*grain;
	METALLIC=.662;
	SPECULAR=.489;
}
