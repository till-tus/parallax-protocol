extends RefCounted

# These secondary attacks run alongside the guardian's normal attacks.
# All live geometry, direction and timing stays in the room checkpoint.
const Signs=preload("res://game/manifestations.gd")
const Y=Vector3.UP
const TELLS={
	"iris":["Prism sweep","Step between the beams or jump the sweep."],
	"gauss":["Polarity reversal","Jump to break the pull of the rails."],
	"sol":["Thermal inversion","Leave the ice and dodge the bursts of fire."],
	"atlas":["Gravity crush","Dash out of the columns, then jump the shockwave."],
	"choir":["Echo canon","Jump the rings. Sidestep the returning volleys."],
	"umbra":["Event collapse","Escape through a green gap or dash through the wall."]
}

static func flat(v:Vector3) -> Vector3:
	return Vector3(v.x,0.,v.z)

static func cast(g,e):
	var axis=flat(g.pos-e.pos).normalized()
	if axis.is_zero_approx():axis=Vector3.FORWARD
	var sign_dir=1. if (e.signature_count+e.variant)%2==0 else -1.
	var side=axis.cross(Y)*sign_dir
	var target=flat(g.pos)
	var late=int(g.run.sector>=3)
	e.signature_count+=1
	e.aux_cd=7.1-.52*e.phase-.39*g.run.sector-.18*g.run.difficulty
	g.sound("charge",e.center(),.82,true)
	match e.kind:
		"iris":
			# Beams pivot about the eye, crossing the original sight line in order.
			var pairs=1+int(e.phase==3)
			for i in range(-pairs,pairs+1):
				var ray=axis.rotated(Y,sign_dir*i*.235)
				g.laser(e.pos,ray,1.12+(i+pairs)*.32,e.damage,e.kind)
			if e.phase>=2:g.laser(target,side,1.62+pairs*.64,e.damage,e.kind)
			e.signature_left=1.76+pairs*.64
		"gauss":
			# Each rail attracts grounded players for the last 1.1 seconds.
			var count=2+int(e.phase==3)
			for j in count:
				var pull=side if j%2==0 else -side
				g.laser(target+pull*2.85,axis,1.22+j*1.1,e.damage,e.kind)
				g.hazards.back().pull=3.45+.35*late
			e.signature_left=1.4+(count-1)*1.1
		"sol":
			# Two interleaved rows. A hot apparatus can still thaw the cold cells.
			for i in range(-2,3):
				var p=target+side*i*4.65
				if abs(i)%2==1:
					Signs.cold(g,e,p,3.18,1.06)
				else:
					g.mark(p,3.12,1.59,e.damage,e.kind,i==0 or e.phase==3)
			if e.phase>=2:
				for s in [-1,1]:
					var p=target+axis*s*5.7
					if s==1:g.mark(p,3.36,2.24,e.damage,e.kind,true)
					else:Signs.cold(g,e,p,3.36,1.96)
			e.signature_left=2.54
		"atlas":
			# Each successive column locks a new position, never a moving target.
			var count=1+int(e.phase>=2)+int(e.phase==3 and late==1)
			column(g,e,1.42,count)
			e.signature_left=count*1.42+.3
		"choir":
			var count=2+int(e.phase==3)
			for i in count:
				var p=target+side*(6.4 if i==0 else -6.4) if i<2 else flat(e.pos)
				var limit=g.arena.edge-.6
				p=p.clamp(-Vector3.ONE*limit,Vector3.ONE*limit)
				g.hazards.append({"id":g.next_id,"kind":"return","p":p+Y*.08,"r":.55,
					"speed":9.6,"limit":12.8,"time":.64+i*.79,"hit":false,
					"damage":e.damage,"source":e.kind,"voices":3+2*late})
				g.next_id+=1
			e.signature_left=3.12+(count-1)*.79
		"umbra":
			# A hollow cylinder, open at two opposing seams. The core erupts
			# separately so waiting at the origin is unsafe at every elevation.
			# Near the edge, always give the player a route back into the room.
			var exit_dir=-target.normalized() if target.length()>g.arena.edge-8. else side
			var angle=atan2(exit_dir.x,exit_dir.z)
			var count=1+int(e.phase>=2)
			for i in count:
				g.hazards.append({"id":g.next_id,"kind":"horizon","p":target,
					"r":11.5,"angle":angle+i*sign_dir*.94,"spin":sign_dir*(.3 if i==0 else -.3),
					"gap":.48-.055*e.phase,"time":.83+i*1.12,"speed":5.85+.36*e.phase,
					"hit":false,"damage":e.damage,"source":e.kind})
				g.next_id+=1
			column(g,e,2.31,0)
			e.signature_left=2.6+(count-1)*1.12

# Waves are appended in travel order. Highlight the next crossing only.
static func next_wall(g) -> int:
	for h in g.hazards:
		if h.kind=="horizon" and not g.crossed(h) and h.time<=.83 and flat(g.pos-h.p).length()<h.r:
			return h.id
	return -1

static func column(g,e,delay:float,remaining:int):
	var p=flat(g.pos)
	var radius=3.8+.22*e.phase if remaining>0 else 3.25
	g.hazards.append({"id":g.next_id,"kind":"crush","p":p,"r":radius,"time":delay,
		"duration":delay,"remaining":remaining,"damage":e.damage,"source":e.kind})
	g.next_id+=1

static func tick(g,h,dt:float) -> bool:
	h.time-=dt
	if h.kind=="horizon":
		if h.time>0.:return false
		h.r-=h.speed*dt
		h.angle+=h.spin*dt
		for player in g.pilots():
			var delta=flat(player.pos-h.p)
			var offset=atan2(delta.x,delta.z)-h.angle
			var in_gap=absf(cos(offset))>=cos(h.gap)
			if not in_gap and absf(delta.length()-h.r)<.43:player.wave_hit(h)
		return h.r<=2.7
	for player in g.pilots():
		var delta=flat(player.pos-h.p)
		var distance=delta.length()
		if h.remaining>0 and distance<h.r+2.6 and player.dash_left<=0.:
			player.pos=g.arena.move_pilot(player.pos,-delta.limit_length()*dt*3.35)
			if not player.grounded:player.vel.y=maxf(-18.,player.vel.y-17.*dt)
		if h.time<=0 and distance<h.r:player.hurt(h.damage,h.p,h.source)
	if h.time>0.:return false
	g.fx("blast",{"p":h.p+Y*.45,"r":h.r,"good":false,"kind":"slam"})
	g.sound("stomp",h.p,.83,true)
	if h.remaining>1 and g.boss and g.boss.ready():
		column(g.nearest_pilot(g.boss.pos),g.boss,1.42,h.remaining-1)
	elif h.remaining==1:
		g.shockwave(h.p,11.6,h.damage,h.source)
	return true
