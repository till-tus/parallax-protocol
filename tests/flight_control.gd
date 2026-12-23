extends RefCounted
# Test-only pilot. Returns movement, aim, focus and normal gameplay buttons.
# Does not change the simulation, enemy state, health, cooldowns or inventory.
const G=preload("res://game/combat.gd")
const C=preload("res://game/catalog.gd")
const UP=Vector3.UP
var turn:=1
var turning:=.0
var jump_cd:=0.
var previous:=Vector3.ZERO
var stuck:=.0
var steady:=.0
var target=null
var use_lab=0.
var preferred_firearm=""
var rng=RandomNumberGenerator.new()

func _init(seed_number):
	rng.seed=seed_number*3179
	turn=-1 if seed_number%2==0 else 1

func flat(vec:Vector3):
	return Vector3(vec.x,.0,vec.z)

func release_distance(id:String):
	return 4.93 if id=="scatter" else (7.7 if id in ["disc","syrup","rocket"] else 10.36)

func goal(g):
	var eye=g.eye()
	var best=-INF
	var next=null
	for e in g.bots:
		if not e.ready():continue
		var point=e.weak()
		var visible=g.arena.clear(eye,point)
		var dist=eye.distance_to(point)
		var priority=1.3*(27.-dist)+g.dir.dot(eye.direction_to(point))*8.6
		if e==target:priority+=4.
		if e.linked:priority+=43.
		if e.phase_lock>0 or (e.boss and g.linked_count>0):priority-=32.
		if e.kind in ["hop","bull","buzz","chime","echo","snipe"]:priority+=4.75
		if e.wind>0.:priority+=3.1
		if not visible:priority-=82.
		if priority>best:
			next=e
			best=priority
	target=next
	return next

func tick(g,dt):
	var r=g.run
	var gun=r.gun()
	var eyes=g.eye()
	var aim=g.dir
	var wish=Vector3.ZERO
	var buttons=0
	var focus=false
	var e=goal(g)
	jump_cd-=dt
	turning-=dt
	use_lab-=dt
	if previous.distance_to(g.pos)<.008:stuck+=dt
	else:stuck=0.
	previous=g.pos
	if turning<=0. or stuck>.12:
		turn*=-1
		turning=rng.randf_range(.85,1.74)
	if e:
		var point=e.weak()
		var dist=eyes.distance_to(point)
		var visible=g.arena.clear(eyes,point)
		if gun in ["disc","rocket","swarm"]:
			point=e.center()+e.vel.limit_length(8.)*clampf(dist/32.,.0,.38)
		var toward=flat(e.pos-g.pos).normalized()
		var along=toward.cross(UP)
		var desired=eyes.direction_to(point)
		# Use the far portal to reach a target behind the reactor housing.
		var indirect=g.arena.new_rigs and r.zone()==5 and not visible
		if indirect or (use_lab<=0. and g.bots.size()>3 and (r.zone()!=3 or g.arena.new_rigs)):
			for inst in g.arena.fixtures:
				if g.device_timers[inst.index]>0 and not (indirect and g.active_rigs.has(inst.index)):continue
				if indirect and not g.arena.clear(g.arena.fixtures[inst.index^1].p,e.center()):continue
				var direction=eyes.direction_to(inst.p)
				if direction.dot(desired)<.825 and visible:continue
				if g.arena.clear(eyes,inst.p):
					desired=direction
					visible=true
					if g.fire_cd<.01 and g.reload_left<=0. and g.dir.dot(direction)>.988:use_lab=1.55
					break
		aim=aim.slerp(desired,minf(1.,9.2*dt/maxf(aim.angle_to(desired),.001))).normalized()
		if not visible:
			wish=flat(g.arena.waypoint(g.pos,e.pos,.39)-g.pos).normalized()
			if stuck>.15:buttons|=G.JUMP
		else:
			if aim.dot(desired)>.992 and (not e.boss or e.phase_lock<.13):
				buttons|=G.FIRE
				if g.power_cd<=0. and (r.hero!=4 or dist<=13.):buttons|=G.POWER
				focus=dist>9.6 and gun in ["snub","scatter","syrup","spinner","popper","fire"]
			wish=along*turn+toward*clampf((dist-release_distance(gun))*.278,-1.7,1.8)
			var forecast=g.pos+wish.normalized()*1.41
			if not g.arena.free_point(flat(forecast),.46):
				if turning<1.53:turn*=-1;turning=1.63
				wish=along*turn
				if not g.arena.free_point(flat(g.pos+wish*1.35),.45):wish=-toward
		if jump_cd<0 and g.grounded and (r.hero==1 or r.rank("wing")>0 or rng.randf()<.034):
			buttons|=G.JUMP
			jump_cd=1.15
	elif g.wave_wait>.19 and r.ammo()<=r.capacity()*.66 and g.reload_left<=0.:buttons|=G.RELOAD
	var risk=false
	var height=g.pos.y
	for b in g.orbs:
		if b.friendly:continue
		var travel=b.vel*g.time_scale*.178
		var q=Geometry3D.get_closest_point_to_segment(g.body(),b.pos,b.pos+travel)
		if q.distance_to(g.body())<b.radius+.826:
			risk=true
			break
	for foe in g.bots:
		if foe.charge>0. and foe.pos.distance_to(g.pos)<4.87:risk=true
	for h in g.hazards:
		match h.kind:
			"crush":
				var away=flat(g.pos-h.p)
				if away.length()<h.r+.7:
					if away.length()>.3:wish=away.normalized()
					if h.time<.32:risk=true
			"horizon":
				var radial=flat(g.pos-h.p)
				if g.crossed(h) or radial.length()>h.r+.5:continue
				var opening=Vector3(sin(h.angle),0,cos(h.angle))
				if radial.dot(opening)<0.:opening=-opening
				if h.time<=.83 and radial.length()<h.r:
					wish=(opening*(h.r+1.)-radial).normalized()
				if h.time<.09 and h.r-radial.length()<1.66 and radial.normalized().dot(opening)<cos(h.gap):risk=true
			"ring","return":
				var gap=absf(flat(h.p-g.pos).length()-h.r)
				if gap<2.26 and height<.85:
					if g.grounded:buttons|=G.JUMP
					elif gap<1.32:risk=true
			"dipole","laser":
				if h.time<.307 and Geometry3D.get_closest_point_to_segment(g.body(),h.a,h.b).distance_to(g.body())<2.56:buttons|=G.JUMP
			"mark","tide","frost","mine":
				if h.time>0. and h.time<.34 and flat(h.p-g.pos).length()<h.r+.42:risk=true
	if risk and g.invuln<=.045 and g.dash_charges>0 and g.dash_left<=0.:
		buttons|=G.DASH
		if wish.length_squared()<.2:wish=flat(aim).normalized().cross(UP)*turn
	if g.reload_left>0. and g.reload_progress()>.552:buttons|=G.RELOAD
	var facing=flat(aim).normalized()
	var move=Vector2(wish.dot(facing.cross(UP)),-wish.dot(facing)).limit_length()
	return [aim,move,buttons,focus]

func gun_rating(r,id:String):
	var value={"syrup":8.4,"fire":8.4,"rail":9.2,"scatter":6.2,"snub":9.6,"popper":6.8,"rocket":5.1,"swarm":6.6,"spinner":7.4,"disc":6.5,"bounce":7.2,"tesla":7.9}[id]
	if id=="tesla" and r.rank("ice"):value+=1.3
	if id=="fire" and r.rank("ice"):value+=.86
	if preferred_firearm==id:value+=3.5
	return value

func rating(r,id):
	if id in C.GUNS:return gun_rating(r,id)
	if id in C.KEEPSAKES:
		return 65. if r.charm_rank(id) else {"glass":7.8,"micro":8.7,"vial":8.3,"moth":8.5,"jar":8.1}[id]
	if id.begins_with("mod/"):
		var pieces=id.split("/")
		return {"drive":9.,"feed":8.0,"latch":7.7,"tuner":7.0}[pieces[2]]+(.7 if r.gun()==pieces[1] else 0.)
	var val={"shield":14. if not r.rank("shield") else 2.8,"ice":8.7,"twin":11.1,"wing":8.8,"clover":9.,"star":9.2,"missile":7.2,"bolt":7.6,"mint":9.4,"ghost":8.,"time":7.4,"can":6.7,"shoe":7.3,"magnet":5.4}.get(id,5.7)
	if id in C.PROTOTYPES:val+=4.54
	if r.Draft.fits(id,r.Draft.capability(r)):val+=1.4
	if r.rank(id)>0:val+=1.9
	return val
