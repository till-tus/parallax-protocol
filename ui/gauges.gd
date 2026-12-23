extends "res://ui/paint.gd"

# Small enamel instruments use the symbols etched on the chamber walls.
# Everything is measured in the same logical coordinates as the sight.
const BRIGHT_EDGE=Color("cadcf577")
const MIDNIGHT=Color("07152cef")
const FACE=Color("192d4ae4")
const SMOKED=Color("081a32b2")
const NEEDLE=Color("e8fffe")

func shell_rect(r:Rect2,tint,cut:float=12.,opacity:float=1.):
	# A shaded bezel, strong enough for text even against a white wall.
	var a=r.position
	var b=r.end
	var points=PackedVector2Array([a,Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b,Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut)])
	var fill=alpha(Color("08162de0"),opacity)
	var top=alpha(Color("1d304be8").lerp(hex(tint),.052),opacity)
	draw_polygon(points,PackedColorArray([top,top,top,fill,fill,fill]))
	points.append(a)
	draw_polyline(points,alpha(BRIGHT_EDGE,opacity*.715),1.6,true)
	line(a+Vector2(.9,1),a+Vector2(minf(48.,r.size.x*.37),1),alpha(tint,opacity*.81),2.)

func lens(p:Vector2,hue,ready:bool):
	dot(p,44,Color("071328eb"))
	arc(p,43.5,1.,BRIGHT_EDGE,1.3)
	arc(p,39.,1.,Color("3a4b64"),4.6)
	dot(p,34.4,Color("0a192fd9"))
	arc(p,33.6,.374,alpha(PALE,.256),1.15,-2.636)
	if ready:
		halo(p+Vector2(0,-2),34,alpha(hue,.169))
		arc(p,33.6,.232,alpha(hue,.314),1.4,.861)

func pip(p:Vector2,hue,earned:bool):
	if earned:
		gem(p,4.2,hue)
		gem(p-Vector2(0,.69),1.78,NEEDLE)
	else:gem(p,3.8,alpha(PALE,.656),false,1.25)

func band(p:Vector2,start:float,length:float,fraction:float,col,bright:bool):
	if fraction<=.0001:return
	var progress=length*clampf(fraction,.0,1.)
	arc(p,39.,progress,alpha(col,.2),7.4,start)
	arc(p,39.,progress,col,4.84,start)
	if fraction<.999 and bright:
		var head=p+Vector2.from_angle(start+TAU*progress)*39.
		dot(head,3.5,NEEDLE)
		halo(head,8.,alpha(NEEDLE,.24))

# A single turn of the indicator confirms a charge. Its two marks settle
# back into the dial without a full disc flash, or disappear at zero motion.
func recovered(p:Vector2,hue,remaining:float,lane:int=-1):
	if remaining<=.0:return
	var motion=main.profile.config.motion
	if motion<=.001:return
	var u=1.-clampf(remaining/.51,0.,1.)
	var a=sin(PI*u)*motion
	var start=-PI*.5+PI*maxi(0,lane)
	var sweep=PI if lane>=0 else TAU
	var phase=start+sweep*(1.-pow(1.-u,2.))
	var span=minf(.26,(phase-start)/TAU)*(.43+.57*a)
	var col=hex(hue).lerp(NEEDLE,.74)
	if span>.001:
		arc(p,39.,span,alpha(col,.76*a),5.41,phase-span*TAU)
		arc(p,45.41,span*.57,alpha(col,.91*a),1.81,phase-span*PI*1.14)
		dot(p+Vector2.from_angle(phase)*39.,2.86,alpha(NEEDLE,a))

func badge_frame(p:Vector2,hue):
	dot(p,32,MIDNIGHT)
	dot(p,27,Color("172e47"))
	halo(p,27,alpha(hue,.111))
	arc(p,29.,1.,Color("91a6b981"),1.1)
	arc(p,30.,.193,hue,2.4,-2.87)
	arc(p,30.,.193,hue,2.4,.271)
	for s in [-1,1]:
		line(p+Vector2(s*24,0),p+Vector2(s*32,0),hue,1.62)
		dot(p+Vector2(0,27*s),1.67,YELLOW)
