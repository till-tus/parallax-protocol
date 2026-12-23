shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

// Threats keep a solid, dark outer boundary against the pale sky and
// a warm center against the darker hull. The core cut tells the payload.
uniform int payload=0;
uniform float gain=1.;
varying vec2 p;
void vertex(){p=VERTEX.xy*2.;}
float fill(float dist,float aa){
	return 1.-smoothstep(-aa,aa,dist);
}
void fragment(){
	vec2 xy=p;
	float d=length(xy);
	float a=clamp(.431*length(fwidth(xy)),.004,.128);
	float details=1.-smoothstep(.056,.118,a);
	float angle=atan(xy.y,xy.x+.00001);
	vec3 burn=vec3(1.71,.016,.063);
	vec3 core=vec3(2.07,1.237,.461);
	float cut=d-.404;
	float accent=0.;
	// 1 relay, 2 ember, 3 current, 4 rebounding, 5 split, 6 shard,
	// 7 frost, 8 satellite, 9 curving eclipse.
	if(payload==1){
		cut=max(abs(p.x),abs(p.y))-.346;
		accent=fill(abs(d-.676)-.036,a)*.613;
	}else if(payload==2){
		burn=vec3(1.87,.107,.013);
		cut=length(vec2(xy.x*(1.+xy.y*.6),xy.y*.77))-.38;
	}else if(payload==3){
		float zig=abs(xy.x-.51*xy.y+.139*sign(xy.y));
		cut=max(zig-.207,d-.534);
		core=vec3(1.76,1.57,1.08);
	}else if(payload==4){
		float slash=abs(abs(dot(xy,vec2(.714,.70)))-.178);
		cut=max(slash-.11,d-.491);
		burn=vec3(1.48,.027,.207);
	}else if(payload==5){
		cut=d-.393-.154*cos(3.*angle+1.57);
		burn=vec3(1.63,.02,.194);
	}else if(payload==6){
		cut=abs(xy.x)*1.59+abs(xy.y)*.79-.511;
	}else if(payload==7){
		core=vec3(1.32,1.89,2.);
		cut=d-.381-.079*cos(6.*angle);
		accent=fill(abs(d-.66)-.04,a)*.55;
	}else if(payload==8){
		accent=fill(abs(d-.648)-.039,a)*.65;
	}else if(payload==9){
		core=vec3(2.03,.86,.29);
		cut=max(d-.611,.559-length(xy+vec2(.239,.039)));
		burn=vec3(1.37,.024,.118);
	}
	float radial=1.-smoothstep(.42,.89,d);
	vec3 dark=vec3(.113,.0016,.024);
	vec3 shell=burn*(.736+.296*xy.y+.263*radial)+vec3(.141,.002,.003);
	shell=mix(shell,vec3(.583,.014,.026),smoothstep(.675,.894,d));
	float bright=fill(mix(d-.399,cut,details),a);
	vec3 fire=mix(shell,core,bright)+core*(.227*radial+accent*details);
	float glint=length((xy-vec2(-.364,.468))*vec2(.68,1.32));
	float pin=length(xy-vec2(-.103,.667));
	fire+=vec3(1.05,.48,.41)*details*(fill(glint-.115,a)+fill(pin-.049,a));
	vec3 col=mix(dark,fire*gain,fill(d-.845,a));
	col+=vec3(.67,.185,.092)*exp(-abs(d-.959)*55.)*max(0.,-.5*xy.x+.75*xy.y)*details;
	ALBEDO=col;
}
