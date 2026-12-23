shader_type spatial;
render_mode unshaded;
// Concentric grooves below a clear, curved meniscus. Local coordinates keep
// the iris attached to the eye as the gimbal tracks the player.
uniform float aspect=1.;
uniform float anticipation=0.;
uniform float spent=0.;
uniform float grooves=21.;
uniform vec3 secondary:source_color=vec3(1.,.51,.18);
varying vec3 pos;
void vertex(){pos=VERTEX*2.;}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec2 p=pos.xy;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float pupil=length(vec2(p.x*aspect,p.y))*(1.-.286*anticipation+.21*spent);
	float antialias=clamp(fwidth(pupil),.011,.14);
	vec3 cold=vec3(.029,.013,.043);
	vec3 red=vec3(1.67,.042,.022);
	float glow=1.-smoothstep(.338,.912,r);
	float spoke=pow(.5+.5*cos(grooves*(a+.22*r)),4.)*(1.-smoothstep(.048,.1,fwidth(r)));
	vec3 col=mix(vec3(.33,.004,.023),red,glow+.183*spoke);
	col+=vec3(.587,.148,.019)*exp(-abs(pupil-.476)*15.5);
	col+=vec3(.86,.119,.021)*exp(-abs(r-.816)*28.);
	col=mix(col,cold,1.-smoothstep(.394-antialias,.408+antialias,pupil));
	col+=vec3(1.,.323,.048)*exp(-abs(pupil-.421)*47.);
	float hud=1.-smoothstep(.148-antialias,.17+antialias,pupil);
	col+=hud*vec3(3.38,1.05,.265);
	float condense=exp(-abs(r-.82+anticipation*.58)*28.);
	col+=vec3(1.,.51,.037)*(1.38*condense+.33*spoke)*anticipation;
	col*=1.-.51*spent;
	float glass=smoothstep(.193,.863,p.y+p.x*.18);
	col+=glass*(vec3(.037,.081,.204)+secondary*.187);
	col+=smoothstep(.34,.38,p.y-.216*p.x)*(.046+.092*secondary);
	col+=exp(-abs(r-.942)*36.)*secondary*.169;
	vec3 refl=reflect(-VIEW,n);
	col+=pow(max(0.,dot(refl,normalize(vec3(-.386,.377,.64)))),51.)*vec3(.526,.769,1.204);
	float key=length((p-vec2(-.331,.386))*vec2(.919,1.1));
	col+=vec3(2.28,2.4,1.92)*(1.-smoothstep(.126,.184,key));
	col+=vec3(2.1,1.3,1.7)*(1.-smoothstep(.049,.097,length(p+vec2(.127,-.556))));
	ALBEDO=col;
}
