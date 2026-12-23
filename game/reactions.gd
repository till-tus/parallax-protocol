extends RefCounted

# A target stores its temperature, charge and vibration. A source may be
# a shot, another target, a chamber instrument, a specialist or a pendant.
# Secondary transfer damage never recursively generates itself.
const C=preload("res://game/catalog.gd")
const PRIMARY=["","fire","ice","arc","orb","bullet","return"]
const TERMINAL=["burn","wire","shard","spill","flare"]

static func note(g,id:String):
	var log=g.run.breakthroughs
	log[id]=log.get(id,0)+1

static func spread(g,e,count:int,dmg:float,reach:float,element:String,hue:int=3):
	var ignore=[e.uid]
	var origin=e.center()
	for i in count:
		var other=g.target(origin,ignore,reach)
		if other==null:return
		ignore.append(other.uid)
		g.fx("chain",{"a":origin,"b":other.center(),"electric":false,"index":(hue+i)%5})
		g.hit(other,dmg,other.center(),false,element)

static func arc(g,p:Vector3,dmg:float,count:int,initial_reach:float=22.0,ignore:Array=[]):
	var last=p
	var r=initial_reach
	var excluded=ignore.duplicate()
	for i in count:
		var other=g.target(last,excluded,r)
		if other==null:return
		excluded.append(other.uid)
		g.fx("chain",{"a":last,"b":other.center(),"electric":true})
		g.hit(other,dmg,other.center(),false,"discharge")
		r=12.8 if other.slow>0 else 7.8
		dmg*=0.86
		last=other.center()

static func chill(e,seconds:float=2.0,deep:float=0.0):
	e.slow=maxf(e.slow,seconds)
	e.freeze=maxf(e.freeze,deep)

static func ignite(e,dps:float):
	e.burn=3.0
	e.burn_dps=maxf(e.burn_dps,dps)

static func change(g,e,amount:float,elem:String) -> float:
	var run=g.run
	if elem=="burn" or elem=="wire" or elem=="spill":return amount
	if e.slow>0:
		amount*=1.0+run.rank("ice")*0.08+(0.19 if e.freeze>0 else 0.0)
	# The initial Faraday shot carries coatings. A discharge interacts with
	# the temperature already on its target, never with the magazine.
	var inherits=elem in PRIMARY or elem in ["light","ricochet","echo","ray","seeker","sonic"]
	var coating=g.coating if g.coating_left>0 and inherits else ""
	var prism_arc=elem=="arc_blade"
	if elem=="blade_ice":elem="ice"
	elif elem=="blade_fire":elem="fire"
	elif elem in ["arc_blade","discharge"]:elem="arc"
	if elem=="arc" and run.rank("aurora")>0:
		if e.burn>0:
			chill(e,2.,.7)
			note(g,"aurora")
		elif e.slow>0:
			ignite(e,22.)
			note(g,"aurora")
	if elem=="ice" or elem=="shard" or coating=="ice" or (inherits and run.rank("ice")>0):
		chill(e,2.0,1.4 if elem=="ice" or coating=="ice" else 0.0)
	if elem=="fire" or elem=="flare" or coating=="fire" or (inherits and run.rank("pepper")>0):
		ignite(e,18*run.rank("pepper")+(25 if elem in ["fire","flare"] else (20 if coating=="fire" else 0)))
	if elem=="arc":
		if not prism_arc:e.charged=3.0
		if e.slow>0 and e.arc_lock<=0:
			# One conduction burst per recovery. A sustained beam must let
			# targets act between stuns, even on a chilled target.
			e.arc_lock=.98
			amount*=1.35
			if not e.boss:e.stagger=maxf(e.stagger,0.36)
			note(g,"conduction")
	return amount

static func impact(g,e,amount:float,critical:bool,elem:String):
	if amount<=0 or elem in TERMINAL:return
	if elem=="arc_blade":
		if g.run.charm_rank("jar"):
			g.jar_dist=minf(storm_distance(g.run),g.jar_dist+2.)
		if g.target(e.center(),[e.uid],8.5):
			arc(g,e.center(),amount*.60,1,8.5,[e.uid])
		elif e.ready() and e.charged>0:
			# The current can only return through an existing charge.
			g.hit(e,amount*.60,e.center(),false,"discharge")
		e.charged=3.
		elem="arc"
	elif elem in ["blade_ice","blade_fire"]:elem="seeker"
	var run=g.run
	# A hard impact launches shards of ice. Consume the shell first.
	if elem in ["blast","sonic"] and e.freeze>0 and e.shatter_cd<=0.0:
		e.freeze=0
		e.shatter_cd=0.7
		note(g,"shatter")
		spread(g,e,3,18.0+run.sector*5,7.2,"shard")
		g.fx("shatter",{"p":e.center()})
	if e.hp>0 and elem!="blast":g.Laws.thermal_shock(g,e)
	if elem not in PRIMARY and elem not in ["ricochet","seeker","ray","echo","light"]:return
	if g.coil_dist>=16.0 and run.rank("coil")>0:
		g.coil_dist-=16.0
		note(g,"dynamo")
		# Discharge into the primary if it survived, then follow the chain.
		arc(g,e.center(),48.0*run.rank("coil"),3,10.)
	if critical and run.rank("cavity")>0:
		note(g,"refraction")
		spread(g,e,2,amount*0.58,15.0,"ray",2)
	if run.rank("link")>0 and e.charged>0:
		for other in g.bots.duplicate():
			if other==e or not other.ready() or other.charged<=0:continue
			if e.center().distance_squared_to(other.center())>144 or not g.arena.clear(e.center(),other.center()):continue
			g.fx("chain",{"a":e.center(),"b":other.center(),"electric":true})
			note(g,"live_wire")
			g.hit(other,amount*0.55,other.center(),false,"wire")
	if run.rank("resonator")>0:
		e.vibration+=amount
		e.vibration_hits+=1
		if e.vibration_hits==4:
			var energy=e.vibration*0.42
			e.vibration=0
			e.vibration_hits=0
			note(g,"resonance")
			g.blast(e.center(),4.9,energy,true,"pulse")

static func on_death(g,e,critical:bool,excess:float):
	var run=g.run
	if critical and run.rank("lens")>0:
		note(g,"fan")
		spread(g,e,3,27*run.rank("lens"),15.0,"ray",1)
	if e.burn>0 and run.rank("plasma")>0:
		note(g,"wildfire")
		spread(g,e,4,36+run.sector*7,8.0,"flare",0)
	if excess>2 and run.rank("leak")>0:
		note(g,"spill")
		spread(g,e,1,excess*(0.6+0.15*(run.rank("leak")-1)),14.0,"spill",4)
	if run.rank("fuse")>0:
		g.blast(e.center(),4.0,42*run.rank("fuse"),true,"cherry")
	if run.hero==4 and e.slow>0:
		g.clear_shots(e.center(),3.6)
		g.fx("shatter",{"p":e.center()})
		spread(g,e,2,22.+run.sector*4.,8.,"shard")

static func on_reload(g,perfect:bool):
	var r=g.run
	if perfect and not g.cleared and not g.aegis_used and r.rank("shield")>0:
		g.aegis_used=true
		g.guard=1
		note(g,"aegis")
		g.sound("shield",Vector3.ZERO,.6)
	if not g.cleared and r.rank("coolant")>0:
		var size=6.0*(2 if perfect else 1)
		g.fx("blast",{"p":g.body(),"r":size,"good":true,"kind":"cold"})
		for e in g.bots.duplicate():
			if not e.ready() or e.center().distance_to(g.body())>size or not g.arena.clear(g.eye(),e.center()):continue
			g.hit(e,21*r.rank("coolant"),e.center(),false,"ice")
	if perfect and r.hero==5:arc(g,g.eye(),51.0+g.run.sector*8.0,4)
	if r.charm_rank("glass") and perfect:
		g.slow_clock=C.hour_duration(r.charm_rank("glass"))
		signal_charm(g,"glass")
		if r.charm_rank("jar") and g.jar_dist>=1. and g.target(g.eye(),[],28.):
			var fraction=g.jar_dist/storm_distance(r)
			g.jar_dist=0.
			arc(g,g.eye(),(42.+10.*r.sector)*(1.+fraction),ceili(3.*fraction),28.)
			note(g,"pair_resonator")
	if r.charm_rank("vial"):
		g.coating="ice" if g.coating=="fire" else "fire"
		g.coating_left=4.0+(r.charm_rank("vial")-1)*2
		signal_charm(g,"vial")
		if g.cleared:return
		if r.charm_rank("jar"):
			var first=null
			var distance=14.
			for e in g.bots:
				if not e.ready() or (e.burn<=0 and e.slow<=0):continue
				var d=g.eye().distance_to(e.center())
				if d<distance and g.arena.clear(g.eye(),e.center()):
					first=e
					distance=d
			if first and g.target(first.center(),[first.uid],11.):
				arc(g,first.center(),42.+6*r.sector,1,11.,[first.uid])
				note(g,"pair_aurora")
		if perfect and r.rank("quench"):
			for e in g.bots.duplicate():
				if not e.ready() or e.center().distance_to(g.eye())>13. or not g.arena.clear(g.eye(),e.center()):continue
				if e.burn<=0 and e.slow<=0:continue
				var was_hot=e.burn>0
				g.fx("chain",{"a":g.eye(),"b":e.center(),"electric":false,"index":2 if was_hot else 0})
				g.hit(e,31.+6*r.sector,e.center(),false,"blade_ice" if was_hot else "blade_fire")
				note(g,"quench")

static func storm_distance(run) -> float:
	return 24.-5.*(run.charm_rank("jar")-1)

static func signal_charm(g,id:String):
	note(g,id)
	g.fx("charm",{"id":id,"color":C.KEEPSAKES[id].color})
	g.sound("ready",Vector3.ZERO,0.36)

static func seeker(g,p:Vector3,aim:Vector3,dmg:float,spread_x:float=0.,element:String="seeker"):
	var b=g.projectile("drone",p,aim.rotated(Vector3.UP,spread_x)*30,true,dmg,0.16)
	if b:
		b.homing=true
		b.ttl=2.5
		b.payload=element
		b.auxiliary=true
	return b

static func replay(g,count:int,strength:float):
	var start=g.eye()
	var d=g.dir
	var shooter=g.run
	for j in mini(count,g.memory.size()):
		var rec=g.memory[-1-j]
		var offset=((j+1)/2)*0.12*(1 if j%2==1 else -1)
		var b=seeker(g,start,d+Vector3.UP*(0.08+0.035*j),rec.damage*strength,offset,rec.element)
		if b:
			b.source=rec.id
			if rec.id=="rocket":b.blast=3.15

static func fired(g,id:String,base:float):
	var run=g.run
	var element={"fire":"fire","tesla":"arc","syrup":"ice"}.get(id,"echo")
	if g.coating_left>0:element=g.coating
	var d=base*C.GUNS[id].get("pellets",1)
	if run.rank("echoes")>0:
		g.memory.append({"id":id,"damage":d,"element":element})
		if g.memory.size()>10:g.memory.pop_front()
	if g.cleared:return
	if run.rank("echoes")>0 and g.gun_ticks%6==0:
		note(g,"many_worlds")
		replay(g,3,0.65)
	if (run.hero==7 and g.power_left>0) or g.parallel_left>0:
		var b=seeker(g,g.eye(),g.dir,d*0.6,0.28 if g.gun_ticks%2==0 else -0.28,element)
		if b:
			if id=="rocket":b.blast=3.5
			b.countershot=run.hero==7 and g.power_left>0

# A parallel round can erase a single incoming projectile in flight.
# Compare the two paths in relative space, so fast shots cannot skip
# through each other between steps. Keep the primary shot's damage.
static func counterfire(g,echo,index:int,dt:float):
	var point=Vector3.ZERO
	var contact=null
	var first=2.
	for j in g.orbs.size():
		var other=g.orbs[j]
		if other.friendly or other.ttl<=0:continue
		if other.pos.distance_squared_to(echo.pos)>16.:continue
		# Orbs tick in reverse order. Higher indices have already moved.
		var a=other.previous if j>index else other.pos
		var b=other.pos if j>index else other.pos+other.vel*dt
		var start=echo.previous-a
		var delta=(echo.pos-b)-start
		var t=clampf(-start.dot(delta)/maxf(0.00001,delta.length_squared()),0.,1.)
		var reach=other.radius+echo.radius+.36
		if t>=first or (start+delta*t).length_squared()>reach*reach:continue
		var position=echo.previous.lerp(echo.pos,t)
		if not g.arena.clear(other.pos,position):continue
		point=position
		first=t
		contact=other
	if contact:
		contact.ttl=0.
		contact.blast=0.
		echo.countershot=false
		g.fx("deflect",{"p":point,"tint":"ffd078","counter":true})

static func connected(g,id:String):
	var r=g.run
	r.hits+=1
	if r.gun()==id and g.rng.randf()<r.rank("magnet")*0.2:
		r.weapons[r.slot].ammo=mini(r.capacity(),r.ammo()+1)
	var level=r.charm_rank("moth")
	if level>0:
		# Store a fraction of a charge so weapon swaps keep the work done.
		@warning_ignore("integer_division")
		g.charge_hits+=C.PRISM_CHARGE/C.PRISM_HITS[id]
		if g.charge_hits>=C.PRISM_CHARGE:
			g.charge_hits-=C.PRISM_CHARGE
			signal_charm(g,"moth")
			var charged=r.charm_rank("jar")>0
			var thermal=r.charm_rank("vial")>0 and g.coating_left>0.
			var counter=r.charm_rank("glass")>0 and g.slow_clock>0.
			if charged:note(g,"pair_link")
			if thermal:note(g,"pair_cavity")
			if counter:note(g,"pair_echoes")
			for i in 1+level:
				var payload="arc_blade" if charged else "seeker"
				if thermal:payload="blade_ice" if i%2 else "blade_fire"
				var blade=seeker(g,g.eye(),g.dir+Vector3.UP*.12,24+g.run.sector*5,(i-level*.5)*.31,payload)
				if blade:blade.countershot=counter

# Gravity wells consume hostile shots one at a time. Their stored charge
# belongs to that well and survives a save in the middle of a volley.
static func absorbed(g):
	var r=g.run
	if r.charm_rank("micro") and r.charm_rank("jar"):
		g.jar_dist=minf(storm_distance(r),g.jar_dist+4.)
		note(g,"pair_anchor")

static func collapse(g,h):
	var r=g.run
	if not r.charm_rank("micro"):return
	if r.charm_rank("vial") and g.coating_left>0:
		var changed=false
		for e in g.bots.duplicate():
			if not e.ready() or h.p.distance_squared_to(e.center())>28.09 or not g.arena.clear(h.p,e.center()):continue
			if g.coating=="fire":ignite(e,20.)
			else:chill(e,2.,1.4)
			g.Laws.thermal_shock(g,e)
			changed=true
		if changed:note(g,"pair_plasma")
	if not h.charge:return
	var amount=2 if r.charm_rank("moth") else (mini(6,h.charge) if r.rank("release") else 0)
	if amount==0:return
	var enemy=g.target(h.p,[],24.)
	if not enemy:return
	var aim=h.p.direction_to(enemy.center())
	if aim.length_squared()<.01:aim=g.dir
	for i in amount:
		seeker(g,h.p,aim,30.+7*r.sector,(i-(amount-1)*.5)*.24)
	note(g,"pair_leak" if r.charm_rank("moth") else "release")

static func surge(g,p:Vector3,r:float,hits:float):
	g.fx("blast",{"p":p,"r":r,"kind":"pulse","good":true})
	for e in g.bots.duplicate():
		if not e.ready() or e.center().distance_to(p)>r or not g.arena.clear(p,e.center()):continue
		if not e.boss:e.stagger=maxf(0.63,e.stagger)
		g.hit(e,hits,e.center(),false,"sonic")

static func on_dash(g):
	if g.cleared:return
	var r=g.run
	var gravity=r.charm_rank("micro")
	if gravity and g.charm_cd<=0.0:
		g.Laws.well(g,g.body(),2.0,false,6.8+gravity)
		g.charm_cd=4.4-0.7*(gravity-1)
		signal_charm(g,"micro")
	if r.hero==6:dash_wave(g)

static func dash_wave(g):
	var p=g.body()
	surge(g,p,5.3,29.+6.*g.run.sector)
	for b in g.orbs:
		if b.friendly or b.ttl<=0 or b.pos.distance_squared_to(p)>5.3*5.3:continue
		var away=p.direction_to(b.pos)
		if b.vel.dot(away)>=0 or not g.arena.clear(p,b.pos):continue
		# Break the orbit before redirecting it. Only Phase return can
		# actually turn a hostile shot into a damaging friendly projectile.
		if b.kind=="satellite":b.delay=0.
		b.vel=away*maxf(11.,b.vel.length())
		g.fx("deflect",{"p":b.pos,"tint":"f896fb","push":true})

static func on_landing(g,speed:float):
	if g.run.rank("pulse")==0 or g.cleared or speed<7.4 or g.landed_blast>0:return
	var force=clampf((speed-4.0)/13.0,0.0,1.0)
	var reach=4.0+force*5.0
	surge(g,g.body(),reach,force*90*g.run.rank("pulse"))
	for b in g.orbs:
		if b.friendly or b.ttl<=0 or b.pos.distance_to(g.body())>reach:continue
		b.vel=g.body().direction_to(b.pos)*maxf(11.0,b.vel.length())
	g.landed_blast=0.32

static func tick(g,dt:float,travel:float):
	var r=g.run
	g.charm_cd=maxf(0,g.charm_cd-dt)
	if g.slow_clock>0. and g.coating_left>0. and r.charm_rank("glass") and r.charm_rank("vial"):
		if not r.breakthroughs.has("pair_quench"):note(g,"pair_quench")
	else:g.coating_left=maxf(0,g.coating_left-dt)
	g.slow_clock=maxf(0,g.slow_clock-dt)
	g.parallel_left=maxf(0,g.parallel_left-dt)
	g.turret_cd=maxf(0,g.turret_cd-dt)
	if g.cleared:return
	if r.rank("coil")>0:g.coil_dist=minf(16.,g.coil_dist+travel)
	if r.charm_rank("jar"):
		var distance=storm_distance(r)
		g.jar_dist=minf(distance,g.jar_dist+travel)
		if g.jar_dist>=distance and g.target(g.eye(),[],28):
			g.jar_dist=0
			arc(g,g.eye(),49.+11.*r.sector,4,28.)
			signal_charm(g,"jar")
	if r.hero==5 and g.power_left>0 and g.turret_cd<=0:
		var target=g.target(g.turret_pos,[],26.)
		if target:
			g.turret_cd=0.49
			arc(g,g.turret_pos,27.+r.sector*5.,2,26.)
			g.fx("turret",{"p":g.turret_pos})
			g.sound("shot4",g.turret_pos,0.42,true)

# Called on a swept enemy path before collision, including high-speed shots.
static func intercept(g,b,distance:float) -> bool:
	var run=g.run
	# Account for shots from outside the initial cold snap. Ground fields
	# and contact damage still pass through the cloud.
	if run.hero==4 and g.power_left>0 and distance<2.35 and g.arena.clear(g.body(),b.pos):
		g.fx("deflect",{"p":b.pos,"tint":"a4efff","frost":true})
		return true
	return false
