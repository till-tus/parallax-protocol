shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// A vitreous finish over colored metal. A broad highlight keeps the
// inlay readable even when the pendant occupies only thirty pixels.
uniform vec3 dye : source_color;
uniform float metal=0.36;
uniform float power=0.0;
void fragment(){
	vec3 n=normalize(NORMAL);
	float facing=clamp(dot(n,VIEW),0.,1.);
	vec3 r=reflect(-VIEW,n);
	float lamp=pow(max(0.,dot(r,normalize(vec3(-.69,.55,.57)))),13.);
	float spot=pow(max(0.,dot(r,normalize(vec3(.32,.44,.77)))),47.);
	float edge=pow(1.-facing,2.4);
	float gloss=smoothstep(.55,.82,n.y+.18*n.z);
	float base=smoothstep(-.44,.47,n.y);
	ALBEDO=dye*mix(vec3(.42,.42,.68),vec3(.886,.883,.975),base);
	METALLIC=metal;
	ROUGHNESS=.21;
	CLEARCOAT=.57;
	CLEARCOAT_ROUGHNESS=.23;
	SPECULAR=.51;
	vec3 rim=mix(vec3(.23,.44,.65),vec3(1.,.8,.47),base);
	EMISSION=vec3(.81,.914,1.)*(lamp*.4+spot*.52+gloss*.081)+rim*(.17+.28*metal)*edge+dye*power*(.35+.54*base+facing*.19);
}
