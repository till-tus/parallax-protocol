shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec3 hue : source_color=vec3(0.38,0.73,1.);
uniform float strength=1.;
uniform float aperture=0.;
varying vec3 local_p;
varying flat vec3 local_eye;
void vertex(){
	local_p=VERTEX;
	local_eye=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float f=pow(clamp(1.0-abs(dot(n,VIEW)),0.,1.),2.);
	vec2 bend=vec2(n.x,-n.y)*0.027+0.006*local_p.xy;
	vec3 ray=textureLod(screen,SCREEN_UV+bend,1.15).rgb;
	ray.r=textureLod(screen,SCREEN_UV+bend*1.35,1.15).r;
	ray.b=textureLod(screen,SCREEN_UV+bend*0.68,1.15).b;
	vec3 q=reflect(-VIEW,n);
	float v=q.y+q.x*0.2+local_p.y*0.11;
	vec3 ice=mix(hue*0.073,hue*0.68,clamp(0.51+v*0.66,0.,1.));
	vec3 spectral=0.5+0.5*cos(6.2832*(vec3(0.2,0.44,0.72)+v*0.59+q.z*0.3));
	float ridge=pow(max(0.,1.-abs(v+0.15)*3.2),6.);
	float shard=step(0.,local_p.x*0.7+local_p.y*0.43-0.18);
	ice+=spectral*(0.084+0.071*shard)+ridge*vec3(0.71,0.92,1.4);
	ice+=vec3(0.65,0.98,1.12)*f*1.57;
	float glint=pow(max(dot(q,normalize(vec3(-0.25,0.28,1.))),0.),14.0);
	ice+=vec3(1.,0.9,0.63)*glint*0.31;
	vec3 facets=.39+.33*cos(6.283*vec3(.0,.13,.43)+1.4*local_p.y);
	float facetB=step(.73,abs(local_p.x*.51+local_p.y*.271));
	float facetC=step(0.,-.73*local_p.x+.79*local_p.y+.134);
	float mult=mix(.76,1.13,facetC)*mix(.91,1.08,facetB);
	ice=mix(ice,ice*mult+facets*.086,.78);
	ice+=vec3(.103,.078,.395)*clamp(q.y*.66+.47,0.,1.);
	// Internal reflections are locked to the optical solid. An observer
	// circling it sees grazing iridescence move across the deeper facets.
	if(aperture>0.){
		vec3 u=local_p/aperture;
		vec3 view_ray=normalize(local_eye-local_p);
		vec2 layer=u.xy-view_ray.xy*(.28+u.z*.344);
		float face=layer.x*.489+layer.y*.825;
		float fold=smoothstep(-.012,.013,face+.21);
		float cut=smoothstep(-.006,.006,layer.x*-.66+layer.y*.34+.051);
		float caustic=exp(-abs(face+.209)*111.);
		float edge_echo=exp(-abs(1.0-abs(layer.x)*1.82-layer.y)*26.);
		vec3 spectrum=.55+.45*cos(vec3(.34,2.45,4.2)+layer.y*7.07+q.x*3.1);
		ice*=.878+.104*fold+.078*cut;
		ice+=(caustic*.161+edge_echo*.386)*spectrum;
		ice+=vec3(.11,.174,.37)*(.22+.39*fold+.35*cut)+.05*spectrum;
		ray=mix(ray,textureLod(screen,SCREEN_UV+vec2(bend.x,-bend.y)*1.85,1.49).rgb,.39);
	}
	vec3 col=mix(ice,ray,aperture>0. ? .193 : .16);
	if(aperture>0.)col=col*vec3(.716,.819,1.09)/(vec3(1.)+col*.11);
	ALBEDO=col*strength;
	ALPHA=aperture>0. ? .907 : .85;
}
