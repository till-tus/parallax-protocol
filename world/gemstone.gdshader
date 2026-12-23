shader_type spatial;
render_mode cull_disabled, unshaded;
// Dense optical material in the moving bodies. The reflecting facets need
// their own depth so a rear face never draws through the expression.
uniform vec3 hue : source_color=vec3(.18,.72,.92);
varying vec3 local;
varying vec3 plane;
void vertex(){
	local=VERTEX;
	plane=NORMAL;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float view=abs(dot(n,VIEW));
	float edge=pow(1.-view,3.);
	vec3 r=reflect(-VIEW,n);
	float v=r.y*.697+r.x*.279+r.z*.116;
	float lobe=dot(plane,vec3(.43,.695,.394));
	float side=smoothstep(-.38,.71,lobe*.776+v*.63+.36*local.y);
	vec3 spec=.5+.5*cos(vec3(.58,2.38,4.71)+v*3.58+local.y*2.+plane.z*4.);
	float reflection=pow(max(0.,dot(r,normalize(vec3(-.72,.27,.54)))),14.);
	float line1=exp(-abs(v-.456+local.y*.135)*18.);
	float line2=exp(-abs(v+.212+.071*local.x)*46.);
	vec3 blue=vec3(.009,.027,.077);
	vec3 pink=vec3(.38,.206,.576);
	vec3 deep=blue+hue*vec3(.124,.146,.291);
	vec3 clear=hue*vec3(.728,.874,.981)+vec3(.079,.114,.092);
	vec3 base=mix(deep,clear,side);
	float layer=dot(local,vec3(.378,.492,.66))+.296*lobe;
	base=mix(base,base*.622+pink*.23,smoothstep(.02,.052,layer));
	base+=hue*.12*smoothstep(.29,.329,layer);
	base+=spec*(.069+.26*edge+.086*side)+vec3(.292,.685,1.)*edge;
	base+=vec3(.8,.92,1.)*(line1*.136+line2*.47+reflection*.39);
	ALBEDO=base;
}
