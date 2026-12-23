shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec3 tint:source_color=vec3(.11,.18,.27);
uniform vec3 silk:source_color=vec3(.67,.73,.92);
uniform float brush=.38;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec3 p=local;
	vec3 n=normalize(NORMAL);
	float fresnel=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),2.);
	vec3 r=reflect(-VIEW,n);
	float v=r.y+.14*r.x;
	float c=dot(p,vec3(.19,.62,.23));
	float aa=fwidth(c);
	float grain=(.31*sin(c*157.)+.19*sin(c*207.+sin(c*6.))+.5*cos(c*631.))*(1.-smoothstep(.002,.021,aa));
	float warm=smoothstep(.02,.53,v);
	vec3 sky=mix(vec3(.135,.138,.26),silk,warm);
	float slab=pow(max(0.,1.-abs(.512-v)*3.3),2.);
	float strip=exp(-abs(v-.537)*48.);
	ALBEDO=tint*(1.+grain*.136*brush+.078*cos(c*8.373));
	METALLIC=.533;
	SPECULAR=.416;
	ROUGHNESS=.351+.049*grain*brush;
	EMISSION=sky*(.014+.031*slab+.029*strip)+fresnel*silk*.057;
}
