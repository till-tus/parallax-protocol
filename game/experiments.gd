extends RefCounted

# Powered time is shorter than the mechanical recharge. Re-aiming a live
# instrument never resets either clock, awards research or consumes ammo
# beyond the shot that actually struck the instrument.
const C=preload("res://game/catalog.gd")
const DURATION=[2.85,3.2,3.45,1.96,4.2,3.25]
const RECORD_TIME=2.
const UP=Vector3.UP

static func announce(g,f,title:String):
	g.fx("reaction",{"p":f.p,"zone":g.run.zone(),"hot":f.hot,"index":f.index,"name":title})

static func horizontal(aim:Vector3) -> Vector3:
	var d=Vector3(aim.x,0,aim.z)
	return Vector3.FORWARD if d.length_squared()<.001 else d.normalized()

static func start(g,f,aim:Vector3):
	var zone=g.run.zone()
	var s={"pilot":g.pilot,"age":0.,"left":DURATION[zone],"lock":.4,"pulse":0.}
	g.active_rigs[f.index]=s
	var title=C.ZONES[zone].law
	match zone:
		0:align_beam(g,f,s,aim)
		1:
			title="Attract"
			s.push=false
			s.lock=.65
			s.travel=0.
			screen(f,s,aim)
		2:
			title="Steam vent" if f.hot else "Ice screen"
			s.steam=f.hot
			if f.hot:vent(g,f)
			else:screen(f,s,aim)
			thermal(g,f,s)
		3:invert(g,f,s)
		4:
			s.tape=[]
			s.playing=false
			s.cursor=0
			title="Recording"
		5:
			var other=f.index^1
			s.lock=0.
			s.exit=other
			if other<g.arena.fixtures.size():
				g.active_rigs[other]=s.duplicate()
				g.active_rigs[other].exit=f.index
				g.device_timers[other]=g.device_timers[f.index]
	announce(g,f,title)

static func adjustable(g,f) -> bool:
	var s=g.active_rigs.get(f.index)
	if s==null or s.lock>0.:return false
	match g.run.zone():
		0,1,5:return true
		3:return s.left>.32
		4:return not s.playing and not s.tape.is_empty()
	return false

static func adjust(g,f,aim:Vector3):
	var s=g.active_rigs[f.index]
	match g.run.zone():
		0:
			align_beam(g,f,s,aim)
			s.lock=.14
		1:
			s.push=not s.push
			s.lock=.65
			s.pulse=0.
			announce(g,f,"Repel" if s.push else "Attract")
		3:s.left=.30
		4:play(g,f,s)

static func tick(g,dt:float):
	var zone=g.run.zone()
	for index in g.active_rigs.keys():
		var f=g.arena.fixtures[index]
		var s=g.active_rigs[index]
		var owner=g.partner() if s.pilot==1 else g
		s.age+=dt
		s.left-=dt
		s.lock-=dt
		s.pulse-=dt
		match zone:
			0:
				if s.pulse<=0.:laser(owner,s)
			1:magnet(owner,f,s,dt)
			2:
				if s.pulse<=0.:thermal(owner,f,s)
			3:fall(owner,f,s,dt)
			4:replay(owner,f,s,dt)
		if s.left<=0.:g.active_rigs.erase(index)

static func power(g) -> float:
	return 1.+.24*g.run.sector

# A two-sided beam rotates in the horizontal plane. The display and damage
# tests use exactly the same endpoints, clipped against tall cover.
static func align_beam(g,f,s,aim:Vector3):
	var d=horizontal(aim)
	var p=f.base+UP*1.52
	s.a=p-d*g.arena.trace(p,-d)
	s.b=p+d*g.arena.trace(p,d)

static func laser(g,s):
	s.pulse+=.18
	for e in g.bots.duplicate():
		if not e.ready():continue
		var p=Geometry3D.get_closest_point_to_segment(e.center(),s.a,s.b)
		var center=e.center()
		center.y=clampf(p.y,e.pos.y,e.pos.y+e.height)
		if center.distance_squared_to(p)<pow(e.radius+.24,2.):
			g.hit(e,16.*power(g),p,false,"light")

# A one-way screen rides the far face of the rig. These screens intercept
# incoming rounds without closing a route or obstructing player movement.
static func screen(f,s,aim:Vector3):
	var d=horizontal(aim)
	s.normal=Vector3(signf(d.x),0,0) if absf(d.x)>absf(d.z) else Vector3(0,0,signf(d.z))
	var size=Vector3(f.size+.85,2.35,f.size+.85)-s.normal.abs()*(f.size+.65)
	var center=f.base+UP*1.24+s.normal*(f.size*.5+.22)
	s.rest=AABB(center-size*.5,size)
	s.screen=s.rest

static func blocked(g,b) -> bool:
	if b.friendly or g.active_rigs.is_empty() or g.run.zone() not in [1,2]:return false
	for s in g.active_rigs.values():
		if not s.has("screen") or s.get("steam",false):continue
		var p=s.screen.grow(b.radius).intersects_segment(b.previous,b.pos)
		if p!=null:
			g.fx("deflect",{"p":p})
			return true
	return false

static func magnet(g,f,s,dt:float):
	s.travel=move_toward(s.travel,1.8 if s.push else 0.,dt*6.5)
	s.screen=AABB(s.rest.position+s.normal*s.travel,s.rest.size)
	var polarity=-1. if s.push else 1.
	for e in g.bots.duplicate():
		if not e.ready() or not g.arena.clear(f.p,e.center()):continue
		var toward=f.p-e.center()
		toward.y=0.
		if toward.length_squared()>144.:continue
		if not e.boss:
			e.pos=g.arena.move(e.pos,toward.normalized()*polarity*dt*(13. if s.push else 9.),e.radius)
			if s.push:e.charge=0.
		if s.pulse<=0.:
			g.hit(e,12.*power(g),e.center(),false,"discharge")
			g.fx("chain",{"a":f.p,"b":e.center(),"electric":true})
	if s.pulse<=0.:s.pulse+=.61
	for b in g.orbs:
		if b.friendly or b.ttl<=0.:continue
		var v=f.p-b.pos
		if v.length_squared()>144. or not g.arena.clear(b.pos,f.p):continue
		if not s.push and v.length_squared()<f.r*f.r:
			b.ttl=0.
			g.fx("deflect",{"p":b.pos})
		else:
			b.vel=(b.vel+v.normalized()*polarity*dt*56.).limit_length(24.)

static func vent(g,f):
	for i in range(g.hazards.size()-1,-1,-1):
		var h=g.hazards[i]
		if h.kind=="frost" and h.p.distance_to(f.p)<12.5:
			g.fx("ice_burst",{"p":h.p,"r":h.r})
			g.hazards.remove_at(i)
	for player in g.pilots():
		if player.pos.distance_to(f.p)<12.5:player.chilled=0.
	# Both reservoirs share a circuit. Steam erupts at each frozen screen
	# as well as the hot cell, allowing a remote thermal shock.
	for index in g.active_rigs:
		var s=g.active_rigs[index]
		if s.steam:continue
		s.steam=true
		s.pilot=g.pilot
		s.pulse=0.
		s.left=minf(g.device_timers[index],2.1)
		var cold=g.arena.fixtures[index]
		g.fx("ice_burst",{"p":cold.p,"r":5.})
		thermal(g,cold,s)

static func thermal(g,f,s):
	var radius=8.6 if s.steam else 9.5
	if s.age==0.:g.fx("blast",{"p":f.p,"r":radius,"good":true,"kind":"hot" if s.steam else "cold"})
	s.pulse+=.63
	for e in g.bots.duplicate():
		if not e.ready() or f.p.distance_to(e.center())>radius or not g.arena.clear(f.p,e.center()):continue
		if s.steam:
			g.hit(e,9.*power(g),e.center(),false,"fire")
		else:
			g.hit(e,6.*power(g),e.center(),false,"ice")

static func invert(g,f,s):
	s.raised={}
	for e in g.bots.duplicate():
		if not e.ready() or f.p.distance_squared_to(e.center())>144. or not g.arena.clear(f.p,e.center()):continue
		if e.boss:
			g.hit(e,65.*power(g),e.center(),false,"gravity")
			continue
		# Two nearby cores can be fired within a few frames of one
		# another. Only the first owns the lift and the landing height.
		if g.active_rigs.values().any(func(rig):return rig.raised.has(e.uid)):continue
		e.charge=0.
		e.wind=0.
		e.burst=0
		e.vel=Vector3.ZERO
		e.stagger=s.left
		s.raised[e.uid]=e.pos

static func fall(g,f,s,dt:float):
	var rise=1.-pow(1.-clampf(s.age/.58,0.,1.),2.)
	var drop=pow(1.-clampf(s.left/.32,0.,1.),2.)
	for e in g.bots.duplicate():
		if not e.ready() or not s.raised.has(e.uid):continue
		var base=s.raised[e.uid]
		e.pos=base+UP*(rise*(1.-drop)*(8.3-base.y))
		e.stagger=maxf(dt,s.left)
		if s.left<=0.:
			g.fx("blast",{"p":base,"r":2.35,"good":true,"kind":"implosion"})
			g.hit(e,76.*power(g),e.center(),false,"gravity")
	for b in g.orbs:
		if not b.friendly and b.pos.distance_squared_to(f.p)<144.:b.vel.y+=dt*31.

# Store the cadence, weapon and aim of primary volleys. The fork follows
# the recorded target if it is still alive. The ray from the fork can hit
# cover or another foe. Playback never records itself or spends ammo.
static func record(g,id:String,damage:float):
	if g.active_rigs.is_empty() or g.run.zone()!=4:return
	var origin=g.eye()
	var distance=g.arena.trace(origin,g.dir)
	var point=origin+g.dir*distance
	var uid=-1
	for e in g.bots:
		if not e.ready():continue
		var along=g.dir.dot(e.center()-origin)
		if along<0. or along>=distance:continue
		if (origin+g.dir*along).distance_to(e.center())>maxf(e.radius,e.height*.53):continue
		distance=along
		uid=e.uid
		point=e.center()
	for index in g.active_rigs:
		var s=g.active_rigs[index]
		if s.pilot!=g.pilot or s.playing or s.tape.size()>=48:continue
		var f=g.arena.fixtures[index]
		if Geometry3D.get_closest_point_to_segment(f.p,origin,point).distance_to(f.p)<=f.r:continue
		s.tape.append({"time":s.age,"id":id,"p":point,"uid":uid,"damage":damage*.58})

static func play(g,f,s):
	s.playing=true
	s.elapsed=0.
	s.left=s.age+.14
	announce(g,f,"Playback")

static func replay(g,f,s,dt:float):
	if not s.playing:
		if s.age<RECORD_TIME:return
		play(g,f,s)
	s.elapsed+=dt
	while s.cursor<s.tape.size() and s.tape[s.cursor].time<=s.elapsed:
		var shot=s.tape[s.cursor]
		s.cursor+=1
		var point=shot.p
		for e in g.bots:
			if e.uid==shot.uid and e.ready():
				point=e.center()
				break
		var aim=f.p.direction_to(point)
		if aim.is_zero_approx():continue
		var range_left=g.arena.trace(f.p,aim)
		var target=null
		for e in g.bots:
			if not e.ready():continue
			var d=aim.dot(e.center()-f.p)
			if d<0. or d>=range_left:continue
			if (f.p+aim*d).distance_to(e.center())<=maxf(e.radius,e.height*.51):
				target=e
				range_left=d
		var p=f.p+aim*range_left
		g.fx("echo_shot",{"a":f.p,"b":p,"id":shot.id})
		if shot.id=="rocket":g.blast(p-aim*.08,3.5,shot.damage,true,"pulse")
		elif target:g.hit(target,shot.damage,p,false,"sonic")

static func portal(g,f,aim:Vector3) -> Dictionary:
	var other=g.arena.fixtures[g.active_rigs[f.index].exit]
	var target=g.target(other.p,[],37.)
	var heading=other.p.direction_to(target.center()) if target else aim
	g.fx("deflect",{"p":other.p,"tint":"ffb472"})
	return {"p":other.p,"dir":heading}

static func transit(g,b,f):
	var exit=portal(g,f,b.vel.normalized())
	b.pos=exit.p
	b.previous=exit.p
	b.rig_used=true
	b.locked=null
	if not b.friendly:
		b.pilot=g.active_rigs[f.index].pilot
		b.friendly=true
		b.kind="return"
		b.payload="return"
		b.gravity=0.
		b.damage*=2.6
		b.homing=true
		b.ttl=2.8
	b.vel=exit.dir*maxf(17.,b.vel.length())
