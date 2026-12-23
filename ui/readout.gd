extends "res://ui/gauges.gd"

# Each corner keeps its own CanvasItem drawing commands. Redraw only the
# parts whose inputs changed. Panel order is draw order, so the keycaps
# sit above the moving needles and below the room-entry shutters.
const Sector=preload("res://game/sector.gd")
const GLASS=Color("0c1a31ce")
const PAIN=Color("ff624c")
enum Part { SECTOR, HEALTH, BAR, DASH, POWER, CHART, PARTNER, LIVE, BINDINGS, SHUTTERS }
var part:Part
var hud
var g:
	get:return hud.g
var run:
	get:return hud.run
var cfg:
	get:return hud.cfg
var previous:Array=[]
var map_center:Vector2
var map_radius:float
var credit_at:Vector2

func invalidate():
	previous.clear()

func refresh():
	if part==Part.LIVE:
		queue_redraw()
		return
	var state=[size,cfg.ui_scale]
	match part:
		Part.SECTOR:
			state.append_array([run.zone(),run.sector,run.room,run.mutator,run.anomaly,g.wave,g.wave_count,g.cleared,g.bots.size()])
		Part.HEALTH:
			state.append_array([run.hero,run.hp,run.max_hp,run.revived,run.tech("reserve"),g.guard>0])
		Part.BAR:
			state.append_array([run.hp,run.max_hp,hud.trail_hp])
		Part.DASH:
			state.append_array([g.max_dashes(),g.dash_charges,hud.dash_filled,cfg.motion,
				"%.1f"%g.dash_recharge if g.dash_charges==0 else ""])
		Part.POWER:
			state.append_array([run.hero,ceili(g.power_cd),hud.power_filled,cfg.motion])
		Part.CHART:
			state.append_array([run.room,run.at,g.cleared,hud.aimed_exit,run.tickets,hud.credit_gain>0.,run.score if run.endless else 0])
		Part.PARTNER:
			if g.wing and main.lan.team:
				var other=g.partner()
				state.append_array([other.run.hero,other.run.hp,other.run.max_hp,other.downed])
		Part.BINDINGS:
			if cfg.cooldown_keys:state.append_array([main.key_text("dash"),main.key_text("power")])
		Part.SHUTTERS:
			if hud.logo_t>0.:state.append_array([hud.logo_t,cfg.motion,run.zone()])
	if state!=previous:
		previous=state
		queue_redraw()

func _draw():
	if not hud or not g or not visible:return
	begin(true)
	var left=full.position.x+43
	var top=full.position.y+36
	var base_y=full.end.y-44
	var right=full.end.x-43
	match part:
		Part.SECTOR:location(Vector2(left,top))
		Part.HEALTH:health(Vector2(left,base_y))
		Part.BAR:health_strip(Vector2(left+100,base_y-28))
		Part.DASH:dash(Vector2(left+399,base_y-41))
		Part.POWER:power(Vector2(left+498,base_y-41))
		Part.CHART:
			if run.endless:wave_display(Vector2(right-82,top+67))
			else:minimap(Vector2(right-82,top+67))
			if hud.credit_gain<=0.:credit_indicator(credit_at)
		Part.PARTNER:
			if g.wing and main.lan.team:partner_label(Vector2(left+10,top+99))
		Part.LIVE:
			var chart=hud.panels[Part.CHART]
			if run.endless:relay_meter(Vector2(left+20,top+106))
			elif chart.map_radius>0.:heading(chart.map_center,chart.map_radius)
			if hud.credit_gain>0.:credit_indicator(chart.credit_at)
			if g.wing and main.lan.team:partner_compass(Vector2(left+31,top+119))
			needles(Vector2(left+399,base_y-41),Vector2(left+498,base_y-41))
			portrait_voice(Vector2(left+43,base_y-39),run.hero,41)
		Part.BINDINGS:
			if cfg.cooldown_keys:
				binding(Vector2(left+399,base_y-1),"dash")
				binding(Vector2(left+498,base_y-1),"power")
		Part.SHUTTERS:
			if hud.logo_t>0:shutters()

func partner_label(p:Vector2):
	var other=g.partner()
	var label="DOWN" if other.downed else "%d / %d HP"%[other.run.hp,other.run.max_hp]
	card(Rect2(p,Vector2(236,40)),hud.SMOKE,7)
	bold(p+Vector2(44,26),C.HEROES[other.run.hero].short,19,MILK)
	mono(p+Vector2(221,26),label,15,PINK if other.downed else TURQ,2)

func partner_compass(compass:Vector2):
	var other=g.partner()
	var light=PINK if other.downed else TURQ
	var d=hud.bearing(other.pos)
	if d.is_zero_approx() or g.pos.distance_to(other.pos)<1.3:icon(compass,"lan",11,light)
	else:
		arc(compass,12.,1.,alpha(light,.48),1.6)
		var side=d.orthogonal()*5.
		draw_colored_polygon(PackedVector2Array([compass+d*10.,compass-d*6.+side,compass-d*3.,compass-d*6.-side]),light)

func heading(here:Vector2,radius:float):
	var look=Vector2(g.dir.x,g.dir.z).normalized()
	var normal=Vector2(-look.y,look.x)
	arc(here,radius-1.,.272,NEEDLE,1.8,look.angle()-.856)
	var k=radius*.732
	draw_colored_polygon(PackedVector2Array([here+look*k,here-look*k*.719+normal*k*.651,here-look*k*.359,here-look*k*.719-normal*k*.651]),INK)

func shutters():
	# Two halves of a pressure seal peel away in the first third of a
	# second. Reduced motion uses a short uniform fade with no moving edge.
	var t=smoothstep(.15,.53,hud.logo_t)
	if t<=0.:return
	draw_rect(full,alpha(DEEP,t*(1.-cfg.motion*.82)*.894))
	if cfg.motion<.025:return
	var center=full.get_center()
	var hue=hex(C.ZONES[run.zone()].color)
	var reach=full.size.x*.54
	for side in [-1,1]:
		var inner=center.x+reach*(1.-t)*side
		var edge=inner+reach*side
		var shade=alpha(DEEP,.986*cfg.motion)
		var a=Vector2(inner+side*28,full.position.y)
		var b=Vector2(inner,center.y-47)
		var c=Vector2(inner,center.y+47)
		var d=Vector2(inner+side*28,full.end.y)
		draw_colored_polygon(PackedVector2Array([a,b,c,d,Vector2(edge,d.y),Vector2(edge,a.y)]),shade)
		stroke_path([a,b,c,d],alpha(hue,.593*cfg.motion),3.)
		line(b,c,alpha(MILK,.966*cfg.motion),5.)
		for i in 3:
			var start=b+Vector2(side*(21+9*i),12+6*i)
			line(start,Vector2(start.x,c.y-12-6*i),alpha(hue,(.54-.105*i)*cfg.motion),3.)
			gem(Vector2(inner+side*20,center.y-72-16*i),3.7,alpha(YELLOW,.76*cfg.motion))
			gem(Vector2(inner+side*20,center.y+72+16*i),3.7,alpha(YELLOW,.76*cfg.motion))

func location(at:Vector2):
	var zone=C.ZONES[run.zone()]
	var hue=hex(zone.color)
	var text=zone.name.to_upper()
	var label=DISPLAY.get_string_size(text,0,-1,36).x
	var w=maxf(224.,label+103.)
	var start=at+Vector2(34,-4)
	var height=61.
	var end_x=at.x+w
	var top=alpha(hex("243a59").lerp(hue,.098),.87)
	var below=Color("091930df")
	var cover=PackedVector2Array([start,Vector2(end_x,start.y),Vector2(end_x-13,start.y+height),start+Vector2(0,height)])
	draw_polygon(cover,PackedColorArray([top,top,below,below]))
	line(start,Vector2(end_x,start.y),BRIGHT_EDGE,1.3)
	line(Vector2(end_x,start.y),Vector2(end_x-13,start.y+height),alpha(hue,.776),2.6)
	var emblem=at+Vector2(30,26)
	badge_frame(emblem,hue)
	insignia(emblem,run.zone(),18.6,hue)
	var mode="REDLINE  %02d/05" if run.anomaly>0 else "SECTOR  %02d/05"
	var t="CONTINUUM" if run.endless else mode%(run.sector+1)
	mono(at+Vector2(72,15),t,15,PINK if run.anomaly>0 else hue.lightened(.214))
	txt(at+Vector2(71,49),text,36,MILK)
	var word=""
	var tint=PALE
	if g.cleared:
		word="Safe" if run.is_safe() else "Clear"
		tint=TURQ
	elif run.is_boss():word="Guardian"
	elif run.endless:word="Cycle %02d"%(run.cell().get("cycle",0)+1)
	else:word="Wave %d/%d"%[maxi(1,g.wave),g.wave_count]
	if not g.cleared and not run.is_boss() and not g.bots.is_empty():word+="   ·   %d left"%g.bots.size()
	var status=at+Vector2(10,61)
	var status_width=heavy.get_string_size(word,0,-1,17).x+51.
	var stat=Rect2(status,Vector2(status_width,30))
	card(stat,Color("07152acd"),6)
	var state_point=status+Vector2(17,15)
	if g.cleared:icon(state_point,"check",7.5,TURQ)
	elif run.is_boss():icon(state_point,"boss",9.1,PINK)
	else:
		var len=g.wave_count
		if run.endless:len=5
		dot(state_point,3,hue)
		arc(state_point,7.,1.,alpha(hue,.311),1.69)
		var stage=posmod(run.room-1,5)+1 if run.endless else maxi(1,g.wave)
		arc(state_point,7.,float(stage)/maxi(1,len),hue,2.4)
	bold(status+Vector2(33,21),word,17,tint)
	if not run.mutator.is_empty():
		var condition=C.MUTATORS[run.mutator].to_upper()
		var width=MONO.get_string_size(condition,0,-1,16).x+31.
		var a=status+Vector2(status_width+6.,.0)
		card(Rect2(a,Vector2(width,30)),Color("281c21de"),6)
		gem(a+Vector2(13,15),4.4,YELLOW)
		mono(a+Vector2(22,21),condition,16,YELLOW)

func health(at:Vector2):
	var hero=C.HEROES[run.hero]
	var special=hex(hero.light)
	var mid=at+Vector2(43,-39)
	var low=run.hp<=run.max_hp*.27
	var hue=PAIN.lightened(.107) if low else TURQ
	var x=at.x+100
	var y=at.y-53
	var frame=Rect2(at+Vector2(43,-79),Vector2(297,80))
	shell_rect(frame,hue,14.)
	dot(mid,48.1,DEEP)
	portrait(mid,run.hero,41,YELLOW,false)
	arc(mid,46,.482,YELLOW,2.67,PI/2+.058)
	arc(mid,46,.486,special,2.36,-1.526)
	dot(mid+Vector2(0.,-45.5),2.01,MILK)
	# Keep the current value in high contrast. Max HP and shield reserves
	# sit above a segmented bar, never on a changing patch of colour.
	icon(Vector2(x+11.,y),"heart",10.9,hue)
	txt(Vector2(x+32.,y+14),run.hp,42,MILK)
	var advance=DISPLAY.get_string_size(str(run.hp),0,-1,42).x
	mono(Vector2(x+advance+41.,y+11.),"/ "+str(run.max_hp),18,PALE,0,67)
	var px=x+207
	if run.tech("reserve")>0 and not run.revived:
		icon(Vector2(px,y),"plus",9.2,PINK)
		px-=23
	if g.guard>0:reaction_icon(Vector2(px,y),2,11,ICE)

func health_strip(at:Vector2):
	var hue=PAIN.lightened(.107) if run.hp<=run.max_hp*.27 else TURQ
	var ratio=clampf(float(run.hp)/run.max_hp,0,1)
	var trail=clampf(hud.trail_hp/run.max_hp,0,1)
	var health_bar=Rect2(at,Vector2(218,13))
	card(health_bar.grow(2.),Color("040d1a"),5)
	card(health_bar,Color("334768"),4)
	var total=health_bar.size.x
	if trail>ratio:card(Rect2(health_bar.position,Vector2(total*trail,13)),PINK,4)
	if ratio>0:
		var amount=maxf(2.,total*ratio)
		card(Rect2(health_bar.position,Vector2(amount,13)),hue,4)
		if amount>6.:
			line(health_bar.position+Vector2(3,2),health_bar.position+Vector2(amount-3,2),alpha(NEEDLE,.548),1.8)
	for j in 4:
		var cut=at.x+total*(1+j)/5.
		line(Vector2(cut,health_bar.position.y),Vector2(cut,health_bar.end.y),alpha(DEEP,.442),1.84)

func dash(d:Vector2):
	var dash_filled=hud.dash_filled
	var charges=g.max_dashes()
	var ready=g.dash_charges>0
	lens(d,TURQ,ready)
	var arcsize=1.0/charges-.026
	for i in charges:
		var angle=-PI*.5+(i*TAU/charges)+.0817
		arc(d,39.,.026,alpha(DEEP,.874),5.41,angle-.1634)
		if i<g.dash_charges:band(d,angle,arcsize,1.,TURQ,true)
	if ready:
		recovered(d,TURQ,dash_filled,g.dash_charges-1 if charges>1 else -1)
		icon(d-Vector2(0,5),"dash",18.85+1.68*sin(PI*dash_filled/.51)*cfg.motion,TURQ)
		for i in charges:pip(d+Vector2((i-(charges-1)*.5)*13,17),TURQ,i<g.dash_charges)
	else:
		icon(d,"dash",19,alpha(TURQ,.177))
		txt(d+Vector2(0,10),"%.1f"%g.dash_recharge,30,MILK,1)

func power(p:Vector2):
	var special=hex(C.HEROES[run.hero].light)
	var power_filled=hud.power_filled
	lens(p,special,g.power_cd<=0.)
	if g.power_cd>0.0:
		reaction_icon(p,run.hero,24,alpha(special,.17))
		txt(p+Vector2(0,11),ceili(g.power_cd),32,MILK,1)
	else:
		band(p,-PI*.5,1.,1.,special,true)
		recovered(p,special,power_filled)
		reaction_icon(p,run.hero,22+1.86*sin(PI*power_filled/.51)*cfg.motion,special)

func binding(p:Vector2,action:String):
	var key=main.key_text(action)
	keycap(p,key,clampf(key.length()*8+17,42,85),23)

func needles(d:Vector2,p:Vector2):
	var charges=g.max_dashes()
	if g.dash_charges<charges:
		var angle=-PI*.5+(g.dash_charges*TAU/charges)+.0817
		band(d,angle,1./charges-.026,g.dash_progress(),TURQ,true)
	if g.power_cd>0.:
		band(p,-PI*.5,1.,1.-g.power_cd/g.cooldown(),hex(C.HEROES[run.hero].light),true)
	else:
		arc(p,34,.136,alpha(MILK,.49),1.61,-hud.now*cfg.motion)
	if hud.active_left>0 and run.hero!=1:
		arc(p,45,hud.active_left/C.DURATIONS[run.hero],YELLOW,3)

func wave_display(p:Vector2):
	# A compact five-tick stage dial replaces the floor plan. Gold marks
	# the active wave and the diamond is the next guardian.
	var frame=Rect2(p-Vector2(151,66),Vector2(233,123))
	shell_rect(frame,hex(C.ZONES[run.zone()].color))
	var at=frame.position
	mono(at+Vector2(19,31),"WAVE",16,ICE)
	txt(at+Vector2(213,48),"%02d"%run.room,49,MILK,2)
	var local=posmod(run.room-1,5)
	for i in 5:
		var col=Color("51627e")
		if local>i or (local==i and g.cleared):col=TURQ
		elif local==i:col=YELLOW
		var point=at+Vector2(17+i*41,67)
		if i<4:card(Rect2(point,Vector2(35,6)),col,2)
		else:gem(point+Vector2(17,3),9,col)
	mono(at+Vector2(19,104),"SCORE",15,PALE)
	mono(at+Vector2(214,105),"%06d"%run.score,21,MILK,2)
	var label=Vector2(frame.end.x-11,frame.end.y+35)
	var width=MONO.get_string_size(str(run.tickets),0,-1,21).x
	card(Rect2(label-Vector2(width+41,25),Vector2(width+51,34)),GLASS,10)
	mono(label,run.tickets,21,YELLOW,2)
	credit_at=label-Vector2(width+21,8)

func relay_meter(p:Vector2):
	var r=g.relay
	if r.is_empty():return
	var incoming_charge=r.fired==0
	var frac=1.-r.timer/r.wind if incoming_charge else 1.-float(r.fired)/r.length
	var tint=YELLOW if incoming_charge else PINK
	grad(Rect2(p-Vector2(10,11),Vector2(328,44)),Color("0a162cd1"),Color("08122a00"),false)
	lettering(p+Vector2(0,12),g.Continuum.PATTERNS[r.shape].to_upper()+"   /   "+("CHARGING" if incoming_charge else "ACTIVE"),15,tint,0,MONO,316,3)
	card(Rect2(p+Vector2(0,22),Vector2(195,5)),Color("10223bd4"),2)
	card(Rect2(p+Vector2(0,22),Vector2(195*clampf(frac,.02,1.),5)),tint,2)

func minimap(p:Vector2):
	# A stable north-up chart. Enlarge the exit icons before the pilot has
	# discovered a second ring of rooms. No spoilers beyond known exits.
	var cell=run.cell()
	var aimed_exit=hud.aimed_exit
	var visible_cells=[]
	var far=1
	for c in run.cells:
		if not c.seen:continue
		var delta=c.pos-cell.pos
		var extent=maxi(abs(delta.x),abs(delta.y))
		if extent<=2:
			visible_cells.append(c)
			far=maxi(far,extent)
	var zoom=38. if far==1 else 28.
	var pitch=Vector2(zoom,zoom*.879)
	var inset=Vector2(89.,55. if far==1 else 72.)
	var anchor=p+Vector2(82.,-66.)
	var frame=Rect2(anchor-Vector2(inset.x*2.,0),Vector2(inset.x*2.,inset.y*2.+34))
	var here=frame.position+inset
	var hue=hex(C.ZONES[run.zone()].color)
	shell_rect(frame,hue,12.,.89)
	for i in range(-far,far+1):
		for j in range(-far,far+1):
			dot(here+Vector2(i,j)*pitch,1.4,alpha(ICE,.29))
	for s in [-1,1]:
		var pin=here+Vector2(s*(inset.x-7),0)
		line(pin-Vector2(0,8),pin+Vector2(0,8),alpha(hue,.616),1.46)
	# Paint the paths behind the nodes. Cropped paths end in a single
	# short tick so a previous room just off this display isn't lost.
	for c in visible_cells:
		var at=here+Vector2(c.pos-cell.pos)*pitch
		for d in c.links:
			var next=run.cells[c.links[d]]
			if not next.seen:continue
			var delta=next.pos-cell.pos
			var cropped=maxi(abs(delta.x),abs(delta.y))>2
			var to=at+Vector2(Sector.VECTORS[d])*pitch*(.59 if cropped else .52)
			var col=room_edge(c.cleared and next.cleared)
			var link=aimed_exit>=0 and ((c.index==run.at and next.index==aimed_exit) or (next.index==run.at and c.index==aimed_exit))
			if link:line(at,to,YELLOW,3.98)
			else:line(at,to,alpha(col,.76 if not cropped else .413),2.6)
	var r=Vector2(13.7,10.9) if far==1 else Vector2(10.43,8.52)
	for c in visible_cells:
		if c.index==run.at:continue
		var at=here+Vector2(c.pos-cell.pos)*pitch
		var symbol=c.kind if c.kind in Sector.SAFE or c.kind=="boss" else c.reward
		var col=room_edge(c.cleared)
		if c.cleared and c.kind not in Sector.SAFE:symbol="check"
		var room=Rect2(at-r,r*2.)
		var selected=c.index==aimed_exit
		if selected:
			plate_cut(room.grow(2.31),DEEP,3.,YELLOW,1.71)
		card(room,room_fill(c.cleared),4,col,1)
		icon(at,symbol,r.y*.65,MILK)
		if c.cleared and c.kind in Sector.SAFE:clear_badge(at+Vector2(r.x*.84,-r.y*.83),r.y*.53)
		if c.mutator and not c.cleared:
			var corner=room.position+Vector2(r.x*2.,.41)
			gem(corner,4.,DEEP)
			gem(corner,2.85,PINK)
		if not c.loot.is_empty():
			dot(room.position,3.31,DEEP)
			dot(room.position,2.34,YELLOW)
	var radius=14.1 if far==1 else 11.6
	dot(here,radius+2,DEEP)
	dot(here,radius,room_edge(cell.cleared))
	map_center=here
	map_radius=radius
	var base=frame.end.y-11.
	line(Vector2(frame.position.x+12,base-22),Vector2(frame.end.x-12,base-22),alpha(PALE,.23),1.3)
	mono(Vector2(frame.position.x+15.,base),cell.code,16,room_edge(cell.cleared))
	if cell.cleared:icon(Vector2(frame.position.x+55.,base-6.),"check",5.5,CLEARED_EDGE)
	var width=MONO.get_string_size(str(run.tickets),0,-1,20).x
	var credits=Vector2(frame.end.x-14.,base+1)
	mono(credits,run.tickets,20,YELLOW,2,77)
	credit_at=credits-Vector2(minf(width,77)+20.,7)

func credit_indicator(p:Vector2):
	var credit_gain=hud.credit_gain
	var bounce=sin(PI*credit_gain/.37)*cfg.motion
	var center=p-Vector2(0,1.39*bounce)
	if bounce>.012:
		halo(center,15.2,alpha(YELLOW,bounce*.197))
		arc(center,13.6,bounce*.361,alpha(YELLOW,bounce),1.48,-PI*.14-credit_gain*11.)
	icon(center,"credits",12.+1.47*bounce,YELLOW.lerp(MILK,bounce*.512))
