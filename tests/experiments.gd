extends SceneTree

const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var failures=0
var checks=0

func check(cond,label):
	checks+=1
	if cond:return
	failures+=1
	if failures<18:printerr("FAIL ",label)

func lab(zone:int,fixture_only:bool=true):
	var r=Run.new()
	r.start(513689,0,0,false)
	r.itinerary[0]=zone
	r.enter_sector(0)
	r.cell().layout=1
	r.refresh()
	var g=Sim.new(r)
	g.begin()
	g.wave_wait=60.
	g.invuln=300.
	if fixture_only:
		g.arena.blocks.clear()
		g.arena.styles.clear()
		g.arena.fixtures.clear()
		g.arena.device(Vector2(-5.,0.),3.6,.88,false)
		g.arena.device(Vector2(5.,0.),3.6,.88,true)
		g.arena.build_nav()
		g.pos=Vector3(-5.,0.,10.)
		g.dir=g.eye().direction_to(g.arena.fixtures[0].p)
	return g

func foe(g,p):
	var e=g.spawn("dart",p)
	e.hp=1000.
	e.max_hp=1000.
	e.spawn=0.
	e.cd=90.
	return e

func advance(g,n):
	for i in n:g.Laws.tick(g,1./60.)

func strike(g,i:int=0):
	var f=g.arena.fixtures[i]
	g.dir=g.eye().direction_to(f.p)
	g.Weapons.hitscan(g,"popper",g.dir,10.,0,0)

func optics():
	var g=lab(0)
	var f=g.arena.fixtures[0]
	var a=foe(g,f.base-Z*5.)
	var b=foe(g,f.base+X*4.)
	var hidden=foe(g,f.base-Z*11.)
	g.arena.cover(-5,-8,3,1,3)
	strike(g)
	advance(g,32)
	check(a.hp<970 and b.hp==1000 and hidden.hp==1000,"two-sided continuous laser stops at cover")
	var hp=a.hp
	g.pos=f.base-X*7.
	strike(g)
	advance(g,33)
	check(a.hp==hp and b.hp<1000,"rotate the beam")
	check(g.run.apparatus==1 and g.run.experiments.size()==1,"re-aim awards no extra progress")
	var timer=g.device_timers[0]
	advance(g,118)
	check(g.active_rigs.is_empty() and g.device_timers[0]>0. and timer<4.,"beam ends before cooldown")
	advance(g,120)
	strike(g)
	check(g.run.apparatus==2 and g.run.experiments.size()==1,"second cycle in the same room")
	g.clear_room()
	check(g.active_rigs.is_empty(),"power off at clear")

func coils():
	var g=lab(1)
	var f=g.arena.fixtures[0]
	var e=foe(g,f.base+X*10.)
	var h=g.projectile("ball",f.p-Z*6.,Vector3.ZERO,false,1.,.18)
	strike(g)
	advance(g,45)
	check(e.pos.x<f.base.x+4. and h.vel.z>0.,"pull bodies and shots")
	var prev=e.pos
	var old=g.active_rigs[0].screen
	h.vel=Vector3.ZERO
	strike(g)
	advance(g,20)
	check(e.pos.x>prev.x+2. and h.vel.z<0.,"reverse polarity")
	check(g.active_rigs[0].screen.get_center().distance_to(old.get_center())>1.7,"shield travels")
	check(g.run.apparatus==1 and g.device_timers[0]<5.,"toggle cannot restart the clock")

func cells():
	var g=lab(2)
	g.pos.z=6.
	var f=g.arena.fixtures[0]
	var e=foe(g,f.base-Z*6.)
	g.chilled=2.
	g.Signs.cold(g,e,f.base,3.,.6)
	strike(g)
	check(e.slow>0. and e.burn==0.,"freeze")
	var p=g.active_rigs[0].screen.get_center()
	var b=g.projectile("ball",p-Z*.43,Z*12.,false,1.,.15)
	g.tick_orbs(.05,.05)
	check(b not in g.orbs,"ice catches incoming fire")
	b=g.projectile("ball",p-Z*.43,Z*12.,true,1.,.15)
	g.tick_orbs(.05,.05)
	check(b in g.orbs,"one-way cover")
	var hp=e.hp
	g.Laws.trigger(g,g.arena.fixtures[1])
	check(g.hazards.is_empty() and g.chilled==0.,"thaw floor and pilot")
	check(e.burn>0. and e.hp<hp and g.run.breakthroughs.has("thermal_shock"),"melt into steam")
	b=g.projectile("ball",p-Z*.43,Z*12.,false,1.,.15)
	g.tick_orbs(.05,.05)
	check(b in g.orbs,"steam no longer blocks shots")

func gravity():
	var g=lab(3)
	var e=foe(g,Vector3.ZERO)
	var boss=g.spawn("atlas",Vector3(0,0,6))
	boss.spawn=0.
	var old=boss.pos
	var h=g.projectile("ball",Y*2.,X*6.,false,1.,.15)
	strike(g)
	advance(g,3)
	g.Laws.trigger(g,g.arena.fixtures[1])
	advance(g,41)
	check(e.pos.y>7. and e.stagger>0. and h.vel.y>10.,"lift and suspend")
	check(boss.pos==old and boss.hp<boss.max_hp,"guardian remains grounded")
	strike(g)
	advance(g,23)
	check(e.pos.y==0. and e.hp<1000. and not g.active_rigs.has(0),"early slam")
	advance(g,90)
	check(e.pos.y==0. and e.hp==924.,"second core cannot duplicate a lift")

func sound_lab():
	var g=lab(4)
	var e=foe(g,Vector3(1.,0.,-5.))
	strike(g)
	for j in 2:
		advance(g,15)
		g.dir=g.eye().direction_to(e.center())
		g.Weapons.fire(g,g.C.GUNS.popper)
	var hp=e.hp
	var ammo=g.run.ammo()
	check(g.active_rigs[0].tape.size()==2,"record one event per primary volley")
	advance(g,11)
	strike(g)
	advance(g,10)
	check(e.hp==hp,"keep recorded delay")
	advance(g,8)
	check(e.hp<hp,"play first shot")
	hp=e.hp
	advance(g,14)
	check(e.hp<hp and g.run.ammo()==ammo and g.run.shots==2,"replay without a second ammo charge")
	check(g.run.damage_by_type.get("sonic",0.)>0.,"sonic damage")
	advance(g,230)
	check(g.active_rigs.is_empty(),"no recursive recordings")

func portals():
	var g=lab(5)
	var f=g.arena.fixtures[0]
	var exit=g.arena.fixtures[1]
	var near=foe(g,f.base-Z*5.)
	var far=foe(g,exit.base-Z*5.)
	var blocked=foe(g,f.base+Z*7.)
	strike(g)
	check(blocked.hp<1000. and g.active_rigs.is_empty(),"target in front intercepts")
	blocked.hp=0.
	strike(g)
	check(near.hp==1000. and far.hp<1000.,"shot emerges from twin only")
	check(g.device_timers[0]==g.device_timers[1] and g.run.apparatus==1,"one paired cooldown")
	var b=g.projectile("ball",f.p+Z*2.,-Z*12.,false,10.,.15)
	g.tick_orbs(.06,.06)
	check(b.friendly and b.pos==exit.p and b.previous==b.pos,"return through other end without sweeping between")
	var before=far.hp
	for i in 36:g.tick_orbs(.016,.016)
	check(far.hp<before and near.hp==1000.,"returned projectile strikes")
	g.pos=exit.base+Z*8.
	strike(g,1)
	check(near.hp<1000. and g.run.apparatus==1,"reverse link")
	advance(g,220)
	check(g.active_rigs.is_empty(),"pair closes")

func weapons():
	for zone in 6:
		for id in Sim.C.GUNS:
			var g=lab(zone)
			g.run.weapons.clear()
			g.run._install_gun(id)
			g.Weapons.fire(g,g.C.GUNS[id])
			for j in 37:g.tick_orbs(.016,.016)
			check(g.active_rigs.has(0) and g.run.apparatus==1,"activation %s with %s"%[zone,id])
			if zone==5 and id in ["disc","rocket","swarm"]:
				check(g.orbs.size()==1 and g.orbs[0].rig_used and g.orbs[0].pos.x>0.,"physical transit "+id)

func resume():
	for zone in 6:
		var g=lab(zone,false)
		var f=g.arena.fixtures[0]
		var e=foe(g,f.base+Z*4.)
		g.Laws.trigger(g,f)
		advance(g,30)
		if zone==4:
			g.dir=g.eye().direction_to(e.center())
			g.Weapons.fire(g,g.C.GUNS.popper)
		var store=Profile.new()
		store.memory_only=true
		store.save_room(g,.0,.0,"play",{})
		store.saved=bytes_to_var(var_to_bytes(store.saved))
		var copy=store.restore()
		check(copy!=null and copy.active_rigs==g.active_rigs,"live rig checkpoint "+str(zone))
		if not copy:continue
		for j in 400:
			for sim in [g,copy]:
				sim.step(1./60.,Vector2.ZERO,sim.dir,0)
			if j%10==0:
				check(g.active_rigs==copy.active_rigs and g.device_timers==copy.device_timers,"restored timers "+str(zone))
				check(g.bots[0].pos==copy.bots[0].pos and g.bots[0].hp==copy.bots[0].hp,"restored enemy "+str(zone))
		check(g.active_rigs.is_empty() and copy.active_rigs.is_empty(),"expires after resume "+str(zone))

func coop():
	for zone in 6:
		var g=lab(zone)
		var guest=lab(zone)
		g.pair_with(guest)
		var e=foe(g,Vector3(-5.,0.,-5.))
		strike(guest)
		check(g.active_rigs.has(0) and g.active_rigs[0].pilot==1,"shared rig "+str(zone))
		check(g.device_timers[0]==guest.device_timers[0] and g.run.apparatus==0 and guest.run.apparatus==1,"guest owns activation")
		advance(g,34)
		check(is_equal_approx(g.active_rigs[0].age,34./60.),"one clock")
		if zone==4:
			guest.dir=guest.eye().direction_to(e.center())
			guest.Weapons.fire(guest,guest.C.GUNS.popper)
			check(g.active_rigs[0].tape.size()==1,"guest recording")
		advance(g,400)
		check(guest.active_rigs.is_empty(),"shared expiry")
		if zone in [0,1,2,3]:check(guest.run.damage>0 and g.run.damage==0,"guest damage credit "+str(zone))

func _init():
	optics()
	coils()
	cells()
	gravity()
	sound_lab()
	portals()
	weapons()
	resume()
	coop()
	print("Experiments ",checks-failures,"/",checks," checks, all disciplines, weapons, live checkpoints and both pilots")
	quit(1 if failures else 0)
