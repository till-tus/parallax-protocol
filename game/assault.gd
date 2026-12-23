extends RefCounted

const Signs=preload("res://game/manifestations.gd")
const Bot=preload("res://game/bot.gd")
const Guardians=preload("res://game/guardians.gd")
const C = preload("res://game/catalog.gd")

static func flat(v:Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)

static func tick(g,e:Bot,dt:float):
	e.last_pos=e.pos
	e.age+=dt
	e.hit_timer=maxf(0,e.hit_timer-dt)
	e.burst_lock=maxf(0,e.burst_lock-dt)
	e.arc_lock=maxf(0,e.arc_lock-dt)
	e.phase_lock=maxf(0,e.phase_lock-dt)
	e.flash=maxf(0,e.flash-dt)
	e.charged=maxf(0,e.charged-dt)
	e.shatter_cd=maxf(0,e.shatter_cd-dt)
	if e.spawn>0:
		e.spawn-=dt
		e.facing=flat(g.pos-e.pos).normalized()
		if e.spawn<=0:
			g.fx("spawn",{"p":e.center(),"id":e.uid})
		return
	if e.burn>0:
		e.burn-=dt
		e.burn_tick-=dt
		if e.burn_tick<=0:
			e.burn_tick+=0.33
			g.hit(e,e.burn_dps*0.33,e.center(),false,"burn",true)
			if e.dead():
				return
	# Chill affects AI, movement and windups. Keep stun recovery on the
	# same clock as its cooldown so a cold arc cannot erase its own gap.
	var recovery=dt
	if e.slow>0:
		e.slow-=dt
		e.freeze=maxf(0,e.freeze-dt)
		var factor=(0.11*g.run.rank("ice")+(0.31 if e.freeze>0 else 0.0))*(0.26 if e.boss else 1.0)
		dt*=1.0-minf(0.65,factor)
	if e.locked_ice>0.0 and not e.boss:
		e.locked_ice=maxf(0.0,e.locked_ice-recovery)
		return
	if e.stagger>0 and not e.boss:
		e.stagger=maxf(0,e.stagger-recovery)
		return
	if e.boss:
		e.phase_age+=dt
		var phase=3 if e.hp<e.max_hp*0.31 else (2 if e.hp<e.max_hp*0.66 else 1)
		if e.phase<phase:
			e.phase=phase
			e.phase_age=0.0
			e.phase_lock=1.27
			e.aux_cd=minf(e.aux_cd,1.12)
			e.cd=0.48
			e.wind=0
			e.burst=0
			e.charge=0
			e.jumping=0
			if not e.flier:
				e.pos.y=0
				if not g.arena.free_point(e.pos,e.radius):
					e.pos=Vector3.ZERO
			g.clear_shots(g.body(),4.1)
			g.fx("phase",{"phase":phase,"kind":e.kind})
			g.sound("angry")
			summon(g,e,phase)
		# Arena attacks use the same world clock as their warning geometry.
		# A phase change cannot cancel a cast or stack two on top of each other.
		e.signature_left=maxf(0.,e.signature_left-recovery)
		e.aux_cd-=dt
		if e.aux_cd<=0. and e.signature_left<=0. and e.charge<=0. and e.jumping<=0.:
			Guardians.cast(g,e)
	if e.flier:
		if e.kind in ["buzz","wisp"]:
			e.pos.y=1.5+0.6*sin(e.age*2.7+e.uid*4.2)
		elif e.kind=="gyro":e.pos.y=1.22+0.73*sin(e.age*3.1)
		elif e.kind=="rime":e.pos.y=1.72+0.46*sin(e.age*1.73+e.uid)
		elif e.kind=="facet":e.pos.y=0.68+0.32*sin(e.age*3.77)
		elif e.kind=="well":e.pos.y=0.36+0.3*sin(e.age*1.6)
		elif e.kind=="vessel":e.pos.y=0.58+0.45*sin(e.age*2.2)
		else:e.pos.y=0.9+0.52*sin(e.age*1.72)
	var toward=flat(g.pos-e.pos)
	var distance=toward.length()
	var direction=toward.normalized()
	if e.jumping>0:
		leap(g,e,dt)
		return
	if e.charge>0:
		rush(g,e,dt)
		return
	if e.burst>0:
		e.burst_time-=dt
		if e.burst_time<=0:
			salvo(g,e)
	e.shielded=e.kind=="guard" and e.recover<=0 and e.wind<=0
	if e.wind>0:
		# Back the Anvil up along its locked line. Keep the final beat still,
		# so a player at point-blank range also gets a readable charge.
		if e.kind=="bull" and e.wind>.28 and distance<e.radius+3.06:
			var retreat=minf(e.radius+3.06-distance,dt*4.43)
			e.pos=g.arena.move(e.pos,-e.facing*retreat,e.radius)
		e.wind-=dt
		if e.attack not in ["ram","pounce","jump"] and e.wind>(0.33 if e.attack=="beam" else 0.14):
			track(g,e)
		if e.wind<=0:
			attack(g,e)
		return
	if e.recover>0:
		e.recover-=dt
		e.vel=e.vel.move_toward(Vector3.ZERO,dt*36)
		return
	e.facing=e.facing.lerp(direction,minf(1,dt*8.0)).normalized()
	e.cd-=dt
	var los=g.arena.clear(e.center(),g.body(),0.07)
	var close_range = e.kind=="hop" or e.kind=="bull"
	if e.cd<=0 and e.burst==0 and (los or e.kind in ["lob","drum","well","chime"] or e.boss):
		var ok=true
		if e.kind=="hop" and distance>4.8:
			ok=false
		if e.kind=="bull" and distance>15.5:
			ok=false
		if e.kind in ["drum","chime"] and distance>15:
			ok=false
		if ok:
			windup(g,e,los)
			return
	var desired=direction
	var range_goal=11.0
	match e.kind:
		"snipe","lob","dipole": range_goal=17.0
		"drum","guard","atlas","flux": range_goal=6.0
		"buzz","wisp","gyro","chime": range_goal=8.0
		"umbra","gauss","sol": range_goal=10.5
		"well","iris","choir","facet","rime":range_goal=13.0
	if not e.boss and (not los or not g.arena.walk_clear(e.pos+Vector3.UP*0.3,g.pos+Vector3.UP*0.3,e.radius+0.04)):
		e.path_timer-=dt
		if e.path_timer<=0 or flat(e.path_target-e.pos).length_squared()<0.45:
			e.path_timer=0.27+g.rng.randf()*0.16
			e.path_target=g.arena.waypoint(e.pos,g.pos,e.radius+0.04)
		desired=flat(e.path_target-e.pos).normalized()
	elif not close_range:
		var side=direction.cross(Vector3.UP)*e.strafe
		var forward=clampf((distance-range_goal)*0.32,-0.83,1)
		desired=(direction*forward+side*(0.77 if e.kind=="buzz" else 0.56)).limit_length()
		if g.rng.randf()<dt*0.35:
			e.strafe*=-1
	var repel=Vector3.ZERO
	for other:Bot in g.bots:
		if e==other:
			continue
		var offset=e.pos-other.pos
		offset.y=0.
		var length=e.radius+other.radius+0.5
		var apart=offset.length_squared()
		if apart<length*length and other.ready():
			if apart<0.0001:
				offset=Vector3.RIGHT.rotated(Vector3.UP,e.uid)
			repel+=offset.normalized()*(length-offset.length())
	if e.kind=="bull" and distance<e.radius+2.94:
		desired=-direction*.829+direction.cross(Vector3.UP)*e.strafe*.419
	if distance<e.radius+.6:
		repel-=direction*1.4
		if distance<e.radius+0.42 and g.pos.y<e.pos.y+e.height-0.1 and g.pos.y+1.6>e.pos.y:
			g.hurt(roundi(e.damage*0.76),e.center(),e.kind)
	desired=(desired+repel*(0.3 if e.boss else 0.76)).limit_length()
	e.vel=e.vel.move_toward(desired*e.speed,dt*18)
	var old=e.pos
	e.pos=g.arena.move(e.pos,e.vel*dt,e.radius)
	if old.distance_squared_to(e.pos)<dt*dt*0.25 and e.vel.length_squared()>1.0:
		e.strafe*=-1
		e.path_timer=0

static func track(g,e:Bot):
	var travel=clampf(e.center().distance_to(g.body())/13.0,0.12,0.65)
	var lead=0.39+0.14*(e.uid%3)+0.05*g.run.difficulty if e.kind in ["dart","buzz","fan","guard","flux","echo","vessel","dipole","facet","rime","eclipse"] else 0.16
	if e.attack=="beam":
		lead=0.18
	if e.attack in ["ram","pounce","jump"]:
		lead=0.34
	e.aim=g.body()+flat(g.vel).limit_length(8.5)*travel*lead
	e.locked_dir=e.center().direction_to(e.aim)
	e.facing=flat(e.locked_dir).normalized()

static func windup(g,e:Bot,los:bool):
	var attack_id=""
	match e.kind:
		"hop":attack_id="pounce"
		"bull":attack_id="ram"
		"dart":attack_id="dart"
		"fan":attack_id="fan"
		"buzz":attack_id="buzz"
		"guard":attack_id="guard"
		"drum":attack_id="wave"
		"snipe":attack_id="beam"
		"lob":attack_id="mortar"
		"flux":attack_id="ferro" if e.pattern%2==0 else "ram"
		"wisp":attack_id="ember"
		"well":attack_id="tide"
		"echo":attack_id="echo" if e.pattern%2==0 else "wave"
		"vessel":attack_id=["beam","ferro","echo"][e.pattern%3]
		"facet":attack_id="prism"
		"dipole":attack_id="poles"
		"rime":attack_id="quench"
		"gyro":attack_id="orbit"
		"chime":attack_id="reprise"
		"eclipse":attack_id="penumbra"
		"iris":attack_id=["fan","beam","lens","wheel","fan","beam","lens"][e.pattern%7]
		"gauss":attack_id=["carousel","ferro","ram","wave","cascade","carousel","jump"][e.pattern%7]
		"sol":attack_id=["ember","cascade","frost","wheel","ember","frost","jump"][e.pattern%7]
		"atlas":attack_id=["jump","tide","ram","wave","wheel","jump"][e.pattern%6]
		"choir":attack_id=["echo","wave","spiral","fan","echo","wave","beam"][e.pattern%7]
		"umbra":attack_id=["spiral","beam","tide","lens","wheel","cascade","spiral","wave"][e.pattern%8]
	# Start each guardian with its signature tell. Seeded variations change
	# the order of the later patterns without randomizing a shot in flight.
	if e.boss and e.pattern>0:
		var cadence=4 if e.phase==1 else 3
		if posmod(e.pattern+e.variant,cadence)==0:
			attack_id=Signs.NAMES[C.BOSS_IDS.find(e.kind)]
		elif e.variant==2 and e.phase>1 and e.pattern%4==1:
			attack_id=["wheel","carousel","cascade","tide","spiral","lens"][C.BOSS_IDS.find(e.kind)]
	if e.boss and not los and attack_id not in ["jump","wave","mortar","cascade","lens","tide"]:
		match e.kind:
			"atlas","gauss","sol":attack_id="jump"
			"iris":attack_id="lens"
			"choir":attack_id="wave"
			_:attack_id="cascade"
	e.pattern+=1
	e.attack=attack_id
	e.wind=e.windup
	e.vel=Vector3.ZERO
	track(g,e)
	if attack_id=="jump":
		var bounds=Vector3.ONE*(g.arena.edge-e.radius-0.8)
		e.aim=flat(e.aim).clamp(-bounds,bounds)
		if not g.arena.free_point(e.aim,e.radius):
			e.aim=flat(g.pos)*0.53
		if not g.arena.free_point(e.aim,e.radius):
			e.aim=Vector3.ZERO
	if attack_id in ["beam","ram","jump","wave","tide","lens","reprise","poles","quench"] or e.boss:
		g.sound("charge",e.center(),0.78,true)
	g.fx("wind",{"id":e.uid,"p":e.center(),"attack":attack_id})

static func attack(g,e:Bot):
	e.cd=e.period*g.rng.randf_range(0.87,1.08)/(1.0+0.15*(e.phase-1))
	if e.boss:e.cd/=1.+.05*g.run.sector
	e.recover=0.22
	e.strafe*=-1
	var start=e.center()
	if e.attack in Signs.NAMES:
		Signs.attack(g,e)
		return
	match e.attack:
		"pounce","ram":
			e.charge=0.33 if e.attack=="pounce" else (0.78 if e.boss else 0.69)
			e.recover=0.53
			g.sound("dash",start,0.7,true)
		"jump":
			e.leap_start=e.pos
			e.jumping=0.78
			g.sound("bounce",start,1,true)
		"lens":
			var axis=Vector3.RIGHT if e.pattern%2==0 else Vector3.FORWARD
			for i in range(-e.phase,e.phase+1):
				g.laser(g.pos+axis.cross(Vector3.UP)*4.3*i,axis,1.52+0.18*abs(i),e.damage,e.kind)
			if e.phase>1:g.laser(g.pos,axis.cross(Vector3.UP),1.85,e.damage,e.kind)
		"tide":
			var p=e.aim
			p.y=0.1
			var radius=6.7 if e.boss else 5.2
			g.hazards.append({"id":g.next_id,"kind":"tide","p":p,"r":radius,"duration":2.4,"time":2.4,"damage":e.damage,"source":e.kind})
			g.next_id+=1
			if e.boss:fan(g,e,start,e.locked_dir,7,0.2,11.1)
		"ferro":
			e.burst=5 if not e.boss else 8+e.phase
			e.burst_time=0.03
			e.recover=0.44
		"echo":
			fan(g,e,start,e.locked_dir,5 if e.boss else 3,0.23,9.0)
			e.burst=2+int(e.boss)*2
			e.burst_time=0.35
		"ember":
			for i in (5+e.phase*2 if e.boss else 3):
				var count=5+e.phase*2 if e.boss else 3
				var angle=(i-0.5*(count-1))*0.19
				var b=g.shoot_enemy(e,start,e.locked_dir.rotated(Vector3.UP,angle),12.8,"ember",0.26)
				if b:b.blast=1.74
			if e.boss:g.mark(g.pos,3.8,1.55,e.damage,e.kind,true)
		"frost":
			e.burst=7+e.phase
			e.burst_time=0.02
			g.shockwave(e.pos,9.2,e.damage,e.kind)
		"dart":
			g.shoot_enemy(e,start,e.locked_dir,12.6)
			if e.elite:
				e.burst=1
				e.burst_time=0.19
		"fan":
			var count=5 if not e.boss else 7+e.phase*2
			fan(g,e,start,e.locked_dir,count,0.179 if not e.boss else 0.159,11.3)
			if e.boss:
				e.burst=e.phase
				e.burst_time=0.38
		"buzz":
			g.shoot_enemy(e,start,e.locked_dir,14.4,"spark",0.185)
			e.burst=1
			e.burst_time=0.18
		"guard":
			fan(g,e,start,e.locked_dir,3,0.135,13)
			e.recover=0.87
		"wave":
			g.shockwave(e.pos,10.6,e.damage,e.kind)
			if e.boss or e.elite:
				e.burst=1+int(e.phase>=3)
				e.burst_time=0.94
		"beam":
			beam(g,e)
			if e.boss:
				e.burst=1+int(e.phase>=2)
				e.burst_time=0.41
		"mortar","cascade":
			g.mark(e.aim,3.35 if e.boss else 2.85,1.21,e.damage,e.kind,e.boss)
			g.sound("shot6",start,0.84,true)
			if e.boss:
				e.burst=e.phase+2
				e.burst_time=0.32
			elif e.elite:
				e.burst=1
				e.burst_time=0.66
		"wheel","carousel","spiral":
			e.burst=3+e.phase if e.attack!="spiral" else 10+e.phase*3
			e.burst_time=0.01
			e.cd+=0.4

static func fan(g,e:Bot,start:Vector3,direction:Vector3,count:int,spacing:float,speed:float):
	for j in count:
		var angle=(float(j)-(count-1)*0.5)*spacing
		g.shoot_enemy(e,start,direction.rotated(Vector3.UP,angle),speed)

static func beam(g,e:Bot):
	var start=e.center()
	var length=g.arena.trace(start,e.locked_dir)
	var stop=start+e.locked_dir*length
	g.fx("beam",{"a":start,"b":stop})
	g.sound("shot5",start,0.87,true)
	for player in g.pilots():
		var line=Geometry3D.get_closest_points_between_segments(player.pos+Vector3.UP*0.3,player.eye(),start,stop)
		if line[0].distance_squared_to(line[1])<0.24:
			player.hurt(e.damage,start,e.kind)

static func salvo(g,e:Bot):
	e.burst-=1
	var start=e.center()
	match e.attack:
		"ferro":
			var angle=sin(e.burst*0.91)*0.27
			var aim=start.direction_to(g.body())
			g.shoot_enemy(e,start,aim.rotated(Vector3.UP,angle),13.1,"gum",0.23)
			if e.boss:g.shoot_enemy(e,start,aim.rotated(Vector3.UP,-angle),13.1,"gum",0.24)
			e.burst_time=0.13
		"echo":
			fan(g,e,start,e.locked_dir.rotated(Vector3.UP,0.128 if e.burst%2==0 else -0.128),5 if e.boss else 3,0.23,10.8+e.burst)
			e.burst_time=0.39
		"frost":
			for i in 6:
				var aim=Vector3.FORWARD.rotated(Vector3.UP,-e.burst*0.20+i*TAU/6.0)
				g.shoot_enemy(e,Vector3(start.x,1.22,start.z),aim,11.2,"frost",0.28)
			e.burst_time=0.216
		"wave":
			g.shockwave(e.pos,10.6,e.damage,e.kind)
			e.burst_time=0.94
		"beam":
			var seek=(start.direction_to(g.body())).rotated(Vector3.UP,0.16 if e.burst%2==0 else -0.16)
			fan(g,e,start,seek,5,0.12,15)
			e.burst_time=0.31
		"fan":
			fan(g,e,start,start.direction_to(g.body()),7+e.phase*2,0.19,12)
			e.burst_time=0.38
		"spiral":
			var angle=e.burst*0.275
			for i in 5:
				var aim=Vector3.FORWARD.rotated(Vector3.UP,angle+i*TAU/5.0)
				var origin=Vector3(start.x,1.29+0.41*sin(e.burst*0.66),start.z)
				g.shoot_enemy(e,origin,aim,9.7,"spark")
			e.burst_time=0.135
		"wheel","carousel":
			var count=13+e.phase*3
			var offset=e.burst*0.151
			var origin=Vector3(start.x,1.15,start.z)
			for i in count:
				var aim=Vector3.FORWARD.rotated(Vector3.UP,offset+i*TAU/count)
				g.shoot_enemy(e,origin,aim,9.2,"gum" if e.kind=="gauss" else "ball")
			e.burst_time=0.42
		"mortar","cascade":
			var p=g.pos+flat(g.vel).limit_length(8)*0.33
			if e.attack=="cascade":
				p+=Vector3.RIGHT.rotated(Vector3.UP,e.burst*2.399)*2.1
			g.mark(p,3.4 if e.boss else 2.5,1.19,e.damage,e.kind,e.boss and e.burst%2==1)
			e.burst_time=0.33
		_:
			g.shoot_enemy(e,start,start.direction_to(g.body()),13.7,"spark",0.19)
			e.burst_time=0.23

static func rush(g,e:Bot,dt:float):
	var speed=17.5 if e.attack=="pounce" else 23.8
	var v=e.facing*speed
	var old=e.pos
	e.pos=g.arena.move(e.pos,v*dt,e.radius)
	e.vel=v
	e.charge-=dt
	if flat(g.pos-e.pos).length()<e.radius+.6 and g.pos.y<e.height+.14 and g.dash_left<=0.:
		# A solid hit stops a charging shell. Its rebound keeps the
		# player outside the horns and prevents a second contact hit.
		g.hurt(e.damage,e.center(),e.kind)
		e.pos=g.arena.move(e.pos,-e.facing*((1.201 if e.kind=="bull" else .612)+e.radius*.441),e.radius)
		e.charge=.0
		e.recover=maxf(e.recover,.386)
		e.flash=maxf(e.flash,.057)
	if old.distance_to(e.pos)<dt*speed*0.5:
		e.charge=0
	if e.charge<=0:
		e.vel=Vector3.ZERO
		if e.boss:
			g.shockwave(e.pos,10.1,e.damage,e.kind)
		if e.kind=="bull":
			g.sound("stomp",e.center(),0.65,true)
			g.fx("stomp",{"p":e.pos})

static func leap(g,e:Bot,dt:float):
	e.jumping=maxf(0,e.jumping-dt)
	var u=1.0-e.jumping/0.78
	e.pos=e.leap_start.lerp(e.aim,u)+Vector3.UP*4.85*sin(u*PI)
	if e.jumping<=0:
		e.pos=e.aim
		g.shockwave(e.pos,11.6,e.damage,e.kind)
		g.blast(e.pos+Vector3.UP*0.72,3.5,e.damage,false,"slam",e.kind)
		e.recover=0.48
		if e.phase>1:
			e.attack="wave"
			e.burst=1
			e.burst_time=1.03

static func summon(g,e:Bot,phase:int):
	var friends=C.ZONES[g.run.zone()].foes.duplicate()
	if g.run.sector==0:friends=friends.slice(0,4)
	for i in e.variant:friends.push_back(friends.pop_front())
	if phase==3:friends.push_back(friends.pop_front())
	for i in mini(friends.size(),phase+int(g.run.difficulty>0)):
		var minion=g.spawn(friends[i],g.spawn_point(8),g.run.difficulty==2 and i==0)
		if minion and i<2:
			minion.linked=true
			minion.spawn=0.56
			g.linked_count+=1
