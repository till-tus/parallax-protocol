shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Warmth at the pad, a thin cooler nail bed, and a soft red terminator.
// UVs follow the knuckle sweep so the blush stays put when the grip turns.
uniform vec3 complexion : source_color;
uniform bool fingernail=false;
uniform float pressure=0.;
void fragment() {
	vec3 n=normalize(NORMAL);
	float view=max(0.,dot(n,VIEW));
	float rim=pow(1.-view,2.4);
	float pad=smoothstep(.35,.91,UV.x);
	float under=1.-smoothstep(-.92,.44,n.y);
	vec3 rose=vec3(1.,.674,.642);
	vec3 flesh=complexion*mix(vec3(1.,.97,.958),rose,.28*pad+.33*under+.22*rim);
	// Capillary colour along the finger pad changes subtly under load.
	float contact=smoothstep(.52,.92,UV.x)*(1.-smoothstep(.88,1.,UV.x));
	float tissue=pow(clamp(.5-.5*n.y,0.,1.),1.8);
	flesh*=mix(vec3(1.),vec3(1.038,.929,.874),tissue*pad);
	flesh=mix(flesh,complexion*vec3(1.09,1.062,1.04),contact*.299*pressure);
	float sheen=0.;
	if (fingernail) {
		float face=1.-abs(UV.y*2.-1.);
		float cuticle=smoothstep(0.,.20,face)*smoothstep(.0,.11,UV.x);
		float moon=1.-smoothstep(.12,.25,UV.x+.22*(1.-face));
		float edge=smoothstep(.81,.928,UV.x+.073*(1.-face));
		flesh=mix(flesh*vec3(.77,.47,.47),mix(flesh,vec3(.82,.397,.288),.24),cuticle);
		flesh=mix(flesh,vec3(.972,.721,.558),.22*edge+.11*moon);
		sheen=cuticle;
	}
	ALBEDO=flesh*vec3(.90,.823,.866)*mix(.91,1.,smoothstep(-.4,.4,n.y));
	SPECULAR=.285+sheen*.217;
	ROUGHNESS=.477-sheen*.193;
	EMISSION=vec3(.164,.038,.023)*rim*(.34+1.51*complexion.r)+flesh*vec3(.12,.038,.024)*under;
	RIM=.177;
	RIM_TINT=.85;
}
