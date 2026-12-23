extends RefCounted

# A separate projection for each discipline. This is laid out in normalized
# coordinates so the same motifs work in the lab, crew bay and debrief.
const C=preload("res://game/catalog.gd")
const GOLD=Color("f7c680")
const WHITE=Color("fff7db")
const UP=Vector2.UP

static func plot(ui,center:Vector2,hero:int,radius:float,intensity:float):
	var accent=Color(C.HEROES[hero].light)
	var dye=Color(C.HEROES[hero].color)
	var sec=ui.now*ui.main.profile.config.motion
	var r=radius
	var p=center
	var k=intensity
	var wide=radius>200.
	var a=Color(accent,.31*k)
	var b=Color(dye,.24*k)
	var c=Color(GOLD,.47*k)
	var dim=Color(accent,.135*k)
	var white=Color(WHITE,.72*k)
	var line_w=clampf(r*.0045,.95,2.1)
	ui.halo(p,r*1.14,Color(dye,.57*k))
	ui.halo(p+r*Vector2(-.37,-.31),r*.86,Color(accent,.31*k))
	ui.halo(p+r*Vector2(.5,.18),r*.57,Color(GOLD,.226*k))
	ui.arc(p,r*.978,1.,dim,r*.047)
	ui.arc(p,r*.86,.345,c,line_w,-2.16)
	ui.arc(p,r*.83,.346,a,line_w,.44)
	match hero:
		0: # A twelve-sector split chronometer with a displaced second hand.
			for i in 12:
				var d=Vector2.from_angle(PI*i/6.)
				ui.line(p+d*r*.867,p+d*r*.951,c if i%3==0 else a,line_w*1.74)
				ui.gem(p+d*r*.926,r*.011,white)
			for i in 3:
				var u=Vector2.from_angle(-2.516+i*.098+floor(sec*.7)*PI/6.)
				ui.line(p,p+u*r*.945,[dim,a,c][i],line_w)
			for j in 3:
				var delta=sec*.076+PI*j*.6667
				ui.arc(p,r*.714,.275,a,line_w*2.,delta)
				ui.dot(p+Vector2.from_angle(delta)*r*.714,r*.0148,c)
		1: # Three ignition traces and a spray of molten material.
			for i in 3:
				var theta=TAU*i/3.+.083*sec
				var ring=p+Vector2.from_angle(theta)*r*.425
				ui.arc(ring,r*.484,1.,a,line_w*1.38)
				ui.arc(ring,r*.497,.211,c,line_w*1.6,theta-1.42)
			for i in 27:
				var v=Vector2.from_angle(i*2.39+.074)
				var u=fposmod(i*.316+sec*(.089+.02*(i%3)),1.)
				var end=p+v*r*(.513+.523*u)
				ui.line(end-v*r*(.044+.04*(i%4)),end,Color(GOLD,.58*k*sin(u*PI)),line_w)
				ui.dot(end,r*.0049,c)
		2: # Faceted wave shield.
			for i in 16:
				var theta=PI*i/8.
				var q=p+Vector2.from_angle(theta)*r*.845
				var poly=PackedVector2Array()
				for j in 6:poly.append(q+Vector2.from_angle(PI*j/3.+theta)*r*.175)
				ui.draw_colored_polygon(poly,Color(accent,(.049+.04*sin(sec*.83+i*3.13))*k))
				poly.append(poly[0])
				ui.draw_polyline(poly,a if i%3==0 else dim,line_w,true)
				if i%2==0:ui.gem(poly[0],r*.012,c)
		3: # A polar orbit precesses through the captive moons.
			for i in 4:
				var angle=-.408+i*PI*.25+.057*sec
				var orbit=elliptic(p,r*.997,r*.356,angle)
				ui.stroke_path(orbit,a if i%2 else c,line_w)
				var q=orbit[(i*12+int(sec*2.31))%64].lerp(orbit[(i*12+int(sec*2.31)+1)%64],fmod(sec*2.31,1.))
				ui.halo(q,r*.119,Color(accent,.54*k))
				ui.dot(q,r*.024,white)
		4: # Drifting crystal dendrites.
			for i in 14:
				var a0=PI*(.239*i+.069)+.019*sec
				var q=p+Vector2.from_angle(a0)*r*(.694+.299*fposmod(i*.721,1.))
				var rad=r*(.022+.067*fposmod(i*.63,1.))
				if i%3==1:
					ui.reaction_icon(q,hero,rad,a)
				else:
					ui.star(q,rad,white if i%2 else a,4,a0,.207)
					ui.halo(q,rad*2.4,Color(accent,.273*k))
				if i%4==0:ui.gem(q+Vector2(35,-44)*r/327.,r*.012,c)
		5: # Concentric printed tracks with lit contact points.
			for i in 12:
				var theta=PI*i/6.+PI/18.
				var ang=r*.08*sin(i*1.74)
				var d=Vector2.from_angle(theta)
				var u=d.orthogonal()
				var q=p+r*.867*d+u*ang
				var trace=[p+r*.64*d,p+r*.731*d,p+r*.793*d+u*ang,q]
				ui.stroke_path(trace,a if i%2 else c,line_w*1.6)
				ui.arc(q,r*.018,1.,a,line_w*1.48)
				ui.dot(q,r*.01,Color(GOLD,(.51+.33*sin(sec*1.13+i*3.6))*k))
				ui.arc(p,r*.933,.074,dim,line_w*3.1,theta-.255)
		6: # A circular pressure waveform.
			for i in 105:
				var theta=TAU*i/105.
				var d=Vector2.from_angle(theta)
				var height=.126*absf(sin(theta*6.+sec*.61)+sin(theta*13.-sec*.42)*.68)
				ui.line(p+d*r*.769,p+d*r*(.783+height),a if i%6 else c,line_w*(2.61 if wide else 1.65))
			ui.arc(p,r*.742,.762,a,line_w,.084)
		7: # Twin exposures draw interference fringes.
			for j in [-1,1]:
				var q=p+Vector2(j*r*(.299+.021*sin(sec*.53)),0)
				for i in 6:
					ui.arc(q,r*(.393+.077*i),1.,a if i%3==0 else dim,line_w)
				var v=q+Vector2.from_angle(sec*.117+PI*.5*(1+j))*r*.633
				ui.halo(v,r*.109,Color(accent,.61*k))
				ui.gem(v,r*.024,white)
	if not wide:return
	for i in 19:
		var theta=i*2.4+.033*sec
		var d=Vector2.from_angle(theta)
		var q=p+d*r*(.727+.383*fposmod(i*.7769,1.))
		var amount=r*(.004+.008*fposmod(.5731*i,1.))
		ui.star(q,amount,white if i%3 else c,4,.32,.28)

static func elliptic(p:Vector2,rx:float,ry:float,tilt:float)->Array:
	var pts=[]
	for i in 65:
		var d=Vector2.from_angle(TAU*i/64.)*Vector2(rx,ry)
		pts.append(p+d.rotated(tilt))
	return pts
# A pair of short echoes rolls away from the speaker. Only the pilot
# on the radio can light the dial, even when hovering a different suit.
static func reception(ui,p:Vector2,r:float,hue:Color,hero:int,ending:bool):
	var channel=ui.main.audio.radio
	var active=channel.is_speaker(hero) if not ending else (channel.who=="Meridian" and not channel.line.is_empty())
	if not active:return
	var cfg=ui.main.profile.config
	var strength=cfg.motion if cfg.flashes else cfg.motion*.45
	var span=32
	var live=channel.level*strength
	var tint=hue.lerp(WHITE,.331)
	for side in [-1,1]:
		var alpha=.752 if not ending else .523
		var arc_start=-.828 if side>0 else PI+.14
		ui.arc(p,r*1.04,.111,Color(tint,.201),1.6,arc_start)
		for j in span:
			var u=j/float(span-1)
			var vector=Vector2.from_angle(lerpf(.14,.828,u))
			vector=Vector2(side*vector.x,-vector.y)
			var size=lerpf(.31+.18*cos(j*1.57),channel.amplitude(j),strength)
			var envelope=sin(PI*u)
			var amp=1.+envelope*(2.5+r*.087*size)
			var ink=hue.lerp(WHITE,.54*size)
			var origin=p+vector*r*1.051
			ui.line(origin,origin+vector*amp,Color(ink,alpha*(.54+.46*envelope)),2.41)
			if j==0 or j==span-1:ui.gem(origin,r*.009,Color(tint,alpha))
			if j==16:ui.halo(origin,r*.192,Color(hue,.174+live*.095))

# The five contacts are the actual travel order. Closing each connection
# restores its chamber's mark. A failed flight leaves the chain broken.
static func circuit(ui,run,won:bool):
	var n=C.SECTORS
	if run.endless:return
	var center=Vector2(1214,402)
	var radius=343.
	var step=.514
	var start=-PI*.5-2.*step
	var cfg=ui.main.profile.config
	var reached=clampi(run.bosses.size(),0,n)
	var age=ui.age if cfg.motion>.0 else 8.
	for j in range(1,n):
		var angle=start+(j-1)*step
		var along=smoothstep(.15+.179*(j-1),.15+.179*j,age)
		var gold=Color(GOLD,.877) if won else Color(ui.TURQ,.753)
		var length=step/TAU
		ui.arc(center,radius,length,Color(ui.PALE,.3),1.8,angle)
		if j<reached:
			ui.arc(center,radius,length*along,gold,2.4,angle)
			if along>0. and along<.996:
				var p=center+Vector2.from_angle(angle+step*along)*radius
				ui.halo(p,24,Color(gold,.415))
				ui.star(p,9,WHITE,4,.0,.271)
		elif j==reached:
			ui.arc(center,radius,length*.309,gold,2.1,angle)
			ui.gem(center+Vector2.from_angle(angle+step*.309)*radius,3.,gold)
	for j in n:
		var theta=start+step*j
		var p=center+Vector2.from_angle(theta)*radius
		var online=j<reached
		var known=online or (j==reached and j<=run.sector)
		var live=smoothstep(.179*j,.179*j+.22,age) if online else 0.
		var dye=Color(C.ZONES[run.itinerary[j]].color).lightened(.31)
		var edge=Color(GOLD if won else ui.TURQ)
		if online:
			ui.halo(p,58.,Color(dye,.24*live))
		ui.dot(p,22.7,Color("07152af5"))
		ui.arc(p,20.5,1.,Color(ui.PALE,.392),1.45)
		if online:
			ui.arc(p,20.7,live,edge,2.16,-2.61)
			ui.halo(p,20,Color(dye,.26*live))
		elif known:
			ui.arc(p,20.6,.392,ui.PINK,2.12,-2.28)
		if known:ui.insignia(p,run.itinerary[j],12.,dye if online else ui.PALE)
		else:ui.gem(p,5.6,Color(ui.PALE,.603),false,1.48)
