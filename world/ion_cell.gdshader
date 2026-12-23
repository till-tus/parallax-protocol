shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The changing angle of the vein under the jacket separates the glass
// surface from the source. Its luminous length follows real charge.
uniform vec3 ion : source_color=vec3(.13,.87,1.);
uniform float power=.85;
uniform float charge=1.;
uniform float length=.3;
uniform float phase=0.;
uniform float discharge=-1.;
uniform float tuning=0.;
uniform float response=0.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float u=local.y/max(length,.001)+.5;
	float a=atan(local.z,local.x);
	float v=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float inner=pow(v,3.8);
	float refract_a=a+.07*sin(9.*u-phase)*v;
	float axial=pow(max(0.,cos(refract_a*8.+u*1.1)),24.);
	float stripe=1.-smoothstep(.004,.033,abs(fract(u*6.+.5)-.5));
	float shift=smoothstep(.037,.193,u)*(1.-smoothstep(.805,.969,u));
	float band=exp(-abs(fract(u*1.06+phase*.412)-.5)*18.);
	float level=1.-smoothstep(charge,charge+.032,1.-u);
	float coil=pow(max(0.,cos(u*33.+refract_a*2.+phase*3.1)),15.)*inner;
	float flow=.52+.48*cos(refract_a*3.17+u*5.6-phase*1.3);
	vec3 col=mix(ion*.023,ion*.151,shift);
	float rim=pow(1.-v,2.4);
	vec3 reflected=reflect(-VIEW,NORMAL);
	float white=pow(max(0.,1.-abs(.49-reflected.y-.09*reflected.x)*2.65),3.);
	float glint=pow(max(0.,1.-abs(reflected.y+.24)*4.),3.);
	float gleam=pow(max(0.,1.-abs(.82-reflected.y+.09*reflected.x)*8.),3.);
	// The pulse runs from the breech toward the muzzle. Both the
	// return and outgoing coils are visible through the jacket.
	float dx=u+discharge-1.;
	float site=exp(-19.*abs(dx));
	float wake=exp(-4.3*abs(dx))*smoothstep(-.02,.08,dx);
	float twist=pow(max(0.,cos(3.*a+27.*u+phase*5.7)),15.);
	float spiral=pow(max(0.,cos(2.*a-u*17.+phase*2.7)),18.);
	vec3 core=mix(ion,vec3(1.),.63);
	vec3 current=ion*(.085+.35*axial+.82*rim+.145*stripe+.227*band+.141*shift+.97*inner+.49*flow*inner);
	current+=core*(.41*stripe+.16*band+.124*axial+.753*rim+.74*coil);
	current*=power*(.083+.917*level)*(.62+.38*shift);
	current+=response*shift*(core*site*(.58+.42*inner)+ion*(wake*.42+twist*site));
	current+=tuning*(.43+.57*level)*(vec3(1.,.56,.116)*(.108+.76*spiral)+core*rim*.271);
	current+=vec3(.86,.95,1.)*(.44*white+.12*glint+.57*gleam)*shift;
	ALBEDO=col*.24+vec3(.001,.006,.014);
	ROUGHNESS=.115;
	METALLIC=.46;
	SPECULAR=.62;
	EMISSION=current;
}
