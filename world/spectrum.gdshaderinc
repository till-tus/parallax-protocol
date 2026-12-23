// Linear-light samples for the collimated arc, from violet to red.
vec3 spectral_colour(float height) {
	float x=clamp(height*.5+.5,0.,1.)*6.;
	vec3 c=vec3(.51,.045,1.56);
	c=mix(c,vec3(.074,.21,1.81),smoothstep(.0,1.21,x));
	c=mix(c,vec3(.022,1.22,1.81),smoothstep(.94,2.1,x));
	c=mix(c,vec3(.049,1.34,.32),smoothstep(1.95,3.18,x));
	c=mix(c,vec3(1.75,1.33,.074),smoothstep(2.99,4.23,x));
	c=mix(c,vec3(1.78,.53,.057),smoothstep(4.02,5.27,x));
	c=mix(c,vec3(1.96,.11,.103),smoothstep(4.97,6.,x));
	return c;
}
