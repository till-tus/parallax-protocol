extends RefCounted

# Attack payloads keep all their state on the simulated projectile or
# hazard. No timer in a visual effect can hurt the player or bypass a save.
const NAMES=["prism","poles","quench","orbit","reprise","penumbra"]
const Y=Vector3.UP
const Orb=preload("res://game/orb.gd")

static func attack(g,e):
	var start=e.center()
	var heading=e.locked_dir
	var strong=e.elite or e.boss
	match e.attack:
		"prism":
			var count=1 if not e.boss else 2+int(e.phase==3)
			for i in count:
				var axis=heading.rotated(Y,(i-0.5*(count-1))*0.54)
				var b=g.shoot_enemy(e,start,axis,10.3,"split",0.31)
				if b:
					b.delay=clampf(start.distance_to(e.aim)*0.43/b.vel.length(),0.24,0.68)
					b.count=5 if strong else 3
		"poles":
			var axis=Vector3(heading.x,0,heading.z).normalized()
			if axis.is_zero_approx():axis=Vector3.RIGHT
			poles(g,e,e.aim,axis.cross(Y),1.19)
			if strong:poles(g,e,e.aim,axis,1.58)
			if e.boss:
				for side in [-1,1]:
					poles(g,e,e.aim+axis*side*5,axis.cross(Y),1.69)
		"quench":
			cold(g,e,e.aim,3.8,1.02)
			if e.boss:
				for s in [-1,1]:cold(g,e,e.aim+heading.cross(Y)*5.5*s,3.9,1.36)
			var n=5 if strong else 2
			for i in n:
				var d=heading.rotated(Y,(i-(n-1)*0.5)*0.21)
				g.shoot_enemy(e,start,d,11.6,"frost",0.21)
		"orbit":
			var count=(7+2*e.phase) if e.boss else (6 if strong else 4)
			for i in count:
				var angle=i*TAU/count
				var b=g.shoot_enemy(e,start,Vector3.FORWARD.rotated(Y,angle),1.0,"satellite",0.23)
				if b:
					b.origin=start
					b.orbit_phase=angle
					b.delay=0.64+i*0.086
					b.curve=e.strafe
					b.power=1 if e.boss else 0
					b.aim=e.aim
		"reprise":
			# One expanding ring, then its reflected wave. The second ring
			# approaches from behind so its arrival uses a separate HUD cue.
			var p=Vector3(start.x,0.08,start.z)
			var radius=clampf(p.distance_to(g.pos)+5.9,12.0,24.0)
			g.hazards.append({"id":g.next_id,"kind":"return","p":p,"r":0.55,"speed":10.2,
				"limit":radius,"time":0.0,"damage":e.damage,"source":e.kind,"hit":false})
			g.next_id+=1
			g.sound("stomp",p,0.87,true)
			if strong:g.shockwave(e.pos,7.44,e.damage,e.kind)
		"penumbra":
			var count=11 if not e.boss else (14+e.phase*4)
			var p=Vector3(start.x,1.12,start.z)
			var angle=atan2(heading.x,heading.z)
			for i in count:
				var d=Vector3.BACK.rotated(Y,angle+TAU*i/count)
				var b=g.shoot_enemy(e,p,d,7.7,"crescent",0.25)
				if b:b.curve=(0.7 if i%2 else -0.7)*e.strafe
			if not e.boss:
				var spot=g.spawn_point(9)
				if g.arena.free_point(spot,e.radius) and spot.distance_to(g.pos)>6.5:
					var dest=spot+Y*1.03
					g.fx("displace",{"a":start,"b":dest+Y*e.height*0.5})
					e.pos=dest
					e.vel=Vector3.ZERO
					e.recover=0.52
					e.path_timer=0
					e.spawn=0.58
					g.sound("dash",start,0.72,true)
			else:
				for i in 5:
					g.shoot_enemy(e,start,heading.rotated(Y,(i-2)*0.13),12.8,"spark",0.19)

static func poles(g,e,p:Vector3,axis:Vector3,delay:float):
	p.y=0.74
	var half=6.4 if e.boss else 4.7
	var a=p-axis*half
	var b=p+axis*half
	var limit=Vector3(g.arena.edge-0.23,1.0,g.arena.edge-0.23)
	a=a.clamp(-limit,limit)
	b=b.clamp(-limit,limit)
	if a.distance_squared_to(b)<0.2:return
	g.hazards.append({"id":g.next_id,"kind":"dipole","a":a,"b":b,"p":a.lerp(b,0.5),
		"time":delay,"duration":delay,"damage":e.damage,"source":e.kind,"r":0.4})
	g.next_id+=1
	g.sound("charge",p,0.6,true)

static func cold(g,e,p:Vector3,r:float,delay:float):
	var limit=g.arena.edge-1.0
	p.x=clampf(p.x,-limit,limit)
	p.z=clampf(p.z,-limit,limit)
	p.y=g.arena.floor_at(p)+0.06
	g.hazards.append({"id":g.next_id,"kind":"frost","p":p,"r":r,"time":delay,"duration":delay,
		"damage":e.damage,"source":e.kind,"used":false})
	g.next_id+=1

static func hazard(g,h,dt:float) -> bool:
	h.time-=dt
	match h.kind:
		"frost":
			if h.time>0.0:return false
			for player in g.pilots():
				var in_cold=Vector2(player.pos.x-h.p.x,player.pos.z-h.p.z).length()<=h.r and absf(player.pos.y-h.p.y)<0.6
				if in_cold and not h.used:player.hurt(h.damage,h.p,h.source)
				if in_cold and player.dash_left<=0.0 and player.invuln<=0.0:player.chilled=0.48
			if not h.used:
				h.used=true
				g.fx("ice_burst",{"p":h.p,"r":h.r})
				g.sound("stomp",h.p,0.48,true)
			return h.time< -2.35
		"dipole":
			if h.time<=0:
				for player in g.pilots():
					var foot=Vector3(player.pos.x,.74,player.pos.z)
					if player.pos.y<1.02 and Geometry3D.get_closest_point_to_segment(foot,h.a,h.b).distance_to(foot)<.92:
						player.hurt(h.damage,h.p,h.source)
				g.fx("gate_arc",{"a":h.a,"b":h.b})
				g.sound("shot5",h.p,0.72,true)
				return true
		"return":
			if h.time>0:return false
			h.r+=h.speed*dt
			if h.r>=h.limit:
				h.speed=-11.6
				# The reflected pressure front loses energy at the boundary.
				if h.source=="chime":h.damage=maxi(1,roundi(h.damage*.7))
				h.r=h.limit
				h.time=0.44
				h.hit=false
				h.hit_guest=false
				g.sound("charge",h.p,0.66,true)
				g.fx("echo_return",{"p":h.p})
				if h.has("voices") and g.boss and g.boss.ready():
					var origin=h.p+Y*1.3
					var target=g.nearest_pilot(origin).body()
					if origin.distance_to(target)>4.:
						var axis=origin.direction_to(target)
						for j in h.voices:
							var dir=axis.rotated(Y,(j-(h.voices-1)*.5)*.24)
							g.shoot_enemy(g.boss,origin,dir,9.4,"spark",.19)
				return false
			for player in g.pilots():
				var d=Vector2(player.pos.x-h.p.x,player.pos.z-h.p.z).length()
				if absf(d-h.r)<0.49 and player.pos.y<0.72:player.wave_hit(h)
			return h.r<0.2
	return false

static func orb(g,b:Orb,dt:float) -> bool:
	if b.kind=="split" and b.age>=b.delay:
		g.fx("split",{"p":b.pos})
		for i in b.count:
			var v=b.vel.rotated(Y,(i-(b.count-1)*0.5)*0.29)*1.16
			var ray=g.projectile("shard",b.pos,v,false,b.damage,0.183)
			if ray:ray.source=b.source
		g.sound("shot8",b.pos,0.47,true)
		return true
	if b.kind=="crescent" and b.age<1.6:
		b.vel=b.vel.rotated(Y,dt*b.curve)
	elif b.kind=="satellite" and b.delay>0:
		if b.age<b.delay:
			var angle=b.orbit_phase+b.curve*b.age*4.05
			var radius=(2.76 if b.power>0 else 1.48)*smoothstep(0.0,0.28,b.age)
			var orbit=b.origin+Vector3(cos(angle),0.24*sin(angle*2.0),sin(angle))*radius
			b.vel=(orbit-b.pos)/maxf(0.00001,dt)
			if b.age<b.delay-0.26:b.aim=g.nearest_pilot(b.pos).body()
		else:
			b.delay=0.0
			b.vel=b.pos.direction_to(b.aim)*12.65*g.run.enemy_tier().speed*g.HOSTILE_SPEED
			g.fx("split",{"p":b.pos})
			if g.time-g.last_enemy_sound>0.11:
				g.last_enemy_sound=g.time
				g.sound("shot8",b.pos,0.41,true)
	return false
