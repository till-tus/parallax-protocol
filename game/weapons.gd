extends RefCounted

const C = preload("res://game/catalog.gd")

static func update(g,dt:float,buttons:int):
	var run = g.run
	var gun = C.GUNS[run.gun()]
	g.ammo_free=maxf(0,g.ammo_free-dt)
	if g.slow_clock<=0:g.perfect_buff=maxf(0,g.perfect_buff-dt)
	g.swap_left=maxf(g.swap_left-dt,0)
	g.fire_cd=maxf(-dt,g.fire_cd-dt)
	# A brief press just before the catch closes should still fire once.
	# Releasing sustained automatic fire never queues an extra round.
	g.trigger_buffer=.091+(.056 if g.reload_left>0 else 0.) if buttons&g.TRIGGER else maxf(0.,g.trigger_buffer-dt)
	g.reload_buffer=.104 if buttons&g.RELOAD and g.reload_left<=0. else maxf(0.,g.reload_buffer-dt)
	if buttons&g.SWAP and g.swap_left<=0.0 and run.weapons.size()>1:
		run.switch()
		g.burst=0
		g.spin=0
		g.reload_left=0
		g.trigger_buffer=0.
		g.reload_buffer=0.
		g.swap_left=0.263/(1.0+0.30*run.rank("bell"))
		g.fire_cd=g.swap_left
		g.sound("switch")
		g.fx("switch")
		return
	if g.swap_left>0:
		return
	if g.reload_left>0:
		g.reload_buffer=0.
		var success=false
		g.reload_left-=dt
		if buttons&g.RELOAD and not g.missed_reload:
			if g.ready_to_reload():
				g.reload_left=0
				success=true
				g.perfect_buff=2.2
				g.ammo_free=1.5*run.rank("donut")
				run.perfects+=1
				g.sound("crit",Vector3.ZERO,0.72)
				g.fx("perfect")
			else:
				g.missed_reload=true
				g.sound("click",Vector3.ZERO,0.55)
		if g.reload_left<=0:
			run.weapons[run.slot].ammo=run.capacity()
			g.sound("reload",Vector3.ZERO,0.84)
			g.fx("loaded")
			g.Reactions.on_reload(g,success)
			g.fire_cd=0.056
		g.spin=maxf(0,g.spin-dt*1.85)
		return
	if (g.reload_buffer>0 and run.ammo()<run.capacity()) or (run.ammo()<=0 and g.fire_cd<0.08):
		g.reload_buffer=0.
		reload_gun(g)
		return
	g.reload_buffer=0.
	var firing=bool(buttons&g.FIRE) or g.burst>0 or g.trigger_buffer>0.
	var rate=run.cycle_rate()
	if run.gun()=="spinner":
		g.spin=clampf(g.spin+(dt*1.36*rate if firing else -dt*1.8),0,1)
	if firing and g.fire_cd<=0.0 and run.ammo()>0:
		var wait=1.0/(gun.rate*rate)
		if run.gun()=="spinner":
			wait/=0.42+0.7*g.spin
		elif run.gun()=="fire":
			if g.burst==0:
				g.burst=3
			g.burst-=1
			wait=(0.061 if g.burst>0 else 0.211)/rate
		g.trigger_buffer=0.
		g.fire_cd+=wait
		fire(g,gun)

static func reload_gun(g):
	g.burst=0
	g.reload_length=g.run.reload_time()
	g.reload_left=g.reload_length
	g.missed_reload=false
	g.sound("eject",Vector3.ZERO,0.81)
	g.fx("reload")

static func fire(g,gun):
	var run=g.run
	var id=run.gun()
	run.shots+=1
	g.gun_ticks+=1
	if g.ammo_free<=0:
		run.weapons[run.slot].ammo-=1
	g.fx("fire",{"id":id,"kick":gun.kick})
	g.sound("shot"+str(gun.sound),Vector3.ZERO,0.85 if gun.rate>8 else 1.0)
	var base=gun.dmg*multiplier(g)
	var pellets=gun.get("pellets",1)
	g.Laws.Experiments.record(g,id,base*pellets)
	var extras=run.rank("twin") if g.gun_ticks%3==0 else 0
	g.Reactions.fired(g,id,base)
	var rng=g.rng
	g.last_shot_hit=false
	for j in 1+extras:
		var scale=1.0 if j==0 else 0.60
		var right=g.dir.cross(Vector3.UP).normalized()
		var up=right.cross(g.dir)
		for p in pellets:
			var angle=rng.randf()*TAU if pellets==1 else p*2.39996+rng.randf()*0.32
			var radius=sqrt(rng.randf())*gun.spread if pellets==1 else sqrt(p/float(pellets))*gun.spread*1.26
			if g.focussed:radius*=.824 if pellets>1 else .462
			var aim=(g.dir + right*(cos(angle)*radius + 0.012*j) + up*sin(angle)*radius).normalized()
			if id in ["disc","rocket","swarm"]:
				launch(g,id,aim,base*scale,j>0)
			else:
				hitscan(g,id,aim,base*scale,p,j)
		g.total_volleys+=1
		if g.total_volleys%9==0 and run.rank("missile")>0:
			# The warhead stores part of the weapon's discharge. A slower,
			# more energetic volley makes a correspondingly larger detonation.
			var stored=(30.+.8*gun.dmg*pellets)*run.rank("missile")*multiplier(g)
			var b=g.projectile("rocket",g.eye(),g.dir.rotated(Vector3.UP,j*0.21)*24,true,stored,0.17)
			if b:
				b.homing=true
				b.blast=3.35
	if g.last_shot_hit:g.Reactions.connected(g,id)

static func multiplier(g) -> float:
	var r=g.run
	var mult=1.0+0.05*r.tech("power")+0.18*r.rank("star")+0.1*r.rank("ghost")+.05*r.rank("steady")
	if not g.grounded:
		mult+=0.24*r.rank("wing")+(0.25 if r.hero==1 else 0.0)
	if g.perfect_buff>0:
		mult+=0.15*(1+r.rank("donut"))
	mult+=0.07*r.rank("crown")*g.streak
	return mult

static func impact_multiplier(g,e) -> float:
	var mult=1.0
	if e.center().distance_squared_to(g.eye())<49:
		mult+=0.42*g.run.rank("tooth")
	if e.hp < e.max_hp*0.35:
		mult+=0.5*g.run.rank("egg")
	return mult

static func launch(g,id:String,aim:Vector3,dmg:float,copy:bool=false):
	var speed=32.0 if id=="disc" else (28.0 if id=="rocket" else 24.0)
	var radius=0.36 if id=="disc" else (0.18 if id=="rocket" else 0.105)
	var orb=g.projectile(id,g.eye(),aim*speed,true,dmg,radius)
	if orb:
		orb.volley=g.gun_ticks
		orb.copy=copy
		orb.anchor=g.run.ammo()==0 and g.run.rank("anchor")>0
		orb.source=id
		orb.power=g.run.rank("ghost")
		if id=="rocket":
			orb.blast=4.15
		elif id=="swarm":
			orb.homing=true
			var score=0.44
			for e in g.bots:
				if not e.ready():
					continue
				var dot=aim.dot(g.eye().direction_to(e.center()))
				if dot>score and g.arena.clear(g.eye(),e.center()):
					score=dot
					orb.locked=e
		elif id=="disc":
			orb.ttl=2.05

static func hitscan(g,id:String,aim:Vector3,damage:float,p:int,copy:int,exit:Dictionary={}):
	var start=g.eye() if exit.is_empty() else exit.p
	var t=g.arena.trace(start,aim)
	var device=null
	var primary=p==0 and copy==0
	var portals=g.arena.new_rigs and g.run.zone()==5
	if exit.is_empty() and not g.cleared and g.arena.new_rigs and (primary or portals):
		device=g.Laws.intersect(g,start,start+aim*t)
		if device:
			# Limit the original ray at the near surface. A shot redirected
			# through a core cannot also hit the enemy standing behind it.
			var v=device.p-start
			var distance=aim.dot(v)
			var chord=sqrt(maxf(0.,device.r*device.r-v.length_squared()+distance*distance))
			t=clampf(distance-chord,0.,t)
	var hits=[]
	for e in g.bots:
		if not e.ready():
			continue
		var center=e.center()
		var dist=aim.dot(center-start)
		if dist < -e.radius or dist>t+e.radius:
			continue
		var nearest=start+aim*maxf(0,dist)
		var dy=clampf(nearest.y-center.y,-e.height*0.21,e.height*0.21)
		var target=center+Vector3.UP*dy
		var d=clampf(aim.dot(target-start),0,t)
		var perp=(target-start-aim*d).length_squared()
		var r=e.radius*0.98+0.035
		if perp>r*r:
			continue
		var entry=maxf(0,d-sqrt(r*r-perp))
		if entry>=t or (dist>t and not g.arena.clear(start,center)):
			continue
		var weak_dist=clampf(aim.dot(e.weak()-start),0,t)
		var critical=(start+aim*weak_dist).distance_squared_to(e.weak()) < pow(e.radius*(0.62 if e.boss else 0.51),2)
		hits.append([entry,e,critical])
	if hits.size()>1:
		hits.sort_custom(func(a,b):return a[0]<b[0])
	var max_hits=10 if id=="rail" else (1+g.run.rank("ghost"))
	var element="fire" if id=="fire" else ("ice" if id=="syrup" else ("arc" if id=="tesla" else ""))
	var end=start+aim*t
	var hit_ids=[]
	var last_round=id=="snub" and g.run.ammo()==0
	var anchor=g.run.ammo()==0 and g.run.rank("anchor")>0 and p==0 and copy==0
	for collision in hits:
		if max_hits<=0:
			break
		var point=start+aim*collision[0]
		var bot=collision[1]
		if bot.dead():
			continue
		g.last_shot_hit=true
		var dmg=damage*impact_multiplier(g,bot)
		var crit=collision[2]
		if crit:
			dmg*=2.0 if id in ["rail","snub"] else 1.38
		if g.run.rank("clover")>0 and g.rng.randf()<g.run.rank("clover")*0.14:
			dmg*=2.0
			crit=true
		g.hit(bot,dmg,point,crit,element)
		max_hits-=1
		hit_ids.append(bot.uid)
		if max_hits==0 or last_round or anchor:
			end=point
		if p==0 and copy==0:
			chain(g,bot,damage*(4.0 if id=="scatter" else 1.0),id)
		if last_round:
			break
		damage*=0.86
	if not g.arena.new_rigs and primary and not g.cleared:
		device=g.Laws.intersect(g,start,end)
	elif max_hits<=0 or (not hit_ids.is_empty() and (last_round or anchor)):
		device=null
	if device:
		g.Laws.trigger(g,device,aim)
		end=device.p
		if portals and g.active_rigs.has(device.index):
			var linked=g.Laws.Experiments.portal(g,device,aim)
			g.fx("tracer",{"p":end,"id":id,"copy":copy,"pellet":p})
			hitscan(g,id,linked.dir,damage,p,copy,linked)
			return
	if anchor:g.place_anchor(g.gun_ticks,end-aim*0.19)
	if last_round:
		g.blast(end-aim*0.08,3.8,66*multiplier(g),true,"firework")
	if not exit.is_empty():
		g.fx("echo_shot",{"a":start,"b":end,"id":id})
	elif copy==0 or p==0:
		g.fx("tracer",{"p":end,"id":id,"copy":copy,"pellet":p})
	if hit_ids.is_empty() and p<2:
		g.fx("splatter",{"p":end,"good":true})

static func chain(g,first,damage:float,id:String):
	var jumps=(3 if id=="tesla" else 0)+g.run.rank("bolt")
	var skips=(2 if id=="bounce" else 0)+g.run.rank("ball")
	if jumps+skips==0:
		return
	if jumps>0:first.charged=3.0
	var from=first
	var ignore=[first.uid]
	for i in jumps+skips:
		var electric=i<jumps
		var next=g.target(from.center(),ignore,(12.8 if from.slow>0 else 7.8) if electric else 14.5)
		if not next:
			if i==0 and electric and g.run.rank("bolt")>0 and first.ready():
				# With no conductor in reach the arc grounds through its source.
				g.hit(first,damage*.14*g.run.rank("bolt"),first.center(),false,"discharge")
			break
		var coeff=0.45 if electric else 0.6
		if id=="tesla" and electric:
			coeff=0.72
		g.fx("chain",{"a":from.center(),"b":next.center(),"electric":electric})
		g.hit(next,damage*coeff,next.center(),false,"discharge" if electric else "ricochet")
		from=next
		ignore.append(next.uid)
