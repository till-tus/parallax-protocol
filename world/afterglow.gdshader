shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;

uniform float time=0.;
uniform float duration=.5;
uniform float span=1.;
uniform float intensity=1.;
uniform float clock=0.;
uniform int event_id=0;
uniform vec3 tint : source_color;
varying vec3 glow;
varying float fade;
varying float form;

void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	float root=6.283185*r.x+clock;
	float elev=r.y*2.-1.;
	float ax=sqrt(max(0.,1.-elev*elev));
	vec3 dir=vec3(cos(root)*ax,elev,sin(root)*ax);
	float t=clamp((time/duration-.117*r.z)*(.94+r.w*.515),0.,1.);
	float fraction=1.-pow(max(0.,1.-t),3.);
	float width=.104;
	float height=.501;
	float distance_from_origin=span*(.21+.89*r.w);
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec3 p=origin;
	float opacity=1.;
	form=0.;
	if (event_id==1){
		// Subpixel hot metal becomes short, bright lines.
		dir.y=abs(dir.y)-.16;
		p+=dir*(.01+distance_from_origin*fraction);
		p.y-=span*t*t*.42;
		width=.084;
		height=.43;
	}else if (event_id==2){
		// Light collapses onto a forming body in the containment field.
		p+=dir*distance_from_origin*(1.-t*t);
		width=.099;
		height=.16+1.12*t*t;
		opacity=smoothstep(.0,.32,t);
	}else if (event_id==3){
		float a=root+t*(.81+.35*r.z);
		dir=vec3(sin(a),.106*cos(a*3.+clock),cos(a));
		p+=dir*(distance_from_origin*1.35*fraction+.06);
		p.y+=span*t*(.14+.57*r.y);
		width=.13;
		height=.62;
	}else if (event_id==4){
		// Curls of ionized vapor inside the shock front.
		p+=dir*distance_from_origin*(.07+.78*fraction);
		p.y+=span*t*t*.518;
		form=1.;
		width=.49+.96*span*t;
		height=width;
		opacity=.40*(1.-t);
	}else if (event_id==5){
		// Lattice reconstruction after health, reload and charm effects.
		p+=dir*span*(.34+.42*r.z);
		p.y+=t*span*1.33;
		width=.075;
		height=.481;
		dir=vec3(0.,1.,0.);
		opacity=sin(3.14159*t);
	}else if (event_id>=6){
		// Different reactions to a loss of containment. Articulated parts
		// follow the same motion on the CPU. These fine glints carry it
		// across long sightlines where most of the real parts are subpixel.
		float len=distance_from_origin*(.129+.909*fraction);
		p+=dir*len;
		width=.084;
		height=.73;
		if(event_id==6){
			p.y+=span*(.218*t-.436*t*t);
			if(r.w>.673){form=2.;width=.48;height=.48;}
		}else if(event_id==7){
			float a=4.37*t+root;
			vec3 arc=vec3((r.y>.5?1.:-1.)*(.44+.157*cos(a)),.26*sin(a),.22*cos(a));
			p=mix(p,origin+span*arc,smoothstep(.22,.71,t));
			dir=normalize(arc);
			width=.068;height=.63;
		}else if(event_id==8){
			float a=root+t*1.74;
			dir=vec3(cos(a)*ax,abs(elev),sin(a)*ax);
			p=origin+dir*len*.921;
			p.y+=t*t*span*.69;
			dir=normalize(mix(dir,vec3(0.,1.,0.),t));
			if(r.w>.731){form=1.;width=.53;height=width;opacity=.42;}
		}else if(event_id==9){
			p.y+=span*(.198*t-.517*t*t);
			width=.132;height=.573;
			if(r.y>.64){form=2.;width=.324;height=.324;}
		}else if(event_id==10){
			float a=root+t*3.4;
			vec3 tangent=vec3(-sin(a),.32,cos(a));
			p=origin+len*vec3(ax*cos(a),elev*.46,ax*sin(a));
			p.y+=span*t*.651;
			dir=mix(dir,tangent,smoothstep(.0,.13,t));
			width=.091;height=1.13;
		}else if(event_id==11){
			float beat=floor(r.y*3.);
			float front=(.6+beat*.217)*fraction;
			p=origin+span*front*vec3(cos(root),.179*sin(3.*root)+.261*(beat-1.),sin(root));
			p.y+=span*.124*sin(9.*t+beat);
			dir=vec3(-sin(root),0.,cos(root));
			width=.101;
			height=.87;
		}else{
			float a=root+t*t*4.;
			p=origin+len*(1.-smoothstep(.294,.95,t))*vec3(cos(a)*ax,ax*sin(a),elev*.49);
			dir=vec3(-sin(a),cos(a),0.);
			height=1.093;
			width=.102;
			opacity=1.-smoothstep(.59,.913,t);
		}
	}else{
		p+=dir*(.048+distance_from_origin*fraction);
		p.y+=span*(.167*t-.44*t*t);
		if(r.z>.66){
			form=2.;
			width=.54;
			height=.54;
		}
	}
	vec3 eye=(VIEW_MATRIX*vec4(p,1.)).xyz;
	vec2 hint=(VIEW_MATRIX*vec4(dir,0.)).xy;
	vec2 axis=normalize(hint+vec2(.0003));
	vec2 cross_axis=vec2(axis.y,-axis.x);
	float taper=1.-t*t;
	// Fade with the emitter center in view space before expanding its quad.
	float depth=max(0.,-eye.z);
	float scale=(.68+.72*r.z)*clamp(pow(span,.55),.55,1.82);
	scale*=smoothstep(.12,1.84,depth);
	eye.xy+=scale*(VERTEX.x*width*taper*cross_axis+VERTEX.y*height*(form>.5?taper:1.-.84*fraction)*axis);
	fade=opacity*intensity*min(1.,t*41.)*(1.-smoothstep(.28,1.,t))*smoothstep(.26,1.95,depth);
	glow=mix(tint,vec3(1.,.88,.59),step(.79,r.y))*(1.61+1.23*r.z);
	POSITION=PROJECTION_MATRIX*vec4(eye,1.);
}

void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float envelope=1.-smoothstep(.56,1.0,abs(p.y));
	float light=exp(-5.3*p.x*p.x)*envelope*(1.-.54*UV.y);
	if (form>1.5){
		float edge=abs(p.x*p.y);
		light=(1.-smoothstep(0.,.062,edge))*(1.-smoothstep(.17,.95,r))+.55*exp(-16.*r*r);
	}else if (form>.5){
		light=exp(-4.9*r*r);
	}
	ALBEDO=glow;
	ALPHA=light*fade;
}
