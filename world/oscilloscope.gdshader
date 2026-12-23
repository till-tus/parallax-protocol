shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec3 ink : source_color=vec3(.21,.91,1.);
uniform vec3 contrast : source_color=vec3(1.,.61,.3);
uniform float phase=0.;
uniform float charge=1.;
uniform float fault=0.;
uniform float mode = 0.0;
varying float offset;

void vertex(){
	offset=dot(MODEL_MATRIX[3].xz, vec2(.63,1.31));
}

float line(float d,float w,float aa){
	return 1.0-smoothstep(w-aa,w+aa,abs(d));
}
float box(vec2 p,vec2 size,float a){
	return 1.-smoothstep(-a,a,max(abs(p.x)-size.x,abs(p.y)-size.y));
}
void fragment(){
	vec2 p=(UV-.5)*vec2(2.,-1.);
	float t=phase+offset;
	float aa=clamp(fwidth(p.y)*.71,.003,.032);
	vec2 grid=abs(fract(p*8.-.5)-.5);
	float lattice=line(min(grid.x,grid.y),.016,aa*6.);
	vec3 col=vec3(.004,.012,.03)+ink*(.015+.054*lattice);
	float center=line(p.y,.005,aa);
	float detail=0.;
	float major=0.;
	if (mode<.5){
		float freq=.5+.4*cos(t*.81);
		float y=.19*sin((8.+2.*freq)*p.x+t*2.7)+.09*sin(22.*p.x-t*1.63);
		y+=fault*.113*cos(t*9.+p.x*29.41);
		float d=p.y-y;
		float y2=.111*sin(7.*p.x-t*2.)+.213*sin(3.*p.x+t*1.5);
		major=line(d,.012,aa*2.2)+.18*exp(-abs(d)*19.);
		detail=line(p.y-y2,.007,aa*1.52)*.77;
		center+=line(p.x-fract(t*.27)*2.+1.,.004,aa)*1.3;
	}else if (mode<1.5){
		vec2 q=p+vec2(.34,0.);
		float r=length(q);
		float a=atan(q.y,q.x);
		float b=mod(t*1.7-a,6.28318);
		float beam=exp(-b*1.47)*(1.0-smoothstep(.34,.355,r));
		float ticks=step(.49,cos(40.*a));
		major=.7*line(r-.336,.009,aa)+.56*line(r-.224,.005,aa)+.64*beam;
		major+=ticks*line(r-.391,.017,aa);
		major+=box(q-.24*vec2(cos(t),sin(t)),vec2(.026),aa);
		float stepY=floor(p.y*8.);
		float h=.41+.28*sin(stepY*4.-t);
		if (p.x>.26){
			detail=box(vec2((p.x-.27)-h*.5,fract(p.y*8.)*.125-.0625),vec2(h*.5,.014),aa);
		}
		center+=line(q.x,.005,aa);
	}else{
		float x=floor(p.x*11.)/11.;
		float v=.07+.21*abs(sin(t+x*2.))+abs(.17*cos(x*8.6-t*2.));
		float bar=step(abs(fract(p.x*11.)-.5),.33);
		float amp=abs(p.y);
		detail=bar*line(amp-v,.009,aa*1.4);
		major=bar*step(amp,v-.031)*(.53+.41*step(.23,fract(p.y*23.)));
	}
	float trim=box(p,vec2(.943,.4),aa);
	col+=(ink*(.19*center+1.23*major)+contrast*.99*detail)*trim;
	col+=mix(ink,contrast,.69*fault)*box(p-vec2(-.917+.511*charge,.431),vec2(.511*charge,.019),aa)*.973;
	float ticks=step(.51,cos((p.x+.919)*69.115));
	col+=contrast*box(p-vec2(-.41,.431),vec2(.511,.014),aa)*ticks*.52;
	col=mix(col,col.rbg,.22*fault);
	col+=contrast*box(p-vec2(.809,.435),vec2(.086,.015),aa);
	col*=.89+.11*smoothstep(.2,.8,sin(UV.y*419.));
	col+=vec3(.1,.15,.23)*pow(1.-UV.y,5.);
	ALBEDO=col;
}
