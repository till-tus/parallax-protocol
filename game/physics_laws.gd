extends RefCounted

# Scientific apparatus is both scenery and a weapon. Input is a real
# segment of a shot, clipped against scenery and entities before testing.
const C=preload("res://game/catalog.gd")
const Orb=preload("res://game/orb.gd")
const Experiments=preload("res://game/experiments.gd")
const PERIODS=[4.8,5.6,4.0,6.0,5.2,6.2]

static func intersect(g,a:Vector3,b:Vector3):
	var best=null
	var distance=INF
	for f in g.arena.fixtures:
		if g.device_timers[f.index]>0 and not Experiments.adjustable(g,f):continue
		var point=Geometry3D.get_closest_point_to_segment(f.p,a,b)
		if f.p.distance_squared_to(point)>f.r*f.r:continue
		var t=a.distance_squared_to(point)
		if t<distance:
			distance=t
			best=f
	return best

static func trigger(g,f,aim:Vector3=Vector3.ZERO):
	if g.cleared or not g.started:return
	if aim.is_zero_approx():aim=g.dir
	if g.device_timers[f.index]>0:
		if Experiments.adjustable(g,f):Experiments.adjust(g,f,aim)
		return
	var zone=g.run.zone()
	g.device_timers[f.index]=PERIODS[zone]
	if g.run.endless:g.Continuum.interrupt(g)
	var origin=f.p
	var scale=1+g.run.sector*0.24
	g.sound("power",origin,0.84,true)
	g.run.reactions+=1
	g.run.apparatus+=1
	g.run.discover("experiment_"+str(zone))
	if g.run.stage_seed() not in g.run.experiments:g.run.experiments.append(g.run.stage_seed())
	if g.arena.new_rigs:
		Experiments.start(g,f,aim)
		return
	# Pre-1.4 sectors keep their original instruments, including single
	# singularities without a partner and any gravity wells in flight.
	var evt={"p":origin,"zone":zone,"hot":f.hot,"index":f.index,"name":C.LEGACY_LAWS[zone][0]}
	if zone==2:evt.name="Ignition" if f.hot else "Quench"
	g.fx("reaction",evt)
	var ignore=[]
	match zone:
		0,1:
			var last=origin
			for i in (4 if zone==0 else 6):
				var other=g.target(last,ignore,34.0 if zone==0 else (18.0 if i==0 else 11.0))
				if other==null:break
				ignore.append(other.uid)
				g.fx("chain",{"a":last,"b":other.center(),"electric":zone==1,"prism":zone==0,"index":i})
				g.hit(other,(48 if zone==0 else 54)*scale,other.center(),false,"light" if zone==0 else "discharge")
				if zone==1:last=other.center()
		2:
			if f.hot:
				for i in range(g.hazards.size()-1,-1,-1):
					var h=g.hazards[i]
					if h.kind=="frost" and h.p.distance_to(origin)<12.5:
						g.fx("ice_burst",{"p":h.p,"r":h.r})
						g.hazards.remove_at(i)
				for player in g.pilots():
					if player.pos.distance_to(origin)<12.5:player.chilled=0
			g.fx("blast",{"p":origin,"r":12.5,"good":true,"kind":"hot" if f.hot else "cold"})
			for e in g.bots.duplicate():
				if e.ready() and e.center().distance_to(origin)<12.5:
					g.hit(e,26*scale,e.center(),false,"fire" if f.hot else "ice")
		3,5:
			well(g,origin,3.2,zone==5,11.0)
		4:
			g.fx("blast",{"p":origin,"r":14.0,"good":true,"kind":"pulse"})
			for e in g.bots.duplicate():
				if not e.ready() or e.center().distance_to(origin)>14:continue
				if not e.boss:
					e.stagger=1.85
					e.wind=0
					e.charge=0
					e.burst=0
				g.hit(e,52*scale,e.center(),false,"sonic")
			g.clear_shots(origin,14)

static func well(g,p:Vector3,duration:float,collapse:bool,r:float):
	g.fields.append({"pilot":g.pilot,"id":g.next_id,"p":p,"r":r,"time":duration,"duration":duration,"tick":0.0,"charge":0,"collapse":collapse})
	g.next_id+=1

static func well_target(g) -> Vector3:
	var d=minf(13.5,maxf(0.5,g.arena.trace(g.eye(),g.dir)-0.6))
	var p=g.eye()+g.dir*d
	var t=g.target(p,[],5.5)
	if t and g.arena.clear(g.eye(),t.center()):p=t.center()
	p.y=clampf(p.y,1.3,4.0)
	return p

static func reset_instruments(g,dt:float):
	for i in g.device_timers.size():
		g.device_timers[i]=maxf(0,g.device_timers[i]-dt)

static func tick(g,dt:float):
	reset_instruments(g,dt)
	if not g.active_rigs.is_empty():Experiments.tick(g,dt)
	for i in range(g.fields.size()-1,-1,-1):
		var h=g.fields[i]
		var owner=g.partner() if h.get("pilot",0)==1 else g
		tick_field(owner,h,i,dt)

static func tick_field(g,h,i:int,dt:float):
	if g.slow_clock>0 and g.run.charm_rank("micro") and g.run.charm_rank("glass"):
		if not g.run.breakthroughs.has("pair_release"):g.Reactions.note(g,"pair_release")
	else:h.time-=dt
	h.tick-=dt
	for e in g.bots.duplicate():
		if not e.ready():continue
		var to=h.p-e.center()
		if to.length()>h.r or not g.arena.clear(h.p,e.center()):continue
		to.y=0
		if not e.boss and e.charge<=0:
			e.pos=g.arena.move(e.pos,to.limit_length(1)*dt*minf(13,2.1+to.length()*1.8),e.radius)
		if h.tick<=0:
			var stored=mini(6,h.charge)*2 if g.run.charm_rank("micro") else 0
			g.hit(e,7+2*g.run.sector+stored,e.center(),false,"gravity")
	if h.tick<=0:h.tick+=0.33
	for b in g.orbs:
		if b.friendly or b.ttl<=0:continue
		var r=h.p-b.pos
		if r.length_squared()>h.r*h.r:continue
		b.vel+=r.normalized()*dt*45
		var trap=2.28+.21*g.run.charm_rank("micro")
		if r.length_squared()<trap*trap:
			b.ttl=0
			h.charge+=1
			g.Reactions.absorbed(g)
	if h.time<=0:
		g.Reactions.collapse(g,h)
		g.blast(h.p,7.8 if h.collapse else 5.3,(86+g.run.sector*17 if h.collapse else 40)+mini(h.charge*7,180),true,"implosion")
		g.fields.remove_at(i)

static func bend(g,b:Orb,dt:float):
	for f in g.arena.fixtures:
		var v:Vector3=f.p-b.pos
		v.y=0
		var d2=v.length_squared()
		if d2<144.0 and d2>0.5:
			var strength=clampf(84.0/v.length(),2.0,23.0)
			b.vel=(b.vel+v.normalized()*strength*dt).normalized()*b.vel.length()

static func thermal_shock(g,e):
	if e.burn<=0 or e.slow<=0 or e.burst_lock>0:return
	e.burst_lock=2.0
	g.run.reactions+=1
	g.fx("reaction",{"p":e.center(),"name":"Thermal shock","zone":2,"index":-1,"hot":false})
	g.Reactions.note(g,"thermal_shock")
	g.blast(e.center(),3.6,(26+minf(22,e.burn_dps*0.30))*(1+0.15*g.run.sector),true,"freeze")
