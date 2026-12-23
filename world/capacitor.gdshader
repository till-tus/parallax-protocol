shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Four curved capacitor ladders, all reading the same device timer.
uniform vec3 tint : source_color=vec3(.417,.93,1.);
uniform float charge=1.;
uniform float power=1.;
uniform float phase=0.;
uniform float surge=0.;
uniform float height=.26;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float a=fract(atan(p.x,p.z)*.63661977);
	float y=p.y/height;
	float aa=clamp(fwidth(a),.00046,.018);
	float edge=smoothstep(.15,.168,a)*(1.-smoothstep(.832,.85,a));
	float row=clamp((a-.161)/.678,0.,1.);
	float s=abs(fract(row*13.)-.5);
	float lens=1.-smoothstep(.325,.435+aa*11.,s);
	float area=1.-smoothstep(.216,.318,abs(y));
	float glass=edge*lens*area;
	float filled=1.-smoothstep(charge,charge+.011,row);
	if(charge>=.999)filled=1.;
	vec3 brass=vec3(.648,.409,.184);
	float lip=smoothstep(.312,.376,abs(y));
	float border=smoothstep(.39,.466,abs(y));
	float wave=exp(-abs(fract(phase*.215-row*.33)-.5)*39.);
	float crest=exp(-abs(row-charge)*39.)*(1.-power);
	vec3 steel=mix(vec3(.019,.032,.066),brass,lip);
	ALBEDO=mix(mix(steel,vec3(.127,.173,.242),border),tint,glass*.43*filled);
	ROUGHNESS=.296;
	METALLIC=.369+.267*lip;
	SPECULAR=.456;
	vec3 white=vec3(.78,1.,1.);
	vec3 lit=mix(tint,white,.133+.63*crest);
	EMISSION=glass*(lit*(.067+filled*(.827+.595*power+.77*wave*power+surge))+white*.693*crest);
}
