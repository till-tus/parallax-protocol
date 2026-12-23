shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform float phase=-1.;
uniform float charge : hint_range(0.,1.)=1.;
varying vec3 point;

// Advect a cell field over a sphere without a UV pole or a seam.
// The thin, bright filaments are confined to the borders of molten cells.
float hash(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec3 p){
	vec3 i=floor(p);
	vec3 u=fract(p);
	u=u*u*(3.0-2.0*u);
	vec3 s=vec3(0.,1.,0.);
	return mix(
		mix(mix(hash(i),hash(i+s.yxx),u.x),mix(hash(i+s.xyx),hash(i+s.yyx),u.x),u.y),
		mix(mix(hash(i+s.xxy),hash(i+s.yxy),u.x),mix(hash(i+s.xyy),hash(i+s.yyy),u.x),u.y),
		u.z);
}

void vertex(){
	point=normalize(VERTEX);
	float a=sin(dot(point,vec3(8.,4.,11.))+(phase<0.?TIME:phase)*1.72);
	float b=sin(dot(point,vec3(-7.,-9.,5.))+(phase<0.?TIME:phase)*1.28);
	VERTEX+=NORMAL*a*b*.004;
}

void fragment(){
	vec3 p=normalize(point);
	float t=(phase<0.?TIME:phase)*.41;
	float k=2.*noise(p*2.7+vec3(t*.23,-t*.54,.5))-1.;
	float swirl=p.y*2.+t*.42+k*1.06;
	p.xz=mat2(vec2(cos(swirl),sin(swirl)),vec2(-sin(swirl),cos(swirl)))*p.xz;
	vec3 q=p*4.85+vec3(k,-t,k);
	float b=noise(q);
	float s=noise(q*2.27+b*1.33);
	float c=noise(q*6.92+s*1.08+vec3(.0,t*.73,.0));
	float gran=.56*b+.29*s+.15*c;
	float shell=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float vein=1.-smoothstep(.005,.061,abs(gran-.496));
	float heat=smoothstep(.15,.826,gran+.17*k);
	vec3 sun=mix(vec3(.481,.016,.006),vec3(1.71,.211,.024),heat);
	sun+=vec3(.92,.44,.056)*vein*(.27+c);
	sun+=vec3(1.62,1.15,.316)*pow(heat,5.);
	sun+=vec3(1.21,.61,.081)*pow(shell,2.1);
	sun+=vec3(1.4,1.4,.849)*pow(shell,7.);
	ALBEDO=sun*mix(.19,1.,charge);
}
