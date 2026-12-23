extends "res://ui/loadout.gd"

func incoming(run,prizes,gun:bool,key:String):
	var data=(C.GUNS if gun else C.CHARMS)[key]
	var paid=prizes.accepting_from=="shop"
	var incoming_rank=1 if gun else run.offered_rank(key)
	var price=prizes.state.shop[int(gun)].price if paid else 0
	var c=hex(data.color if gun else C.finding_color(key))
	var rect=Rect2(75,177,532,652)
	var p=rect.position
	plate_cut(rect,DARK,22,alpha(c,.74),1.6)
	grad(Rect2(p+Vector2(1,22),Vector2(530,228)),alpha(c,.115),alpha(c,0))
	mono(p+Vector2(31,43),"INCOMING",16,c)
	if not gun:
		if key in C.PROTOTYPES:mono(p+Vector2(498,43),"PROTOTYPE",16,YELLOW,2)
		else:ranks(p+Vector2(413,32),incoming_rank,C.max_rank(key),c,84)
	var center=p+Vector2(266,162)
	dial(center,100,c,.73)
	item(center,key,450 if gun else 192,-.063)
	var tag=data.tag if gun else C.family(key).to_upper()+"    /    "+data.tag
	mono(p+Vector2(31,304),tag,17,c,0,466)
	txt(p+Vector2(28,364),data.name,55,MILK,0,0,INK,false,469)
	var text=data.desc if gun else Notes.finding(key,incoming_rank)
	paragraph(p+Vector2(31,408),text,472,20,PALE,false,5,3)
	if gun:weapon_stats(p+Vector2(31,504),key,472,run,20)
	else:
		mono(p+Vector2(31,505),"AT RANK %d"%incoming_rank if C.max_rank(key)>1 else "SINGLE RANK",15,LILAC)
		bold(p+Vector2(31,535),Notes.summary(key,incoming_rank),22,c)
	line(p+Vector2(30,568),p+Vector2(502,568),RULE,1.)
	if paid:
		icon(p+Vector2(47,608),"ticket",15,YELLOW)
		bold(p+Vector2(77,617),"%d credits"%price,24,YELLOW)
		body(p+Vector2(502,616),"%d left after trade"%(run.tickets-price),19,PALE,2,248)
	else:
		icon(p+Vector2(47,608),"check",14,TURQ)
		bold(p+Vector2(79,616),"No cost",23,TURQ)
		body(p+Vector2(500,615),"Chamber reward" if not run.is_safe() else "Archive sample",19,PALE,2,285)

# A trade is the only way to dislodge a charm. Show both possible outcomes
# before the player commits, including each rank of a pair-only prototype.
func charm_exchange():
	var run=main.run
	var chosen=main.offers.pending
	var incoming_data=C.KEEPSAKES[chosen]
	backdrop(.836,incoming_data.color)
	header("Replace a charm","LOADOUT    /    BOTH SLOTS FULL",incoming_data.color,"Cancel")
	var accent=hex(incoming_data.color)
	plate_cut(Rect2(75,163,1450,137),DARK,18,alpha(accent,.68))
	item(Vector2(162,230),chosen,118,-.09)
	mono(Vector2(251,211),"INCOMING    /    "+incoming_data.tag,16,accent)
	txt(Vector2(249,261),incoming_data.name,44,MILK,0,0,INK,false,403)
	line(Vector2(670,183),Vector2(670,280),RULE,1.)
	paragraph(Vector2(701,224),Notes.pendant(chosen,1),772,21,PALE,false,5,3)
	var worn=run.pendants()
	for i in worn.size():
		var old=worn[i]
		var kept=worn[1-i]
		var data=C.KEEPSAKES[old]
		var survivor=C.KEEPSAKES[kept]
		var bind=C.PAIRS[C.pair_id(kept,chosen)]
		var losses=run.lost_findings(old)
		var entry="replace_"+str(i)
		var area=Rect2(75+i*738,325,712,470)
		var p=area.position
		var hot=selectable(entry,area)
		marker(area,accent,hot,hot,hot_value(entry),17)
		item(p+Vector2(80,65),old,105+wiggle(entry),-.08)
		mono(p+Vector2(154,49),"REMOVE    /    RANK %d"%run.charm_rank(old),16,PINK)
		txt(p+Vector2(151,95),data.name,39,MILK,0,0,INK,false,417)
		if hot:icon(p+Vector2(651,68),"next",17,accent)
		line(p+Vector2(29,124),p+Vector2(682,124),RULE,1.)
		mono(p+Vector2(33,159),"FINDINGS LOST    /    %d"%losses.size(),15,PINK if not losses.is_empty() else TURQ)
		if losses.is_empty():
			body(p+Vector2(32,212),"All your findings stay equipped.",21,PALE)
		for j in losses.size():
			var key=losses[j]
			var q=p+Vector2(46+329*(j%2),190+30*floori(j/2.))
			family_mark(q,key,8.)
			body(q+Vector2(21,6),C.CHARMS[key].name,18,MILK,0,208)
			mono(q+Vector2(285,6),"RARE" if key in C.PAIRS else "RANK %d"%run.rank(key),14,PINK,2)
		line(p+Vector2(29,306),p+Vector2(682,306),RULE,1.)
		item(p+Vector2(67,360),kept,76,.08)
		mono(p+Vector2(122,343),"KEEP   /   "+survivor.name.to_upper(),15,survivor.color,0,538)
		bold(p+Vector2(122,378),bind.name,25,accent,0,544)
		paragraph(p+Vector2(34,413),bind.effect,644,19,PALE,false,4,3)
	body(Vector2(800,846),"Choose the charm to remove. General findings and the other charm’s own findings stay with you.",20,PALE,1,1450)

func replacement():
	var run=main.run
	var prizes=main.offers
	var gun=main.phase=="swap_gun"
	var source="SUPPLY STATION" if prizes.accepting_from=="shop" else "LOADOUT"
	backdrop(.827,YELLOW)
	header("Replace a weapon" if gun else "Replace a finding",source+"    /    TRADE",YELLOW,"Cancel")
	currency(Vector2(1115,83),run.tickets,false)
	var key=prizes.pending
	incoming(run,prizes,gun,key)
	var selected=at_index("replace_")
	mono(Vector2(657,198),"CHOOSE A WEAPON TO GIVE UP" if gun else "CHOOSE A FINDING TO REMOVE",18,PINK)
	if gun:
		for i in run.weapons.size():
			var entry="replace_"+str(i)
			var box=Rect2(653,221+242*i,870,220)
			var hot=selectable(entry,box)
			var p=box.position
			var id=run.weapons[i].id
			var w=C.GUNS[id]
			marker(box,PINK,hot,hot,hot_value(entry),15)
			item(p+Vector2(174,109),id,314+wiggle(entry),-.10)
			mono(p+Vector2(355,42),("IN HAND" if i==run.slot else "RESERVE")+"   /   "+w.tag,15,w.color,0,467)
			txt(p+Vector2(353,91),w.name,45,MILK)
			line(p+Vector2(355,119),p+Vector2(839,119),RULE,1.)
			weapon_stats(p+Vector2(355,153),id,482,run,21.)
			var fitted=" / ".join(Notes.mod_parts(run.weapons[i].get("mods",{})))
			if fitted:mono(p+Vector2(355,208),fitted.to_upper(),13,TURQ,0,490)
	else:
		for i in run.charms.size():
			var id=run.charms.keys()[i]
			finding_row(Rect2(653,221+i*68,870,59),"replace_"+str(i),id,run.rank(id),false,true)
	var zone=Rect2(653,710,870,119)
	var p=zone.position
	if selected<0:
		plate_cut(zone,alpha(DARK,.86),15,alpha(RULE,.58))
		var msg="Your new weapon goes in the selected slot." if gun else "Replacing a finding removes all of its ranks."
		body(p+Vector2(28,67),msg,21,PALE)
		return
	plate_cut(zone,alpha(Color("301f34"),.9),15,alpha(PINK,.47))
	var old=run.weapons[selected].id if gun else run.charms.keys()[selected]
	var data=(C.GUNS if gun else C.CHARMS)[old]
	var label="Give up "+data.name
	if not gun and run.rank(old)>1:label+="   /   Lose all %d ranks"%run.rank(old)
	bold(p+Vector2(30,40),label,23,PINK,0,805)
	paragraph(p+Vector2(30,76),data.desc if gun else Notes.finding(old,run.rank(old)),810,19,PALE,false,5,2)

const MEDICAL={
	"heal":{"name":"Medkit","color":"79eac6","tag":"FIRST AID","desc":"Restore up to 32 HP. Your maximum stays the same."},
	"heart":{"name":"Biogel","color":"ff8a98","tag":"MAX HEALTH","desc":"Add 10 to your maximum health and restore up to 22 HP."}
}

func offer_data(record):
	match record.kind:
		"gun":return C.GUNS[record.id]
		"keepsake":return C.KEEPSAKES[record.id]
		"charm":return C.CHARMS[record.id]
	return MEDICAL[record.kind]

func held_rank(run,id:String) -> int:
	if id in C.KEEPSAKES:return run.charm_rank(id)
	return run.rank(id)

func action_text(run,record) -> String:
	var key=record.id
	match record.kind:
		"gun":
			return "Review trade" if run.weapons.size()>1 else "Equip weapon"
		"charm":
			if run.rank(key)>0:return "Upgrade to rank %d"%run.offered_rank(key)
			if run.needs_swap(key):return "Replace a finding"
			if run.offered_rank(key)>1:return "Add rank %d finding"%run.offered_rank(key)
			return "Install prototype" if key in C.PROTOTYPES else "Add finding"
		"keepsake":
			if run.charm_rank(key):return "Empower to rank %d"%mini(run.charm_rank(key)+1,3)
			if run.needs_charm_swap(key):return "Review exchange"
			return "Attach second charm" if run.keepsake else "Attach charm"
		"heal":return "Heal %d HP"%mini(32,run.max_hp-run.hp)
	return "Gain 10 max HP"

func shop_block(run,record,index:int) -> String:
	if index in main.offers.state.bought:return "Sold"
	if record.kind=="heal" and run.hp==run.max_hp:return "Full health"
	if record.kind=="charm" and run.rank(record.id)>=C.max_rank(record.id):return "Max rank"
	if record.kind=="gun":
		for w in run.weapons:
			if record.id==w.id:return "Already carried"
	if run.tickets<record.price:return "Short %d cr"%(record.price-run.tickets)
	return ""

func fitting_card(run,record,i:int,base:Rect2):
	var id=record.id
	var gun=record.weapon
	var data=C.FITTINGS[id]
	var target=C.GUNS[gun]
	var c=hex(data.color)
	var entry="pick_"+str(i)
	var hot=selectable(entry,base)
	var glow=hot_value(entry)
	var motion=main.profile.config.motion
	var r=base
	r.position.y-=wiggle(entry)*1.28
	r.position.y+=(pow(maxf(0,.22+.036*i-age)/.42,2)*37+changed_t*48)*motion
	var p=r.position
	var w=r.size.x
	var rank=run.fitting(id,gun)+1
	if hot:plate_cut(r.grow(6.4),alpha(c,.136),22)
	plate_cut(r,DARK.lerp(CARD,glow),19,c if hot else RULE,2.4 if hot else 1.4)
	grad(Rect2(p+Vector2(1,21),Vector2(w-2,177)),alpha(c,.108+glow*.055),alpha(c,0))
	line(p+Vector2(20,0),p+Vector2(w-19,0),c,3.8)
	mono(p+Vector2(23,36),"FITTING   /   RANK %d"%rank,15,c)
	ranks(p+Vector2(w-102,23),rank,C.MAX_RANK,c,78)
	var center=p+Vector2(w*.5,109)
	dial(center,63,c,.49+glow*.34)
	item(center-Vector2(20,0),gun,258+glow*15,-.09+sin(now*1.6+i)*.026*motion)
	var badge=center+Vector2(105,23)
	dot(badge,35,INK)
	dot(badge,31,c)
	icon(badge,fitting_symbol(id),16,INK)
	mono(p+Vector2(24,209),target.name.to_upper()+"    /    "+data.tag,16,c,0,w-48)
	txt(p+Vector2(21,257),data.name,44,MILK,0,0,INK,false,w-42)
	paragraph(p+Vector2(24,295),data.desc,w-48,19,PALE,false,4,3)
	line(p+Vector2(24,384),p+Vector2(w-24,384),alpha(c,.41 if hot else .22),1.)
	bold(p+Vector2(25,426),"Upgrade "+target.name,21,c,0,w-82)
	if hot:icon(p+Vector2(w-40,419),"next",12,c)

func charm_strip(p:Vector2,run,i:int):
	var worn=run.pendants()
	if i>=worn.size():
		body(p+Vector2(300,62),"Open charm slot",21,PALE,1)
		return
	var id=worn[i]
	var data=C.KEEPSAKES[id]
	item(p+Vector2(105,55),id,95)
	note_bar(p+Vector2(180,0),"SLOT %d   /   RANK %d"%[i+1,run.charm_rank(id)],data.name,Notes.charm_stat(id,run.charm_rank(id)),data.color,395.)

func offer_card(run,record,i:int,base:Rect2,shop:bool):
	if record.kind=="mod":
		fitting_card(run,record,i,base)
		return
	var data=offer_data(record)
	var key=record.id
	var pendant=record.kind=="keepsake"
	var study=record.kind=="charm"
	var gun=record.kind=="gun"
	var entry="pick_"+str(i)
	var reason=shop_block(run,record,i) if shop else ""
	if gun and main.offers.gun_taken:reason="Taken by partner"
	var sold=reason=="Sold"
	var disabled=not reason.is_empty()
	var color=hex(C.finding_color(key) if study else data.color).lightened(.068)
	var c=color.lerp(LILAC,.43) if disabled else color
	var glow=hot_value(entry)
	var motion=main.profile.config.motion
	var r=base
	var w=base.size.x
	# Keep the hit box still so that lifting the card never leaves the pointer behind.
	var hot=selectable(entry,r,reason=="Taken by partner")
	r.position.y-=wiggle(entry)*1.28
	r.position.y+=(pow(maxf(0,.22+.036*i-age)/.42,2)*37+changed_t*48)*motion
	var p=r.position
	var center=p+Vector2(w*.5,102)
	var held=held_rank(run,key)
	var next=run.offered_rank(key) if study and not sold else mini(held+int(not sold),C.max_rank(key))
	var vivid=c if not disabled else LILAC
	if hot:plate_cut(r.grow(6.4),alpha(c,.136),22)
	plate_cut(r,DARK.lerp(CARD,glow),19,c if hot else RULE,2.4 if hot else 1.4)
	grad(Rect2(p+Vector2(1,21),Vector2(w-2,177)),alpha(c,.108+glow*.055),alpha(c,0))
	line(p+Vector2(20,0),p+Vector2(w-19,0),c,3.8)
	if not shop and key not in main.profile.stats.seen:mono(p+Vector2(23,36),"NEW",15,YELLOW)
	if study or pendant:
		ranks(p+Vector2(w-102,23),next,C.max_rank(key),c,78)
		if key in C.PROTOTYPES:mono(p+Vector2(w-23,55),"PROTOTYPE",14,YELLOW,2)
		elif next>held+1:mono(p+Vector2(w-23,55),"+2 RANKS",14,YELLOW,2)
		elif held>0 and not sold:mono(p+Vector2(w-23,55),"RANK %d"%next,14,c,2)
	dial(center,65,c,.56+glow*.34)
	var extent=minf(w-18,303) if gun else (168. if record.kind=="heart" else 142.)
	var id="biogel" if record.kind=="heart" else key
	var angle=-.04+sin(now*1.6+i)*.036*motion
	item(center+Vector2(0,3*sin(now*2+i)*motion),id,extent*(1.+glow*.069),angle,.44 if sold else 1.)
	var tag=data.tag
	if study:
		tag=C.family(key).to_upper()+("   /   "+tag if not shop or key not in C.PAIRS else "")
		family_mark(p+Vector2(35,203),key,10.7)
		if key in C.PAIRS:
			line(p+Vector2(w*.5,0),p+Vector2(w-19,0),hex(C.finding_color(key,true)),3.8)
		mono(p+Vector2(55,209),tag,16,c,0,w-78)
	else:mono(p+Vector2(23,209),tag,16,c,0,w-46)
	txt(p+Vector2(21,257),data.name,44,LILAC if sold else MILK,0,0,INK,false,w-42)
	var words=Notes.details(key,next) if study or pendant else data.desc
	paragraph(p+Vector2(24,297),words,w-48,18 if shop else 20,PALE,false,4,4)
	var action=action_text(run,record)
	var buy=Rect2(p+Vector2(20,386),Vector2(w-40,51))
	var origin=buy.position
	if shop:
		var buy_color=YELLOW.lerp(PAPER,glow*.62)
		plate_cut(buy,buy_color if not disabled else alpha(INK,.84),9,alpha(YELLOW,.29 if disabled else .5))
		if reason in ["Sold","Full health","Max rank","Already carried"]:
			bold(buy.get_center()+Vector2(0,7),reason,20,LILAC,1,buy.size.x-22)
		else:
			var ink=PALE if disabled else INK
			bold(origin+Vector2(15,33),reason if disabled else action,18,ink,0,buy.size.x-105)
			icon(origin+Vector2(buy.size.x-72,26),"ticket",12,ink)
			bold(origin+Vector2(buy.size.x-16,33),record.price,21,ink,2)
	else:
		line(p+Vector2(24,384),p+Vector2(w-24,384),alpha(c,.41 if hot else .22),1.)
		bold(p+Vector2(25,426),reason if disabled else action,21,vivid,0,w-82)
		if hot:icon(p+Vector2(w-40,419),"next",12,c)

func note_bar(p:Vector2,title:String,value:String,detail:String="",c=ICE,w:float=580):
	mono(p+Vector2(0,29),title,15,c,0,w)
	bold(p+Vector2(0,64),value,24,MILK,0,w)
	if detail:body(p+Vector2(0,92),detail,18,PALE,0,w)

func offer_context(run,cards:Array,shop:bool):
	var token=cursor()
	var i=at_index("pick_")
	var strip=Rect2(94,650,1412,111)
	var p=strip.position
	var left=p+Vector2(31,0)
	var other=p+Vector2(759,0)
	var action={
		"roll":"Replace all three offers. The first free rerolls come from Calibration.",
		"restock":"Replace the weapon and the finding. Medical stock stays as it is.",
		"skip":"Keep your current equipment and take %d credits instead."%main.Prizes.SELL,
		"back":"Begin the next five waves." if run.endless else "Return to the supply room. You can shop again before leaving this sector."
	}
	if token in action:
		body(p+Vector2(706,62),action[token],21,PALE,1,1355)
		return
	if i<0 or i>=cards.size():
		if shop:
			body(p+Vector2(706,62),"Gear refreshes once. Medical stock stays the same.",21,PALE,1,1280)
		elif cards[0].kind=="gun":
			weapon_strip(left,run.gun(),"IN HAND",run)
			if run.weapons.size()>1:weapon_strip(other,run.weapons[1-run.slot].id,"RESERVE",run)
			else:body(other+Vector2(281,62),"One open weapon slot",21,PALE,1)
		elif cards[0].kind=="keepsake":
			charm_strip(left,run,0)
			charm_strip(other,run,1)
		elif cards[0].kind=="charm" and not run.charms.is_empty():
			for j in run.charms.size():
				var q=p+Vector2(706.-(run.charms.size()-1)*74+j*148,47)
				var key=run.charms.keys()[j]
				item(q,key,74)
				family_mark(q+Vector2(-38,18),key,9)
				bold(q+Vector2(0,48),C.CHARMS[key].name,16,C.finding_color(key),1,142)
		return
	var spec=cards[i]
	var id=spec.id
	if spec.kind=="mod":
		var weapon=spec.weapon
		var mod=C.FITTINGS[id]
		var accent=hex(mod.color)
		plate_cut(strip,alpha(DARK,.973),14,alpha(accent,.348))
		line(p+Vector2(708,19),p+Vector2(708,92),RULE,1.)
		var value=Notes.mod_value(run,weapon,id)+"    →    "+Notes.mod_value(run,weapon,id,1)
		note_bar(left,C.GUNS[weapon].name.to_upper()+"    /    "+mod.tag,value,"Only applies to this weapon. Stays fitted when you switch.",accent,642.)
		weapon_strip(other,weapon,"IN HAND" if run.gun()==weapon else "RESERVE",run)
		return
	var data=offer_data(spec)
	var is_gun=spec.kind=="gun"
	var c=hex(C.finding_color(id) if spec.kind=="charm" else data.color)
	plate_cut(strip,alpha(DARK,.973),14,alpha(c,.348))
	line(p+Vector2(708,19),p+Vector2(708,92),RULE,1.)
	if is_gun:
		var head="OFFER"
		if shop:
			var reason=shop_block(run,spec,i)
			head=reason.to_upper() if reason else "%d CR LEFT"%(run.tickets-spec.price)
		weapon_strip(left,id,head,run)
		weapon_strip(other,run.gun(),"IN HAND",run)
	elif spec.kind in ["heal","heart"]:
		var delta=10 if spec.kind=="heart" else 0
		var cap=run.max_hp+delta
		var hp=mini(cap,run.hp+(22 if delta else 32))
		var block=shop_block(run,spec,i)
		if block=="Sold":
			note_bar(left,"PURCHASED",data.name,"This dose has already been used.",c)
		else:
			var msg="A permanent increase for this run." if delta else "Single dose. Excess healing is lost."
			note_bar(left,"AFTER TREATMENT","%d / %d HP   →   %d / %d HP"%[run.hp,run.max_hp,hp,cap],msg,c)
		if block:
			note_bar(other,"SUPPLY",block,"Your credits stay at %d."%run.tickets,LILAC)
		else:note_bar(other,"PURCHASE","%d credits left"%(run.tickets-spec.price),"Refreshing gear will not refill medical supplies.",YELLOW)
	else:
		var held=held_rank(run,id)
		var max_rank=C.max_rank(id)
		var next=run.offered_rank(id) if spec.kind=="charm" else mini(held+1,max_rank)
		var status="PROTOTYPE" if max_rank==1 else ("RANK %d"%(next))
		var hint=Notes.metric(id,next)
		var summary=""
		var block=shop_block(run,spec,i) if shop else ""
		if block=="Sold" or block=="Max rank":
			status=block.to_upper()
			hint=Notes.metric(id,maxi(1,held))
			summary="No additional ranks available here."
		elif held>0:
			status="RANK %d   →   %d"%[held,next]
			hint=Notes.metric(id,held)+"    →    "+hint
			summary="Uses your existing slot."
		elif spec.kind=="keepsake" and run.needs_charm_swap(id):
			summary="Review both trades and the findings each would remove."
		elif spec.kind=="keepsake":
			summary="Unlocks "+data.short+" findings. Both weapons share your charms."
		elif run.needs_swap(id):summary="Choose a finding to remove before committing."
		else:summary="Both weapons share this finding."
		if shop and block!="Sold":status+="   /   "+(block.to_upper() if block else "%d CR LEFT"%(run.tickets-spec.price))
		note_bar(left,status,hint,summary,c,650)
		if spec.kind=="keepsake" and held==0 and run.keepsake and not run.secondary:
			var duo=C.PAIRS[C.pair_id(run.keepsake,id)]
			mono(other+Vector2(0,26),duo.name.to_upper()+"    /    WITH "+C.KEEPSAKES[run.keepsake].name.to_upper(),15,TURQ,0,619.)
			paragraph(other+Vector2(0,56),duo.effect,619.,18,PALE,false,4,3)
		else:study_pair(other+Vector2(0,26),id,run,619.)

func weapon_strip(p:Vector2,id:String,head:String,run):
	var data=C.GUNS[id]
	mono(p+Vector2(0,41),head,15,data.color,0,152)
	txt(p+Vector2(-1,81),data.name,34,MILK,0,0,INK,false,154)
	weapon_stats(p+Vector2(168,43),id,466.,run,20,34.)

func offers_screen():
	if main.phase=="swap_charm":
		charm_exchange()
		return
	if main.phase in ["replace","swap_gun"]:
		replacement()
		return
	var run=main.run
	var prizes=main.offers
	var s=prizes.state
	var shop=main.phase=="shop"
	var special=s.kind=="keepsake" and not shop
	var title="Supply station" if shop else ("Arsenal" if s.kind=="gun" else ("Choose a charm" if special else "Choose a finding"))
	var kicker=""
	var cards=[]
	if shop:
		kicker="SUPPLY    /    "+("CONTINUUM" if run.endless else run.cell().code)
		cards=s.shop
	else:
		if run.is_safe():kicker="ARCHIVE   /   FREE SAMPLE"
		elif run.endless:
			kicker="CONTINUUM    /    WAVE %02d CLEARED"%run.endless_wave
			if run.is_boss() and special:kicker+="    /    +10 MAX HEALTH" if s.get("core",false) else "    /    +%d HP"%s.heal
			elif s.left==2:kicker+="    /    ARSENAL NEXT" if s.get("workshop",false) else "    /    TWO FINDINGS"
		elif run.is_boss():kicker="GUARDIAN DEFEATED    /    +10 MAX HEALTH"
		elif s.left==2:kicker="TWIN SAMPLES   /   FIRST OF TWO"
		elif s.perfect:kicker="FLAWLESS   /   +%d CREDITS"%s.bonus
		else:kicker="CONTAINMENT LIFTED   /   +%d CREDITS"%s.bonus
		if s.kind=="gun":
			match s.options.size():
				3:kicker="ONE WEAPON    /    TWO FITTINGS    /    CHOOSE ONE"
				2:kicker="ONE WEAPON    /    ONE FITTING LEFT    /    CHOOSE ONE"
				_:kicker="ALL CARRIED WEAPONS FULLY FITTED"
		if s.kind=="gun" and run.coop:kicker="SHARED WEAPON    /    PERSONAL FITTINGS"
		for i in s.options.size():cards.append(prizes.option(i))
	backdrop(.757)
	spaced(Vector2(800,68),kicker,16,YELLOW,2.38,1)
	txt(Vector2(800,139),title,63,MILK,1)
	currency(Vector2(1291,97),run.tickets,false)
	icon(Vector2(116,98),"heart",15,PINK)
	bold(Vector2(147,107),"%d / %d"%[run.hp,run.max_hp],24,MILK)
	var count=cards.size()
	if count==0:return
	var w=minf(454.,1434.0/count-22)
	var left=800.-(count*(w+22)-22)*.5
	for i in count:
		offer_card(run,cards[i],i,Rect2(left+(w+22)*i,173,w,454),shop)
	offer_context(run,cards,shop)
	if shop:
		var available=not s.get("refreshed",false)
		var price=prizes.stock_price()
		var refresh="Refresh gear   /   %d cr"%price if available else "Gear refreshed"
		button("restock",Rect2(362,786,410,58),refresh,"normal","refresh",22,not available or run.tickets<price)
		button("back",Rect2(820,786,410,58),"Next cycle" if run.endless else "Leave station","normal","play" if run.endless else "back",23)
	else:
		var cost=prizes.reroll_cost()
		var no_more=not prizes.rolls_left()
		var price="%d cr"%cost if cost>0 else "Free"
		var refresh="No rerolls left" if no_more else "Reroll     /     "+price
		button("roll",Rect2(132,786,353,58),refresh,"normal","refresh",22,no_more or run.tickets<cost)
		var keep="Keep loadout" if special and run.keepsake else "Skip"
		button("skip",Rect2(1070,786,398,58),keep+"   /   +%d cr"%prizes.SELL,"normal","ticket",22)
		if special:
			var worn=run.pendants()
			if worn.is_empty():mono(Vector2(800,820),"CHARMS    /    0 OF 2",18,ICE,1)
			for j in worn.size():
				var id=worn[j]
				var q=Vector2(800+(j-(worn.size()-1)*.5)*269,814)
				item(q-Vector2(95,0),id,70)
				mono(q+Vector2(-51,-8),"SLOT %d   /   RANK %d"%[j+1,run.charm_rank(id)],14,LILAC)
				bold(q+Vector2(-51,19),C.KEEPSAKES[id].name,20,MILK,0,178)
		elif s.kind=="gun":mono(Vector2(800,820),"WEAPONS    /    %d OF 2"%run.weapons.size(),18,ICE,1)
		else:mono(Vector2(800,820),"FINDINGS    /    %d OF %d"%[run.charms.size(),C.MAX_CHARMS],18,ICE,1)
