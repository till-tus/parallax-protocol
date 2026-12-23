extends Control

# Shared drawing routines in a 1600 x 900 safe area. The scene itself expands
# with the display, so the crosshair remains centered at any window aspect.
const StagePortrait=preload("res://ui/portrait_stage.gd")
const C=preload("res://game/catalog.gd")
const DISPLAY=preload("res://assets/fonts/BarlowCondensed.ttf")
const TEXT=preload("res://assets/fonts/SpaceGrotesk.ttf")
const MONO=preload("res://assets/fonts/IBMPlexMono.ttf")
const LOGOTYPE=preload("res://assets/fonts/Orbitron.ttf")
const RESERVE=preload("res://assets/crew/reserve.png")
const CAST=preload("res://assets/crew/team.png")
# Room status owns the tile color. Route focus and loot use separate
# outlines and marks so a highlighted path cannot hide an uncleared room.
const CLEARED_EDGE=Color(C.ROOM_CLEARED)
const PENDING_EDGE=Color(C.ROOM_PENDING)
const CLEARED_TILE=Color("164e93")
const PENDING_TILE=Color("3c4049")
const INK=Color("09132a")
const DEEP=Color("060d1d")
const DARK=Color("101c33")
const CARD=Color("192944")
const CARD2=Color("203958")
const RULE=Color("415570")
const LILAC=Color("9fb1ca")
const PALE=Color("c4d6ea")
const PAPER=Color("fff3dc")
const MILK=Color("fcfaf5")
const YELLOW=Color("ffcc80")
const TANGERINE=Color("ff9c54")
const PINK=Color("ff7972")
const TURQ=Color("66f2e4")
const ICE=Color("8ddfff")
const VIOLET=Color("c7a6ff")
const MID=Vector2(800,450)
const BASE=Vector2(1600,900)
const SHADOW=Color("060d287e")
const TRANSPARENT=Color(0,0,0,0)
const CARD_KEYS=["1","2","3","4","5"]
static var style_cache={}
static var gear_images={}
static var body_font:FontVariation
static var title_font:FontVariation
static var heavy:FontVariation
var main
var unit:=1.0
var origin:=Vector2.ZERO
var full:=Rect2(Vector2.ZERO,BASE)
var now:=0.0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not body_font:
		body_font=FontVariation.new()
		body_font.base_font=TEXT
		var ts=TextServerManager.get_primary_interface()
		body_font.variation_opentype={ts.name_to_tag("wght"):510.0}
		heavy=FontVariation.new()
		heavy.base_font=TEXT
		heavy.variation_opentype={ts.name_to_tag("wght"):700.0}
		title_font=FontVariation.new()
		title_font.base_font=LOGOTYPE
		title_font.variation_opentype={ts.name_to_tag("wght"):835.0}
	if gear_images.is_empty():
		for id in C.GUNS.keys()+C.KEEPSAKES.keys()+C.CHARMS.keys()+C.FITTINGS.keys()+["heart","tag","biogel"]:
			gear_images[id]=load("res://assets/gear/"+C.ART.get(id,id)+".png")

func begin(combat:bool=false):
	unit=minf(size.x/BASE.x,size.y/BASE.y)
	# Menus reserve the edges for their nav and footer. In combat only the
	# corners scale, leaving the center and projected aim points unchanged.
	if main:
		var preset=main.profile.config.ui_scale
		unit*=([.9,1.,1.10] if combat else [.90,1.,1.05])[preset]
	if unit<0.01:unit=1.0
	origin=(size-BASE*unit)*0.5
	full=Rect2(-origin/unit,size/unit)
	reset_transform()

func reset_transform():
	draw_set_transform(origin,0,Vector2.ONE*unit)

func transform_at(p:Vector2,angle:float=0.0,factor:float=1.0):
	draw_set_transform(origin+p*unit,angle,Vector2.ONE*factor*unit)

func pointer():
	return (get_local_mouse_position()-origin)/unit

func hex(s) -> Color:
	return s if s is Color else Color.from_string(s,MILK)

func room_edge(cleared:bool) -> Color:
	return CLEARED_EDGE if cleared else PENDING_EDGE

func room_fill(cleared:bool) -> Color:
	return CLEARED_TILE if cleared else PENDING_TILE

func clear_badge(p:Vector2,r:float):
	dot(p,r+1.6,DEEP)
	dot(p,r,CLEARED_EDGE)
	icon(p,"check",r*.6,INK)

func alpha(c,opacity:float):
	var a=hex(c)
	a.a*=clampf(opacity,0,1)
	return a

func txt(p:Vector2,t,sz:int=32,c=MILK,align:int=0,edge:int=0,outline=INK,body:bool=false,w:float=0.0):
	var font=body_font if body else DISPLAY
	var text=str(t)
	var extent=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
	if w>0 and extent.x>w:
		sz=maxi(10,int(sz*w/extent.x))
		extent=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
	var pos=(p-Vector2(extent.x*align*0.5,0)).round()
	if edge>0:
		draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,edge,hex(outline))
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,hex(c))

func body(p:Vector2,t,sz:int=23,c=PALE,align:int=0,w:float=0):
	txt(p,t,sz,c,align,0,INK,true,w)

func wrap_body(t:String,width:float,sz:int):
	var lines=[]
	var line=""
	for word in t.split(" "):
		var next=word if line.is_empty() else line+" "+word
		if body_font.get_string_size(next,0,-1,sz).x>width and not line.is_empty():
			lines.append(line)
			line=word
		else:line=next
	if line:lines.append(line)
	return lines

func paragraph(p:Vector2,t:String,width:float,sz:int=23,c=PALE,center:bool=false,spacing:int=5,max_lines:int=5):
	var lines=wrap_body(t,width,sz)
	for i in mini(lines.size(),max_lines):
		body(p+Vector2(0,i*(sz+spacing)),lines[i],sz,c,1 if center else 0,width)
	return lines.size()

func card(r:Rect2,c=DARK,radius:int=24,stroke=TRANSPARENT,thick:int=0,skew:float=0.0):
	var key=str(c,"/",radius,"/",stroke,"/",thick,"/",skew)
	if not style_cache.has(key):
		var style=StyleBoxFlat.new()
		style.bg_color=hex(c)
		style.set_corner_radius_all(radius)
		style.corner_detail=10
		style.border_color=hex(stroke)
		style.set_border_width_all(thick)
		style.skew=Vector2(skew,0)
		style.anti_aliasing=true
		style.anti_aliasing_size=1.2
		if style_cache.size()>390:
			style_cache.clear()
		style_cache[key]=style
	draw_style_box(style_cache[key],r)

func plate(r:Rect2,c=DARK,radius:int=24,stroke=INK,thick:int=4,depth:int=6,skew:float=0.0):
	if depth>0:card(Rect2(r.position+Vector2(0,depth),r.size),stroke,radius,TRANSPARENT,0,skew)
	card(r,c,radius,stroke,thick,skew)

func tag(r:Rect2,t,fill=YELLOW,ink=INK,sz:int=21,skew:float=0):
	card(r,fill,mini(14,int(r.size.y*0.34)),TRANSPARENT,0,skew)
	txt(r.get_center()+Vector2(0,sz*0.34),t,sz,ink,1,0,INK,false,r.size.x-14)

func star(p:Vector2,r:float,c,spokes:int=5,angle:float=-PI/2.0,amount:float=0.54):
	var points=PackedVector2Array()
	for i in spokes*2:
		var theta=angle+i*PI/spokes
		points.append(p+Vector2(cos(theta),sin(theta))*r*(1.0 if i%2==0 else amount))
	draw_colored_polygon(points,hex(c))

func dot(p:Vector2,r:float,c):
	draw_circle(p,maxf(0.01,r),hex(c),true,-1,true)

func arc(p:Vector2,r:float,progress:float,c,width:float,offset:float=-PI/2):
	if progress<=0:return
	# Keep the angular resolution of a full ring on short gauge marks.
	var fraction=minf(1.,progress)
	draw_arc(p,r,offset,offset+TAU*fraction,maxi(3,ceili(55.*fraction)+1),hex(c),width,true)

func stroke_path(points:Array,c,w:float=4.0):
	draw_polyline(PackedVector2Array(points),hex(c),w,true)

func line(a:Vector2,b:Vector2,c,w:float=4.0):
	draw_line(a,b,hex(c),w,true)

func grad(r:Rect2,a,b,vertical:bool=true):
	var p=r.position
	var q=r.end
	var colors=PackedColorArray([hex(a),hex(a),hex(b),hex(b)] if vertical else [hex(a),hex(b),hex(b),hex(a)])
	draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),colors)

func burst(p:Vector2,r:float,c,n:int=14,offset:float=0):
	var col=hex(c)
	var clear=alpha(col,0)
	for i in n:
		var angle=i*TAU/n+offset
		var a=p+Vector2.from_angle(angle)*r
		var b=p+Vector2.from_angle(angle+2.54/n)*r
		draw_polygon(PackedVector2Array([p,a,b]),PackedColorArray([col,clear,clear]))

func item(p:Vector2,id:String,extent:float,angle:float=0,opacity:float=1.0):
	if id in C.GUNS and main:
		var scheme=main.paint if main.phase=="crew" else (main.run.paint if main.run else 0)
		gun_finish(p,id,extent,scheme,angle,opacity)
		return
	gear_icon(p,id,extent,angle,opacity)

func gun_finish(p:Vector2,id:String,extent:float,scheme:int,angle:float=0.,opacity:float=1.):
	if scheme>0:id="finish_"+str(scheme)+("_"+id if id!="popper" else "")
	gear_icon(p,id,extent,angle,opacity)

func gear_icon(p:Vector2,id:String,extent:float,angle:float,opacity:float):
	if id.begins_with("finish_") and not gear_images.has(id):
		gear_images[id]=load("res://assets/gear/"+id+".png")
	if not gear_images.has(id) or not gear_images[id]:return
	var tex=gear_images[id]
	var dims=Vector2(extent,extent*tex.get_height()/tex.get_width())
	transform_at(p,angle)
	draw_texture_rect(tex,Rect2(-dims*0.5,dims),false,Color(1,1,1,opacity))
	reset_transform()

func lettering(p:Vector2,t,sz:int,c=MILK,align:int=0,font=null,limit:float=0.0,outline:int=0):
	if not font:font=MONO
	var trext=str(t)
	var extent=font.get_string_size(trext,0,-1,sz)
	if limit>0 and extent.x>limit:
		sz=maxi(10,int(sz*limit/extent.x))
		extent=font.get_string_size(trext,0,-1,sz)
	var pos=(p-Vector2(extent.x*align*0.5,0)).round()
	if outline>0:draw_string_outline(font,pos,trext,0,-1,sz,outline,alpha(DEEP,0.82))
	draw_string(font,pos,trext,0,-1,sz,hex(c))

func mono(p:Vector2,t,sz:int=16,c=LILAC,align:int=0,w:float=0):
	lettering(p,t,sz,c,align,MONO,w)

func bold(p:Vector2,t,sz:int=24,c=MILK,align:int=0,w:float=0):
	lettering(p,t,sz,c,align,heavy,w)

func spaced(p:Vector2,t:String,sz:int,c,tracking:float=3.0,align:int=0,font=null):
	if not font:font=heavy
	var total=font.get_string_size(t,0,-1,sz).x+tracking*(t.length()-1)
	p.x-=total*align*0.5
	for l in t:
		draw_string(font,p.round(),l,0,-1,sz,hex(c))
		p.x+=font.get_string_size(l,0,-1,sz).x+tracking

static var penumbra:GradientTexture2D
func halo(p:Vector2,r:float,c):
	if not penumbra:
		penumbra=GradientTexture2D.new()
		penumbra.width=256
		penumbra.height=256
		penumbra.fill=GradientTexture2D.FILL_RADIAL
		penumbra.fill_from=Vector2(.5,.5)
		penumbra.fill_to=Vector2(1.,.5)
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.26,.48,.74,1.])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.829),Color(1,1,1,.513),Color(1,1,1,.154),Color(1,1,1,0)])
		penumbra.gradient=ramp
	draw_texture_rect(penumbra,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,hex(c))

func cast(p:Vector2,id:int,height:float,opacity:float=1.0,flip:bool=false):
	var sheet=RESERVE if id>=4 else CAST
	var cell=Vector2(sheet.get_size())*0.5
	var at=Vector2(id%2,(id%4)/2)*cell
	var rect=Rect2(at+Vector2(4,4),cell-Vector2(8,9))
	var r=Rect2(p-Vector2.ONE*height*0.5,Vector2.ONE*height)
	if flip:r.size.x*=-1
	var shadow=r
	shadow.position+=Vector2(height*.007,height*.014)
	draw_texture_rect_region(sheet,shadow,rect,Color(.012,.036,.105,.36*opacity))
	draw_texture_rect_region(sheet,r,rect,Color(1,1,1,opacity))

func portrait(p:Vector2,id:int,r:float,border=YELLOW,speech:bool=true):
	var sheet=RESERVE if id>=4 else CAST
	var cell=Vector2(sheet.get_size())*0.5
	var at=Vector2(id%2,(id%4)/2)*cell
	var face=[Vector2(0.437,0.273),Vector2(0.485,0.237),Vector2(0.467,0.239),Vector2(0.478,0.243),Vector2(.474,.227),Vector2(.467,.198),Vector2(.482,.216),Vector2(.46,.252)][id]
	var crop=[0.272,0.254,0.257,0.249,.243,.247,.249,.289][id]
	dot(p,r+2,border)
	dot(p,r,INK)
	var hue=hex(C.HEROES[id].light)
	dot(p,r-2,hex(C.HEROES[id].color).darkened(.62))
	halo(p,r-2,alpha(hue,.839))
	var points=PackedVector2Array()
	var uvs=PackedVector2Array()
	for i in 64:
		var dir=Vector2.from_angle(i*TAU/64.0)
		points.append(p+dir*(r-1.6))
		var coord=(face+dir*crop).clamp(Vector2(0.005,0.006),Vector2(0.992,0.995))
		uvs.append((at+cell*coord)/Vector2(sheet.get_size()))
	draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,sheet)
	arc(p,r-1.49,1.,alpha(INK,.636),1.25)
	if r>=30:
		arc(p,r-.48,.283,alpha(MILK,.77),1.42,-2.7)
		arc(p,r-.48,.278,alpha(hue,.82),1.65,.43)
		if speech:portrait_voice(p,id,r)

func portrait_voice(p:Vector2,id:int,r:float):
	if main.phase not in ["crew","play"] or not main.audio.radio.is_speaker(id):return
	var hue=hex(C.HEROES[id].light)
	var voice=main.audio.radio
	var motion=main.profile.config.motion
	var side=p+Vector2(-.791*r,.563*r)
	dot(side,11.3,INK)
	arc(side,10.,1.,hue,1.25)
	for i in 5:
		var pos=side+Vector2((i-2)*2.59,0)
		var level=lerpf(1.-absf(i-2)*.36,voice.amplitude(i*2),motion)
		var y=Vector2(0,1.21+level*4.68)
		line(pos-y,pos+y,hue,1.57)

func gem(p:Vector2,r:float,c,filled:bool=true,thick:float=2.0):
	var poly=PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)])
	if filled:draw_colored_polygon(poly,hex(c))
	else:
		poly.append(poly[0])
		draw_polyline(poly,hex(c),thick,true)

func mark(p:Vector2,r:float,c=YELLOW):
	stroke_path([p+Vector2(-0.88,0.65)*r,p+Vector2(0,-0.906)*r,p+Vector2(0.88,0.65)*r,p+Vector2(-0.88,0.65)*r],c,r*0.096)
	var pts=PackedVector2Array()
	for i in 49:
		var a=i*TAU/48
		pts.append(p+Vector2(cos(a)*r*1.24,sin(a)*r*0.27).rotated(-0.34))
	draw_polyline(pts,hex(c),0.068*r,true)
	dot(p+Vector2(0.94,-0.48)*r,r*0.152,TURQ)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-0.456,0.392)*r,p+Vector2(0.46,0.392)*r,p+Vector2(0,-0.438)*r]),hex(c))

func plate_cut(r:Rect2,c,cut:float=12,stroke=TRANSPARENT,wide:float=1.0):
	var a=r.position
	var b=r.end
	var points=PackedVector2Array([a,Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b,Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut)])
	draw_colored_polygon(points,hex(c))
	if hex(stroke).a>0:
		points.append(a)
		draw_polyline(points,hex(stroke),wide,true)

func keycap(p:Vector2,t:String,w:float=44,h:float=28):
	var r=Rect2(p-Vector2(w,h)*0.5,Vector2(w,h))
	card(r,Color("10203ae0"),5,Color("97b4cbce"),1)
	lettering(p+Vector2(0,h*0.185),t,int(h*0.57),MILK,1,MONO,w-7)

func fitting_symbol(id:String) -> String:
	return {"feed":"gun","latch":"refresh","tuner":"clock","drive":"bolt"}[id]

# Colour and symbol travel together. Two diamonds mark a finding that
# needs both charms, even when the owner names are abbreviated.
func family_mark(p:Vector2,id:String,r:float):
	var keys=C.owners(id)
	var c=hex(C.finding_color(id))
	if keys.size()==2:
		gem(p-Vector2(r*.58,0),r*.75,c)
		gem(p+Vector2(r*.58,0),r*.75,hex(C.finding_color(id,true)))
	elif keys.is_empty():icon(p,"shield",r,c)
	elif keys[0]=="glass":icon(p,"clock",r,c)
	else:insignia(p,C.division(id),r,c)

func insignia(p:Vector2,id:int,r:float,hue):
	var x=Vector2.RIGHT*r
	var y=Vector2.DOWN*r
	var w=maxf(1.7,r*.102)
	match id:
		0:
			var a=p-y*.905
			var b=p-x*.837+y*.627
			var c=p+x*.837+y*.627
			stroke_path([a,b,c,a],hue,w)
			line(p-x*1.04-y*.281,p+x*.373,Color("e8fffe"),w*.872)
			for k in 3:
				line(p+x*.373,p+x*1.128+y*(k-1.0)*.185,[YELLOW,TURQ,VIOLET][k],w*.68)
		1:
			icon(p,"bolt",r*.925,hue)
			for s in [-1,1]:dot(p+(x*.714-y*.466)*s,r*.093,YELLOW)
		2:
			var center=p-x*.137
			line(center-y*.831,center+y*.425,hue,w*1.48)
			dot(center+y*.533,r*.359,hue)
			dot(center+y*.533,r*.175,DEEP)
			for i in 3:
				line(p+x*.157-y*(.655-i*.277),p+x*(.509 if i==1 else .672)-y*(.655-i*.277),hue,w*.79)
			for j in 3:
				var v=Vector2.from_angle(PI*j/3.)*r*.259
				line(p-x*.655-y*.305-v,p-x*.655-y*.305+v,ICE,w*.59)
		3:
			dot(p,.221*r,hue)
			for side in [-1,1]:
				var orbit=[]
				for i in 41:
					var v=Vector2.from_angle(i*TAU/40.)*Vector2(.992,.412)
					orbit.append(p+v.rotated(.763*side)*r)
				stroke_path(orbit,hue,w*.84)
			dot(p+x*.68-y*.668,r*.13,YELLOW)
		4:
			for i in 7:
				var u=p+x*(i-3)*.286
				var v=y*[.18,.49,.309,.903,.741,.387,.235][i]
				line(u-v,u+v,hue,w*1.177)
		5:
			arc(p,r*.646,1.,hue,w*1.14)
			var band=[]
			for i in 49:
				var v=Vector2.from_angle(i*TAU/48.)*Vector2(1.093,.218)
				band.append(p+v.rotated(-.332)*r)
			stroke_path(band,YELLOW,w*.827)
			dot(p,.381*r,DEEP)

func reaction_icon(p:Vector2,hero:int,r:float,c):
	match hero:
		0:
			arc(p,r*0.84,0.85,c,0.14*r,-1.2)
			arc(p,r*0.55,0.58,c,0.092*r,1.02)
			line(p,p+Vector2(0.187,-0.872)*r,c,0.15*r)
			line(p,p+Vector2(0.546,0.239)*r,c,0.13*r)
			dot(p,0.149*r,c)
		1:
			for i in 3:
				var v=Vector2.from_angle(TAU*i/3.0-1.571)
				arc(p+v*r*0.51,r*0.343,1,c,r*0.14)
				dot(p+v*r*0.51,r*0.13,c)
			dot(p,r*0.111,c)
		2:
			var poly=[]
			for v in [Vector2(0,-0.93),Vector2(0.76,-0.6),Vector2(0.6,0.449),Vector2(0,0.94),Vector2(-0.6,0.449),Vector2(-0.76,-0.6),Vector2(0,-0.93)]:poly.append(p+v*r)
			stroke_path(poly,c,r*0.127)
			gem(p,r*0.374,c)
		3:
			dot(p,r*0.38,c)
			for i in 3:
				var d=TAU*i/3
				arc(p,r*0.78,0.232,c,r*0.139,d)
				dot(p+Vector2.from_angle(d)*r*0.78,0.126*r,c)

		4:
			for i in 6:
				var v=Vector2.from_angle(PI*i/3.0)
				line(p,p+v*r*.91,c,r*.119)
				for s in [-1,1]:line(p+v*r*.47,p+(v*.69+v.orthogonal()*.22*s)*r,c,r*.088)
			dot(p,r*.212,c)
		5:
			arc(p,r*.67,1.,c,r*.092)
			for i in 3:
				var v=Vector2.from_angle(i*TAU/3.0-PI/2)
				dot(p+v*r*.686,r*.167,c)
			icon(p,"bolt",r*.44,c)
		6:
			for j in 5:
				var a=(j-2.0)*.335
				var h=[.28,.72,1.,.72,.28][j]
				line(p+Vector2(a,-h)*r,p+Vector2(a,h)*r,c,.137*r)
		7:
			for j in [-1,1]:
				var center=p+Vector2(.31*j,0)*r
				arc(center,.593*r,1,c,.121*r)
				dot(center+Vector2(.18*j,-.076)*r,.137*r,c)

func icon(p:Vector2,id:String,r:float,c=MILK):
	var col=hex(c)
	match id:
		"play","right","left":
			var d=r*(-1 if id=="left" else 1)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-d*0.65,-r),p+Vector2(d,0),p+Vector2(-d*0.65,r)]),col)
		"next","back":
			var d=r*(-1 if id=="back" else 1)
			line(p+Vector2(-d,0),p+Vector2(d,0),col,r*0.276)
			stroke_path([p+Vector2(d*0.104,-r*0.84),p+Vector2(d,0),p+Vector2(d*0.104,r*0.84)],col,r*0.28)
		"x","plus":
			for k in 2:
				var v=Vector2.from_angle(k*PI/2+(PI/4 if id=="x" else 0.0))*r
				line(p-v,p+v,col,r*0.33)
		"minus":line(p-Vector2(r,0),p+Vector2(r,0),col,r*0.29)
		"lan":
			for sign_x in [-1,1]:
				var center=p+Vector2(sign_x*r*.6,0)
				dot(center-Vector2(0,r*.46),r*.345,col)
				arc(center+Vector2(0,r*.72),r*.455,.5,col,r*.24,PI)
		"standard":gem(p,.83*r,col,false,maxf(1.,.16*r))
		"ticket","credits":
			for j in [0,1]:
				var q=p+Vector2(0,(j-0.5)*r*0.36)
				var edges=[]
				for i in 7:edges.append(q+Vector2.from_angle(i*TAU/6)*Vector2(0.914,0.613)*r)
				if j==0:stroke_path(edges,col,0.141*r)
				else:stroke_path(edges.slice(0,4),col,0.141*r)
			gem(p-Vector2(0,r*0.18),r*0.194,col)
		"data","charm":
			gem(p,r*0.96,col,false,r*0.12)
			gem(p,r*0.467,col)
			for i in [-1,1]:line(p+Vector2(i*0.72,0)*r,p+Vector2(i*1.27,0)*r,col,r*0.123)
		"clinic","heal","vital":icon(p,"plus",r,col)
		"heart_icon":icon(p,"heart",r,col)
		"boss","breach":
			gem(p,r,col,false,0.13*r)
			for i in [-1,1]:line(p+Vector2(i*0.12,-0.13)*r,p+Vector2(i*0.55,-0.36)*r,col,r*0.213)
			dot(p+Vector2(0,0.34)*r,r*0.134,col)
		"supply":
			# Shop bag and archive tabs stay identifiable on the grey chart.
			var pts=[Vector2(-.82,.82),Vector2(-.71,-.41),Vector2(.71,-.41),Vector2(.82,.82),Vector2(-.82,.82)]
			for i in pts.size():pts[i]=p+pts[i]*r
			stroke_path(pts,col,maxf(1.,r*.19))
			arc(p-Vector2(0,r*.4),r*.44,.5,col,maxf(1.,r*.19),PI)
		"archive":
			line(p+Vector2(-.94,-.77)*r,p+Vector2(.94,-.77)*r,col,r*.31)
			stroke_path([p+Vector2(-.78,-.49)*r,p+Vector2(-.78,.74)*r,p+Vector2(.78,.74)*r,p+Vector2(.78,-.49)*r],col,maxf(1.,r*.19))
			line(p+Vector2(-.31,-.158)*r,p+Vector2(.31,-.158)*r,col,maxf(1.,.207*r))
		"gold":star(p,r,col)
		"double":
			for s in [-1,1]:gem(p+Vector2(s*.51,s*-.34)*r,r*.61,col,false,maxf(1.,r*.175))
		"gun":
			line(p-Vector2(0.82*r,0.34*r),p+Vector2(0.84*r,-0.34*r),col,0.71*r)
			line(p-Vector2(0.45*r,0.16*r),p+Vector2(-0.823*r,0.724*r),col,r*0.46)
		"map":
			var poly=[Vector2(-1,0.8),Vector2(-1,-0.61),Vector2(-0.37,-0.93),Vector2(0.32,-0.549),Vector2(1,-0.82),Vector2(1,0.57),Vector2(0.32,0.93),Vector2(-0.37,0.51),Vector2(-1,0.8)]
			var pts=[]
			for v in poly:pts.append(p+v*r)
			stroke_path(pts,col,r*0.136)
			line(pts[2],pts[7],col,r*0.119)
			line(pts[3],pts[6],col,r*0.119)
		"star":star(p,r,col)
		"sun","settings":
			for k in 8:
				var v=Vector2.from_angle(TAU*k/8)
				line(p+v*r*0.61,p+v*r*1.03,col,r*0.34)
			arc(p,0.539*r,1.0,col,r*0.375)
		"exit":
			arc(p,r*0.83,0.786,col,r*0.23,-0.899)
			line(p+Vector2(0,-r),p+Vector2(0,0.17*r),col,r*0.257)
		"dash":
			for k in [-0.48,0.32]:
				stroke_path([p+Vector2(k-0.27,-0.759)*r,p+Vector2(k+0.29,0)*r,p+Vector2(k-0.27,0.759)*r],col,r*0.304)
		"check":
			stroke_path([p+Vector2(-0.88,0.02)*r,p+Vector2(-0.19,0.65)*r,p+Vector2(0.97,-0.73)*r],col,r*0.282)
		"clock","daily":
			arc(p,r*0.86,1,col,0.207*r)
			stroke_path([p+Vector2(0,-0.53)*r,p,p+Vector2(0.48,0.18)*r],col,0.197*r)
		"trophy":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-0.73,-0.89)*r,p+Vector2(0.73,-0.89)*r,p+Vector2(0.45,0.129)*r,p+Vector2(0,0.47)*r,p+Vector2(-0.45,0.129)*r]),col)
			for k in [-1,1]:
				stroke_path([p+Vector2(k*0.526,-0.66)*r,p+Vector2(k*0.99,-0.66)*r,p+Vector2(k*0.89,-0.18)*r,p+Vector2(k*0.45,0.125)*r],col,0.147*r)
			line(p,p+Vector2(0,0.83*r),col,r*0.23)
			line(p+Vector2(-0.61,0.88)*r,p+Vector2(0.61,0.88)*r,col,r*0.235)
			star(p-Vector2(0,0.306*r),0.309*r,TANGERINE)
		"locker":
			card(Rect2(p-Vector2(1,0.53)*r,Vector2(2,1.42)*r),col,roundi(r*0.24))
			card(Rect2(p-Vector2(0.475,0.973)*r,Vector2(0.95,0.842)*r),TRANSPARENT,roundi(r*0.19),col,roundi(r*0.211))
			star(p+Vector2(0,r*0.186),r*0.559,INK)
		"refresh":
			arc(p,r*0.74,0.814,col,0.22*r,0.1)
			var q=p+Vector2(0.56,-0.56)*r
			draw_colored_polygon(PackedVector2Array([q+Vector2(-0.59,0.03)*r,q+Vector2(0.199,-0.53)*r,q+Vector2(0.341,0.317)*r]),col)
		"heart":
			for k in [-1,1]:dot(p+Vector2(k*0.435,-0.312)*r,r*0.548,col)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-0.903,-0.034)*r,p+Vector2(0.903,-0.034)*r,p+Vector2(0,0.942)*r]),col)
		"bolt":
			var path=PackedVector2Array()
			for pt in [Vector2(0.032,-1),Vector2(-0.704,0.15),Vector2(-0.083,0.151),Vector2(-0.386,1.02),Vector2(0.738,-0.223),Vector2(0.125,-0.153),Vector2(0.441,-1)]:
				path.append(p+pt*r)
			draw_colored_polygon(path,col)
		"book":
			for k in [-1,1]:
				card(Rect2(p+Vector2(-0.947 if k<0 else 0.052,-0.718)*r,Vector2(0.88,1.504)*r),col,4)
			for k in [-1,1]:
				line(p+Vector2(0.22*k,-0.27)*r,p+Vector2(0.739*k,-0.27)*r,INK,r*0.109)
				line(p+Vector2(0.22*k,0.061)*r,p+Vector2(0.739*k,0.061)*r,INK,r*0.109)
		"lock":
			arc(p+Vector2(0,-0.15*r),0.52*r,0.5,col,0.214*r,PI)
			card(Rect2(p+Vector2(-0.76,-0.23)*r,Vector2(1.52,1.12)*r),col,4)
			dot(p+Vector2(0,0.28*r),r*0.178,INK)
		"eye":
			arc(p,r*0.842,1.0,col,0.212*r)
			dot(p,r*0.39,col)
		_: txt(p+Vector2(0,r*0.641),id,roundi(1.86*r),col,1)
