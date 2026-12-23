extends "res://ui/menu_base.gd"

const ROUTES={
	"random":{"name":"Expedition","tag":"A fresh route","icon":"map","color":"79e8ff",
		"summary":"Clear five sectors and seal the Singularity. The middle sectors, rooms and rewards change every flight.",
		"rule":"Persistent research   /   All difficulties"},
	"seed":{"name":"Set seed","tag":"Replay a layout","icon":"refresh","color":"7ef3cc",
		"summary":"Enter six digits to revisit a route or share it. The station stays the same. Your loadout still influences the choices ahead.",
		"rule":"Persistent research   /   All difficulties"},
	"daily":{"name":"Daily circuit","tag":"One route for today","icon":"daily","color":"c7a6ff",
		"summary":"One fixed route per day. Choose a specialist and start with standard equipment. Keep any research data you earn.",
		"rule":"No lab bonuses   /   Protocol difficulty"},
	"redline":{"name":"Redline","tag":"Hardcore expedition","icon":"bolt","color":"ff7972",
		"summary":"Start in an unfamiliar sector. Every fight has an anomaly, even the guardians. Reach Optics fourth and take down the Singularity in one life.",
		"rule":"No reserve life   /   Overdrive or higher   /   +25% score"},
	"continuum":{"name":"Continuum","tag":"Endless survival","icon":"eye","color":"ffcc80",
		"summary":"Survive a changing arena. Shoot an experiment to cancel a charging relay. Take new research on wave three and face a guardian every fifth wave.",
		"rule":"Unlimited cycles   /   Separate records   /   All difficulties"}
}
const TABS=["Specialists","Gold clasps","Finishes","Modes"]
var route_images={}

func route_photo(id:String,r:Rect2):
	station_photo("route_"+id,r,ROUTES[id].color)

func station_photo(id:String,r:Rect2,c):
	if not route_images.has(id):route_images[id]=load("res://assets/station/"+id+".png")
	var tex=route_images[id]
	if not tex:return
	var size=Vector2(tex.get_size())
	var scale0=maxf(r.size.x/size.x,r.size.y/size.y)
	var slice=r.size/scale0
	var a=r.position
	var b=r.end
	var points=PackedVector2Array([a,Vector2(b.x-23,a.y),Vector2(b.x,a.y+23),b,Vector2(a.x+23,b.y),Vector2(a.x,b.y-23)])
	var uv=[]
	for p in points:uv.append(((size-slice)*.5+(p-a)/scale0)/size)
	draw_polygon(points,PackedColorArray([Color.WHITE]),PackedVector2Array(uv),tex)
	plate_cut(r,TRANSPARENT,23,alpha(c,.68),2)

func routes_screen():
	var choice=main.mode
	var focus_id=focus if on_keys else hovered
	if focus_id in ROUTES:choice=focus_id
	var route=ROUTES[choice]
	var c=hex(route.color)
	backdrop(1.,c)
	header("Select a route","PARALLAX    /    FLIGHT PLAN")
	var right=Vector2(665,184)
	for i in ROUTES.size():
		var id=ROUTES.keys()[i]
		var row=ROUTES[id]
		var bounds=Rect2(73,186+i*123,533,108)
		var hover=selectable(id,bounds)
		var selected=choice==id
		var locked=not main.profile.variant_open(id)
		var hue=hex(row.color)
		marker(bounds,hue,selected,hover,hot_value(id),14)
		var p=bounds.position+Vector2(54,54)
		arc(p,27,.919,hue if not locked else LILAC,2.4,-1.28)
		if id=="continuum":reaction_icon(p,7,16,hue)
		else:icon(p,row.icon,14,hue)
		bold(p+Vector2(57,-3),row.name,26,MILK)
		body(p+Vector2(57,27),row.tag if not locked else "Complete an expedition to unlock",18,PALE)
		if locked:icon(p+Vector2(424,0),"lock",13,LILAC)
		elif id==main.mode:icon(p+Vector2(424,0),"check",14,TURQ)
		elif hover:icon(p+Vector2(418+wiggle(id),0),"next",13,hue)
	route_photo(choice,Rect2(right,Vector2(856,405)))
	txt(right+Vector2(0,472),route.name,53,MILK)
	var subtitle="READY"
	if not main.profile.variant_open(choice):subtitle="LOCKED"
	elif choice=="daily":subtitle="TODAY    /    "+str(main.profile.daily_code())
	elif choice=="continuum":subtitle="BEST WAVE    /    "+str(main.profile.stats.best_wave)
	elif choice=="redline":subtitle="CLEARS    /    "+str(main.profile.stats.redline_wins)
	elif choice=="seed":subtitle="SIX DIGITS"
	mono(right+Vector2(849,461),subtitle,17,c,2)
	paragraph(right+Vector2(3,523),route.summary,823,22,PALE,false,7)
	mono(right+Vector2(3,644),route.rule.to_upper(),17,c,0,842)

func achievement_groups():
	var profile=main.profile
	var stats=profile.stats
	var groups=[[],[],[],[]]
	for i in range(4,8):
		var h=C.HEROES[i]
		var n=profile.hero_progress(i)
		groups[0].append({"id":i,"name":h.name,"title":h.type,"goal":"Unlocked in an earlier build." if n[2] else C.HERO_GOALS[i],"now":n[0],"need":n[1],"color":h.light,"detail":h.ability+"   /   "+h.active})
	var keys=C.KEEPSAKE_GOALS.keys()
	for id in keys:
		var k=C.KEEPSAKES[id]
		var n=profile.charm_progress(id)
		groups[1].append({"id":id,"name":k.name+" • Gold clasp","title":k.tag,"goal":"Unlocked in an earlier build." if n[2] else C.KEEPSAKE_GOALS[id],"now":n[0],"need":n[1],"color":k.color,"detail":"A gold clasp for this charm. It appears automatically on later expeditions and has no effect on combat."})
	for i in range(1,C.PAINTS.size()):
		var f=C.PAINTS[i]
		var n=profile.paint_progress(i)
		groups[2].append({"id":i,"name":f.name,"title":"Weapon finish","goal":"Cleared with all four original specialists." if i==6 and stats.legacy_finish else ("Unlocked in an earlier build." if n[2] else f.goal),"now":n[0],"need":n[1],"color":hex(f.color).lightened(.27),"detail":"Select this finish in the launch bay. It follows both weapons and any new pickups."})
	for id in ["redline","continuum"]:
		var m=ROUTES[id]
		groups[3].append({"id":id,"name":m.name,"title":m.tag,"goal":"Complete an expedition.","now":stats.victories,"need":1,"color":m.color,"detail":m.summary})
	return groups

func unlocks_screen():
	var groups=achievement_groups()
	var page=main.milestone_group
	var list=groups[page]
	var selected=main.milestone_item
	var hover=focus if on_keys else hovered
	if hover.begins_with("milestone_"):
		selected=clampi(int(hover.get_slice("_",1)),0,list.size()-1)
	var current=list[selected]
	var c=hex(current.color)
	var complete=current.now>=current.need
	var total=0
	var available=0
	for group in groups:
		total+=group.size()
		for entry in group:
			if entry.now>=entry.need:available+=1
	backdrop(1.,c)
	header("Unlocks","MERIDIAN    /    MILESTONES")
	mono(Vector2(1279,92),"%02d  /  %02d   UNLOCKED"%[available,total],18,TURQ,2)
	for i in TABS.size():
		button("category_"+str(i),Rect2(73+192*i,167,181,49),TABS[i],"tab","",21,false,page==i)
	for i in list.size():
		var entry=list[i]
		var unlocked=entry.now>=entry.need
		var hue=hex(entry.color)
		var r=Rect2(73,245+i*76,752,66)
		var id="milestone_"+str(i)
		var a=i==selected
		var focussed=selectable(id,r)
		plate_cut(r,alpha(hue,.172 if a else .045),9,hue if a else RULE,2. if a else 1.)
		var p=r.position+Vector2(39,33)
		match page:
			0:portrait(p,entry.id,22,hue)
			1:item(p,entry.id,51)
			2:
				dot(p,19,C.PAINTS[entry.id].color)
				dot(p,9,C.PAINTS[entry.id].accent)
			_:icon(p,ROUTES[entry.id].icon,19,hue)
		bold(p+Vector2(52,8),entry.name,22,MILK if a or unlocked else PALE,0,221)
		if unlocked and entry.name in main.profile.new_awards:mono(p+Vector2(330,6),"NEW",15,YELLOW,2)
		var x=p.x+366
		var fraction=clampf(float(entry.now)/float(entry.need),0.,1.)
		card(Rect2(x,p.y-4,164,8),alpha(DEEP,.823),4)
		if fraction>.0:card(Rect2(x,p.y-4,164*fraction,8),TURQ if unlocked else hue,4)
		mono(p+Vector2(625,6),"%d / %d"%[mini(entry.now,entry.need),entry.need],17,TURQ if unlocked else PALE,2)
		icon(p+Vector2(673,0),"check" if unlocked else "lock",13,TURQ if unlocked else LILAC)
		if focussed and on_keys:plate_cut(r.grow(3),TRANSPARENT,11,ICE,1.3)
	var b=Rect2(866,170,654,675)
	plate_cut(b,alpha(DARK,.842),26,alpha(c,.512))
	var center=b.position+Vector2(327,196)
	var pos=b.position+Vector2(46,428)
	var bob=sin(now*1.25)*3.2*main.profile.config.motion
	if page==3:
		route_photo(current.id,Rect2(b.position+Vector2(21,21),Vector2(612,342)))
	else:
		dial(center,155,c,.82)
		match page:
			0:
				StagePortrait.plot(self,center,current.id,147,.73)
				cast(center+Vector2(0,8+bob),current.id,348)
				grad(Rect2(b.position.x+43,center.y+88,568,91),TRANSPARENT,DARK)
				draw_rect(Rect2(b.position.x+43,center.y+179,568,15),DARK)
				grad(Rect2(b.position.x+43,center.y+194,568,19),DARK,TRANSPARENT)
			1:item(center+Vector2(0,bob),current.id,312,.074*sin(now*.74)*main.profile.config.motion)
			2:item(center+Vector2(0,bob),"finish_"+str(current.id),548,.015)
	if page!=3:line(pos+Vector2(0,-53),pos+Vector2(558,-53),alpha(c,.38),1)
	mono(pos-Vector2(0,15),current.title.to_upper(),17,c,0,550)
	txt(pos+Vector2(0,44),current.name,49,MILK,0,0,DEEP,false,542)
	paragraph(pos+Vector2(0,91),current.detail,555,20,PALE,false,6,3)
	var goal=pos+Vector2(0,196)
	icon(goal+Vector2(14,-7),"check" if complete else "lock",14,TURQ if complete else YELLOW)
	bold(goal+Vector2(46,0),current.goal,20,TURQ if complete else YELLOW,0,518)

func records_screen():
	var stats=main.profile.stats
	var arena=main.board==1
	var board=stats.arena_records if arena else stats.records
	backdrop()
	header("Run records","PARALLAX    /    FLIGHT RECORDER")
	button("board_0",Rect2(722,52,224,55),"Expeditions","tab","",22,false,not arena)
	button("board_1",Rect2(964,52,223,55),"Continuum","tab","",22,false,arena)
	var facts=[["RUNS",stats.attempts],["VICTORIES",stats.victories],["FASTEST",C.clock_text(stats.fastest) if stats.fastest>0 else "–"],["TOTAL KILLS",stats.kills],["REDLINE WINS",stats.redline_wins],["DAILY BEST",main.profile.daily_best()]]
	if arena:
		facts=[["RUNS",stats.arena_runs],["BEST WAVE",stats.best_wave],["BEST SCORE",stats.arena_best],["CYCLES CLEARED",stats.best_wave/5],["LONGEST",C.clock_text(stats.arena_longest)],["PEAK KILLS",stats.arena_best_elims]]
	for i in facts.size():
		var p=Vector2(76+i*246,193)
		mono(p,facts[i][0],17,LILAC)
		txt(p+Vector2(0,61),facts[i][1],52,MILK,0,0,INK,false,216)
		if i<facts.size()-1:line(p+Vector2(214,-5),p+Vector2(214,63),RULE,1)
	var cols=[94,270,553,771,1065,1228,1418]
	var names=["DATE","SPECIALIST","DIFFICULTY","WAVES CLEARED" if arena else "SECTOR","TIME","KILLS" if arena else "SEED","SCORE"]
	for i in cols.size():mono(Vector2(cols[i],308),names[i],16,YELLOW)
	var detail=main.detail_record if main.detail_record<board.size() else -1
	for j in 8:
		var y=354+j*55
		var r=Rect2(73,y-31,1454,50)
		var id="record_"+str(j)
		var hot=selectable(id,r) if j<board.size() else false
		if hot:detail=j
		plate_cut(r,alpha(CARD,.79 if j%2==0 else .37),7,ICE if hot else (TURQ if j==main.detail_record else TRANSPARENT),1.76)
		if j>=board.size():continue
		var e=board[j]
		mono(Vector2(cols[0],y),e.date,17,PALE)
		portrait(Vector2(cols[1]+18,y-6),e.hero,17,C.HEROES[e.hero].light)
		bold(Vector2(cols[1]+53,y+1),C.HEROES[e.hero].name,21,MILK,0,196)
		var tier=C.DIFFICULTIES[e.difficulty].name if not e.daily else "Daily"
		if e.get("mode")=="redline":tier="Redline  /  "+tier
		body(Vector2(cols[2],y),tier,20,PINK if e.get("mode")=="redline" else PALE,0,202)
		var result="Contained" if e.won else ("%02d   "%[e.sector+1]+C.ZONES[e.zone].name)
		if arena:result="%02d   /   %s"%[e.wave,C.ZONES[e.zone].name]
		body(Vector2(cols[3],y),result,20,TURQ if e.won or arena else PALE,0,267)
		mono(Vector2(cols[4],y),C.clock_text(e.time),19,PALE)
		mono(Vector2(cols[5],y),e.kills if arena else e.code,19,PALE)
		txt(Vector2(1504,y+2),e.score,26,YELLOW,2)
	if board.is_empty():
		var msg="Complete an expedition to unlock Continuum." if arena and stats.victories==0 else "Completed runs appear here."
		body(Vector2(800,578),msg,27,PALE,1)
	if detail>=0:
		var rec=board[detail]
		var pendant=C.current_charm(rec.get("keepsake",""))
		var other=rec.get("secondary","")
		var gun=rec.get("gun","")
		var gear=C.GUNS[gun].name if gun in C.GUNS else "Standard equipment"
		var reason=rec.get("why","Returned")
		if reason in C.FOES:reason=C.FOES[reason].name
		var rack=rec.get("charms",{})
		if not rack is Dictionary:rack={}
		if pendant in C.KEEPSAKES:gear+="   /   "+C.KEEPSAKES[pendant].name
		if other in C.KEEPSAKES:gear+=" + "+C.KEEPSAKES[other].name
		var p=Vector2(75,780)
		plate_cut(Rect2(p,Vector2(1450,75)),CARD,9,alpha(TURQ,.36))
		var finish=rec.get("paint",0)
		if finish not in range(C.PAINTS.size()):finish=0
		if gun in C.GUNS:gun_finish(p+Vector2(78,36),gun,118,finish,-.046)
		if pendant in C.KEEPSAKES:item(p+Vector2(158 if other else 171,36),pendant,49 if other else 64)
		if other in C.KEEPSAKES:item(p+Vector2(201,36),other,49)
		bold(p+Vector2(238,31),gear,22,MILK,0,622)
		mono(p+Vector2(238,60),("%s   /   %d kills   /   %s data"%[reason,rec.get("kills",0),rec.get("data",0)]).to_upper(),16,ICE,0,631)
		for j in mini(C.MAX_CHARMS,rack.size()):
			var key=rack.keys()[j]
			if key not in C.CHARMS or rack[key] not in range(1,4):continue
			var pos=p+Vector2(960+70*j,31)
			item(pos,key,54)
			ranks(pos+Vector2(-19,29),rack[key],C.max_rank(key),C.finding_color(key),38)
	else:
		mono(Vector2(76,837),"BEST EIGHT   /   ALL SPECIALISTS",16,LILAC)
		if not board.is_empty():body(Vector2(1518,837),"Select a flight to pin its equipment.",20,PALE,2)
