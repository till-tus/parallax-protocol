uniform vec3 tanks[4];
uniform int circuits=0;
float temperature(vec2 p){
	float hot=10000.;
	float cold=10000.;
	for(int i=0;i<4;i++){
		if(i>=circuits)break;
		vec3 anchor=tanks[i];
		vec2 delta=p-anchor.xy;
		float distance_squared=dot(delta,delta);
		if(anchor.z>0.)hot=min(hot,distance_squared);
		else cold=min(cold,distance_squared);
	}
	return (sqrt(cold)-sqrt(hot))*.5;
}
