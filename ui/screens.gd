extends "res://ui/offers.gd"

var award_index:=0
const Course=preload("res://ui/course.gd")
var connecting=[]
const Sector=preload("res://game/sector.gd")

func _draw():
	if not main or not visible:return
	begin()
	regions.clear()
	match main.phase:
		"home":home_screen()
		"lan":lan_screen()
		"crew":crew_screen()
		"seed":seed_screen()
		"settings":settings_screen()
		"controls":controls_screen()
		"research":research_screen()
		"records":records_screen()
		"routes":routes_screen()
		"unlocks":unlocks_screen()
		"guide":field_guide()
		"legal":licenses_screen()
		"notices":notices_screen()
		"confirm":confirmation()
		"pause":pause_screen()
		"map":map_screen()
		"shop","reward","replace","swap_gun","swap_charm":offers_screen()
		"lost","win":outcome()
	validate_focus()
	if main.message_life>0 or not main.profile.save_error.is_empty():
		var s=main.profile.save_error if not main.profile.save_error.is_empty() else main.message
		var r=Rect2(500,36,600,62)
		plate_cut(r,DEEP,14,YELLOW)
		bold(r.get_center()+Vector2(0,7),s,21,PAPER,1,549)
	if main.phase!="home" and age<0.124:draw_rect(full,alpha(DEEP,0.44*(1.0-age/0.124)))

func pause_screen():
	var run=main.run
	var z=C.ZONES[run.zone()]
	var h=C.HEROES[run.hero]
	backdrop(0.657,z.color)
	var a=Vector2(170,161)
	mark(a,33,YELLOW)
	spaced(a+Vector2(57,5),"CONTAINMENT   /   SUSPENDED",16,YELLOW,2.2)
	txt(a+Vector2(-7,110),"Paused",86,MILK)
	var options=[["resume","Resume","play"],["map","Loadout" if run.endless else "Sector map","map"],["guide","Field guide","book"],["settings","Settings","settings"],["save_exit","Save & return to title","back"],["retire","Retire run","exit"]]
	if run.coop:
		options.pop_back()
		options[4]=["retire","Leave co-op","exit"]
	for i in options.size():
		var option=options[i]
		var r=Rect2(161,329+i*72,407,61)
		button(option[0],r,option[1],"gold" if i==0 else ("flat" if i==5 else "normal"),option[2],23,option[0]=="map" and (not main.pending_screen.is_empty() or main.save_phase!="play"))
	plate_cut(Rect2(721,163,701,581),alpha(INK,0.82),28,alpha(z.color,0.42))
	portrait(Vector2(814,252),run.hero,47,h.light)
	txt(Vector2(898,248),h.name,43,MILK)
	body(Vector2(901,280),h.type,21,h.light)
	mono(Vector2(1363,258),C.clock_text(run.elapsed),23,PAPER,2)
	line(Vector2(771,329),Vector2(1366,329),RULE,1)
	mono(Vector2(771,381),("CONTINUUM   /   WAVE %02d"%run.room) if run.endless else ("SECTOR %02d    /    %s"%[run.sector+1,run.cell().code]),17,z.color)
	txt(Vector2(768,448),z.name,58,MILK)
	paragraph(Vector2(771,497),run.room_notes()[1],557,23,PALE,false,8)
	currency(Vector2(788,597),run.data_earned(),true)
	currency(Vector2(1053,597),run.tickets,false)
	mono(Vector2(771,690),C.DIFFICULTIES[run.difficulty].name.to_upper(),18,PALE)
	button("copy",Rect2(1119,650,257,58),"Seed  "+str(run.code),"flat","",21)

func reward_symbol(cell) -> String:
	if cell.kind in ["boss"]+Sector.SAFE:return cell.kind
	return cell.reward

func room_col(cell):
	if cell.kind=="boss":return PINK
	if cell.kind in Sector.SAFE:return hex(C.REWARDS[cell.kind].color)
	return hex(C.REWARDS[cell.reward].color)

func chart_course(run,index:int,origin:Vector2,pitch:float):
	connecting=Course.route(run,index)
	if connecting.is_empty():return
	var n=connecting.size()-1
	var lit=main.profile.config.motion
	var t=fposmod(age*2.7,float(n)+.51)
	for j in n:
		var a=Vector2(run.cells[connecting[j]].pos)*pitch+origin
		var b=Vector2(run.cells[connecting[j+1]].pos)*pitch+origin
		var tip=(b-a).normalized()
		var tint=YELLOW
		line(a,b,alpha(DEEP,.77),10.7)
		line(a,b,tint,4.7)
		if lit>.01 and t>=j and t<j+1:
			var spot=a.lerp(b,t-j)
			halo(spot,pitch*.196,alpha(tint,lit*.324))
			line(spot-tip*pitch*.093,spot+tip*pitch*.093,alpha(MILK,lit),3.7)
		if pitch>58. and j==n-1:
			var center=a.lerp(b,.5)
			var dir=tip*pitch*.056
			for s in [-1,1]:
				var start=center-dir+dir.orthogonal()*s*1.24
				line(start,center+dir,DEEP,6.7)
				line(start,center+dir,YELLOW,2.77)

func map_screen():
	var run=main.run
	var z=C.ZONES[run.zone()]
	backdrop(0.889,z.color)
	header(z.name,("CONTINUUM   /   WAVE %02d"%run.room) if run.endless else "SECTOR %02d   /   %d OF %d ROOMS VISITED"%[run.sector+1,run.explored(),run.cells.size()],z.color)
	currency(Vector2(1115,83),run.tickets,false)
	if not run.endless:button("map_0",Rect2(726,55,147,55),"Map","tab","",22,false,main.map_page==0)
	button("map_1",Rect2(890,55,164,55),"Loadout","tab","",22,false,main.map_page==1)
	if main.map_page==1 or run.endless:
		equipment()
		return
	var rect=Rect2(72,174,912,598)
	plate_cut(rect,Color("0a172aba"),20,RULE)
	var b=Rect2(Vector2(run.cell().pos),Vector2.ZERO)
	for c in run.cells:
		if c.seen:b=b.expand(Vector2(c.pos))
	var pitch=minf(112.0,minf((rect.size.x-58)/(b.size.x+1),(rect.size.y-53)/(b.size.y+1)))
	var origin=rect.get_center()-b.get_center()*pitch
	var side=pitch*0.682
	for x in 25:
		for y in 16:
			dot(Vector2(98+x*35.8,203+y*36.46),1.25,alpha(ICE,0.141))
	for cell in run.cells:
		if not cell.seen:continue
		var p=origin+Vector2(cell.pos)*pitch
		for i in cell.links:
			var to=run.cells[cell.links[i]]
			if not to.seen or to.index<cell.index:continue
			var q=origin+Vector2(to.pos)*pitch
			var linked=to.cleared and cell.cleared
			line(p,q,alpha(CLEARED_EDGE,.66) if linked else Color("626974"),5.6)
	var chosen=int(inspected.trim_prefix("goto_")) if inspected.begins_with("goto_") else run.at
	chosen=at_index("goto_",chosen)
	chart_course(run,chosen,origin,pitch)
	for cell in run.cells:
		if not cell.seen:continue
		var p=origin+Vector2(cell.pos)*pitch
		var r=Rect2(p-Vector2.ONE*side*0.5,Vector2.ONE*side)
		var id="goto_"+str(cell.index)
		var here=cell.index==run.at
		var hot=selectable(id,r)
		var c=room_edge(cell.cleared)
		plate_cut(r,room_fill(cell.cleared),side*.14,c,2.1 if here or hot else 1.4)
		if hot or chosen==cell.index:plate_cut(r.grow(4.5),TRANSPARENT,side*.14,YELLOW,2)
		elif here:plate_cut(r.grow(3.),TRANSPARENT,side*.14,MILK,1.9)
		if here:
			var arrow=PackedVector2Array()
			for v in [Vector2(0,-.30),Vector2(.254,.233),Vector2(0,.122),Vector2(-.254,.233)]:
				arrow.append(p+v.rotated(-main.yaw)*side)
			draw_colored_polygon(arrow,MILK)
		else:
			var mark_id="check" if cell.cleared and cell.kind not in Sector.SAFE else reward_symbol(cell)
			icon(p-Vector2(0,side*.075),mark_id,side*.213,MILK)
			mono(p+Vector2(0,side*.377),cell.code,maxi(10,int(side*.228)),MILK if cell.cleared else PENDING_EDGE,1,side*.78)
		if cell.cleared and (here or cell.kind in Sector.SAFE):
			clear_badge(r.position+Vector2(side*.91,side*.09),maxf(6.,side*.15))
		if cell.mutator and not cell.cleared:gem(r.position+Vector2(r.size.x,0),6,PINK)
		if not items_in(cell).is_empty():dot(r.position,5,YELLOW)
	mono(Vector2(95,217),"N",16,ICE,1)
	line(Vector2(95,253),Vector2(95,232),ICE,2.1)
	stroke_path([Vector2(87,240),Vector2(95,232),Vector2(103,240)],ICE,2.1)
	chamber_info(run,chosen)
	info_note(Vector2(82,839),"Travel between cleared rooms.",ICE,364)
	card(Rect2(464,822,27,22),PENDING_TILE,4,PENDING_EDGE,1)
	body(Vector2(503,839),"Unfinished",19,PALE)
	card(Rect2(683,822,27,22),CLEARED_TILE,4,CLEARED_EDGE,1)
	icon(Vector2(696,833),"check",7,MILK)
	body(Vector2(722,839),"Cleared",19,PALE)
	dot(Vector2(893,833),5,YELLOW)
	body(Vector2(914,839),"Pickup",19,PALE)
	gem(Vector2(1045,833),6,PINK)
	body(Vector2(1066,839),"Anomaly",19,PALE)
	button("copy",Rect2(1242,796,253,59),"Seed  "+str(run.code),"flat","",21)

func items_in(cell) -> Array:
	return main.g.drops if cell.index==main.run.at else cell.loot

func map_heading(p:Vector2,symbol:String,label:String,c):
	icon(p+Vector2(17,-8),symbol,16,c)
	bold(p+Vector2(55,0),label,24,c,0,390)

func map_drops(p:Vector2,cell):
	var loot=items_in(cell)
	for i in mini(2,loot.size()):
		var drop=loot[i]
		var gun=drop.kind=="gun"
		var pos=p+Vector2(0,62*i)
		item(pos+Vector2(45,0),drop.id if gun else "heart",88 if gun else 52,-.043)
		bold(pos+Vector2(116,7),C.GUNS[drop.id].name if gun else "First aid",21,MILK,0,173)
		var label="WEAPON" if gun else "+16 HP"
		if gun and not drop.get("mods",{}).is_empty():label="FITTED"
		mono(pos+Vector2(434,6),label,16,ICE if gun else TURQ,2)

func map_store(p:Vector2,cell):
	var stock=cell.shop.get("state",{})
	if stock.is_empty():
		map_heading(p,"ticket","Supply station",YELLOW)
		paragraph(p+Vector2(0,42),"Trade credits for a finding, a weapon or health supplies.",435,21,PALE,false,6,3)
		return
	var count=stock.shop.size()-stock.bought.size()
	map_heading(p,"ticket","Stock   /   %d of %d left"%[count,stock.shop.size()],YELLOW)
	var j=0
	for i in stock.shop.size():
		if i in stock.bought:continue
		var record=stock.shop[i]
		var name="Medkit" if record.kind=="heal" else "Biogel"
		if record.kind=="charm":name=C.CHARMS[record.id].name
		if record.kind=="gun":name=C.GUNS[record.id].name
		var pos=p+Vector2(0,45+36*j)
		if record.kind=="charm":
			family_mark(pos+Vector2(10,-7),record.id,9)
			body(pos+Vector2(31,0),name,21,C.finding_color(record.id),0,274)
		else:body(pos,name,21,MILK,0,305)
		mono(pos+Vector2(433,-2),str(record.price)+" CR",17,YELLOW if record.price<=main.run.tickets else LILAC,2)
		j+=1

func chamber_info(run,chosen:int):
	var cell=run.cells[chosen]
	var z=C.ZONES[run.zone()]
	var here=chosen==run.at
	var can=main.g.cleared and cell.cleared and not here
	var loot=items_in(cell)
	var color=room_col(cell)
	if cell.cleared:color=CLEARED_EDGE
	var panel=Rect2(1011,174,515,598)
	plate_cut(panel,alpha(INK,.79),19,alpha(color,.49),1.3)
	var p=panel.position+Vector2(35,47)
	mono(p,"CHAMBER    /    "+cell.code,17,color)
	mono(p+Vector2(444,0),("HERE   /   " if here else "")+("CLEARED" if cell.cleared else "UNFINISHED"),16,room_edge(cell.cleared),2)
	txt(p+Vector2(-3,58),run.room_name(chosen),47,MILK,0,0,INK,false,447)
	line(p+Vector2(0,85),p+Vector2(445,85),RULE,1.)
	var prize=p+Vector2(0,139)
	var second=p+Vector2(0,309)
	var notes=run.room_notes(chosen)
	var title=notes[0]
	var detail=notes[1]
	var second_color=ICE
	if cell.kind=="supply":
		map_store(prize,cell)
		second.y+=52
		title="One gear refresh"
		detail="Refresh the finding and weapon once for %d credits. Medical supplies stay sold."%(39+run.sector*9)
		if cell.shop.get("state",{}).get("refreshed",false):
			title="Refresh used"
			detail="The remaining stock stays here until you leave the sector."
	elif cell.kind in ["archive","clinic"]:
		var archive=cell.kind=="archive"
		var claim="Sector mapped" if archive else "Treatment used"
		var open="Sector map" if archive else "First aid   /   +48 HP"
		map_heading(prize,"check" if cell.claimed else cell.kind,claim if cell.claimed else open,color)
		var message="Scan the terminal to reveal every room and route." if archive else "Use the medical station when you’re hurt."
		if cell.claimed:message="This station has already been used."
		paragraph(prize+Vector2(0,43),message,434,21,PALE,false,6,3)
		title="Service chamber"
		detail="No hostile waves. You can return from any cleared chamber in this sector."
	elif cell.cleared:
		map_heading(prize,"check","Containment released",CLEARED_EDGE)
		if cell.kind=="boss":
			title="Transfer available"
			detail="Use the transfer gate to continue. You will leave the rest of this sector behind."
		if loot.is_empty():
			body(prize+Vector2(0,44),"No pickups left in this chamber.",21,PALE)
		else:
			map_drops(prize+Vector2(0,59),cell)
			second.y+=38
			if cell.kind!="boss":
				title="Uncollected equipment"
				detail="Return before transferring to the next sector to pick it up."
				second_color=YELLOW
	else:
		var reward=C.REWARDS[cell.reward]
		var label=reward.name
		var desc=reward.desc
		if cell.kind=="boss":
			label=C.FOES[z.boss].name
			desc="Defeat the guardian and seal the final circuit." if run.sector==4 else "Defeat the guardian to open the transfer gate."
		elif run.clears==0 and here:
			label="Choose a charm"
			desc="A special power that hangs from your weapon for the run."
		elif cell.reward=="charm":label=run.Draft.specialty_name(run.discipline(chosen))+"  /  Research"
		map_heading(prize,reward_symbol(cell),label,color)
		paragraph(prize+Vector2(0,42),desc,436,21,PALE,false,6,3)
		if cell.mutator!="":
			title=C.MUTATORS[cell.mutator]
			detail=C.MUTATOR_INFO[cell.mutator]
			second_color=PINK
		if here and not loot.is_empty():
			var names=[]
			for d in loot:names.append(C.GUNS[d.id].name if d.kind=="gun" else "First aid")
			mono(p+Vector2(0,435),"ON FLOOR   /   "+"   +   ".join(names).to_upper(),16,YELLOW,0,439)
	bold(second,title,23,second_color)
	paragraph(second+Vector2(0,37),detail,439,20,PALE,false,6,3)
	var action="Current chamber" if here else "Select this room to travel"
	var symbol="map" if here else "next"
	if not main.g.cleared:
		symbol="lock"
		action="Travel locked during combat"
	elif not here and not cell.cleared:
		action="Enter through a door"
		symbol="right"
		for index in cell.links.values():
			if run.cells[index].cleared:
				action="Enter from "+run.cells[index].code
				if index==run.at:break
		if connecting.size()>1:action="Enter from "+run.cells[connecting[-2]].code
	var a=panel.position+Vector2(32,510)
	var tint=TURQ if can else PALE
	line(a,a+Vector2(451,0),alpha(tint,.26),1.2)
	dot(a+Vector2(24,36),21,alpha(tint,.1))
	icon(a+Vector2(24,36),symbol,12,tint)
	bold(a+Vector2(62,43),action,21,tint,0,391)


func outcome():
	var run=main.run
	var won=main.phase=="win"
	var c=TURQ if won else YELLOW
	var h=C.HEROES[run.hero]
	backdrop(0.82,c)
	dial(Vector2(1241,394),311,h.light,0.67)
	StagePortrait.plot(self,Vector2(1241,394),run.hero,296,.749 if won else .371)
	StagePortrait.reception(self,Vector2(1241,394),296,c,run.hero,true)
	cast(Vector2(1214,462),run.hero,742)
	StagePortrait.circuit(self,run,won)
	grad(Rect2(799,472,full.end.x-799,383),alpha(DEEP,0),DEEP)
	draw_rect(Rect2(799,854,full.end.x-799,full.end.y-854),DEEP)
	mark(Vector2(119,100),28,c)
	spaced(Vector2(170,108),"LAN CO-OP    /    EXPEDITION" if run.coop else "CONTINUUM    /    FLIGHT %03d"%main.profile.stats.arena_runs if run.endless else "FLIGHT RECORDER    /    RUN %03d"%main.profile.stats.attempts,16,c,3.4)
	txt(Vector2(93,220),"Station saved" if won else "Signal lost",95,MILK)
	var reason=main.result_reason
	if reason in C.FOES:reason=C.FOES[reason].name
	if not run.coop and not won and reason!="Run retired":reason="Defeated by "+reason
	body(Vector2(101,273),reason+"    /    "+C.ZONES[run.zone()].name+"   "+run.cell().code,24,PALE)
	line(Vector2(102,313),Vector2(832,313),RULE,1)
	var facts=[["SCORE",run.score],["TIME",C.clock_text(run.elapsed)],["GUARDIANS","%s / 5"%run.bosses.size()],["KILLS",run.kills],["ROOMS CLEARED",run.clears],["FLAWLESS",run.flawless]]
	if run.endless:
		facts[2]=["GUARDIANS",run.bosses.size()]
		facts[4]=["WAVES CLEARED",run.endless_wave]
	for i in facts.size():
		var p=Vector2(105+(i%3)*253,361+109*(i/3))
		mono(p,facts[i][0],16,LILAC)
		txt(p+Vector2(0,54),facts[i][1],48,MILK)
	var v=Vector2(104,580)
	plate_cut(Rect2(v,Vector2(705,89)),alpha(TURQ,0.086),12,alpha(TURQ,0.29))
	icon(v+Vector2(45,44),"data",23,TURQ)
	txt(v+Vector2(91,58),"+%d data"%run.data_earned(),39,TURQ)
	body(v+Vector2(646,38 if run.launch_grant or run.coop else 52),str(main.profile.lab(run.hero).data)+" data for "+C.HEROES[run.hero].short,20,PALE,2,372)
	if run.coop:mono(v+Vector2(646,71),"HALF DATA    /    NO UNLOCK PROGRESS",15,TURQ,2,372)
	elif run.launch_grant:mono(v+Vector2(646,66),"INCLUDES %d DATA FROM FIELD GRANT"%run.grant_amount,15,TURQ,2,372)
	if (not run.coop and not main.profile.new_awards.is_empty()):
		var labels=main.profile.new_awards
		var label=showing_award()
		mono(Vector2(108,717),"UNLOCKED   %d/%d    "%[labels.find(label)+1,labels.size()]+label.to_upper(),17,YELLOW,0,405)
	else:
		mono(Vector2(108,717),C.DIFFICULTIES[run.difficulty].name.to_upper()+"    /    "+h.name.to_upper(),17,c)
	if run.endless or (not run.coop and not main.profile.new_awards.is_empty()):
		button("unlocks",Rect2(542,683,274,53),"View unlocks","flat","locker",20)
	else:button("copy",Rect2(542,683,274,53),"Seed  "+str(run.code),"flat","",20)
	button("retry",Rect2(102,772,319,69),"New co-op run" if run.coop else "Retry arena" if run.endless else ("Retry Redline" if run.anomaly>0 else "New run"),"gold","refresh",25)
	button("crew",Rect2(443,772,284,69),"Crew","normal","",23)
	button("research",Rect2(749,772,298,69),"Research","normal","data",23)
	button("home",Rect2(1069,772,292,69),"Title screen","normal","back",23)
	var hint=""
	match cursor():
		"retry":
			var mode="Continuum" if run.endless else ("Redline" if run.anomaly else "Expedition")
			hint="%s   /   %s   /   %s   /   Fresh seed"%[h.short,mode,C.DIFFICULTIES[main.difficulty].name]
		"crew":hint="Choose a specialist, finish and route."
		"research":hint="Spend data on permanent upgrades for future runs."
		"home":hint="Return to the title screen. Your results are saved."
		"unlocks":hint="Inspect the highlighted unlock." if (not run.coop and not main.profile.new_awards.is_empty()) else "See your progress on remaining unlocks."
		"copy":hint="Copy the route seed to the clipboard."
	if run.coop and cursor()=="retry":hint="Choose a specialist and reconnect in the LAN lobby."
	if hint:body(Vector2(106,754),hint,19,PALE,0,720)

func showing_award() -> String:
	var labels=main.profile.new_awards
	if labels.is_empty():return ""
	if cursor()!="unlocks":award_index=int(age/2.5)%labels.size()
	return str(labels[clampi(award_index,0,labels.size()-1)])
