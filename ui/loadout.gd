extends "res://ui/lobby.gd"

# Inventory and replacement screens share the same rows. The live stats
# always use the selected run snapshot, even during a resumed daily.
func finding_row(r:Rect2,entry:String,id:String,n:int,selected:bool=false,removing:bool=false):
	var hot=selectable(entry,r)
	var c=hex(C.finding_color(id))
	var tone=PINK if removing else c
	var glow=hot_value(entry)
	var p=r.position
	var w=r.size.x
	var mid=r.size.y*.5
	marker(r,tone,selected,hot,glow,9)
	item(p+Vector2(39,mid),id,minf(r.size.y-3,60.)+wiggle(entry),-.08*glow)
	bold(p+Vector2(83,mid+7),C.CHARMS[id].name,22,MILK,0,202)
	family_mark(p+Vector2(301,mid),id,9.4)
	mono(p+Vector2(321,mid+5),C.family(id).to_upper(),15,c,0,144)
	var max_rank=C.max_rank(id)
	if max_rank==1:
		mono(p+Vector2(479,mid+5),"RARE",14,YELLOW)
	else:
		ranks(p+Vector2(469,mid-3),n,max_rank,c,58)
	bold(p+Vector2(w-25,mid+7),Notes.summary(id,n),19,c,2,w-568.)
	if hot and removing:icon(p+Vector2(w-12,mid),"x",6,PINK)

func empty_slot(p:Vector2,symbol:String):
	arc(p,22,1,alpha(ICE,.23),1.6)
	icon(p,symbol,10,alpha(PALE,.68))

func equipment():
	var run=main.run
	var selected=cursor()
	if not selected.begins_with("inspect_"):selected=inspected
	if not selected.begins_with("inspect_"):selected="inspect_gun_"+str(run.slot)
	var detail=run.gun()
	var note="EQUIPPED"
	var rank=0
	for j in 2:
		var r=Rect2(75,172+157*j,608,142)
		var p=r.position
		if j>=run.weapons.size():
			plate_cut(r,alpha(CARD,.53),15,alpha(RULE,.55))
			empty_slot(p+Vector2(64,71),"gun")
			body(p+Vector2(113,79),"Open weapon slot",21,LILAC)
			continue
		var token="inspect_gun_"+str(j)
		var key=run.weapons[j].id
		var w=C.GUNS[key]
		var live=selected==token
		var hot=selectable(token,r)
		var action="IN HAND" if j==run.slot else "RESERVE"
		marker(r,w.color,live,hot,hot_value(token),15.)
		item(p+Vector2(140,72),key,246+wiggle(token)*1.6,-.085)
		mono(p+Vector2(287,35),action,15,TURQ if j==run.slot else LILAC)
		txt(p+Vector2(284,83),w.name,42,MILK,0,0,INK,false,287)
		var mods=Notes.mod_parts(run.weapons[j].get("mods",{}))
		if mods.size()>2:
			mono(p+Vector2(287,106),"  /  ".join(mods.slice(0,2)).to_upper(),14,w.color,0,301)
			mono(p+Vector2(287,126),"  /  ".join(mods.slice(2)).to_upper(),14,w.color,0,301)
		else:
			mono(p+Vector2(287,115),"  /  ".join(mods).to_upper() if not mods.is_empty() else w.tag,15,w.color,0,301)
		if live:
			detail=key
			note=action
	var pendants=run.pendants()
	for i in C.MAX_PENDANTS:
		var box=Rect2(75+311*i,486,297,142)
		var p=box.position
		if i>=pendants.size():
			plate_cut(box,alpha(CARD,.53),15,alpha(RULE,.55))
			empty_slot(p+Vector2(45,71),"star")
			bold(p+Vector2(87,64),"Open charm slot",21,PAPER)
			body(p+Vector2(87,92),"After a guardian" if i else "After the first fight",17,LILAC,0,194)
			continue
		var id=pendants[i]
		var data=C.KEEPSAKES[id]
		var token="inspect_charm" if i==0 else "inspect_charm_1"
		var live=selected==token
		var hot=selectable(token,box)
		marker(box,data.color,live,hot,hot_value(token),15.)
		item(p+Vector2(55,74),id,97+wiggle(token),-.10+.093*sin(now*1.6+i)*main.profile.config.motion)
		mono(p+Vector2(110,36),data.tag,14,data.color,0,104)
		txt(p+Vector2(108,83),data.name,29,MILK,0,0,INK,false,178)
		ranks(p+Vector2(220,28),run.charm_rank(id),3,data.color,61)
		body(p+Vector2(110,114),Notes.charm_stat(id,run.charm_rank(id)),16,PALE,0,170)
		if live:
			detail=id
			rank=run.charm_rank(id)
			note="CHARM    /    RANK %d"%rank
	mono(Vector2(720,191),"RESEARCH FINDINGS",18,ICE)
	mono(Vector2(1518,191),"%d / %d SLOTS"%[run.charms.size(),C.MAX_CHARMS],16,LILAC,2)
	var items=run.charms.keys()
	for i in C.MAX_CHARMS:
		var r=Rect2(716,211+61*i,807,52)
		if i>=items.size():
			plate_cut(r,alpha(CARD,.45),9)
			mono(r.position+Vector2(29,32),"%02d"%(i+1),15,alpha(LILAC,.66))
			if i==items.size():body(r.position+Vector2(81,33),"Open research slot",19,LILAC)
			else:line(r.position+Vector2(82,26),r.position+Vector2(132,26),RULE,2)
			continue
		var id=items[i]
		var entry="inspect_row_"+str(i)
		var active=selected==entry
		finding_row(r,entry,id,run.rank(id),active)
		if active:
			detail=id
			rank=run.rank(id)
			note="PROTOTYPE" if C.max_rank(id)==1 else "FINDING   /   RANK %d"%rank
	equipment_detail(detail,note,rank,run)
	var effects=0
	for count in run.breakthroughs.values():effects+=count
	mono(Vector2(81,835),"EXPERIMENTS   %d     /     EFFECTS TRIGGERED   %d     /     HEALTH UPGRADES   %d"%[run.apparatus,effects,run.health_boosts],16,TURQ)
	button("guide",Rect2(1220,796,290,56),"Field guide","normal","book",22)

func equipment_detail(key:String,note:String,rank:int,run):
	var gun=key in C.GUNS
	var info=(C.GUNS if gun else (C.CHARMS if key in C.CHARMS else C.KEEPSAKES))[key]
	var r=Rect2(75,654,1448,119)
	var p=r.position
	var c=hex(C.finding_color(key) if key in C.CHARMS else info.color)
	plate_cut(r,alpha(DARK,.98),15,alpha(c,.42),1.3)
	line(p+Vector2(21,0),p+Vector2(193,0),c,3.)
	mono(p+Vector2(30,40),note,15,c,0,243)
	txt(p+Vector2(28,85),info.name,37,MILK,0,0,INK,false,254)
	var description=info.desc if gun else Notes.details(key,rank)
	if key=="moth":description="Land %d shots with %s to release %d homing blades that carry your ammo effects."%[C.PRISM_HITS[run.gun()],C.GUNS[run.gun()].name,1+rank]
	var width=511. if gun else 557.
	var lines=wrap_body(description,width,20).size()
	paragraph(p+Vector2(304,67-13*(lines-1)),description,width,20,PALE,false,6,3)
	var sep=width+328.
	line(p+Vector2(sep,21),p+Vector2(sep,98),RULE,1.)
	if gun:
		weapon_stats(p+Vector2(sep+31,47),key,1448.-sep-51.,run,22,36.)
	else:study_pair(p+Vector2(sep+29,29),key,run,1448.-sep-52.)
