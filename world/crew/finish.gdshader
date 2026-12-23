shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform int finish;
uniform float rough;
uniform float metal;

// Colours and tailoring are baked on the rest mesh. Keep the specular
// response in view space, so highlights move across a turning character.
void fragment() {
	vec3 dye = COLOR.rgb;
	vec3 n = normalize(NORMAL);
	float fresnel = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
	vec3 reflected = reflect(-VIEW,n);
	float sky = smoothstep(.18,.92,reflected.y);
	vec3 warm = vec3(1.,.52,.23);
	vec3 cool = vec3(.32,.68,1.);
	vec3 rim = mix(cool,warm,smoothstep(-.4,.51,n.x));
	ALBEDO = dye;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = .35;
	EMISSION = vec3(0.);
	if (finish <= 1) {
		// Diffused bounce over cheeks and ear rims.
		float wrap = 1.-smoothstep(-.75,.71,n.y);
		EMISSION = dye*vec3(.17,.088,.072)*(.63+wrap)+fresnel*vec3(.135,.044,.024);
		SPECULAR = .23;
	} else if (finish == 2 || finish == 3) {
		EMISSION = dye*(finish == 3 ? 1.21 : .17);
		SPECULAR = .18;
	} else if (finish == 4 || finish == 5) {
		float thread = UV.x * 139.;
		float weight = 1.-smoothstep(1.,4.,fwidth(thread));
		float grain = sin(thread+sin(thread*1.53)) * weight;
		float sheen = pow(max(0.,1.-abs(reflected.y-.46+grain*.051)),7.);
		ALBEDO = dye*(1.+grain*.104);
		EMISSION = (.059+fresnel*.14)*dye+rim*fresnel*.076;
		if (finish == 4) {
			EMISSION += mix(vec3(.025,.013,.01),dye,.36)*sheen*(.64+.24*grain);
		}
		SPECULAR = .23;
	} else if (finish == 6 || finish == 7) {
		float warp = UV.x*251.+UV.y*147.;
		float weave = sin(warp)*sin(UV.y*221.-UV.x*133.);
		ALBEDO = dye*(1.+.034*weave*(1.-smoothstep(.72,2.4,fwidth(warp))));
		EMISSION = dye*.047+rim*fresnel*.045;
	} else if (finish == 8 || finish == 9 || finish == 11) {
		float horizon = reflected.y+reflected.x*.23;
		float window = smoothstep(.34,.43,horizon)*(1.-smoothstep(.53,.59,horizon));
		float line = exp(-abs(horizon-.69)*67.);
		float hot = exp(-abs(reflected.x-.54)*35.)*sky;
		vec3 polish = mix(vec3(1.),dye,metal);
		EMISSION = polish*(cool*(.14*window+.25*line)+warm*.41*hot)+rim*fresnel*.16;
		CLEARCOAT = .3;
		CLEARCOAT_ROUGHNESS = .25;
	} else if (finish == 10) {
		EMISSION = dye*1.95;
	} else {
		SPECULAR = .09;
	}
}
