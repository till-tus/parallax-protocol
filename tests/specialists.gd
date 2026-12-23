extends SceneTree
# Only legal gear enters these scenarios. The live room, shop, reward
# and profile methods must all agree on ownership and spending.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
const Profile=preload("res://game/profile.gd")
const Checkpoint=preload("res://game/checkpoint.gd")
const Notes=preload("res://ui/field_notes.gd")
var checks=0
var bad=0
var seen={}
var groups={}

func check(ok,msg):
	checks+=1
	if ok:return
	if bad<18:printerr("FAIL ",msg)
	bad+=1

func pilot():
	var p=Profile.new()
	p.memory_only=true
	return p

func launch(seed_code,hero):
	var r=Run.new()
	r.start(seed_code,hero,0,false)
	return r

func rack(r):
	var offer=Prizes.new(r)
	r.reward="gun"
	r.clears=3
	var got=offer.finish_room({"tickets":0,"perfect":false})
	check(got=="reward" and offer.state.kind=="gun","arsenal reached")
	return offer

func draw(r,p):
	check(p.state.options.size()==3,"all three choices")
	var gun=p.option(0)
	check(gun.kind=="gun" and r.can_carry(gun.id),"one new specialist gun")
	seen[gun.id]=true
	var a=p.option(1)
	var b=p.option(2)
	for slot in [a,b]:
		check(slot.kind=="mod" and r.can_fit(slot.weapon,slot.id),"existing weapon only")
		groups[slot.id]=true
	check((a.weapon!=b.weapon) == (r.weapons.size()==2),"one upgrade per gun")
	check(a!=b,"different upgrades")

func weapons():
	for hero in C.HEROES.size():
		var deck=C.ARSENALS[hero]
		check(deck.size()==4 and deck[0]==C.HEROES[hero].gun,"starter and four weapons")
		for id in deck:check(id in C.GUNS and deck.count(id)==1,"four distinct valid guns")
		for i in 64:
			var r=launch(661205+23*i,hero)
			r.tickets=900
			if i%2:r.add_gun(deck[1+(i%3)])
			for key in C.GUNS:
				if key not in deck:check(not r.add_gun(key),"cannot grant outside specialist's arsenal")
			for key in r.reward_options("gun",3,91):check(r.can_carry(key),"floor roll")
			var p=rack(r)
			draw(r,p)
			for j in 2:
				var previous=p.state.options[0]
				check(p.roll(),"reroll")
				draw(r,p)
				check(previous!=p.state.options[0],"new weapon on reroll")
			var index=1+i%2
			var chosen=p.option(index)
			var slot=r.slot
			var saved=r.for_save()
			var copy=Run.new()
			check(copy.load_save(saved),"restore arsenal run")
			var draft=Prizes.new(copy)
			draft.restore(p.checkpoint())
			check(draft.choose(index)=="doors","one upgrade")
			check(copy.slot==slot and copy.fitting(chosen.id,chosen.weapon)==1 and copy.weapons.size()==r.weapons.size(),"upgrade correct target without switching")
			check(draft.choose(0)=="doors" and copy.fitting(chosen.id,chosen.weapon)==1,"no second pick")
			for c in r.cells:
				if c.kind!="supply":continue
				r.enter_cell(c.index,0)
				var shop=Prizes.new(r)
				shop.service()
				check(r.can_carry(shop.state.shop[1].id),"shop obeys pool")
				check(shop.refresh_stock() and r.can_carry(shop.state.shop[1].id),"restock obeys pool")
				break
	check(seen.size()==12 and groups.size()==C.FITTINGS.size(),"every available weapon and upgrade appeared")

func fit_tests():
	for hero in C.HEROES.size():
		for gun in C.ARSENALS[hero]:
			var r=launch(162877,hero)
			if gun!=r.gun():r.add_gun(gun)
			var g=Sim.new(r)
			g.emit_fx=false
			var initial=r.capacity()
			var time=r.reload_time()
			for i in range(1,4):
				var preview={}
				for part in C.FITTINGS:
					preview[part]=Notes.mod_value(r,gun,part,1)
					check(r.fit(gun,part) and r.fitting(part,gun)==i,"increment fitting")
				check(r.ammo()==r.capacity() and r.capacity()==ceili(initial*(1.+i*.30)-.00001),"magazine size")
				g.Weapons.reload_gun(g)
				check(is_equal_approx(g.reload_length,time/(1.+.25*i)),"real reload time")
				g.reload_left=g.reload_length*(1.-(g.RELOAD_LOW-.04*i+.001))
				check(g.ready_to_reload(),"earlier catch")
				g.reload_left=g.reload_length*(1.-(g.RELOAD_HIGH+.04*i-.001))
				check(g.ready_to_reload(),"later catch")
				g.reload_left=g.reload_length*(1.-(g.RELOAD_HIGH+.04*i+.001))
				check(not g.ready_to_reload(),"outside catch")
				check(is_equal_approx(r.cycle_rate(),1.+.1*i),"cycle rate")
				var ui=Notes.profile(gun,r)
				for part in C.FITTINGS:check(Notes.mod_value(r,gun,part)==preview[part],"fitting preview matches installed value")
				check(ui.rate==preview.drive and ui.reload==preview.latch and ui.capacity+" rounds"==preview.feed,"loadout matches arsenal")
				check(Notes.mod_parts(r.weapons[r.slot].mods).size()==4,"all fittings visible")
				check(int(ui.capacity)==r.capacity() and absf(float(ui.reload.get_slice(" ",0))-g.reload_length)<.0051,"stats agree")
			for part in C.FITTINGS:check(not r.fit(gun,part),"cap per component")
			if r.weapons.size()==2:
				r.switch()
				check(r.cycle_rate()==1. and r.reload_margin()==0. and r.capacity()==C.GUNS[r.gun()].cap,"other weapon unmodified")
	var r=launch(551314,0)
	r.add_gun("rail")
	r.fit("rail","feed")
	r.fit("rail","tuner")
	var g=Sim.new(r)
	g.emit_fx=false
	g.time=1.
	g.drops=[{"p":g.pos,"id":"fire","kind":"gun","uid":659,"since":-1.}]
	check(g.take_drop() and r.gun()=="fire" and not r.reload_margin(),"floor pickup gets its own fittings")
	g.time+=1.
	check(g.take_drop() and r.gun()=="rail" and r.fitting("feed")==1 and r.fitting("tuner")==1,"recover upgraded gun intact")
	g.drops=[{"p":g.pos,"id":"swarm","kind":"gun","uid":659,"since":-1.}]
	check(not g.take_drop() and r.gun()=="rail","cannot pick up another specialist's gun")

func crowded_bench():
	# Very long Continuum runs can exhaust all fitting ranks. Never
	# charge for an impossible upgrade or present the same option twice.
	var r=launch(137221,0)
	r.add_gun("rail")
	for key in C.FITTINGS:
		for n in C.MAX_RANK:check(r.fit("popper",key),"fully fit reserve")
	var p=rack(r)
	check(p.option(1).weapon=="rail" and p.option(2).weapon=="rail" and p.option(1).id!=p.option(2).id,"both offers move to the remaining gun")
	for key in C.FITTINGS:
		for n in C.MAX_RANK-int(key=="latch"):check(r.fit("rail",key),"one empty rank")
	p=rack(r)
	check(p.state.options.size()==2 and p.option(1)=={"kind":"mod","weapon":"rail","id":"latch"},"one fitting remains")
	check(p.choose(1)=="doors" and r.fitting("latch","rail")==3,"last fitting applies")
	p=rack(r)
	r.tickets=900
	var old=p.option(0).id
	check(p.state.options.size()==1 and p.roll() and p.option(0).id!=old,"fully fitted rack can reroll the replacement")
	var balance=r.tickets
	check(p.choose(0)=="swap_gun" and p.cancel()=="reward" and r.tickets==balance,"cancel at maximum")
	check(p.choose(0)=="swap_gun" and p.replace(0)=="doors" and r.weapons[0].mods.is_empty(),"fresh purchase starts bare")
	p=rack(r)
	check(p.state.options.size()==3 and p.option(1).weapon==r.weapons[0].id and p.option(2).weapon==r.weapons[0].id,"standard offer restored")

func science():
	var p=Profile.new()
	p.file_name="res://.work/specialist_books.sav"
	p.stats.victories=1
	p.stats.stations=C.NIKO_GOAL
	p.stats.max_guardians=4
	p.stats.champions[0]=C.LUMI_GOAL
	for i in C.HEROES.size():
		var wallet=p.lab(i)
		check(wallet.data==0 and wallet.tech.is_empty() and not wallet.grant_claimed,"clean independent starter lab")
		p.begin_run()
		var r=launch(661205+i,i)
		r.clears=7
		r.bosses=["iris"]
		p.finish(r,false,"Briefing")
		check(wallet.data==11 and wallet.grant_claimed,"grant belongs to the pilot")
		check(p.invest(0,i) and p.invest(1,i),"two purchases")
		check(wallet.data==0 and wallet.tech=={"vital":1,"power":1},"own wallet")
		p.begin_run()
		r=launch(661315+i,i)
		r.clears=17
		r.bosses=["iris"]
		p.finish(r,false,"Briefing")
		check(wallet.data==5 and wallet.earned==16,"normal data")
		if i%2:check(p.invest(2,i),"varied lab purchase")
		var disk=Profile.new()
		disk.file_name=p.file_name
		disk.read()
		check(disk.stats.labs==p.stats.labs,"specialist ledger reload")
		p=disk
	for i in C.HEROES.size():
		check(p.lab(i).data==5*(1-i%2) and p.research_level(i)==2+i%2,"all balances retained")
		var r=Run.new()
		r.start(572321,i,0,true,0,p.lab(i).tech)
		check(r.research=={} and r.max_hp==C.HEROES[i].hp,"daily neutral")
		r=Run.new()
		r.start(572321,i,0,false,0,p.lab(i).tech)
		check(r.tech("mobility")==i%2 and r.max_hp==C.HEROES[i].hp+6,"earned upgrades active only on this specialist")
	check(p.stats.earned==128,"aggregate is reporting only")
	var clean=pilot()
	clean.lab(7).data=100
	check(not clean.invest(0,7) and not clean.invest(0,8),"no spending on locked or invalid specialists")
	var migrated=pilot()
	migrated.config.hero=1
	migrated.import_lab({"stats":{"tech":{"vital":2},"data":7,"earned":19,"last_run":{"hero":2}},"run":{"state":{"hero":3}}})
	check(migrated.lab(3).data==7 and migrated.lab(3).tech.vital==2 and migrated.lab(3).grant_claimed,"legacy active owner")
	check(migrated.lab(0).tech.is_empty() and not migrated.lab(2).data,"no copy to every pilot")

func _init():
	weapons()
	fit_tests()
	crowded_bench()
	science()
	print("Specialists ",checks-bad,"/",checks," checks, ",seen.size()," guns, ",groups.size()," upgrade types and eight ledgers")
	quit(1 if bad else 0)
