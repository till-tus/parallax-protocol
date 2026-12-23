shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float charge=1.;
uniform float phase=0.;
uniform vec3 tint : source_color=vec3(.39,.92,1.);
uniform bool ice;
varying vec3 local_p;
void vertex(){local_p=VERTEX;}
void fragment(){
	float edge=1.-abs(dot(NORMAL,VIEW));
	if(ice){
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		float cut=max(0.,dot(n,normalize(vec3(-.69,.67,.91))));
		float band=exp(-abs(local_p.y+local_p.z*.147-.089)*31.);
		float r=pow(1.-abs(dot(n,VIEW)),2.3);
		ALBEDO=tint*(.66+.77*r)+vec3(.49,.59,.63)*(cut+band);
		ALPHA=(.059+.126*cut+.32*r+.14*band)*charge;
	}else{
		float u=UV.x;
		float v=UV.y;
		float cell=fract(u*30.);
		float ring=exp(-abs(v-phase)*87.);
		float seal=exp(-abs(v-.995)*44.);
		float grid=step(.94,cell)*.188+step(.924,fract(v*9.))*.077;
		float pin=step(.61,sin(u*75.398))*(1.-smoothstep(.0,.084,abs(v-phase)));
		float mask=1.-smoothstep(.11,.91,abs(v-phase));
		ALBEDO=tint*(.68+edge*.53+grid)+vec3(.834,.61,.41)*(ring+seal+pin*.614);
		ALPHA=charge*(.974*ring+seal*.324+mask*(.071+grid+.172*edge+pin*.391));
	}
}
