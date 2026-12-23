shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Modelled softboxes at the ceiling and below the stands. The brighter
// bands move with the normal, the hairline brushing stays on the part.
uniform vec3 tint : source_color=vec3(1.,.92,.8);
uniform float metal=0.11;
uniform float rough=0.25;
uniform float detail=1.0;
uniform float glass=0.;
uniform bool assembled=false;
uniform vec3 readout : source_color=vec3(0.,0.9,1.);
varying vec3 local;
varying vec3 plane;
void vertex(){
	local=assembled?CUSTOM0.xyz:VERTEX;
	plane=abs(assembled?CUSTOM1.xyz:NORMAL);
}
float hash(vec2 p){
	vec3 p3=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float band(float x, float center, float width, float feather) {
	return 1.0-smoothstep(width,width+feather,abs(x-center));
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 r=reflect(-VIEW,n);
	float v=clamp(dot(n,VIEW),0.,1.);
	float fres=pow(max(0.,1.0-v),3.7);
	float gloss=1.-smoothstep(.102,.58,rough);
	float vertical=smoothstep(-.6,.59,n.y);
	vec2 uv=vec2(local.x-local.z*.78,local.y+local.z*.093);
	vec2 footprint=fwidth(uv);
	float brushed=(hash(floor(uv*vec2(98.,1489.)))-.5)*(1.-smoothstep(.00037,.00162,footprint.y));
	float mottled=(hash(floor(uv*722.))-.5)*(1.-smoothstep(.00075,.0028,length(footprint)));
	float grit=(.162*brushed*metal+.033*mottled)*detail;
	vec3 ceramic=tint*mix(vec3(.64,.73,.92),vec3(.99,.97,.927),vertical);
	float seam=1.-smoothstep(.0,.034,1.-max(plane.x,max(plane.z,plane.y)));
	float satin=sin(uv.y*739.+sin(uv.x*68.)*1.83)*.004;
	float horizon=r.y+r.x*.138+grit*.28;
	float spread=rough*rough*.54;
	float window=band(horizon,.63,.094,.035+spread);
	float rail=band(horizon,.802,.016,.027+spread);
	float strip=band(r.x-r.y*.22,-.57,.045,.021+spread)*smoothstep(-.8,.4,r.y);
	float sky=band(r.y-r.x*.24,.34,.013,.067+spread);
	float light=pow(max(0.,dot(r,normalize(vec3(-.84,.46,.39)))),43.);
	vec3 softbox=vec3(.73,.89,1.)*(window*.77+rail*.59+sky*.26)+vec3(1.,.83,.56)*(strip+.71*light);
	softbox+=vec3(.35,.67,1.)*pow(max(0.,dot(r,normalize(vec3(.32,.08,-.72)))),24.);
	softbox*=mix(vec3(1.),min(tint*2.35+.022,vec3(1.84)),metal)*gloss;
	float divider=1.-metal*.445*band(horizon,-.19,.079,.084);
	vec3 rim=mix(vec3(.52,.84,1.08),vec3(1.,.76,.51),smoothstep(.12,.77,n.y));
	vec3 scatter=softbox*(.25+.92*metal)+rim*fres*(.053+.221*gloss)*mix(.77,1.12,vertical);
	vec3 casing=mix(ceramic,tint*.31,glass)*(1.+grit+satin);
	ALBEDO=casing*divider;
	METALLIC=metal;
	ROUGHNESS=clamp(rough+grit*.47,.081,.87);
	SPECULAR=.51;
	CLEARCOAT=(1.-metal)*gloss*(.38+.44*glass);
	CLEARCOAT_ROUGHNESS=.28;
	EMISSION=scatter*(1.-glass*.9)+rim*(1.-seam)*gloss*.012;
	if(glass>0.0){
		float oled=exp(-19.*length(local.xy*vec2(1.,1.49)));
		float sheen=band(local.y+local.x*.29-r.y*.02,.038,.009,.005);
		float lattice=smoothstep(.35,.83,cos(local.y*1494.));
		EMISSION+=readout*oled*oled*(.141+.027*lattice) + vec3(.12,.21,.31)*sheen*.36;
	}
}
