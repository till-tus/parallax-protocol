extends "res://ui/progression.gd"

const Sim=preload("res://game/combat.gd")
const ESSENTIALS=[
	["map","Open a path","Combat and containment","Choose your next chamber",
	"Clear every wave to release the doors. Each open door shows the next room’s reward. Approach one and interact to cross.",
	"A red lock means something is still alive.","interact"],
	["dash","Evade fire","Dash, jump and cover","Move through a volley",
	"A dash makes you briefly invulnerable. Dash into a volley to come out behind it. Jump over ground rings and duck behind cover when a sniper lines up a shot.",
	"Watch the dash icon to see when you can move again.","dash"],
	["refresh","Time a reload","Weapon handling","Hit the cyan segment",
	"Hold fire to keep shooting. An empty magazine reloads automatically. Tap reload as the marker reaches cyan to finish early and boost damage for 2.2 seconds.",
	"A miss leaves the normal reload running.","reload"],
	["gun","Build a loadout","Weapons, findings and charms","Turn equipment into a build",
	"Carry two charms. Changing one removes its findings and any rare finding for that pair. General findings stay. Both guns share the seven slots.",
	"An Arsenal offers a new gun or an upgrade for a gun you carry.","switch"],
	["ticket","Plan a detour","Map, travel and services","Make the most of a sector",
	"Grey rooms are unfinished. Blue checks mark cleared rooms. Between fights, select a cleared room to travel there. Spend credits before the run ends.",
	"Supply stations sell gear. Archives reveal the sector map.","map"],
	["boss","Break the links","Guardians and research","Bring the crew back",
	"Follow the guardian signal to the end of each sector. When a guardian shields itself, destroy the enemies linked to it. Restore all five circuits to reach the crew.",
	"Data and research belong to the specialist who earned them.",""]
]
const SPECIMENS=[
	["facet","Sidestep the Splitter’s core shot before it fans out."],
	["dipole","Jump the Dipole’s low beam when its two poles connect."],
	["rime","Leave the Hoarfrost’s blue patch before it freezes."],
	["gyro","Keep circling the Orbiter. Its satellites launch one by one."],
	["chime","Jump twice. The Carillon’s expanding ring comes back."],
	["eclipse","Watch your flank. Penumbra jumps away after releasing its crescents."]
]
const WEAPON_NOTES={
	"popper":"Use a short burst to center your aim, then hold fire on a weak point.",
	"scatter":"Close the distance. Each pellet can hit a different target.",
	"spinner":"Start firing before you round a corner to spin the barrel up.",
	"bounce":"Pick a target in the middle of a group. Each jump can travel 14.5 m.",
	"tesla":"Chill a group first. Cold extends the reach of each arc.",
	"rail":"Line up several enemies before you fire. The beam passes through.",
	"rocket":"A cluster is worth more than a single target. Pull enemies together first.",
	"syrup":"Chill several enemies, then swap to a weapon that ignites them.",
	"fire":"Ignite a group before cooling it rapidly to trigger thermal shock.",
	"disc":"Send a blade through several targets for more chances to connect.",
	"snub":"Save the last round for a target standing in a group.",
	"swarm":"Aim at the most dangerous target and keep moving while the missiles steer."
}

func field_guide():
	backdrop(.954)
	header("Field guide","ARCHIVE   /   OPERATIONS",ICE)
	var tabs=["Essentials","Sectors","Weapons","Findings","Charms","Pairings","Fittings"]
	var page=main.guide_page
	for i in tabs.size():
		button("book_"+str(i),Rect2(72+208*i,158,200,56),tabs[i],"tab","",23,false,i==page)
	match page:
		0,1:guide_topics(page)
		2,3,4:guide_gear(page)
		5:guide_reactions()
		6:guide_fittings()

func guide_focus(count:int) -> int:
	# A click pins an entry after the pointer leaves the list. Hover and
	# keyboard/controller focus always preview without a second action.
	return clampi(at_index("index_",main.book_item),0,count-1)

func known(id:String) -> bool:
	return id in main.profile.stats.seen or (main.run!=null and id in main.run.obtained)

func enemy_known(id:String) -> bool:
	return id in main.profile.stats.enemies or (main.run!=null and id in main.run.discoveries)

func guide_entries(page:int) -> Array:
	var result=[]
	match page:
		0:return range(ESSENTIALS.size())
		1:
			for z in C.ZONES.size():
				if z in main.profile.stats.sectors or (main.run and main.run.zone()==z):result.append(z)
		2:
			for id in C.GUNS:
				if known(id):result.append(id)
		3:
			for group in C.DIVISIONS:
				for id in group:
					if not known(id):continue
					# Older runs could find items before discovering the
					# charms that now own them. Hide those affiliations too.
					if id in C.PAIRS and not known("pair_"+id):continue
					if C.owners(id).all(func(key):return known(key)):result.append(id)
		4:
			for id in C.KEEPSAKES:
				if known(id):result.append(id)
		5:
			for key in C.PAIRS:
				# Seeing both pendants on separate expeditions never reveals
				# the pairing. The player has to carry them together.
				var p=C.PAIRS[key]
				if known("pair_"+key) and known(p.a) and known(p.b):result.append(key)
		6:
			for key in C.FITTINGS:
				if known("mod_"+key):result.append(key)
	return result

func uncharted(page:int):
	var label=["","Sector notes","Weapons","Findings","Charms","Pairings","Fittings"][page]
	var task=["","Enter a sector to start a field record.","Carry a weapon to record its specifications.","Install a finding to record its effect.","Attach a charm to study its behavior.","Carry two charms together to record their interaction.","Fit a weapon upgrade in an Arsenal to record it."][page]
	plate_cut(Rect2(326,302,948,451),alpha(CARD,.73),22,alpha(ICE,.31))
	var center=Vector2(800,431)
	dial(center,67,ICE)
	icon(center,"book",33,ICE)
	mono(Vector2(800,555),"NO ENTRIES YET",16,LILAC,1)
	txt(Vector2(800,621),label,50,MILK,1)
	body(Vector2(800,680),task,23,PALE,1,866)

func guide_instrument(idx:int) -> Array:
	if main.run and not main.run.cells.is_empty() and main.run.zone()==idx and main.run.cell().get("design",0)<2:
		return C.LEGACY_LAWS[idx]
	return [C.ZONES[idx].law,C.ZONES[idx].effect]

func guide_topics(page:int):
	var entries=guide_entries(page)
	if entries.is_empty():
		uncharted(page)
		return
	var current=guide_focus(entries.size())
	var selected=entries[current]
	if page==0:button("controls",Rect2(1119,54,242,53),"Controls","normal","settings",21)
	for i in entries.size():
		var idx=entries[i]
		var r=Rect2(72,246+i*101,534,89)
		var entry="index_"+str(i)
		var hot=selectable(entry,r)
		var active=current==i
		var z=C.ZONES[idx]
		var n=ESSENTIALS[idx]
		var c=hex(z.color) if page else [ICE,TURQ,YELLOW,VIOLET,ICE,PINK][idx]
		var p=r.position+Vector2(53,45)
		marker(r,c,active,hot,hot_value(entry))
		dot(p,27,alpha(c,.128))
		if page:insignia(p,idx,17,c)
		else:icon(p,n[0],14,c)
		bold(p+Vector2(57,-3),z.name if page else n[1],25,MILK,0,350)
		var hint=guide_instrument(idx)[0] if known("experiment_"+str(idx)) else "Instrument not activated"
		body(p+Vector2(57,24),hint if page else n[2],18,PALE,0,359)
		if active:icon(p+Vector2(434+wiggle(entry),0),"next",13,c)
	if page:
		var z=C.ZONES[selected]
		var photo=Rect2(651,246,871,365)
		station_photo("sector_"+str(selected),photo,z.color)
		var activated=known("experiment_"+str(selected))
		var notes=guide_instrument(selected)
		txt(Vector2(650,670),notes[0] if activated else z.name,49,MILK,0,0,INK,false,451)
		if enemy_known(z.boss):mono(Vector2(1518,660),"GUARDIAN   /   "+C.FOES[z.boss].name.to_upper(),18,z.color,2,395)
		paragraph(Vector2(653,716),notes[1] if activated else "Look for instruments in reactors and selected labs. Shoot one to record its effect.",853,23,PALE,false,6,2)
		var species=SPECIMENS[selected]
		if enemy_known(species[0]):guide_note(C.FOES[species[0]].name.to_upper(),species[1],z.color)
	else:
		var n=ESSENTIALS[selected]
		guide_figure(selected)
		txt(Vector2(650,619),n[3],50,MILK,0,0,INK,false,653)
		if n[6]!="":
			var id=n[6]
			var key=main.key_text(id)
			var width=maxf(57.,MONO.get_string_size(key,0,-1,18).x+32)
			keycap(Vector2(1519-width*.5,601),key,width,37)
			mono(Vector2(1503-width,607),main.binds.NAMES[id].to_upper(),16,ICE,2,203)
		paragraph(Vector2(653,670),n[4],859,23,PALE,false,8,3)
		guide_note("FIELD NOTE",n[5],YELLOW)

func guide_note(label:String,desc:String,c):
	var r=Rect2(650,777,872,63)
	plate_cut(r,alpha(c,.082),9,alpha(c,.31))
	mono(r.position+Vector2(23,38),label,17,c,0,128)
	line(r.position+Vector2(159,15),r.position+Vector2(159,48),alpha(c,.34),1.6)
	body(r.position+Vector2(182,38),desc,19,MILK,0,669)

func guide_figure(i:int):
	var box=Rect2(651,246,871,307)
	var p=box.get_center()
	plate_cut(box,alpha(DARK,.886),20,alpha(ICE,.29))
	for x in 17:
		for y in 6:dot(box.position+Vector2(36+50*x,28+50*y),1.35,alpha(ICE,.137))
	match i:
		0,1,5:
			var symbols=[["lock","bolt","check"],["dash","shield","dash"],["shield","boss","shield"]][[0,1,5].find(i)]
			for j in 3:
				var pos=p+Vector2((j-1)*280,0)
				var c=[PINK,TURQ,ICE][j]
				dial(pos,78,c)
				icon(pos,symbols[j],37,c)
				if j<2:
					line(pos+Vector2(101,0),pos+Vector2(179,0),RULE,2)
					icon(pos+Vector2(140,0),"next",13,ICE)
		2:
			var start=PI*.12
			var span=PI*.76
			var t=clampf(fmod(now,2.4)/2.11,0.,.623) if main.profile.config.motion>.05 else .623
			var v=Vector2.from_angle(start+span*t)
			var center=p+Vector2(178,-34)
			dial(p-Vector2(185,0),120,YELLOW)
			icon(p-Vector2(185,0),"refresh",57,YELLOW)
			dot(center,7,MILK)
			draw_arc(center,126,start,start+span,84,alpha(ICE,.23),16,true)
			draw_arc(center,126,start+span*Sim.RELOAD_LOW,start+span*Sim.RELOAD_HIGH,25,TURQ,16,true)
			draw_arc(center,126,start,start+span*t,56,MILK,3,true)
			line(center+v*93,center+v*152,MILK,5)
			gem(center+v*126,8,MILK)
			mono(center+Vector2(0,-37),"PERFECT RELOAD",17,TURQ,1)
		3:
			for j in 3:
				var pos=p+Vector2((j-1)*276,-13)
				var c=[YELLOW,TURQ,VIOLET][j]
				dial(pos,91,c)
				icon(pos,["gun","star","book"][j],42,c)
				mono(pos+Vector2(0,136),["TWO WEAPONS","TWO CHARMS","SEVEN FINDINGS"][j],16,c,1)
		4:
			var points=[Vector2(-302,0),Vector2(-119,0),Vector2(-119,-91),Vector2(90,0),Vector2(90,91),Vector2(295,0)]
			for branch in [[0,1],[1,2],[1,3],[3,4],[3,5]]:
				line(p+points[branch[0]],p+points[branch[1]],RULE,5)
			var ids=["check","dash","supply","archive","heart","boss"]
			var colors=[LILAC,ICE,YELLOW,VIOLET,PINK,PINK]
			for j in points.size():
				var pos=p+points[j]
				var col=colors[j]
				plate_cut(Rect2(pos-Vector2(44,30),Vector2(88,60)),CARD,8,col,2)
				icon(pos,ids[j],16,col)
				if j in [0,1,5]:mono(pos+Vector2(0,59),["CLEARED","YOU","","","","GUARDIAN"][j],16,col,1)
			mono(p+points[2]+Vector2(65,7),"SUPPLY",16,YELLOW)
			mono(p+points[4]+Vector2(65,7),"BIOGEL",16,PINK)

func guide_rank(id:String) -> int:
	if not main.run:return 0
	if id in C.KEEPSAKES:return main.run.charm_rank(id)
	if id in C.GUNS:
		for weapon in main.run.weapons:
			if id==weapon.id:return 1
		return 0
	return main.run.rank(id)

func guide_gear(page:int):
	var guns=page==2
	var pendants=page==4
	var catalog=C.GUNS if guns else (C.KEEPSAKES if pendants else C.CHARMS)
	var columns=3 if guns else (1 if pendants else 6)
	var ids=guide_entries(page)
	if ids.is_empty():
		uncharted(page)
		return
	var rows=4 if guns else (5 if pendants else maxi(4,ceili(float(ids.size())/6.)))
	var width=828./columns
	var height=607./rows
	var chosen=guide_focus(ids.size())
	for i in ids.size():
		var id=ids[i]
		var r=Rect2(Vector2(74+width*(i%columns),245+height*(i/columns)),Vector2(width-10,height-9))
		var entry="index_"+str(i)
		var hot=selectable(entry,r)
		var col=hex(catalog[id].color) if page!=3 else hex(C.finding_color(id))
		marker(r,col,chosen==i,hot,hot_value(entry))
		if pendants:
			item(r.position+Vector2(61,56),id,95+wiggle(entry),-.034)
			bold(r.position+Vector2(124,48),catalog[id].name,22,MILK,0,254)
			mono(r.position+Vector2(124,78),catalog[id].tag,15,col)
			mono(r.position+Vector2(775,62),Notes.charm_stat(id,maxi(1,guide_rank(id))),18,col,2,364)
		else:
			item(r.get_center()-Vector2(0,12),id,(208 if guns else mini(77,int(height-38)))+wiggle(entry),-.034)
			bold(Vector2(r.get_center().x,r.end.y-13),catalog[id].name,20 if guns else 16,MILK,1,r.size.x-12)
		if page==3:
			family_mark(r.position+Vector2(17,15),id,8.)
			if id in C.PAIRS:
				line(r.position+Vector2(30,0),r.position+Vector2(63,0),col,3.)
				line(r.position+Vector2(63,0),r.position+Vector2(96,0),hex(C.finding_color(id,true)),3.)
		if guide_rank(id)>0:icon(Vector2(r.end.x-17,r.position.y+15),"check",8,TURQ)
	var id=ids[chosen]
	var data=catalog[id]
	var tint=hex(C.finding_color(id)) if page==3 else hex(data.color)
	var rank=guide_rank(id)
	var n=maxi(1,rank)
	var flag="DISCOVERED"
	if rank>0:flag="EQUIPPED"
	var p=Vector2(1225,373)
	dial(p,104,tint)
	item(p,id,413 if guns else 191,-.044)
	txt(Vector2(944,552),data.name,49,MILK,0,0,INK,false,408)
	mono(Vector2(1516,543),flag,16,TURQ if rank>0 else LILAC,2,160)
	var label=data.tag
	if page==3:label=C.family(id).to_upper()+"   /   "+label
	if not guns:
		label+=("   /   PROTOTYPE" if id in C.PROTOTYPES else ("   /   RANK %d"%n))
	elif main.run:label+="   /   WITH CURRENT FINDINGS"
	if page==3:
		family_mark(Vector2(959,582),id,10.)
		mono(Vector2(982,588),label,17,tint,0,533)
	else:mono(Vector2(946,588),label,17,tint,0,569)
	paragraph(Vector2(945,630),data.desc if guns else Notes.details(id,n),569,21,PALE,false,5,3)
	if guns:
		weapon_stats(Vector2(946,730),id,565,main.run)
		paragraph(Vector2(946,812),WEAPON_NOTES[id],571,19,ICE,false,5,2)
		return
	if n<C.max_rank(id):
		mono(Vector2(946,730),"RANK %d"%[n+1],16,LILAC)
		bold(Vector2(1045,732),Notes.metric(id,n+1),22,MILK,0,465)
	else:
		mono(Vector2(946,730),"SINGLE RANK" if id in C.PROTOTYPES else "MAX RANK",16,YELLOW)
		bold(Vector2(1096,732),Notes.metric(id,n),21,MILK,0,419)
	line(Vector2(946,753),Vector2(1516,753),RULE,1.)
	study_pair(Vector2(946,781),id,main.run,569)

func guide_reactions():
	var entries=guide_entries(5)
	if entries.is_empty():
		uncharted(5)
		return
	var chosen=guide_focus(entries.size())
	for i in entries.size():
		var key=entries[i]
		var pair=C.PAIRS[key]
		var r=Rect2(72+385*(i%2),246+122*(i/2),374,109)
		var entry="index_"+str(i)
		var hot=selectable(entry,r)
		var active=main.run and main.run.pair()==key
		var c=TURQ if active else hex(C.KEEPSAKES[pair.a].color)
		marker(r,c,chosen==i,hot,hot_value(entry))
		var p=r.position
		item(p+Vector2(45,53),pair.a,70+wiggle(entry),-.09)
		item(p+Vector2(99,53),pair.b,68+wiggle(entry),.11)
		bold(p+Vector2(146,49),pair.name,21,MILK,0,212)
		mono(p+Vector2(146,75),C.family(key).to_upper(),14,c,0,206)
		if active:icon(p+Vector2(357,14),"check",8,TURQ)
	var key=entries[chosen]
	var pair=C.PAIRS[key]
	var p=Vector2(1200,247)
	mono(p+Vector2(0,23),"PAIRING   /   %02d   OF   %02d"%[chosen+1,entries.size()],16,YELLOW,1)
	txt(p+Vector2(0,86),pair.name,51,MILK,1,0,INK,false,645)
	for j in 2:
		var id=pair.a if j==0 else pair.b
		var pos=p+Vector2((j-.5)*327,197)
		var data=C.KEEPSAKES[id]
		dial(pos,77,data.color)
		item(pos,id,142,-.08 if not j else .08)
		bold(pos+Vector2(0,119),data.name,24,MILK,1,297)
		mono(pos+Vector2(0,150),data.tag,16,data.color,1,295)
	icon(p+Vector2(0,197),"plus",15,YELLOW)
	paragraph(p+Vector2(0,404),pair.effect,600,22,PAPER,true,6,3)
	var r=Rect2(876,741,648,109)
	plate_cut(r,alpha(YELLOW,.077),12,alpha(YELLOW,.38))
	if known(key):
		item(Vector2(939,795),key,87)
		bold(Vector2(996,775),C.CHARMS[key].name,22,YELLOW,0,486)
		paragraph(Vector2(996,804),Notes.finding(key),506,17,PALE,false,3,3)
	else:
		icon(Vector2(940,794),"book",22,YELLOW)
		paragraph(Vector2(997,789),"Keep this pair equipped to look for its rare finding.",487,20,PALE,false,5,2)

func guide_fittings():
	var entries=guide_entries(6)
	if entries.is_empty():
		uncharted(6)
		return
	var current=guide_focus(entries.size())
	for i in entries.size():
		var id=entries[i]
		var spec=C.FITTINGS[id]
		var r=Rect2(74,245+i*150,600,137)
		var entry="index_"+str(i)
		var hot=selectable(entry,r)
		var c=hex(spec.color)
		marker(r,c,current==i,hot,hot_value(entry),15)
		var p=r.position
		dot(p+Vector2(72,69),38,alpha(c,.136))
		icon(p+Vector2(72,69),fitting_symbol(id),22,c)
		mono(p+Vector2(146,53),spec.tag,16,c)
		txt(p+Vector2(144,99),spec.name,37,MILK,0,0,INK,false,346)
		if current==i:icon(p+Vector2(542+wiggle(entry),69),"next",14,c)
	var id=entries[current]
	var data=C.FITTINGS[id]
	var c=hex(data.color)
	var p=Vector2(747,267)
	mono(p,"ARSENAL    /    WEAPON FITTING",17,c)
	txt(p+Vector2(-3,68),data.name,55,MILK)
	paragraph(p+Vector2(0,116),data.desc,750,22,PALE,false,6,3)
	for i in C.MAX_RANK:
		var y=226+62*i
		var point=p+Vector2(0,y)
		line(point-Vector2(0,36),point+Vector2(751,-36),RULE,1.)
		ranks(point+Vector2(0,-10),i+1,3,c,91)
		mono(point+Vector2(121,1),"RANK %d"%(i+1),17,LILAC)
		var gain={"feed":"+%d%% capacity"%(30*(i+1)),"latch":"+%d%% reload speed"%(25*(i+1)),"tuner":"%d%% perfect window"%(19+8*(i+1)),"drive":"+%d%% fire rate"%(10*(i+1))}
		bold(point+Vector2(746,3),gain[id],23,MILK,2,468)
	if main.run:
		mono(p+Vector2(0,422),"CURRENT LOADOUT",16,c)
		for j in main.run.weapons.size():
			var weapon=main.run.weapons[j].id
			var q=p+Vector2(0,470+j*63)
			var n=main.run.fitting(id,weapon)
			bold(q,C.GUNS[weapon].name,23,MILK,0,249)
			mono(q+Vector2(240,-1),"RANK %d"%n if n else "UNFITTED",16,c if n else LILAC,0,153)
			bold(q+Vector2(748,0),Notes.mod_value(main.run,weapon,id),22,PALE,2,316)
	else:
		var area=Rect2(p+Vector2(0,404),Vector2(751,147))
		plate_cut(area,alpha(c,.074),14,alpha(c,.31))
		mono(area.position+Vector2(27,41),"FIELD NOTE",16,c)
		paragraph(area.position+Vector2(27,83),"Each upgrade stays on the weapon you fit it to. Recover a dropped weapon to get its fittings back.",694,21,PALE,false,6,3)
