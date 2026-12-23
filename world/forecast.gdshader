shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color;
uniform bool arrival=false;
uniform int mode=0;
uniform float charge=0.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float a=abs(atan(local.x,local.z));
	float fraction=a/3.14159265;
	float marker=1.-smoothstep(.04,.087,abs(fraction-charge));
	float hot=1.-smoothstep(charge,charge+.052,fraction);
	float n=mode==3 ? 10. : (mode==4 ? 2. : 5.);
	float tooth=smoothstep(.48,.91,cos(a*n));
	vec3 cold=vec3(.69,.049,.013);
	vec3 red=vec3(1.37,.169,.052);
	vec3 amber=vec3(1.54,.913,.249);
	vec3 ink=mix(cold,red,.218*tooth+.765*hot);
	ink=mix(ink,amber,.877*marker+.143*tooth*hot);
	if(arrival)ink=mix(tint,vec3(1.,.9,.61),.129+.49*tooth);
	ALBEDO=ink*(.65+.35*abs(dot(NORMAL,VIEW)));
}
