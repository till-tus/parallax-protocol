extends "res://ui/paint.gd"

const Notes=preload("res://ui/field_notes.gd")
var inspected:=""
var regions=[]
var focus:=""
var changed_t:=0.0
var hovered:=""
var on_keys:=false
var anim={}
var age:=0.0
var held:=""
var last_pointer:=Vector2.ZERO
var dragging:=""
var last_screen:=""
var lock_until:=0.0
var suggested:=""

func reset_screen(screen:String,default_id:String=""):
	regions.clear()
	inspected=""
	suggested=default_id
	last_screen=screen
	focus=default_id
	hovered=""
	dragging=""
	anim.clear()
	held=""
	age=0.0
	changed_t=0

func update(dt:float):
	now+=dt
	age+=dt
	changed_t=maxf(0,changed_t-dt)
	if not visible:return
	var target=focus if on_keys else hovered
	for key in anim:
		anim[key]=lerpf(anim[key],1.0 if key==target else 0.0,1.0-exp(-dt*20.0))
	queue_redraw()

func target_at(p:Vector2):
	for i in range(regions.size()-1,-1,-1):
		var r=regions[i]
		if not r.disabled and r.bounds.has_point(p):
			return r.id
	return ""

func selectable(id:String,r:Rect2,disabled:bool=false):
	if not anim.has(id):anim[id]=0.0
	regions.append({"id":id,"bounds":r,"disabled":disabled})
	return not disabled and id==(focus if on_keys else hovered)

func select_mouse(event):
	on_keys=false
	var local=get_global_transform_with_canvas().affine_inverse()*event.position
	last_pointer=(local-origin)/unit
	var next=target_at(last_pointer)
	if not next.is_empty() and next!=hovered:
		main.audio.cue("hover",0.79)
	hovered=next
	if not next.is_empty():focus=next
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not next.is_empty() else Input.CURSOR_ARROW)

func apply_slider(id:String):
	for reg in regions:
		if reg.id==id:
			var r=reg.bounds
			var fraction=clampf((last_pointer.x-r.position.x-9)/(r.size.x-18),0,1)
			main.adjust(id.trim_prefix("slider_"),fraction,true)

func mouse(event):
	if event is InputEventMouseMotion:
		select_mouse(event)
		if not dragging.is_empty():apply_slider(dragging)
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		select_mouse(event)
		if event.pressed:
			held=hovered
			if held.begins_with("slider_"):
				dragging=held
				apply_slider(held)
		else:
			var action=held
			held=""
			if not dragging.is_empty():
				apply_slider(dragging)
				main.audio.preview(dragging.trim_prefix("slider_"))
				dragging=""
				main.profile.write()
			elif not action.is_empty() and action==hovered:
				trigger(action)

func trigger(id:String):
	if id.is_empty() or now<lock_until:return
	for reg in regions:
		if reg.id==id and not reg.disabled:
			main.audio.cue("click")
			main.act(id)
			return

func enabled(id:String) -> bool:
	for reg in regions:
		if reg.id==id:return not reg.disabled
	return false

func validate_focus():
	# Buying, levelling up, changing route or switching tabs can remove
	# the previous focus target without opening a different screen.
	if not enabled(hovered):hovered=""
	if enabled(focus):return
	var fallback=""
	for reg in regions:
		if reg.disabled:continue
		if reg.id==suggested:
			focus=reg.id
			return
		if fallback in ["","back"]:fallback=reg.id
	focus=fallback

func accept():
	validate_focus()
	trigger(focus)

func move_focus(id:String):
	on_keys=true
	if id=="" or focus==id:return
	main.audio.cue("hover")
	focus=id

func sequence(reverse:bool):
	# A complete loop for Tab and controller shoulders. Sliders keep the
	# left and right directions for editing, even in a two-column menu.
	var order=[]
	for r in regions:
		if not r.disabled:order.append(r.id)
	if order.is_empty():return
	var idx=order.find(focus)
	if idx==-1:idx=0 if reverse else -1
	move_focus(order[posmod(idx+(-1 if reverse else 1),order.size())])

func neighbor(id:String,dir:Vector2) -> String:
	var from=null
	for reg in regions:
		if reg.id==id:from=reg
	if not from:
		for reg in regions:
			if not reg.disabled:return reg.id
		return ""
	if dir.x!=0 and id.begins_with("slider_"):return id
	var score=INF
	var next=""
	for reg in regions:
		if reg.disabled or reg.id==id:continue
		var offset=reg.bounds.get_center()-from.bounds.get_center()
		var forward=offset.dot(dir)
		if forward<=1:continue
		var cross=absf(offset.cross(dir))
		var weight=forward+cross*1.89+cross*cross/(forward+30)*0.55
		if weight<score:
			score=weight
			next=reg.id
	return next

func navigate(dir:Vector2):
	on_keys=true
	if dir.x!=0 and focus.begins_with("slider_") and enabled(focus):
		main.nudge(focus.trim_prefix("slider_"),signi(int(dir.x)))
		return
	move_focus(neighbor(focus,dir))

func changed():
	changed_t=0.269

func highlight(id:String) -> bool:
	return id==(focus if on_keys else hovered)

func hot_value(id:String) -> float:
	return anim.get(id,0.0)

func wiggle(id:String) -> float:
	return (hot_value(id)*5.0-2.0*int(held==id))*main.profile.config.motion

func cursor() -> String:
	return focus if on_keys else hovered

func at_index(prefix:String,fallback:int=-1) -> int:
	var token=cursor()
	if not token.begins_with(prefix):return fallback
	return int(token.trim_prefix(prefix))

func armed(id:String) -> bool:
	return id==cursor() if not cursor().is_empty() else id==inspected

# A pair of lit stops draws the eye to the focused control even when
# the selected card has an identical colour. Nothing moves at motion zero.
func edge_signal(r:Rect2,tint,amount:float,cut:float):
	var scale=main.profile.config.motion
	var pinch=1.-clampf(amount,0.,1.)
	var dx=scale*pinch*minf(32.,r.size.x*.27)
	var w=minf(r.size.x*.189,27.)
	var a=Vector2(r.end.x-cut-2.-dx,r.position.y)
	var b=Vector2(r.position.x+cut+2.+dx,r.end.y)
	var glow=hex(tint).lerp(MILK,.49)
	line(a-Vector2(w,0),a,glow,2.62)
	line(b,b+Vector2(w,0),glow,2.62)

func marker(r:Rect2,c,active:bool,hot:bool,amount:float=0.,cut:float=10.):
	var tint=hex(c)
	var face=DARK.lerp(CARD,0.65+0.35*amount)
	if active:face=face.lerp(tint,.139)
	if hot:face=face.lerp(tint,.089)
	plate_cut(r,face,cut,tint if active or hot else alpha(RULE,.63),2 if hot else 1.15)
	if active or hot:
		var y=minf(cut*1.5,r.size.y*.232)
		plate_cut(Rect2(r.position+Vector2(-1,y),Vector2(5,r.size.y-2*y)),tint,1.8)
	if hot:edge_signal(r,tint,amount,cut)
	if hot and on_keys:plate_cut(r.grow(3),TRANSPARENT,cut+2,alpha(ICE,.74),1.5)

func weapon_stats(p:Vector2,key:String,w:float,run=null,sz:int=21,dy:float=31.):
	var stats=Notes.profile(key,run)
	var labels=["DAMAGE","FIRE RATE","MAGAZINE","RELOAD"]
	var cells=[stats.damage,stats.rate,stats.capacity,stats.reload]
	var ratios=[0.,.254,.561,.816,1.018]
	for j in 4:
		var q=p+Vector2(w*ratios[j],0)
		var room=w*(ratios[j+1]-ratios[j])-7
		mono(q,labels[j],15,LILAC,0,room)
		bold(q+Vector2(0,dy),cells[j],sz,MILK,0,room)

# Numbers refer to the current loadout unless a card previews a new rank.
func study_pair(p:Vector2,id:String,run,w:float):
	if id in C.KEEPSAKES and run and run.charm_rank(id) and run.pair():
		var pair=C.PAIRS[run.pair()]
		mono(p,pair.name.to_upper()+"    /    ACTIVE PAIR",15,TURQ,0,w)
		paragraph(p+Vector2(0,30),pair.effect,w,18,PALE,false,4,3)
		return
	var other=Notes.pair(id,run,main.profile.stats.seen if main else [])
	if other.is_empty():
		mono(p,"FIELD NOTE",15,ICE)
		paragraph(p+Vector2(0,30),Notes.tip(id),w,18,PALE,false,4,3)
	else:
		var active=other[2]
		mono(p,("EQUIPPED WITH   /   " if active else "TRY WITH   /   ")+other[0].to_upper(),15,TURQ if active else YELLOW,0,w)
		paragraph(p+Vector2(0,30),other[1],w,18,PALE,false,4,3)

func button(id:String,r:Rect2,title:String,style:String="normal",symbol:String="",sz:int=24,disabled:bool=false,selected_state:bool=false):
	var hot=selectable(id,r,disabled)
	var lit=hot or selected_state
	var a=hot_value(id)
	var ink=MILK
	var stroke=RULE.lerp(ICE,a)
	var face=CARD.lerp(CARD2,a)
	var cut=10
	var shift=0.0
	if selected_state:
		face=Color("164352")
		stroke=TURQ
		ink=TURQ
	match style:
		"gold","mint","red":
			face={"gold":YELLOW,"mint":TURQ,"red":PINK}[style]
			stroke=face.lightened(0.35)
			ink=DEEP
			face=face.lerp(MILK,a*0.68)
			cut=15
		"flat":
			face=alpha(CARD2,0.69*a)
			stroke=alpha(ICE,0.3*a)
			ink=PALE.lerp(MILK,a)
		"tab":
			face=alpha(ICE,0.075 if selected_state else 0.029*a)
			stroke=TRANSPARENT
			ink=TURQ if selected_state else LILAC.lerp(MILK,a)
			cut=6
	if disabled:
		ink=Color("8294ae")
		face=alpha(CARD,0.7)
		stroke=alpha(RULE,0.63)
	if held==id:r.position.y+=2*main.profile.config.motion
	if hot and style in ["gold","red","mint"]:plate_cut(r.grow(5),alpha(face,0.12),cut+2)
	plate_cut(r,face,cut,stroke,1.3 if lit else 1)
	if hot and style in ["gold","red","mint","normal"]:edge_signal(r,MILK,a,cut)
	if style=="tab":
		line(Vector2(r.position.x,r.end.y),r.end,TURQ if selected_state else stroke.lerp(ICE,a),2.7 if selected_state else 1.5)
	var p=r.get_center()+Vector2(shift,sz*0.335)
	var offset=0.0
	if symbol!="":
		var width=heavy.get_string_size(title,0,-1,sz).x
		offset=sz*0.787
		icon(r.get_center()-Vector2(minf(width*0.5,r.size.x*0.5-2*offset)+offset*0.313,0),symbol,sz*0.484,ink)
	bold(p+Vector2(offset,0),title,sz,ink,1,r.size.x-30-2*offset)
	if hot and on_keys:plate_cut(r.grow(4.0),TRANSPARENT,cut+1,alpha(ICE,0.86),2)


func dust(n:int=55,light=YELLOW):
	var drift=now*main.profile.config.motion
	for i in n:
		var x=fposmod(i*361.009+0.183*i*i,full.size.x)+full.position.x
		var y=fposmod(262.7*i+0.323*i*i-drift*(5.17+1.3*(i%9)),full.size.y)+full.position.y
		var a=0.28+0.23*sin(i*7.5+drift*0.79)
		var p=Vector2(x+sin(i+drift*0.19)*22,y)
		# Keep stars under the art and out of lists, text and figures.
		if p.x<736 and p.x>42 and p.y>42:a*=.14
		elif p.x<1486 and p.y>128 and main.phase not in ["home","crew","win","lost"]:a*=.21
		dot(p,1.4+(i%3)*0.46,alpha(light,a))
		if i%6==0:dot(p,5.0,alpha(light,a*0.107))

func backdrop(opacity:float=1.0,accent=ICE):
	if opacity>=1 or not main.g:
		draw_rect(full,DEEP)
		grad(full,Color("13243c"),Color("050c1b"),false)
		grad(full,alpha(INK,0.05),alpha(DEEP,0.925))
	else:
		draw_rect(full,alpha(DEEP,opacity))
		grad(full,alpha(INK,0.36),alpha(DEEP,0.57))
	var pos=Vector2(1214,347)
	for i in [180,306,324,467,639]:
		arc(pos,i,1.0,alpha(accent,0.068),1.25)
		var angle=now*main.profile.config.motion*0.028*float(i%7)-i*1.41
		dot(pos+Vector2.from_angle(angle)*i,3.8,alpha(accent,0.232))
	dust(43,accent)

func header(title:String,kicker:String="PARALLAX    /    STATION SYSTEMS",c=YELLOW,back_label:String="Back"):
	mark(Vector2(82,74),23,c)
	spaced(Vector2(127,56),kicker,14,c,3.1)
	txt(Vector2(124,114),title,58,MILK)
	line(Vector2(65,140),Vector2(1534,140),alpha(PALE,0.21),1.3)
	line(Vector2(65,140),Vector2(191,140),c,3)
	button("back",Rect2(1377,54,154,53),back_label,"flat","back",22)

func currency(p:Vector2,value:int,data:bool=true):
	var light=TURQ if data else YELLOW
	icon(p,"data" if data else "ticket",18,light)
	txt(p+Vector2(30,11),value,37,MILK)
	mono(p+Vector2(39+DISPLAY.get_string_size(str(value),0,-1,37).x,6),"DATA" if data else "CREDITS",16,light)

func bar(r:Rect2,progress:float,c=YELLOW):
	card(r,alpha(MILK,0.12),3)
	if progress>0:card(Rect2(r.position,Vector2(r.size.x*progress,r.size.y)),c,3)

func ranks(p:Vector2,n:int,max_rank:int,c,wide:float=80.0):
	var seg=(wide-5*(max_rank-1))/max_rank
	for i in max_rank:
		plate_cut(Rect2(p.x+i*(seg+5),p.y,seg,7),c if i<n else alpha(MILK,0.16),2)

func dial(p:Vector2,r:float,c,alpha_value:float=1.0):
	var drift=now*main.profile.config.motion
	arc(p,r,1,alpha(c,0.216*alpha_value),1.2)
	for i in 48:
		var a=TAU*i/48+drift*0.038
		var dir=Vector2.from_angle(a)
		line(p+dir*(r+3),p+dir*(r+(12 if i%4==0 else 6)),alpha(c,(0.411 if i%4==0 else 0.21)*alpha_value),1.7)
	for i in 3:
		arc(p,r*0.928,0.154,alpha(c,0.52*alpha_value),2.4,i*TAU/3.-drift*0.22)
		dot(p+Vector2.from_angle(i*TAU/3.-drift*0.22)*(r*0.928),2.81,alpha(c,alpha_value))

func info_note(p:Vector2,t:String,c=YELLOW,w:float=800):
	gem(p-Vector2(0,6),5,c)
	body(p+Vector2(17,0),t,19,PALE,0,w)
