// The directional key enters from the port bow. All dimensions below use
// the same XZ scale, clerestory radius, lower bearing and sill as Station.
const vec3 LIGHT_PATH=vec3(.7469,-1.,.5036);
float upper_light(vec3 p,vec4 section){
	vec2 q=(p.xz-(section.z-p.y)*LIGHT_PATH.xz)/section.y;
	float r=length(q);
	if(r<.608 || r>.983)return 0.;
	float a=abs(fract(atan(q.x,q.y)*2.864789+.5)-.5);
	float d=clamp(.015+(section.z-p.y)*.001,.012,.04);
	float pane=smoothstep(.649-d,.668+d,r)*(1.-smoothstep(.926-d,.942+d,r));
	float beam=smoothstep(.013,.072+d,a);
	float penumbra=.27*(1.-smoothstep(.014,.116,abs(r-.745)));
	return (pane+penumbra)*beam;
}
float side_light(vec3 p,vec4 section){
	float distance_travelled=(p.x+17.26*section.x)/LIGHT_PATH.x;
	vec2 q=p.yz-LIGHT_PATH.yz*distance_travelled;
	float d=.046+.018*max(.0,distance_travelled);
	float between=smoothstep(section.w+.21-d,section.w+.27+d,q.x)*(1.-smoothstep(12.51-d,12.649+d,q.x));
	float side=1.-smoothstep(16.847,17.114,abs(q.y)/section.x);
	if(between*side<=0.)return 0.;
	float gap=abs(fract(q.y/(4.29*section.x)+.5)-.5);
	float upright=smoothstep(.012,.036+d*.136,gap);
	float blinds=1.-.274*(1.-smoothstep(.016,.14+d*.071,abs(gap-.238)));
	return between*side*upright*blinds*smoothstep(.0,.17,distance_travelled);
}
