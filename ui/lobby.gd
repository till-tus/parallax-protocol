extends "res://ui/guide.gd"

const TitleStage=preload("res://ui/title_stage.gd")
var title_stage:TitleStage

func reset_screen(screen:String,default_id:String=""):
	super.reset_screen(screen,default_id)
	if title_stage:
		title_stage.free()
		title_stage=null
	if screen=="home":
		title_stage=TitleStage.new()
		add_child(title_stage)
		title_stage.setup(main.profile)

func update(dt:float):
	super.update(dt)
	if title_stage:title_stage.advance(self,dt)

func home_screen():
	var profile=main.profile
	var has_save=not profile.saved.is_empty()
	title_stage.layout(self)
	draw_rect(full,DEEP)
	var frame=title_stage.frame
	draw_texture_rect(title_stage.get_texture(),frame,false)
	var shade=maxf(frame.position.x+20.,541.)
	grad(Rect2(frame.position,Vector2(shade-frame.position.x,frame.size.y)),DEEP,alpha(DEEP,.84),false)
	grad(Rect2(shade,frame.position.y,252.,frame.size.y),alpha(DEEP,.84),alpha(DEEP,0),false)
	grad(Rect2(full.position.x,full.end.y-305,full.size.x,305),TRANSPARENT,Color("050d2394"))
	dust(59)
	var x=maxf(full.position.x+22.,40.-maxf(0.,full.size.x-1850.)*.095)
	var y=160 if not has_save else 116
	var width=568
	var centre=x+width/2
	mark(Vector2(centre,y-18),43,YELLOW)
	for direction in [-1,1]:
		var start=Vector2(centre+direction*70,y-17)
		grad(Rect2(start.x-131 if direction<0 else start.x,start.y,131,1.4),alpha(YELLOW,0.0 if direction<0 else 0.76),alpha(YELLOW,0.0 if direction>0 else 0.76),false)
		gem(start,3.8,YELLOW)
	lettering(Vector2(centre,y+90),"PARALLAX",91,Color("fff5df"),1,title_font,width,3)
	spaced(Vector2(centre+3,y+145),"PROTOCOL",33,YELLOW,15.4,1,title_font)
	var first=Vector2(x+46,y+215)
	if has_save:
		var s=profile.saved.state
		var arena=s.get("endless",false)
		var stage="CONTINUUM    /    WAVE %02d"%s.room if arena else "%02d   %s"%[s.sector+1,C.ZONES[s.itinerary[s.sector]].name.to_upper()]
		if s.get("anomaly",0)>0:stage="REDLINE   /   "+stage
		button("continue",Rect2(first,Vector2(447,76)),"Continue","gold","play",31)
		mono(first+Vector2(224,103),"%s    /    %s    /    %s"%[C.HEROES[s.hero].short.to_upper(),stage,C.clock_text(s.elapsed)],16,TURQ,1,463)
		first.y+=118
	else:
		button("new",Rect2(first,Vector2(447,76)),"Start run","gold","play",31)
		first.y+=101
	var choices=[["lan","LAN co-op","lan"],["research","Research","data"],["unlocks","Unlocks","locker"],["records","Run records","trophy"],["guide","Field guide","book"],["settings","Settings","settings"],["exit","Quit","exit"]]
	if has_save:choices.push_front(["new","New run","plus"])
	for j in choices.size():
		var pair=choices[j]
		var id=pair[0]
		var spacing=49 if has_save else 56
		var r=Rect2(first+Vector2(0,spacing*j),Vector2(447,spacing-3))
		var hot=selectable(id,r)
		var a=hot_value(id)
		var p=r.position+Vector2(30+wiggle(id),r.size.y*0.5)
		var light=MILK.lerp(YELLOW,a)
		if a>0.001:
			grad(r,alpha(YELLOW,0.154*a),alpha(YELLOW,0),false)
			line(r.position+Vector2(0,5),r.position+Vector2(0,r.size.y-5),alpha(YELLOW,a),3)
		icon(p,pair[2],13.8,PAPER.lerp(YELLOW,a))
		bold(p+Vector2(37,8),pair[1],26,light)
		if id=="research":
			var q=Vector2(r.end.x-32,p.y)
			mono(q+Vector2(0,6),C.HEROES[profile.config.hero].short+"  "+str(profile.lab().data),20,TURQ,2)
			icon(q+Vector2(18,0),"data",10,TURQ)
		if id=="unlocks":
			mono(Vector2(r.end.x-11,p.y+6),"%d / %d"%[profile.rewards().size(),C.HEROES.size()-4+C.KEEPSAKE_GOALS.size()+C.PAINTS.size()-1+2],17,TURQ,2)
		if hot and id not in ["research","unlocks"]:icon(Vector2(r.end.x-34+a*11,p.y),"next",11,YELLOW)
	button("notices",Rect2(full.end-Vector2(158,60),Vector2(138,42)),"Licenses","flat","book",17)
	if age<0.44:
		draw_rect(full,alpha(DEEP,pow(1.-age/0.44,2)))

const TRAITS=["Slipstream","Afterburner","Ablative suit","Matter recycler","Crystal cascade","Live circuit","Sonic wake","Sleight of hand"]

func crew_screen():
	var chosen=main.selected_hero
	var hero=at_index("hero_",chosen)
	var h=C.HEROES[hero]
	var accent=hex(h.light)
	var daily=main.mode=="daily"
	var tier=0 if daily else maxi(1 if main.mode=="redline" else 0,main.difficulty)
	var motion=main.profile.config.motion
	var offset=pow(changed_t/.269,2.)*motion
	var pos=Vector2(1164,474)
	backdrop(1,accent)
	grad(Rect2(683,full.position.y,full.end.x-683,full.size.y),alpha(accent,0),alpha(accent,.135),false)
	dial(pos,354,accent)
	StagePortrait.plot(self,pos,hero,341,.918)
	StagePortrait.reception(self,pos,341,accent,hero,false)
	cast(pos+Vector2(37*offset,-9+sin(now*1.72)*3.25*motion),hero,727)
	grad(Rect2(674,493,full.end.x-674,265),alpha(DEEP,0),DEEP)
	draw_rect(Rect2(674,757,full.end.x-674,full.end.y-757),DEEP)
	mark(Vector2(92,75),25,YELLOW)
	spaced(Vector2(136,61),"PARALLAX   /   LAUNCH BAY",14,YELLOW,2.7)
	txt(Vector2(133,114),"Select a specialist",54,MILK)
	button("back",Rect2(1377,47,154,56),"Back","flat","back",22)
	var locked=not main.profile.hero_available(hero)
	for i in C.HEROES.size():
		var id="hero_"+str(i)
		var r=Rect2(73+92*i,153,84,108)
		var p=r.get_center()+Vector2(0,-14)
		var hot=selectable(id,r)
		var c=hex(C.HEROES[i].light)
		var selected=i==chosen
		plate_cut(r,alpha(c,.197 if selected else .045+hot_value(id)*.064),12,c if selected or hot else RULE,2.1 if selected else 1)
		portrait(p+Vector2(0,-wiggle(id)*.4),i,32+2*hot_value(id),c if selected or hot else RULE)
		bold(p+Vector2(0,55),C.HEROES[i].short,18,c if selected or hot else MILK,1)
		if not main.profile.hero_available(i):
			dot(p,32,alpha(DEEP,.58))
			icon(p,"lock",12,YELLOW)
		if hot:plate_cut(r.grow(3),TRANSPARENT,13,ICE if on_keys else c,1.8)
		if selected and main.profile.hero_available(i):
			dot(r.position+Vector2(13,13),11,c)
			icon(r.position+Vector2(13,13),"check",6,INK)
	var tech={} if daily else main.profile.lab(hero).tech
	var vitality=h.hp+6*tech.get("vital",0)
	txt(Vector2(79,356),h.name,70,MILK)
	spaced(Vector2(82,391),h.type.to_upper(),16,accent,2.8)
	if hero!=chosen:mono(Vector2(714,303),"PREVIEW",16,YELLOW,2)
	icon(Vector2(608,343),"heart",14,PINK)
	txt(Vector2(636,355),vitality,38,MILK)
	mono(Vector2(714,389),Notes.decimal(h.speed)+" M/S",17,PALE,2)
	line(Vector2(81,414),Vector2(723,414),RULE,1)
	reaction_icon(Vector2(106,467),hero,24,accent)
	bold(Vector2(155,456),h.ability,26,MILK)
	mono(Vector2(713,455),main.key_text("power")+"   /   %.1f S"%(h.cooldown/(1.+.05*tech.get("ability",0))),17,accent,2,286)
	paragraph(Vector2(155,489),h.active,553,21,PALE)
	gem(Vector2(106,567),11,accent,false,2.45)
	gem(Vector2(106,567),4,accent)
	bold(Vector2(155,570),TRAITS[hero],24,MILK)
	mono(Vector2(713,569),"PASSIVE",16,accent,2)
	paragraph(Vector2(155,603),h.passive,553,21,PALE)
	crew_route(tier,daily)
	starter_kit(h,accent,hero)
	var preview=at_index("tier_")
	if preview>=0:
		var t=C.DIFFICULTIES[preview]
		var score=t.score*(1.25 if main.mode=="redline" else 1.)
		var numbers="%d%% enemy HP    /    %d%% damage    /    %d%% shot speed    /    ×%s score"%[roundi(t.hp*100),roundi(t.dmg*100),roundi(t.speed*100),Notes.decimal(score,3)]
		body(Vector2(82,681),numbers,19,PAPER,0,671)
	elif locked:
		icon(Vector2(102,672),"lock",12,YELLOW)
		bold(Vector2(135,681),C.HERO_GOALS[hero],20,YELLOW,0,600)
	elif armed("inspect_starter"):
		var stats=Notes.profile(h.gun,null,tech.get("power",0))
		var fields=["DAMAGE","FIRE RATE","MAGAZINE","RELOAD"]
		var values=[stats.damage,stats.rate,stats.capacity,stats.reload]
		for i in 4:
			var p=Vector2(83+164*i,665)
			mono(p,fields[i],15,accent)
			bold(p+Vector2(0,28),values[i],20,MILK,0,155)
	elif hero!=chosen:
		mono(Vector2(82,680),"SELECT TO EQUIP",16,YELLOW)
		bold(Vector2(263,682),C.GUNS[h.gun].name+"    /    "+h.ability,20,MILK,0,449)
	elif cursor()=="routes":body(Vector2(81,682),"Change the route or enter a six-digit seed.",20,PAPER)
	elif main.lan.selected:
		body(Vector2(82,682),"Two players on the same network. The host chooses difficulty.",20,PAPER)
	elif cursor()=="deploy" and not main.profile.saved.is_empty():
		icon(Vector2(101,676),"refresh",13,YELLOW)
		bold(Vector2(133,682),"Deploying will replace your suspended run.",20,YELLOW)
	var blocked=not main.profile.hero_available(chosen)
	var cta="Deploy "+C.HEROES[chosen].short if hero!=chosen else "Deploy"
	if main.lan.selected:cta="LAN lobby"
	button("deploy",Rect2(1181,759,344,82),"Locked" if blocked else cta,"gold","lock" if blocked else "play",30,blocked)

func starter_kit(h,accent,hero):
	var unlocked=main.profile.open_paints()
	var scheme=at_index("paint_",main.paint)
	var gun=C.GUNS[h.gun]
	var paint=C.PAINTS[scheme]
	var preview=scheme!=main.paint
	var r=Rect2(805,562,696,135)
	var hit=Rect2(805,562,441,135)
	var hot=selectable("inspect_starter",hit)
	plate_cut(r,Color("0c1a32ef"),16,alpha(accent,.56))
	if hot:plate_cut(hit,alpha(accent,.07),15,ICE,1.6)
	gun_finish(Vector2(929,629),h.gun,244+wiggle("inspect_starter"),scheme,-.075)
	txt(Vector2(1062,613),gun.name,36,MILK,0,0,INK,false,178)
	mono(Vector2(1064,641),gun.tag,16,accent,0,168)
	mono(Vector2(1064,672),"STARTER",15,LILAC)
	line(Vector2(1247,575),Vector2(1247,683),alpha(RULE,.83),1.)
	mono(Vector2(1270,589),("TRY   /   " if preview else "")+paint.name.to_upper(),16,YELLOW if preview else PALE,0,210)
	for i in C.PAINTS.size():
		var p=Vector2(1289+43*(i%5),619+44*(i/5))
		var id="paint_"+str(i)
		var hover=selectable(id,Rect2(p-Vector2.ONE*20,Vector2.ONE*40))
		dot(p,15,hex(C.PAINTS[i].color))
		dot(p,6.6,hex(C.PAINTS[i].accent))
		if not unlocked[i]:
			dot(p,16,Color("081727b8"))
			icon(p,"lock",8.6,PALE)
		if main.paint==i:arc(p,18,1,accent,2)
		if hover:plate_cut(Rect2(p-Vector2.ONE*20,Vector2.ONE*40),TRANSPARENT,8,YELLOW,2)
	if not cursor().begins_with("paint_"):
		var list=PackedStringArray()
		for weapon in C.ARSENALS[hero]:list.append(C.GUNS[weapon].name)
		mono(Vector2(804,738),"ARSENAL",15,accent)
		bold(Vector2(897,738),"   /   ".join(list),18,PAPER,0,604)
	else:
		var label="Equipped" if not preview else ("Select to equip" if unlocked[scheme] else "Locked")
		var text=label+"    /    "+paint.goal
		if not unlocked[scheme]:icon(Vector2(828,730),"lock",11,YELLOW)
		bold(Vector2(850,738),text,18,PAPER,0,648)

func crew_route(tier:int,daily:bool):
	var divider=712
	draw_rect(Rect2(full.position.x,divider,full.size.x,full.end.y-divider),Color("0e1a31"))
	line(Vector2(full.position.x,divider),Vector2(full.end.x,divider),RULE,1.3)
	mono(Vector2(77,753),"ROUTE",16,YELLOW)
	mono(Vector2(633,753),"DIFFICULTY",16,YELLOW)
	var route=ROUTES[main.mode]
	var desc=route.name if main.mode!="seed" else "Seed   "+main.seed_text
	var box=Rect2(76,770,496,54)
	var hover=selectable("routes",box,main.lan.selected)
	var hue=hex(route.color)
	marker(box,hue,false,hover,hot_value("routes"))
	icon(Vector2(110,797),route.icon,13,hue)
	bold(Vector2(141,805),"LAN co-op   /   Expedition" if main.lan.selected else desc,22,MILK)
	if not main.lan.selected:
		mono(Vector2(519,803),"CHANGE",15,hue,2)
		icon(Vector2(541+wiggle("routes"),797),"next",10,hue)
	for i in 3:
		var disabled=(daily and i!=0) or (main.mode=="redline" and i==0)
		button("tier_"+str(i),Rect2(632+169*i,770,157,54),C.DIFFICULTIES[i].name,"normal","",20,disabled,tier==i)
	body(Vector2(77,861),"Half research data. Solo unlocks stay separate." if main.lan.selected else route.rule,18,LILAC,0,510)
	var hint=C.DIFFICULTIES[tier].text
	if tier==0:
		hint="Endless waves. A guardian every fifth wave." if main.mode=="continuum" else "Five sectors. Standard enemy pressure."
	body(Vector2(633,861),hint,18,LILAC,0,487)

const LAB_NOTES={
	"vital":"Increases both starting and maximum HP. Biogel still adds 10 max HP during a run.",
	"power":"Applies to both weapons and to volleys replayed from the original shot.",
	"mobility":"Each spent dash becomes available sooner. Ayla can store two charges.",
	"sustain":"Heal after clearing a chamber, or after waves two and four of each Continuum cycle.",
	"ability":"Shortens specialist recovery and the firing interval of the Orbiter satellite.",
	"fortune":"The first rerolls cost no credits. Each choice still allows up to two rerolls.",
	"reserve":"Once per run, survive a fatal hit. Further ranks raise recovery HP. Disabled in Redline.",
	"economy":"Bring extra credits to your first supply station or spend them on a reroll."
}

func research_screen():
	var profile=main.profile
	var who=main.lab_hero
	var book=profile.lab(who)
	var pilot=C.HEROES[who]
	var accent=hex(pilot.color)
	backdrop(1.,accent)
	header("Research lab",pilot.name.to_upper()+"    /    PERSONAL DATA    /    %02d RANKS"%profile.research_level(who),accent)
	currency(Vector2(1167,84),book.data)
	var start=Vector2(75,216)
	for n in C.HEROES.size():
		var tab=Rect2(75+n*182,145,171,55)
		var entry="lab_"+str(n)
		var unlocked=profile.hero_available(n)
		var active=n==who
		var hue=hex(C.HEROES[n].color)
		var hover=selectable(entry,tab) if unlocked else false
		marker(tab,hue,active,hover,hot_value(entry),10.)
		portrait(tab.position+Vector2(28,27),n,19,hue if unlocked else RULE)
		if not unlocked:
			dot(tab.position+Vector2(28,27),20,alpha(DEEP,.58))
			icon(tab.position+Vector2(28,27),"lock",9,ICE)
		bold(tab.position+Vector2(57,24),C.HEROES[n].short,19,MILK if unlocked else LILAC,0,108)
		if unlocked:
			icon(tab.position+Vector2(65,39),"data",7.5,hue)
			mono(tab.position+Vector2(82,45),profile.lab(n).data,15,hue if active else ICE,0,86)
		else:mono(tab.position+Vector2(58,45),"LOCKED",14,LILAC)
	var symbols=["heart","bolt","dash","heal","clock","refresh","star","ticket"]
	for i in C.RESEARCH.size():
		var spec=C.RESEARCH[i]
		var r=Rect2(start+Vector2((i%4)*365,(i/4)*242),Vector2(351,226))
		var id="invest_"+str(i)
		var n=book.tech.get(spec.id,0)
		var cost=profile.cost(i,who)
		var can=cost>=0 and cost<=book.data
		var c=hex(spec.color)
		var hot=selectable(id,r)
		var p=r.position+Vector2(24,16)
		marker(r,c,false,hot,hot_value(id),15)
		var q=p+Vector2(20,21)
		dot(q,21,alpha(c,.136))
		icon(q,symbols[i],12.5,c)
		mono(p+Vector2(301,27),"%02d   /   %02d"%[n,spec.cost.size()],17,c,2)
		txt(p+Vector2(0,81),spec.name,37,MILK)
		paragraph(p+Vector2(0,113),spec.effect,303,18,PALE,false,4,2)
		ranks(p+Vector2(0,165),n,spec.cost.size(),c,148)
		if cost>=0:
			plate_cut(Rect2(p+Vector2(169,147),Vector2(137,43)),TURQ if can else INK,9,alpha(TURQ,.36))
			icon(p+Vector2(205,169),"data",11,INK if can else LILAC)
			bold(p+Vector2(251,176),cost,22,INK if can else PALE,1)
			if can:icon(p+Vector2(285,169),"plus",7,INK)
		else:
			icon(p+Vector2(188,168),"check",10,c)
			mono(p+Vector2(301,175),"MAX RANK",17,c,2)
	var i=at_index("invest_")
	var r=Rect2(75,709,1446,134)
	if i<0:
		plate_cut(r,alpha(DARK,.886),14,RULE)
		icon(Vector2(142,776),"data",25,TURQ)
		bold(Vector2(211,763),pilot.short+"’s data and upgrades stay with "+pilot.short,24,MILK)
		body(Vector2(211,800),"Only this specialist benefits from these ranks. Daily circuits use base equipment. Data survives defeat." if book.grant_claimed else "Clear %d fights in one run with this specialist for a one-time grant of %d data. Daily circuits use base equipment."%[main.Run.GRANT_CHAMBERS,main.Run.FIRST_FIELD_GRANT/2 if book.get("half_grant",false) else main.Run.FIRST_FIELD_GRANT],20,PALE)
		return
	var spec=C.RESEARCH[i]
	var c=hex(spec.color)
	var cost=profile.cost(i,who)
	var remaining=book.data-cost
	var rank=book.tech.get(spec.id,0)
	plate_cut(r,DARK.lerp(c,.037),14,alpha(c,.51))
	var p=r.position+Vector2(28,36)
	mono(p,"CURRENT   /   "+spec.name.to_upper(),16,c)
	bold(p+Vector2(0,33),Notes.permanent(spec.id,rank),22,MILK,0,323)
	if cost>=0:
		icon(p+Vector2(355,21),"next",13,c)
		mono(p+Vector2(401,0),"RANK %d"%[rank+1],16,c)
		bold(p+Vector2(401,33),Notes.permanent(spec.id,rank+1),22,MILK,0,324)
	else:
		icon(p+Vector2(357,19),"check",14,TURQ)
		bold(p+Vector2(401,28),"Fully researched",23,TURQ)
	body(p+Vector2(0,74),LAB_NOTES[spec.id],20,PALE,0,1008)
	line(p+Vector2(1045,-13),p+Vector2(1045,77),alpha(c,.414),1.5)
	if cost<0:
		mono(p+Vector2(1089,8),"ALL RANKS ACQUIRED",16,TURQ)
		bold(p+Vector2(1089,54),"Ready for deployment",23,MILK,0,300)
	else:
		mono(p+Vector2(1089,8),"INVEST %d DATA"%cost,16,TURQ if remaining>=0 else YELLOW)
		var note="%d data left"%remaining if remaining>=0 else "Need %d more data"%(-remaining)
		bold(p+Vector2(1089,54),note,24,MILK,0,300)

const PREF_NOTES={
	"look":"Adjust mouse turn speed. Steady aim also reduces sensitivity for precision shots.",
	"gamepad":"Set the turn speed of the look stick. This leaves mouse aim unchanged.",
	"invert":"Reverse vertical look on both mouse and controller.",
	"toggle_focus":"Switch steady aim on and off with a tap, or hold the button to aim.",
	"wheel_swap":"Scroll to cycle weapons. A separate binding takes priority over that scroll direction.",
	"vibration":"Use controller feedback during combat on supported devices.",
	"swap_sticks":"Move with the right stick and aim with the left. Menus still use the left stick.",
	"fov":"Widen your peripheral view without changing the weapon scale.",
	"motion":"Turn down camera movement and weapon sway. Attack warnings remain visible.",
	"weapon_size":"Change the size of the weapon, hands and charms. Ammunition stays on the weapon.",
	"crosshair":"Choose an adaptive cross, a circle or a single dot. Hit confirmation stays visible.",
	"damage_text":"Display damage beside enemies as shots connect.",
	"cooldown_keys":"Show the current bindings beside the dash and specialist ability icons.",
	"hints":"Show how to activate each chamber’s scientific instrument.",
	"master":"Control the entire mix, including the score and voices.",
	"music":"Adjust the score. It plays during menus, combat and supply stops.",
	"sound":"Control weapons, enemies, ambience and interface sounds together.",
	"ambience":"Adjust the background hum and machinery of the station.",
	"menu_volume":"Adjust selection sounds and other interface cues.",
	"voice_volume":"Set specialist and mission control volume. Subtitles are independent.",
	"weapon_volume":"Set weapon volume independently of enemy warning sounds.",
	"threat_volume":"Adjust enemy fire and warning cues. Both use the overall effects level.",
	"stereo":"Narrow the mix toward mono or widen it for stronger directional cues.",
	"mute_unfocused":"Silence the game when you switch to another window.",
	"subtitles":"Show the speaker and dialogue for specialist and station radio calls.",
	"quality":"The preview shows the selected preset. Return to play to rebuild the chamber.",
	"fullscreen":"Use the entire display. You can also switch with F11.",
	"vsync":"Synchronize frames to the display refresh rate to reduce tearing.",
	"fps_limit":"Drag left to uncap. V-Sync can still limit FPS to the display refresh rate.",
	"limit_background":"Limit the game to 30 FPS when another window has focus.",
	"world_scale":"FSR upscales the room to save GPU time. Your weapon and interface stay sharp.",
	"hdr_output":"Auto uses HDR when your display and Windows support it. Otherwise the game stays in SDR.",
	"flashes":"Reduce bright weapon bursts and impact flashes. Attack warnings remain visible.",
	"show_fps":"Show a frames-per-second counter during play.",
	"ui_scale":"Resize menus and HUD elements while keeping the crosshair centered.",
	"reset_settings":"Restore all three settings pages. Remapped controls and progression are kept.",
	"controls":"Change bindings for the keyboard, mouse or controller.",
	"legal":"View production credits, the engine and font licenses."
}
const RANGE_NOTES=[
	"Preserves the full contrast between quiet machinery and heavy impacts.",
	"Softens loud peaks while keeping enemy cues clear.",
	"Reduces loud impacts and brings quieter sounds forward."
]
const QUALITY_NOTES=[
	"Simplified lighting and edge smoothing. The default 3D scale is 78%.",
	"Edge smoothing, glow and dynamic shadows. The default 3D scale is 100%.",
	"Temporal anti-aliasing, contact shadows, reflections and volumetric light."
]

func display_preset(cfg):
	var q=cfg.quality
	var r=Rect2(78,502,422,158)
	station_photo("display_"+str(q),r,ICE)
	var p=Vector2(547,526)
	mono(p,"PRESET   /   "+["ECONOMY","BALANCED","CINEMATIC"][q],17,TURQ)
	var pixels=get_window().size
	txt(p+Vector2(0,63),"%d × %d"%[pixels.x,pixels.y],48,MILK)
	mono(p+Vector2(286,37),"%d%% 3D SCALE"%roundi(get_viewport().scaling_3d_scale*100.),17,ICE)
	var hz=DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	if hz>0.:mono(p+Vector2(286,63),"%d HZ DISPLAY"%roundi(hz),17,ICE)
	var hdr="HDR off"
	if cfg.hdr_output:hdr="HDR active" if DisplayServer.window_is_hdr_output_enabled() else "HDR auto"
	button("toggle_hdr_output",Rect2(p+Vector2(503,21),Vector2(196,44)),hdr,"normal","",19)
	var percent=main.WORLD_SCALES[cfg.world_scale]
	var label="Preset scale" if not percent else "FSR %d%%"%percent
	button("cycle_world_scale",Rect2(p+Vector2(718,21),Vector2(254,44)),label,"normal","refresh",19)
	paragraph(p+Vector2(1,111),QUALITY_NOTES[q],940,21,PALE,false,6,2)

func settings_note(key:String,title:String,cfg):
	var note=RANGE_NOTES[cfg.dynamic_range] if key=="dynamic_range" else PREF_NOTES.get(key,"")
	if key=="fps_limit" and on_keys:
		note="Left and right adjust by 1 FPS. Confirm cycles common limits. V-Sync also applies."
	if key=="fov":
		var horizontal=rad_to_deg(2.*atan(tan(deg_to_rad(cfg.fov)*.5)*get_viewport_rect().size.aspect()))
		note="%d° vertical   /   %d° horizontal on this display. %s"%[roundi(cfg.fov),roundi(horizontal),note]
	if note=="" or title=="":return
	var p=Vector2(80,699)
	mono(p,title.to_upper(),17,TURQ,0,324)
	line_separator(p+Vector2(337,-6),17)
	body(p+Vector2(360,1),note,19,PALE,0,1082)

func line_separator(p:Vector2,extent:float):
	line(p-Vector2(0,extent),p+Vector2(0,extent),alpha(ICE,.36),1.25)

func settings_screen():
	var cfg=main.profile.config
	var page=main.prefs_tab
	backdrop(0.94)
	header("Settings","STATION   /   PREFERENCES")
	for i in 3:
		button("pref_"+str(i),Rect2(73+232*i,163,219,57),["Gameplay","Sound","Display"][i],"tab","",23,false,page==i)
	button("controls",Rect2(1178,163,340,55),"Remap controls","normal","settings",21)
	var columns=[
		[[["look","Mouse sensitivity"],["gamepad","Controller sensitivity"],["invert","Invert vertical aim"],["toggle_focus","Toggle steady aim"],["wheel_swap","Scroll to switch"],["vibration","Controller vibration"],["swap_sticks","Swap aim and move sticks"]],
		[["fov","Field of view (FOV)"],["motion","Camera motion"],["weapon_size","Weapon scale"],["crosshair","Reticle"],["damage_text","Damage numbers"],["cooldown_keys","Ability hotkeys"],["hints","Experiment tips"]]],
		[[["master","Master volume"],["music","Music"],["sound","All effects"],["ambience","Station ambience"],["menu_volume","Interface"],["voice_volume","Dialogue"]],
		[["weapon_volume","Your weapons"],["threat_volume","Enemy cues"],["stereo","Stereo width"],["dynamic_range","Dynamic range"],["mute_unfocused","Mute in background"],["subtitles","Subtitles"]]],
		[[["quality","Visual quality"],["fullscreen","Fullscreen"],["vsync","Vertical sync"],["fps_limit","FPS limit"],["fov","Field of view (FOV)"]],
		[["flashes","Weapon flashes"],["ui_scale","Interface size"],["show_fps","FPS counter"],["limit_background","30 FPS in background"],["weapon_size","Weapon scale"]]]
	][page]
	var selected=["","dynamic_range","quality"][page]
	var title=["","Dynamic range","Visual quality"][page]
	for j in 2:
		var x=78+753*j
		for i in columns[j].size():
			var data=columns[j][i]
			var key=data[0]
			var p=Vector2(x,256+52*i if page==2 else 268+60*i)
			var token=("slider_" if main.SLIDERS.has(key) else ("toggle_" if cfg[key] is bool else "cycle_"))+key
			var zone=Rect2(p-Vector2(9,26),Vector2(714,52)) if page==2 else Rect2(p-Vector2(9,28),Vector2(714,56))
			var preview=cursor()==token if on_keys else zone.has_point(last_pointer)
			if not dragging.is_empty():preview=dragging==token
			if preview:
				selected=key
				title=data[1]
				plate_cut(zone,alpha(ICE,.076),7)
				line(p+Vector2(-9,-17),p+Vector2(-9,17),ICE,2.1)
			body(p+Vector2(0,8),data[1],22,MILK,0,280 if main.SLIDERS.has(key) else 397)
			var bottom=26 if page==2 else 33
			line(p+Vector2(0,bottom),p+Vector2(692,bottom),alpha(RULE,0.5),1)
			if main.SLIDERS.has(key):
				var param=main.SLIDERS[key]
				var value=(maxf(cfg[key],param[0])-param[0])/(param[1]-param[0])
				var r=Rect2(p+Vector2(290,-22),Vector2(294,44))
				var id="slider_"+key
				var hot=selectable(id,r)
				var c=YELLOW if hot or dragging==id else TURQ
				if hot and on_keys:plate_cut(r,TRANSPARENT,7,ICE,1.35)
				bar(Rect2(r.position+Vector2(9,19),Vector2(276,6)),value,c)
				if key=="fps_limit":
					for target in main.FRAME_LIMITS:
						var tick=r.position+Vector2(9.+276.*(target-param[0])/(param[1]-param[0]),22)
						line(tick-Vector2(0,5),tick+Vector2(0,5),alpha(ICE,.67),1.25)
				var l=r.position+Vector2(9+value*276,22)
				dot(l,10.5,INK)
				dot(l,8.0,c)
				var display="%d%%"%roundi(cfg[key]*100)
				if key=="look":display="%d%%"%roundi(100.0*cfg[key]/main.Profile.DEFAULT_SETTINGS.look)
				if key=="fov":display="%d°"%roundi(cfg[key])
				if key=="fps_limit":display="%d FPS"%cfg[key] if cfg[key] else "Uncapped"
				mono(p+Vector2(688,6),display,20,c,2)
			elif cfg[key] is bool:
				var r=Rect2(p+Vector2(531,-21),Vector2(157,43))
				var id="toggle_"+key
				var hot=selectable(id,r)
				var c=TURQ if cfg[key] else LILAC
				if hot:card(r,alpha(MILK,0.071),8,ICE if on_keys else TRANSPARENT,1)
				mono(r.position+Vector2(59,28),"ON" if cfg[key] else "OFF",17,c,2)
				card(Rect2(r.position+Vector2(80,8),Vector2(65,27)),alpha(c,0.21),14,c,1)
				dot(r.position+Vector2(131 if cfg[key] else 94,21.5),9,c)
			else:
				var vals={"ui_scale":["Compact","Standard","Large"],"quality":["Economy","Balanced","Cinematic"],"crosshair":["Adaptive","Circle","Dot"],"dynamic_range":["Studio","Balanced","Night"]}[key]
				button("cycle_"+key,Rect2(p+Vector2(434,-22),Vector2(254,44)),vals[cfg[key]],"normal","refresh",19)
	if page==2:
		display_preset(cfg)
		if cursor()=="cycle_world_scale":
			selected="world_scale"
			title="3D scale"
		elif cursor()=="toggle_hdr_output":
			selected="hdr_output"
			title="HDR output"
	if cursor() in ["reset_settings","legal","controls"]:
		selected=cursor()
		title={"reset_settings":"Restore defaults","legal":"Credits & licenses","controls":"Remap controls"}[selected]
	settings_note(selected,title,cfg)
	line(Vector2(75,766),Vector2(1525,766),RULE,1)
	var hints=[("Use left and right to adjust a slider." if on_keys else "Drag a slider to fine-tune its value."),"Release a sound slider to preview it. Music plays while you adjust it.","F11 toggles fullscreen. Quality changes apply when you return to play."]
	info_note(Vector2(84,831),hints[page],YELLOW,837)
	button("legal",Rect2(925,795,277,54),"Credits & licenses","flat","book",19)
	button("reset_settings",Rect2(1212,795,312,54),"Restore defaults","flat","refresh",20)

func controls_screen():
	backdrop(0.94)
	header("Remap controls","STATION   /   INPUT")
	var gamepad=main.binding_pad
	button("device_0",Rect2(74,163,281,55),"Keyboard & mouse","tab","",21,false,not gamepad)
	button("device_1",Rect2(373,163,232,55),"Controller","tab","",21,false,gamepad)
	var actions=(main.binds.PAD if gamepad else main.binds.DEFAULT).keys()
	for i in actions.size():
		var id=actions[i]
		var p=Vector2(83+754*(i%2),271+68*(i/2))
		body(p+Vector2(0,8),main.binds.NAMES[id],22,MILK)
		var key=main.binds.get_text(id,gamepad)
		button("bind_"+id,Rect2(p+Vector2(397,-24),Vector2(271,48)),key,"normal","",20)
		line(p+Vector2(0,34),p+Vector2(675,34),alpha(RULE,0.66),1.2)
	if gamepad:
		var sticks="Right stick to move and left stick to look." if main.profile.config.swap_sticks else "Left stick to move and right stick to look."
		info_note(Vector2(83,659),sticks+" Start opens the pause menu.",YELLOW,1180)
		info_note(Vector2(83,711),"Menu navigation stays on the D-pad, A to confirm and B to go back.",YELLOW,1180)
	info_note(Vector2(83,831),"Choose an action and press the new input. Occupied bindings swap automatically.",TURQ,1028)
	button("reset_keys",Rect2(1175,795,347,55),"Reset this device","flat","refresh",20)
	if main.change_key!="":
		draw_rect(full,alpha(DEEP,0.914))
		mono(MID-Vector2(0,100),main.binds.NAMES[main.change_key].to_upper(),24,YELLOW,1)
		txt(MID-Vector2(0,18),"Press a controller button" if gamepad else "Press a key or mouse button",59,MILK,1)
		body(MID+Vector2(0,47),"Start or Esc to cancel" if gamepad else "Esc to cancel",23,PALE,1)

func licenses_screen():
	backdrop()
	header("Credits & licenses","PARALLAX    /    MISSION FILE")
	mark(Vector2(354,444),150,YELLOW)
	var lines=[
		["Parallax Protocol","An original first-person roguelite aboard a research station fractured by its own experiment."],
		["Engine","Powered by Godot Engine %s. Copyright © 2014–present Godot Engine contributors, © 2007–2014 Juan Linietsky, Ariel Manzur."%Engine.get_version_info().string.get_slice("-",0)],
		["Typefaces","Barlow Condensed, Space Grotesk, IBM Plex Mono and Orbitron. Distributed under the SIL Open Font License."],
		["Production","Original procedural geometry and shaders. Crew and cover artwork created with OpenAI ImageGen. Music, effects and voices created with Sound."]]
	for i in lines.size():
		var p=Vector2(625,247+144*i)
		txt(p,lines[i][0],39,MILK)
		paragraph(p+Vector2(0,39),lines[i][1],819,21,PALE,false,6)
	button("notices",Rect2(625,793,340,56),"Third-party licenses","normal","book",21)

const NOTICE_ROWS=21
var notice_lines:=PackedStringArray()
var notice_sections:={"notice_engine":0}
var notice_page:=0

func load_notices():
	var headings={"COMPONENTS USED BY GODOT ENGINE":"notice_components","COMPONENT LICENSE TEXTS":"notice_terms","BarlowCondensed":"notice_fonts"}
	for raw in FileAccess.get_file_as_string("res://assets/notices.txt").split("\n"):
		var row=raw.trim_suffix("\r").replace("\t","    ")
		if headings.has(row):
			# Start each section on a fresh page for direct navigation.
			while notice_lines.size()%NOTICE_ROWS:notice_lines.append("")
			notice_sections[headings[row]]=notice_lines.size()/NOTICE_ROWS
		while row.length()>104:
			var cut=row.rfind(" ",104)
			if cut<=0:cut=104
			notice_lines.append(row.left(cut))
			row=row.substr(cut).trim_prefix(" ")
		notice_lines.append(row)
	while not notice_lines.is_empty() and notice_lines[-1].is_empty():
		notice_lines.resize(notice_lines.size()-1)

func turn_notice(direction:int):
	notice_page=clampi(notice_page+direction,0,maxi(0,ceili(float(notice_lines.size())/NOTICE_ROWS)-1))

func notices_screen():
	if notice_lines.is_empty():load_notices()
	backdrop()
	header("Third-party licenses","PARALLAX    /    MISSION FILE")
	var pages=ceili(float(notice_lines.size())/NOTICE_ROWS)
	var active="notice_engine"
	for id in notice_sections:
		if notice_sections[id]<=notice_page:active=id
	var labels=["Godot Engine","Components","License texts","Fonts"]
	var i=0
	for id in notice_sections:
		button(id,Rect2(84+i*215,156,208,46),labels[i],"tab","",20,false,id==active)
		i+=1
	mono(Vector2(1490,186),"PAGE  %d / %d"%[notice_page+1,pages],18,TURQ,2)
	plate_cut(Rect2(84,220,1432,568),DEEP,14,RULE)
	var start=notice_page*NOTICE_ROWS
	for j in mini(NOTICE_ROWS,notice_lines.size()-start):
		mono(Vector2(112,253+j*26),notice_lines[start+j],20,PALE,0,1376)
	body(Vector2(94,840),"Mouse wheel or Page Up / Page Down",19,LILAC)
	button("notice_prev",Rect2(1096,804,196,52),"Previous","normal","back",21,notice_page==0)
	button("notice_next",Rect2(1304,804,196,52),"Next","normal","next",21,notice_page+1>=pages)

func confirmation():
	backdrop(0.87)
	var label="Exit to desktop?"
	var tip="Leave Parallax Protocol."
	var action="Quit"
	if main.confirm_action=="reset_keys":
		label="Reset controller bindings?" if main.binding_pad else "Reset keyboard and mouse?"
		tip="Only this device’s controls will return to their defaults."
		action="Reset controls"
	elif main.confirm_action=="reset_settings":
		label="Restore default settings?"
		tip="Gameplay, sound and display settings will reset. You keep your controls and progress."
		action="Restore"
	elif main.confirm_action=="retire":
		label="Retire this run?"
		tip="You keep all research data. The current run will end."
		action="Retire"
		if main.lan.team:
			label="Leave co-op?"
			tip="This ends the run for both players. Your research data is already banked."
			action="Leave"
	elif main.confirm_action=="restart":
		label="Replace your saved run?"
		tip="You keep your research data. The previous run will be recorded as retired."
		action="Replace"
	plate_cut(Rect2(355,257,890,380),CARD,23,RULE)
	mark(Vector2(800,313),24,YELLOW)
	txt(Vector2(800,395),label,55,MILK,1)
	paragraph(Vector2(800,452),tip,714,23,PALE,true)
	button("back",Rect2(466,529,314,63),"Cancel","normal","",24)
	button("confirm",Rect2(815,529,314,63),action,"red","",24)

func seed_screen():
	backdrop(1.,TURQ)
	header("Route seed","LAUNCH BAY    /    REPLAY")
	var n=main.seed_draft.length()
	var valid=n==6 and int(main.seed_draft)>=100000
	var box=Rect2(77,203,787,610)
	plate_cut(box,alpha(DARK,.774),21,alpha(TURQ,.424),1.3)
	spaced(Vector2(133,277),"REPLAY AN EXPEDITION",16,TURQ,3.)
	txt(Vector2(132,354),"Set a route seed",61,MILK)
	body(Vector2(133,402),"Type or paste six digits, or use the keypad.",23,PALE)
	for i in 6:
		var p=Vector2(133+i*115,450)
		var digit=main.seed_draft[i] if n>i else ""
		plate_cut(Rect2(p,Vector2(101,108)),CARD,13,TURQ if i==n else RULE,2)
		if i==n:line(p+Vector2(34,80),p+Vector2(67,80),TURQ,2.4)
		mono(p+Vector2(50,74),digit,52,MILK,1)
	if valid:
		var path=main.Run.path_for(int(main.seed_draft))
		mono(Vector2(135,631),"SECTOR ORDER",16,LILAC)
		for j in path.size():
			var z=C.ZONES[path[j]]
			var center=Vector2(177+143*j,704)
			if j<4:line(center+Vector2(32,0),center+Vector2(111,0),RULE,2)
			arc(center,31,.917,z.color,2.5,-1.513)
			mono(center+Vector2(0,7),z.short,17,z.color,1)
	else:
		paragraph(Vector2(135,632),"The same seed recreates the layout. Your specialist, equipment and decisions can still change which research you find.",653,23,PALE,false,8)
	for i in 10:
		var value=(i+1)%10
		var col=i%3 if i<9 else 1
		var r=Rect2(928+203*col,203+114*(i/3),188,98)
		button("digit_"+str(value),r,str(value),"normal","",32,n==6 or (value==0 and n==0))
	button("erase_digit",Rect2(928,545,188,98),"Delete","flat","back",21,n==0)
	button("reset_digits",Rect2(1334,545,188,98),"Clear","flat","refresh",21,n==0)
	button("apply_seed",Rect2(928,707,594,106),"Use seed","gold","check",29,not valid)

func lan_screen():
	var link=main.lan
	var hero=C.HEROES[main.selected_hero]
	backdrop(.92,TURQ)
	header("LAN co-op","EXPEDITION    /    TWO PLAYERS",TURQ)
	portrait(Vector2(130,226),main.selected_hero,42,hero.light)
	txt(Vector2(201,226),hero.name,41,MILK)
	mono(Vector2(204,258),hero.type.to_upper(),16,hero.light)
	mono(Vector2(1497,220),"GAME VERSION    "+link.version,19,TURQ,2)
	body(Vector2(1497,257),"Both players need the same version on the same local network.",21,PALE,2)
	var idle=link.state==link.IDLE
	var hosting=link.state==link.LISTENING
	for i in 2:
		var tint=YELLOW if i==0 else TURQ
		var active=idle or link.seat==i
		var r=Rect2(83+i*731,308,703,344)
		var p=r.position+Vector2(42,0)
		plate_cut(r,alpha(CARD,.81),23,alpha(tint,.6) if active else RULE,1.5)
		icon(p+Vector2(17,58),"lan" if i==0 else "next",16,tint)
		txt(p+Vector2(58,72),"Host a run" if i==0 else "Join a run",43,MILK)
		if i==0:
			body(p+Vector2(0,116),"Share your IPv4 address with one teammate.",22,PALE)
			if not idle and link.seat==0:
				var ips="   /   ".join(link.addresses) if link.addresses else "No private IPv4 address found"
				mono(p+Vector2(0,183),ips,24,tint,0,610)
			else:
				mono(p+Vector2(0,182),"DIFFICULTY",17,PALE)
				bold(p+Vector2(155,184),C.DIFFICULTIES[main.difficulty].name,26,YELLOW)
		else:
			body(p+Vector2(0,116),"Type or paste the host’s IPv4 address.",22,PALE)
			var box=Rect2(p+Vector2(0,139),Vector2(619,68))
			plate_cut(box,INK,9,alpha(tint,.6 if active else .2))
			var label=link.address if link.address else "192.168.1.24"
			mono(p+Vector2(23,182),label,25,MILK if link.address else LILAC)
			if idle and link.address:button("clear_ip",Rect2(p+Vector2(502,147),Vector2(106,51)),"Clear","flat","",19)
		var button_rect=Rect2(p+Vector2(0,237),Vector2(619,70))
		if active and not idle:
			button("stop_host",button_rect,"Stop hosting" if hosting else "Cancel connection","normal","back",24)
		else:
			button("host" if i==0 else "join",button_rect,"Host" if i==0 else "Join","gold" if i==0 else "normal","play" if i==0 else "next",26,not idle)
	var status="Host or join when ready. The run starts when both players connect."
	if not idle:status="Waiting for a teammate on port %d…"%link.PORT if hosting else "Connecting and checking game versions…"
	if link.error:status=link.error
	bold(Vector2(800,715),status,25,PINK if link.error else TURQ,1,1410)
	body(Vector2(800,785),"No friendly fire. Choose findings separately and share weapon drops. Either player can lead through a door.",21,PAPER,1,1450)
	body(Vector2(800,825),"Earn half research data. Co-op cannot unlock rewards or replace a suspended solo run.",21,PALE,1,1450)
