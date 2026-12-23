extends SceneTree

const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Profile=preload("res://game/profile.gd")
const Offers=preload("res://game/prizes.gd")
var passed:=0
var failed:=0
func check(ok:bool,msg:String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",msg)

func lab(items:Array=[],hero:int=0,charm:String="",weapon:String=""):
	var run=Run.new()
	run.start(742568,hero,0,false)
	run.access(C.KEEPSAKES.keys())
	if not charm.is_empty():run.equip(charm)
	if not weapon.is_empty():run._install_gun(weapon)
	for id in items:run._install_finding(id)
	var g=Sim.new(run)
	g.emit_fx=false
	g.arena.blocks.clear()
	g.arena.fixtures.clear()
	g.arena.pads.clear()
	g.started=true
	g.pos=Vector3(0,0,9)
	g.dir=Vector3.FORWARD
	g.wave_wait=80.0
	return g

func foe(g,x:float,z:float,hp:float=500.0):
	var e=g.spawn("dart",Vector3(x,0,z))
	e.spawn=0
	e.hp=hp
	e.max_hp=hp
	e.cd=100
	e.speed=0
	return e

func tick(g,n:int,buttons:int=0):
	for j in n:g.step(1./60.,Vector2.ZERO,Vector3.FORWARD,buttons if j==0 else 0)

func hostile(g,p:Vector3,v:Vector3=Vector3.BACK*14):
	return g.projectile("ball",p,v,false,12.0,0.2)

func test_reactions():
	var g=lab()
	var a=foe(g,0,1)
	var b=foe(g,2,1)
	g.hit(a,1,a.center(),false,"ice")
	g.hit(a,1,a.center(),false,"fire")
	check(b.hp<500 and g.run.reactions>=1,"thermal shock from two sources")
	check(g.run.breakthroughs.has("shatter"),"a blast breaks deep freeze")
	g=lab(["pepper"],0,"","syrup")
	a=foe(g,0,1)
	g.Weapons.fire(g,C.GUNS.syrup)
	check(g.run.reactions>0 and a.burn>0,"Kelvin can ignite with a hot coating")
	g=lab(["bolt","link"])
	a=foe(g,0,0)
	b=foe(g,10,0)
	g.Weapons.chain(g,a,50,"popper")
	check(b.hp==500,"normal arc has finite range")
	g.Reactions.chill(a)
	g.Weapons.chain(g,a,50,"popper")
	check(b.hp<500 and b.charged>0,"cold extends the arc")
	var hp=b.hp
	g.hit(a,55,a.center(),false,"")
	check(b.hp<hp-29 and b.hp>hp-32,"shared charge transfers a hit once")
	g=lab(["resonator"])
	a=foe(g,0,0)
	b=foe(g,3,1)
	for i in 3:g.hit(a,35,a.center())
	check(b.hp==500,"resonance stores early impacts")
	g.hit(a,35,a.center())
	check(b.hp<500 and a.vibration_hits==0,"fourth hit emits blast")
	g=lab(["fuse","leak","plasma","lens","cavity","mass","pepper"])
	for i in 10:foe(g,i-5,0,38)
	g.hit(g.bots[0],250,g.bots[0].center(),true)
	check(g.run.kills==10 and g.run.tickets==1 and g.run.scrap==4,"chained kills salvage exactly once")
	check(g.run.damage==380,"overkill excluded from damage total")
	g=lab(["mass"])
	a=foe(g,4,0)
	g.blast(Vector3.UP,3.8,45,true,"bomb")
	check(a.pos.x<3 and a.hp<500,"blast pulls survivors")
	g=lab(["anchor"])
	a=foe(g,0,0)
	g.run.weapons[0].ammo=1
	g.Weapons.fire(g,C.GUNS.popper)
	check(g.fields.size()==1,"last round drops one field")
	g=lab(["echoes","twin","missile"])
	a=foe(g,0,0,2000)
	for j in 9:g.Weapons.fire(g,C.GUNS.popper)
	check(g.total_volleys==12 and g.orbs.size()==4,"extra volleys count for rockets without copying copies")
	g=lab(["pulse"],1)
	a=foe(g,2,9)
	g.Reactions.on_landing(g,13)
	check(a.hp<480,"hard landing emits a shockwave")
	g=lab(["coolant","pepper"])
	a=foe(g,0,0)
	g.hit(a,5,a.center())
	g.Reactions.on_reload(g,true)
	check(g.run.reactions>0,"perfect vent doubles reach and sets off heat")
	g=lab(["coil"])
	a=foe(g,0,0)
	g.Reactions.tick(g,0.1,16.)
	g.hit(a,5,a.center())
	check(a.hp<450 and g.coil_dist<.1,"travel charges a single discharge")
	g=lab(["fuse"])
	a=foe(g,0,0,40)
	b=foe(g,1,1,26)
	g.hit(a,50,a.center())
	check(g.run.kills==2,"chain fission on clustered enemies")
	g=lab(["ghost"])
	a=foe(g,0,0)
	a.shielded=true
	a.facing=Vector3.BACK
	g.hit(a,100,a.center())
	check(a.hp==400,"tunnelling passes shields")

func test_charms():
	var g=lab([],0,"glass")
	g.reload_length=1
	g.reload_left=.4
	tick(g,2,Sim.RELOAD)
	check(g.time_scale<0.5 and g.run.perfects==1,"perfect reload dilation")
	g=lab([],0,"micro")
	tick(g,2,Sim.DASH)
	check(g.fields.size()==1,"dash leaves one gravity well")
	hostile(g,g.fields[0].p)
	tick(g,1)
	check(g.fields[0].charge==1,"well stores incoming energy")
	g=lab([],0,"vial")
	var first=g.coating
	g.Reactions.on_reload(g,false)
	check(g.coating!=first and g.coating_left>3.9,"Janus flask alternation")
	g=lab([],0,"moth")
	for i in 7:g.Reactions.connected(g,"popper")
	check(g.orbs.size()==2 and g.charge_hits==0,"moth fires after seven hits")
	g=lab([],0,"jar")
	var e=foe(g,0,0)
	g.Reactions.tick(g,.1,24)
	check(e.hp<500 and g.jar_dist==0,"storm jar uses movement")
	# Fast and slow receivers should reach the same full charge from their
	# own quota, even if a late missile hits after switching weapons.
	for gun in C.GUNS:
		g=lab([],0,"moth",gun)
		for j in C.PRISM_HITS[gun]-1:g.Reactions.connected(g,gun)
		check(g.orbs.is_empty(),"no early volley "+gun)
		g.Reactions.connected(g,gun)
		check(g.orbs.size()==2 and g.charge_hits==0,"full charge "+gun)
	g=lab([],0,"moth")
	for j in 7:g.Reactions.connected(g,"spinner")
	for j in 6:g.Reactions.connected(g,"syrup")
	check(g.orbs.size()==2 and g.charge_hits==0,"fractional charge survives swap")

func test_specialists():
	for hero in C.HEROES.size():
		var g=lab([],hero)
		var a=foe(g,0,2,900)
		if hero in [2,4,6]:hostile(g,g.body()-Vector3.BACK*.51)
		tick(g,2,Sim.POWER)
		check(g.power_cd>0,"power consumes cooldown "+str(hero))
		match hero:
			0:check(g.time_scale<.32,"dilation")
			1:
				check(g.orbs.size()==1 and g.orbs[0].kind=="bomb","fusion launch")
				var core=g.orbs[0]
				var close=hostile(g,core.pos+Vector3.RIGHT*5.7)
				var far=hostile(g,core.pos+Vector3.RIGHT*5.9)
				var ally=g.projectile("drone",core.pos,Vector3.UP,true,30.,.1)
				g.pop_orb(core)
				check(close.ttl==0 and far.ttl>0 and ally.ttl>0,"cascade clears hostile shots inside its own radius")
				var cluster=g.orbs.back()
				check(cluster.kind=="cluster" and cluster.friendly and g.orbs.size()==10,"six charges survive the main blast")
				cluster.pos=far.pos
				g.pop_orb(cluster)
				check(far.ttl==0,"a secondary charge can make an opening")
				var other=hostile(g,cluster.pos)
				g.blast(cluster.pos,4.,5.,true,"rocket")
				check(other.ttl>0,"ordinary rockets do not clear a path")
			2:check(g.orbs[0].friendly and g.run.hp==g.run.max_hp,"reflection")
			3:check(g.fields.size()==1,"gravity field")
			4:
				check(a.locked_ice>2.8 and a.freeze>2.8,"freeze")
				check(g.orbs.is_empty() and g.run.hp==g.run.max_hp,"Deep freeze destroys close incoming fire")
				var linked=foe(g,2,2)
				g.hit(a,a.hp+10,a.center(),false,"ice")
				check(linked.slow>0 and linked.hp<500,"frozen kills distribute cold to adjacent enemies")
			5:
				tick(g,12)
				check(a.charged>0 and a.hp<900,"turret fire")
			6:
				check(a.hp<900 and g.orbs[0].friendly,"sonic return")
				var late=hostile(g,g.body()-Vector3.BACK*2.7)
				tick(g,2)
				check(late.friendly and late.damage==36.0,"sonic rebound while wave travels")
				tick(g,39)
				var wave_end=hostile(g,g.body()-Vector3.BACK*2.7)
				tick(g,1)
				check(wave_end.friendly,"second volley inside the rebound window")
				tick(g,18)
				var after=hostile(g,g.body()-Vector3.BACK*2.7)
				tick(g,2)
				check(not after.friendly,"pulse window expires")
			7:
				tick(g,1,Sim.FIRE)
				check(g.orbs.size()==2,"parallel shot")

func test_interceptions():
	var frost=lab([],4)
	foe(frost,0,2,900)
	frost.use_power()
	tick(frost,106)
	var distant=hostile(frost,frost.body()+Vector3.FORWARD*5.)
	distant.blast=3.0
	tick(frost,17)
	check(not distant in frost.orbs and frost.run.hp==frost.run.max_hp,"cold catches later explosive volley without detonating it")
	frost.hurt(10,Vector3.ZERO,"ring")
	check(frost.run.hp==frost.run.max_hp-10,"unblocked ground damage in Deep freeze")
	tick(frost,60)
	hostile(frost,frost.body()+Vector3.FORWARD*.6)
	tick(frost,1)
	check(frost.run.hp==frost.run.max_hp-22,"freeze cloud expires")
	var magnetic=lab([],6)
	var outgoing=hostile(magnetic,magnetic.body()+Vector3.RIGHT*2.,Vector3.RIGHT*9.)
	var far=hostile(magnetic,magnetic.body()+Vector3.FORWARD*5.7)
	var satellite=hostile(magnetic,magnetic.body()+Vector3.FORWARD*1.6)
	satellite.kind="satellite"
	satellite.delay=3.
	var behind=hostile(magnetic,magnetic.body()+Vector3.LEFT*4.,Vector3.RIGHT*9.)
	magnetic.arena.blocks.append(AABB(Vector3(-2,0,7),Vector3(1,3,4)))
	magnetic.Reactions.dash_wave(magnetic)
	check(satellite.vel.z<0 and satellite.delay==0 and not satellite.friendly,"sound breaks orbit without converting it")
	check(outgoing.vel==Vector3.RIGHT*9. and far.vel.z>0 and behind.vel.x>0,"waves only push exposed incoming shots")
	var vega=lab([],6)
	foe(vega,0,-4,600)
	tick(vega,10,Sim.DASH)
	var tail=hostile(vega,vega.body()+Vector3.FORWARD*2.)
	tick(vega,3)
	check(vega.dash_left==0 and tail.vel.z<0,"dash emits an arrival wave")
	for reverse in [false,true]:
		var g=lab([],7)
		var a=g.body()+Vector3(0,.15,-3)
		var first=null
		if reverse:first=hostile(g,a+Vector3.FORWARD*.75,Vector3.BACK*29.)
		var echo=g.projectile("drone",a+Vector3.BACK*.75,Vector3.FORWARD*33.,true,32.,.14)
		echo.countershot=true
		var second=hostile(g,a+Vector3.FORWARD*1.6,Vector3.BACK*29.)
		if not reverse:first=hostile(g,a+Vector3.FORWARD*.75,Vector3.BACK*29.)
		g.tick_orbs(.036,.036)
		check(first.ttl==0 and not echo.countershot and second.ttl>0. and echo.ttl>0.,"earliest intercept in either iteration order")
		g.tick_orbs(.036,.036)
		check(second.ttl>0 and echo in g.orbs,"a parallel shot intercepts only one projectile")
	var copy=lab([],7)
	foe(copy,0,2)
	copy.use_power()
	tick(copy,1,Sim.FIRE)
	var p=Profile.new()
	p.memory_only=true
	p.save_room(copy,0.,0.,"play",{})
	var restored=p.restore()
	check(restored.orbs.filter(func(b):return b.countershot).size()==1,"parallel rounds persist in saved games")

func test_defense():
	for level in [1,2,3]:
		var g=lab(["shield"])
		g.run.charms.shield=level
		var hp=g.run.hp
		check(g.guard==0 and not g.aegis_used,"no Aegis until perfect reload")
		g.Reactions.on_reload(g,false)
		check(g.guard==0,"ordinary reload does not charge Aegis")
		g.Reactions.on_reload(g,true)
		g.Reactions.on_reload(g,true)
		check(g.guard==1 and g.aegis_used,"single Aegis charge")
		var p=Profile.new()
		p.memory_only=true
		p.save_room(g,.0,.0,"play",{})
		var copy=p.restore()
		check(copy.guard==1 and copy.aegis_used,"Aegis charge persists")
		copy.hurt(10,Vector3.ZERO,"dart")
		check(copy.guard==0 and copy.run.hp==hp and is_equal_approx(copy.invuln,.65+.4*(level-1)),"Aegis absorbs one hit and scales immunity")
		p.save_room(copy,.0,.0,"play",{})
		var again=p.restore()
		again.Reactions.on_reload(again,true)
		again.invuln=0.
		again.hurt(10,Vector3.ZERO,"dart")
		check(again.run.hp==hp-10 and again.guard==0 and again.run.breakthroughs.get("aegis")==1,"reload after restore cannot duplicate Aegis")
		p.saved.combat.erase("aegis_used")
		check(p.restore().aegis_used,"legacy charge already granted")
	var d=lab([],3)
	d.run.hp=8
	for i in 20:
		var b=foe(d,0.,0.,1.)
		d.hit(b,2,b.center())
		check(d.run.hp==8+(i+1)/10,"matter recycling cadence")

func test_draft():
	var seen={}
	var rare_seen={}
	var same=0
	for i in 900:
		var r=Run.new()
		r.start(234590+i,i%8,0,false)
		r.access(C.KEEPSAKES.keys())
		var selection=r.reward_options("keepsake")
		check(selection.size()==3 and r.equip(selection[0]),"three legal starting charms")
		r.clears=6
		r.equip(selection[1])
		r.add_charm(C.DIVISIONS[C.STARTING_KEEPSAKES.find(selection[0])][0])
		r.add_charm(C.DIVISIONS[C.STARTING_KEEPSAKES.find(selection[1])][0])
		var picks=r.reward_options("charm")
		check(picks==r.reward_options("charm") and picks.size()==3,"deterministic draft")
		check(C.division(picks[1 if picks[0] in C.PAIRS else 0])==r.discipline(),"first card matches lab")
		check(picks[0]!=picks[1] and picks[0]!=picks[2] and picks[1]!=picks[2],"distinct cards")
		for id in picks:
			seen[id]=true
			if id in C.PROTOTYPES:rare_seen[id]=true
		if picks[0] in r.charms or picks[1] in r.charms:same+=1
	check(seen.size()==39 and rare_seen.size()==10,"all findings attainable")
	check(same>270 and same<830,"moderate offer bias")

# Use exactly the equipment shown by the guide, a standard Lumen and
# no specialist power. A diagram should work when followed in a run.
func test_guide():
	var total=0
	for entry in C.INTERACTIONS:
		var list=[]
		var charm=""
		for id in entry.slice(2):
			if id in C.KEEPSAKES:charm=id
			else:list.append(id)
		var needed=[]
		for key in entry.slice(2):
			for owner in ([key] if key in C.KEEPSAKES else C.owners(key)):
				if owner not in needed:needed.append(owner)
		check(needed.size()<=2,"field note must be possible with two sockets "+entry[0])
		var g=lab(list,0,charm)
		check(g.run.keepsake==charm and g.run.charms.size()==list.size(),"guide inventory "+entry[0])
		var a=foe(g,0,4)
		var b=foe(g,2,4)
		g.dir=g.eye().direction_to(a.center())
		match entry[0]:
			"Thermal shock":
				g.Weapons.fire(g,C.GUNS.popper)
				check(g.run.reactions==1 and b.hp<500,"hot + cold")
			"Flash freezing":
				g.hit(a,2,a.center())
				check(a.burn>0 and a.slow<=0,"ignite")
				g.Reactions.on_reload(g,false)
				check(g.run.reactions>0 and a.slow>0,"vent on a burning target")
			"Conduction":
				b.pos.x=10.
				g.Weapons.fire(g,C.GUNS.popper)
				check(a.slow>0 and b.charged>0 and b.stagger==0 and b.slow==0,"cold extends the arc without coating its next target")
				g.hit(b,1.,b.center())
				g.Weapons.fire(g,C.GUNS.popper)
				check(b.slow>0 and b.stagger>0,"chill before a follow-up arc to stun")
			"Chain fission":
				a.pos=Vector3(-3.2,0,9.)
				b.pos=Vector3(3.2,0,9.)
				b.hp=23.
				g.Reactions.on_dash(g)
				for k in 15:g.Laws.tick(g,1./60.)
				check(a.pos.distance_to(b.pos)<4.,"well grouped the pair")
				g.hit(a,500,a.center())
				check(g.run.kills==2,"both detonated")
			"Feedback":
				b.pos.x=15.
				g.Weapons.fire(g,C.GUNS.popper)
				check(a.vibration_hits==2 and b.hp==500,"isolated return pulse")
				g.Weapons.fire(g,C.GUNS.popper)
				check(a.vibration_hits==0 and g.run.breakthroughs.has("resonance"),"two hits and two returns trigger resonance")
			"Air brake":
				tick(g,17,Sim.JUMP)
				var first=g.pos.y
				tick(g,18,Sim.JUMP)
				check(g.pos.y>first+1.,"second jump")
				tick(g,76)
				check(g.grounded and b.hp<500,"fall triggers shock")
			"Outrun the clock":
				g.run.weapons[0].ammo=8
				g.Weapons.reload_gun(g)
				g.reload_left=g.reload_length*.4
				tick(g,5,Sim.RELOAD)
				tick(g,2,Sim.FIRE)
				check(g.time_scale==.36 and g.run.shots==1 and g.run.ammo()==g.run.capacity(),"free fire during slowdown")
			"Runaway reaction":
				for i in 120:
					g.Weapons.hitscan(g,"popper",g.dir,1.,0,0)
					if b.hp<500:break
				check(b.hp<500 and g.run.breakthroughs.has("refraction"),"refraction")
			"Deep orbit":
				var t=g.dash_time()
				hostile(g,g.body()+Vector3.FORWARD)
				g.Reactions.on_dash(g)
				g.Laws.tick(g,1./60.)
				check(t<1.72 and g.fields[0].charge==1,"fast dashes prime a gravity blast")
			"Arc relay":
				g.Weapons.fire(g,C.GUNS.popper)
				var before=b.hp
				g.hit(a,100,a.center())
				check(is_equal_approx(before-b.hp,55.),"next hit travels back through the circuit")
			"Redshift":
				b.pos=Vector3(0,0,1.8)
				a.hp=3.
				g.Weapons.fire(g,C.GUNS.popper)
				check(g.run.breakthroughs.has("spill") and b.hp<480 and g.run.kills==1,"overkill and piercing damage")
			"Shatter":
				g.Reactions.on_reload(g,true)
				g.total_volleys=8
				g.Weapons.fire(g,C.GUNS.popper)
				for i in 36:g.tick_orbs(1./60.,1./60.)
				check(g.run.breakthroughs.has("shatter") and g.run.damage_by_type.get("shard",0)>0,"shatter using the advertised pair")
			_:check(false,"missing experiment "+entry[0])
		total+=1
	check(total==12,"guide examples")

func _init():
	test_guide()
	test_reactions()
	test_charms()
	test_specialists()
	test_interceptions()
	test_defense()
	test_draft()
	print("Interaction checks ",passed," passed, ",failed," failed.")
	quit(1 if failed>0 else 0)
