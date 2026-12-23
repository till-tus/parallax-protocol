extends SceneTree
# Black-box tests for both orders of each pair, the exchange ledger and
# the physical events that make the combinations different.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
const Profile=preload("res://game/profile.gd")
const Checkpoint=preload("res://game/checkpoint.gd")
var checks=0
var bad=0
var rare_count=0
var attempts=0
var singles={}

func check(ok,msg):
	checks+=1
	if ok:return
	if bad<20:printerr("FAIL ",msg)
	bad+=1

func pilot():
	var p=Profile.new()
	p.memory_only=true
	return p

func launch(seed_code,hero=0):
	var r=Run.new()
	r.start(seed_code,hero,0,false)
	return r

func exchange(left,right,slot):
	var r=launch(871544)
	var p=pilot()
	p.begin_run()
	r.equip(left)
	r.equip(right)
	r.equip(right)
	var old=r.pendants()[slot]
	var keep=r.pendants()[1-slot]
	var rare=r.pair()
	var kept_id=C.DIVISIONS[C.STARTING_KEEPSAKES.find(keep)][0]
	var lost_id=C.DIVISIONS[C.STARTING_KEEPSAKES.find(old)][1]
	for id in [kept_id,kept_id,lost_id,rare,"liner","time"]:
		check(r.add_charm(id,"",true),"authorized original finding "+id)
	check(r.max_hp==104 and r.lost_findings(old)==[lost_id,rare],"exact proposed losses")
	var fresh=""
	for id in C.KEEPSAKES:
		if id not in [old,keep]:
			fresh=id
			break
	check(not r.equip(fresh),"third attachment cannot overwrite silently")
	var offers=Prizes.new(r)
	offers.state.kind="keepsake"
	offers.state.left=1
	offers.state.options=[fresh]
	offers.state.screen="reward"
	var before=r.for_save()
	check(offers.choose(0)=="swap_charm","preview")
	check(offers.replace(-1)=="swap_charm" and offers.replace(2)=="swap_charm","invalid slot cannot consume")
	check(offers.cancel()=="reward" and before==r.for_save(),"cancel is free")
	offers.choose(0)
	var g=Sim.new(r)
	p.save_room(g,.0,.0,"swap_charm",offers.checkpoint())
	check(Checkpoint.valid_slot(p.saved),"exchange save is well formed")
	var next=p.restore()
	check(next!=null,"restored exchange")
	if not next:return
	r=next.run
	offers=Prizes.new(r)
	offers.restore(p.saved.offer)
	var retained=r.charm_rank(keep)
	check(offers.pending==fresh and offers.replace(slot)=="doors","accepted exchange")
	check(offers.replace(slot)=="doors" and offers.choose(0)=="doors","cannot reuse exchange")
	check(r.pendants().size()==2 and r.pendants()[slot]==fresh and r.charm_rank(keep)==retained,"keep other socket and rank")
	check(r.charms=={kept_id:2,"liner":1,"time":1} and r.max_hp==104,"keep general and other school, lose matching pair")
	check(not r.add_charm(lost_id,"",true) and not r.add_charm(rare,"",true),"stale draft rejected")
	check(rare in r.obtained and "pair_"+r.pair() in r.obtained,"discovery survives changes")
	check(r.add_charm(r.pair(),"",true),"new pair eligible")
	r.remove_finding("liner")
	check(r.hp==100 and r.max_hp==100,"health component removed safely")

func targets(r):
	var g=Sim.new(r)
	g.emit_fx=false
	g.arena.blocks.clear()
	g.arena.fixtures.clear()
	g.arena.pads.clear()
	g.started=true
	g.pos=Vector3(0,0,9)
	g.dir=Vector3.FORWARD
	g.wave_wait=80.
	for pos in [Vector3(0,0,1),Vector3(3,0,1),Vector3(5,0,2)]:
		var e=g.spawn("dart",pos)
		e.spawn=0
		e.hp=5000
		e.max_hp=5000
		e.cd=100
		e.speed=0
	return g

func trigger(left,right,key):
	var r=launch(742568)
	r.equip(left)
	r.equip(right)
	var g=targets(r)
	var a=g.bots[0]
	var b=g.bots[1]
	var p=a.center()
	check(not r.rank(key),"rare effect is never granted by pairing")
	match key:
		"link","cavity","echoes":
			if key=="echoes":g.Reactions.on_reload(g,true)
			for i in 7:g.Reactions.connected(g,r.gun())
			check(g.orbs.size()==2,"blades fired")
			if key=="link":
				check(g.orbs[0].payload=="arc_blade","charged blades")
				g.hit(a,50.,p,false,g.orbs[0].payload)
				check(a.charged>0 and b.charged>0 and b.hp<5000,"blade jumps through a second target")
			elif key=="cavity":
				check(g.orbs[0].payload!=g.orbs[1].payload,"split thermal states")
				for blade in g.orbs:g.hit(a,20.,p,false,blade.payload)
				check(r.reactions>0,"two blades cause thermal shock")
			else:check(g.orbs[0].countershot and g.orbs[1].countershot,"interception during slow time")
		"aurora":
			g.Reactions.chill(a)
			g.Reactions.on_reload(g,false)
			check(b.charged>0 and b.hp<5000,"reload conducts from chilled target")
		"resonator":
			g.jar_dist=9.
			g.Reactions.on_reload(g,true)
			check(g.jar_dist==0. and a.charged>0,"timed partial discharge")
		"quench":
			g.Reactions.on_reload(g,true)
			g.Reactions.tick(g,.5,0.)
			check(g.coating_left==4.,"coating keeps its duration")
		"anchor","leak","release","plasma":
			g.Laws.well(g,p,.15,false,6.)
			g.projectile("ball",p,Vector3.BACK*14,false,9.,.12)
			if key=="release":g.Reactions.on_reload(g,true)
			g.Laws.tick(g,.03)
			check(g.fields[0].charge==1,"captured shot")
			if key=="anchor":check(g.jar_dist==4.,"well feeds dynamo")
			g.Laws.tick(g,.25)
			if key=="leak":check(g.orbs.size()==3,"collapse produces seekers")
			if key=="plasma":check(b.burn>0,"well spreads active temperature")
			if key=="release":check(g.fields.size()==1 and g.fields[0].time==.15,"dilated well held open")
	check(r.breakthroughs.has("pair_"+key),"triggered "+key)
	check(r.add_charm(key,"",true) and not r.add_charm(key,"",true),"one rank prototype")
	g=targets(r)
	a=g.bots[0]
	b=g.bots[1]
	p=a.center()
	match key:
		"link":
			a.charged=2.
			b.charged=2.
			g.hit(a,50.,p)
			check(b.hp<5000,"charge transfer")
		"cavity":
			g.hit(a,50.,p,true)
			check(b.hp<5000 and b.burn>0,"coated refraction")
		"echoes":
			for i in 6:
				g.gun_ticks+=1
				g.Reactions.fired(g,r.gun(),25.)
			check(g.orbs.size()==3,"parallel volleys")
		"leak":
			g.hit(a,5050.,p)
			check(b.hp<5000,"overflow transfer")
		"aurora":
			g.Reactions.chill(a)
			g.hit(a,3.,p,false,"arc")
			check(a.burn>0 and r.reactions>0,"arc triggers polar inversion")
		"anchor":
			r.weapons[0].ammo=1
			g.Weapons.fire(g,C.GUNS[r.gun()])
			check(g.fields.size()>0,"last round well")
		"resonator":
			for i in 4:g.hit(a,25.,p)
			check(b.hp<5000 and a.vibration_hits==0,"four-hit discharge")
		"plasma":
			g.Reactions.ignite(a,18.)
			g.hit(a,5050.,p)
			check(b.burn>0,"fire spreads on death")
		"quench":
			g.Reactions.ignite(a,18.)
			g.Reactions.on_reload(g,true)
			check(a.slow>0 and r.reactions>0,"perfect reload inverts fire")
		"release":
			g.Laws.well(g,p,.01,false,6.)
			g.fields[0].charge=10
			g.Laws.tick(g,.05)
			check(g.orbs.size()==6 and g.orbs[0].homing,"escape volley has a cap")

func return_to_supply():
	var r=launch(101282)
	var supply=-1
	for code in range(101282,101302):
		r=launch(code)
		for c in r.cells:
			if c.kind=="supply":supply=c.index
		if supply>=0:break
	check(supply>=0,"test station has a shop")
	if supply<0:return
	r.equip("jar")
	r.equip("vial")
	r.tickets=250
	r.enter_cell(supply,0)
	var shop=Prizes.new(r)
	check(shop.service()=="shop","supply opens")
	shop.state.shop[0].id=r.pair()
	shop.remember_stock()
	var medical=shop.state.shop.slice(1).duplicate(true)
	check(shop.can_buy(0),"rare originally eligible")
	r.equip("glass",0)
	check(not shop.can_buy(0) and shop.choose(0)=="shop" and r.tickets==250,"stale item cannot be sold")
	var revisit=Prizes.new(r)
	check(revisit.service()=="shop","re-enter supply")
	var finding=revisit.state.shop[0].id
	check(finding!="aurora" and r.finding_allowed(finding) and revisit.state.shop.slice(1)==medical,"redraw only the incompatible offer")
	var price=revisit.state.shop[0].price
	check(revisit.choose(0)=="shop" and r.rank(finding)==1 and r.tickets==250-price,"affiliated purchase")
	r.equip("micro",1)
	revisit=Prizes.new(r)
	check(revisit.service()=="shop" and not revisit.can_buy(0) and 0 in revisit.state.bought,"a charm change never restocks a purchased item")

func recovery():
	# A maximum-strength chill and a constant arc can slow the AI, but
	# cannot hold the target in its flinch animation for the whole fight.
	var r=launch(137221)
	r.equip("jar")
	r.equip("vial")
	for i in 3:r.add_charm("ice")
	var g=targets(r)
	var a=g.bots[0]
	g.Reactions.arc(g,g.eye(),45.,2)
	check(a.charged>0 and a.burn==0 and a.slow==0 and a.stagger==0,"storm charges an unprimed target without applying gun coatings")
	check(r.damage_by_type.has("arc") and not r.damage_by_type.has("discharge"),"attribution stays electrical")
	r.add_charm("aurora")
	g.Reactions.ignite(a,18.)
	g.Reactions.arc(g,g.eye(),45.,1)
	check(a.slow>0 and a.stagger>0 and r.breakthroughs.has("aurora"),"a primed storm can invert heat and stun")
	r=launch(137221)
	r.equip("jar")
	r.equip("vial")
	for i in 3:r.add_charm("ice")
	g=targets(r)
	a=g.bots[0]
	g.Reactions.chill(a,9.,8.)
	var active=0
	for tick in 150:
		g.hit(a,2.,a.center(),false,"arc")
		g.Assault.tick(g,a,.02)
		if a.stagger<=0.:active+=1
	check(active>=88 and active<=102 and r.breakthroughs.get("conduction",0)==4,"chill leaves an action window between stuns")
	g=targets(r)
	a=g.bots[0]
	a.boss=true
	g.Reactions.chill(a)
	g.hit(a,2.,a.center(),false,"arc")
	check(a.stagger==0. and a.arc_lock>0.,"guardians resist the stun")

	r=launch(137221)
	r.equip("jar")
	r.equip("moth")
	g=targets(r)
	g.bots.resize(1)
	a=g.bots[0]
	g.hit(a,50.,a.center(),false,"arc_blade")
	check(a.hp==4950. and g.jar_dist==2.,"isolated blade cannot ground through its own new charge")
	g.hit(a,50.,a.center(),false,"arc_blade")
	check(a.hp==4870. and g.jar_dist==4.,"second blade can use the previous charge")
	r.equip("glass",1)
	g=targets(r)
	g.jar_dist=2.
	g.Reactions.on_reload(g,true)
	var weak=g.bots[0].hp
	check(weak<5000 and g.bots[1].hp==5000 and g.jar_dist==0.,"short partial discharge")
	g=targets(r)
	g.jar_dist=20.
	g.Reactions.on_reload(g,true)
	check(g.bots[0].hp<weak and g.bots[2].hp<5000,"distance drives discharge damage and jumps")
	g.perfect_buff=1.
	g.combo_left=1.
	for i in 90:g.step(.02,Vector2.ZERO,Vector3.FORWARD,0)
	check(g.perfect_buff==1. and g.combo_left==1. and g.slow_clock>0.,"stopped hour holds both timers")
	for i in 90:g.step(.02,Vector2.ZERO,Vector3.FORWARD,0)
	check(g.perfect_buff==0. and g.combo_left==0. and g.slow_clock==0.,"timers resume after the slowdown")

	r.equip("micro",0)
	g=targets(r)
	a=g.bots[0]
	g.Laws.well(g,a.center(),.1,false,5.)
	g.fields[0].charge=17
	g.fields[0].tick=0.
	g.Reactions.on_reload(g,true)
	g.Laws.tick(g,.02)
	check(a.hp==4981. and g.fields[0].time==.1,"stored projectiles fuel a capped pulse during dilation")
	g.Reactions.tick(g,2.5,0.)
	g.Laws.tick(g,.15)
	check(g.fields.is_empty() and a.hp<4981.,"a sustained well eventually collapses")

func _init():
	return_to_supply()
	recovery()
	check(C.KEEPSAKES.size()==5 and C.PAIRS.size()==10 and C.NEUTRAL.size()>=3,"five charms, ten pairs, general pool")
	var alone=launch(142235)
	for id in C.CHARMS:
		if id not in C.NEUTRAL:check(not alone.add_charm(id),"all award paths require attachment")
	for i in 50:
		for id in alone.reward_options("charm",3,i):check(id in C.NEUTRAL,"no forced attachment")
	var unique={}
	for left in C.KEEPSAKES:
		var r=launch(381668)
		r.equip(left)
		for i in 80:
			for id in r.reward_options("charm",3,i):
				check(C.owners(id)==[left] or id in C.NEUTRAL,"single school")
				singles[id]=true
		for right in C.KEEPSAKES:
			if left==right:continue
			var key=C.pair_id(left,right)
			check(key in C.PAIRS,"named pair")
			unique[key]=true
			trigger(left,right,key)
			for slot in 2:exchange(left,right,slot)
			var both=launch(880271)
			both.equip(left)
			both.equip(right)
			both.enter_sector(1)
			var rare=0
			for i in 300:
				var spread=both.reward_options("charm",3,i)
				attempts+=1
				check(spread.size()==3 and spread[0]!=spread[1] and spread[0]!=spread[2] and spread[1]!=spread[2],"distinct draft")
				for id in spread:
					check(both.finding_allowed(id),"eligible finding")
					if id in C.PAIRS:
						check(id==key,"correct pair only")
						rare+=1
			rare_count+=rare
			check(rare>2 and rare<65,"rare finding available "+key)
	check(singles.size()==29 and unique.size()==10,"complete coverage")
	print("Pairings ",checks-bad,"/",checks," checks, ",unique.size()," pairs, ",singles.size()," regular findings, ",rare_count," prototypes in ",attempts," drafts")
	quit(1 if bad else 0)
